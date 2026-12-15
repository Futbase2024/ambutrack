import 'package:ambutrack_web/core/widgets/gestion/form/gestion_form.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/domain/entities/personal_con_turnos_entity.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/widgets/form/copiar_semana_destinos.dart';
import 'package:ambutrack_web/features/cuadrante/cuadrante_module/presentation/widgets/form/copiar_semana_form_widgets.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// Resultado del diálogo de copiar semana
class CopiarSemanaResult {
  const CopiarSemanaResult({
    required this.semanasDestino,
    required this.saltarFestivos,
    this.idPersonal,
  });

  /// Lunes de cada semana destino
  final List<DateTime> semanasDestino;
  final bool saltarFestivos;
  final List<String>? idPersonal; // null = todos, lista = varios seleccionados
}

/// Diálogo para copiar los turnos de la semana actual a una o varias semanas
class CopiarSemanaDialog extends StatefulWidget {
  const CopiarSemanaDialog({
    required this.semanaActual,
    required this.personalConTurnos,
    super.key,
  });

  /// Fecha de inicio de la semana actual
  final DateTime semanaActual;

  /// Lista de personal disponible
  final List<PersonalConTurnosEntity> personalConTurnos;

  @override
  State<CopiarSemanaDialog> createState() => _CopiarSemanaDialogState();
}

class _CopiarSemanaDialogState extends State<CopiarSemanaDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final DateFormat _formatter = DateFormat('d MMM', 'es_ES');

  Set<DateTime> _destinos = <DateTime>{};
  bool _saltarFestivos = true;
  CopiarSemanaModo _modoSeleccion = CopiarSemanaModo.todos;
  String? _personalSeleccionado; // Para modo "uno"
  final Set<String> _personalSeleccionadoVarios = <String>{}; // Para modo "varios"
  DateTime get _lunesOrigen =>
      DateTime(widget.semanaActual.year, widget.semanaActual.month, widget.semanaActual.day);

  String _rango(DateTime inicio) =>
      '${_formatter.format(inicio)} - ${_formatter.format(DateTime(inicio.year, inicio.month, inicio.day + 6))}';

  void _cambiarModo(CopiarSemanaModo modo) {
    setState(() {
      _modoSeleccion = modo;
      // Limpiar selecciones al cambiar de modo
      _personalSeleccionado = null;
      _personalSeleccionadoVarios.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return GestionFormDialog(
      title: 'Copiar semana de turnos',
      subtitle: _rango(widget.semanaActual),
      icon: Icons.content_copy,
      size: GestionFormSize.small,
      formKey: _formKey,
      saveLabel: 'Continuar',
      onSave: _confirmar,
      children: <Widget>[
        const GestionFormSection(title: 'Origen y destino', first: true),
        GestionFormRow(
          label: 'Semana origen',
          child: GestionFormReadOnly(value: _rango(widget.semanaActual)),
        ),
        GestionFormRow(
          label: 'Copiar a',
          required: true,
          multiline: true,
          child: CopiarSemanaDestinos(
            lunesOrigen: _lunesOrigen,
            seleccionadas: _destinos,
            onChanged: (Set<DateTime> v) => setState(() => _destinos = v),
          ),
        ),
        GestionFormRow(
          label: 'Festivos',
          child: GestionCheckField(
            value: _saltarFestivos,
            text: 'Saltar festivos',
            onChanged: (bool v) => setState(() => _saltarFestivos = v),
          ),
        ),
        const GestionFormSection(title: 'Trabajadores'),
        GestionFormRow(
          label: 'Copiar',
          child: CopiarSemanaModoSelector(modo: _modoSeleccion, onChanged: _cambiarModo),
        ),
        if (_modoSeleccion == CopiarSemanaModo.uno)
          GestionFormRow(
            label: 'Trabajador',
            required: true,
            child: GestionSearchField<String>(
              value: _personalSeleccionado,
              required: true,
              hint: 'Selecciona un trabajador',
              options: widget.personalConTurnos
                  .map((PersonalConTurnosEntity p) => GestionOption<String>(p.personal.id, p.personal.nombreCompleto))
                  .toList(),
              onChanged: (String? value) => setState(() => _personalSeleccionado = value),
            ),
          ),
        if (_modoSeleccion == CopiarSemanaModo.varios)
          GestionFormRow(
            label: 'Trabajadores',
            required: true,
            multiline: true,
            child: CopiarSemanaPersonalChecklist(
              personal: widget.personalConTurnos,
              seleccionados: _personalSeleccionadoVarios,
              onChanged: () => setState(() {}),
            ),
          ),
        const CopiarSemanaAviso(),
      ],
    );
  }

  bool _puedeConfirmar() {
    if (_destinos.isEmpty) {
      return false;
    }

    switch (_modoSeleccion) {
      case CopiarSemanaModo.todos:
        return true;
      case CopiarSemanaModo.uno:
        return _personalSeleccionado != null;
      case CopiarSemanaModo.varios:
        return _personalSeleccionadoVarios.isNotEmpty;
    }
  }

  void _confirmar() {
    final bool valido = _formKey.currentState?.validate() ?? false;
    if (!valido || !_puedeConfirmar()) {
      return;
    }

    List<String>? idPersonal;

    switch (_modoSeleccion) {
      case CopiarSemanaModo.todos:
        idPersonal = null; // null = todos
      case CopiarSemanaModo.uno:
        idPersonal = _personalSeleccionado != null ? <String>[_personalSeleccionado!] : null;
      case CopiarSemanaModo.varios:
        idPersonal = _personalSeleccionadoVarios.toList();
    }

    debugPrint('📋 CopiarSemanaDialog: ${_destinos.length} semanas, personal: ${idPersonal?.length ?? 'todos'}');
    Navigator.of(context).pop(
      CopiarSemanaResult(
        semanasDestino: _destinos.toList()..sort(),
        saltarFestivos: _saltarFestivos,
        idPersonal: idPersonal,
      ),
    );
  }
}
