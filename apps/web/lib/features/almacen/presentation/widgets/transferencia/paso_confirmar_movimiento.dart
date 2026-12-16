import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/almacen/presentation/cubit/transferencia/mover_vehiculo_modelos.dart';
import 'package:ambutrack_web/features/almacen/presentation/widgets/transferencia/transferencia_comun.dart';
import 'package:flutter/material.dart';

/// Paso final de "Mover desde vehículo": resumen origen → destino, motivo y albarán
class PasoConfirmarMovimiento extends StatelessWidget {
  const PasoConfirmarMovimiento({
    required this.origen,
    required this.destino,
    required this.destinoEsAlmacen,
    required this.items,
    required this.motivo,
    required this.onMotivo,
    required this.otroMotivo,
    required this.imprimir,
    required this.onImprimir,
    required this.onTextoCambiado,
    super.key,
  });

  /// Matrícula del vehículo de origen
  final String origen;

  /// Matrícula o nombre del almacén de destino
  final String destino;
  final bool destinoEsAlmacen;
  final List<LoteMovible> items;
  final MotivoMovimiento motivo;
  final ValueChanged<MotivoMovimiento> onMotivo;
  final TextEditingController otroMotivo;
  final bool imprimir;
  final ValueChanged<bool> onImprimir;
  final VoidCallback onTextoCambiado;

  @override
  Widget build(BuildContext context) {
    final int unidades = items.fold<int>(0, (int a, LoteMovible i) => a + i.cantidad);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        TransferenciaSeccion(
          'Resumen',
          trailing: Text(
            '${items.length} ${items.length == 1 ? 'lote' : 'lotes'} · $unidades unidades',
            style: const TextStyle(fontSize: 12, color: AppColors.gray500),
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.outline),
          ),
          child: Column(
            children: <Widget>[
              _Ruta(origen: origen, destino: destino, destinoEsAlmacen: destinoEsAlmacen),
              const Divider(height: 1, color: AppColors.outline),
              for (final LoteMovible i in items) _ItemFila(item: i),
            ],
          ),
        ),
        const SizedBox(height: 20),
        const TransferenciaSeccion('Motivo'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            for (final MotivoMovimiento m in MotivoMovimiento.values)
              ChoiceChip(
                label: Text(m.label),
                selected: motivo == m,
                onSelected: (_) => onMotivo(m),
                selectedColor: AppColors.primary.withValues(alpha: 0.12),
              ),
          ],
        ),
        if (motivo == MotivoMovimiento.otro) ...<Widget>[
          const SizedBox(height: 10),
          TextField(
            controller: otroMotivo,
            onChanged: (_) => onTextoCambiado(),
            maxLines: 2,
            textInputAction: TextInputAction.newline,
            decoration: InputDecoration(
              hintText: 'Describe el motivo',
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
        ],
        const SizedBox(height: 16),
        CheckboxListTile(
          value: imprimir,
          onChanged: (bool? v) => onImprimir(v ?? false),
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          title: const Text('Generar albarán al terminar', style: TextStyle(fontSize: 13.5)),
          subtitle: const Text(
            'PDF con origen, destino, producto, lote, caducidad y casillas de firma',
            style: TextStyle(fontSize: 12, color: AppColors.gray500),
          ),
        ),
      ],
    );
  }
}

class _Ruta extends StatelessWidget {
  const _Ruta({required this.origen, required this.destino, required this.destinoEsAlmacen});

  final String origen;
  final String destino;
  final bool destinoEsAlmacen;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: <Widget>[
          const Icon(Icons.airport_shuttle_outlined, color: AppColors.gray500),
          const SizedBox(width: 8),
          Text(origen, style: const TextStyle(fontWeight: FontWeight.w600)),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 12),
            child: Icon(Icons.arrow_forward, color: AppColors.primary),
          ),
          Icon(
            destinoEsAlmacen ? Icons.warehouse_outlined : Icons.airport_shuttle_outlined,
            color: AppColors.primary,
          ),
          const SizedBox(width: 8),
          Text(destino, style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.gray900)),
        ],
      ),
    );
  }
}

class _ItemFila extends StatelessWidget {
  const _ItemFila({required this.item});

  final LoteMovible item;

  @override
  Widget build(BuildContext context) {
    final DateTime? cad = item.lote.fechaCaducidad;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: <Widget>[
          Expanded(
            flex: 4,
            child: Text(item.productoNombre, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
          ),
          Expanded(
            flex: 2,
            child: Text(
              'Lote ${TransferenciaFormato.lote(item.lote.lote)}',
              style: const TextStyle(fontSize: 12.5, color: AppColors.gray600),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              TransferenciaFormato.fecha(cad),
              style: TextStyle(fontSize: 12.5, color: TransferenciaFormato.caducidadColor(cad)),
            ),
          ),
          SizedBox(
            width: 90,
            child: Text(
              TransferenciaFormato.unidades(item.cantidad, null),
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
