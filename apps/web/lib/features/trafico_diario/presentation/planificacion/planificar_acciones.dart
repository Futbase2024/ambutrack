import 'dart:async';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/dialogs/confirmation_dialog.dart';
import 'package:ambutrack_web/features/servicios/servicios/domain/entities/servicio_entity.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/bloc/trafico_diario_bloc.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/bloc/trafico_diario_event.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/models/conductor_con_vehiculo.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/recurso_turno.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/asignacion/asignar_conductor_dialog.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/cancelar_traslado_dialog.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/historial_estados_dialog.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/modificar_hora_dialog.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/planificar_traslado_valores.dart';
import 'package:ambutrack_web/features/vehiculos/its/presentation/utils/its_asignacion_guard.dart';
import 'package:ambutrack_web/features/vehiculos/its/presentation/widgets/its_presentacion.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Última asignación/desasignación, para poder deshacerla
class AccionDeshacer {
  const AccionDeshacer({required this.descripcion, required this.deshacer});

  final String descripcion;
  final VoidCallback deshacer;
}

/// Acciones sobre los traslados de la planificación (las usan la rejilla,
/// el menú contextual, el panel de recursos y el cronograma)
class PlanificarAcciones {
  const PlanificarAcciones({
    required this.context,
    required this.traslados,
    required this.recursos,
    required this.seleccionados,
    required this.serviciosPorTraslado,
    required this.valores,
    required this.onSelectionChanged,
    required this.onDeshacer,
  });

  final BuildContext context;
  final List<TrasladoEntity> traslados;
  final List<RecursoTurno> recursos;
  final Set<String> seleccionados;
  final Map<String, ServicioEntity> serviciosPorTraslado;

  /// Textos de la rejilla (paciente, origen/destino, localidades)
  final PlanificarTrasladoValores valores;
  final ValueChanged<Set<String>> onSelectionChanged;

  /// Registra la acción que se puede deshacer (null = ninguna)
  final ValueChanged<AccionDeshacer?> onDeshacer;

  TraficoDiarioBloc get _bloc => context.read<TraficoDiarioBloc>();

  TrasladoEntity? _traslado(String id) {
    for (final TrasladoEntity t in traslados) {
      if (t.id == id) {
        return t;
      }
    }
    return null;
  }

  /// Si [t] está marcado junto a otros, la acción va a todos los marcados
  List<String> idsDe(TrasladoEntity t) =>
      seleccionados.length > 1 && seleccionados.contains(t.id) ? seleccionados.toList() : <String>[t.id];

  String paciente(TrasladoEntity t) {
    final PacienteEntity? p = serviciosPorTraslado[t.id]?.paciente;
    if (p == null) {
      return '';
    }
    final String segundo = p.segundoApellido != null ? ' ${p.segundoApellido}' : '';
    return '${p.nombre} ${p.primerApellido}$segundo'.toUpperCase();
  }

  static String _plural(int n) => n == 1 ? '1 traslado' : '$n traslados';

  /// Asigna [ids] a [recurso] (deshacible).
  ///
  /// Si el vehículo tiene la ITS bloqueante se avisa (o se pide confirmación a
  /// administración) antes de asignar; [itsVerificada] evita repetir la comprobación.
  void asignar(List<String> ids, ConductorConVehiculo recurso, {bool itsVerificada = false}) {
    if (ids.isEmpty) {
      return;
    }
    if (itsVerificada) {
      _ejecutarAsignacion(ids, recurso);
    } else {
      unawaited(_comprobarItsYAsignar(ids, recurso));
    }
  }

  Future<void> _comprobarItsYAsignar(List<String> ids, ConductorConVehiculo recurso) async {
    final bool ok = await ItsAsignacionGuard.permitirAsignar(
      context,
      vehiculoId: recurso.idVehiculo,
      matricula: recurso.matriculaVehiculo,
      fechas: <DateTime?>[for (final String id in ids) _traslado(id)?.fecha],
    );
    if (ok && context.mounted) {
      _ejecutarAsignacion(ids, recurso);
    }
  }

  void _ejecutarAsignacion(List<String> ids, ConductorConVehiculo recurso) {
    final List<TrasladoEntity> antes = <TrasladoEntity>[for (final String id in ids) ?_traslado(id)];
    _bloc.add(
      TraficoDiarioEvent.asignarConductorMasivoRequested(
        idTraslados: ids,
        idConductor: recurso.idConductor,
        idVehiculo: recurso.idVehiculo,
        matriculaVehiculo: recurso.matriculaVehiculo,
      ),
    );
    onSelectionChanged(<String>{});
    onDeshacer(
      AccionDeshacer(
        descripcion: '${_plural(ids.length)} asignado${ids.length == 1 ? '' : 's'} a ${recurso.nombreConductor}',
        deshacer: () => _restaurar(antes),
      ),
    );
  }

  /// Pide confirmación y quita conductor y vehículo de [ids] (deshacible)
  void desasignar(List<String> ids) {
    if (ids.isNotEmpty) {
      _confirmarYDesasignar(ids);
    }
  }

