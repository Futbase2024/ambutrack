import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_sizes.dart';
import '../../theme/app_text_styles.dart';

/// Diálogo de carga bloqueante con el estilo de los diálogos profesionales
///
/// Devuelve una función para cerrarlo de forma segura (aunque el widget que lo
/// abrió ya se haya desmontado).
VoidCallback showProfessionalLoadingDialog(
  BuildContext context, {
  required String title,
  String? message,
  Color color = AppColors.primary,
}) {
  final NavigatorState navigator = Navigator.of(context, rootNavigator: true);
  bool abierto = true;

  showDialog<void>(
    context: context,
    barrierDismissible: false,
    useRootNavigator: true,
    builder: (_) => PopScope(
      canPop: false,
      child: _LoadingDialog(title: title, message: message, color: color),
    ),
  ).whenComplete(() => abierto = false);

  return () {
    if (abierto && navigator.mounted && navigator.canPop()) {
      abierto = false;
      navigator.pop();
    }
  };
}

class _LoadingDialog extends StatelessWidget {
  const _LoadingDialog({required this.title, required this.color, this.message});

  final String title;
  final String? message;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.radiusLarge)),
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.paddingLarge),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            SizedBox(
              width: 56,
              height: 56,
              child: CircularProgressIndicator(strokeWidth: 4, color: color),
            ),
            const SizedBox(height: AppSizes.spacingLarge),
            Text(title, style: AppTextStyles.titleSmall, textAlign: TextAlign.center),
            if (message != null) ...<Widget>[
              const SizedBox(height: AppSizes.spacingSmall),
              Text(message!, style: AppTextStyles.bodySmall, textAlign: TextAlign.center),
            ],
          ],
        ),
      ),
    );
  }
}
