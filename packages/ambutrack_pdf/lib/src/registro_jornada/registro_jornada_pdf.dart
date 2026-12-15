import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../parte_diario/parte_diario_pdf.dart';
import '../parte_diario/pdf_componentes.dart';
import '../parte_diario/pdf_estilos.dart';
import 'registro_jornada_data.dart';

/// Registro diario de jornada mensual (una hoja por persona), con firmas.
class RegistroJornadaPdf {
  const RegistroJornadaPdf._();

  static const List<int> _flex = <int>[10, 10, 10, 9, 41];
  static const List<String> _cabeceras = <String>['DÍA', 'ENTRADA', 'SALIDA', 'HORAS', 'OBSERVACIONES'];

  /// Abre el diálogo de impresión / guardar como PDF
  static Future<void> imprimir(List<RegistroJornadaData> registros, {required String nombreArchivo}) async {
    final Uint8List bytes = await generar(registros);
    await Printing.layoutPdf(name: nombreArchivo, onLayout: (PdfPageFormat _) async => bytes);
  }

  /// Abre la hoja de compartir del sistema con el PDF (móvil)
  static Future<void> compartir(List<RegistroJornadaData> registros, {required String nombreArchivo}) async {
    final Uint8List bytes = await generar(registros);
    await Printing.sharePdf(bytes: bytes, filename: '$nombreArchivo.pdf');
  }

  static Future<Uint8List> generar(List<RegistroJornadaData> registros) async {
    debugPrint('📄 RegistroJornadaPdf: ${registros.length} registro(s)');
    final String generado = DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now());
    final pw.Document doc = pw.Document(
      title: 'Registro de jornada',
      author: 'EmerTrack',
      theme: await ParteDiarioPdf.cargarTema(),
    );
    for (final RegistroJornadaData r in registros) {
      doc.addPage(_pagina(r, generado));
    }
    return doc.save();
  }

  static pw.Page _pagina(RegistroJornadaData r, String generado) {
    return pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(PdfEstilos.margen),
      build: (pw.Context context) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: <pw.Widget>[
          PdfComponentes.cabecera(r.empresa, 'Registro diario de jornada'),
          pw.SizedBox(height: 6),
          PdfComponentes.filaCampos(<(String, String)>[('TRABAJADOR/A', r.trabajador), ('D.N.I.', r.dni)]),
          pw.SizedBox(height: 4),
          PdfComponentes.filaCampos(<(String, String)>[('CATEGORÍA', r.categoria), ('PERIODO', r.periodo)]),
          pw.SizedBox(height: 8),
          _tabla(r.filas),
          pw.SizedBox(height: 6),
          _totales(r),
          pw.Spacer(),
          _firmas(),
          pw.SizedBox(height: 6),
          pw.Text(
            'Registro de jornada conforme al art. 34.9 del Estatuto de los Trabajadores. '
            'Se conservará durante cuatro años a disposición de la persona trabajadora, '
            'sus representantes legales y la Inspección de Trabajo y Seguridad Social.',
            style: PdfEstilos.pie,
          ),
          pw.SizedBox(height: 4),
          PdfComponentes.pie(generado, context),
        ],
      ),
    );
  }

  static pw.Widget _celda(String texto, {bool cabecera = false, pw.TextAlign align = pw.TextAlign.center}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 3, vertical: 2.5),
      child: pw.Text(texto, textAlign: align, maxLines: 1, style: cabecera ? PdfEstilos.pastilla : PdfEstilos.celda),
    );
  }

  static pw.Widget _tabla(List<FilaRegistroJornada> filas) {
    return pw.Table(
      border: const pw.TableBorder(
        horizontalInside: pw.BorderSide(color: PdfEstilos.lineaSuave, width: 0.4),
        bottom: pw.BorderSide(color: PdfEstilos.linea, width: PdfEstilos.borde),
      ),
      columnWidths: <int, pw.TableColumnWidth>{
        for (int i = 0; i < _flex.length; i++) i: pw.FlexColumnWidth(_flex[i].toDouble()),
      },
      children: <pw.TableRow>[
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: PdfEstilos.primario),
          children: <pw.Widget>[for (final String c in _cabeceras) _celda(c, cabecera: true)],
        ),
        for (final FilaRegistroJornada f in filas)
          pw.TableRow(
            decoration: f.festivo ? const pw.BoxDecoration(color: PdfColor.fromInt(0xFFF3F4F6)) : null,
            children: <pw.Widget>[
              _celda(f.dia, align: pw.TextAlign.left),
              _celda(f.entrada),
              _celda(f.salida),
              _celda(f.horas),
              _celda(f.observaciones, align: pw.TextAlign.left),
            ],
          ),
      ],
    );
  }

  static pw.Widget _totales(RegistroJornadaData r) {
    return PdfComponentes.filaCampos(<(String, String)>[
      ('TOTAL HORAS TRABAJADAS', r.totalHoras),
      ('HORAS PLANIFICADAS', r.totalPlanificado),
      ('HORAS EXTRA', r.horasExtra),
    ]);
  }

  static pw.Widget _firmas() {
    pw.Widget firma(String quien) => pw.Expanded(
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: <pw.Widget>[
          pw.Text(quien, style: PdfEstilos.etiqueta),
          pw.SizedBox(height: 34),
          pw.Container(height: 0.6, color: PdfEstilos.linea),
          pw.SizedBox(height: 2),
          pw.Text('Firma y fecha', style: PdfEstilos.pie),
        ],
      ),
    );
    return pw.Row(
      children: <pw.Widget>[
        firma('FIRMA DE LA PERSONA TRABAJADORA'),
        pw.SizedBox(width: 40),
        firma('FIRMA Y SELLO DE LA EMPRESA'),
      ],
    );
  }
}