  Future<void> _confirmarYDesasignar(List<String> ids) async {
    final List<TrasladoEntity> antes = <TrasladoEntity>[for (final String id in ids) ?_traslado(id)];
    final String detalle = antes.length == 1
        ? 'el traslado de ${paciente(antes.first)}'
        : '${_plural(ids.length)} seleccionados';
    final bool? confirmado = await showSimpleConfirmationDialog(
      context: context,
      title: 'Desasignar conductor',
      message: '¿Seguro que deseas quitar el conductor y el vehículo de $detalle?',
      confirmText: 'Desasignar',
      icon: Icons.person_remove_outlined,
      iconColor: AppColors.warning,
      confirmButtonColor: AppColors.warning,
    );
    if (confirmado != true || !context.mounted) {
      return;
    }
    _bloc.add(TraficoDiarioEvent.desasignarConductorMasivoRequested(idTraslados: ids));
    onSelectionChanged(<String>{});
    onDeshacer(AccionDeshacer(descripcion: '${_plural(ids.length)} sin conductor', deshacer: () => _restaurar(antes)));
  }

  /// Vuelve a dejar los traslados con el conductor/vehículo que tenían
  void _restaurar(List<TrasladoEntity> antes) {
    final List<String> sinConductor = <String>[
      for (final TrasladoEntity t in antes)
        if (t.idConductor == null || t.idVehiculo == null) t.id,
    ];
    if (sinConductor.isNotEmpty) {
      _bloc.add(TraficoDiarioEvent.desasignarConductorMasivoRequested(idTraslados: sinConductor));
    }
    final Map<String, List<TrasladoEntity>> grupos = <String, List<TrasladoEntity>>{};
    for (final TrasladoEntity t in antes) {
      if (t.idConductor != null && t.idVehiculo != null) {
        grupos.putIfAbsent('${t.idConductor}|${t.idVehiculo}', () => <TrasladoEntity>[]).add(t);
      }
    }
    for (final List<TrasladoEntity> g in grupos.values) {
      final TrasladoEntity t = g.first;
      _bloc.add(
        TraficoDiarioEvent.asignarConductorMasivoRequested(
          idTraslados: <String>[for (final TrasladoEntity x in g) x.id],
          idConductor: t.idConductor!,
          idVehiculo: t.idVehiculo!,
          matriculaVehiculo: t.matriculaVehiculo ?? '',
        ),
      );
    }
    onDeshacer(null);
  }

  /// Elige conductor en el diálogo (candidatos evaluados) y asigna [ids]
  Future<void> asignarConDialogo(List<String> ids) async {
    final List<TrasladoEntity> objetivos = <TrasladoEntity>[for (final String id in ids) ?_traslado(id)];
    if (objetivos.isEmpty) {
      return;
    }
    final Set<String> bloqueadosIts = await ItsAsignacionGuard.vehiculosBloqueados(
      fechas: <DateTime?>[for (final TrasladoEntity t in objetivos) t.fecha],
    );
    if (!context.mounted) {
      return;
    }
    final AsignacionElegida? elegida = await AsignarConductorDialog.show(
      context: context,
      objetivos: objetivos,
      traslados: traslados,
      recursos: recursos,
      valores: valores,
      vehiculosBloqueadosIts: bloqueadosIts,
      puedeForzarIts: ItsPresentacion.esAdmin(),
    );
    if (elegida != null && context.mounted) {
      asignar(elegida.ids, elegida.recurso.conductorConVehiculo, itsVerificada: true);
    }
  }

  Future<void> modificarHora(TrasladoEntity t) async {
    final DateTime? nueva = await ModificarHoraDialog.show(
      context: context,
      horaActual: t.horaProgramada,
      pacienteNombre: paciente(t),
    );
    if (nueva != null && context.mounted) {
      _bloc.add(TraficoDiarioEvent.modificarHoraRequested(idTraslado: t.id, nuevaHora: nueva));
    }
  }

  Future<void> cancelar(TrasladoEntity t) async {
    final CancelarTrasladoResult? r = await CancelarTrasladoDialog.show(
      context: context,
      pacienteNombre: paciente(t),
      horaProgramada: t.horaProgramada,
      origen: t.tipoOrigen == 'centro_hospitalario' ? (t.origen ?? 'Hospital') : 'Domicilio',
      destino: t.tipoDestino == 'centro_hospitalario' ? (t.destino ?? 'Hospital') : 'Domicilio',
    );
    if (r != null && r.confirmado && context.mounted) {
      _bloc.add(TraficoDiarioEvent.cancelarTrasladoRequested(idTraslado: t.id, motivoCancelacion: r.motivoCancelacion));
    }
  }

  /// Estados desde los que un traslado se puede reactivar
  static const Set<String> estadosReactivables = <String>{'cancelado', 'anulado', 'no_realizado'};

  static bool esReactivable(TrasladoEntity t) => estadosReactivables.contains(t.estado);

  /// Devuelve un traslado cancelado/anulado a "pendiente" sin conductor ni
  /// vehículo, para volver a asignarlo desde la planificación
  Future<void> reactivar(TrasladoEntity t) async {
    if (!esReactivable(t)) {
      return;
    }
    final String nombre = paciente(t);
    final bool? confirmado = await showSimpleConfirmationDialog(
      context: context,
      title: 'Reactivar traslado',
      message: '¿Deseas reactivar el traslado${nombre.isEmpty ? '' : ' de $nombre'}?\n\n'
          'Volverá a estado "Pendiente" sin conductor ni vehículo, listo para asignarlo de nuevo.',
      confirmText: 'Reactivar',
      icon: Icons.restore,
      iconColor: AppColors.success,
      confirmButtonColor: AppColors.success,
    );
    if (confirmado == true && context.mounted) {
      _bloc.add(TraficoDiarioEvent.desasignarConductorRequested(idTraslado: t.id));
    }
  }

  Future<void> historial(TrasladoEntity t) =>
      HistorialEstadosDialog.show(context: context, idTraslado: t.id, pacienteNombre: paciente(t));
}
