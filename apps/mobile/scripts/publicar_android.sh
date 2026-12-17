#!/usr/bin/env bash
# Publica una versión nueva de la app Android para la AUTOACTUALIZACIÓN (fuera de Google Play).
#
# Compila DOS APK de producción (64 bits y 32 bits: el plan gratuito de Supabase limita cada
# fichero a 50 MB), comprueba que van firmados con la clave de EmerTrack y los sube junto con
# version.json al bucket público "app-updates". Cada dispositivo descarga el de su arquitectura.
#
# Uso:
#   scripts/publicar_android.sh -m "Novedades de la versión"
#   scripts/publicar_android.sh patch -m "Correcciones"        # 1.0.0 → 1.0.1 (build|patch|minor|major)
#   scripts/publicar_android.sh -m "..." --opcional             # el usuario puede posponerla
#   scripts/publicar_android.sh -m "..." --verificar TrasladosPage   # cadena que debe estar en el APK
#   scripts/publicar_android.sh --solo-subir -m "..."           # resube los últimos APK compilados
#
# Requisitos (una sola vez):
#   - android/key.properties + android/app/emertrack-release.jks (copia en ~/Documents/EmerTrack_firma_android)
#   - scripts/.publicar_android.env con:  SUPABASE_SERVICE_ROLE_KEY=...  (está en .gitignore)
set -euo pipefail

cd "$(dirname "$0")/.."

SUPABASE_URL="https://ycmopmnrhrpnnzkvnihr.supabase.co"
BUCKET="app-updates"
# Huella SHA-256 del certificado de emertrack-release.jks: si cambia, los dispositivos NO actualizan
HUELLA_ESPERADA="db77fd2f299196b2ad0bfd4896b380a8df102e70a1e6d499be13696efb2a2566"
SALIDA="build/app/outputs/flutter-apk"
APK_FLUTTER="$SALIDA/app-prod-release.apk"
APK_64="$SALIDA/emertrack-arm64.apk"
APK_32="$SALIDA/emertrack-arm32.apk"
JSON_LOCAL="$SALIDA/version.json"
HASH_ANTERIOR_FILE="scripts/.ultimo_libapp_android"
ENV_FILE="scripts/.publicar_android.env"
LIMITE_BYTES=52428800 # 50 MB por fichero (plan gratuito de Supabase)

rojo() { printf '\033[0;31m%s\033[0m\n' "$*"; }
verde() { printf '\033[0;32m%s\033[0m\n' "$*"; }
azul() { printf '\033[0;34m%s\033[0m\n' "$*"; }

subida="build"; changelog=""; obligatoria="true"; verificar=""; solo_subir="false"
while [[ $# -gt 0 ]]; do
  case "$1" in
    build|patch|minor|major) subida="$1" ;;
    -m|--mensaje) changelog="${2:-}"; shift ;;
    --opcional) obligatoria="false" ;;
    --verificar) verificar="${2:-}"; shift ;;
    --solo-subir) solo_subir="true" ;;
    *) rojo "❌ Parámetro no reconocido: $1"; exit 1 ;;
  esac
  shift
done

# --- Comprobaciones previas -------------------------------------------------
[[ -f android/key.properties ]] || { rojo "❌ Falta android/key.properties (copia en ~/Documents/EmerTrack_firma_android)"; exit 1; }
[[ -f "$ENV_FILE" ]] || { rojo "❌ Falta $ENV_FILE con SUPABASE_SERVICE_ROLE_KEY=..."; exit 1; }
# shellcheck disable=SC1090
source "$ENV_FILE"
[[ -n "${SUPABASE_SERVICE_ROLE_KEY:-}" ]] || { rojo "❌ SUPABASE_SERVICE_ROLE_KEY vacía en $ENV_FILE"; exit 1; }

