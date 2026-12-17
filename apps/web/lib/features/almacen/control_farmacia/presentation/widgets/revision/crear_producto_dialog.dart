import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_sizes.dart';
import 'package:ambutrack_web/core/widgets/buttons/app_button.dart';
import 'package:ambutrack_web/core/widgets/dropdowns/app_dropdown.dart';
import 'package:flutter/material.dart';

/// Datos del producto nuevo que se da de alta desde la revisión
class NuevoProductoFarmacia {
  const NuevoProductoFarmacia({required this.nombre, required this.categoria});

  final String nombre;
  final String categoria;
}

/// Alta rápida en el catálogo de un medicamento de la hoja que no existe.
/// Devuelve el nombre y la categoría, o null si se cancela.
Future<NuevoProductoFarmacia?> mostrarCrearProductoDialog(BuildContext context, {required String nombreHoja}) {
  return showDialog<NuevoProductoFarmacia>(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext _) => _CrearProductoDialog(nombreHoja: nombreHoja),
  );
}

class _CrearProductoDialog extends StatefulWidget {
  const _CrearProductoDialog({required this.nombreHoja});

  final String nombreHoja;

  @override
  State<_CrearProductoDialog> createState() => _CrearProductoDialogState();
}

class _CrearProductoDialogState extends State<_CrearProductoDialog> {
  static const Map<String, String> _categorias = <String, String>{
    'MEDICACION': 'Medicación',
    'FUNGIBLES': 'Fungibles',
    'MATERIAL_AMBULANCIA': 'Material de ambulancia',
    'GASES_MEDICINALES': 'Gases medicinales',
    'OTROS': 'Otros',
  };

  late final TextEditingController _nombre = TextEditingController(text: widget.nombreHoja.toUpperCase());
  String _categoria = 'MEDICACION';

  @override
  void dispose() {
    _nombre.dispose();
    super.dispose();
  }

  void _aceptar() {
    final String nombre = _nombre.text.trim().toUpperCase();
    if (nombre.isEmpty) {
      return;
    }
    Navigator.of(context).pop(NuevoProductoFarmacia(nombre: nombre, categoria: _categoria));
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.radiusLarge)),
      child: SafeArea(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Padding(
            padding: const EdgeInsets.all(AppSizes.paddingLarge),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                const Text(
                  'Crear producto en el catálogo',
                  style: TextStyle(fontSize: AppSizes.fontLarge, fontWeight: FontWeight.w700, color: AppColors.gray900),
                ),
                const SizedBox(height: AppSizes.spacingSmall),
                const Text(
                  'Se da de alta con control de caducidad y queda asignado a esta fila. '
                  'Después puedes completar su ficha en Almacén › Productos.',
                  style: TextStyle(color: AppColors.gray600, height: 1.4),
                ),
                const SizedBox(height: AppSizes.spacingLarge),
                TextField(
                  controller: _nombre,
                  autofocus: true,
                  textInputAction: TextInputAction.next,
                  textCapitalization: TextCapitalization.characters,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(labelText: 'Nombre', border: OutlineInputBorder()),
                ),
                const SizedBox(height: AppSizes.spacingMedium),
                AppDropdown<String>(
                  value: _categoria,
                  label: 'Categoría',
                  clearable: false,
                  items: _categorias.entries
                      .map((MapEntry<String, String> e) => AppDropdownItem<String>(value: e.key, label: e.value))
                      .toList(),
                  onChanged: (String? v) => setState(() => _categoria = v ?? _categoria),
                ),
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
                    AppButton(
                      label: 'Guardar',
                      icon: Icons.add,
                      onPressed: _nombre.text.trim().isEmpty ? null : _aceptar,
                    ),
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
