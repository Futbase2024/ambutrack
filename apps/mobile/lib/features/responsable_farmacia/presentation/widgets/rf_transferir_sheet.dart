import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/dialogs/dialogs.dart';
import '../../../../core/widgets/jefatura/jefatura_formato.dart';
import '../cubit/rf_almacen_cubit.dart';
import '../utils/rf_linea_stock.dart';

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
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text('Transferir a vehículo', style: AppTextStyles.title.copyWith(color: AppColors.onSurface)),
            const SizedBox(height: 4),
            Text(
              '${widget.linea.producto}${widget.linea.stock.tieneLote ? ' · Lote ${widget.linea.stock.lote}' : ''}'
              ' · Disponible: $_maximo',
              style: AppTextStyles.caption.copyWith(color: AppColors.onSurfaceMuted),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<VehiculoEntity>(
              initialValue: _vehiculo,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Vehículo', border: OutlineInputBorder()),
              items: <DropdownMenuItem<VehiculoEntity>>[
                for (final VehiculoEntity v in state.vehiculos)
                  DropdownMenuItem<VehiculoEntity>(value: v, child: Text(etiquetaVehiculo(v))),
              ],
              onChanged: state.transfiriendo ? null : (VehiculoEntity? v) => setState(() => _vehiculo = v),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _cantidad,
              enabled: !state.transfiriendo,
              keyboardType: TextInputType.number,
              inputFormatters: <TextInputFormatter>[FilteringTextInputFormatter.digitsOnly],
              textInputAction: TextInputAction.done,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: 'Cantidad',
                helperText: 'Máximo $_maximo',
                border: const OutlineInputBorder(),
              ),
            ),
            if (!fefo) ...<Widget>[
              const SizedBox(height: 12),
              TextField(
                controller: _motivo,
                enabled: !state.transfiriendo,
                textInputAction: TextInputAction.done,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Motivo para no usar el lote que antes caduca',
                  helperText: 'Hay otro lote de este material que caduca antes',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
            const SizedBox(height: 20),
            Row(
              children: <Widget>[
                Expanded(
                  child: OutlinedButton(
                    onPressed: state.transfiriendo ? null : () => Navigator.of(context).pop(),
                    child: const Text('Cancelar'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: state.transfiriendo || !_valido(fefo) ? null : _transferir,
                    icon: const Icon(Icons.local_shipping_outlined),
                    label: const Text('Transferir'),
                    style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
