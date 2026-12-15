import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/core/theme/app_sizes.dart';
import 'package:ambutrack_web/features/informes/domain/informe_models.dart';
import 'package:ambutrack_web/features/informes/presentation/widgets/informe_bar_chart.dart';
import 'package:ambutrack_web/features/informes/presentation/widgets/informe_kpi_row.dart';
import 'package:ambutrack_web/features/personal/control_horario/domain/jornada_entities.dart';
import 'package:ambutrack_web/features/personal/control_horario/presentation/widgets/comun/jornada_formato.dart';
import 'package:material_ui/material_ui.dart';

/// KPIs y gráficos del resumen mensual
class ResumenCabecera extends StatelessWidget {
  const ResumenCabecera({required this.periodo, super.key});

  final ControlHorarioPeriodo periodo;

  static const int _top = 8;

  @override
  Widget build(BuildContext context) {
    final List<ResumenPersona> rs = periodo.resumenes;
    final int conTurno = rs.fold(0, (int a, ResumenPersona r) => a + r.jornadasConTurno);
    final int retrasos = rs.fold(0, (int a, ResumenPersona r) => a + r.retrasos);
    final int puntualidad = conTurno == 0 ? 100 : (((conTurno - retrasos) * 100) / conTurno).round();
    final int cumplimiento = periodo.planificado == Duration.zero
        ? 0
        : (periodo.trabajado.inMinutes * 100 / periodo.planificado.inMinutes).round();

    final List<ResumenPersona> porExtra = rs.where((ResumenPersona r) => r.extra > Duration.zero).toList()
      ..sort((ResumenPersona a, ResumenPersona b) => b.extra.compareTo(a.extra));
    final List<ResumenPersona> porRetraso = rs.where((ResumenPersona r) => r.retrasos > 0).toList()
      ..sort((ResumenPersona a, ResumenPersona b) => b.minutosRetraso.compareTo(a.minutosRetraso));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        InformeKpiRow(
          kpis: <InformeKpi>[
            InformeKpi(label: 'Horas trabajadas', valor: JornadaFormato.horas(periodo.trabajado)),
            InformeKpi(
              label: 'Planificadas',
              valor: JornadaFormato.horas(periodo.planificado),
              detalle: '$cumplimiento% cumplido',
            ),
            InformeKpi(label: 'Horas extra', valor: JornadaFormato.horas(periodo.extra)),
            InformeKpi(label: 'Puntualidad', valor: '$puntualidad%', detalle: '$retrasos retrasos'),
            InformeKpi(label: 'Incidencias pendientes', valor: '${periodo.incidenciasPendientes}'),
            InformeKpi(label: 'Personas', valor: '${rs.length}'),
          ],
        ),
        const SizedBox(height: AppSizes.spacingMedium),
        SizedBox(
          height: 210,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Expanded(
                child: InformeBarChart(
                  title: 'Horas extra por persona',
                  color: AppColors.info,
                  emptyMessage: 'Sin horas extra en el periodo',
                  items: <InformeBarItem>[
                    for (final ResumenPersona r in porExtra.take(_top))
                      InformeBarItem(
                        label: r.personal.nombreCompleto.toUpperCase(),
                        valor: r.extra.inMinutes.toDouble(),
                        texto: JornadaFormato.duracion(r.extra),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: AppSizes.spacingMedium),
              Expanded(
                child: InformeBarChart(
                  title: 'Minutos de retraso acumulados',
                  color: AppColors.warning,
                  emptyMessage: 'Sin retrasos en el periodo',
                  items: <InformeBarItem>[
                    for (final ResumenPersona r in porRetraso.take(_top))
                      InformeBarItem(
                        label: r.personal.nombreCompleto.toUpperCase(),
                        valor: r.minutosRetraso.toDouble(),
                        texto: '${r.minutosRetraso} min (${r.retrasos})',
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
