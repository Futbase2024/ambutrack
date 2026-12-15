import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';

/// Cabecera blanca fija de la pestaña "Mi vehículo"
class VehiculoCabecera extends StatelessWidget {
  const VehiculoCabecera({super.key});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surfaceCard,
        border: Border(bottom: BorderSide(color: AppColors.outline)),
      ),
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          width: double.infinity,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Text(
              'Mi vehículo',
              style: AppTextStyles.headline.copyWith(
                fontSize: 24,
                letterSpacing: -0.3,
                height: 30 / 24,
                color: AppColors.onSurface,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
