import 'package:flutter/foundation.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

/// Tema común para TODOS los PDF de la web.
///
/// Usa Roboto (soporta acentos, ñ, €, «—», «·», «→»...). La fuente por
/// defecto del PDF (Helvetica) no tiene esos caracteres y salen como «▯».
/// Uso: `pw.Document(theme: await PdfTema.cargar())`.
class PdfTema {
  const PdfTema._();

  static pw.ThemeData? _cache;

  /// Devuelve el tema (cacheado). Si no se puede descargar Roboto, Helvetica.
  static Future<pw.ThemeData> cargar() async {
    final pw.ThemeData? cache = _cache;
    if (cache != null) {
      return cache;
    }
    try {
      final pw.ThemeData tema = pw.ThemeData.withFont(
        base: await PdfGoogleFonts.robotoRegular(),
        bold: await PdfGoogleFonts.robotoBold(),
        italic: await PdfGoogleFonts.robotoItalic(),
        boldItalic: await PdfGoogleFonts.robotoBoldItalic(),
        // Respaldo para lo que Roboto no trae: flechas (→ ←), símbolos (✓ ✗ ⚠)
        fontFallback: <pw.Font>[
          await PdfGoogleFonts.notoSansMathRegular(),
          await PdfGoogleFonts.notoSansSymbols2Regular(),
          await PdfGoogleFonts.notoSansSymbolsRegular(),
        ],
      );
      return _cache = tema;
    } catch (e) {
      debugPrint('⚠️ PdfTema: no se pudo cargar Roboto, uso Helvetica ($e)');
      return pw.ThemeData.base();
    }
  }
}
