import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/widgets/badges/app_badge_estado.dart';
import '../../../../../core/widgets/tarjetas/app_tarjeta.dart';
import '../caducidad_vista.dart';

/// Tarjeta de un material con caducidad: nombre + badge, ubicación, lote y fecha
class CaducidadTarjeta extends StatelessWidget {
  const CaducidadTarjeta({super.key, required this.item, required this.onTap});

  final StockVehiculoEntity item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final CaducidadVista vista = CaducidadVista(item);
    const List<FontFeature> tabular = <FontFeature>[FontFeature.tabularFigures()];
    final String? lote = item.lote;

    return AppTarjeta(
      radio: 16,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Text(
                  item.productoNombre ?? 'Sin nombre',
                  style: AppTextStyles.subtitle.copyWith(color: AppColors.onSurface),
                ),
              ),
              const SizedBox(width: 8),
              AppBadgeEstado(estilo: vista.badge),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              const Icon(Icons.inventory_2_outlined, size: 16, color: AppColors.primary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  item.ubicacion ?? 'Sin ubicación',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.body.copyWith(color: AppColors.onSurfaceMuted, fontWeight: FontWeight.w400),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Divider(height: 1, color: AppColors.outline),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  lote == null || lote.isEmpty ? 'Sin lote' : 'Lote $lote',
                  style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted, fontFeatures: tabular),
                ),
              ),
              Text(
                vista.fechaTexto,
                style: AppTextStyles.caption.copyWith(color: vista.colorFecha, fontFeatures: tabular),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
