import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/models/traslado_con_ruta_info.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/jornada_avisos.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/jornada_conductor_resumen.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/jornada_fases.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/planificacion/recurso_turno.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/jornada_conductor/jornada_format.dart';
import 'package:ambutrack_web/features/trafico_diario/presentation/widgets/planificar_traslado_valores.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart' show Color;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

PdfColor _c(Color c) => PdfColor.fromInt(c.toARGB32());

/// Informe imprimible de la jornada de un conductor: trayectos con todas
/// las horas reales, fichaje, totales y alertas (A4 apaisado).
class JornadaPdf {
  JornadaPdf({
    required this.resumen,
    required this.valores,
    required this.dia,
    required this.avisos,
    this.ruta,
  });

  final JornadaConductorResumen resumen;
  final PlanificarTrasladoValores valores;
  final DateTime dia;
  final List<AvisoJornada> avisos;

  /// Ruta calculada (para los km estimados si no hay km reales)
  final List<TrasladoConRutaInfo>? ruta;

  static final PdfColor _primary = _c(AppColors.primary);
  static final PdfColor _surface = _c(AppColors.primarySurface);
  static final PdfColor _gray200 = _c(AppColors.gray200);
  static final PdfColor _gray500 = _c(AppColors.gray500);
  static final PdfColor _gray800 = _c(AppColors.gray800);

  static const List<String> _cabeceras = <String>[
    '#', 'Prog.', 'Tipo', 'Paciente', 'Recorrido', 'Recibido', 'En origen', 'Sale', 'Destino', 'Fin', //
    'Desfase', 'Durac.', 'Km', 'Estado',
  ];
  static const List<double> _anchos = <double>[0.35, 0.6, 0.55, 1.7, 3, 0.7, 0.7, 0.6, 0.7, 0.6, 1, 0.6, 0.5, 1];

  /// Abre la vista previa del navegador para imprimir o guardar en PDF
  Future<void> imprimir() async {
    final String nombre = resumen.recurso.nombreConductor.replaceAll(' ', '_');
    final String fecha = DateFormat('yyyy-MM-dd').format(dia);
    await Printing.layoutPdf(name: 'Jornada_${nombre}_$fecha.pdf', onLayout: (PdfPageFormat _) => generar());
  }

