import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/dropdowns/app_searchable_dropdown.dart';
import 'package:ambutrack_web/core/widgets/forms/app_text_field.dart';
import 'package:ambutrack_web/features/almacen/presentation/cubit/recepcion_compra_cubit.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

final DateFormat _fecha = DateFormat('dd/MM/yyyy');

/// Selector de fecha con aspecto de campo (caducidad o fecha de factura)
class CampoFechaRecepcion extends StatelessWidget {
  const CampoFechaRecepcion({required this.label, required this.valor, required this.onChanged, super.key});

  final String label;
  final DateTime? valor;
  final ValueChanged<DateTime?> onChanged;

  Future<void> _elegir(BuildContext context) async {
    final DateTime hoy = DateTime.now();
    final DateTime? f = await showDatePicker(
      context: context,
      initialDate: valor ?? hoy,
      firstDate: DateTime(hoy.year - 2),
      lastDate: DateTime(hoy.year + 15),
    );
    if (f != null) {
      onChanged(f);
    }
  }

  @override
  Widget build(BuildContext context) {
    final DateTime? v = valor;
    return InkWell(
      onTap: () => _elegir(context),
      borderRadius: BorderRadius.circular(8),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          isDense: true,
          border: const OutlineInputBorder(),
          suffixIcon: v == null
              ? const Icon(Icons.event, size: 18)
              : IconButton(icon: const Icon(Icons.clear, size: 18), onPressed: () => onChanged(null)),
        ),
        child: Text(v == null ? '—' : _fecha.format(v)),
      ),
    );
  }
}

/// Formulario para añadir una línea (producto, cantidad, lote, caducidad, nº de serie y precio)
class RecepcionLineaForm extends StatefulWidget {
  const RecepcionLineaForm({required this.productos, super.key});

  final List<ProductoEntity> productos;

  @override
  State<RecepcionLineaForm> createState() => _RecepcionLineaFormState();
}

class _RecepcionLineaFormState extends State<RecepcionLineaForm> {
  final TextEditingController _cantidad = TextEditingController(text: '1');
  final TextEditingController _lote = TextEditingController();
  final TextEditingController _serie = TextEditingController();
  final TextEditingController _precio = TextEditingController();
  ProductoEntity? _producto;
  DateTime? _caducidad;
  String? _error;

  @override
  void dispose() {
    _cantidad.dispose();
    _lote.dispose();
    _serie.dispose();
    _precio.dispose();
    super.dispose();
  }

  String? _texto(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();

  void _anadir() {
    final ProductoEntity? p = _producto;
    if (p == null) {
      setState(() => _error = 'Elige un producto.');
      return;
    }
    final LineaRecepcionCompra linea = LineaRecepcionCompra(
      productoId: p.id,
      cantidad: int.tryParse(_cantidad.text) ?? 0,
      lote: _texto(_lote)?.toUpperCase(),
      fechaCaducidad: _caducidad,
      numeroSerie: _texto(_serie)?.toUpperCase(),
      precioUnitario: double.tryParse(_precio.text.replaceAll(',', '.')),
    );
    final String? error = context.read<RecepcionCompraCubit>().anadir(p, linea);
    setState(() {
      _error = error;
      if (error == null) {
        _lote.clear();
        _serie.clear();
        _cantidad.text = '1';
        _caducidad = null;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final ProductoEntity? p = _producto;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        AppSearchableDropdown<ProductoEntity>(
          value: p,
          label: 'Producto',
          hint: 'Busca por nombre',
          items: <AppSearchableDropdownItem<ProductoEntity>>[
            for (final ProductoEntity x in widget.productos)
              AppSearchableDropdownItem<ProductoEntity>(value: x, label: x.nombre.toUpperCase()),
          ],
          onChanged: (ProductoEntity? v) => setState(() {
            _producto = v;
            _error = null;
            if (v?.numeroSerieObligatorio ?? false) {
              _cantidad.text = '1';
            }
          }),
        ),
        const SizedBox(height: 10),
        _FilaCampos(
          cantidad: _cantidad,
          lote: _lote,
          serie: _serie,
          precio: _precio,
          conSerie: p?.numeroSerieObligatorio ?? false,
          caducidad: CampoFechaRecepcion(
            label: (p?.tieneCaducidad ?? false) ? 'Caducidad *' : 'Caducidad',
            valor: _caducidad,
            onChanged: (DateTime? f) => setState(() => _caducidad = f),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                _error ?? _pista(p),
                style: TextStyle(fontSize: 12, color: _error == null ? AppColors.onSurfaceMuted : AppColors.error),
              ),
            ),
            OutlinedButton.icon(onPressed: _anadir, icon: const Icon(Icons.add, size: 18), label: const Text('Añadir')),
          ],
        ),
      ],
    );
  }

  static String _pista(ProductoEntity? p) {
    if (p == null) {
      return 'Añade cada producto recibido. Con nº de serie, una línea por unidad.';
    }
    final List<String> exige = <String>[
      if (p.loteObligatorio) 'lote',
      if (p.tieneCaducidad) 'caducidad',
      if (p.numeroSerieObligatorio) 'nº de serie',
    ];
    return exige.isEmpty ? 'Sin datos obligatorios.' : 'Obligatorio: ${exige.join(', ')}.';
  }
}

class _FilaCampos extends StatelessWidget {
  const _FilaCampos({
    required this.cantidad,
    required this.lote,
    required this.serie,
    required this.precio,
    required this.conSerie,
    required this.caducidad,
  });

  final TextEditingController cantidad;
  final TextEditingController lote;
  final TextEditingController serie;
  final TextEditingController precio;
  final bool conSerie;
  final Widget caducidad;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: <Widget>[
        SizedBox(
          width: 90,
          child: AppTextField(
            controller: cantidad,
            label: 'Cantidad',
            enabled: !conSerie,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.next,
            inputFormatters: <TextInputFormatter>[FilteringTextInputFormatter.digitsOnly],
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: AppTextField(controller: lote, label: 'Lote', textInputAction: TextInputAction.next),
        ),
        const SizedBox(width: 8),
        Expanded(child: caducidad),
        const SizedBox(width: 8),
        if (conSerie) ...<Widget>[
          Expanded(
            child: AppTextField(controller: serie, label: 'Nº de serie *', textInputAction: TextInputAction.next),
          ),
          const SizedBox(width: 8),
        ],
        SizedBox(
          width: 110,
          child: AppTextField(
            controller: precio,
            label: 'Precio ud. (€)',
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textInputAction: TextInputAction.done,
            inputFormatters: <TextInputFormatter>[FilteringTextInputFormatter.allow(RegExp('[0-9.,]'))],
          ),
        ),
      ],
    );
  }
}
