import 'package:supabase_flutter/supabase_flutter.dart';

/// URLs de documentos de Supabase Storage que el usuario puede abrir.
///
/// Los documentos se guardan con su URL pública, pero los buckets con datos de
/// empresa son privados: antes de abrirlos se cambian por una URL firmada temporal.
/// Las URL que no son de Storage (enlaces externos) se devuelven tal cual.
class StorageUrl {
  StorageUrl._();

  static const String _marcadorPublico = '/storage/v1/object/public/';
  static const int _segundosValidez = 300;
  static const Set<String> _bucketsPublicos = <String>{'empresas-logos'};

  /// Devuelve una URL que se puede abrir (firmada si el bucket es privado)
  static Future<String> accesible(String url) async {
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
