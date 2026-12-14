import 'dart:async';
// ignore: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:html' as html;
import 'dart:typed_data';

import 'package:flutter/foundation.dart';

/// Archivo elegido con [SelectorArchivo], ya leído en memoria.
class ArchivoElegido {
  const ArchivoElegido({required this.name, required this.size, this.bytes});

  /// Nombre del archivo, con extensión
  final String name;

  /// Tamaño en bytes
  final int size;

  /// Contenido del archivo
  final Uint8List? bytes;

  /// Extensión sin el punto, o null si el nombre no tiene
  String? get extension {
    final int punto = name.lastIndexOf('.');
    return punto < 0 || punto == name.length - 1 ? null : name.substring(punto + 1);
  }
}

/// Resultado de [SelectorArchivo.elegir]: los archivos elegidos.
class SeleccionArchivos {
  const SeleccionArchivos(this.files);

  final List<ArchivoElegido> files;
}

/// Selector de archivos para la web.
///
/// Sustituye a `FilePicker.platform.pickFiles` (ya no se usa file_picker): en web, file_picker 8.x da la
/// selección por cancelada si el evento `change` no llega en el primer segundo
/// después de que la ventana recupera el foco, y entonces devuelve `null` sin
/// avisar (pasa con archivos de iCloud o red, en Safari o con el diálogo lento).
/// Aquí solo se espera al `change` (o al `cancel` del navegador).
class SelectorArchivo {
  SelectorArchivo._();

  /// Abre el selector y devuelve el archivo elegido con sus bytes, o null si se cancela.
  ///
  /// Con [multiple] se pueden elegir varios archivos a la vez.
  static Future<SeleccionArchivos?> elegir({required List<String> extensiones, bool multiple = false}) {
    final Completer<SeleccionArchivos?> completer = Completer<SeleccionArchivos?>();
    final html.FileUploadInputElement input = html.FileUploadInputElement()
      ..accept = extensiones.map((String e) => '.$e').join(',')
      ..multiple = multiple
      ..style.display = 'none';
    html.document.body?.append(input);

    void terminar(SeleccionArchivos? resultado, [Object? error]) {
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
      try {
        final List<ArchivoElegido> leidos = <ArchivoElegido>[];
        for (final html.File file in multiple ? files : files.take(1)) {
          final Uint8List bytes = await _leer(file);
          debugPrint('📎 SelectorArchivo: ${file.name} (${bytes.length} bytes)');
          leidos.add(ArchivoElegido(name: file.name, size: bytes.length, bytes: bytes));
        }
        terminar(SeleccionArchivos(leidos));
      } catch (e) {
        debugPrint('❌ SelectorArchivo: no se pudo leer el archivo: $e');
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
