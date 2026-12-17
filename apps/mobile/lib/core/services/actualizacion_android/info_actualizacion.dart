/// Contenido de `version.json` publicado en el bucket `app-updates`.
///
/// Lo genera `scripts/publicar_android.sh`. Hay un APK por arquitectura para no superar
/// el límite de 50 MB por fichero del plan gratuito de Supabase:
/// ```json
/// {
///   "version": "1.0.1",
///   "buildNumber": 41,
///   "changelog": "Novedades...",
///   "forceUpdate": true,
///   "apks": {
///     "arm64-v8a":   { "url": ".../emertrack-arm64.apk?v=41", "sizeBytes": 38000000 },
///     "armeabi-v7a": { "url": ".../emertrack-arm32.apk?v=41", "sizeBytes": 35000000 }
///   }
/// }
/// ```
class InfoActualizacion {
  const InfoActualizacion({
    required this.version,
    required this.buildNumber,
    required this.downloadUrl,
    required this.changelog,
    required this.obligatoria,
    this.tamanoBytes,
  });

  /// [abi] es la arquitectura con la que se ejecuta la app (`arm64-v8a` o `armeabi-v7a`).
  /// Devuelve `null` si no hay APK publicado para ella.
  static InfoActualizacion? fromJson(Map<String, dynamic> json, {required String abi}) {
    final Object? apks = json['apks'];
    final Object? apk = apks is Map<String, dynamic> ? apks[abi] : null;
    if (apk is! Map<String, dynamic>) {
      return null;
    }
    return InfoActualizacion(
      version: json['version'] as String? ?? '',
      buildNumber: (json['buildNumber'] as num).toInt(),
      downloadUrl: apk['url'] as String,
      changelog: json['changelog'] as String? ?? '',
      obligatoria: json['forceUpdate'] as bool? ?? false,
      tamanoBytes: (apk['sizeBytes'] as num?)?.toInt(),
    );
  }

  final String version;
  final int buildNumber;
  final String downloadUrl;
  final String changelog;
  final bool obligatoria;

  /// Tamaño exacto del APK: sirve para detectar descargas cortadas.
  final int? tamanoBytes;
}
