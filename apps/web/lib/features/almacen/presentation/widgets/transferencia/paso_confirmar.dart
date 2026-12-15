import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/almacen/presentation/cubit/transferencia/transferencia_modelos.dart';
import 'package:ambutrack_web/features/almacen/presentation/widgets/transferencia/transferencia_comun.dart';
import 'package:material_ui/material_ui.dart';

/// Datos que el usuario completa en la confirmación
class ConfirmacionControllers {
  final TextEditingController otroMotivo = TextEditingController();
  final TextEditingController motivoNoFefo = TextEditingController();

  void dispose() {
    otroMotivo.dispose();
    motivoNoFefo.dispose();
  }
}

/// Paso final: resumen de lo que se va a transferir, motivo y comprobante
class PasoConfirmar extends StatelessWidget {
  const PasoConfirmar({
    required this.vehiculo,
    required this.items,
    required this.motivo,
    required this.onMotivo,
    required this.controllers,
    required this.pedirMotivoNoFefo,
    required this.imprimir,
    required this.onImprimir,
    this.onTextoCambiado,
    super.key,
  });

  final VehiculoEntity vehiculo;
  final List<TransferenciaItem> items;
  final MotivoTransferencia motivo;
  final ValueChanged<MotivoTransferencia> onMotivo;
  final ConfirmacionControllers controllers;
  final bool pedirMotivoNoFefo;
  final bool imprimir;
  final ValueChanged<bool> onImprimir;

  /// Se llama al escribir en los campos de texto (para re-validar el botón)
  final VoidCallback? onTextoCambiado;

  @override
  Widget build(BuildContext context) {
    final int unidades = items.fold<int>(0, (int a, TransferenciaItem i) => a + i.cantidad);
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
        _ResumenCard(vehiculo: vehiculo, items: items),
        const SizedBox(height: 20),
        const TransferenciaSeccion('Motivo'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            for (final MotivoTransferencia m in MotivoTransferencia.values)
              ChoiceChip(
                label: Text(m.label),
                selected: motivo == m,
                onSelected: (_) => onMotivo(m),
                selectedColor: AppColors.primary.withValues(alpha: 0.12),
              ),
          ],
        ),
        if (motivo == MotivoTransferencia.otro) ...<Widget>[
          const SizedBox(height: 10),
          _CampoTexto(controller: controllers.otroMotivo, hint: 'Describe el motivo', onChanged: onTextoCambiado),
        ],
        if (pedirMotivoNoFefo) ...<Widget>[
          const SizedBox(height: 20),
          const TransferenciaSeccion('Fuera de FEFO'),
          const TransferenciaAviso(
            texto: 'Has elegido un lote que no es el que antes caduca. Indica por qué (queda registrado).',
            color: AppColors.warning,
            icon: Icons.warning_amber_rounded,
          ),
          const SizedBox(height: 10),
          _CampoTexto(
            controller: controllers.motivoNoFefo,
            hint: 'Ej.: el lote anterior está en otra sede',
            onChanged: onTextoCambiado,
          ),
        ],
        const SizedBox(height: 16),
        CheckboxListTile(
          value: imprimir,
          onChanged: (bool? v) => onImprimir(v ?? false),
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          title: const Text('Generar albarán de entrega al terminar', style: TextStyle(fontSize: 13.5)),
          subtitle: const Text(
            'PDF con producto, lote, caducidad y casillas de firma de entrega y recepción',
            style: TextStyle(fontSize: 12, color: AppColors.gray500),
          ),
        ),
      ],
    );
  }
}

class _CampoTexto extends StatelessWidget {
  const _CampoTexto({required this.controller, required this.hint, this.onChanged});

  final TextEditingController controller;
  final String hint;
  final VoidCallback? onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged == null ? null : (_) => onChanged!(),
      maxLines: 2,
      textInputAction: TextInputAction.newline,
      decoration: InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}

class _ResumenCard extends StatelessWidget {
  const _ResumenCard({required this.vehiculo, required this.items});

  final VehiculoEntity vehiculo;
  final List<TransferenciaItem> items;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.outline),
      ),
      child: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: <Widget>[
                const Icon(Icons.warehouse_outlined, color: AppColors.gray500),
                const SizedBox(width: 8),
                const Text('Almacén', style: TextStyle(fontWeight: FontWeight.w600)),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12),
                  child: Icon(Icons.arrow_forward, color: AppColors.primary),
                ),
                const Icon(Icons.airport_shuttle_outlined, color: AppColors.primary),
                const SizedBox(width: 8),
                Text(
                  '${vehiculo.matricula}  ·  ${vehiculo.marca} ${vehiculo.modelo}',
                  style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.gray900),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.outline),
          for (final TransferenciaItem i in items) _ItemFila(item: i),
        ],
      ),
    );
  }
}

class _ItemFila extends StatelessWidget {
  const _ItemFila({required this.item});

  final TransferenciaItem item;

  @override
  Widget build(BuildContext context) {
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
              TransferenciaFormato.fecha(item.lote.fechaCaducidad),
              style: TextStyle(fontSize: 12.5, color: TransferenciaFormato.caducidadColor(item.lote.fechaCaducidad)),
            ),
          ),
          SizedBox(
            width: 90,
            child: Text(
              TransferenciaFormato.unidades(item.cantidad, item.unidad),
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
