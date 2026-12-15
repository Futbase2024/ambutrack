import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/widgets/tarjetas/app_tarjeta.dart';
import '../caducidad_vista.dart';

/// Tarjeta principal del detalle: icono, nombre y cuenta atrás de color
class DetalleProductoCard extends StatelessWidget {
  const DetalleProductoCard({super.key, required this.item});

  final StockVehiculoEntity item;

  @override
  Widget build(BuildContext context) {
    final CaducidadVista vista = CaducidadVista(item);
    final GrupoCaducidad grupo = vista.grupo;
    final String? comercial = item.nombreComercial;

    return AppTarjeta(
      radio: 16,
      padding: const EdgeInsets.all(24),
      child: Column(
        children: <Widget>[
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: grupo.fondo,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: grupo.color.withValues(alpha: 0.2)),
            ),
            child: Icon(Icons.medication_outlined, size: 40, color: grupo.color),
          ),
          const SizedBox(height: 12),
          Text(
            item.productoNombre ?? 'Sin nombre',
            textAlign: TextAlign.center,
            style: AppTextStyles.title.copyWith(color: AppColors.onSurface, letterSpacing: -0.2),
          ),
          if (comercial != null && comercial.isNotEmpty) ...<Widget>[
            const SizedBox(height: 4),
            Text(
              comercial,
              textAlign: TextAlign.center,
              style: AppTextStyles.body.copyWith(color: AppColors.onSurfaceMuted, fontWeight: FontWeight.w400),
            ),
          ],
          const SizedBox(height: 12),
          _CuentaAtras(vista: vista),
        ],
      ),
    );
  }
}

/// Recuadro con la cuenta atrás grande y la fecha límite
class _CuentaAtras extends StatelessWidget {
  const _CuentaAtras({required this.vista});

  final CaducidadVista vista;

  @override
  Widget build(BuildContext context) {
    final GrupoCaducidad grupo = vista.grupo;
    const List<FontFeature> tabular = <FontFeature>[FontFeature.tabularFigures()];
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: grupo.fondo,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: grupo.color.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: <Widget>[
          Text(
            vista.cuentaAtras,
            textAlign: TextAlign.center,
            style: AppTextStyles.headline.copyWith(color: grupo.color, letterSpacing: -0.3, fontFeatures: tabular),
          ),
          const SizedBox(height: 2),
          Text(
            'Fecha límite: ${vista.fechaTexto}',
            style: AppTextStyles.caption.copyWith(fontSize: 13, color: AppColors.onSurface, fontFeatures: tabular),
          ),
        ],
      ),
    );
  }
}
