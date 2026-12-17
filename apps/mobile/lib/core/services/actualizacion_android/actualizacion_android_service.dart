import 'dart:async';
import 'dart:convert';
import 'dart:ffi' show Abi;
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../config/supabase_config.dart';
import 'info_actualizacion.dart';

/// Resultado de intentar instalar el APK descargado.
enum ResultadoInstalacion { instaladorAbierto, sinPermiso, error }

/// Comprueba, descarga e instala versiones nuevas del APK publicadas en
/// el bucket público `app-updates` de Supabase (fuera de Google Play).
class ActualizacionAndroidService {
  ActualizacionAndroidService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const String _baseUrl = '${SupabaseConfig.prodUrl}/storage/v1/object/public/app-updates';
  static const String _nombreApkLocal = 'emertrack_actualizacion.apk';
  static const Duration _timeoutConsulta = Duration(seconds: 15);

  /// Devuelve la versión publicada si es más nueva que la instalada; si no, `null`.
  Future<InfoActualizacion?> buscarActualizacion() async {
    final PackageInfo paquete = await PackageInfo.fromPlatform();
    final int buildInstalado = int.tryParse(paquete.buildNumber) ?? 0;

    // Parámetro anti-caché: la CDN de Storage guarda los públicos hasta 1 hora
    final Uri uri = Uri.parse('$_baseUrl/version.json?t=${DateTime.now().millisecondsSinceEpoch}');
    final http.Response respuesta = await _client.get(uri).timeout(_timeoutConsulta);
    if (respuesta.statusCode != 200) {
      debugPrint('⚠️ [Actualización] version.json respondió ${respuesta.statusCode}');
      return null;
    }

    final String abi = _abiActual();
    final InfoActualizacion? info = InfoActualizacion.fromJson(
      jsonDecode(utf8.decode(respuesta.bodyBytes)) as Map<String, dynamic>,
      abi: abi,
    );
    if (info == null) {
      debugPrint('⚠️ [Actualización] No hay APK publicado para $abi');
      return null;
    }
    debugPrint('📱 [Actualización] Instalada build $buildInstalado · publicada build ${info.buildNumber}');
    return info.buildNumber > buildInstalado ? info : null;
  }

  /// Arquitectura del APK instalado: se actualiza siempre con el APK de la misma.
  static String _abiActual() => Abi.current() == Abi.androidArm ? 'armeabi-v7a' : 'arm64-v8a';

  /// Descarga el APK a la caché de la app informando del progreso (0..1).
  Future<File> descargarApk(InfoActualizacion info, {required ValueChanged<double> onProgreso}) async {
    final Directory dir = await getTemporaryDirectory();
    final File destino = File('${dir.path}/$_nombreApkLocal');
    if (destino.existsSync()) {
      destino.deleteSync();
    }

    final http.StreamedResponse respuesta = await _client.send(http.Request('GET', Uri.parse(info.downloadUrl)));
    if (respuesta.statusCode != 200) {
      throw HttpException('La descarga respondió ${respuesta.statusCode}');
    }

    final int total = respuesta.contentLength ?? info.tamanoBytes ?? 0;
    final IOSink sink = destino.openWrite();
    int recibidos = 0;
    try {
      await for (final List<int> trozo in respuesta.stream) {
        sink.add(trozo);
        recibidos += trozo.length;
        if (total > 0) {
          onProgreso((recibidos / total).clamp(0, 1).toDouble());
        }
      }
    } finally {
      await sink.close();
    }

    final int? esperado = info.tamanoBytes;
    if (esperado != null && recibidos != esperado) {
      throw HttpException('Descarga incompleta ($recibidos de $esperado bytes)');
    }
    debugPrint('✅ [Actualización] APK descargado (${(recibidos / 1048576).toStringAsFixed(1)} MB)');
    return destino;
  }

  /// Pide el permiso de "instalar apps desconocidas" y abre el instalador del sistema.
  Future<ResultadoInstalacion> instalar(File apk) async {
    final PermissionStatus permiso = await Permission.requestInstallPackages.request();
    if (!permiso.isGranted) {
      return ResultadoInstalacion.sinPermiso;
    }

    final OpenResult resultado = await OpenFilex.open(apk.path, type: 'application/vnd.android.package-archive');
    if (resultado.type != ResultType.done) {
      debugPrint('❌ [Actualización] No se pudo abrir el instalador: ${resultado.message}');
      return ResultadoInstalacion.error;
    }
    return ResultadoInstalacion.instaladorAbierto;
  }
}
