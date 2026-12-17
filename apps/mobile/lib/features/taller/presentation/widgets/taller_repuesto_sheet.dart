import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/jefatura/jefatura_stitch.dart';
import 'taller_campos.dart';

/// Datos del repuesto que se añade a una orden
class NuevoRepuestoOrden {
  const NuevoRepuestoOrden({
    required this.descripcion,
    required this.cantidad,
    required this.precio,
    this.repuestoId,
    this.referencia,
  });

  final String descripcion;
  final int cantidad;
  final double precio;

  /// Del catálogo del taller (al instalarlo se descuenta el stock)
  final String? repuestoId;
  final String? referencia;
}

/// Hoja "Añadir repuesto": del catálogo del taller o escrito a mano
Future<NuevoRepuestoOrden?> pedirRepuestoOrden(
  BuildContext context, {
  required Future<List<RepuestoTallerEntity>> Function() catalogo,
}) {
  return showModalBottomSheet<NuevoRepuestoOrden>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: AppColors.surfaceCard,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (_) => _RepuestoSheet(catalogo: catalogo),
  );
}

class _RepuestoSheet extends StatefulWidget {
  const _RepuestoSheet({required this.catalogo});

  final Future<List<RepuestoTallerEntity>> Function() catalogo;

  @override
  State<_RepuestoSheet> createState() => _RepuestoSheetState();
}

class _RepuestoSheetState extends State<_RepuestoSheet> {
  late final Future<List<RepuestoTallerEntity>> _catalogo = widget.catalogo();
  final TextEditingController _descripcion = TextEditingController();
  final TextEditingController _cantidad = TextEditingController(text: '1');
  final TextEditingController _precio = TextEditingController();
  RepuestoTallerEntity? _elegido;

  @override
  void dispose() {
    _descripcion.dispose();
    _cantidad.dispose();
    _precio.dispose();
    super.dispose();
  }

  int? get _cantidadValor => int.tryParse(_cantidad.text.trim());
  double? get _precioValor =>
      _precio.text.trim().isEmpty ? 0 : double.tryParse(_precio.text.trim().replaceAll(',', '.'));
  bool get _valido => _descripcion.text.trim().isNotEmpty && (_cantidadValor ?? 0) > 0 && (_precioValor ?? -1) >= 0;

  void _elegir(RepuestoTallerEntity r) {
    setState(() {
      _elegido = r;
      _descripcion.text = r.nombre;
      final double? precio = r.precioUnitario;
      if (precio != null) {
        _precio.text = precio.toStringAsFixed(2).replaceAll('.', ',');
      }
    });
  }

  void _aceptar() {
    final RepuestoTallerEntity? r = _elegido;
    final bool delCatalogo = r != null && r.nombre == _descripcion.text.trim();
    Navigator.of(context).pop(
      NuevoRepuestoOrden(
        descripcion: _descripcion.text.trim(),
        cantidad: _cantidadValor ?? 1,
        precio: _precioValor ?? 0,
        repuestoId: delCatalogo ? r.id : null,
        referencia: delCatalogo ? r.codigo : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 12, 20, 16 + MediaQuery.viewInsetsOf(context).bottom),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const TallerCabeceraSheet(titulo: 'Añadir repuesto'),
              const TallerEtiqueta('Del catálogo del taller'),
              FutureBuilder<List<RepuestoTallerEntity>>(
                future: _catalogo,
                builder: (BuildContext context, AsyncSnapshot<List<RepuestoTallerEntity>> s) =>
                    _BuscadorCatalogo(catalogo: s.data, error: s.hasError, onElegir: _elegir),
              ),
              const SizedBox(height: 16),
              const TallerEtiqueta('Descripción'),
              TextField(
                controller: _descripcion,
                textInputAction: TextInputAction.next,
                onChanged: (_) => setState(() {}),
                decoration: decoracionTaller('Repuesto o material'),
              ),
              const SizedBox(height: 12),
              _CantidadPrecio(cantidad: _cantidad, precio: _precio, onChanged: () => setState(() {})),
              const SizedBox(height: 16),
              TallerBotonPrincipal(texto: 'Añadir', icono: Icons.add, onPressed: _valido ? _aceptar : null),
            ],
          ),
        ),
      ),
    );
  }
}

