part of '../turno_form_dialog.dart';

/// Cuerpo del formulario de turnos.
///
/// Crear: sugerencias + tipo/horas + resumen de asignación (los selectores
/// quedan plegados en "Más opciones"). Editar: todo desplegado.
class _TurnoFormBody extends StatelessWidget {
  const _TurnoFormBody({required this.s});

  final _TurnoFormDialogState s;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const GestionFormSection(title: 'Turno', first: true),
        if (!s._isEditing) _SugerenciasRow(s: s),
        _HorarioSection(s: s),
        const GestionFormSection(title: 'Asignación'),
        if (!s._isEditing)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: TurnoResumenCard(
              datos: s._resumenAsignacion,
              expanded: s._masOpciones,
              onToggle: s._toggleMasOpciones,
            ),
          ),
        if (s._masOpciones) _AsignacionSection(key: ValueKey<int>(s._revisionAsignacion), s: s),
      ],
    );
  }
}

/// Tarjetas "Habitual" y "Último turno" (o cargando / sin historial)
class _SugerenciasRow extends StatelessWidget {
  const _SugerenciasRow({required this.s});

  final _TurnoFormDialogState s;

  @override
  Widget build(BuildContext context) {
    final SugerenciasTurno sug = s._sugerencias;
    final Widget child;
    if (s._isLoadingSugerencias) {
      child = const TurnoFormLoadingField(text: 'Buscando sus turnos habituales…');
    } else if (sug.vacio) {
      child = const GestionFormReadOnly(value: 'Sin turnos en los últimos 90 días');
    } else {
      child = GestionFormColumns(
        spacing: 12,
        children: <Widget>[
          for (final SugerenciaTurno x in <SugerenciaTurno?>[sug.habitual, sug.ultimo].whereType<SugerenciaTurno>())
            TurnoSugerenciaCard(
              sugerencia: x,
              habitual: identical(x, sug.habitual),
              detalle: s._detalleSugerencia(x),
              total: sug.total,
              selected: identical(x, s._sugerenciaAplicada),
              onTap: () => s._aplicarSugerencia(x),
            ),
          if (sug.ultimo == null) const SizedBox.shrink(),
        ],
      );
    }
    return GestionFormRow(label: 'Sugerencias', child: child);
  }
}

/// Tipo de turno, fecha y horas
class _HorarioSection extends StatelessWidget {
  const _HorarioSection({required this.s});

  final _TurnoFormDialogState s;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        GestionFormRow(
          label: 'Tipo de turno',
          required: true,
          child: TurnoTipoSelector(
            value: s._tipoTurno,
            enabled: s._idPlantillaSeleccionada == null,
            onSelected: s._onTipoManual,
          ),
        ),
        GestionFormColumns(
          children: <Widget>[
            GestionFormRow(
              label: 'Fecha',
              required: true,
              child: TurnoFormDateField(value: s._fechaInicio, onTap: () => s._selectFecha(context)),
            ),
            const SizedBox.shrink(),
          ],
        ),
        GestionFormColumns(
          children: <Widget>[
            GestionFormRow(
              label: 'Hora inicio',
              required: true,
              child: TurnoHoraField(
                controller: s._horaInicioController,
                focusNode: s._horaInicioFocusNode,
                onEditingComplete: () => s._onHoraEditingComplete(s._horaInicioController),
              ),
            ),
            GestionFormRow(
              label: 'Hora fin',
              required: true,
              child: TurnoHoraField(
                controller: s._horaFinController,
                focusNode: s._horaFinFocusNode,
                onEditingComplete: () => s._onHoraEditingComplete(s._horaFinController),
              ),
            ),
          ],
        ),
        GestionFormRow(
          label: '',
          child: TurnoDuracionInfo(horaInicio: s._horaInicioController.text, horaFin: s._horaFinController.text),
        ),
      ],
    );
  }
}
