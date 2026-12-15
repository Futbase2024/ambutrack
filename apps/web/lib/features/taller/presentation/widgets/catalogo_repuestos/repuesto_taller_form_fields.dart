import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/widgets/gestion/form/gestion_form.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/catalogo_repuestos/repuesto_taller_columns.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/form/taller_form_components.dart';
import 'package:material_ui/material_ui.dart';

final List<GestionOption<FamiliaRepuesto>> _familiaOptions = gestionOptionsOf<FamiliaRepuesto>(
  FamiliaRepuesto.values,
  (FamiliaRepuesto f) => f.displayName,
  colorOf: familiaRepuestoColor,
);

/// Controladores de texto del formulario de repuesto
class RepuestoTallerControllers {
  final TextEditingController nombre = TextEditingController();
  final TextEditingController codigo = TextEditingController();
  final TextEditingController ubicacion = TextEditingController();
  final TextEditingController stockActual = TextEditingController(text: '0');
  final TextEditingController stockMinimo = TextEditingController(text: '0');
  final TextEditingController precio = TextEditingController();
  final TextEditingController descripcion = TextEditingController();

  List<TextEditingController> get _all =>
      <TextEditingController>[nombre, codigo, ubicacion, stockActual, stockMinimo, precio, descripcion];

  void dispose() {
    for (final TextEditingController c in _all) {
      c.dispose();
    }
  }
}

/// Campos del formulario de repuesto del catálogo
class RepuestoTallerFormFields extends StatelessWidget {
  const RepuestoTallerFormFields({
    required this.controllers,
    required this.familia,
    required this.onFamilia,
    required this.proveedores,
    required this.proveedorId,
    required this.onProveedor,
    required this.activo,
    required this.onActivo,
    super.key,
  });

  final RepuestoTallerControllers controllers;
  final FamiliaRepuesto familia;
  final ValueChanged<FamiliaRepuesto> onFamilia;
  final List<ProveedorTallerEntity> proveedores;
  final String? proveedorId;
  final ValueChanged<String?> onProveedor;
  final bool activo;
  final ValueChanged<bool> onActivo;

  @override
  Widget build(BuildContext context) {
    final RepuestoTallerControllers c = controllers;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const GestionFormSection(title: 'Repuesto', first: true),
        GestionFormRow(
          label: 'Nombre',
          required: true,
          child: GestionTextField(controller: c.nombre, hint: 'PASTILLAS DE FRENO', validator: GestionFormStyle.requerido),
        ),
        GestionFormColumns(
          children: <Widget>[
            GestionFormRow(label: 'Código', child: GestionTextField(controller: c.codigo, hint: '1123701')),
            GestionFormRow(
              label: 'Familia',
              required: true,
              child: GestionDropdownField<FamiliaRepuesto>(
                value: familia,
                options: _familiaOptions,
                required: true,
                onChanged: (FamiliaRepuesto? v) => v == null ? null : onFamilia(v),
              ),
            ),
          ],
        ),
        const GestionFormSection(title: 'Stock'),
        GestionFormColumns(
          children: <Widget>[
            GestionFormRow(label: 'Disponible', child: GestionIntField(controller: c.stockActual, unit: 'uds')),
            GestionFormRow(label: 'Mínimo', child: GestionIntField(controller: c.stockMinimo, unit: 'uds')),
          ],
        ),
        GestionFormColumns(
          children: <Widget>[
            GestionFormRow(label: 'Ubicación', child: GestionTextField(controller: c.ubicacion, hint: 'TALLER')),
            GestionFormRow(
              label: 'Estado',
              child: GestionSwitchField(value: activo, text: activo ? 'Activo' : 'Inactivo', onChanged: onActivo),
            ),
          ],
        ),
        const GestionFormSection(title: 'Compra'),
        GestionFormColumns(
          children: <Widget>[
            GestionFormRow(
              label: 'Proveedor',
              child: GestionSearchField<String>(
                value: proveedorId,
                hint: 'Buscar proveedor',
                options: proveedores
                    .map((ProveedorTallerEntity p) => GestionOption<String>(p.id, p.nombre))
                    .toList(growable: false),
                onChanged: onProveedor,
              ),
            ),
            GestionFormRow(label: 'Precio unidad', child: GestionMoneyField(controller: c.precio)),
          ],
        ),
        GestionFormRow(
          label: 'Descripción',
          multiline: true,
          child: GestionTextField(controller: c.descripcion, maxLines: 3),
        ),
      ],
    );
  }
}
