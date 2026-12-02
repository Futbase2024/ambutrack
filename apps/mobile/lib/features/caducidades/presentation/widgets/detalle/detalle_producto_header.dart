import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import '../../../../../core/theme/app_text_styles.dart';

/// Cabecera del detalle: categoría (badge), nombre y nombre comercial
class DetalleProductoHeader extends StatelessWidget {
  const DetalleProductoHeader({super.key, required this.item});

  final StockVehiculoEntity item;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.primary.withValues(alpha: 0.08),
            AppColors.primary.withValues(alpha: 0.03),
          ],
        ),
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.15), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (item.categoriaNombre != null) ...[
            _CategoriaBadge(nombre: item.categoriaNombre!),
            const SizedBox(height: AppSizes.spacingMedium),
          ],
          Text(
            item.productoNombre ?? 'Sin nombre',
            style: AppTextStyles.display.copyWith(height: 1.2, letterSpacing: -0.8),
          ),
          if (item.nombreComercial != null) ...[
            const SizedBox(height: AppSizes.spacingSmall),
            Text(
              item.nombreComercial!,
              style: AppTextStyles.subtitle.copyWith(
                fontWeight: FontWeight.w500,
                color: AppColors.gray600,
                height: 1.3,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Badge con el nombre de la categoría (ajustado al texto)
class _CategoriaBadge extends StatelessWidget {
  const _CategoriaBadge({required this.nombre});

  final String nombre;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: IntrinsicWidth(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.3),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Text(
            nombre,
            style: AppTextStyles.caption.copyWith(
              fontWeight: FontWeight.w700,
              color: Colors.white,
              letterSpacing: 0.5,
            ),
          ),
        ),
      ),
    );
  }
}
