import 'package:material_ui/material_ui.dart';

import 'dialogo_base_stitch.dart';

/// Diálogo profesional de resultado (éxito, error, info, advertencia), estilo Stitch.
///
/// - barrierDismissible: false (no se cierra tocando fuera)
/// - Botón de acción a todo el ancho
/// - [actionColor] permite un botón de distinto color que el icono
///   (p. ej. error en rojo con botón "Reintentar" en azul)
///
/// Uso:
/// ```dart
/// await showProfessionalResultDialog(
///   context,
///   title: 'Checklist enviado',
///   message: 'La revisión diaria se ha guardado correctamente.',
///   icon: Icons.check_circle_rounded,
///   iconColor: AppColors.success,
/// );
/// ```
Future<void> showProfessionalResultDialog(
  BuildContext context, {
  required String title,
  required String message,
  required IconData icon,
  required Color iconColor,
  String actionLabel = 'Entendido',
  Color? actionColor,
  VoidCallback? onClose,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => DialogoBaseStitch(
      icon: icon,
      iconColor: iconColor,
      title: title,
      message: message,
      actions: <Widget>[
        BotonDialogoPrincipal(
          label: actionLabel,
          color: actionColor ?? iconColor,
          onPressed: () {
            Navigator.of(dialogContext).pop();
            onClose?.call();
          },
        ),
      ],
    ),
  );
}
