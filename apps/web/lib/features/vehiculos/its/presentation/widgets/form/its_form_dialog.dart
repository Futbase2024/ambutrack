import 'dart:async';

import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/gestion/form/gestion_form.dart';
import 'package:ambutrack_web/core/widgets/handlers/crud_operation_handler.dart';
import 'package:ambutrack_web/core/widgets/loading/app_loading_indicator.dart';
import 'package:ambutrack_web/features/vehiculos/its/presentation/cubit/its_edicion_cubit.dart';
import 'package:ambutrack_web/features/vehiculos/its/presentation/cubit/its_edicion_state.dart';
import 'package:ambutrack_web/features/vehiculos/its/presentation/widgets/form/its_form_body.dart';
import 'package:ambutrack_web/features/vehiculos/its/presentation/widgets/form/its_form_data.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Formulario de ITS de un vehículo (registrar si [its] es null, editar en otro caso).
///
/// Requiere en el contexto un [ItsEdicionCubit]. Se cierra con `true` si se guarda.
class ItsFormDialog extends StatefulWidget {
  const ItsFormDialog({
    required this.vehiculoId,
    required this.matricula,
    required this.intervaloMeses,
    this.its,
    super.key,
  });

  final String vehiculoId;
  final String matricula;

  /// Intervalo de renovación actual del vehículo
  final int intervaloMeses;
  final VehiculoItsEntity? its;

  @override
  State<ItsFormDialog> createState() => _ItsFormDialogState();
}

class _ItsFormDialogState extends State<ItsFormDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final ItsFormData _data = ItsFormData(intervaloActual: widget.intervaloMeses, original: widget.its);
  bool _isSaving = false;

  bool get _isEditing => widget.its != null;

  @override
  void dispose() {
    _data.dispose();
    super.dispose();
  }

  void _onState(BuildContext context, ItsEdicionState state) {
    if (!_isSaving) {
      return;
    }
    if (state.fase == ItsEdicionFase.guardada) {
      CrudOperationHandler.handleSuccess(
        context: context,
        isSaving: _isSaving,
        isEditing: _isEditing,
        entityName: 'ITS',
        onClose: () => setState(() => _isSaving = false),
      );
    } else if (state.fase == ItsEdicionFase.error) {
      CrudOperationHandler.handleError(
        context: context,
        isSaving: _isSaving,
        isEditing: _isEditing,
        entityName: 'ITS',
        errorMessage: state.error ?? 'Error desconocido',
        onClose: () => setState(() => _isSaving = false),
      );
    }
  }

  void _showSavingOverlay() {
    unawaited(
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext _) => AppLoadingOverlay(
          message: _isEditing ? 'Actualizando ITS...' : 'Guardando ITS...',
          color: _isEditing ? AppColors.secondary : AppColors.primary,
          icon: _isEditing ? Icons.edit : Icons.add_circle_outline,
        ),
      ),
    );
  }

  void _onSave() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    setState(() => _isSaving = true);
    _showSavingOverlay();
    unawaited(
      context.read<ItsEdicionCubit>().guardar(
            its: _data.toEntity(vehiculoId: widget.vehiculoId, original: widget.its),
            esNuevo: !_isEditing,
            certificado: _data.certificado,
            nuevoIntervaloMeses: _data.intervaloCambiado,
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<ItsEdicionCubit, ItsEdicionState>(
      listener: _onState,
      child: GestionFormDialog(
        title: _isEditing ? 'Editar ITS' : 'Registrar ITS',
        subtitle: widget.matricula,
        icon: Icons.health_and_safety_outlined,
        formKey: _formKey,
        isEditing: _isEditing,
        isSaving: _isSaving,
        onSave: _onSave,
        children: <Widget>[ItsFormBody(data: _data, onChanged: () => setState(() {}))],
      ),
    );
  }
}
