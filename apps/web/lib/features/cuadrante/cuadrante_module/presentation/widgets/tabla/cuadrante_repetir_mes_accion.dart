import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/dialogs/confirmation_dialog.dart';
import 'package:ambutrack_web/core/widgets/dialogs/result_dialog.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/data/services/repetir_turno_mes_service.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/domain/repeticion/repetir_turno_mes.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/widgets/tabla/repeticion_creada_dialog.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// "Repetir en el mes": copia un turno a los días laborables (lunes a viernes,
/// sin festivos) que quedan del mes, saltando días con turno o ausencia.
/// `onCreado` se llama tras crear o deshacer (para refrescar la pantalla).
/// El resultado ofrece "Deshacer", que da de baja los turnos recién creados.
abstract final class CuadranteRepetirMesAccion {
  static Future<void> ejecutar(BuildContext context, TurnoEntity turno, {required VoidCallback onCreado}) async {
    final RepetirTurnoMesService service = RepetirTurnoMesService();
    // La celda puede reconstruirse al refrescar: los diálogos finales van sobre el navegador
    final BuildContext raiz = Navigator.of(context, rootNavigator: true).context;
    try {
      final PlanRepeticionMes plan = await service.planificar(turno);
      if (!context.mounted) {
        return;
      }
      if (plan.turnos.isEmpty) {
        return await _resultado(context, 'Nada que repetir', _resumenOmitidos(plan, sinDias: true), ResultType.info);
      }
      final bool? ok = await showSimpleConfirmationDialog(
        context: context,
        title: 'Repetir turno en el mes',
        message: _mensajeConfirmacion(turno, plan),
        confirmText: 'Crear ${plan.turnos.length} turnos',
        icon: Icons.event_repeat,
        iconColor: AppColors.primary,
        confirmButtonColor: AppColors.primary,
      );
      if (!(ok ?? false)) {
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
      debugPrint('❌ Repetir turno en el mes: $e');
      if (raiz.mounted) {
        await _resultado(raiz, 'Error al repetir el turno', '$e', ResultType.error);
      }
    }
  }

  static Future<void> _deshacer(
    BuildContext raiz,
    RepetirTurnoMesService service,
    List<String> ids,
    VoidCallback onHecho,
  ) async {
    await service.deshacer(ids);
    onHecho();
    if (raiz.mounted) {
      await _resultado(raiz, 'Repetición deshecha', 'Se han eliminado los ${ids.length} turnos creados.', ResultType.info);
    }
  }

  static String _mensajeConfirmacion(TurnoEntity turno, PlanRepeticionMes plan) {
    final DateFormat f = DateFormat('d MMM', 'es_ES');
    final String rango = '${f.format(plan.turnos.first.fechaInicio.toLocal())} – '
        '${f.format(plan.turnos.last.fechaInicio.toLocal())}';
    final String omitidos = _resumenOmitidos(plan);
    return '${turno.nombrePersonal}\n'
        '${turno.horaInicio} - ${turno.horaFin} · de lunes a viernes ($rango)\n\n'
        'Se crearán ${plan.turnos.length} turnos.'
        '${omitidos.isEmpty ? '' : '\n\n$omitidos'}';
  }

  static String _resumenOmitidos(PlanRepeticionMes plan, {bool sinDias = false}) {
    return <String>[
      if (sinDias) 'No quedan días laborables libres este mes para repetir el turno.',
      if (plan.festivos.isNotEmpty) 'Festivos omitidos: ${plan.festivos.join(', ')}',
      if (plan.ocupados > 0) 'Días que ya tienen turno: ${plan.ocupados}',
      if (plan.ausencias > 0) 'Días con ausencia o vacaciones: ${plan.ausencias}',
      if (plan.sinVehiculo > 0) 'Días sin vehículo (ya asignado a otra persona): ${plan.sinVehiculo}',
    ].join('\n');
  }

  static Future<void> _resultado(BuildContext context, String titulo, String mensaje, ResultType tipo) {
    return showResultDialog(context: context, title: titulo, message: mensaje, type: tipo);
  }
}
