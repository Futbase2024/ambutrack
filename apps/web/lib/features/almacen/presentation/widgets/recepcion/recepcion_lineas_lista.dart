import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/almacen/presentation/cubit/recepcion_compra_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

final DateFormat _fecha = DateFormat('dd/MM/yyyy');

/// Líneas añadidas a la recepción, con botón para quitarlas
class RecepcionLineasLista extends StatelessWidget {
  const RecepcionLineasLista({required this.lineas, super.key});

  final List<LineaRecepcionBorrador> lineas;

  @override
  Widget build(BuildContext context) {
    if (lineas.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.gray50,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.gray200),
        ),
        child: const Text(
          'Todavía no hay líneas en la recepción.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: AppColors.onSurfaceMuted),
        ),
      );
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.gray200),
      ),
      child: Column(
        children: <Widget>[
          for (int i = 0; i < lineas.length; i++) ...<Widget>[
            if (i > 0) const Divider(height: 1, color: AppColors.gray200),
            _FilaLinea(indice: i, borrador: lineas[i]),
          ],
        ],
      ),
    );
  }
}

class _FilaLinea extends StatelessWidget {
  const _FilaLinea({required this.indice, required this.borrador});

  final int indice;
  final LineaRecepcionBorrador borrador;

  @override
  Widget build(BuildContext context) {
    final LineaRecepcionCompra l = borrador.linea;
    final DateTime? cad = l.fechaCaducidad;
    final double? precio = l.precioUnitario;
    final String detalle = <String>[
      if (l.lote != null) 'Lote ${l.lote}',
      if (cad != null) 'Cad. ${_fecha.format(cad)}',
      if (l.numeroSerie != null) 'S/N ${l.numeroSerie}',
      if (precio != null) '${precio.toStringAsFixed(2)} €/ud',
    ].join(' · ');
    return ListTile(
      dense: true,
      title: Text(
        '${borrador.producto.nombre.toUpperCase()} ×${l.cantidad}',
        style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.onSurface),
      ),
      subtitle: detalle.isEmpty ? null : Text(detalle, style: const TextStyle(color: AppColors.onSurfaceMuted)),
      trailing: IconButton(
        tooltip: 'Quitar',
        icon: const Icon(Icons.delete_outline, color: AppColors.error),
        onPressed: () => context.read<RecepcionCompraCubit>().quitar(indice),
      ),
    );
  }
}
