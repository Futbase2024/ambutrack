import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/features/personal/calendario_laboral/domain/calendario_laboral.dart';
import 'package:ambutrack_web/features/personal/calendario_laboral/presentation/widgets/calendario_estilo.dart';
import 'package:ambutrack_web/features/personal/calendario_laboral/presentation/widgets/calendario_leyenda.dart';
import 'package:ambutrack_web/features/personal/calendario_laboral/presentation/widgets/pdf/calendario_pdf_bloques.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Bloques del PDF anual: los 12 meses, saldos y leyenda
abstract final class CalendarioPdfAnual {
  static pw.Widget anio({required int anio, required Map<DateTime, DiaLaboral> dias}) {
    return pw.Column(
      children: <pw.Widget>[
        for (int fila = 0; fila < 3; fila++)
          pw.Expanded(
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: <pw.Widget>[
                for (int col = 0; col < 4; col++)
                  pw.Expanded(
                    child: _miniMes(
                      fila * 4 + col + 1,
                      CalendarioLaboralCalculator.delMes(dias, anio, fila * 4 + col + 1),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  static pw.Widget _miniMes(int mes, List<DiaLaboral> dias) {
    final int hueco = dias.first.fecha.weekday - 1;
    final ResumenCalendario r = ResumenCalendario.de(dias);
    return pw.Container(
      margin: const pw.EdgeInsets.all(3),
      padding: const pw.EdgeInsets.all(5),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: CalendarioPdfBloques.gris200, width: 0.6),
        borderRadius: pw.BorderRadius.circular(4),
      ),
      child: pw.Column(
        children: <pw.Widget>[
          pw.Row(
            children: <pw.Widget>[
              pw.Text(
                CalendarioEstilo.meses[mes - 1],
                style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
              ),
              pw.Spacer(),
              pw.Text(
                '${r.diasTurno} t. · ${r.guardias} g. · ${CalendarioEstilo.horas(r.planificado)}',
                style: pw.TextStyle(fontSize: 6.5, color: CalendarioPdfBloques.gris500),
              ),
            ],
          ),
          pw.SizedBox(height: 2),
          pw.Row(
            children: <pw.Widget>[
              for (final String d in CalendarioEstilo.diasSemana)
                pw.Expanded(
                  child: pw.Text(
                    d,
                    textAlign: pw.TextAlign.center,
                    style: pw.TextStyle(fontSize: 6, color: CalendarioPdfBloques.gris500),
                  ),
                ),
            ],
          ),
          for (int s = 0; s < 6; s++)
            pw.Expanded(
              child: pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                children: <pw.Widget>[
                  for (int c = 0; c < 7; c++) pw.Expanded(child: _miniDia(_dia(dias, s * 7 + c - hueco))),
                ],
              ),
            ),
        ],
      ),
    );
  }

  static DiaLaboral? _dia(List<DiaLaboral> dias, int i) => i < 0 || i >= dias.length ? null : dias[i];

  static pw.Widget _miniDia(DiaLaboral? d) {
    if (d == null) {
      return pw.SizedBox();
    }
    final bool libre = d.tipo == TipoDiaLaboral.libre;
    final bool rojoTexto = d.esFestivo || d.fecha.weekday == DateTime.sunday;
    return pw.Container(
      margin: const pw.EdgeInsets.all(0.6),
      alignment: pw.Alignment.center,
      decoration: pw.BoxDecoration(
        color: libre ? null : pdfColor(CalendarioEstilo.color(d)),
        borderRadius: pw.BorderRadius.circular(1.5),
        border: d.esFestivo ? pw.Border.all(color: CalendarioPdfBloques.rojo, width: 0.9) : null,
      ),
      child: pw.Text(
        '${d.fecha.day}',
        style: pw.TextStyle(
          fontSize: 6.5,
          color: libre ? (rojoTexto ? CalendarioPdfBloques.rojo : CalendarioPdfBloques.gris800) : PdfColors.white,
          fontWeight: d.esFestivo ? pw.FontWeight.bold : null,
        ),
      ),
    );
  }

  /// Totales, saldos y leyenda bajo el año
  static pw.Widget pieAnual({
    required ResumenCalendario resumen,
    required List<SaldoAusenciaEntity> saldos,
    required int anio,
  }) {
    // Totales a todo el ancho (cajas legibles); debajo saldos y leyenda
    return pw.Column(
      children: <pw.Widget>[
        CalendarioPdfBloques.totales(resumen),
        pw.SizedBox(height: 6),
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: <pw.Widget>[
            pw.Expanded(flex: 2, child: _saldos(saldos, anio)),
            pw.SizedBox(width: 12),
            pw.Expanded(flex: 3, child: _leyenda()),
          ],
        ),
      ],
    );
  }

  static pw.Widget _saldos(List<SaldoAusenciaEntity> saldos, int anio) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: <pw.Widget>[
        _titulo('SALDOS $anio'),
        if (saldos.isEmpty)
          pw.Text('Sin cupos configurados', style: pw.TextStyle(fontSize: 7, color: CalendarioPdfBloques.gris500)),
        for (final SaldoAusenciaEntity s in saldos)
          pw.Text(
            '${s.nombre}: ${s.diasAprobados} de ${s.diasTotales} · ${CalendarioEstilo.textoSaldo(s).toLowerCase()}',
            style: const pw.TextStyle(fontSize: 7),
          ),
      ],
    );
  }

  static pw.Widget _leyenda() {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: <pw.Widget>[
        _titulo('LEYENDA'),
        pw.Wrap(
          spacing: 8,
          runSpacing: 3,
          children: <pw.Widget>[
            for (final ElementoLeyenda e in CalendarioLeyenda.elementos) _elementoLeyenda(pdfColor(e.color), e.texto),
            _elementoLeyenda(CalendarioPdfBloques.rojo, 'Festivo (borde rojo)', borde: true),
          ],
        ),
      ],
    );
  }

  static pw.Widget _elementoLeyenda(PdfColor color, String texto, {bool borde = false}) => pw.Row(
    mainAxisSize: pw.MainAxisSize.min,
    children: <pw.Widget>[
      pw.Container(
        width: 7,
        height: 7,
        decoration: pw.BoxDecoration(
          color: borde ? null : color,
          border: borde ? pw.Border.all(color: color) : null,
        ),
      ),
      pw.SizedBox(width: 3),
      pw.Text(texto, style: const pw.TextStyle(fontSize: 7)),
    ],
  );

  static pw.Widget _titulo(String t) => pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 3),
    child: pw.Text(
      t,
      style: pw.TextStyle(fontSize: 7.5, color: CalendarioPdfBloques.primario, fontWeight: pw.FontWeight.bold),
    ),
  );
}
