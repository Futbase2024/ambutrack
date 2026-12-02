import 'package:flutter/material.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import '../../../../../core/theme/app_text_styles.dart';

/// Tarjeta de sección del detalle del traslado (título con icono + contenido)
class DetalleSeccion extends StatelessWidget {
  const DetalleSeccion({
    super.key,
    required this.icon,
    required this.titulo,
    required this.child,
    this.color = AppColors.gray700,
  });

  final IconData icon;
  final String titulo;
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(AppSizes.paddingMedium, 12, AppSizes.paddingMedium, 0),
      padding: const EdgeInsets.all(AppSizes.paddingMedium + 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        border: Border.all(color: color.withValues(alpha: 0.3), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                padding: const EdgeInsets.all(AppSizes.paddingSmall),
                decoration: BoxDecoration(color: color.withValues(alpha: 0.1), shape: BoxShape.circle),
                child: Icon(icon, size: 20, color: color),
              ),
              const SizedBox(width: 12),
              Text(titulo, style: AppTextStyles.overline.copyWith(fontSize: 13, color: color)),
            ],
          ),
          const SizedBox(height: AppSizes.spacingMedium),
          child,
        ],
      ),
    );
  }
}

/// Fila icono + etiqueta + valor
class DetalleDato extends StatelessWidget {
  const DetalleDato({super.key, required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(icon, size: 18, color: AppColors.gray500),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(label, style: AppTextStyles.caption),
              const SizedBox(height: 3),
              Text(value, style: AppTextStyles.body),
            ],
          ),
        ),
      ],
    );
  }
}
