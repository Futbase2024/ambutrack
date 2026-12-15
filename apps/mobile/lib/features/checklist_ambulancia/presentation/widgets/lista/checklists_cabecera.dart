import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';

/// Cabecera fija blanca: atrás, "Checklists" y la ambulancia
class ChecklistsCabecera extends StatelessWidget {
  const ChecklistsCabecera({super.key, this.matricula});

  final String? matricula;

  @override
  Widget build(BuildContext context) {
    final String? m = matricula;
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surfaceCard,
        border: Border(bottom: BorderSide(color: AppColors.outline)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 16, 12),
          child: Row(
            children: <Widget>[
              IconButton(
                onPressed: () => context.pop(),
                icon: const Icon(Icons.arrow_back, color: AppColors.onSurface),
                tooltip: 'Volver a Mi vehículo',
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('Checklists', style: AppTextStyles.title.copyWith(color: AppColors.onSurface)),
                    if (m != null)
                      Text(
                        'Ambulancia $m',
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.onSurfaceMuted,
                          fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
