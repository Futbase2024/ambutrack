import 'dart:async';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/utils/crud_operation_handler.dart';
import 'package:ambutrack_web/core/widgets/dialogs/result_dialog.dart';
import 'package:ambutrack_web/core/widgets/gestion/form/gestion_form.dart';
import 'package:ambutrack_web/core/widgets/loading/app_loading_indicator.dart';
import 'package:ambutrack_web/features/administracion/multicentro/presentation/bloc/multicentro_bloc.dart';
import 'package:ambutrack_web/features/administracion/multicentro/presentation/bloc/multicentro_event.dart';
import 'package:ambutrack_web/features/administracion/multicentro/presentation/bloc/multicentro_state.dart';
import 'package:ambutrack_web/features/administracion/multicentro/presentation/widgets/empresa_documentos/empresa_logo_picker.dart';
import 'package:ambutrack_web/features/administracion/multicentro/presentation/widgets/empresa_documentos/parte_vista_previa.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Edición del logo y de los datos de la empresa que salen en los documentos
class EmpresaDocumentosFormDialog extends StatefulWidget {
  const EmpresaDocumentosFormDialog({required this.empresa, super.key});

  final EmpresaTenantEntity empresa;

  @override
  State<EmpresaDocumentosFormDialog> createState() => _EmpresaDocumentosFormDialogState();
}

class _EmpresaDocumentosFormDialogState extends State<EmpresaDocumentosFormDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _razonSocial = TextEditingController(text: widget.empresa.razonSocial);
  late final TextEditingController _cif = TextEditingController(text: widget.empresa.cif);
  late final TextEditingController _direccion = TextEditingController(text: widget.empresa.direccion);
  late final TextEditingController _telefono = TextEditingController(text: widget.empresa.telefono);
  late final TextEditingController _email = TextEditingController(text: widget.empresa.email);

  LogoSeleccionado? _logoNuevo;
  bool _quitarLogo = false;
  bool _isSaving = false;

  String? get _logoUrlActual => _quitarLogo ? null : widget.empresa.logoUrl;

  @override
  void dispose() {
    for (final TextEditingController c in <TextEditingController>[_razonSocial, _cif, _direccion, _telefono, _email]) {
      c.dispose();
    }
    super.dispose();
  }

  static String? _texto(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();

  EmpresaTenantEntity get _editada => widget.empresa.copyWith(
        razonSocial: () => _texto(_razonSocial),
        cif: () => _texto(_cif)?.toUpperCase(),
        direccion: () => _texto(_direccion),
        telefono: () => _texto(_telefono),
        email: () => _texto(_email),
        logoUrl: () => _logoUrlActual,
      );

  Future<void> _elegirLogo() async {
    try {
      final LogoSeleccionado? logo = await EmpresaLogoArchivo.elegir();
      if (logo != null && mounted) {
        setState(() {
          _logoNuevo = logo;
          _quitarLogo = false;
        });
      }
    } on FormatException catch (e) {
      if (mounted) {
        await showResultDialog(
          context: context,
          title: 'Logo no válido',
          message: e.message,
          type: ResultType.warning,
        );
      }
    }
  }

  void _quitar() => setState(() {
        _logoNuevo = null;
        _quitarLogo = true;
      });

  Future<void> _vistaPrevia() async {
    try {
      await ParteVistaPrevia.abrir(empresa: _editada, logoNuevo: _logoNuevo);
    } catch (e) {
      debugPrint('❌ Vista previa del parte: $e');
      if (mounted) {
        await showResultDialog(
          context: context,
          title: 'No se pudo generar la vista previa',
          message: 'Revisa el logo e inténtalo de nuevo.',
          details: e.toString(),
          type: ResultType.error,
        );
      }
    }
  }

  Future<void> _onSave() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    setState(() => _isSaving = true);
    unawaited(
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext _) => const AppLoadingOverlay(
          message: 'Actualizando empresa...',
          color: AppColors.secondary,
          icon: Icons.edit,
        ),
      ),
    );
    context.read<MulticentroBloc>().add(
          MulticentroEmpresaGuardarRequested(
            empresa: _editada,
            logoBytes: _logoNuevo?.bytes,
            logoExtension: _logoNuevo?.extension,
            quitarLogo: _quitarLogo && widget.empresa.logoUrl != null,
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

    if (state is MulticentroEmpresaGuardada) {
      CrudOperationHandler.handleSuccess(
        context: context,
        isSaving: _isSaving,
        isEditing: true,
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
        title: 'Logo y datos para documentos',
        subtitle: widget.empresa.nombre,
        icon: Icons.business_center,
        formKey: _formKey,
        isEditing: true,
        isSaving: _isSaving,
        saveLabel: 'Actualizar',
        onSave: _onSave,
        children: <Widget>[
          const GestionFormSection(title: 'Logo', first: true),
          EmpresaLogoPicker(
            logoUrl: _logoUrlActual,
            nuevo: _logoNuevo,
            onElegir: _elegirLogo,
            onQuitar: _isSaving ? null : _quitar,
          ),
          const GestionFormSection(title: 'Datos que aparecen en los partes'),
          GestionFormRow(
            label: 'Razón social',
            child: GestionTextField(controller: _razonSocial, hint: 'Si se deja vacío se usa el nombre'),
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
            label: 'Dirección',
            child: GestionTextField(controller: _direccion, hint: 'Calle, nº, localidad'),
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
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: OutlinedButton.icon(
              onPressed: _isSaving ? null : _vistaPrevia,
              icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
              label: const Text('Vista previa del parte'),
              style: OutlinedButton.styleFrom(foregroundColor: AppColors.primary),
            ),
          ),
        ],
      ),
    );
  }
}
