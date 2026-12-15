import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/personal/calendario_laboral/domain/calendario_laboral.dart';
import 'package:ambutrack_web/features/personal/calendario_laboral/presentation/widgets/calendario_estilo.dart';
import 'package:ambutrack_web/features/personal/domain/entities/personal_entity.dart';
import 'package:flutter/material.dart' show Color;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

PdfColor pdfColor(Color c) => PdfColor.fromInt(c.toARGB32());

/// Bloques comunes del PDF del calendario laboral (cabecera y totales)
abstract final class CalendarioPdfBloques {
  static final PdfColor primario = pdfColor(AppColors.primary);
  static final PdfColor superficie = pdfColor(AppColors.primarySurface);
  static final PdfColor gris200 = pdfColor(AppColors.gray200);
  static final PdfColor gris500 = pdfColor(AppColors.gray500);
  static final PdfColor gris800 = pdfColor(AppColors.gray800);
  static final PdfColor rojo = pdfColor(CalendarioEstilo.colorFestivo);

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
}
