import 'dart:io';

import 'package:hive_flutter/hive_flutter.dart';

/// Inicializa Hive en un directorio temporal (sin plugins de plataforma)
Future<Directory> iniciarHiveTemporal() async {
  final Directory dir = await Directory.systemTemp.createTemp('ambutrack_test_');
  Hive.init(dir.path);
  return dir;
}

Future<void> cerrarHiveTemporal(Directory dir) async {
  await Hive.deleteFromDisk();
  if (dir.existsSync()) await dir.delete(recursive: true);
}
