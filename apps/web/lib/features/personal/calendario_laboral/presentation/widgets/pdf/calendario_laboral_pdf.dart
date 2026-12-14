import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/personal/calendario_laboral/domain/calendario_laboral.dart';
import 'package:ambutrack_web/features/personal/calendario_laboral/presentation/widgets/calendario_estilo.dart';
import 'package:ambutrack_web/features/personal/calendario_laboral/presentation/widgets/pdf/calendario_pdf_anual.dart';
import 'package:ambutrack_web/features/personal/calendario_laboral/presentation/widgets/pdf/calendario_pdf_bloques.dart';
import 'package:ambutrack_web/features/personal/domain/entities/personal_entity.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

/// PDF del calendario laboral (A4 apaisado):
/// - anual: los 12 meses en una página con totales, saldos y leyenda;
/// - mensual: tabla día a día con turno, horario, horas planificadas/fichadas e incidencias.
class CalendarioLaboralPdf {
  CalendarioLaboralPdf({required this.persona, required this.anio, required this.dias, required this.saldos, this.mes});

  final PersonalEntity persona;
  final int anio;

  /// null → informe anual
  final int? mes;
  final Map<DateTime, DiaLaboral> dias;
  final List<SaldoAusenciaEntity> saldos;

  bool get _anual => mes == null;

  String get _periodo => _anual ? 'Año $anio' : '${CalendarioEstilo.meses[mes! - 1]} $anio';

  /// Abre la vista previa del navegador para imprimir o guardar
  Future<void> imprimir() async {
    final String nombre = persona.nombreCompleto.trim().replaceAll(RegExp(r'\s+'), '_');
    final String sufijo = _anual ? '$anio' : '$anio-${mes.toString().padLeft(2, '0')}';
    await Printing.layoutPdf(
      name: 'Calendario_laboral_${nombre}_$sufijo.pdf',
      onLayout: (PdfPageFormat _) => generar(),
    );
  }

  Future<Uint8List> generar() async {
    debugPrint('📄 CalendarioLaboralPdf: ${persona.nombreCompleto} · $_periodo');
    final pw.ThemeData tema = await _tema();
    final List<DiaLaboral> diasPeriodo = _anual
        ? dias.values.toList()
        : CalendarioLaboralCalculator.delMes(dias, anio, mes!);
    final ResumenCalendario resumen = ResumenCalendario.de(diasPeriodo);
    final pw.Document doc = pw.Document(title: 'Calendario laboral ${persona.nombreCompleto}', theme: tema);
    final pw.Widget cabecera = CalendarioPdfBloques.cabecera(persona: persona, periodo: _periodo);
    if (_anual) {
      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4.landscape,
          margin: const pw.EdgeInsets.all(20),
          build: (pw.Context ctx) => pw.Column(
            children: <pw.Widget>[
              cabecera,
              pw.Expanded(
                child: CalendarioPdfAnual.anio(anio: anio, dias: dias),
              ),
              pw.SizedBox(height: 8),
              CalendarioPdfAnual.pieAnual(resumen: resumen, saldos: saldos, anio: anio),
              pw.SizedBox(height: 4),
              _pie(ctx),
            ],
          ),
        ),
      );
    } else {
      doc.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4.landscape,
          margin: const pw.EdgeInsets.all(24),
          header: (pw.Context _) => cabecera,
          footer: _pie,
          build: (pw.Context _) => <pw.Widget>[
            CalendarioPdfBloques.totales(resumen),
            pw.SizedBox(height: 10),
            CalendarioPdfBloques.tablaMes(diasPeriodo),
          ],
        ),
      );
    }
    return doc.save();
  }

  static Future<pw.ThemeData> _tema() async {
    try {
      return pw.ThemeData.withFont(base: await PdfGoogleFonts.robotoRegular(), bold: await PdfGoogleFonts.robotoBold());
    } catch (e) {
      debugPrint('⚠️ CalendarioLaboralPdf: sin Roboto, uso Helvetica ($e)');
      return pw.ThemeData.base();
    }
  }

  pw.Widget _pie(pw.Context ctx) => pw.Row(
    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
    children: <pw.Widget>[
      pw.Text(
        'Generado el ${DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now())}',
        style: pw.TextStyle(fontSize: 7, color: CalendarioPdfBloques.gris500),
      ),
      pw.Text(
        'Página ${ctx.pageNumber} de ${ctx.pagesCount}',
        style: pw.TextStyle(fontSize: 7, color: CalendarioPdfBloques.gris500),
      ),
    ],
  );
}
