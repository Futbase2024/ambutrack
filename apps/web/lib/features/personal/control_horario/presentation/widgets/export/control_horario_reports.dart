import 'package:ambutrack_web/core/widgets/gestion/export/gestion_report.dart';
import 'package:ambutrack_web/features/personal/control_horario/domain/jornada_entities.dart';
import 'package:ambutrack_web/features/personal/control_horario/presentation/widgets/comun/jornada_formato.dart';

/// Informes del control horario en el modelo neutro (PDF y Excel)
abstract final class ControlHorarioReports {
  static String _subtitulo(ControlHorarioPeriodo p) =>
      '${JornadaFormato.fecha(p.desde)} – ${JornadaFormato.fecha(p.hasta)}';

  static double _h(Duration d) => (d.inMinutes / 60 * 100).round() / 100;

  static List<GestionReport> todos(ControlHorarioPeriodo p) => <GestionReport>[jornadas(p), ...resumenes(p)];

  static List<GestionReport> resumenes(ControlHorarioPeriodo p) => <GestionReport>[
    resumen(p),
    extra(p),
    puntualidad(p),
  ];

  static GestionReport jornadas(ControlHorarioPeriodo p) {
    return GestionReport(
      title: 'Jornadas',
      subtitle: _subtitulo(p),
      landscape: true,
      sections: <GestionReportSection>[
        GestionReportTable(
          title: 'Jornadas',
          columns: const <GestionReportColumn>[
            GestionReportColumn('Persona', flex: 3),
            GestionReportColumn('Fecha'),
            GestionReportColumn('Turno'),
            GestionReportColumn('Entrada', align: GestionReportAlign.center),
            GestionReportColumn('Salida', align: GestionReportAlign.center),
            GestionReportColumn('Trabajado (h)', align: GestionReportAlign.right),
            GestionReportColumn('Planificado (h)', align: GestionReportAlign.right),
            GestionReportColumn('Estado'),
            GestionReportColumn('Incidencias', flex: 3),
          ],
          rows: <List<Object?>>[
            for (final JornadaDia j in p.jornadas)
              <Object?>[
                j.personal.nombreCompleto.toUpperCase(),
                j.fecha,
                JornadaFormato.turno(j),
                JornadaFormato.hora(j.entrada),
                JornadaFormato.hora(j.salida),
                _h(j.trabajado),
                _h(j.planificado),
                j.estado.etiqueta,
                j.incidencias.map((IncidenciaJornada i) => i.resuelta ? '${i.texto} ✓' : i.texto).join(', '),
              ],
          ],
        ),
      ],
    );
  }

  static GestionReport resumen(ControlHorarioPeriodo p) {
    return GestionReport(
      title: 'Resumen por persona',
      subtitle: _subtitulo(p),
      landscape: true,
      summary: <GestionReportField>[
        GestionReportField('Horas trabajadas', JornadaFormato.horas(p.trabajado)),
        GestionReportField('Horas planificadas', JornadaFormato.horas(p.planificado)),
        GestionReportField('Horas extra', JornadaFormato.horas(p.extra)),
        GestionReportField('Incidencias pendientes', p.incidenciasPendientes, highlight: p.incidenciasPendientes > 0),
      ],
      sections: <GestionReportSection>[
        GestionReportTable(
          title: 'Resumen',
          columns: const <GestionReportColumn>[
            GestionReportColumn('Persona', flex: 3),
            GestionReportColumn('Días', align: GestionReportAlign.right),
            GestionReportColumn('Planificado (h)', align: GestionReportAlign.right),
            GestionReportColumn('Trabajado (h)', align: GestionReportAlign.right),
            GestionReportColumn('Extra (h)', align: GestionReportAlign.right),
            GestionReportColumn('Déficit (h)', align: GestionReportAlign.right),
            GestionReportColumn('Ausencias', align: GestionReportAlign.right),
            GestionReportColumn('Vacaciones', align: GestionReportAlign.right),
            GestionReportColumn('Incidencias', align: GestionReportAlign.right),
          ],
          rows: <List<Object?>>[
            for (final ResumenPersona r in p.resumenes)
              <Object?>[
                r.personal.nombreCompleto.toUpperCase(),
                r.diasTrabajados,
                _h(r.planificado),
                _h(r.trabajado),
                _h(r.extra),
                _h(r.deficit),
                r.diasAusencia,
                r.diasVacaciones,
                r.incidenciasPendientes,
              ],
          ],
        ),
      ],
    );
  }

  static GestionReport extra(ControlHorarioPeriodo p) {
    final List<ResumenPersona> rs = p.resumenes.where((ResumenPersona r) => r.extra > Duration.zero).toList()
      ..sort((ResumenPersona a, ResumenPersona b) => b.extra.compareTo(a.extra));
    return GestionReport(
      title: 'Horas extra',
      subtitle: _subtitulo(p),
      summary: <GestionReportField>[GestionReportField('Total horas extra', JornadaFormato.duracion(p.extra))],
      sections: <GestionReportSection>[
        GestionReportTable(
          title: 'Horas extra',
          emptyMessage: 'Sin horas extra en el periodo',
          columns: const <GestionReportColumn>[
            GestionReportColumn('Persona', flex: 3),
            GestionReportColumn('Horas extra', align: GestionReportAlign.right),
            GestionReportColumn('Horas extra (decimal)', align: GestionReportAlign.right),
          ],
          rows: <List<Object?>>[
            for (final ResumenPersona r in rs)
              <Object?>[r.personal.nombreCompleto.toUpperCase(), JornadaFormato.duracion(r.extra), _h(r.extra)],
          ],
        ),
      ],
    );
  }

  static GestionReport puntualidad(ControlHorarioPeriodo p) {
    final List<ResumenPersona> rs = List<ResumenPersona>.of(p.resumenes)
      ..sort((ResumenPersona a, ResumenPersona b) => a.puntualidad.compareTo(b.puntualidad));
    return GestionReport(
      title: 'Puntualidad y absentismo',
      subtitle: _subtitulo(p),
      sections: <GestionReportSection>[
        GestionReportTable(
          title: 'Puntualidad',
          columns: const <GestionReportColumn>[
            GestionReportColumn('Persona', flex: 3),
            GestionReportColumn('Jornadas', align: GestionReportAlign.right),
            GestionReportColumn('Retrasos', align: GestionReportAlign.right),
            GestionReportColumn('Min. retraso', align: GestionReportAlign.right),
            GestionReportColumn('Puntualidad %', align: GestionReportAlign.right),
            GestionReportColumn('Días ausencia', align: GestionReportAlign.right),
          ],
          rows: <List<Object?>>[
            for (final ResumenPersona r in rs)
              <Object?>[
                r.personal.nombreCompleto.toUpperCase(),
                r.jornadasConTurno,
                r.retrasos,
                r.minutosRetraso,
                r.puntualidad,
                r.diasAusencia,
              ],
          ],
        ),
      ],
    );
  }
}
