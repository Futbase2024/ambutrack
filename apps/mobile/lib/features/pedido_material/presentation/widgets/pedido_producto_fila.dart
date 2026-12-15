import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';

/// Fila de un material con selector de unidades (− n +)
class PedidoProductoFila extends StatelessWidget {
  const PedidoProductoFila({
    super.key,
    required this.nombre,
    required this.cantidad,
    required this.onCantidad,
    this.detalle,
    this.aviso,
    this.cantidadInicial = 1,
  });

  final String nombre;
  final String? detalle;

  /// Texto destacado (p. ej. "Faltan 2" o "Caducado")
  final String? aviso;
  final int cantidad;

  /// Unidades que se proponen al pulsar + por primera vez
  final int cantidadInicial;
  final ValueChanged<int> onCantidad;

  @override
  Widget build(BuildContext context) {
    final bool enPedido = cantidad > 0;
    final String? a = aviso;
    final String? d = detalle;
    return Container(
      constraints: const BoxConstraints(minHeight: 64),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: enPedido ? AppColors.primarySoft : AppColors.surfaceCard,
        border: const Border(bottom: BorderSide(color: AppColors.outline)),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(nombre, style: AppTextStyles.body.copyWith(color: AppColors.onSurface, fontWeight: FontWeight.w600)),
                if (d != null) Text(d, style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted)),
                if (a != null)
                  Text(a, style: AppTextStyles.caption.copyWith(color: AppColors.warning, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _Selector(
            cantidad: cantidad,
            onMenos: enPedido ? () => onCantidad(cantidad - 1) : null,
            onMas: () => onCantidad(enPedido ? cantidad + 1 : cantidadInicial),
          ),
        ],
      ),
    );
  }
}

class _Selector extends StatelessWidget {
  const _Selector({required this.cantidad, required this.onMenos, required this.onMas});

  final int cantidad;
  final VoidCallback? onMenos;
  final VoidCallback onMas;

  @override
  Widget build(BuildContext context) {
    if (cantidad == 0) {
      return IconButton.filledTonal(
        onPressed: onMas,
        icon: const Icon(Icons.add),
        tooltip: 'Añadir al pedido',
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        IconButton(
          onPressed: onMenos,
          icon: const Icon(Icons.remove_circle_outline, color: AppColors.primary),
          tooltip: 'Quitar una',
          constraints: const BoxConstraints(minWidth: 44, minHeight: 48),
        ),
        SizedBox(
          width: 32,
          child: Text(
            '$cantidad',
            textAlign: TextAlign.center,
            style: AppTextStyles.subtitle.copyWith(
              color: AppColors.primary,
              fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
            ),
          ),
        ),
        IconButton(
          onPressed: onMas,
          icon: const Icon(Icons.add_circle_outline, color: AppColors.primary),
          tooltip: 'Añadir una',
          constraints: const BoxConstraints(minWidth: 44, minHeight: 48),
        ),
      ],
    );
  }
}
