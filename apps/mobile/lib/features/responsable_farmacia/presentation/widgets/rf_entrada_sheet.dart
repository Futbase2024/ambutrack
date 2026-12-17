import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/dialogs/dialogs.dart';
import '../../../../core/widgets/jefatura/jefatura_stitch.dart';
import '../cubit/rf_almacen_cubit.dart';
import '../utils/rf_formato.dart';
import 'rf_hoja_stitch.dart';

/// Hoja "Registrar entrada": producto, lote, caducidad (si el producto la lleva) y unidades
Future<void> mostrarEntradaSheet(BuildContext context) {
  final RfAlmacenCubit cubit = context.read<RfAlmacenCubit>();
  return mostrarHojaFarmacia<void>(
    context,
    builder: (_) => BlocProvider<RfAlmacenCubit>.value(value: cubit, child: const _EntradaSheet()),
  );
}

class _EntradaSheet extends StatefulWidget {
  const _EntradaSheet();

  @override
  State<_EntradaSheet> createState() => _EntradaSheetState();
}

class _EntradaSheetState extends State<_EntradaSheet> {
  final TextEditingController _lote = TextEditingController();
  final TextEditingController _cantidad = TextEditingController();
  ProductoEntity? _producto;
  DateTime? _caducidad;

  int get _unidades => int.tryParse(_cantidad.text) ?? 0;

  bool get _valido => _producto != null && _unidades > 0 && (!_producto!.tieneCaducidad || _caducidad != null);

  @override
  void dispose() {
    _lote.dispose();
    _cantidad.dispose();
    super.dispose();
  }

  Future<void> _elegirCaducidad() async {
    final DateTime hoy = DateUtils.dateOnly(DateTime.now());
    final DateTime? f = await showDatePicker(
      context: context,
      initialDate: _caducidad ?? DateTime(hoy.year + 1, hoy.month, hoy.day),
      firstDate: hoy,
      lastDate: DateTime(hoy.year + 10),
      helpText: 'Fecha de caducidad',
    );
    if (f != null) {
      setState(() => _caducidad = f);
    }
  }

  Future<void> _guardar() async {
    final NavigatorState navigator = Navigator.of(context);
    final ProductoEntity p = _producto!;
    final String lote = _lote.text.trim().toUpperCase();
    final String? error = await context.read<RfAlmacenCubit>().registrarEntrada(
      LineaRecepcionCompra(
        productoId: p.id,
        cantidad: _unidades,
        lote: lote.isEmpty ? null : lote,
        fechaCaducidad: _caducidad,
      ),
    );
    if (!mounted) {
      return;
    }
    if (error == null) {
      navigator.pop();
    }
    await showProfessionalResultDialog(
      navigator.context,
      title: error == null ? 'Entrada registrada' : 'No se ha podido registrar',
      message: error ?? '${rfUds(_unidades)} de ${p.nombre}${lote.isEmpty ? '' : ' (lote $lote)'} en el almacén.',
      icon: error == null ? Icons.check_circle_outline : Icons.error_outline,
      iconColor: error == null ? AppColors.success : AppColors.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    final RfAlmacenState state = context.watch<RfAlmacenCubit>().state;
    final bool ocupado = state.procesando;
    final DateTime? cad = _caducidad;
    return RfHojaStitch(
      titulo: 'Registrar entrada',
      ocupado: ocupado,
      children: <Widget>[
        RfCampoEtiquetado(
          etiqueta: 'Producto',
          child: _SelectorProducto(
            productos: state.productos,
            enabled: !ocupado,
            onElegir: (ProductoEntity? p) => setState(() {
              _producto = p;
              _caducidad = p?.tieneCaducidad ?? false ? _caducidad : null;
            }),
          ),
        ),
        RfCampoEtiquetado(
          etiqueta: 'Lote',
          child: TextField(
            controller: _lote,
            enabled: !ocupado,
            textCapitalization: TextCapitalization.characters,
            textInputAction: TextInputAction.next,
            style: JefaturaTexto.monoMd,
            decoration: rfDecoracionCampo(hint: 'Ej. NX-2026-12'),
          ),
        ),
        if (_producto?.tieneCaducidad ?? false)
          RfCampoEtiquetado(
            etiqueta: 'Caducidad',
            child: OutlinedButton.icon(
              onPressed: ocupado ? null : _elegirCaducidad,
              icon: const Icon(Icons.event_outlined, color: AppColors.primary),
              label: Text(cad == null ? 'Elegir fecha' : rfFechaCorta.format(cad), style: JefaturaTexto.monoMd),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                alignment: Alignment.centerLeft,
                backgroundColor: AppColors.surface,
                side: const BorderSide(color: AppColors.outline),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ),
        RfCampoEtiquetado(
          etiqueta: 'Cantidad (uds)',
          child: TextField(
            controller: _cantidad,
            enabled: !ocupado,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            inputFormatters: <TextInputFormatter>[FilteringTextInputFormatter.digitsOnly],
            onChanged: (_) => setState(() {}),
            decoration: rfDecoracionCampo(hint: 'Unidades recibidas'),
          ),
        ),
        const SizedBox(height: 4),
        RfBotonPrincipal(texto: 'Guardar entrada', ocupado: ocupado, onPressed: _valido ? _guardar : null),
      ],
    );
  }
}

/// Producto del catálogo con búsqueda por nombre o código nacional
class _SelectorProducto extends StatelessWidget {
  const _SelectorProducto({required this.productos, required this.enabled, required this.onElegir});

  final List<ProductoEntity> productos;
  final bool enabled;
  final ValueChanged<ProductoEntity?> onElegir;

  @override
  Widget build(BuildContext context) {
    return Autocomplete<ProductoEntity>(
      displayStringForOption: (ProductoEntity p) => p.nombre,
      optionsBuilder: (TextEditingValue v) {
        final String q = v.text.trim().toLowerCase();
        return q.isEmpty
            ? productos.take(30)
            : productos
                  .where(
                    (ProductoEntity p) =>
                        p.nombre.toLowerCase().contains(q) || CodigoNacional.coincide(p.codigoNacional, q),
                  )
                  .take(30);
      },
      onSelected: onElegir,
      fieldViewBuilder: (_, TextEditingController controller, FocusNode foco, VoidCallback onSubmit) => TextField(
        controller: controller,
        focusNode: foco,
        enabled: enabled,
        textInputAction: TextInputAction.next,
        onSubmitted: (_) => onSubmit(),
        // Al escribir de nuevo se descarta el producto elegido hasta seleccionar otro
        onChanged: (_) => onElegir(null),
        decoration: rfDecoracionCampo(hint: 'Buscar producto…').copyWith(
          prefixIcon: const Icon(Icons.search_rounded, color: AppColors.onSurfaceMuted),
        ),
      ),
    );
  }
}
