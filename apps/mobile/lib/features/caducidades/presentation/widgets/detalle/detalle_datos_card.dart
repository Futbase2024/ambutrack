import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../core/widgets/tarjetas/app_tarjeta.dart';

/// Datos del lote y ubicación: Cantidad, Ubicación, Lote y Vehículo
class DetalleDatosCard extends StatelessWidget {
  const DetalleDatosCard({super.key, required this.item});

  final StockVehiculoEntity item;

  @override
  Widget build(BuildContext context) {
    final List<(String, String)> filas = <(String, String)>[
      ('Cantidad', '${item.cantidadActual} uds'),
      ('Ubicación', _oGuion(item.ubicacion)),
      ('Lote', _oGuion(item.lote)),
      ('Vehículo', _oGuion(item.matricula)),
    ];
    return AppTarjeta(
      radio: 16,
      padding: EdgeInsets.zero,
      child: Column(
        children: <Widget>[
          for (int i = 0; i < filas.length; i++) ...<Widget>[
            if (i > 0) const Divider(height: 1, color: AppColors.outline),
            _Fila(etiqueta: filas[i].$1, valor: filas[i].$2),
          ],
        ],
      ),
    );
  }

  static String _oGuion(String? valor) => valor == null || valor.isEmpty ? '—' : valor;
}

class _Fila extends StatelessWidget {
  const _Fila({required this.etiqueta, required this.valor});

  final String etiqueta;
  final String valor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: <Widget>[
          Text(
            etiqueta,
            style: AppTextStyles.body.copyWith(color: AppColors.onSurfaceMuted, fontWeight: FontWeight.w400),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              valor,
              textAlign: TextAlign.end,
              style: AppTextStyles.subtitle.copyWith(
                color: AppColors.onSurface,
                fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