APKSIGNER=$(ls -d "${ANDROID_HOME:-$HOME/Library/Android/sdk}"/build-tools/*/apksigner 2>/dev/null | sort -V | tail -1)
[[ -x "$APKSIGNER" ]] || { rojo "❌ No encuentro apksigner en el SDK de Android"; exit 1; }

if [[ "$solo_subir" == "false" && -z "$changelog" ]]; then
  read -r -p "📝 Novedades de esta versión: " changelog
fi

compilar() { # $1 target-platform · $2 destino
  azul "🔨 Compilando APK $1..."
  fvm flutter build apk --release --flavor prod -t lib/main_android.dart --target-platform "$1"
  cp "$APK_FLUTTER" "$2"
}

# --- 1. Versión + builds limpios ---------------------------------------------
if [[ "$solo_subir" == "false" ]]; then
  cp pubspec.yaml pubspec.yaml.publicar.bak
  trap 'if [[ -f pubspec.yaml.publicar.bak ]]; then mv pubspec.yaml.publicar.bak pubspec.yaml; rojo "↩️  Versión restaurada en pubspec.yaml"; fi' ERR
  scripts/subir_version.sh "$subida"

  # flutter clean evita que un build incremental reempaquete el código Dart anterior
  fvm flutter clean >/dev/null
  fvm flutter pub get >/dev/null
  compilar android-arm64 "$APK_64"
  compilar android-arm "$APK_32"
  rm -f pubspec.yaml.publicar.bak
  trap - ERR
fi
[[ -f "$APK_64" && -f "$APK_32" ]] || { rojo "❌ Faltan $APK_64 o $APK_32"; exit 1; }

# --- 2. Firma y tamaño -------------------------------------------------------
for apk in "$APK_64" "$APK_32"; do
  huella=$("$APKSIGNER" verify --print-certs "$apk" | grep -m1 'certificate SHA-256 digest' | awk '{print $NF}')
  if [[ "$huella" != "$HUELLA_ESPERADA" ]]; then
    rojo "❌ $apk NO está firmado con la clave de EmerTrack (huella $huella)."
    rojo "   Los dispositivos rechazarían la actualización. Revisa android/key.properties."
    exit 1
  fi
  if (( $(stat -f%z "$apk") > LIMITE_BYTES )); then
    rojo "❌ $apk supera 50 MB: Supabase (plan gratuito) no lo aceptará"; exit 1
  fi
done
verde "✅ Firma correcta en los dos APK (clave EmerTrack) y ambos por debajo de 50 MB"

# Cada APK debe llevar UNA sola arquitectura: libs de la otra sin libflutter.so = la app se cierra al abrir
abis_de() { unzip -l "$1" | awk '$4 ~ /^lib\// {split($4,p,"/"); print p[2]}' | sort -u | tr '\n' ' ' | sed 's/ $//'; }
[[ "$(abis_de "$APK_64")" == "arm64-v8a" ]] || { rojo "❌ $APK_64 lleva arquitecturas: $(abis_de "$APK_64")"; exit 1; }
[[ "$(abis_de "$APK_32")" == "armeabi-v7a" ]] || { rojo "❌ $APK_32 lleva arquitecturas: $(abis_de "$APK_32")"; exit 1; }
verde "✅ Cada APK lleva una sola arquitectura (arm64-v8a / armeabi-v7a)"

# --- 3. ¿Lleva código nuevo? -----------------------------------------------
tmp=$(mktemp -d)
unzip -o -q "$APK_64" lib/arm64-v8a/libapp.so -d "$tmp"
hash_libapp=$(shasum -a 256 "$tmp/lib/arm64-v8a/libapp.so" | cut -d' ' -f1)
if [[ "$solo_subir" == "false" && -f "$HASH_ANTERIOR_FILE" && "$(cat "$HASH_ANTERIOR_FILE")" == "$hash_libapp" ]]; then
  rojo "⚠️  El código Dart es idéntico al de la última publicación."
  read -r -p "¿Publicar de todas formas? (s/n): " r; [[ "$r" =~ ^[Ss]$ ]] || { rm -rf "$tmp"; exit 1; }
fi
if [[ -n "$verificar" ]] && [[ "$(strings -a "$tmp/lib/arm64-v8a/libapp.so" | grep -c -- "$verificar" || true)" == "0" ]]; then
  rojo "❌ '$verificar' no aparece en el APK compilado"; rm -rf "$tmp"; exit 1
fi
rm -rf "$tmp"

# --- 4. version.json --------------------------------------------------------
version_completa=$(grep -E '^version:' pubspec.yaml | sed -E 's/^version:[[:space:]]*//')
version=${version_completa%%+*}
build=${version_completa##*+}
if [[ "$solo_subir" == "true" && -z "$changelog" && -f "$JSON_LOCAL" ]]; then
  changelog=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["changelog"])' "$JSON_LOCAL")
fi
base_publica="$SUPABASE_URL/storage/v1/object/public/$BUCKET"

CHANGELOG="$changelog" VERSION="$version" BUILD="$build" OBLIGATORIA="$obligatoria" \
URL64="$base_publica/$(basename "$APK_64")?v=$build" TAM64="$(stat -f%z "$APK_64")" \
URL32="$base_publica/$(basename "$APK_32")?v=$build" TAM32="$(stat -f%z "$APK_32")" \
python3 - "$JSON_LOCAL" <<'PY'
import json, os, sys
e = os.environ
datos = {
    "version": e["VERSION"],
    "buildNumber": int(e["BUILD"]),
    "changelog": e["CHANGELOG"].strip(),
    "forceUpdate": e["OBLIGATORIA"] == "true",
    "apks": {
        "arm64-v8a": {"url": e["URL64"], "sizeBytes": int(e["TAM64"])},
        "armeabi-v7a": {"url": e["URL32"], "sizeBytes": int(e["TAM32"])},
    },
}
with open(sys.argv[1], "w", encoding="utf-8") as f:
    json.dump(datos, f, ensure_ascii=False, indent=2)
PY

# --- 5. Subida: PRIMERO los APK, DESPUÉS el JSON --------------------------------
subir() { # $1 fichero local · $2 nombre remoto · $3 content-type · $4 cache-control
  local cabecera_auth=()
  # Las claves nuevas (sb_secret_...) no son JWT: basta con apikey
  [[ "$SUPABASE_SERVICE_ROLE_KEY" == eyJ* ]] && cabecera_auth=(-H "Authorization: Bearer $SUPABASE_SERVICE_ROLE_KEY")
  local codigo
  codigo=$(curl -sS -o /tmp/publicar_android_resp.txt -w '%{http_code}' -X POST \
    "$SUPABASE_URL/storage/v1/object/$BUCKET/$2" \
    -H "apikey: $SUPABASE_SERVICE_ROLE_KEY" ${cabecera_auth[@]+"${cabecera_auth[@]}"} \
    -H "x-upsert: true" -H "Content-Type: $3" -H "cache-control: $4" \
    --data-binary "@$1")
  if [[ "$codigo" != "200" ]]; then
    rojo "❌ Error subiendo $2 (HTTP $codigo): $(cat /tmp/publicar_android_resp.txt)"
    if [[ "$codigo" == "413" ]] || grep -q EntityTooLarge /tmp/publicar_android_resp.txt; then
      rojo "   El fichero supera el límite de Supabase Storage (50 MB en el plan gratuito)"
    fi
    exit 1
  fi
}

for apk in "$APK_64" "$APK_32"; do
  azul "📤 Subiendo $(basename "$apk") ($(( $(stat -f%z "$apk") / 1048576 )) MB)..."
  subir "$apk" "$(basename "$apk")" "application/vnd.android.package-archive" "max-age=3600"
done
azul "📤 Subiendo version.json..."
subir "$JSON_LOCAL" "version.json" "application/json" "max-age=60"

publicado=$(curl -sS "$base_publica/version.json?t=$(date +%s)" \
  | python3 -c 'import json,sys; print(json.load(sys.stdin)["buildNumber"])')
[[ "$publicado" == "$build" ]] || { rojo "❌ version.json publicado indica build $publicado (esperado $build)"; exit 1; }

echo "$hash_libapp" > "$HASH_ANTERIOR_FILE"
verde "🎉 Publicada $version_completa ($( [[ $obligatoria == true ]] && echo obligatoria || echo opcional ))."
verde "   Los dispositivos la recibirán al abrir EmerTrack o al volver a ella."
verde "   Primera instalación (64 bits): $base_publica/$(basename "$APK_64")"
verde "   Primera instalación (32 bits): $base_publica/$(basename "$APK_32")"
