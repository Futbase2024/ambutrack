import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import 'estado_dotacion.dart';

/// Fila de un item (diseño Stitch): nombre + badge; debajo detalle y caducidad
class EquipamientoLineaTile extends StatelessWidget {
  const EquipamientoLineaTile({required this.linea, required this.onTap, super.key});

  final StockVehiculoEntity linea;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final EstadoDotacion estado = EstadoDotacion.of(linea);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    linea.productoNombre ?? 'Item',
                    style: AppTextStyles.subtitle.copyWith(color: AppColors.onSurface),
                  ),
                ),
                const SizedBox(width: 8),
                EstadoDotacionBadge(estado: estado),
              ],
            ),
            const SizedBox(height: 6),
            _LineaDetalle(linea: linea, estado: estado),
          ],
        ),
      ),
    );
  }
}

/// Segunda fila: cantidad/lote (o presencia del documento) y fecha a la derecha
class _LineaDetalle extends StatelessWidget {
  const _LineaDetalle({required this.linea, required this.estado});

  final StockVehiculoEntity linea;
  final EstadoDotacion estado;

  static final DateFormat _fecha = DateFormat('dd/MM/yyyy');

  String get _izquierda {
    if (linea.esDocumento) {
      return linea.cantidadActual > 0 ? 'SÍ está en la ambulancia' : 'NO está en la ambulancia';
    }
    final String cantidad = !linea.obligatorio || linea.cantidadMinima == null
        ? '${linea.cantidadActual}${linea.obligatorio ? '' : ' (opcional)'}'
        : '${linea.cantidadActual}/${linea.cantidadMinima}';
    final String? lote = linea.lote;
    return lote != null && lote.isNotEmpty ? 'Cant. $cantidad · Lote $lote' : 'Cant. $cantidad';
  }

  String? get _derecha {
    final DateTime? cad = linea.fechaCaducidad;
    if (cad != null) return 'Cad. ${_fecha.format(cad)}';
    if (!linea.esDocumento && linea.requiereCaducidad) return 'Sin fecha';
    return null;
  }

  /// La fecha toma el color del estado si hay aviso o crítico
  Color get _colorDerecha => switch (estado.color) {
        AppColors.error => AppColors.emergency,
        AppColors.warning => AppColors.warning,
        _ => AppColors.onSurfaceMuted,
      };

  @override
  Widget build(BuildContext context) {
    final String? derecha = _derecha;
    final TextStyle base = AppTextStyles.caption.copyWith(
      color: AppColors.onSurfaceMuted,
      fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
    );
    return Row(
      children: <Widget>[
        Expanded(child: Text(_izquierda, style: base)),
        if (linea.esDocumento) ...<Widget>[
          Icon(
            Icons.description_outlined,
            size: 16,
            color: linea.tieneAdjunto ? AppColors.success : AppColors.onSurfaceMuted,
          ),
          const SizedBox(width: 6),
        ],
        if (derecha != null) Text(derecha, style: base.copyWith(color: _colorDerecha)),
      ],
    );
  }
}
