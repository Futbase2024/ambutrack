import 'package:material_ui/material_ui.dart';

import 'dialogo_base_stitch.dart';

/// Diálogo profesional de confirmación (estilo Stitch).
///
/// - barrierDismissible: false (no se cierra tocando fuera)
/// - Devuelve `true` al confirmar y `false` al cancelar
///
/// Uso:
/// ```dart
/// final confirmed = await showProfessionalConfirmDialog(
///   context,
///   title: '¿Cancelar solicitud?',
///   message: 'Esta acción anulará tu petición de vacaciones pendiente.',
///   icon: Icons.warning_rounded,
///   iconColor: AppColors.error,
///   confirmLabel: 'Sí, cancelar',
///   cancelLabel: 'Volver',
/// );
/// ```
Future<bool?> showProfessionalConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  required IconData icon,
  required Color iconColor,
  String? cancelLabel,
}) {
  return showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => DialogoBaseStitch(
      icon: icon,
      iconColor: iconColor,
      title: title,
      message: message,
      actions: <Widget>[
        if (cancelLabel != null)
          BotonDialogoSecundario(
            label: cancelLabel,
            onPressed: () => Navigator.of(dialogContext).pop(false),
          ),
        BotonDialogoPrincipal(
          label: confirmLabel,
          color: iconColor,
          onPressed: () => Navigator.of(dialogContext).pop(true),
        ),
      ],
    ),
  );
}
