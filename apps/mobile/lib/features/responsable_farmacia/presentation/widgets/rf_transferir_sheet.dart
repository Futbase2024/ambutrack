import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/dialogs/dialogs.dart';
import '../../../../core/widgets/jefatura/jefatura_formato.dart';
import '../cubit/rf_almacen_cubit.dart';
import '../utils/rf_linea_stock.dart';
import 'rf_hoja_comunes.dart';

/// Hoja "Transferir a vehículo": elige vehículo y cantidad del lote
Future<void> mostrarTransferirSheet(BuildContext context, RfLineaStock linea) {
  final RfAlmacenCubit cubit = context.read<RfAlmacenCubit>();
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    isDismissible: false,
    backgroundColor: AppColors.surfaceCard,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (_) => BlocProvider<RfAlmacenCubit>.value(
      value: cubit,
      child: _TransferirSheet(linea: linea),
    ),
  );
}

class _TransferirSheet extends StatefulWidget {
  const _TransferirSheet({required this.linea});

  final RfLineaStock linea;

  @override
  State<_TransferirSheet> createState() => _TransferirSheetState();
}

class _TransferirSheetState extends State<_TransferirSheet> {
  final TextEditingController _cantidad = TextEditingController(text: '1');
  final TextEditingController _motivo = TextEditingController();
  VehiculoEntity? _vehiculo;

  int get _maximo => widget.linea.stock.cantidadDisponible.floor();
  int? get _valor => int.tryParse(_cantidad.text);

  /// Si el lote no es el que antes caduca, hace falta motivo (FEFO)
  bool _valido(bool fefo) =>
      _vehiculo != null && (_valor ?? 0) > 0 && (_valor ?? 0) <= _maximo && (fefo || _motivo.text.trim().isNotEmpty);

  @override
  void dispose() {
    _cantidad.dispose();
    _motivo.dispose();
    super.dispose();
  }

  Future<void> _transferir() async {
    final RfAlmacenCubit cubit = context.read<RfAlmacenCubit>();
    final NavigatorState navigator = Navigator.of(context);
    final String motivo = _motivo.text.trim();
    final String? error = await cubit.transferir(
      linea: widget.linea,
      vehiculo: _vehiculo!,
      cantidad: _valor!,
      motivoNoFefo: motivo.isEmpty ? null : motivo,
    );
    if (!mounted) {
      return;
    }
    if (error == null) {
      navigator.pop();
    }
    await showProfessionalResultDialog(
      navigator.context,
      title: error == null ? 'Material transferido' : 'No se ha podido transferir',
      message: error ?? '$_valor × ${widget.linea.producto} enviado a ${etiquetaVehiculo(_vehiculo!)}.',
      icon: error == null ? Icons.check_circle_outline : Icons.error_outline,
      iconColor: error == null ? AppColors.success : AppColors.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    final RfAlmacenState state = context.watch<RfAlmacenCubit>().state;
    final bool fefo = state.esFefo(widget.linea);
    final RfLineaStock linea = widget.linea;
    return RfHojaContenedor(
      children: <Widget>[
        RfHojaCabecera(
          titulo: 'Transferir a vehículo',
          subtitulo:
              '${linea.producto}${linea.stock.tieneLote ? ' · Lote ${linea.stock.lote}' : ''} · Disponible: $_maximo',
          separacion: 4,
        ),
        const SizedBox(height: 16),
        _VehiculoDropdown(
          vehiculos: state.vehiculos,
          elegido: _vehiculo,
          onChanged: state.transfiriendo ? null : (VehiculoEntity? v) => setState(() => _vehiculo = v),
        ),
        const SizedBox(height: 12),
        _CantidadYMotivo(
          cantidad: _cantidad,
          motivo: _motivo,
          maximo: _maximo,
          fefo: fefo,
          enabled: !state.transfiriendo,
          onChanged: () => setState(() {}),
        ),
        const SizedBox(height: 20),
        RfHojaBotones(
          ocupado: state.transfiriendo,
          etiqueta: 'Transferir',
          onConfirmar: _valido(fefo) ? _transferir : null,
        ),
      ],
    );
  }
}

/// Cantidad a transferir y, si el lote no es el FEFO, motivo obligatorio
class _CantidadYMotivo extends StatelessWidget {
  const _CantidadYMotivo({
    required this.cantidad,
    required this.motivo,
    required this.maximo,
    required this.fefo,
    required this.enabled,
    required this.onChanged,
  });

  final TextEditingController cantidad;
  final TextEditingController motivo;
  final int maximo;
  final bool fefo;
  final bool enabled;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        RfCantidadField(
          controller: cantidad,
          enabled: enabled,
          label: 'Cantidad',
          helperText: 'Máximo $maximo',
          textInputAction: TextInputAction.done,
          onChanged: (_) => onChanged(),
        ),
        if (!fefo) ...<Widget>[
          const SizedBox(height: 12),
          RfMotivoNoFefoField(
            controller: motivo,
            enabled: enabled,
            helperText: 'Hay otro lote de este material que caduca antes',
            textInputAction: TextInputAction.done,
            onChanged: (_) => onChanged(),
          ),
        ],
      ],
    );
  }
}

/// Selector del vehículo destino
class _VehiculoDropdown extends StatelessWidget {
  const _VehiculoDropdown({required this.vehiculos, required this.elegido, required this.onChanged});

  final List<VehiculoEntity> vehiculos;
  final VehiculoEntity? elegido;
  final ValueChanged<VehiculoEntity?>? onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<VehiculoEntity>(
      initialValue: elegido,
      isExpanded: true,
      decoration: const InputDecoration(labelText: 'Vehículo', border: OutlineInputBorder()),
      items: <DropdownMenuItem<VehiculoEntity>>[
        for (final VehiculoEntity v in vehiculos)
          DropdownMenuItem<VehiculoEntity>(value: v, child: Text(etiquetaVehiculo(v))),
      ],
      onChanged: onChanged,
    );
  }
}
