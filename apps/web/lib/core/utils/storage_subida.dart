import 'package:ambutrack_web/core/utils/selector_archivo.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Sube documentos adjuntos al bucket privado `documentos` de Supabase Storage.
///
/// Devuelve la URL pública del objeto (es lo que se guarda en la tabla); para
/// abrirla, `StorageDocumento.abrir` la cambia por una URL firmada.
class StorageSubida {
  StorageSubida._();

  static const String bucket = 'documentos';

  /// Tamaño máximo admitido (10 MB)
  static const int maxBytes = 10 * 1024 * 1024;

  /// Extensiones admitidas
  static const List<String> extensiones = <String>['jpg', 'jpeg', 'png', 'pdf'];

  /// Sube [archivo] a `{carpeta}/{timestamp}_{nombre}` y devuelve su URL.
  ///
  /// [carpeta] debe empezar por la carpeta raíz que permiten las políticas de
  /// Storage (p. ej. `itv/{empresaId}/{vehiculoId}`).
  static Future<String> subir({required String carpeta, required ArchivoElegido archivo}) async {
    final Uint8List? bytes = archivo.bytes;
    if (bytes == null) {
      throw Exception('No se pudo leer el archivo ${archivo.name}');
    }
    final String limpio = nombreLimpio(archivo.name);
    final String path = '$carpeta/${DateTime.now().millisecondsSinceEpoch}_$limpio';
    debugPrint('📤 StorageSubida: subiendo $path');
    await Supabase.instance.client.storage
        .from(bucket)
        .uploadBinary(path, bytes, fileOptions: FileOptions(contentType: _mimeType(limpio)));
    debugPrint('✅ StorageSubida: archivo subido');
    return Supabase.instance.client.storage.from(bucket).getPublicUrl(path);
  }

  /// Nombre de archivo apto para Storage (sin tildes, espacios ni símbolos)
  static String nombreLimpio(String nombre) {
    const String con = 'áéíóúüñÁÉÍÓÚÜÑ';
    const String sin = 'aeiouunAEIOUUN';
    final StringBuffer buffer = StringBuffer();
    for (final int rune in nombre.runes) {
      final String c = String.fromCharCode(rune);
      final int i = con.indexOf(c);
      buffer.write(i >= 0 ? sin[i] : c);
    }
    return buffer.toString().replaceAll(RegExp('[^A-Za-z0-9._-]'), '_');
  }

  /// Nombre legible de un archivo a partir de su URL de Storage
  static String nombreDesdeUrl(String url) {
    final String ultimo = Uri.decodeFull(url.split('?').first.split('/').last);
    final RegExpMatch? m = RegExp(r'^\d{10,}_(.+)$').firstMatch(ultimo);
    return m?.group(1) ?? ultimo;
  }

  static String _mimeType(String nombre) {
    switch (nombre.split('.').last.toLowerCase()) {
      case 'pdf':
        return 'application/pdf';
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'png':
        return 'image/png';
      default:
        return 'application/octet-stream';
    }
  }
}
