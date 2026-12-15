import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/dialogs/confirmation_dialog.dart';
import 'package:ambutrack_web/core/widgets/dialogs/result_dialog.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/data/services/repetir_turno_service.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/domain/repeticion/repetir_turno.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/widgets/repeticion/repeticion_creada_dialog.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/widgets/repeticion/repetir_turno_dialog.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Repetir un turno: el usuario elige periodo, días de la semana y festivos;
/// se muestra un resumen, se crean los turnos y se ofrece "Deshacer".
/// `onCreado` se llama tras crear o deshacer (para refrescar la pantalla).
abstract final class RepetirTurnoAccion {
  static Future<void> ejecutar(BuildContext context, TurnoEntity turno, {required VoidCallback onCreado}) async {
    final RepetirTurnoService service = RepetirTurnoService();
    // La celda puede reconstruirse al refrescar: los diálogos finales van sobre el navegador
    final BuildContext raiz = Navigator.of(context, rootNavigator: true).context;
    try {
      final OpcionesRepeticion? opciones = await showRepetirTurnoDialog(context: context, turno: turno);
      if (opciones == null || !context.mounted) {
        return;
      }
      final PlanRepeticion plan = await service.planificar(turno, opciones);
      if (!context.mounted || !await _confirmar(context, turno, opciones, plan)) {
        return;
      }
      final List<String> creados = await service.crear(plan);
      onCreado();
      if (!raiz.mounted) {
        return;
      }
      final bool deshacer = await showRepeticionCreadaDialog(context: raiz, creados: creados.length);
      if (deshacer && raiz.mounted) {
        await _deshacer(raiz, service, creados, onCreado);
      }
    } catch (e) {
      debugPrint('❌ Repetir turno: $e');
      if (raiz.mounted) {
        await _resultado(raiz, 'Error al repetir el turno', '$e', ResultType.error);
      }
    }
  }

  /// Resumen antes de crear; sin días libres solo informa y devuelve false
  static Future<bool> _confirmar(
    BuildContext context,
    TurnoEntity turno,
    OpcionesRepeticion opciones,
    PlanRepeticion plan,
  ) async {
    if (plan.turnos.isEmpty) {
      await _resultado(context, 'Nada que repetir', _resumenOmitidos(plan, sinDias: true), ResultType.info);
      return false;
    }
    final bool? ok = await showSimpleConfirmationDialog(
      context: context,
      title: 'Repetir turno',
      message: _mensajeConfirmacion(turno, opciones, plan),
      confirmText: 'Crear ${plan.turnos.length} turnos',
      icon: Icons.event_repeat,
      iconColor: AppColors.primary,
      confirmButtonColor: AppColors.primary,
    );
    return ok ?? false;
  }

  static Future<void> _deshacer(
    BuildContext raiz,
    RepetirTurnoService service,
    List<String> ids,
    VoidCallback onHecho,
  ) async {
    await service.deshacer(ids);
    onHecho();
    if (raiz.mounted) {
      final String mensaje = 'Se han eliminado los ${ids.length} turnos creados.';
      await _resultado(raiz, 'Repetición deshecha', mensaje, ResultType.info);
    }
  }

  static String _mensajeConfirmacion(TurnoEntity turno, OpcionesRepeticion opciones, PlanRepeticion plan) {
    final DateFormat f = DateFormat('d MMM', 'es_ES');
    final String rango = '${f.format(opciones.desde)} – ${f.format(opciones.hasta)}';
    final String omitidos = _resumenOmitidos(plan);
    return '${turno.nombrePersonal}\n'
        '${turno.horaInicio} - ${turno.horaFin} · ${_textoDias(opciones.diasSemana)} ($rango)\n\n'
        'Se crearán ${plan.turnos.length} turnos.'
        '${omitidos.isEmpty ? '' : '\n\n$omitidos'}';
  }

  static String _resumenOmitidos(PlanRepeticion plan, {bool sinDias = false}) {
    return <String>[
      if (sinDias) 'No hay días libres en el periodo elegido para repetir el turno.',
      if (plan.festivos.isNotEmpty) 'Festivos omitidos: ${plan.festivos.join(', ')}',
      if (plan.ocupados > 0) 'Días que ya tienen turno: ${plan.ocupados}',
      if (plan.ausencias > 0) 'Días con ausencia o vacaciones: ${plan.ausencias}',
      if (plan.sinVehiculo > 0) 'Días sin vehículo (ya asignado a otra persona): ${plan.sinVehiculo}',
    ].join('\n');
  }

  /// "de lunes a viernes", "todos los días" o "L, X, V"
  static String _textoDias(Set<int> dias) {
    if (dias.length == 7) {
      return 'todos los días';
    }
    if (dias.length == 5 && dias.containsAll(OpcionesRepeticion.laborables)) {
      return 'de lunes a viernes';
    }
    const List<String> letras = <String>['L', 'M', 'X', 'J', 'V', 'S', 'D'];
    return (dias.toList()..sort()).map((int d) => letras[d - 1]).join(', ');
  }

  static Future<void> _resultado(BuildContext context, String titulo, String mensaje, ResultType tipo) {
    return showResultDialog(context: context, title: titulo, message: mensaje, type: tipo);
  }
}
