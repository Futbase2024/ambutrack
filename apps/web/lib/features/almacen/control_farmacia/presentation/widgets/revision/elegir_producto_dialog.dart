import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_sizes.dart';
import 'package:ambutrack_web/core/widgets/buttons/app_button.dart';
import 'package:ambutrack_web/core/widgets/dropdowns/app_searchable_dropdown.dart';
import 'package:flutter/material.dart';

/// Elige un producto del catálogo. Devuelve su id (o null si se cancela).
///
/// Con [pedirSeccion] también pregunta la sección de la hoja y devuelve "id|SECCIÓN".
Future<String?> mostrarElegirProductoDialog(
  BuildContext context, {
  required List<ProductoFarmaciaEntity> catalogo,
  String? actual,
  String? textoHoja,
  List<String> secciones = const <String>[],
  bool pedirSeccion = false,
}) {
  return showDialog<String>(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext _) => _ElegirProductoDialog(
      catalogo: catalogo,
      actual: actual,
      textoHoja: textoHoja,
      secciones: secciones,
      pedirSeccion: pedirSeccion,
    ),
  );
}

class _ElegirProductoDialog extends StatefulWidget {
  const _ElegirProductoDialog({
    required this.catalogo,
    required this.secciones,
    required this.pedirSeccion,
    this.actual,
    this.textoHoja,
  });

  final List<ProductoFarmaciaEntity> catalogo;
  final String? actual;
  final String? textoHoja;
  final List<String> secciones;
  final bool pedirSeccion;

  @override
  State<_ElegirProductoDialog> createState() => _ElegirProductoDialogState();
}

class _ElegirProductoDialogState extends State<_ElegirProductoDialog> {
  late String? _producto = widget.actual;
  late final TextEditingController _seccion = TextEditingController(
    text: widget.secciones.isEmpty ? '' : widget.secciones.first,
  );

  @override
  void dispose() {
    _seccion.dispose();
    super.dispose();
  }

  bool get _listo => _producto != null && (!widget.pedirSeccion || _seccion.text.trim().isNotEmpty);

  void _aceptar() {
    if (!_listo) {
      return;
    }
    Navigator.of(context).pop(widget.pedirSeccion ? '$_producto|${_seccion.text.trim().toUpperCase()}' : _producto);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.radiusLarge)),
      child: SafeArea(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Padding(
            padding: const EdgeInsets.all(AppSizes.paddingLarge),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  widget.pedirSeccion ? 'Añadir producto a la hoja' : 'Producto del catálogo',
                  style: const TextStyle(
                    fontSize: AppSizes.fontLarge,
                    fontWeight: FontWeight.w700,
                    color: AppColors.gray900,
                  ),
                ),
                if (widget.textoHoja != null) ...<Widget>[
                  const SizedBox(height: AppSizes.spacingSmall),
                  Text('En la hoja: ${widget.textoHoja}', style: const TextStyle(color: AppColors.gray600)),
                ],
                const SizedBox(height: AppSizes.spacingLarge),
                AppSearchableDropdown<String>(
                  value: _producto,
                  label: 'Producto',
                  hint: 'Busca por nombre',
                  prefixIcon: Icons.inventory_2_outlined,
                  items: widget.catalogo
                      .map(
                        (ProductoFarmaciaEntity p) => AppSearchableDropdownItem<String>(
                          value: p.id,
                          label: p.categoria == null ? p.nombre : '${p.nombre} · ${p.categoria}',
                        ),
                      )
                      .toList(),
                  onChanged: (String? v) => setState(() => _producto = v),
                ),
                if (widget.pedirSeccion) ...<Widget>[
                  const SizedBox(height: AppSizes.spacingMedium),
                  TextField(
                    controller: _seccion,
                    textInputAction: TextInputAction.done,
                    textCapitalization: TextCapitalization.characters,
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (_) => _aceptar(),
                    decoration: InputDecoration(
                      labelText: 'Sección de la hoja',
                      helperText: widget.secciones.isEmpty ? null : 'Existentes: ${widget.secciones.join(', ')}',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ],
                const SizedBox(height: AppSizes.spacingLarge),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: <Widget>[
                    AppButton(
                      label: 'Cancelar',
                      variant: AppButtonVariant.outline,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    const SizedBox(width: AppSizes.spacingSmall),
                    AppButton(label: 'Aceptar', icon: Icons.check, onPressed: _listo ? _aceptar : null),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
