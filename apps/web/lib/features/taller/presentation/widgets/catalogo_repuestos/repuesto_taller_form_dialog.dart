import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/widgets/gestion/form/gestion_form.dart';
import 'package:ambutrack_web/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:ambutrack_web/features/auth/presentation/bloc/auth_state.dart';
import 'package:ambutrack_web/features/taller/presentation/bloc/repuesto_taller_bloc.dart';
import 'package:ambutrack_web/features/taller/presentation/bloc/repuesto_taller_event.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/catalogo_repuestos/repuesto_taller_form_fields.dart';
import 'package:ambutrack_web/features/taller/presentation/widgets/form/taller_form_components.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

/// Diálogo para crear/editar un repuesto del catálogo del taller
class RepuestoTallerFormDialog extends StatefulWidget {
  const RepuestoTallerFormDialog({required this.proveedores, this.repuesto, super.key});

  final RepuestoTallerEntity? repuesto;
  final List<ProveedorTallerEntity> proveedores;

  @override
  State<RepuestoTallerFormDialog> createState() => _RepuestoTallerFormDialogState();
}

class _RepuestoTallerFormDialogState extends State<RepuestoTallerFormDialog> {
  static const String _empresaFallback = '00000000-0000-0000-0000-000000000001';

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final RepuestoTallerControllers _c = RepuestoTallerControllers();

  FamiliaRepuesto _familia = FamiliaRepuesto.otros;
  String? _proveedorId;
  bool _activo = true;
  bool _isSaving = false;

  bool get _isEditing => widget.repuesto != null;

  @override
  void initState() {
    super.initState();
    final RepuestoTallerEntity? r = widget.repuesto;
    if (r != null) {
      _c.nombre.text = r.nombre;
      _c.codigo.text = r.codigo ?? '';
      _c.ubicacion.text = r.ubicacion ?? '';
      _c.stockActual.text = '${r.stockActual}';
      _c.stockMinimo.text = '${r.stockMinimo}';
      _c.precio.text = GestionFormParse.formatDecimal(r.precioUnitario);
      _c.descripcion.text = r.descripcion ?? '';
      _familia = r.familia;
      _proveedorId = r.proveedorId;
      _activo = r.activo;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  String _empresaId() {
    final AuthState authState = context.read<AuthBloc>().state;
    return authState is AuthAuthenticated ? (authState.user.empresaId ?? _empresaFallback) : _empresaFallback;
  }

  RepuestoTallerEntity _buildEntity() {
    final RepuestoTallerEntity? base = widget.repuesto;
    return RepuestoTallerEntity(
      id: base?.id ?? const Uuid().v4(),
      empresaId: base?.empresaId ?? _empresaId(),
      codigo: textOrNull(_c.codigo)?.toUpperCase(),
      nombre: _c.nombre.text.trim().toUpperCase(),
      descripcion: textOrNull(_c.descripcion),
      familia: _familia,
      stockActual: GestionFormParse.entero(_c.stockActual.text) ?? 0,
      stockMinimo: GestionFormParse.entero(_c.stockMinimo.text) ?? 0,
      ubicacion: textOrNull(_c.ubicacion)?.toUpperCase(),
      proveedorId: _proveedorId,
      precioUnitario: GestionFormParse.decimal(_c.precio.text),
      activo: _activo,
      createdAt: base?.createdAt ?? DateTime.now(),
      updatedAt: DateTime.now(),
    );
  }

  void _onSave() {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    setState(() => _isSaving = true);
    final RepuestoTallerEntity entity = _buildEntity();
    context.read<RepuestoTallerBloc>().add(
          _isEditing
              ? RepuestoTallerUpdateRequested(repuesto: entity)
              : RepuestoTallerCreateRequested(repuesto: entity),
        );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return GestionFormDialog(
      title: _isEditing ? 'Editar repuesto' : 'Nuevo repuesto',
      subtitle: _isEditing ? widget.repuesto!.nombre : null,
      icon: Icons.settings_suggest_outlined,
      formKey: _formKey,
      isEditing: _isEditing,
      isSaving: _isSaving,
      onSave: _onSave,
      children: <Widget>[
        RepuestoTallerFormFields(
          controllers: _c,
          familia: _familia,
          onFamilia: (FamiliaRepuesto v) => setState(() => _familia = v),
          proveedores: widget.proveedores,
          proveedorId: _proveedorId,
          onProveedor: (String? v) => setState(() => _proveedorId = v),
          activo: _activo,
          onActivo: (bool v) => setState(() => _activo = v),
        ),
      ],
    );
  }
}
