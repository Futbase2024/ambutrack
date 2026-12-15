import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/dialogs/confirmation_dialog.dart';
import 'package:ambutrack_web/features/ausencias/domain/repositories/ausencia_repository.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// Antes de aprobar una ausencia o vacaciones, avisa de los turnos que se anularán.
///
/// Al quedar aprobada, la base de datos (trigger `fn_ausencia_anula_turnos`) anula
/// los turnos no iniciados de [idPersonal] entre [desde] y [hasta].
/// Devuelve true si se puede seguir: no hay turnos afectados o el usuario confirma.
/// Si no se pueden contar, deja seguir (el trigger hará la anulación igualmente).
Future<bool> confirmarAnulacionTurnos(
  BuildContext context, {
  required String idPersonal,
  required DateTime desde,
  required DateTime hasta,
}) async {
  int turnos;
  try {
    turnos = await getIt<AusenciaRepository>().contarTurnosQueAnula(idPersonal: idPersonal, desde: desde, hasta: hasta);
  } catch (e) {
    debugPrint('⚠️ No se pudieron contar los turnos a anular: $e');
    return true;
  }
  if (turnos == 0 || !context.mounted) {
    return true;
  }
  final DateFormat f = DateFormat('dd/MM/yyyy');
  final String periodo = hasta.year >= AusenciaEntity.fechaFinIndefinida.year
      ? 'desde el ${f.format(desde)} (hasta el alta)'
      : (desde == hasta ? 'el ${f.format(desde)}' : 'del ${f.format(desde)} al ${f.format(hasta)}');
  final bool? ok = await showSimpleConfirmationDialog(
    context: context,
    title: 'Se anularán $turnos ${turnos == 1 ? 'turno' : 'turnos'}',
    message:
        'Esta persona tiene $turnos ${turnos == 1 ? 'turno asignado' : 'turnos asignados'} $periodo.\n\n'
        'Al aprobar, se quitarán del cuadrante (quedan anotados como anulados). '
        'Los turnos ya iniciados no se tocan.',
    confirmText: 'Aprobar y anular',
    icon: Icons.event_busy_outlined,
    iconColor: AppColors.warning,
    confirmButtonColor: AppColors.warning,
  );
  return ok ?? false;
}