  Future<Uint8List> generar() async {
    debugPrint('📄 JornadaPdf: generando informe de ${resumen.recurso.nombreConductor}');
    final pw.ThemeData tema = await _tema();
    final pw.Document doc = pw.Document(title: 'Jornada ${resumen.recurso.nombreConductor}', theme: tema)
      ..addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4.landscape,
          margin: const pw.EdgeInsets.all(24),
          header: (pw.Context _) => _cabecera(),
          footer: _pie,
          build: (pw.Context _) => <pw.Widget>[
            _totales(),
            pw.SizedBox(height: 10),
            _tabla(),
            if (avisos.isNotEmpty) ...<pw.Widget>[pw.SizedBox(height: 12), _alertas()],
          ],
        ),
      );
    return doc.save();
  }

  static Future<pw.ThemeData> _tema() async {
    try {
      return pw.ThemeData.withFont(base: await PdfGoogleFonts.robotoRegular(), bold: await PdfGoogleFonts.robotoBold());
    } catch (e) {
      debugPrint('⚠️ JornadaPdf: sin Roboto, uso Helvetica ($e)');
      return pw.ThemeData.base();
    }
  }

  pw.Widget _cabecera() {
    final FichajeTurno? f = resumen.recurso.fichaje;
    final RecursoTurno r = resumen.recurso;
    final String turno = 'Turno ${JornadaFormat.hhmm(r.inicio)}-${JornadaFormat.hhmm(r.fin)}';
    final String fichaje = f == null
        ? 'Sin fichaje'
        : 'Fichaje ${JornadaFormat.hhmm(f.entrada)}-${f.cierre == null ? '...' : JornadaFormat.hhmm(f.cierre)}';
    return pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 10),
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(color: _surface, borderRadius: pw.BorderRadius.circular(6)),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: <pw.Widget>[
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: <pw.Widget>[
                pw.Text('JORNADA DEL CONDUCTOR', style: pw.TextStyle(fontSize: 8, color: _primary, letterSpacing: 1)),
                pw.Text(r.nombreConductor, style: pw.TextStyle(fontSize: 15, fontWeight: pw.FontWeight.bold)),
              ],
            ),
          ),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: <pw.Widget>[
              pw.Text(
                DateFormat('EEEE d MMMM yyyy', 'es_ES').format(dia),
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
              ),
              pw.Text('Vehículo ${r.fichaje?.matriculaReal ?? r.matricula} · $turno'),
              pw.Text(fichaje, style: pw.TextStyle(color: _gray500, fontSize: 9)),
            ],
          ),
        ],
      ),
    );
  }

  pw.Widget _totales() {
    final double km = _kmTotal();
    final List<(String, String)> datos = <(String, String)>[
      ('Asignados', '${resumen.traslados.length}'),
      ('Realizados', '${resumen.realizados}'),
      ('Pendientes', '${resumen.pendientes + resumen.enCurso}'),
      ('Cancelados', '${resumen.cancelados.length}'),
      ('Ocupación', resumen.ocupacion == null ? '-' : '${resumen.ocupacion}%'),
      ('Km', km == 0 ? '-' : '${km.round()}'),
    ];
    return pw.Row(
      children: <pw.Widget>[
        for (final (String, String) d in datos)
          pw.Expanded(
            child: pw.Container(
              margin: const pw.EdgeInsets.only(right: 6),
              padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: _gray200),
                borderRadius: pw.BorderRadius.circular(4),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: <pw.Widget>[
                  pw.Text(d.$2, style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold, color: _primary)),
                  pw.Text(d.$1, style: pw.TextStyle(fontSize: 8, color: _gray500)),
                ],
              ),
            ),
          ),
      ],
    );
  }

  /// Km reales (cuentakilómetros) o, si no hay, los estimados de la ruta
  double? _km(TrasladoEntity t) {
    final double? real = t.kmTotales;
    if (real != null && real > 0) {
      return real;
    }
    return ruta?.where((TrasladoConRutaInfo r) => r.traslado.id == t.id).firstOrNull?.distanciaTotalTrasladoKm;
  }

  double _kmTotal() => resumen.traslados.fold<double>(0, (double s, TrasladoEntity t) => s + (_km(t) ?? 0));

  pw.Widget _tabla() {
    final List<TrasladoEntity> filas = <TrasladoEntity>[...resumen.traslados, ...resumen.cancelados];
    return pw.Table(
      border: pw.TableBorder(horizontalInside: pw.BorderSide(color: _gray200, width: 0.5)),
      columnWidths: <int, pw.TableColumnWidth>{
        for (int i = 0; i < _anchos.length; i++) i: pw.FlexColumnWidth(_anchos[i]),
      },
      children: <pw.TableRow>[
        pw.TableRow(
          decoration: pw.BoxDecoration(color: _primary),
          children: <pw.Widget>[
            for (final String h in _cabeceras)
              _celda(h, estilo: pw.TextStyle(fontSize: 7.5, fontWeight: pw.FontWeight.bold, color: PdfColors.white)),
          ],
        ),
        for (int i = 0; i < filas.length; i++) _fila(filas[i], i < resumen.traslados.length ? '${i + 1}' : '-'),
      ],
    );
  }

  pw.TableRow _fila(TrasladoEntity t, String orden) {
    final List<HitoTraslado> h = JornadaFases.hitos(t);
    final int? durac = JornadaFases.duracionReal(t);
    final double? km = _km(t);
    final String terapia = valores.terapia(t);
    final String origen = '${valores.origen(t)} ${_loc(valores.localidadOrigen(t))}';
    final String destino = '${valores.destino(t)} ${_loc(valores.localidadDestino(t))}';
    final String recorrido = '$origen > $destino${terapia.isEmpty ? '' : '\n$terapia'}';
    return pw.TableRow(
      verticalAlignment: pw.TableCellVerticalAlignment.middle,
      children: <pw.Widget>[
        _celda(orden),
        _celda(JornadaFormat.hhmm(t.horaProgramada), estilo: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold)),
        _celda(valores.tipo(t)),
        _celda(valores.paciente(t)),
        _celda(recorrido),
        for (final HitoTraslado x in h) _celda(x.hora == null ? '-' : JornadaFormat.hhmm(x.hora)),
        _celda(JornadaFases.textoDesfase(t)),
        _celda(durac == null ? '-' : '$durac min'),
        _celda(km == null ? '-' : '${km.round()}'),
        _celda(JornadaFormat.estado(t.estado)),
      ],
    );
  }

  static String _loc(String l) => l.isEmpty ? '' : '($l)';

  pw.Widget _celda(String texto, {pw.TextStyle? estilo}) => pw.Padding(
    padding: const pw.EdgeInsets.symmetric(horizontal: 3, vertical: 4),
    child: pw.Text(texto, style: estilo ?? pw.TextStyle(fontSize: 7.5, color: _gray800)),
  );

  pw.Widget _alertas() => pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: <pw.Widget>[
      pw.Text('ALERTAS', style: pw.TextStyle(fontSize: 8, color: _primary, fontWeight: pw.FontWeight.bold)),
      pw.SizedBox(height: 4),
      for (final AvisoJornada a in avisos) pw.Bullet(text: a.texto, style: const pw.TextStyle(fontSize: 8)),
    ],
  );

  pw.Widget _pie(pw.Context ctx) => pw.Row(
    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
    children: <pw.Widget>[
      pw.Text(
        'Generado el ${DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now())}',
        style: pw.TextStyle(fontSize: 7, color: _gray500),
      ),
      pw.Text('Página ${ctx.pageNumber} de ${ctx.pagesCount}', style: pw.TextStyle(fontSize: 7, color: _gray500)),
    ],
  );
}
