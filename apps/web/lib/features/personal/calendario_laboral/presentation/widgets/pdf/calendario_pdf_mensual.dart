import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/personal/calendario_laboral/domain/calendario_laboral.dart';
import 'package:ambutrack_web/features/personal/calendario_laboral/presentation/widgets/calendario_estilo.dart';
import 'package:ambutrack_web/features/personal/calendario_laboral/presentation/widgets/calendario_leyenda.dart';
import 'package:ambutrack_web/features/personal/calendario_laboral/presentation/widgets/pdf/calendario_pdf_bloques.dart';
import 'package:flutter/material.dart' show Color, Colors;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Bloques del PDF mensual: rejilla del mes como en pantalla y panel lateral de resumen
abstract final class CalendarioPdfMensual {
  static const List<String> _diasSemana = <String>[
    'Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes', 'Sábado', 'Domingo', //
  ];

  static final PdfColor _gris600 = pdfColor(AppColors.gray600);
  static final PdfColor _aviso = pdfColor(AppColors.warning);

  /// Color mezclado con blanco (el PDF no respeta bien la transparencia)
  static PdfColor _tinte(Color c, double alpha) => pdfColor(Color.alphaBlend(c.withValues(alpha: alpha), Colors.white));

  // ───────────────────────── Rejilla del mes ─────────────────────────

  static pw.Widget rejilla(List<DiaLaboral> dias) {
    final int hueco = dias.first.fecha.weekday - 1;
    final int semanas = ((hueco + dias.length) / 7).ceil();
    return pw.Container(
      padding: const pw.EdgeInsets.all(6),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: CalendarioPdfBloques.gris200, width: 0.6),
        borderRadius: pw.BorderRadius.circular(6),
      ),
      child: pw.Column(
        children: <pw.Widget>[
          pw.Row(
            children: <pw.Widget>[
              for (int c = 0; c < 7; c++)
                pw.Expanded(
                  child: pw.Padding(
                    padding: const pw.EdgeInsets.only(bottom: 4),
                    child: pw.Text(
                      _diasSemana[c],
                      textAlign: pw.TextAlign.center,
                      style: pw.TextStyle(
                        fontSize: 8,
                        fontWeight: pw.FontWeight.bold,
                        color: c == 6 ? CalendarioPdfBloques.rojo : CalendarioPdfBloques.gris500,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          for (int s = 0; s < semanas; s++)
            pw.Expanded(
              child: pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                children: <pw.Widget>[
                  for (int c = 0; c < 7; c++) pw.Expanded(child: _celda(_dia(dias, s * 7 + c - hueco))),
                ],
              ),
            ),
        ],
      ),
    );
  }

  static DiaLaboral? _dia(List<DiaLaboral> dias, int i) => i < 0 || i >= dias.length ? null : dias[i];

  static pw.Widget _celda(DiaLaboral? d) {
    if (d == null) {
      return pw.SizedBox();
    }
    final bool libre = d.tipo == TipoDiaLaboral.libre;
    return pw.Container(
      margin: const pw.EdgeInsets.all(1.5),
      padding: const pw.EdgeInsets.fromLTRB(4, 3, 4, 3),
      decoration: pw.BoxDecoration(
        color: libre ? PdfColors.white : _tinte(CalendarioEstilo.color(d), 0.07),
        borderRadius: pw.BorderRadius.circular(4),
        border: pw.Border.all(color: CalendarioPdfBloques.gris200, width: 0.6),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: <pw.Widget>[
          _cabeceraDia(d),
          pw.SizedBox(height: 2),
          if (libre) _textoPequeno('Libre') else _ocupacion(d),
          if (d.conTurno) _textoPequeno(CalendarioEstilo.horario(d)),
          pw.Spacer(),
          if (d.pendientes.isNotEmpty)
            _textoPequeno('Incidencia de fichaje', color: _aviso)
          else if (d.conFichajes)
            _textoPequeno('Fichado ${CalendarioEstilo.horas(d.fichado)}'),
        ],
      ),
    );
  }

  static pw.Widget _cabeceraDia(DiaLaboral d) {
    final bool rojo = d.esFestivo || d.fecha.weekday == DateTime.sunday;
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.end,
      children: <pw.Widget>[
        pw.Text(
          '${d.fecha.day}',
          style: pw.TextStyle(
            fontSize: 10,
            fontWeight: pw.FontWeight.bold,
            color: rojo ? CalendarioPdfBloques.rojo : CalendarioPdfBloques.gris800,
          ),
        ),
        if (d.esFestivo) ...<pw.Widget>[
          pw.SizedBox(width: 3),
          pw.Expanded(
            child: pw.Text(
              d.festivo!,
              maxLines: 1,
              overflow: pw.TextOverflow.clip,
              style: pw.TextStyle(fontSize: 6, color: CalendarioPdfBloques.rojo),
            ),
          ),
        ],
      ],
    );
  }

  /// Franja con el turno o la ausencia: fondo suave y borde izquierdo de color
  static pw.Widget _ocupacion(DiaLaboral d) {
    final Color color = CalendarioEstilo.color(d);
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 1.5),
      decoration: pw.BoxDecoration(
        color: _tinte(color, 0.18),
        border: pw.Border(left: pw.BorderSide(color: pdfColor(color), width: 2)),
      ),
      child: pw.Text(
        CalendarioEstilo.etiqueta(d),
        maxLines: 1,
        overflow: pw.TextOverflow.clip,
        style: pw.TextStyle(fontSize: 7.5, fontWeight: pw.FontWeight.bold, color: pdfColor(color)),
      ),
    );
  }

