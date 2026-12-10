// ignore: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:html' as html;

import 'package:flutter/foundation.dart';

/// Abre el certificado de una ITS (bucket privado) en una pestaña nueva.
///
/// La pestaña se crea en el mismo gesto del usuario (si se abriera tras el
/// `await`, el navegador la bloquearía) y después se carga la URL firmada.
class ItsCertificado {
  const ItsCertificado._();

  /// Devuelve false si no se pudo obtener la URL firmada
  static Future<bool> abrir(Future<String> Function() urlFirmada) async {
    final html.WindowBase pestana = html.window.open('', '_blank');
    try {
      pestana.location.href = await urlFirmada();
      debugPrint('👁️ ItsCertificado: abriendo certificado');
      return true;
    } catch (e) {
      pestana.close();
      debugPrint('❌ ItsCertificado: no se pudo abrir el certificado: $e');
      return false;
    }
  }
}
