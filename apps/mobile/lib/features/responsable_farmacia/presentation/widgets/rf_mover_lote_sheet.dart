import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/jefatura/jefatura_formato.dart';
import 'rf_hoja_comunes.dart';

/// Adónde va el material que sale de un vehículo
enum DestinoMovimientoLote { vehiculo, almacen }

/// Lo que el usuario decide en la hoja "Mover material"
class MovimientoLote {
  const MovimientoLote({required this.destino, required this.cantidad, this.vehiculo, this.motivo});

  final DestinoMovimientoLote destino;
  final int cantidad;

  /// Vehículo destino (solo si [destino] es [DestinoMovimientoLote.vehiculo])
  final VehiculoEntity? vehiculo;
  final String? motivo;
}

/// Hoja para sacar unidades de un lote del vehículo: a otro vehículo o de vuelta al almacén central.
/// Devuelve null si se cancela.
Future<MovimientoLote?> mostrarMoverLoteSheet(
  BuildContext context, {
  required LoteVehiculoEntity lote,
  required String producto,
  required List<VehiculoEntity> destinos,
  required DestinoMovimientoLote inicial,
}) {
  return showModalBottomSheet<MovimientoLote>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    isDismissible: false,
    backgroundColor: AppColors.surfaceCard,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (_) => _MoverLoteSheet(lote: lote, producto: producto, destinos: destinos, inicial: inicial),
  );
}

class _MoverLoteSheet extends StatefulWidget {
  const _MoverLoteSheet({required this.lote, required this.producto, required this.destinos, required this.inicial});

  final LoteVehiculoEntity lote;
  final String producto;
  final List<VehiculoEntity> destinos;
  final DestinoMovimientoLote inicial;

  @override
  State<_MoverLoteSheet> createState() => _MoverLoteSheetState();
}

class _MoverLoteSheetState extends State<_MoverLoteSheet> {
  late final TextEditingController _cantidad = TextEditingController(text: '${widget.lote.cantidad}');
  final TextEditingController _motivo = TextEditingController();
  late DestinoMovimientoLote _destino = widget.inicial;
  VehiculoEntity? _vehiculo;

  int get _maximo => widget.lote.cantidad;
  int get _valor => int.tryParse(_cantidad.text) ?? 0;
  bool get _aVehiculo => _destino == DestinoMovimientoLote.vehiculo;
  bool get _valido => _valor > 0 && _valor <= _maximo && (!_aVehiculo || _vehiculo != null);

  @override
  void dispose() {
    _cantidad.dispose();
    _motivo.dispose();
    super.dispose();
  }

  void _confirmar() {
    final String motivo = _motivo.text.trim();
    Navigator.of(context).pop(
      MovimientoLote(
        destino: _destino,
        cantidad: _valor,
        vehiculo: _aVehiculo ? _vehiculo : null,
        motivo: motivo.isEmpty ? null : motivo,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final String lote = widget.lote.lote ?? 'sin lote';
    return RfHojaContenedor(
      scroll: true,
      children: <Widget>[
        RfHojaCabecera(
          titulo: 'Mover material',
          subtitulo: '${widget.producto.toUpperCase()} · Lote $lote · En el vehículo: $_maximo',
          separacion: 4,
        ),
        const SizedBox(height: 16),
        SegmentedButton<DestinoMovimientoLote>(
          segments: const <ButtonSegment<DestinoMovimientoLote>>[
            ButtonSegment<DestinoMovimientoLote>(
              value: DestinoMovimientoLote.vehiculo,
              icon: Icon(Icons.local_shipping_outlined),
              label: Text('Otro vehículo'),
            ),
            ButtonSegment<DestinoMovimientoLote>(
              value: DestinoMovimientoLote.almacen,
              icon: Icon(Icons.warehouse_outlined),
              label: Text('Almacén'),
            ),
          ],
          selected: <DestinoMovimientoLote>{_destino},
          onSelectionChanged: (Set<DestinoMovimientoLote> s) => setState(() => _destino = s.first),
        ),
        const SizedBox(height: 16),
        if (_aVehiculo) ...<Widget>[
          _VehiculoDestinoDropdown(
            vehiculos: widget.destinos,
            elegido: _vehiculo,
            onChanged: (VehiculoEntity? v) => setState(() => _vehiculo = v),
          ),
          const SizedBox(height: 12),
        ],
        RfCantidadField(
          controller: _cantidad,
          enabled: true,
          label: 'Cantidad',
          helperText: 'Máximo $_maximo',
          textInputAction: TextInputAction.next,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _motivo,
          textInputAction: TextInputAction.done,
          decoration: const InputDecoration(labelText: 'Motivo (opcional)', border: OutlineInputBorder()),
        ),
        const SizedBox(height: 20),
        RfHojaBotones(
          ocupado: false,
          etiqueta: _aVehiculo ? 'Pasar' : 'Devolver',
          icono: _aVehiculo ? Icons.swap_horiz : Icons.keyboard_return,
          onConfirmar: _valido ? _confirmar : null,
        ),
      ],
    );
  }
}

/// Selector del vehículo que recibe el material
class _VehiculoDestinoDropdown extends StatelessWidget {
  const _VehiculoDestinoDropdown({required this.vehiculos, required this.elegido, required this.onChanged});

  final List<VehiculoEntity> vehiculos;
  final VehiculoEntity? elegido;
  final ValueChanged<VehiculoEntity?> onChanged;

  @override
  Widget build(BuildContext context) {
    final List<VehiculoEntity> ordenados = ordenarFlota(vehiculos);
    return DropdownButtonFormField<VehiculoEntity>(
      initialValue: elegido,
      isExpanded: true,
      decoration: const InputDecoration(labelText: 'Vehículo destino', border: OutlineInputBorder()),
      items: <DropdownMenuItem<VehiculoEntity>>[
        for (final VehiculoEntity v in ordenados)
          DropdownMenuItem<VehiculoEntity>(value: v, child: Text(etiquetaVehiculo(v))),
      ],
      onChanged: onChanged,
    );
  }
}
