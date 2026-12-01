import 'package:flutter/material.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import '../../../../../core/theme/app_text_styles.dart';

/// Título de sección de la página de detalle de caducidad
class DetalleSeccionTitulo extends StatelessWidget {
  const DetalleSeccionTitulo(this.texto, {super.key});

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Text(
      texto,
      style: AppTextStyles.titleSmall.copyWith(letterSpacing: -0.5),
    );
  }
}

/// Campo de información (icono + etiqueta + valor)
class DetalleInfoField extends StatelessWidget {
  const DetalleInfoField({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.color = AppColors.gray900,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: AppSizes.iconSmall, color: AppColors.gray600),
            const SizedBox(width: 6),
            Text(label, style: AppTextStyles.caption),
          ],
        ),
        const SizedBox(height: AppSizes.spacingSmall),
        Text(
          value,
          style: AppTextStyles.titleSmall.copyWith(color: color, letterSpacing: -0.3),
        ),
      ],
    );
  }
}

/// Campo de información destacado dentro de una caja de color
class DetalleInfoFieldBoxed extends StatelessWidget {
  const DetalleInfoFieldBoxed({
    super.key,
    required this.label,
    required this.value,
    required this.unit,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final String unit;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSizes.paddingMedium),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        border: Border.all(color: color.withValues(alpha: 0.2), width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: AppSizes.iconSmall, color: color),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.w600, color: color),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                value,
                style: AppTextStyles.display.copyWith(
                  fontWeight: FontWeight.w700,
                  color: color,
                  height: 1.0,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(width: AppSizes.spacingXSmall),
              Padding(
                padding: const EdgeInsets.only(bottom: AppSizes.paddingXSmall),
                child: Text(
                  unit,
                  style: AppTextStyles.bodySmall.copyWith(
                    fontWeight: FontWeight.w600,
                    color: color.withValues(alpha: 0.7),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
