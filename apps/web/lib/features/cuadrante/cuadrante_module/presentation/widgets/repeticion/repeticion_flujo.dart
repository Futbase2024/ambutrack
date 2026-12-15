import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/dialogs/confirmation_dialog.dart';
import 'package:ambutrack_web/core/widgets/dialogs/result_dialog.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/data/services/repetir_turno_service.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/domain/repeticion/repetir_turno.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/widgets/repeticion/repeticion_creada_dialog.dart';
import 'package:material_ui/material_ui.dart';

/// Pasos comunes de repetir un turno y copiar semanas:
/// resumen → crear → resultado con "Deshacer"
abstract final class RepeticionFlujo {
  /// Muestra el resumen del [plan] y, si se confirma, crea los turnos y ofrece deshacerlos.
  /// [raiz] es un contexto que sobrevive al refresco (el del navegador raíz).
  static Future<void> confirmarYCrear({
    required BuildContext context,
    required BuildContext raiz,
    required RepetirTurnoService service,
    required PlanRepeticion plan,
    required String titulo,
    required String cabecera,
    required String tituloHecho,
    required VoidCallback onCambio,
  }) async {
    if (plan.turnos.isEmpty) {
      await resultado(context, 'Nada que crear', resumenOmitidos(plan, sinDias: true), ResultType.info);
      return;
    }
    final String omitidos = resumenOmitidos(plan);
    final bool? ok = await showSimpleConfirmationDialog(
      context: context,
      title: titulo,
      message: '$cabecera\n\nSe crearán ${plan.turnos.length} turnos.${omitidos.isEmpty ? '' : '\n\n$omitidos'}',
      confirmText: 'Crear ${plan.turnos.length} turnos',
      icon: Icons.event_repeat,
      iconColor: AppColors.primary,
      confirmButtonColor: AppColors.primary,
    );
    if (!(ok ?? false)) {
      return;
    }
    final List<String> creados = await service.crear(plan);
    onCambio();
    if (raiz.mounted) {
      await _ofrecerDeshacer(raiz, service, creados, tituloHecho, onCambio);
    }
  }

  static Future<void> _ofrecerDeshacer(
    BuildContext raiz,
    RepetirTurnoService service,
    List<String> creados,
    String titulo,
    VoidCallback onCambio,
  ) async {
    final bool deshacer = await showRepeticionCreadaDialog(context: raiz, creados: creados.length, titulo: titulo);
    if (!deshacer || !raiz.mounted) {
      return;
    }
    await service.deshacer(creados);
    onCambio();
    if (raiz.mounted) {
      await resultado(raiz, 'Deshecho', 'Se han eliminado los ${creados.length} turnos creados.', ResultType.info);
    }
  }

  /// Días saltados y por qué
  static String resumenOmitidos(PlanRepeticion plan, {bool sinDias = false}) {
    return <String>[
      if (sinDias) 'No hay días libres en el periodo elegido: no se crearía ningún turno.',
      if (plan.festivos.isNotEmpty) 'Festivos omitidos: ${plan.festivos.join(', ')}',
      if (plan.ocupados > 0) 'Turnos que ya existían (no se duplican): ${plan.ocupados}',
      if (plan.ausencias > 0) 'Días con ausencia o vacaciones: ${plan.ausencias}',
      if (plan.sinVehiculo > 0) 'Sin vehículo (ya asignado a otra persona ese día): ${plan.sinVehiculo}',
    ].join('\n');
  }

  static Future<void> resultado(BuildContext context, String titulo, String mensaje, ResultType tipo) {
    return showResultDialog(context: context, title: titulo, message: mensaje, type: tipo);
  }
}
