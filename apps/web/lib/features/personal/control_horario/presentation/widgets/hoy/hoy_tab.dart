import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_sizes.dart';
import 'package:ambutrack_web/features/informes/domain/informe_models.dart';
import 'package:ambutrack_web/features/informes/presentation/widgets/informe_kpi_row.dart';
import 'package:ambutrack_web/features/personal/control_horario/domain/jornada_entities.dart';
import 'package:ambutrack_web/features/personal/control_horario/presentation/widgets/comun/jornada_chips.dart';
import 'package:ambutrack_web/features/personal/control_horario/presentation/widgets/comun/jornada_formato.dart';
import 'package:ambutrack_web/features/personal/control_horario/presentation/widgets/comun/jornada_timeline.dart';
import 'package:material_ui/material_ui.dart';

/// Pestaña "Hoy": quién está trabajando, quién no ha fichado y línea temporal del día
class HoyTab extends StatelessWidget {
  const HoyTab({required this.periodo, required this.selectedId, required this.onSelect, super.key});

  final ControlHorarioPeriodo periodo;
  final String? selectedId;
  final ValueChanged<JornadaDia> onSelect;

  static const double _colNombre = 250;

  @override
  Widget build(BuildContext context) {
    final List<JornadaDia> js = List<JornadaDia>.of(periodo.jornadas)
      ..sort(
        (JornadaDia a, JornadaDia b) =>
            (a.inicioPlan ?? a.entrada ?? DateTime(9999)).compareTo(b.inicioPlan ?? b.entrada ?? DateTime(9999)),
      );
    int n(EstadoJornada e) => js.where((JornadaDia j) => j.estado == e).length;
    final int retrasos = js
        .where((JornadaDia j) => j.incidencias.any((IncidenciaJornada i) => i.tipo == TipoIncidenciaJornada.retraso))
        .length;
    final Duration horas = js.fold(Duration.zero, (Duration a, JornadaDia j) => a + j.trabajado);
    return Padding(
      padding: const EdgeInsets.all(AppSizes.paddingMedium),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          InformeKpiRow(
            kpis: <InformeKpi>[
              InformeKpi(label: 'Trabajando ahora', valor: '${n(EstadoJornada.enCurso)}'),
              InformeKpi(label: 'Sin fichar', valor: '${n(EstadoJornada.sinFichaje)}', detalle: 'turno ya empezado'),
              InformeKpi(label: 'Retrasos', valor: '$retrasos', detalle: 'más de 30 min'),
              InformeKpi(label: 'Terminaron', valor: '${n(EstadoJornada.completa) + n(EstadoJornada.incompleta)}'),
              InformeKpi(label: 'Por empezar', valor: '${n(EstadoJornada.pendiente)}'),
              InformeKpi(label: 'Horas hoy', valor: JornadaFormato.duracion(horas)),
            ],
          ),
          const SizedBox(height: AppSizes.spacingMedium),
          const Row(
            children: <Widget>[
              SizedBox(width: _colNombre),
              Expanded(child: JornadaTimelineEscala()),
              SizedBox(width: 130),
            ],
          ),
          Expanded(
            child: js.isEmpty
                ? const Center(
                    child: Text('Nadie tiene turno ni ha fichado hoy', style: TextStyle(color: AppColors.gray500)),
                  )
                : ListView.builder(
                    itemCount: js.length,
                    itemBuilder: (BuildContext context, int i) =>
                        _HoyFila(jornada: js[i], seleccionada: js[i].id == selectedId, onTap: () => onSelect(js[i])),
                  ),
          ),
          const Padding(
            padding: EdgeInsets.only(top: 6),
            child: Text(
              'Barra gris: turno planificado · azul: trabajado · verde: en curso · ámbar: sin cerrar',
              style: TextStyle(fontSize: 11.5, color: AppColors.gray500),
            ),
          ),
        ],
      ),
    );
  }
}

class _HoyFila extends StatelessWidget {
  const _HoyFila({required this.jornada, required this.seleccionada, required this.onTap});

  final JornadaDia jornada;
  final bool seleccionada;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: seleccionada ? AppColors.primarySurface : Colors.white,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: AppColors.gray100)),
          ),
          child: Row(
            children: <Widget>[
              SizedBox(
                width: HoyTab._colNombre,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      jornada.personal.nombreCompleto.toUpperCase(),
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                    ),
                    Text(
                      'Turno ${JornadaFormato.turno(jornada)} · ${JornadaFormato.duracion(jornada.trabajado)}',
                      style: const TextStyle(fontSize: 11.5, color: AppColors.gray500),
                    ),
                  ],
                ),
              ),
              Expanded(child: JornadaTimeline(jornada: jornada)),
              SizedBox(
                width: 130,
                child: Padding(
                  padding: const EdgeInsets.only(left: 10),
                  child: JornadaEstadoDot(estado: jornada.estado),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
