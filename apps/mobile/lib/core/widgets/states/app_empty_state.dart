import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_sizes.dart';
import '../../theme/app_text_styles.dart';

/// Estado vacío común (lista sin elementos)
///
/// Es desplazable para que funcione dentro de un `RefreshIndicator`.
class AppEmptyState extends StatelessWidget {
  const AppEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSizes.paddingXLarge),
              child: _Contenido(
                icon: icon,
                title: title,
                message: message,
                actionLabel: actionLabel,
                onAction: onAction,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Contenido extends StatelessWidget {
  const _Contenido({
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          padding: const EdgeInsets.all(AppSizes.paddingLarge),
          decoration: const BoxDecoration(color: AppColors.gray100, shape: BoxShape.circle),
          child: Icon(icon, size: 48, color: AppColors.gray400),
        ),
        const SizedBox(height: AppSizes.spacingMedium),
        Text(title, style: AppTextStyles.titleSmall, textAlign: TextAlign.center),
        if (message != null) ...<Widget>[
          const SizedBox(height: AppSizes.spacingSmall),
          Text(message!, style: AppTextStyles.bodySmall, textAlign: TextAlign.center),
        ],
        if (actionLabel != null && onAction != null) ...<Widget>[
          const SizedBox(height: AppSizes.spacingLarge),
          OutlinedButton.icon(
            onPressed: onAction,
            icon: const Icon(Icons.refresh),
            label: Text(actionLabel!),
            style: OutlinedButton.styleFrom(minimumSize: const Size(160, 48)),
          ),
        ],
      ],
    );
  }
}
