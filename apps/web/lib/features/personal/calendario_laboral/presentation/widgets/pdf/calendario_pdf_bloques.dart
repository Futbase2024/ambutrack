import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/personal/calendario_laboral/domain/calendario_laboral.dart';
import 'package:ambutrack_web/features/personal/calendario_laboral/presentation/widgets/calendario_estilo.dart';
import 'package:ambutrack_web/features/personal/control_horario/domain/jornada_entities.dart';
import 'package:ambutrack_web/features/personal/domain/entities/personal_entity.dart';
import 'package:material_ui/material_ui.dart' show Color;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

PdfColor pdfColor(Color c) => PdfColor.fromInt(c.toARGB32());

/// Bloques comunes del PDF del calendario laboral (cabecera, totales, tabla del mes)
abstract final class CalendarioPdfBloques {
  static final PdfColor primario = pdfColor(AppColors.primary);
  static final PdfColor superficie = pdfColor(AppColors.primarySurface);
  static final PdfColor gris200 = pdfColor(AppColors.gray200);
  static final PdfColor gris500 = pdfColor(AppColors.gray500);
  static final PdfColor gris800 = pdfColor(AppColors.gray800);
  static final PdfColor rojo = pdfColor(CalendarioEstilo.colorFestivo);

  static const List<String> _diasSemana = <String>['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];

  static pw.Widget cabecera({required PersonalEntity persona, required String periodo}) {
    final String detalle = <String?>[
      persona.dni,
      persona.categoria,
    ].whereType<String>().where((String s) => s.trim().isNotEmpty).join(' · ');
    return pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 8),
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(color: superficie, borderRadius: pw.BorderRadius.circular(6)),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: <pw.Widget>[
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: <pw.Widget>[
                pw.Text('CALENDARIO LABORAL', style: pw.TextStyle(fontSize: 8, color: primario, letterSpacing: 1)),
                pw.Text(
                  persona.nombreCompleto.toUpperCase(),
                  style: pw.TextStyle(fontSize: 15, fontWeight: pw.FontWeight.bold),
                ),
                if (detalle.isNotEmpty) pw.Text(detalle, style: pw.TextStyle(fontSize: 9, color: gris500)),
              ],
            ),
          ),
          pw.Text(
            periodo,
            style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: primario),
          ),
        ],
      ),
    );
  }

  static pw.Widget totales(ResumenCalendario r) {
    final List<(String, String)> datos = <(String, String)>[
      ('Turnos', '${r.diasTurno}'),
      ('Guardias', '${r.guardias}'),
      ('Libres', '${r.diasLibres}'),
      ('Vacaciones', '${r.diasVacaciones}'),
      ('Ausencias', '${r.diasAusencia}'),
      ('H. planificadas', CalendarioEstilo.horas(r.planificado)),
      ('H. fichadas', CalendarioEstilo.horas(r.fichado)),
      ('Dif. hasta hoy', CalendarioEstilo.diferencia(r.diferencia)),
    ];
    final String motivos = r.ausenciasPorMotivo.entries
        .map((MapEntry<String, int> e) => '${e.key}: ${e.value}')
        .join(' · ');
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: <pw.Widget>[
        pw.Row(
          children: <pw.Widget>[
            for (final (String, String) d in datos)
              pw.Expanded(
                child: pw.Container(
                  margin: const pw.EdgeInsets.only(right: 4),
                  padding: const pw.EdgeInsets.all(5),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: gris200, width: 0.6),
                    borderRadius: pw.BorderRadius.circular(4),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: <pw.Widget>[
                      pw.Text(d.$1, maxLines: 1, style: pw.TextStyle(fontSize: 6.5, color: gris500)),
                      pw.Text(d.$2, maxLines: 1, style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
                    ],
                  ),
                ),
              ),
          ],
        ),
        if (motivos.isNotEmpty)
          pw.Padding(
            padding: const pw.EdgeInsets.only(top: 3),
            child: pw.Text('Ausencias por motivo: $motivos', style: pw.TextStyle(fontSize: 7, color: gris500)),
          ),
      ],
    );
  }

  static const List<String> _cabeceras = <String>[
    'Día', 'Ocupación', 'Horario', 'Planif.', 'Fichado', 'Dif.', 'Observaciones', //
  ];

  static pw.Widget tablaMes(List<DiaLaboral> dias) {
    return pw.Table(
      border: pw.TableBorder(horizontalInside: pw.BorderSide(color: gris200, width: 0.5)),
      columnWidths: const <int, pw.TableColumnWidth>{
        0: pw.FlexColumnWidth(0.8),
        1: pw.FlexColumnWidth(1.6),
        2: pw.FlexColumnWidth(1.4),
        3: pw.FlexColumnWidth(0.7),
        4: pw.FlexColumnWidth(0.7),
        5: pw.FlexColumnWidth(0.7),
        6: pw.FlexColumnWidth(3),
      },
      children: <pw.TableRow>[
        pw.TableRow(
          decoration: pw.BoxDecoration(color: superficie),
          children: <pw.Widget>[
            for (final String h in _cabeceras)
              _celda(
                h,
                estilo: pw.TextStyle(fontSize: 7.5, fontWeight: pw.FontWeight.bold, color: primario),
              ),
          ],
        ),
        for (final DiaLaboral d in dias) _filaDia(d),
      ],
    );
  }

  static pw.TableRow _filaDia(DiaLaboral d) {
    final bool rojoDia = d.esFestivo || d.fecha.weekday == DateTime.sunday;
    final DateTime ahora = DateTime.now();
    final bool pasado = d.fecha.isBefore(DateTime(ahora.year, ahora.month, ahora.day));
    final bool conHoras = pasado && (d.planificado > Duration.zero || d.conFichajes);
    final List<String> obs = <String>[
      if (d.esFestivo) 'Festivo: ${d.festivo}',
      for (final IncidenciaJornada i in d.pendientes) i.texto,
    ];
    return pw.TableRow(
      verticalAlignment: pw.TableCellVerticalAlignment.middle,
      children: <pw.Widget>[
        _celda(
          '${_diasSemana[d.fecha.weekday - 1]} ${d.fecha.day.toString().padLeft(2, '0')}',
          estilo: pw.TextStyle(fontSize: 7.5, color: rojoDia ? rojo : gris800, fontWeight: pw.FontWeight.bold),
        ),
        pw.Row(
          children: <pw.Widget>[
            pw.Container(width: 6, height: 6, color: pdfColor(CalendarioEstilo.color(d))),
            pw.SizedBox(width: 4),
            pw.Expanded(child: _celda(CalendarioEstilo.etiqueta(d))),
          ],
        ),
        _celda(CalendarioEstilo.horario(d)),
        _celda(d.planificado > Duration.zero ? CalendarioEstilo.horas(d.planificado) : ''),
        _celda(d.conFichajes ? CalendarioEstilo.horas(d.fichado) : ''),
        _celda(
          conHoras ? CalendarioEstilo.diferencia(d.diferencia) : '',
          estilo: pw.TextStyle(fontSize: 7.5, color: pdfColor(CalendarioEstilo.colorDiferencia(d.diferencia))),
        ),
        _celda(obs.join(' · ')),
      ],
    );
  }

  static pw.Widget _celda(String texto, {pw.TextStyle? estilo}) => pw.Padding(
    padding: const pw.EdgeInsets.symmetric(horizontal: 3, vertical: 3),
    child: pw.Text(texto, style: estilo ?? pw.TextStyle(fontSize: 7.5, color: gris800)),
  );
}
