import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import '../../../../../core/theme/app_text_styles.dart';

/// Cabecera del diálogo de ubicación: tipo, fecha/hora y precisión GPS
class UbicacionFichajeHeader extends StatelessWidget {
  const UbicacionFichajeHeader({
    required this.esEntrada,
    required this.color,
    required this.fechaHora,
    required this.precision,
    super.key,
  });

  final bool esEntrada;
  final Color color;
  final DateTime fechaHora;
  final double precision;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
      ),
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: color.withValues(alpha: 0.2), shape: BoxShape.circle),
                child: Icon(esEntrada ? Icons.login : Icons.logout, color: color, size: AppSizes.iconMedium),
              ),
              const SizedBox(width: AppSizes.spacingMedium),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      esEntrada ? 'Ubicación de Entrada' : 'Ubicación de Salida',
                      style: AppTextStyles.titleSmall,
                    ),
                    const SizedBox(height: AppSizes.spacingXSmall),
                    Text(
                      DateFormat("dd/MM/yyyy 'a las' HH:mm").format(fechaHora),
                      style: AppTextStyles.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSizes.spacingMedium),
          _PrecisionGps(precision: precision),
        ],
      ),
    );
  }
}

class _PrecisionGps extends StatelessWidget {
  const _PrecisionGps({required this.precision});

  final double precision;

  @override
  Widget build(BuildContext context) {
    final bool buena = precision <= 20;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Semantics(
            label: buena ? 'Precisión GPS buena' : 'Precisión GPS baja',
            child: Icon(
              buena ? Icons.gps_fixed : Icons.gps_not_fixed,
              size: AppSizes.iconSmall,
              color: buena ? AppColors.success : AppColors.warning,
            ),
          ),
          const SizedBox(width: AppSizes.spacingSmall),
          Text(
            'Precisión: ${precision.toStringAsFixed(1)} metros',
            style: AppTextStyles.caption.copyWith(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.gray700,
            ),
          ),
        ],
      ),
    );
  }
}
