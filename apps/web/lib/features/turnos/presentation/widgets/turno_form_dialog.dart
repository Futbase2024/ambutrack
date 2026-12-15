import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/di/locator.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/dialogs/result_dialog.dart';
import 'package:ambutrack_web/core/widgets/gestion/form/gestion_form.dart';
import 'package:ambutrack_web/core/widgets/loading/app_loading_indicator.dart';
import 'package:ambutrack_web/features/contratos/domain/repositories/contrato_repository.dart';
import 'package:ambutrack_web/features/cuadrante/bases/domain/repositories/bases_repository.dart';
import 'package:ambutrack_web/features/cuadrante/dotaciones/domain/repositories/dotaciones_repository.dart';
import 'package:ambutrack_web/features/personal/data/services/tablas_maestras_service.dart';
import 'package:ambutrack_web/features/personal/domain/entities/categoria_personal_entity.dart';
import 'package:ambutrack_web/features/personal/domain/entities/personal_entity.dart';
import 'package:ambutrack_web/features/personal/domain/entities/puesto_entity.dart';
import 'package:ambutrack_web/features/turnos/data/services/sugerencia_turno_loader.dart';
import 'package:ambutrack_web/features/turnos/domain/repositories/plantilla_turno_repository.dart';
import 'package:ambutrack_web/features/turnos/domain/services/categoria_vehiculo.dart';
import 'package:ambutrack_web/features/turnos/domain/services/sugerencia_turno.dart';
import 'package:ambutrack_web/features/turnos/presentation/bloc/turnos_bloc.dart';
import 'package:ambutrack_web/features/turnos/presentation/bloc/turnos_event.dart';
import 'package:ambutrack_web/features/turnos/presentation/bloc/turnos_state.dart';
import 'package:ambutrack_web/features/turnos/presentation/widgets/turno_form/turno_form_fields.dart';
import 'package:ambutrack_web/features/turnos/presentation/widgets/turno_form/turno_form_rapido.dart';
import 'package:ambutrack_web/features/turnos/presentation/widgets/turno_form/turno_form_utils.dart';
import 'package:ambutrack_web/features/vehiculos/domain/repositories/vehiculo_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

part 'turno_form/turno_form_asignacion.dart';
part 'turno_form/turno_form_body.dart';
part 'turno_form/turno_form_catalogos.dart';
part 'turno_form/turno_form_horario.dart';
part 'turno_form/turno_form_puestos.dart';
part 'turno_form/turno_form_sugerencias.dart';

/// Diálogo de formulario para crear/editar turnos.
///
/// Al crear, propone el turno habitual del personal según su historial.
class TurnoFormDialog extends StatefulWidget {
  const TurnoFormDialog({
    super.key,
    this.turno,
    this.personal,
    this.fechaInicio,
  });

  final TurnoEntity? turno;
  final PersonalEntity? personal;
  final DateTime? fechaInicio;

  @override
  State<TurnoFormDialog> createState() => _TurnoFormDialogState();
}

