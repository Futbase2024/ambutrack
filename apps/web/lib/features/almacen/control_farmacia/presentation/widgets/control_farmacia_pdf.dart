import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/pdf/pdf_tema.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/almacen/control_farmacia/domain/caducidad_farmacia.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

/// PDF de una revisión de farmacia: la hoja de control (mismo formato que la de papel)
/// y la hoja de pedido con lo que está a cero o caduca ya.
class ControlFarmaciaPdf {
  const ControlFarmaciaPdf._();

  static final PdfColor _primary = PdfColor.fromInt(AppColors.primary.toARGB32());
  static final PdfColor _gray = PdfColor.fromInt(AppColors.gray500.toARGB32());
  static final PdfColor _border = PdfColor.fromInt(AppColors.gray400.toARGB32());
  static final PdfColor _seccionBg = PdfColor.fromInt(AppColors.infoSoft.toARGB32());
  static final PdfColor _avisoBg = PdfColor.fromInt(AppColors.warningSoft.toARGB32());
  static final PdfColor _error = PdfColor.fromInt(AppColors.error.toARGB32());

  static final DateFormat _fecha = DateFormat('dd/MM/yyyy');

  /// Hoja de control de caducidades de la revisión
  static Future<void> imprimirControl(RevisionFarmaciaEntity revision, List<RevisionFarmaciaLineaEntity> lineas) async {
    final String nombre = 'CONTROL_CADUCIDAD_FARMACIA_${DateFormat('yyyyMMdd').format(revision.fecha)}';
    debugPrint('🖨️ ControlFarmaciaPdf: $nombre (${lineas.length} líneas)');
    final pw.Document doc = pw.Document(theme: await PdfTema.cargar())
      ..addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(32),
          header: (pw.Context _) => _cabecera('CONTROL CADUCIDAD FARMACIA', revision),
          footer: _pie,
          build: (pw.Context _) => <pw.Widget>[
            for (final MapEntry<String, List<RevisionFarmaciaLineaEntity>> s in _porSeccion(lineas).entries)
              _tablaSeccion(s.key, s.value, revision.fecha),
          ],
        ),
      );
    await Printing.layoutPdf(name: nombre, onLayout: (PdfPageFormat _) async => doc.save());
  }

  /// Hoja de pedido: productos a cero y productos que caducan este mes o ya caducados
  static Future<void> imprimirPedido(RevisionFarmaciaEntity revision, List<RevisionFarmaciaLineaEntity> lineas) async {
    final String nombre = 'PEDIDO_FARMACIA_${DateFormat('yyyyMMdd').format(revision.fecha)}';
    final List<RevisionFarmaciaLineaEntity> faltas = lineas
        .where((RevisionFarmaciaLineaEntity l) => l.cantidadContada == 0)
        .toList();
    final List<RevisionFarmaciaLineaEntity> caducan = lineas.where((RevisionFarmaciaLineaEntity l) {
      final EstadoCaducidad? e = l.cantidadContada > 0
          ? CaducidadFarmacia.peor(l.caducidades, hoy: revision.fecha)
          : null;
      return e == EstadoCaducidad.caducada || e == EstadoCaducidad.esteMes;
    }).toList();
    debugPrint('🖨️ ControlFarmaciaPdf: $nombre (${faltas.length} faltas, ${caducan.length} caducan)');
    final pw.Document doc = pw.Document(theme: await PdfTema.cargar())
      ..addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(32),
          header: (pw.Context _) => _cabecera('HOJA DE PEDIDO · FARMACIA', revision),
          footer: _pie,
          build: (pw.Context _) => <pw.Widget>[
            _titulo('Productos a cero (${faltas.length})'),
            _tablaPedido(faltas, conCaducidad: false),
            pw.SizedBox(height: 18),
            _titulo('Caducan este mes o ya caducados: reponer (${caducan.length})'),
            _tablaPedido(caducan, conCaducidad: true),
          ],
        ),
      );
    await Printing.layoutPdf(name: nombre, onLayout: (PdfPageFormat _) async => doc.save());
  }

  static Map<String, List<RevisionFarmaciaLineaEntity>> _porSeccion(List<RevisionFarmaciaLineaEntity> lineas) {
    final List<RevisionFarmaciaLineaEntity> ordenadas = <RevisionFarmaciaLineaEntity>[...lineas]
      ..sort((RevisionFarmaciaLineaEntity a, RevisionFarmaciaLineaEntity b) => a.orden.compareTo(b.orden));
    final Map<String, List<RevisionFarmaciaLineaEntity>> grupos = <String, List<RevisionFarmaciaLineaEntity>>{};
    for (final RevisionFarmaciaLineaEntity l in ordenadas) {
      grupos.putIfAbsent(l.seccion, () => <RevisionFarmaciaLineaEntity>[]).add(l);
    }
    return grupos;
  }

  static pw.Widget _cabecera(String titulo, RevisionFarmaciaEntity r) {
    final pw.TextStyle etiqueta = pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold);
    return pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 14),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: <pw.Widget>[
          pw.Text(
            titulo,
            style: pw.TextStyle(fontSize: 15, fontWeight: pw.FontWeight.bold, color: _primary),
          ),
          pw.SizedBox(height: 6),
          pw.Row(
            children: <pw.Widget>[
              pw.Text('REVISADO POR: ', style: etiqueta),
              pw.Expanded(child: pw.Text(r.revisadoPorNombre, style: const pw.TextStyle(fontSize: 9))),
              pw.Text('FECHA REVISIÓN: ', style: etiqueta),
              pw.Text(_fecha.format(r.fecha), style: const pw.TextStyle(fontSize: 9)),
            ],
          ),
          if (r.almacenNombre != null)
            pw.Text('Almacén: ${r.almacenNombre}', style: pw.TextStyle(fontSize: 8, color: _gray)),
        ],
      ),
    );
  }

  static pw.Widget _pie(pw.Context ctx) => pw.Align(
    alignment: pw.Alignment.centerRight,
    child: pw.Text('Página ${ctx.pageNumber} de ${ctx.pagesCount}', style: pw.TextStyle(fontSize: 8, color: _gray)),
  );

  static pw.Widget _titulo(String texto) => pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 6),
    child: pw.Text(
      texto,
      style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: _primary),
    ),
  );

  static pw.Widget _celda(String texto, {bool negrita = false, PdfColor? fondo, PdfColor? color}) {
    return pw.Container(
      color: fondo,
      padding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 4),
      child: pw.Text(
        texto,
        style: pw.TextStyle(fontSize: 9, fontWeight: negrita ? pw.FontWeight.bold : null, color: color),
      ),
    );
  }

  static pw.Widget _tablaSeccion(String seccion, List<RevisionFarmaciaLineaEntity> lineas, DateTime fecha) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 10),
      child: pw.Table(
        border: pw.TableBorder.all(color: _border, width: 0.5),
        columnWidths: const <int, pw.TableColumnWidth>{
          0: pw.FlexColumnWidth(4),
          1: pw.FlexColumnWidth(1.4),
          2: pw.FlexColumnWidth(1.4),
          3: pw.FlexColumnWidth(1.4),
          4: pw.FlexColumnWidth(),
        },
        children: <pw.TableRow>[
          pw.TableRow(
            children: <pw.Widget>[
              _celda(seccion, negrita: true, fondo: _seccionBg),
              for (int i = 0; i < 3; i++) _celda('CADUCIDAD', negrita: true),
              _celda('TOTAL', negrita: true),
            ],
          ),
          for (final RevisionFarmaciaLineaEntity l in lineas) _filaControl(l, fecha),
        ],
      ),
    );
  }

  static pw.TableRow _filaControl(RevisionFarmaciaLineaEntity l, DateTime fecha) {
    final List<String> cols = List<String>.filled(3, '');
    for (int i = 0; i < l.caducidades.length; i++) {
      final String f = CaducidadFarmacia.formato(l.caducidades[i]);
      cols[i < 3 ? i : 2] = i < 3 ? f : '${cols[2]}, $f';
    }
    PdfColor? fondo(int i) {
      if (i >= l.caducidades.length || l.cantidadContada == 0) {
        return null;
      }
      final EstadoCaducidad e = CaducidadFarmacia.estado(l.caducidades[i], hoy: fecha);
      return e == EstadoCaducidad.caducada || e == EstadoCaducidad.esteMes ? _avisoBg : null;
    }

    return pw.TableRow(
      children: <pw.Widget>[
        _celda(l.nombreVisible, negrita: true),
        for (int i = 0; i < 3; i++) _celda(cols[i], negrita: true, fondo: fondo(i)),
        _celda('${l.cantidadContada}', negrita: true, color: l.cantidadContada == 0 ? _error : null),
      ],
    );
  }

  static pw.Widget _tablaPedido(List<RevisionFarmaciaLineaEntity> lineas, {required bool conCaducidad}) {
    if (lineas.isEmpty) {
      return pw.Text('Nada que pedir.', style: pw.TextStyle(fontSize: 9, color: _gray));
    }
    return pw.TableHelper.fromTextArray(
      headers: <String>[
        'Sección',
        'Producto',
        if (conCaducidad) 'Caduca',
        if (conCaducidad) 'Uds.',
        'Pedir',
        'Observaciones',
      ],
      data: lineas
          .map(
            (RevisionFarmaciaLineaEntity l) => <String>[
              l.seccion,
              l.nombreVisible,
              if (conCaducidad) CaducidadFarmacia.formato(l.caducidades.first),
              if (conCaducidad) '${l.cantidadContada}',
              '',
              '',
            ],
          )
          .toList(),
      border: pw.TableBorder.all(color: _border, width: 0.5),
      headerStyle: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
      headerDecoration: pw.BoxDecoration(color: _seccionBg),
      cellStyle: const pw.TextStyle(fontSize: 9),
      columnWidths: conCaducidad
          ? const <int, pw.TableColumnWidth>{
              0: pw.FlexColumnWidth(1.6),
              1: pw.FlexColumnWidth(3.5),
              2: pw.FlexColumnWidth(),
              3: pw.FlexColumnWidth(0.8),
              4: pw.FlexColumnWidth(),
              5: pw.FlexColumnWidth(2.5),
            }
          : const <int, pw.TableColumnWidth>{
              0: pw.FlexColumnWidth(1.6),
              1: pw.FlexColumnWidth(3.5),
              2: pw.FlexColumnWidth(),
              3: pw.FlexColumnWidth(3),
            },
    );
  }
}
