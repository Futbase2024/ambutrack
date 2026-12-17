import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/dialogs/confirmation_dialog.dart';
import 'package:ambutrack_web/core/widgets/dialogs/result_dialog.dart';
import 'package:ambutrack_web/features/taller/presentation/bloc/alertas_mantenimiento_event.dart';
import 'package:ambutrack_web/features/taller/presentation/bloc/alertas_mantenimiento_state.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/alertas/alerta_gestion_dialog.dart';
import 'package:flutter/material.dart';

/// Pide los datos de una acción masiva (confirmación o fecha de posposición) y
/// devuelve el evento a lanzar, o null si se cancela.
///
/// Las alertas se resuelven solas al recalcular cuando desaparece su causa; la
/// gestión manual es marcarlas como vistas o posponerlas.
Future<AlertasMantenimientoAccionMasivaRequested?> pedirAccionMasivaAlertas(
  BuildContext context, {
  required AccionAlertaMantenimiento accion,
  required List<String> ids,
}) async {
  if (accion == AccionAlertaMantenimiento.posponer) {
    final AlertaGestionResultado? datos = await showPosponerAlertasDialog(context, cantidad: ids.length);
    if (datos == null) {
      return null;
    }
    return AlertasMantenimientoAccionMasivaRequested(ids: ids, accion: accion, hasta: datos.hasta, nota: datos.nota);
  }
  final bool? ok = await showSimpleConfirmationDialog(
    context: context,
    title: 'Marcar como vistas',
    message: 'Se marcarán como vistas ${ids.length} alertas.\n\nVolverán a pendiente si empeoran.',
    confirmText: 'Marcar vistas',
    icon: Icons.done_all,
    iconColor: AppColors.primary,
    confirmButtonColor: AppColors.primary,
  );
  return ok == true ? AlertasMantenimientoAccionMasivaRequested(ids: ids, accion: accion) : null;
}

/// Muestra el resultado de una acción masiva (éxito o aviso con los fallos)
Future<void> mostrarResultadoAccionMasiva(BuildContext context, AlertasMantenimientoAccionMasivaResult r) {
  final String verbo = r.accion == AccionAlertaMantenimiento.posponer ? 'pospuestas' : 'marcadas como vistas';
  if (r.errores.isEmpty) {
    return showResultDialog(
      context: context,
      title: 'Alertas actualizadas',
      message: '${r.aplicadas} alertas $verbo.',
      type: ResultType.success,
      durationMs: 1800,
    );
  }
  return showResultDialog(
    context: context,
    title: r.aplicadas == 0 ? 'No se pudo actualizar ninguna alerta' : 'Algunas alertas no se actualizaron',
    message: '${r.aplicadas} alertas $verbo; ${r.errores.length} con error.',
    details: r.errores.toSet().join('\n'),
    type: r.aplicadas == 0 ? ResultType.error : ResultType.warning,
  );
}