class _TurnoFormDialogState extends State<TurnoFormDialog>
    with _TurnoFormCatalogos, _TurnoFormHorario, _TurnoFormPuestos, _TurnoFormSugerencias {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late TextEditingController _observacionesController;

  String _idPersonal = '';
  String _nombrePersonal = '';
  bool _activo = true;
  bool _isSaving = false;

  bool get _isEditing => widget.turno != null;

  @override
  void initState() {
    super.initState();
    final TurnoEntity? t = widget.turno;
    final PersonalEntity? p = widget.personal;

    _nombrePersonal = t?.nombrePersonal ?? p?.nombreCompleto ?? '';
    _observacionesController = TextEditingController(text: t?.observaciones ?? '');
    _horaInicioController = TextEditingController(
      text: TurnoFormUtils.formatTimeInput(t?.horaInicio ?? TipoTurno.manana.horaInicio),
    );
    _horaFinController = TextEditingController(
      text: TurnoFormUtils.formatTimeInput(t?.horaFin ?? TipoTurno.manana.horaFin),
    );
    _horaInicioFocusNode = FocusNode()..addListener(_onHoraFocusChanged);
    _horaFinFocusNode = FocusNode()..addListener(_onHoraFocusChanged);

    if (t != null) {
      _idPersonal = t.idPersonal;
      _tipoTurno = t.tipoTurno;
      _fechaInicio = t.fechaInicio.toLocal();
      _activo = t.activo;
      _idVehiculo = t.idVehiculo;
      _idContrato = t.idContrato;
      _idBase = t.idBase;
      _categoriaPersonal = t.categoriaPersonal;
      _idDotacion = t.idDotacion;
      _idPuesto = t.idPuesto;
      _masOpciones = true;
    } else {
      // Valores por defecto de la ficha del personal (las sugerencias los sustituyen)
      _idPersonal = p?.id ?? '';
      _categoriaPersonal = p?.categoria;
      _idVehiculo = p?.vehiculoId;
      _idDotacion = p?.dotacionId;
      _idContrato = p?.contratoAsignadoId;
      _idBase = p?.baseId;
      _idPuesto = p?.puestoTrabajoId;
      final DateTime f = widget.fechaInicio ?? DateTime.now();
      _fechaInicio = DateTime(f.year, f.month, f.day);
    }

    _loadCatalogos();
    _loadPuestos();
    if (t == null && _idPersonal.isNotEmpty) {
      _loadSugerencias(_idPersonal);
    }
  }

  @override
  void dispose() {
    _horaInicioFocusNode
      ..removeListener(_onHoraFocusChanged)
      ..dispose();
    _horaFinFocusNode
      ..removeListener(_onHoraFocusChanged)
      ..dispose();
    _observacionesController.dispose();
    _horaInicioController.dispose();
    _horaFinController.dispose();
    super.dispose();
  }

  void _setActivo(bool value) => setState(() => _activo = value);

  void _toggleMasOpciones() => setState(() => _masOpciones = !_masOpciones);

  Future<void> _onTurnosState(BuildContext context, TurnosState state) async {
    if (state is! TurnoCreated && state is! TurnoUpdated && state is! TurnosError) {
      return;
    }
    if (!mounted) {
      return;
    }

    // 1. Cerrar loading overlay y resetear estado
    Navigator.of(context).pop();
    await Future<void>.delayed(Duration.zero);
    if (mounted) {
      setState(() => _isSaving = false);
    }

    if (state is TurnosError) {
      // No cerrar el formulario para permitir corrección
      if (context.mounted) {
        await showResultDialog(
          context: context,
          title: 'Error al Guardar',
          message: _isEditing ? 'No se pudo actualizar el turno.' : 'No se pudo crear el turno.',
          type: ResultType.error,
          details: state.message,
        );
      }
      return;
    }

    debugPrint('✅ TurnoFormDialog: Operación exitosa');
    if (context.mounted) {
      Navigator.of(context).pop();
    }
    await Future<void>.delayed(Duration.zero);
    if (context.mounted) {
      await showResultDialog(
        context: context,
        title: _isEditing ? 'Turno Actualizado' : 'Turno Creado',
        message: _isEditing ? 'El turno se ha actualizado exitosamente.' : 'El nuevo turno se ha creado exitosamente.',
        type: ResultType.success,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<TurnosBloc, TurnosState>(
      listener: _onTurnosState,
      child: GestionFormDialog(
        title: _isEditing ? 'Editar turno' : 'Nuevo turno',
        subtitle: _nombrePersonal.isEmpty ? null : _nombrePersonal,
        icon: _isEditing ? Icons.edit_outlined : Icons.schedule,
        size: GestionFormSize.large,
        formKey: _formKey,
        isEditing: _isEditing,
        isSaving: _isSaving,
        onSave: _handleSave,
        children: <Widget>[_TurnoFormBody(s: this)],
      ),
    );
  }

  void _handleSave() {
    // Los obligatorios de asignación pueden estar plegados: desplegar y validar
    if (!_masOpciones && (_idContrato == null || _categoriaPersonal == null)) {
      setState(() => _masOpciones = true);
      WidgetsBinding.instance.addPostFrameCallback((_) => _formKey.currentState?.validate());
      return;
    }
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isSaving = true);
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) => AppLoadingOverlay(
        message: _isEditing ? 'Actualizando turno...' : 'Creando turno...',
        color: _isEditing ? AppColors.secondaryLight : AppColors.primary,
        icon: _isEditing ? Icons.edit : Icons.add_circle_outline,
      ),
    );

    final TurnoEntity turno = _construirTurno();
    debugPrint('💾 Guardando turno ${turno.tipoTurno.nombre} ${turno.horaInicio}-${turno.horaFin} '
        '| ${turno.fechaInicio} → ${turno.fechaFin}');

    // El BlocListener cierra el diálogo al recibir la respuesta
    if (_isEditing) {
      context.read<TurnosBloc>().add(TurnoUpdateRequested(turno));
    } else {
      context.read<TurnosBloc>().add(TurnoCreateRequested(turno));
    }
  }

  TurnoEntity _construirTurno() {
    final String horaInicio = _horaInicioController.text.trim();
    final String horaFin = _horaFinController.text.trim();
    final TurnoFechas fechas = TurnoFechas.de(_fechaInicio, horaInicio, horaFin);
    final String observaciones = _observacionesController.text.trim();

    return TurnoEntity(
      id: widget.turno?.id ?? const Uuid().v4(),
      idPersonal: _idPersonal,
      nombrePersonal: _nombrePersonal,
      tipoTurno: _tipoTurno,
      fechaInicio: fechas.inicio,
      fechaFin: fechas.fin,
      horaInicio: horaInicio,
      horaFin: horaFin,
      idContrato: _idContrato,
      idBase: _idBase,
      categoriaPersonal: _categoriaPersonal,
      idVehiculo: _muestraVehiculo ? _idVehiculo : null,
      idDotacion: _idDotacion,
      idPuesto: _muestraVehiculo ? null : _idPuesto,
      observaciones: observaciones.isNotEmpty ? observaciones : null,
      activo: _activo,
      origen: widget.turno?.origen ?? OrigenTurno.cuadrante,
      validado: widget.turno?.validado ?? true,
    );
  }
}
