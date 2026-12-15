import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/dialogs/confirmation_dialog.dart';
import 'package:ambutrack_web/core/widgets/dialogs/result_dialog.dart';
import 'package:ambutrack_web/features/trafico_diario/data/repositories/incidencias_servicio_repository_impl.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/cubit/incidencias_servicio_cubit.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/detalle_traslado/detalle_comunes.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/detalle_traslado/detalle_incidencia_acciones.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/detalle_traslado/detalle_incidencia_item.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/incidencias/gestionar_incidencia_dialog.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/incidencias/registrar_incidencia_dialog.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Sección "INCIDENCIAS DEL SERVICIO" del detalle del traslado.
///
/// Historial de `traslados_incidencias` del traslado (registro permanente:
/// nunca se borran). Coordinación puede registrar, editar y gestionar las
/// pendientes, cerrarlas como registradas por error o revertir una decisión.
class DetalleIncidenciasSection extends StatefulWidget {
  const DetalleIncidenciasSection({required this.trasladoId, this.permiteRegistrar = false, super.key});

  final String trasladoId;

  /// `false` si el traslado está cerrado (finalizado, cancelado...)
  final bool permiteRegistrar;

  @override
  State<DetalleIncidenciasSection> createState() => _DetalleIncidenciasSectionState();
}

class _DetalleIncidenciasSectionState extends State<DetalleIncidenciasSection> {
  final IncidenciasServicioCubit _cubit = IncidenciasServicioCubit(IncidenciasServicioRepositoryImpl());
  late Future<List<IncidenciaTrasladoEntity>> _future = _cargar();

  late final DetalleIncidenciaCallbacks _callbacks = DetalleIncidenciaCallbacks(
    onGestionar: _gestionar,
    onEditar: _editar,
    onMarcarError: _marcarError,
    onRevertir: _revertir,
  );

  Future<List<IncidenciaTrasladoEntity>> _cargar() => _cubit.repository.getByTraslado(widget.trasladoId);

  void _recargar() {
    if (mounted) {
      setState(() => _future = _cargar());
    }
  }

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  Future<void> _gestionar(IncidenciaTrasladoEntity incidencia) async {
    await showGestionarIncidenciaDialog(context: context, incidencia: incidencia, cubit: _cubit);
    _recargar();
  }

  Future<void> _editar(IncidenciaTrasladoEntity incidencia) async {
    final IncidenciaRegistrada? r = await showRegistrarIncidenciaDialog(
      context: context,
      trasladoId: widget.trasladoId,
      cubit: _cubit,
      incidencia: incidencia,
    );
    if (r != null) {
      _recargar();
    }
  }

  Future<void> _registrar() async {
    final IncidenciaRegistrada? r =
        await showRegistrarIncidenciaDialog(context: context, trasladoId: widget.trasladoId, cubit: _cubit);
    if (r == null || !mounted) {
      return;
    }
    final List<IncidenciaTrasladoEntity> lista = await _cargar();
    if (!mounted) {
      return;
    }
    setState(() => _future = Future<List<IncidenciaTrasladoEntity>>.value(lista));
    final IncidenciaTrasladoEntity? nueva = lista.where((IncidenciaTrasladoEntity i) => i.id == r.id).firstOrNull;
    if (r.gestionarAhora && nueva != null) {
      await _gestionar(nueva);
      return;
    }
    await showResultDialog(
      context: context,
      title: 'Incidencia registrada',
      message: 'Queda pendiente. Puedes gestionarla desde aquí o desde Incidencias de servicio.',
      type: ResultType.success,
    );
  }

  Future<void> _marcarError(IncidenciaTrasladoEntity incidencia) async {
    final bool avisa = incidencia.pendiente && !incidencia.registradaPorCoordinacion;
    final bool? ok = await showSimpleConfirmationDialog(
      context: context,
      title: 'Registrada por error',
      message: 'La incidencia "${incidencia.mensaje}" se cerrará sin cambiar el traslado.\n\n'
          'No se borra: quedará en el historial como "Registrada por error"'
          '${avisa ? ' y se avisará al conductor.' : '.'}',
      confirmText: 'Marcar como error',
      icon: Icons.do_not_disturb_on_outlined,
      iconColor: AppColors.warning,
      confirmButtonColor: AppColors.warning,
    );
    if (ok != true || !mounted) {
      return;
    }
    await _ejecutar('No se pudo cerrar la incidencia', () => _cubit.marcarComoError(incidencia: incidencia));
  }

