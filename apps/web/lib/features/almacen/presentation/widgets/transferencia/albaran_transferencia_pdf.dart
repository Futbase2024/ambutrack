import 'package:ambutrack_core_datasource/ambutrack_core_datasource.dart';
import 'package:ambutrack_web/core/pdf/pdf_tema.dart';
import 'package:ambutrack_web/core/theme/app_colors.dart';
import 'package:ambutrack_web/features/almacen/presentation/cubit/transferencia/transferencia_modelos.dart';
import 'package:ambutrack_web/features/almacen/presentation/widgets/transferencia/transferencia_comun.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

/// Línea del albarán: un lote con sus unidades
class AlbaranLinea {
  const AlbaranLinea({
    required this.producto,
    required this.cantidad,
    this.lote,
    this.caducidad,
    this.unidad,
    this.codigoNacional,
  });

  final String producto;

  /// CN formateado del medicamento (null si no tiene)
  final String? codigoNacional;
  final int cantidad;
  final String? lote;
  final DateTime? caducidad;
  final String? unidad;
}

/// Albarán de entrega de material sanitario (almacén → vehículo y movimientos desde vehículos), A4 vertical
class AlbaranTransferenciaPdf {
  const AlbaranTransferenciaPdf._();

  static final PdfColor _primary = PdfColor.fromInt(AppColors.primary.toARGB32());
  static final PdfColor _gray = PdfColor.fromInt(AppColors.gray500.toARGB32());
  static final PdfColor _border = PdfColor.fromInt(AppColors.gray300.toARGB32());
  static final PdfColor _headerBg = PdfColor.fromInt(AppColors.gray100.toARGB32());

  /// Abre el diálogo de impresión con el albarán de las transferencias correctas (almacén → vehículo)
  static Future<void> imprimir({
    required VehiculoEntity vehiculo,
    required List<TransferenciaResultado> resultados,
    required String motivo,
    required String responsable,
    Map<String, String> cnPorProducto = const <String, String>{},
  }) {
    final List<AlbaranLinea> lineas = <AlbaranLinea>[
      for (final TransferenciaResultado r in resultados.where((TransferenciaResultado r) => r.ok))
        AlbaranLinea(
          producto: r.item.productoNombre,
          lote: r.item.lote.lote,
          caducidad: r.item.lote.fechaCaducidad,
          cantidad: r.item.cantidad,
          unidad: r.item.unidad,
          codigoNacional: cnPorProducto[r.item.lote.idProducto],
        ),
    ];
    return imprimirLineas(
      prefijo: 'AT',
      referencia: vehiculo.matricula,
      origen: 'Almacén sanitario',
      destino: '${vehiculo.matricula}  ·  ${vehiculo.marca} ${vehiculo.modelo}',
      lineas: lineas,
      motivo: motivo,
      responsable: responsable,
      firmaEntrega: 'Entrega (almacén)',
      firmaRecibe: 'Recibe (dotación del vehículo)',
    );
  }

