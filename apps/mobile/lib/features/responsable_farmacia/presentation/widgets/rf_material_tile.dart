import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/badges/app_badge_estado.dart';
import '../utils/rf_linea_stock.dart';

/// Fila de material del almacén con su aviso (stock bajo o caducidad)
class RfMaterialTile extends StatelessWidget {
  const RfMaterialTile({super.key, required this.linea, this.accion});

  final RfLineaStock linea;
  final Widget? accion;

  static String _cantidad(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

  @override
  Widget build(BuildContext context) {
    final StockEntity s = linea.stock;
    final int? dias = linea.diasCaducidad;
    final List<String> detalle = <String>[
      'Cantidad ${_cantidad(s.cantidadActual)}${s.cantidadMinima > 0 ? ' / mín. ${_cantidad(s.cantidadMinima)}' : ''}',
      if (s.tieneLote) 'Lote ${s.lote}',
      if (s.fechaCaducidad != null) 'Cad. ${DateFormat('dd/MM/yyyy').format(s.fechaCaducidad!)}',
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(linea.producto, style: AppTextStyles.body.copyWith(color: AppColors.onSurface)),
                const SizedBox(height: 2),
                Text(detalle.join(' · '), style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted)),
                if (linea.stockBajo || (dias != null && dias <= 30)) ...<Widget>[
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: <Widget>[
                      if (linea.stockBajo) AppBadgeEstado(estilo: AppBadgeEstilo.aviso('Stock bajo')),
                      if (dias != null && dias < 0) AppBadgeEstado(estilo: AppBadgeEstilo.error('Caducado')),
                      if (dias != null && dias >= 0 && dias <= 30)
                        AppBadgeEstado(estilo: AppBadgeEstilo.aviso('Caduca en $dias d')),
                    ],
                  ),
                ],
              ],
            ),
          ),
          ?accion,
        ],
      ),
    );
  }
}
