import 'package:flutter/material.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../common/vehiculo_card_styles.dart';

/// Resumen de caducidades: vencidos, por vencer y vigentes.
class CaducidadesResumen extends StatelessWidget {
  const CaducidadesResumen({
    super.key,
    required this.vencidos,
    required this.proximosAVencer,
    required this.vigentes,
  });

  final int vencidos;
  final int proximosAVencer;
  final int vigentes;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(AppSizes.paddingMedium),
      padding: const EdgeInsets.all(AppSizes.paddingMedium),
      decoration: VehiculoCardStyles.tarjeta(),
      child: Row(
        children: [
          Expanded(
            child: _ResumenItem(label: 'Vencidos', count: vencidos, color: AppColors.error, icon: Icons.error),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _ResumenItem(
              label: 'Por vencer',
              count: proximosAVencer,
              color: AppColors.warning,
              icon: Icons.warning_amber,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _ResumenItem(label: 'Vigentes', count: vigentes, color: AppColors.success, icon: Icons.check_circle),
          ),
        ],
      ),
    );
  }
}

class _ResumenItem extends StatelessWidget {
  const _ResumenItem({required this.label, required this.count, required this.color, required this.icon});

  final String label;
  final int count;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$label: $count',
      excludeSemantics: true,
      child: Column(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(color: color.withValues(alpha: 0.1), shape: BoxShape.circle),
            child: Center(child: Icon(icon, color: color, size: 24)),
          ),
          const SizedBox(height: AppSizes.spacingSmall),
          Text('$count', style: AppTextStyles.title.copyWith(color: color)),
          const SizedBox(height: 4),
          Text(
            label,
            style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.w400),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