  /// Albarán genérico de movimiento de material (vehículo → vehículo, vehículo → almacén, etc.)
  static Future<void> imprimirLineas({
    required String prefijo,
    required String referencia,
    required String origen,
    required String destino,
    required List<AlbaranLinea> lineas,
    required String motivo,
    required String responsable,
    required String firmaEntrega,
    required String firmaRecibe,
  }) async {
    if (lineas.isEmpty) {
      return;
    }
    final DateTime ahora = DateTime.now();
    final String numero = '$prefijo-${DateFormat('yyyyMMdd-HHmm').format(ahora)}-${referencia.replaceAll(' ', '')}';
    debugPrint('🖨️ AlbaranTransferenciaPdf: $numero (${lineas.length} lotes)');
    final pw.Document doc = pw.Document(theme: await PdfTema.cargar())
      ..addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(36),
          header: (pw.Context _) => _cabecera(numero, ahora),
          footer: (pw.Context ctx) => pw.Align(
            alignment: pw.Alignment.centerRight,
            child: pw.Text(
              'Página ${ctx.pageNumber} de ${ctx.pagesCount}',
              style: pw.TextStyle(fontSize: 8, color: _gray),
            ),
          ),
          build: (pw.Context _) => <pw.Widget>[
            _datos(origen, destino, motivo, responsable, ahora),
            pw.SizedBox(height: 16),
            _tabla(lineas),
            pw.SizedBox(height: 8),
            pw.Align(
              alignment: pw.Alignment.centerRight,
              child: pw.Text(
                'Total: ${lineas.fold<int>(0, (int a, AlbaranLinea i) => a + i.cantidad)} unidades '
                'en ${lineas.length} lotes',
                style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
              ),
            ),
            pw.SizedBox(height: 48),
            _firmas(firmaEntrega, firmaRecibe),
          ],
        ),
      );
    await Printing.layoutPdf(name: numero, onLayout: (PdfPageFormat _) async => doc.save());
  }

  static pw.Widget _cabecera(String numero, DateTime fecha) {
    return pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 16),
      padding: const pw.EdgeInsets.only(bottom: 8),
      decoration: pw.BoxDecoration(
        border: pw.Border(bottom: pw.BorderSide(color: _primary, width: 1.5)),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        crossAxisAlignment: pw.CrossAxisAlignment.end,
        children: <pw.Widget>[
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: <pw.Widget>[
              pw.Text(
                'EmerTrack',
                style: pw.TextStyle(fontSize: 10, color: _primary, fontWeight: pw.FontWeight.bold),
              ),
              pw.Text(
                'Albarán de entrega de material sanitario',
                style: pw.TextStyle(fontSize: 15, fontWeight: pw.FontWeight.bold),
              ),
            ],
          ),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: <pw.Widget>[
              pw.Text('Nº $numero', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
              pw.Text(DateFormat('dd/MM/yyyy HH:mm').format(fecha), style: pw.TextStyle(fontSize: 9, color: _gray)),
            ],
          ),
        ],
      ),
    );
  }

  static pw.Widget _dato(String label, String valor) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 4),
      child: pw.Row(
        children: <pw.Widget>[
          pw.SizedBox(
            width: 90,
            child: pw.Text(label, style: pw.TextStyle(fontSize: 9, color: _gray)),
          ),
          pw.Expanded(
            child: pw.Text(valor, style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  static pw.Widget _datos(String origen, String destino, String motivo, String responsable, DateTime fecha) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: _border),
        borderRadius: pw.BorderRadius.circular(6),
      ),
      child: pw.Column(
        children: <pw.Widget>[
          _dato('Origen', origen),
          _dato('Destino', destino),
          _dato('Motivo', motivo),
          _dato('Entregado por', responsable),
          _dato('Fecha', DateFormat('dd/MM/yyyy HH:mm').format(fecha)),
        ],
      ),
    );
  }

  static pw.Widget _tabla(List<AlbaranLinea> items) {
    return pw.TableHelper.fromTextArray(
      headers: const <String>['Producto', 'C. Nacional', 'Lote', 'Caducidad', 'Cantidad'],
      data: items
          .map(
            (AlbaranLinea i) => <String>[
              i.producto,
              i.codigoNacional ?? '—',
              TransferenciaFormato.lote(i.lote),
              TransferenciaFormato.fecha(i.caducidad),
              TransferenciaFormato.unidades(i.cantidad, i.unidad),
            ],
          )
          .toList(),
      border: pw.TableBorder(
        horizontalInside: pw.BorderSide(color: _border, width: 0.5),
        bottom: pw.BorderSide(color: _border, width: 0.5),
      ),
      headerStyle: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
      headerDecoration: pw.BoxDecoration(color: _headerBg),
      cellStyle: const pw.TextStyle(fontSize: 9),
      cellPadding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
      columnWidths: const <int, pw.TableColumnWidth>{
        0: pw.FlexColumnWidth(4.5),
        1: pw.FlexColumnWidth(1.6),
        2: pw.FlexColumnWidth(1.8),
        3: pw.FlexColumnWidth(1.8),
        4: pw.FlexColumnWidth(1.4),
      },
      cellAlignments: const <int, pw.Alignment>{4: pw.Alignment.centerRight},
    );
  }

  static pw.Widget _firma(String titulo) {
    return pw.Expanded(
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: <pw.Widget>[
          pw.Container(
            height: 60,
            decoration: pw.BoxDecoration(
              border: pw.Border(bottom: pw.BorderSide(color: _gray)),
            ),
          ),
          pw.SizedBox(height: 4),
          pw.Text(titulo, style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
          pw.Text('Nombre, DNI y firma', style: pw.TextStyle(fontSize: 8, color: _gray)),
        ],
      ),
    );
  }

  static pw.Widget _firmas(String entrega, String recibe) {
    return pw.Row(children: <pw.Widget>[_firma(entrega), pw.SizedBox(width: 40), _firma(recibe)]);
  }
}