  static pw.Widget _textoPequeno(String texto, {PdfColor? color}) => pw.Padding(
    padding: const pw.EdgeInsets.only(top: 2),
    child: pw.Text(
      texto,
      maxLines: 1,
      overflow: pw.TextOverflow.clip,
      style: pw.TextStyle(fontSize: 6.5, color: color ?? _gris600),
    ),
  );

  // ───────────────────────── Panel lateral ─────────────────────────

  static pw.Widget panel({
    required String periodo,
    required ResumenCalendario resumen,
    required List<SaldoAusenciaEntity> saldos,
    required int anio,
  }) {
    final ResumenCalendario r = resumen;
    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: CalendarioPdfBloques.gris200, width: 0.6),
        borderRadius: pw.BorderRadius.circular(6),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: <pw.Widget>[
          pw.Text(periodo, style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
          _seccion('Jornada'),
          _dato('Turnos entre semana', '${r.diasTurno}'),
          _dato('Guardias (sáb, dom y fest.)', '${r.guardias}', color: pdfColor(AppColors.turnoGuardia)),
          _dato('Días libres', '${r.diasLibres}'),
          if (r.diasConIncidencias > 0) _dato('Días con incidencias', '${r.diasConIncidencias}', color: _aviso),
          _seccion('Horas'),
          _dato('Planificadas', CalendarioEstilo.horas(r.planificado)),
          _dato('Fichadas', CalendarioEstilo.horas(r.fichado)),
          _dato(
            'Diferencia hasta hoy',
            CalendarioEstilo.diferencia(r.diferencia),
            color: pdfColor(CalendarioEstilo.colorDiferencia(r.diferencia)),
          ),
          _seccion('Ausencias'),
          if (r.diasVacaciones == 0 && r.ausenciasPorMotivo.isEmpty) _dato('Sin ausencias', ''),
          if (r.diasVacaciones > 0) _dato('Vacaciones', _dias(r.diasVacaciones), color: pdfColor(AppColors.info)),
          for (final MapEntry<String, int> e in r.ausenciasPorMotivo.entries) _dato(e.key, _dias(e.value)),
          if (saldos.isNotEmpty) ...<pw.Widget>[
            _seccion('Saldos $anio'),
            for (final SaldoAusenciaEntity s in saldos) _saldo(s),
          ],
          _seccion('Leyenda'),
          for (final ElementoLeyenda e in CalendarioLeyenda.elementos) _leyenda(pdfColor(e.color), e.texto),
          _leyenda(CalendarioPdfBloques.rojo, 'Festivo (número en rojo)', borde: true),
        ],
      ),
    );
  }

  static String _dias(int n) => n == 1 ? '1 día' : '$n días';

  static pw.Widget _seccion(String titulo) => pw.Padding(
    padding: const pw.EdgeInsets.only(top: 8, bottom: 3),
    child: pw.Text(
      titulo.toUpperCase(),
      style: pw.TextStyle(
        fontSize: 6.5,
        fontWeight: pw.FontWeight.bold,
        letterSpacing: 0.6,
        color: CalendarioPdfBloques.gris500,
      ),
    ),
  );

  static pw.Widget _dato(String etiqueta, String valor, {PdfColor? color}) => pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 1.2),
    child: pw.Row(
      children: <pw.Widget>[
        pw.Expanded(
          child: pw.Text(etiqueta, style: pw.TextStyle(fontSize: 7.5, color: _gris600)),
        ),
        pw.Text(
          valor,
          style: pw.TextStyle(
            fontSize: 7.5,
            fontWeight: pw.FontWeight.bold,
            color: color ?? CalendarioPdfBloques.gris800,
          ),
        ),
      ],
    ),
  );

  /// "Vacaciones 14 de 30" con barra de progreso y lo que queda
  static pw.Widget _saldo(SaldoAusenciaEntity s) {
    final int lleno = s.diasTotales <= 0 ? 0 : (s.diasAprobados / s.diasTotales * 100).clamp(0, 100).round();
    final Color color = s.esVacaciones ? AppColors.info : AppColors.warning;
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: <pw.Widget>[
          pw.Row(
            children: <pw.Widget>[
              pw.Expanded(
                child: pw.Text(s.nombre, style: pw.TextStyle(fontSize: 7.5, fontWeight: pw.FontWeight.bold)),
              ),
              pw.Text('${s.diasAprobados} de ${s.diasTotales}', style: pw.TextStyle(fontSize: 7, color: _gris600)),
            ],
          ),
          pw.SizedBox(height: 2),
          pw.SizedBox(
            height: 3,
            child: pw.Row(
              children: <pw.Widget>[
                if (lleno > 0)
                  pw.Expanded(
                    flex: lleno,
                    child: pw.Container(color: pdfColor(color)),
                  ),
                if (lleno < 100)
                  pw.Expanded(
                    flex: 100 - lleno,
                    child: pw.Container(color: CalendarioPdfBloques.gris200),
                  ),
              ],
            ),
          ),
          pw.SizedBox(height: 1.5),
          pw.Text(
            CalendarioEstilo.textoSaldo(s),
            style: pw.TextStyle(fontSize: 6.5, color: CalendarioPdfBloques.gris500),
          ),
        ],
      ),
    );
  }

  static pw.Widget _leyenda(PdfColor color, String texto, {bool borde = false}) => pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 1),
    child: pw.Row(
      children: <pw.Widget>[
        pw.Container(
          width: 7,
          height: 7,
          decoration: pw.BoxDecoration(
            color: borde ? PdfColors.white : color,
            borderRadius: pw.BorderRadius.circular(1.5),
            border: borde ? pw.Border.all(color: color) : null,
          ),
        ),
        pw.SizedBox(width: 5),
        pw.Text(texto, style: pw.TextStyle(fontSize: 7, color: _gris600)),
      ],
    ),
  );
}
