import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../tipo_checklist_selector.dart';

/// Cabecera fija del formulario: selector de tipo + barra de progreso
class ChecklistProgresoHeader extends StatelessWidget {
  const ChecklistProgresoHeader({
    super.key,
    required this.tipoSeleccionado,
    required this.onTipoChanged,
    required this.itemsCompletados,
    required this.totalItems,
  });

  final TipoChecklist tipoSeleccionado;
  final ValueChanged<TipoChecklist> onTipoChanged;
  final int itemsCompletados;
  final int totalItems;

  @override
  Widget build(BuildContext context) {
    final double progreso = totalItems > 0 ? itemsCompletados / totalItems : 0.0;
    final Color colorProgreso = progreso == 1.0 ? AppColors.success : AppColors.primary;

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.all(AppSizes.paddingMedium),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TipoChecklistSelector(tipoSeleccionado: tipoSeleccionado, onTipoChanged: onTipoChanged),
          const SizedBox(height: AppSizes.spacingMedium),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Progreso: $itemsCompletados/$totalItems items',
                      style: AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.w600, color: AppColors.gray700),
                    ),
                    const SizedBox(height: AppSizes.spacingSmall),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppSizes.paddingXSmall),
                      child: LinearProgressIndicator(
                        value: progreso,
                        backgroundColor: AppColors.gray200,
                        valueColor: AlwaysStoppedAnimation<Color>(colorProgreso),
                        minHeight: 8,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSizes.spacingMedium),
              Text(
                '${(progreso * 100).toInt()}%',
                style: AppTextStyles.titleSmall.copyWith(color: colorProgreso),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
