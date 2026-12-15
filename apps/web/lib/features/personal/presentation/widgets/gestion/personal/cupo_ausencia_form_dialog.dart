import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/gestion/form/gestion_form.dart';
import 'package:ambutrack_web/core/widgets/handlers/crud_operation_handler.dart';
import 'package:ambutrack_web/core/widgets/loading/app_loading_indicator.dart';
import 'package:ambutrack_web/features/personal/presentation/bloc/cupos_ausencia_cubit.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Abre el formulario de días anuales de un empleado.
/// Con [saldo] edita ese motivo; sin él, permite elegir un motivo sin cupo.
Future<void> mostrarCupoAusenciaForm(BuildContext context, {required String nombre, SaldoAusenciaEntity? saldo}) {
  final CuposAusenciaCubit cubit = context.read<CuposAusenciaCubit>();
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext _) => BlocProvider<CuposAusenciaCubit>.value(
      value: cubit,
      child: CupoAusenciaFormDialog(nombre: nombre, saldo: saldo),
    ),
  );
}

/// Ajuste de días de un empleado para un motivo y año
class CupoAusenciaFormDialog extends StatefulWidget {
  const CupoAusenciaFormDialog({required this.nombre, this.saldo, super.key});

  final String nombre;
  final SaldoAusenciaEntity? saldo;

  @override
  State<CupoAusenciaFormDialog> createState() => _CupoAusenciaFormDialogState();
}

class _CupoAusenciaFormDialogState extends State<CupoAusenciaFormDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _dias = TextEditingController(text: widget.saldo?.diasTotales.toString());
  late String? _tipoId = widget.saldo?.idTipoAusencia;
  bool _isSaving = false;

  bool get _isEditing => widget.saldo != null;

  @override
  void dispose() {
    _dias.dispose();
    super.dispose();
  }

  void _onSave() {
    final String? tipoId = _tipoId;
    if (!(_formKey.currentState?.validate() ?? false) || tipoId == null) {
      return;
    }
    setState(() => _isSaving = true);
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext _) => AppLoadingOverlay(
        message: _isEditing ? 'Actualizando días anuales...' : 'Guardando días anuales...',
        color: _isEditing ? AppColors.secondary : AppColors.primary,
        icon: _isEditing ? Icons.edit : Icons.add_circle_outline,
      ),
    );
    context.read<CuposAusenciaCubit>().guardar(idTipoAusencia: tipoId, dias: int.parse(_dias.text.trim()));
  }

  void _onState(BuildContext context, CuposAusenciaState state) {
    if (!_isSaving) {
      return;
    }
    if (state.operacion == CupoOperacion.guardado) {
      CrudOperationHandler.handleSuccess(
        context: context,
        isSaving: _isSaving,
        isEditing: _isEditing,
        entityName: 'Días anuales',
        onClose: () => _isSaving = false,
      );
    } else if (state.operacion == CupoOperacion.error) {
      CrudOperationHandler.handleError(
        context: context,
        isSaving: _isSaving,
        isEditing: _isEditing,
        entityName: 'Días anuales',
        errorMessage: state.error ?? 'Error desconocido',
        onClose: () => setState(() => _isSaving = false),
      );
    }
  }

  static String? _validar(String? v) {
    final int? d = int.tryParse(v?.trim() ?? '');
    return d == null || d > 366 ? 'Entre 0 y 366 días' : null;
  }

  @override
  Widget build(BuildContext context) {
    final CuposAusenciaState state = context.read<CuposAusenciaCubit>().state;
    final SaldoAusenciaEntity? saldo = widget.saldo;
    return BlocListener<CuposAusenciaCubit, CuposAusenciaState>(
      listener: _onState,
      child: SafeArea(
        child: GestionFormDialog(
          title: 'Días anuales ${state.anio}',
          subtitle: widget.nombre.toUpperCase(),
          icon: Icons.event_note_outlined,
          size: GestionFormSize.small,
          formKey: _formKey,
          isEditing: _isEditing,
          isSaving: _isSaving,
          onSave: _onSave,
          children: <Widget>[
            const GestionFormSection(title: 'Ajuste del trabajador', first: true),
            GestionFormRow(
              label: 'Motivo',
              required: true,
              child: saldo != null
                  ? GestionFormReadOnly(value: saldo.nombre)
                  : GestionDropdownField<String>(
                      value: _tipoId,
                      required: true,
                      options: <GestionOption<String>>[
                        for (final TipoAusenciaEntity t in state.tiposSinCupo) GestionOption<String>(t.id, t.nombre),
                      ],
                      onChanged: (String? v) => setState(() => _tipoId = v),
                    ),
            ),
            GestionFormRow(
              label: 'Días al año',
              required: true,
              child: GestionTextField(
                controller: _dias,
                hint: '0',
                suffixText: 'días',
                textAlign: TextAlign.end,
                keyboardType: TextInputType.number,
                inputFormatters: <TextInputFormatter>[FilteringTextInputFormatter.digitsOnly],
                validator: _validar,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
