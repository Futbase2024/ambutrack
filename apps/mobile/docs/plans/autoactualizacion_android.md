# Autoactualización Android (APK fuera de Google Play)

Basado en el sistema de CarmiSafe360, con mejoras: subida automática, verificación de firma,
descarga con progreso y comprobación también al volver a primer plano.

## Cómo funciona

1. Bucket público `app-updates` (Supabase `ycmopmnrhrpnnzkvnihr`) con:
   - `emertrack-arm64.apk` (64 bits) y `emertrack-arm32.apk` (32 bits) — última versión.
     Son dos porque el plan gratuito de Supabase limita cada fichero a 50 MB (el universal ocupa ~64 MB).
   - `version.json` — `version`, `buildNumber`, `changelog`, `forceUpdate` y `apks.{arm64-v8a,armeabi-v7a}.{url,sizeBytes}`.
   - La app descarga el APK de su misma arquitectura (`Abi.current()` de `dart:ffi`).
2. La app (solo Android + flavor `prod`) consulta `version.json` 5 s después de arrancar y cada vez
   que vuelve a primer plano (las opcionales, como mucho cada 30 min; las obligatorias, siempre).
3. Si `buildNumber` publicado > instalado → diálogo con novedades → descarga con progreso →
   instalador de Android ("Instalar"). Las obligatorias no se pueden posponer.

Android siempre pide confirmar la instalación con un toque. La primera vez, además, hay que
permitir "instalar apps de esta fuente" para EmerTrack. Una instalación 100 % silenciosa
solo es posible con MDM / Device Owner.

## Piezas

| Pieza | Ubicación |
|-------|-----------|
| Coordinador (ciclo de vida, diálogos) | `lib/core/services/actualizacion_android/actualizacion_android.dart` |
| Servicio (consulta, descarga, instalación) | `lib/core/services/actualizacion_android/actualizacion_android_service.dart` |
| Modelo de `version.json` | `lib/core/services/actualizacion_android/info_actualizacion.dart` |
| Diálogos | `lib/core/services/actualizacion_android/widgets/` |
| Integración | `lib/app/app.dart` (`_actualizacion`) |
| Permiso | `REQUEST_INSTALL_PACKAGES` en `android/app/src/main/AndroidManifest.xml` |
| Bucket | `supabase/migrations/20261217090000_bucket_app_updates_android.sql` |
| Publicación | `scripts/publicar_android.sh` |

## Clave de firma (CRÍTICO)

- `android/app/emertrack-release.jks` + `android/key.properties` (fuera de git).
- Copia de seguridad: `~/Documents/EmerTrack_firma_android/`. Guardarla también en otro sitio
  (gestor de contraseñas / disco externo).
- Huella SHA-256: `DB:77:FD:2F:29:91:96:B2:AD:0B:FD:48:96:B3:80:A8:DF:10:2E:70:A1:E6:D4:99:BE:13:69:6E:FB:2A:25:66`
- Si se pierde, ningún dispositivo podrá actualizar: habría que desinstalar y reinstalar en todos.
- El script aborta si el APK no está firmado con esta huella (el gradle cae a la clave debug si
  falta `key.properties`).

## Publicar una versión

Una sola vez: rellenar `scripts/.publicar_android.env` con `SUPABASE_SERVICE_ROLE_KEY=...`.

```bash
scripts/publicar_android.sh -m "Novedades"                  # obligatoria (por defecto)
scripts/publicar_android.sh patch -m "Correcciones"         # sube 1.0.0 → 1.0.1
scripts/publicar_android.sh -m "..." --opcional             # se puede posponer
scripts/publicar_android.sh -m "..." --verificar NombreClase  # comprueba que el código va dentro
scripts/publicar_android.sh --solo-subir -m "..."           # sube el último APK ya compilado
```

El script: sube versión → `flutter clean` + build de 64 y de 32 bits → verifica firma → compara el hash de
`libapp.so` con la publicación anterior → genera `version.json` → sube APK y después JSON →
comprueba que el JSON publicado tiene el build nuevo.

## Primera instalación en cada dispositivo

1. Si tiene una EmerTrack anterior instalada a mano (firmada con la clave debug), desinstalarla.
2. Abrir en el dispositivo `https://ycmopmnrhrpnnzkvnihr.supabase.co/storage/v1/object/public/app-updates/emertrack-arm64.apk`
   e instalar (permitir origen desconocido al navegador). Si Android dice "app no compatible",
   el dispositivo es de 32 bits: usar `.../app-updates/emertrack-arm32.apk`.
3. A partir de ahí, las actualizaciones llegan solas.

## Tamaño del APK

- `lib/assets/icons/` no se empaqueta (no se usa en el código, 13 MB).
- La release excluye librerías x86/x86_64 de emuladores (`androidComponents` al final de `build.gradle.kts`).
- `prefer_initializing_formals` desactivada en `analysis_options.yaml`: con Dart 3.12+ su fix automático
  convierte constructores a `required this._campo`, que no compila con `sdk: ^3.9.2`.

## Pendiente / ideas

- Botón "Buscar actualizaciones" en el perfil (llamar a `comprobar()`).
- Si algún día se publica en Google Play: activar Play App Signing subiendo esta misma clave como
  clave de firma de la app para que las instalaciones por APK puedan seguir actualizando.
