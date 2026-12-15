import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_sizes.dart';
import '../../theme/app_text_styles.dart';

/// Estado de error común con botón "Reintentar"
///
/// [message] debe venir ya traducido (ErrorMapper), nunca `e.toString()`.
class AppErrorState extends StatelessWidget {
  const AppErrorState({
    super.key,
    required this.message,
    this.title = 'No se pudieron cargar los datos',
    this.onRetry,
  });

  final String title;
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSizes.paddingXLarge),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              padding: const EdgeInsets.all(AppSizes.paddingLarge),
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.cloud_off_outlined, size: 48, color: AppColors.error),
            ),
            const SizedBox(height: AppSizes.spacingMedium),
            Text(title, style: AppTextStyles.titleSmall, textAlign: TextAlign.center),
            const SizedBox(height: AppSizes.spacingSmall),
            Text(message, style: AppTextStyles.bodySmall, textAlign: TextAlign.center),
            if (onRetry != null) ...<Widget>[
              const SizedBox(height: AppSizes.spacingLarge),
              ElevatedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Reintentar'),
                style: ElevatedButton.styleFrom(minimumSize: const Size(180, 52)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
