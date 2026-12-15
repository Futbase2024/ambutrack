import 'dart:async';

import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/utils/crud_operation_handler.dart';
import 'package:ambutrack_web/core/widgets/gestion/form/gestion_form.dart';
import 'package:ambutrack_web/core/widgets/loading/app_loading_indicator.dart';
import 'package:ambutrack_web/features/administracion/multicentro/presentation/bloc/multicentro_bloc.dart';
import 'package:ambutrack_web/features/administracion/multicentro/presentation/bloc/multicentro_event.dart';
import 'package:ambutrack_web/features/administracion/multicentro/presentation/bloc/multicentro_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Alta de una empresa nueva (solo superadmin).
///
/// Usa la RPC `fn_alta_empresa`, que crea la empresa y le copia los catálogos base.
class EmpresaAltaFormDialog extends StatefulWidget {
  const EmpresaAltaFormDialog({super.key});

  @override
  State<EmpresaAltaFormDialog> createState() => _EmpresaAltaFormDialogState();
}

class _EmpresaAltaFormDialogState extends State<EmpresaAltaFormDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _nombre = TextEditingController();
  final TextEditingController _cif = TextEditingController();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _telefono = TextEditingController();
  final TextEditingController _direccion = TextEditingController();

  bool _isSaving = false;

  @override
  void dispose() {
    for (final TextEditingController c in <TextEditingController>[_nombre, _cif, _email, _telefono, _direccion]) {
      c.dispose();
    }
    super.dispose();
  }

  static String? _texto(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();

  void _onSave() {
    if (_isSaving || !_formKey.currentState!.validate()) {
      return;
    }
    setState(() => _isSaving = true);
    unawaited(
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext _) => const AppLoadingOverlay(
          message: 'Creando empresa...',
          color: AppColors.primary,
          icon: Icons.add_circle_outline,
        ),
      ),
    );
    context.read<MulticentroBloc>().add(
          MulticentroEmpresaAltaRequested(
            nombre: _nombre.text.trim(),
            cif: _texto(_cif)?.toUpperCase(),
            email: _texto(_email),
            telefono: _texto(_telefono),
            direccion: _texto(_direccion),
          ),
        );
  }

  void _onBlocState(BuildContext context, MulticentroState state) {
    if (!_isSaving) {
      return;
    }
    void reset() {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }

    if (state is MulticentroEmpresaCreada) {
      CrudOperationHandler.handleSuccess(
        context: context,
        isSaving: _isSaving,
        isEditing: false,
        entityName: 'Empresa',
        onComplete: reset,
      );
    } else if (state is MulticentroGuardarError) {
      CrudOperationHandler.handleError(
        context: context,
        isSaving: _isSaving,
        errorMessage: state.message,
        onComplete: reset,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<MulticentroBloc, MulticentroState>(
      listener: _onBlocState,
      child: GestionFormDialog(
        title: 'Nueva empresa',
        subtitle: 'Se crearán también sus catálogos base',
        icon: Icons.add_business_outlined,
        formKey: _formKey,
        isSaving: _isSaving,
        saveLabel: 'Guardar',
        onSave: _onSave,
        children: <Widget>[
          const GestionFormSection(title: 'Datos de la empresa', first: true),
          GestionFormRow(
            label: 'Nombre',
            required: true,
            child: GestionTextField(
              controller: _nombre,
              hint: 'Nombre comercial',
              validator: (String? v) => (v == null || v.trim().isEmpty) ? 'El nombre es obligatorio' : null,
            ),
          ),
          GestionFormColumns(
            children: <Widget>[
              GestionFormRow(label: 'CIF', child: GestionTextField(controller: _cif, hint: 'B12345678')),
              GestionFormRow(
                label: 'Teléfono',
                child: GestionTextField(controller: _telefono, hint: '956 000 000', keyboardType: TextInputType.phone),
              ),
            ],
          ),
          GestionFormRow(
            label: 'Email',
            child: GestionTextField(
              controller: _email,
              hint: 'contacto@empresa.es',
              keyboardType: TextInputType.emailAddress,
              validator: (String? v) =>
                  (v == null || v.trim().isEmpty || v.contains('@')) ? null : 'Email no válido',
            ),
          ),
          GestionFormRow(
            label: 'Dirección',
            child: GestionTextField(controller: _direccion, hint: 'Calle, nº, localidad'),
          ),
        ],
      ),
    );
  }
}
