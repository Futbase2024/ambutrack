import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'parte_diario_data.dart';
import 'pdf_estilos.dart';

/// Columna de una tabla: ancho relativo, título y si va centrada
typedef ColumnaPdf = ({int flex, String titulo, bool centrada});

/// Piezas comunes de los documentos (cabecera, campos, tablas, cajas, pie)
class PdfComponentes {
  const PdfComponentes._();

  /// Cabecera: marca + datos de la empresa a la izquierda, título a la derecha
  static pw.Widget cabecera(EmpresaParte empresa, String titulo) {
    return pw.Column(
      children: <pw.Widget>[
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: <pw.Widget>[
            pw.SizedBox(width: 210, child: _empresa(empresa)),
            pw.SizedBox(width: 12),
            pw.Expanded(
              child: pw.Padding(
                padding: const pw.EdgeInsets.only(top: 10),
                child: pw.Align(
                  alignment: pw.Alignment.centerRight,
                  child: pw.FittedBox(
                    fit: pw.BoxFit.scaleDown,
                    child: pw.Text(titulo.toUpperCase(), style: PdfEstilos.titulo, maxLines: 1),
                  ),
                ),
              ),
            ),
          ],
        ),
        pw.SizedBox(height: 6),
        lineaPulso(),
      ],
    );
  }

  static pw.Widget _empresa(EmpresaParte empresa) {
    final String principal = (empresa.razonSocial ?? '').isNotEmpty ? empresa.razonSocial! : empresa.nombre;
    final List<String> datos = <String>[
      if ((empresa.direccion ?? '').isNotEmpty) empresa.direccion!,
      if ((empresa.telefono ?? '').isNotEmpty) 'Tlf: ${empresa.telefono}',
      if ((empresa.cif ?? '').isNotEmpty) 'C.I.F.: ${empresa.cif}',
    ];
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: <pw.Widget>[
        if (empresa.logo != null)
          pw.ConstrainedBox(
            constraints: const pw.BoxConstraints(maxHeight: 48, maxWidth: 200),
            child: pw.Image(empresa.logo!, fit: pw.BoxFit.contain, alignment: pw.Alignment.centerLeft),
          )
        else
          _marca(empresa.nombre),
        pw.SizedBox(height: 6),
        pw.Text(principal, style: PdfEstilos.empresa.copyWith(color: PdfEstilos.texto, fontWeight: pw.FontWeight.bold)),
        for (final String d in datos) pw.Text(d, style: PdfEstilos.empresa),
      ],
    );
  }

  /// Sin logo: cuadrado azul con la cruz sanitaria + nombre de la empresa
  static pw.Widget _marca(String nombre) {
    return pw.Row(
      children: <pw.Widget>[
        pw.Container(
          width: 32,
          height: 32,
          decoration: pw.BoxDecoration(color: PdfEstilos.primario, borderRadius: pw.BorderRadius.circular(8)),
          child: pw.CustomPaint(size: const PdfPoint(32, 32), painter: _cruz),
        ),
        pw.SizedBox(width: 8),
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: <pw.Widget>[
              pw.Text(nombre, style: PdfEstilos.titulo, maxLines: 1),
              pw.Text('Transporte Sanitario', style: PdfEstilos.etiqueta.copyWith(color: PdfEstilos.exito)),
            ],
          ),
        ),
      ],
    );
  }

  /// Cruz en trazo blanco (icono de 24 escalado a 18 y centrado)
  static void _cruz(PdfGraphics g, PdfPoint size) {
    const double escala = 0.75;
    final double ox = (size.x - 24 * escala) / 2;
    final double oy = (size.y - 24 * escala) / 2;
    const List<(double, double)> puntos = <(double, double)>[
      (9, 3), (15, 3), (15, 9), (21, 9), (21, 15), (15, 15), //
      (15, 21), (9, 21), (9, 15), (3, 15), (3, 9), (9, 9),
    ];
    g
      ..setStrokeColor(PdfEstilos.blanco)
      ..setLineWidth(1.6)
      ..setLineJoin(PdfLineJoin.round)
      ..moveTo(ox + puntos.first.$1 * escala, oy + puntos.first.$2 * escala);
    for (final (double, double) p in puntos.skip(1)) {
      g.lineTo(ox + p.$1 * escala, oy + p.$2 * escala);
    }
    g
      ..closePath()
      ..strokePath();
  }

  /// Línea fina azul con un pulso de electrocardiograma cerca del final
  static pw.Widget lineaPulso() {
    return pw.SizedBox(
      height: 14,
      child: pw.CustomPaint(
        size: const PdfPoint(double.infinity, 14),
        painter: (PdfGraphics g, PdfPoint size) {
          final double y = size.y / 2;
          final double x = size.x - 54;
          g
            ..setStrokeColor(PdfEstilos.pulso)
            ..setLineWidth(0.7)
            ..moveTo(0, y)
            ..lineTo(x, y)
            ..strokePath()
            ..moveTo(x + 30, y)
            ..lineTo(size.x, y)
            ..strokePath()
            ..setStrokeColor(PdfEstilos.primario)
            ..setLineWidth(1)
            ..setLineJoin(PdfLineJoin.round)
            ..moveTo(x, y)
            ..lineTo(x + 9, y)
            ..lineTo(x + 11, y + 5)
            ..lineTo(x + 14, y - 5)
            ..lineTo(x + 17, y + 3)
            ..lineTo(x + 20, y)
            ..lineTo(x + 30, y)
            ..strokePath();
        },
      ),
    );
  }

  /// Campo "ETIQUETA: valor" con el valor subrayado
  static pw.Widget campo(String etiqueta, String valor) {
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.end,
      children: <pw.Widget>[
        pw.Text('$etiqueta:', style: PdfEstilos.etiqueta),
        pw.SizedBox(width: 4),
        pw.Expanded(
          child: pw.Container(
            padding: const pw.EdgeInsets.only(bottom: 1, left: 2),
            decoration: const pw.BoxDecoration(
              border: pw.Border(bottom: pw.BorderSide(color: PdfEstilos.linea, width: 0.6)),
            ),
            child: pw.Text(valor, style: PdfEstilos.valor, maxLines: 1),
          ),
        ),
      ],
    );
  }

  /// Fila de campos; [flex] reparte el ancho (por defecto a partes iguales)
  static pw.Widget filaCampos(List<(String, String)> campos, {List<int>? flex}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 6),
      child: pw.Row(
        children: <pw.Widget>[
          for (int i = 0; i < campos.length; i++) ...<pw.Widget>[
            if (i > 0) pw.SizedBox(width: 10),
            pw.Expanded(flex: flex?[i] ?? 1, child: campo(campos[i].$1, campos[i].$2)),
          ],
        ],
      ),
    );
  }

  /// Pastilla redondeada con texto blanco (sobre fondo primario)
  static pw.Widget pastilla(String texto, {PdfColor color = PdfEstilos.primario, double fontSize = 7}) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
      decoration: pw.BoxDecoration(color: color, borderRadius: pw.BorderRadius.circular(8)),
      child: pw.Text(texto, style: PdfEstilos.pastilla.copyWith(fontSize: fontSize), textAlign: pw.TextAlign.center),
    );
  }

  /// Marco redondeado con borde azul claro que recorta su contenido
  static pw.Widget marco(pw.Widget child) {
    return pw.Container(
      foregroundDecoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfEstilos.linea, width: PdfEstilos.borde),
        borderRadius: pw.BorderRadius.circular(PdfEstilos.radio),
      ),
      child: pw.ClipRRect(horizontalRadius: PdfEstilos.radio, verticalRadius: PdfEstilos.radio, child: child),
    );
  }

  /// Barra de cabecera de tabla: fondo primario y texto blanco
  static pw.Widget cabeceraTabla(List<ColumnaPdf> columnas) {
    // Alto fijo: el Row con stretch necesita una altura acotada
    return pw.Container(
      height: 24,
      color: PdfEstilos.primario,
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: <pw.Widget>[
          for (int c = 0; c < columnas.length; c++)
            pw.Expanded(
              flex: columnas[c].flex,
              child: pw.Container(
                padding: pw.EdgeInsets.symmetric(horizontal: columnas[c].centrada ? 2 : 4),
                alignment: columnas[c].centrada ? pw.Alignment.center : pw.Alignment.centerLeft,
                decoration: c == columnas.length - 1 ? null : _separador(PdfEstilos.separadorCabecera),
                // Columnas estrechas (horas): el título va en dos líneas con '\n'
                child: pw.Text(
                  columnas[c].titulo,
                  style: columnas[c].centrada ? PdfEstilos.pastilla.copyWith(fontSize: 6.5) : PdfEstilos.pastilla,
                  maxLines: 2,
                  textAlign: columnas[c].centrada ? pw.TextAlign.center : pw.TextAlign.left,
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Fila de datos (alterna fondo blanco / cebra)
  static pw.Widget filaTabla({
    required List<ColumnaPdf> columnas,
    required List<pw.Widget> celdas,
    required int indice,
    required double alto,
  }) {
    return pw.Container(
      height: alto,
      decoration: pw.BoxDecoration(
        color: indice.isOdd ? PdfEstilos.cebra : PdfEstilos.blanco,
        border: const pw.Border(top: pw.BorderSide(color: PdfEstilos.lineaSuave, width: 0.5)),
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: <pw.Widget>[
          for (int c = 0; c < columnas.length; c++)
            pw.Expanded(
              flex: columnas[c].flex,
              child: pw.Container(
                padding: const pw.EdgeInsets.symmetric(horizontal: 4),
                alignment: columnas[c].centrada ? pw.Alignment.center : pw.Alignment.centerLeft,
                decoration: c == columnas.length - 1 ? null : _separador(PdfEstilos.lineaSuave),
                child: celdas[c],
              ),
            ),
        ],
      ),
    );
  }

  static pw.BoxDecoration _separador(PdfColor color) =>
      pw.BoxDecoration(border: pw.Border(right: pw.BorderSide(color: color, width: 0.5)));

  /// Caja de texto libre con barra de título primaria
  static pw.Widget cajaTexto({required String titulo, required List<String> lineas, double alturaMinima = 50}) {
    return marco(
      pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: <pw.Widget>[
          pw.Container(
            color: PdfEstilos.primario,
            padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: pw.Text(titulo, style: PdfEstilos.pastilla),
          ),
          pw.Container(
            constraints: pw.BoxConstraints(minHeight: alturaMinima),
            padding: const pw.EdgeInsets.all(6),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: <pw.Widget>[
                for (final String l in lineas)
                  pw.Padding(
                    padding: const pw.EdgeInsets.only(bottom: 2),
                    child: pw.Text('• $l', style: PdfEstilos.celda),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Casilla de verificación (marcada con X sobre fondo azul suave)
  static pw.Widget casilla({required bool marcada, double lado = 10}) {
    return pw.Container(
      width: lado,
      height: lado,
      alignment: pw.Alignment.center,
      decoration: pw.BoxDecoration(
        color: marcada ? PdfEstilos.primarioSuave : null,
        border: pw.Border.all(color: PdfEstilos.primario, width: 0.8),
        borderRadius: pw.BorderRadius.circular(2),
      ),
      child: marcada ? pw.Text('X', style: PdfEstilos.etiqueta.copyWith(fontSize: lado - 3)) : pw.SizedBox(),
    );
  }

  /// Pie con fecha de generación y número de página, separado por una línea
  static pw.Widget pie(String generado, pw.Context context) {
    return pw.Container(
      padding: const pw.EdgeInsets.only(top: 6),
      decoration: const pw.BoxDecoration(
        border: pw.Border(top: pw.BorderSide(color: PdfEstilos.contorno, width: 0.6)),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: <pw.Widget>[
          pw.Text('Generado por EmerTrack · $generado', style: PdfEstilos.pie),
          pw.Text('Página ${context.pageNumber} de ${context.pagesCount}', style: PdfEstilos.pie),
        ],
      ),
    );
  }
}
