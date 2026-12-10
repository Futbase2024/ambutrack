import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Paleta y medidas de los documentos impresos (diseño Stitch de partes).
///
/// Son colores de impresión (`PdfColor`), no de la UI: `AppColors` vive en cada
/// app y no se puede usar desde el motor PDF. Los tonos "suaves" son el
/// primario ya mezclado con blanco (el PDF no gestiona bien la transparencia).
class PdfEstilos {
  const PdfEstilos._();

  /// Azul médico: títulos, etiquetas y cabeceras de tabla
  static const PdfColor primario = PdfColor.fromInt(0xFF1E40AF);

  /// Fondo de la casilla marcada
  static const PdfColor primarioSuave = PdfColor.fromInt(0xFFEFEFFF);

  /// Primario al 40 %: bordes de tablas y subrayado de campos
  static const PdfColor linea = PdfColor.fromInt(0xFFA5B3DF);

  /// Primario al 25 %: separadores internos de las tablas
  static const PdfColor lineaSuave = PdfColor.fromInt(0xFFC7CFEB);

  /// Primario al 30 %: línea con pulso bajo la cabecera
  static const PdfColor pulso = PdfColor.fromInt(0xFFBCC6E7);

  /// Verde de "revisado" y subtítulo de la empresa
  static const PdfColor exito = PdfColor.fromInt(0xFF0B835C);

  /// Filas alternas de las tablas
  static const PdfColor cebra = PdfColor.fromInt(0xFFF8FAFC);

  /// Separador del pie
  static const PdfColor contorno = PdfColor.fromInt(0xFFE5E7EB);

  /// Blanco al 25 % sobre el primario: separadores de la cabecera de tabla
  static const PdfColor separadorCabecera = PdfColor.fromInt(0xFF5670C3);

  static const PdfColor texto = PdfColor.fromInt(0xFF111827);
  static const PdfColor gris = PdfColor.fromInt(0xFF6B7280);
  static const PdfColor blanco = PdfColors.white;

  static const double radio = 6;
  static const double borde = 0.8;
  static const double margen = 24;

  static const pw.TextStyle titulo = pw.TextStyle(
    color: primario,
    fontSize: 14,
    fontWeight: pw.FontWeight.bold,
    letterSpacing: 0.3,
  );

  static const pw.TextStyle etiqueta = pw.TextStyle(
    color: primario,
    fontSize: 7.5,
    fontWeight: pw.FontWeight.bold,
  );

  static const pw.TextStyle valor = pw.TextStyle(color: texto, fontSize: 8.5);

  static const pw.TextStyle celda = pw.TextStyle(color: texto, fontSize: 7.5);

  /// Texto blanco sobre fondo primario (cabeceras de tabla y pastillas)
  static const pw.TextStyle pastilla = pw.TextStyle(
    color: blanco,
    fontSize: 7,
    fontWeight: pw.FontWeight.bold,
    letterSpacing: 0.3,
  );

  static const pw.TextStyle empresa = pw.TextStyle(color: gris, fontSize: 7.5);

  static const pw.TextStyle pie = pw.TextStyle(color: gris, fontSize: 6.5);
}
