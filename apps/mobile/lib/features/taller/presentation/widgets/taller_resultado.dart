import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/dialogs/dialogs.dart';

/// Diálogo de resultado de una acción del taller (éxito o error con el mensaje de la BD)
Future<void> resultadoTaller(
  BuildContext context, {
  required bool ok,
  required String titulo,
  required String mensaje,
  String? error,
}) {
  return showProfessionalResultDialog(
    context,
    title: ok ? titulo : 'No se ha podido guardar',
    message: ok ? mensaje : error ?? 'No se ha podido guardar el cambio.',
    icon: ok ? Icons.check_circle_outline : Icons.error_outline,
    iconColor: ok ? AppColors.success : AppColors.error,
  );
}
