import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import '../../../../../core/theme/app_text_styles.dart';

/// Selector de resultado (Presente / Ausente / No Aplica).
class ResultadoSelector extends StatelessWidget {
  const ResultadoSelector({super.key, required this.seleccionado, required this.onChanged});

  final ResultadoItem seleccionado;
  final ValueChanged<ResultadoItem> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ResultadoOption(
          label: 'Presente',
          icon: Icons.check_circle,
          color: AppColors.success,
          isSelected: seleccionado == ResultadoItem.presente,
          onTap: () => onChanged(ResultadoItem.presente),
        ),
        const SizedBox(height: AppSizes.spacingSmall),
        ResultadoOption(
          label: 'Ausente',
          icon: Icons.cancel,
          color: AppColors.error,
          isSelected: seleccionado == ResultadoItem.ausente,
          onTap: () => onChanged(ResultadoItem.ausente),
        ),
        const SizedBox(height: AppSizes.spacingSmall),
        ResultadoOption(
          label: 'No Aplica',
          icon: Icons.remove_circle,
          color: AppColors.gray500,
          isSelected: seleccionado == ResultadoItem.noAplica,
          onTap: () => onChanged(ResultadoItem.noAplica),
        ),
      ],
    );
  }
}

/// Opción individual de resultado.
class ResultadoOption extends StatelessWidget {
  const ResultadoOption({
    super.key,
    required this.label,
    required this.icon,
    required this.color,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected ? color.withValues(alpha: 0.1) : AppColors.gray50,
          border: Border.all(color: isSelected ? color : AppColors.gray300, width: isSelected ? 2 : 1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Icon(icon, color: isSelected ? color : AppColors.gray600, size: 24),
            const SizedBox(width: 12),
            Text(
              label,
              style: AppTextStyles.body.copyWith(
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: isSelected ? color : AppColors.gray700,
              ),
            ),
            const Spacer(),
            if (isSelected) Icon(Icons.check, color: color, size: 20),
          ],
        ),
      ),
    );
  }
}
