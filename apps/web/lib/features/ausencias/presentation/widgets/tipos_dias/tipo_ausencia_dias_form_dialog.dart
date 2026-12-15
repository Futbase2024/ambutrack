import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/gestion/form/gestion_form.dart';
import 'package:ambutrack_web/core/widgets/handlers/crud_operation_handler.dart';
import 'package:ambutrack_web/core/widgets/loading/app_loading_indicator.dart';
import 'package:ambutrack_web/features/ausencias/presentation/bloc/tipos_ausencia_dias_cubit.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Abre el formulario de días al año (convenio) de un tipo de ausencia
Future<void> mostrarTipoAusenciaDiasForm(BuildContext context, {required TipoAusenciaEntity tipo}) {
  final TiposAusenciaDiasCubit cubit = context.read<TiposAusenciaDiasCubit>();
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext _) => BlocProvider<TiposAusenciaDiasCubit>.value(
      value: cubit,
      child: TipoAusenciaDiasFormDialog(tipo: tipo),
    ),
  );
}

/// Edita `tipos_ausencia.dias_anuales` (vacío = sin límite) y `computo_dias`
class TipoAusenciaDiasFormDialog extends StatefulWidget {
  const TipoAusenciaDiasFormDialog({required this.tipo, super.key});

  final TipoAusenciaEntity tipo;

  @override
  State<TipoAusenciaDiasFormDialog> createState() => _TipoAusenciaDiasFormDialogState();
}

class _TipoAusenciaDiasFormDialogState extends State<TipoAusenciaDiasFormDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _dias = TextEditingController(text: widget.tipo.diasAnuales?.toString());
  late ComputoDias _computo = widget.tipo.computoDias;
  bool _isSaving = false;

  static const List<GestionOption<ComputoDias>> _opcionesComputo = <GestionOption<ComputoDias>>[
    GestionOption<ComputoDias>(ComputoDias.laborables, 'Laborables (L-V sin festivos)'),
    GestionOption<ComputoDias>(ComputoDias.naturales, 'Naturales (días seguidos)'),
  ];

  @override
  void dispose() {
    _dias.dispose();
    super.dispose();
  }

  void _onSave() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    setState(() => _isSaving = true);
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext _) => const AppLoadingOverlay(
        message: 'Actualizando días por convenio...',
        color: AppColors.secondary,
        icon: Icons.edit,
      ),
    );
    context.read<TiposAusenciaDiasCubit>().guardarDias(widget.tipo, int.tryParse(_dias.text.trim()), _computo);
  }

  void _onState(BuildContext context, TiposAusenciaDiasState state) {
    if (!_isSaving) {
      return;
    }
    if (state.operacion == TiposDiasOperacion.guardada) {
      CrudOperationHandler.handleSuccess(
        context: context,
        isSaving: _isSaving,
        isEditing: true,
        entityName: 'Días por convenio',
        onClose: () => _isSaving = false,
      );
    } else if (state.operacion == TiposDiasOperacion.error) {
      CrudOperationHandler.handleError(
        context: context,
        isSaving: _isSaving,
        isEditing: true,
        entityName: 'Días por convenio',
        errorMessage: state.error ?? 'Error desconocido',
        onClose: () => setState(() => _isSaving = false),
      );
    }
  }

  static String? _validar(String? v) {
    final String t = v?.trim() ?? '';
    if (t.isEmpty) {
      return null;
    }
    final int? d = int.tryParse(t);
    return d == null || d > 366 ? 'Entre 0 y 366 días' : null;
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<TiposAusenciaDiasCubit, TiposAusenciaDiasState>(
      listener: _onState,
      child: SafeArea(
        child: GestionFormDialog(
          title: 'Días por convenio',
          subtitle: widget.tipo.nombre,
          icon: Icons.event_note_outlined,
          size: GestionFormSize.small,
          formKey: _formKey,
          isEditing: true,
          isSaving: _isSaving,
          onSave: _onSave,
          children: <Widget>[
            const GestionFormSection(title: 'Valor por defecto de la empresa', first: true),
            GestionFormRow(
              label: 'Días al año',
              child: GestionTextField(
                controller: _dias,
                hint: 'Sin límite',
                suffixText: 'días',
                textAlign: TextAlign.end,
                keyboardType: TextInputType.number,
                inputFormatters: <TextInputFormatter>[FilteringTextInputFormatter.digitsOnly],
                validator: _validar,
              ),
            ),
            GestionFormRow(
              label: 'Cómputo',
              child: GestionDropdownField<ComputoDias>(
                value: _computo,
                options: _opcionesComputo,
                enabled: !_isSaving,
                onChanged: (ComputoDias? c) => setState(() => _computo = c ?? ComputoDias.laborables),
              ),
            ),
            const _AyudaComputo(),
          ],
        ),
      ),
    );
  }
}

/// Explicación de laborables / naturales bajo el formulario
class _AyudaComputo extends StatelessWidget {
  const _AyudaComputo();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(top: 8),
      child: Text(
        'Laborables: solo cuentan de lunes a viernes sin festivos de la empresa. '
        'Naturales: cuentan todos los días seguidos (15 días = del 1 al 15). '
        'Al cambiarlo se recalculan las solicitudes y saldos de este motivo.',
        style: TextStyle(fontSize: 11.5, color: AppColors.gray500, height: 1.4),
      ),
    );
  }
}
