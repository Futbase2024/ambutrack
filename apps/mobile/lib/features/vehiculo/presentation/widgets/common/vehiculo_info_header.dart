import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import '../../../../../core/theme/app_text_styles.dart';
import 'vehiculo_card_styles.dart';

/// Cabecera común con matrícula, marca y modelo del vehículo asignado.
///
/// [footer] permite añadir contenido extra bajo un divisor (p. ej. protocolo).
class VehiculoInfoHeader extends StatelessWidget {
  const VehiculoInfoHeader({super.key, required this.vehiculo, this.footer});

  final VehiculoEntity vehiculo;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: VehiculoCardStyles.sombraSuave,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            vehiculo.matricula,
            style: AppTextStyles.headline.copyWith(color: AppColors.primary),
          ),
          const SizedBox(height: AppSizes.spacingSmall),
          Text(
            '${vehiculo.marca} ${vehiculo.modelo}',
            style: AppTextStyles.body.copyWith(
              color: AppColors.gray700,
              fontWeight: FontWeight.w400,
            ),
          ),
          if (footer != null) ...[
            const SizedBox(height: AppSizes.spacingMedium),
            const Divider(height: 1),
            const SizedBox(height: AppSizes.spacingMedium),
            footer!,
          ],
        ],
      ),
    );
  }
}
