import 'dart:async';
// ignore: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:html' as html;
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';

/// Selector de archivos para la web.
///
/// Sustituye a `FilePicker.platform.pickFiles`: en web, file_picker 8.x da la
/// selección por cancelada si el evento `change` no llega en el primer segundo
/// después de que la ventana recupera el foco, y entonces devuelve `null` sin
/// avisar (pasa con archivos de iCloud o red, en Safari o con el diálogo lento).
/// Aquí solo se espera al `change` (o al `cancel` del navegador).
class SelectorArchivo {
  SelectorArchivo._();

  /// Abre el selector y devuelve el archivo elegido con sus bytes, o null si se cancela.
  ///
  /// Se devuelve como [FilePickerResult] para mantener la misma forma que file_picker.
  static Future<FilePickerResult?> elegir({required List<String> extensiones}) {
    final Completer<FilePickerResult?> completer = Completer<FilePickerResult?>();
    final html.FileUploadInputElement input = html.FileUploadInputElement()
      ..accept = extensiones.map((String e) => '.$e').join(',')
      ..style.display = 'none';
    html.document.body?.append(input);

    void terminar(FilePickerResult? resultado, [Object? error]) {
      input.remove();
      if (completer.isCompleted) {
        return;
      }
      if (error != null) {
        completer.completeError(error);
      } else {
        completer.complete(resultado);
      }
    }

    input.onChange.listen((html.Event _) async {
      final List<html.File>? files = input.files;
      if (files == null || files.isEmpty) {
        terminar(null);
        return;
      }
      final html.File file = files.first;
      try {
        final Uint8List bytes = await _leer(file);
        debugPrint('📎 SelectorArchivo: ${file.name} (${bytes.length} bytes)');
        terminar(FilePickerResult(<PlatformFile>[PlatformFile(name: file.name, size: bytes.length, bytes: bytes)]));
      } catch (e) {
        debugPrint('❌ SelectorArchivo: no se pudo leer ${file.name}: $e');
        terminar(null, e);
      }
    });
    input
      ..addEventListener('cancel', (html.Event _) => terminar(null))
      ..click();
    return completer.future;
  }

  static Future<Uint8List> _leer(html.File file) {
    final Completer<Uint8List> completer = Completer<Uint8List>();
    final html.FileReader reader = html.FileReader();
    reader.onLoadEnd.listen((html.ProgressEvent _) {
      final Object? r = reader.result;
      if (r is Uint8List) {
        completer.complete(r);
      } else if (r is ByteBuffer) {
        completer.complete(r.asUint8List());
      } else {
        completer.completeError(Exception('No se pudo leer el archivo ${file.name}'));
      }
    });
    reader.readAsArrayBuffer(file);
    return completer.future;
  }
}
