import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/dialogs/app_dialog.dart';
import 'package:ambutrack_web/core/widgets/dialogs/result_dialog.dart';
import 'package:ambutrack_web/core/widgets/dropdowns/app_searchable_dropdown.dart';
import 'package:ambutrack_web/core/widgets/forms/app_text_field.dart';
import 'package:ambutrack_web/features/almacen/domain/repositories/almacen_repository.dart';
import 'package:ambutrack_web/features/almacen/domain/repositories/producto_repository.dart';
import 'package:ambutrack_web/features/almacen/domain/repositories/reposicion_repository.dart';
import 'package:ambutrack_web/features/almacen/presentation/cubit/recepcion_compra_cubit.dart';
import 'package:ambutrack_web/features/almacen/presentation/widgets/recepcion/recepcion_linea_form.dart';
import 'package:ambutrack_web/features/almacen/presentation/widgets/recepcion/recepcion_lineas_lista.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Abre la recepción de una compra; devuelve true si se ha guardado (para refrescar el stock)
Future<bool> mostrarRecepcionCompraDialog(BuildContext context) async {
  final bool? guardado = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext _) => BlocProvider<RecepcionCompraCubit>(
      create: (BuildContext _) => RecepcionCompraCubit(
        getIt<ReposicionRepository>(),
        getIt<AlmacenRepository>(),
        getIt<ProductoRepository>(),
      )..cargar(),
      child: const SafeArea(child: _RecepcionCompraDialog()),
    ),
  );
  return guardado ?? false;
}

class _RecepcionCompraDialog extends StatefulWidget {
  const _RecepcionCompraDialog();

  @override
  State<_RecepcionCompraDialog> createState() => _RecepcionCompraDialogState();
}

class _RecepcionCompraDialogState extends State<_RecepcionCompraDialog> {
  final TextEditingController _factura = TextEditingController();
  final TextEditingController _observaciones = TextEditingController();
  ProveedorEntity? _proveedor;
  DateTime? _fechaFactura = DateTime.now();

  @override
  void dispose() {
    _factura.dispose();
    _observaciones.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    final RecepcionCompraCubit cubit = context.read<RecepcionCompraCubit>();
    final GuardadoRecepcion g = await cubit.guardar(
      proveedorId: _proveedor?.id,
      numeroFactura: _factura.text,
      fechaFactura: _fechaFactura,
      observaciones: _observaciones.text,
    );
    if (!mounted) {
      return;
    }
    final ResultadoRecepcionCompra? r = g.resultado;
    await showResultDialog(
      context: context,
      title: r == null ? 'No se ha registrado la recepción' : 'Recepción ${r.numeroEntrada} registrada',
      message: r == null
          ? g.error ?? 'Error desconocido'
          : '${r.lineas} líneas y ${r.unidades} unidades añadidas al almacén.',
      type: r == null ? ResultType.error : ResultType.success,
    );
    if (r != null && mounted) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<RecepcionCompraCubit, RecepcionCompraState>(
      builder: (BuildContext context, RecepcionCompraState state) {
        return AppDialog(
          title: 'Recepción de compra',
          icon: Icons.inventory_outlined,
          type: AppDialogType.create,
          maxWidth: 860,
          content: switch ((state.cargando, state.error)) {
            (true, _) => const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            ),
            (_, final String e?) => Text(e, style: const TextStyle(color: AppColors.error)),
            _ => _Contenido(
              state: state,
              factura: _factura,
              observaciones: _observaciones,
              proveedor: _proveedor,
              fechaFactura: _fechaFactura,
              onProveedor: (ProveedorEntity? p) => setState(() => _proveedor = p),
              onFecha: (DateTime? f) => setState(() => _fechaFactura = f),
            ),
          },
          actions: <Widget>[
            TextButton(
              onPressed: state.guardando ? null : () => Navigator.of(context).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton.icon(
              onPressed: state.guardando || state.lineas.isEmpty ? null : _guardar,
              icon: state.guardando
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.add),
              label: Text('Guardar (${state.unidades} uds)'),
              style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
            ),
          ],
        );
      },
    );
  }
}

class _Contenido extends StatelessWidget {
  const _Contenido({
    required this.state,
    required this.factura,
    required this.observaciones,
    required this.proveedor,
    required this.fechaFactura,
    required this.onProveedor,
    required this.onFecha,
  });

  final RecepcionCompraState state;
  final TextEditingController factura;
  final TextEditingController observaciones;
  final ProveedorEntity? proveedor;
  final DateTime? fechaFactura;
  final ValueChanged<ProveedorEntity?> onProveedor;
  final ValueChanged<DateTime?> onFecha;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: <Widget>[
            Expanded(
              flex: 2,
              child: AppSearchableDropdown<ProveedorEntity>(
                value: proveedor,
                label: 'Proveedor',
                hint: 'Opcional',
                items: <AppSearchableDropdownItem<ProveedorEntity>>[
                  for (final ProveedorEntity p in state.proveedores)
                    AppSearchableDropdownItem<ProveedorEntity>(value: p, label: p.nombreComercial.toUpperCase()),
                ],
                onChanged: onProveedor,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: AppTextField(controller: factura, label: 'Nº factura / albarán', textInputAction: TextInputAction.next),
            ),
            const SizedBox(width: 8),
            Expanded(child: CampoFechaRecepcion(label: 'Fecha factura', valor: fechaFactura, onChanged: onFecha)),
          ],
        ),
        const SizedBox(height: 8),
        AppTextField(
          controller: observaciones,
          label: 'Observaciones',
          maxLines: 2,
          textInputAction: TextInputAction.newline,
        ),
        const Divider(height: 28),
        RecepcionLineaForm(productos: state.productos),
        const SizedBox(height: 12),
        RecepcionLineasLista(lineas: state.lineas),
      ],
    );
  }
}
