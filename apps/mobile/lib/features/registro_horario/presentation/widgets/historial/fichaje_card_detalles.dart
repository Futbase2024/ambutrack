import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_sizes.dart';
import '../../../../../core/theme/app_text_styles.dart';

/// Coordenadas GPS y precisión de un fichaje
class FichajeUbicacionGps extends StatelessWidget {
  const FichajeUbicacionGps({
    required this.latitud,
    required this.longitud,
    this.precisionGps,
    super.key,
  });

  final double latitud;
  final double longitud;
  final double? precisionGps;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSizes.paddingSmall),
      decoration: BoxDecoration(
        color: AppColors.gray50,
        borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(Icons.location_on_rounded, size: 12, color: AppColors.gray600),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  '${latitud.toStringAsFixed(6)}, ${longitud.toStringAsFixed(6)}',
                  style: AppTextStyles.caption.copyWith(
                    fontSize: 10,
                    fontWeight: FontWeight.w400,
                    color: AppColors.gray700,
                    fontFamily: 'monospace',
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          if (precisionGps != null) ...<Widget>[
            const SizedBox(height: 3),
            Row(
              children: <Widget>[
                const Icon(Icons.my_location_rounded, size: 10, color: AppColors.gray500),
                const SizedBox(width: 5),
                Text(
                  'Precisión: ±${precisionGps!.toStringAsFixed(0)}m',
                  style: AppTextStyles.caption.copyWith(fontSize: 9, fontWeight: FontWeight.w400),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Observaciones de un fichaje
class FichajeObservaciones extends StatelessWidget {
  const FichajeObservaciones({required this.texto, super.key});

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSizes.paddingSmall),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Icon(Icons.comment_rounded, size: 12, color: AppColors.warning),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              texto,
              style: AppTextStyles.overline.copyWith(
                fontWeight: FontWeight.w400,
                color: AppColors.gray700,
                fontStyle: FontStyle.italic,
                letterSpacing: 0,
                height: 1.3,
              ),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
