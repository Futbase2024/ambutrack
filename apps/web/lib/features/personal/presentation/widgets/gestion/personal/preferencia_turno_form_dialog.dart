import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/gestion/form/gestion_form.dart';
import 'package:ambutrack_web/core/widgets/handlers/crud_operation_handler.dart';
import 'package:ambutrack_web/core/widgets/loading/app_loading_indicator.dart';
import 'package:ambutrack_web/features/personal/presentation/bloc/preferencia_turno_cubit.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Abre el formulario de preferencias de turno (crear o editar)
Future<void> mostrarPreferenciaTurnoForm(BuildContext context, {required String nombre}) {
  final PreferenciaTurnoCubit cubit = context.read<PreferenciaTurnoCubit>();
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext _) => BlocProvider<PreferenciaTurnoCubit>.value(
      value: cubit,
      child: PreferenciaTurnoFormDialog(nombre: nombre),
    ),
  );
}

/// Formulario de preferencias de turno de un empleado
class PreferenciaTurnoFormDialog extends StatefulWidget {
  const PreferenciaTurnoFormDialog({required this.nombre, super.key});

  final String nombre;

  @override
  State<PreferenciaTurnoFormDialog> createState() => _PreferenciaTurnoFormDialogState();
}

class _PreferenciaTurnoFormDialogState extends State<PreferenciaTurnoFormDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final PreferenciaTurnoEntity? _previa = context.read<PreferenciaTurnoCubit>().state.preferencia;
  late TipoTurno? _tipo = _previa?.tipoTurnoPreferido;
  late final Set<int> _dias = <int>{...?_previa?.diasSemanaPreferidos};
  late bool _activo = _previa?.activo ?? true;
  late final TextEditingController _horas = TextEditingController(text: _previa?.horasMaximasSemanales?.toString());
  late final TextEditingController _obs = TextEditingController(text: _previa?.observaciones);
  bool _isSaving = false;

  bool get _isEditing => _previa != null;

  @override
  void dispose() {
    _horas.dispose();
    _obs.dispose();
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
      builder: (BuildContext _) => AppLoadingOverlay(
        message: _isEditing ? 'Actualizando preferencias...' : 'Guardando preferencias...',
        color: _isEditing ? AppColors.secondary : AppColors.primary,
        icon: _isEditing ? Icons.edit : Icons.add_circle_outline,
      ),
    );
    final PreferenciaTurnoCubit cubit = context.read<PreferenciaTurnoCubit>();
    cubit.guardar(PreferenciaTurnoEntity(
      id: _previa?.id,
      personalId: cubit.personalId,
      tipoTurnoPreferido: _tipo,
      diasSemanaPreferidos: _dias.toList()..sort(),
      horasMaximasSemanales: int.tryParse(_horas.text.trim()),
      observaciones: _obs.text,
      activo: _activo,
    ));
  }

  void _onState(BuildContext context, PreferenciaTurnoState state) {
    if (!_isSaving) {
      return;
    }
    if (state.operacion == PreferenciaTurnoOperacion.guardada) {
      CrudOperationHandler.handleSuccess(
        context: context,
        isSaving: _isSaving,
        isEditing: _isEditing,
        entityName: 'Preferencias de turno',
        onClose: () => _isSaving = false,
      );
    } else if (state.operacion == PreferenciaTurnoOperacion.error) {
      CrudOperationHandler.handleError(
        context: context,
        isSaving: _isSaving,
        isEditing: _isEditing,
        entityName: 'Preferencias de turno',
        errorMessage: state.error ?? 'Error desconocido',
        onClose: () => setState(() => _isSaving = false),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<PreferenciaTurnoCubit, PreferenciaTurnoState>(
      listener: _onState,
      child: SafeArea(
        child: GestionFormDialog(
          title: 'Preferencias de turno',
          subtitle: widget.nombre.toUpperCase(),
          icon: Icons.tune,
          size: GestionFormSize.small,
          formKey: _formKey,
          isEditing: _isEditing,
          isSaving: _isSaving,
          onSave: _onSave,
          children: <Widget>[
            const GestionFormSection(title: 'Preferencias', first: true),
            GestionFormRow(
              label: 'Turno',
              child: GestionDropdownField<TipoTurno?>(
                value: _tipo,
                options: _opcionesTurno,
                onChanged: (TipoTurno? v) => setState(() => _tipo = v),
              ),
            ),
            GestionFormRow(
              label: 'Días',
              child: _DiasSelector(seleccion: _dias, onChanged: () => setState(() {})),
            ),
            GestionFormRow(
              label: 'Máx. horas/semana',
              child: GestionTextField(
                controller: _horas,
                hint: 'Sin tope propio',
                suffixText: 'h',
                textAlign: TextAlign.end,
                keyboardType: TextInputType.number,
                inputFormatters: <TextInputFormatter>[FilteringTextInputFormatter.digitsOnly],
                validator: _validarHoras,
              ),
            ),
            GestionFormRow(
              label: 'Observaciones',
              multiline: true,
              child: GestionTextField(controller: _obs, maxLines: 3, hint: 'Opcional'),
            ),
            GestionFormRow(
              label: 'Activa',
              child: GestionSwitchField(
                value: _activo,
                text: 'La generación automática las tiene en cuenta',
                onChanged: (bool v) => setState(() => _activo = v),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String? _validarHoras(String? v) {
    final String t = v?.trim() ?? '';
    if (t.isEmpty) {
      return null;
    }
    final int? h = int.tryParse(t);
    return h == null || h < 1 || h > 80 ? 'Entre 1 y 80 horas' : null;
  }

  static final List<GestionOption<TipoTurno?>> _opcionesTurno = <GestionOption<TipoTurno?>>[
    const GestionOption<TipoTurno?>(null, 'Cualquiera'),
    for (final TipoTurno t in TipoTurno.values)
      if (t != TipoTurno.personalizado) GestionOption<TipoTurno?>(t, t.nombre),
  ];
}

/// Selector de días de la semana (L M X J V S D)
class _DiasSelector extends StatelessWidget {
  const _DiasSelector({required this.seleccion, required this.onChanged});

  final Set<int> seleccion;
  final VoidCallback onChanged;

  static const List<String> _letras = <String>['L', 'M', 'X', 'J', 'V', 'S', 'D'];

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: <Widget>[
        for (int d = 1; d <= 7; d++)
          FilterChip(
            label: Text(_letras[d - 1]),
            selected: seleccion.contains(d),
            showCheckmark: false,
            visualDensity: VisualDensity.compact,
            selectedColor: AppColors.primary.withValues(alpha: 0.15),
            side: BorderSide(color: seleccion.contains(d) ? AppColors.primary : AppColors.gray300),
            onSelected: (bool v) {
              v ? seleccion.add(d) : seleccion.remove(d);
              onChanged();
            },
          ),
      ],
    );
  }
}