class _CantidadPrecio extends StatelessWidget {
  const _CantidadPrecio({required this.cantidad, required this.precio, required this.onChanged});

  final TextEditingController cantidad;
  final TextEditingController precio;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const TallerEtiqueta('Cantidad'),
              TextField(
                controller: cantidad,
                keyboardType: TextInputType.number,
                inputFormatters: <TextInputFormatter>[FilteringTextInputFormatter.digitsOnly],
                textInputAction: TextInputAction.next,
                onChanged: (_) => onChanged(),
                decoration: decoracionTaller('1'),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const TallerEtiqueta('Precio unidad (€)'),
              TextField(
                controller: precio,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: <TextInputFormatter>[FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
                textInputAction: TextInputAction.done,
                onChanged: (_) => onChanged(),
                decoration: decoracionTaller('0,00'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Autocompletado sobre el catálogo (nombre o código), con el stock de cada repuesto
class _BuscadorCatalogo extends StatelessWidget {
  const _BuscadorCatalogo({required this.catalogo, required this.error, required this.onElegir});

  final List<RepuestoTallerEntity>? catalogo;
  final bool error;
  final ValueChanged<RepuestoTallerEntity> onElegir;

  @override
  Widget build(BuildContext context) {
    final List<RepuestoTallerEntity>? lista = catalogo;
    if (error) {
      return const Text('Catálogo no disponible: escribe el repuesto a mano.', style: JefaturaTexto.labelSm);
    }
    if (lista == null) {
      return const LinearProgressIndicator(color: AppColors.primary);
    }
    return Autocomplete<RepuestoTallerEntity>(
      displayStringForOption: (RepuestoTallerEntity r) => r.nombre,
      optionsBuilder: (TextEditingValue v) {
        final String q = v.text.trim().toLowerCase();
        if (q.isEmpty) {
          return const Iterable<RepuestoTallerEntity>.empty();
        }
        return lista
            .where(
              (RepuestoTallerEntity r) =>
                  r.activo && (r.nombre.toLowerCase().contains(q) || (r.codigo ?? '').toLowerCase().contains(q)),
            )
            .take(20);
      },
      onSelected: onElegir,
      fieldViewBuilder: (_, TextEditingController c, FocusNode f, VoidCallback _) => TextField(
        controller: c,
        focusNode: f,
        decoration: decoracionTaller(
          'Buscar por nombre o código',
        ).copyWith(prefixIcon: const Icon(Icons.search_rounded, color: AppColors.onSurfaceMuted)),
      ),
      optionsViewBuilder: (_, AutocompleteOnSelected<RepuestoTallerEntity> elegir, Iterable<RepuestoTallerEntity> o) =>
          _Opciones(opciones: o.toList(), onElegir: elegir),
    );
  }
}

class _Opciones extends StatelessWidget {
  const _Opciones({required this.opciones, required this.onElegir});

  final List<RepuestoTallerEntity> opciones;
  final AutocompleteOnSelected<RepuestoTallerEntity> onElegir;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topLeft,
      child: Material(
        elevation: 4,
        borderRadius: BorderRadius.circular(8),
        color: AppColors.surfaceCard,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 240, maxWidth: 360),
          child: ListView(
            padding: EdgeInsets.zero,
            shrinkWrap: true,
            children: <Widget>[
              for (final RepuestoTallerEntity r in opciones)
                ListTile(
                  dense: true,
                  title: Text(r.nombre, style: JefaturaTexto.labelLg),
                  subtitle: Text(
                    '${r.codigo ?? 'Sin código'} · Stock ${r.stockActual}',
                    style: JefaturaTexto.labelSm.copyWith(
                      color: r.stockActual <= 0 ? AppColors.error : AppColors.onSurfaceMuted,
                    ),
                  ),
                  onTap: () => onElegir(r),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