  Future<void> _revertir(IncidenciaTrasladoEntity incidencia) async {
    final int afectados = incidencia.trasladosAfectados.length;
    final bool? ok = await showConfirmationDialog(
      context: context,
      title: 'Revertir decisión',
      message: 'Se deshará el cambio en el traslado y la incidencia volverá a quedar pendiente '
          'para que decidas de nuevo.',
      confirmText: 'Revertir',
      itemDetails: <String, String>{
        'Incidencia': incidencia.mensaje,
        'Decisión': incidencia.resolucion?.label ?? '-',
        'Traslados afectados': '$afectados',
      },
      warningMessage: 'Si algún traslado se ha modificado después (reactivado, reasignado...), '
          'ese no se tocará. Se avisará al conductor.',
      icon: Icons.undo_rounded,
      iconColor: AppColors.info,
      confirmButtonColor: AppColors.info,
    );
    if (ok != true || !mounted) {
      return;
    }
    await _ejecutar('No se pudo revertir', () async {
      final ({int restaurados, int omitidos}) r = await _cubit.revertir(incidencia: incidencia);
      if (!mounted) {
        return;
      }
      await showResultDialog(
        context: context,
        title: 'Decisión revertida',
        message: 'Traslados restaurados: ${r.restaurados}.'
            '${r.omitidos > 0 ? '\nNo restaurados (se habían modificado después): ${r.omitidos}.' : ''}'
            '\n\nLa incidencia vuelve a estar pendiente.',
        type: r.omitidos > 0 ? ResultType.warning : ResultType.success,
      );
    });
  }

  /// Ejecuta una acción, recarga el historial y muestra el error si falla
  Future<void> _ejecutar(String tituloError, Future<void> Function() accion) async {
    try {
      await accion();
      _recargar();
    } catch (e) {
      debugPrint('❌ DetalleIncidencias: $e');
      if (!mounted) {
        return;
      }
      await showResultDialog(
        context: context,
        title: tituloError,
        message: e is PostgrestException ? e.message : 'Error inesperado. Inténtalo de nuevo.',
        type: ResultType.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<IncidenciaTrasladoEntity>>(
      future: _future,
      builder: (BuildContext context, AsyncSnapshot<List<IncidenciaTrasladoEntity>> snapshot) {
        final List<IncidenciaTrasladoEntity> incidencias = snapshot.data ?? <IncidenciaTrasladoEntity>[];
        if (snapshot.hasError) {
          debugPrint('❌ DetalleIncidencias: ${snapshot.error}');
        }
        if (incidencias.isEmpty && !widget.permiteRegistrar) {
          return const SizedBox.shrink();
        }
        final bool hayPendiente = incidencias.any((IncidenciaTrasladoEntity i) => i.pendiente);
        return Padding(
          padding: const EdgeInsets.only(top: 10),
          child: DetalleSeccion(
            titulo: 'INCIDENCIAS DEL SERVICIO (${incidencias.length})',
            icono: Icons.report_problem_outlined,
            color: AppColors.warning,
            accion: widget.permiteRegistrar && !hayPendiente && snapshot.hasData
                ? RegistrarIncidenciaBoton(onPressed: _registrar)
                : null,
            child: incidencias.isEmpty
                ? const _SinIncidencias()
                : Column(
                    children: <Widget>[
                      for (int i = 0; i < incidencias.length; i++) ...<Widget>[
                        if (i > 0) const Divider(height: 16, color: AppColors.gray200),
                        DetalleIncidenciaItem(incidencia: incidencias[i], callbacks: _callbacks),
                      ],
                    ],
                  ),
          ),
        );
      },
    );
  }
}

class _SinIncidencias extends StatelessWidget {
  const _SinIncidencias();

  @override
  Widget build(BuildContext context) {
    return Text(
      'Sin incidencias. Si llega un aviso (hospital, familia...), regístralo con "Registrar".',
      style: GoogleFonts.inter(fontSize: 11, color: AppColors.gray500),
    );
  }
}
