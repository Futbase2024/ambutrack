// ignore: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:html' as html;

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Abre documentos de Supabase Storage en una pestaña nueva.
///
/// Los documentos se guardan con su URL pública, pero los buckets con datos de
/// empresa son privados: antes de abrirlos se cambian por una URL firmada temporal.
/// Las URL que no son de Storage (enlaces externos) se abren tal cual.
class StorageDocumento {
  StorageDocumento._();

  static const String _marcadorPublico = '/storage/v1/object/public/';
  static const int _segundosValidez = 300;
  static const Set<String> _bucketsPublicos = <String>{'empresas-logos'};

  /// Abre [url] en una pestaña nueva.
  ///
  /// La pestaña se crea en el mismo gesto del usuario (si se abriera tras el
  /// `await`, el navegador la bloquearía) y después se carga la URL firmada.
  static Future<void> abrir(String url) async {
    final html.WindowBase pestana = html.window.open('', '_blank');
    try {
      final String accesible = await urlAccesible(url);
      pestana.location.href = accesible;
      debugPrint('👁️ StorageDocumento: abriendo documento');
    } catch (e) {
      pestana.close();
      debugPrint('❌ StorageDocumento: no se pudo abrir el documento: $e');
    }
  }

  /// Devuelve una URL que el usuario puede abrir (firmada si el bucket es privado)
  static Future<String> urlAccesible(String url) async {
    final int inicio = url.indexOf(_marcadorPublico);
    if (inicio < 0) {
      return url;
    }
    final String resto = Uri.decodeFull(url.substring(inicio + _marcadorPublico.length).split('?').first);
    final int barra = resto.indexOf('/');
    if (barra <= 0) {
      return url;
    }
    final String bucket = resto.substring(0, barra);
    if (_bucketsPublicos.contains(bucket)) {
      return url;
    }
    return Supabase.instance.client.storage.from(bucket).createSignedUrl(resto.substring(barra + 1), _segundosValidez);
  }
}
