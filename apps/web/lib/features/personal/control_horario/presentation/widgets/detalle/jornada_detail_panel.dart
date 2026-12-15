import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/widgets/gestion/gestion_layout.dart';
import 'package:ambutrack_web/features/personal/control_horario/domain/jornada_entities.dart';
import 'package:ambutrack_web/features/personal/control_horario/presentation/widgets/comun/jornada_chips.dart';
import 'package:ambutrack_web/features/personal/control_horario/presentation/widgets/comun/jornada_formato.dart';
import 'package:ambutrack_web/features/personal/control_horario/presentation/widgets/comun/jornada_timeline.dart';
import 'package:ambutrack_web/features/personal/control_horario/presentation/widgets/detalle/jornada_detail_secciones.dart';
import 'package:material_ui/material_ui.dart';

/// Acciones de corrección que ofrece el panel
class JornadaAcciones {
  const JornadaAcciones({required this.onAnadir, required this.onAnular, required this.onResolver});

  /// 'entrada' o 'salida'
  final void Function(JornadaDia jornada, String tipo) onAnadir;
  final void Function(JornadaDia jornada, RegistroHorarioEntity registro) onAnular;
  final void Function(JornadaDia jornada, IncidenciaJornada incidencia, AccionControlHorario accion) onResolver;
}

/// Ficha lateral de una jornada: planificado vs real, fichajes, incidencias y auditoría
class JornadaDetailPanel extends StatelessWidget {
  const JornadaDetailPanel({required this.jornada, required this.acciones, super.key});

  final JornadaDia? jornada;
  final JornadaAcciones acciones;

  @override
  Widget build(BuildContext context) {
    final JornadaDia? j = jornada;
    if (j == null) {
      return const GestionDetailEmpty(message: 'Selecciona una jornada para ver el detalle y corregirla');
    }
    return GestionDetailPanel(
      title: j.personal.nombreCompleto.toUpperCase(),
      badges: <Widget>[
        JornadaEstadoDot(estado: j.estado),
        GestionDotLabel(label: JornadaFormato.fechaCorta(j.fecha), color: AppColors.primary),
      ],
      tabs: <GestionDetailTab>[
        GestionDetailTab(
          label: 'Jornada',
          child: _JornadaTab(jornada: j, acciones: acciones),
        ),
        GestionDetailTab(
          label: 'Auditoría (${j.acciones.length})',
          child: JornadaAuditoria(acciones: j.acciones),
        ),
      ],
    );
  }
}

class _JornadaTab extends StatelessWidget {
  const _JornadaTab({required this.jornada, required this.acciones});

  final JornadaDia jornada;
  final JornadaAcciones acciones;

  @override
  Widget build(BuildContext context) {
    final JornadaDia j = jornada;
    return GestionDetailBody(
      children: <Widget>[
        const GestionDetailSection(title: 'Planificado frente a real'),
        const JornadaTimelineEscala(),
        JornadaTimeline(jornada: j, alto: 10),
        const SizedBox(height: 8),
        GestionDetailField(label: 'Turno', value: JornadaFormato.turno(j)),
        GestionDetailField(
          label: 'Entrada / salida',
          value: '${JornadaFormato.hora(j.entrada)} → ${JornadaFormato.hora(j.salida)}',
        ),
        GestionDetailField(label: 'Trabajado', value: JornadaFormato.duracion(j.trabajado)),
        GestionDetailField(label: 'Planificado', value: JornadaFormato.duracion(j.planificado)),
        GestionDetailField(
          label: 'Diferencia',
          child: Text(
            JornadaFormato.diferencia(j.diferencia),
            style: TextStyle(fontWeight: FontWeight.w600, color: JornadaFormato.colorDiferencia(j.diferencia)),
          ),
        ),
        if (j.ausencia != null) GestionDetailField(label: 'Ausencia', value: j.ausencia!.motivo),
        GestionDetailSection(title: 'Incidencias (${j.pendientes.length} pendientes)'),
        JornadaIncidenciasLista(jornada: j, acciones: acciones),
        const GestionDetailSection(title: 'Fichajes'),
        JornadaFichajesLista(jornada: j, acciones: acciones),
      ],
    );
  }
}
