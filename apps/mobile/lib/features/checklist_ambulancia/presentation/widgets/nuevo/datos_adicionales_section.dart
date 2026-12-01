import 'package:flutter/material.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import '../../../../../core/theme/app_text_styles.dart';

/// Sección de datos adicionales del checklist (kilometraje y observaciones)
class DatosAdicionalesSection extends StatelessWidget {
  const DatosAdicionalesSection({
    super.key,
    required this.kilometrajeController,
    required this.observacionesController,
  });

  final TextEditingController kilometrajeController;
  final TextEditingController observacionesController;

  @override
  Widget build(BuildContext context) {
    final OutlineInputBorder borde = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
    );

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        side: const BorderSide(color: AppColors.gray200, width: 1),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.paddingMedium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Datos Adicionales', style: AppTextStyles.subtitle.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: AppSizes.spacingMedium),
            TextField(
              controller: kilometrajeController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Kilometraje *',
                hintText: 'Ej: 45230',
                border: borde,
                prefixIcon: const Icon(Icons.speed),
              ),
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: AppSizes.spacingMedium),
            TextField(
              controller: observacionesController,
              decoration: InputDecoration(
                labelText: 'Observaciones generales (opcional)',
                hintText: 'Añade comentarios adicionales...',
                border: borde,
                prefixIcon: const Icon(Icons.comment),
              ),
              maxLines: 3,
              textInputAction: TextInputAction.done,
            ),
          ],
        ),
      ),
    );
  }
}
