#!/usr/bin/env bash
# Sube la versión y compila la release de PRODUCCIÓN.
#
# Uso:
#   scripts/build_release.sh apk              # APK para instalar a mano
#   scripts/build_release.sh appbundle        # AAB para Google Play
#   scripts/build_release.sh ipa              # IPA para App Store
#   scripts/build_release.sh apk patch        # además sube 1.0.0 → 1.0.1
#
# El segundo parámetro (build|patch|minor|major) se pasa a subir_version.sh.
set -euo pipefail

cd "$(dirname "$0")/.."

destino="${1:-apk}"
subida="${2:-build}"

case "$destino" in
  apk|appbundle) extra=(--flavor prod) ;;
  ipa) extra=() ;;
  *) echo "❌ Destino no válido: '$destino' (usa apk, appbundle o ipa)" >&2; exit 1 ;;
esac

scripts/subir_version.sh "$subida"

fvm flutter build "$destino" --release "${extra[@]}" -t lib/main_android.dart

echo "✅ Compilada $(grep -E '^version:' pubspec.yaml | sed -E 's/^version:[[:space:]]*//') ($destino)"
