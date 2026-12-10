#!/usr/bin/env bash
# Sube el número de build de pubspec.yaml: 1.0.0+3 → 1.0.0+4
#
# Uso:
#   scripts/subir_version.sh            # solo build: 1.0.0+3 → 1.0.0+4
#   scripts/subir_version.sh patch      # 1.0.0+3 → 1.0.1+4
#   scripts/subir_version.sh minor      # 1.0.0+3 → 1.1.0+4
#   scripts/subir_version.sh major      # 1.0.0+3 → 2.0.0+4
#
# El número de build sube SIEMPRE (Play Store y App Store exigen que crezca).
set -euo pipefail

cd "$(dirname "$0")/.."
PUBSPEC="pubspec.yaml"

actual=$(grep -E '^version:' "$PUBSPEC" | head -1 | sed -E 's/^version:[[:space:]]*//')
if [[ ! "$actual" =~ ^([0-9]+)\.([0-9]+)\.([0-9]+)\+([0-9]+)$ ]]; then
  echo "❌ Formato de versión no reconocido en $PUBSPEC: '$actual' (se espera X.Y.Z+N)" >&2
  exit 1
fi

major=${BASH_REMATCH[1]}
minor=${BASH_REMATCH[2]}
patch=${BASH_REMATCH[3]}
build=${BASH_REMATCH[4]}

case "${1:-build}" in
  build) ;;
  patch) patch=$((patch + 1)) ;;
  minor) minor=$((minor + 1)); patch=0 ;;
  major) major=$((major + 1)); minor=0; patch=0 ;;
  *) echo "❌ Parámetro no válido: '$1' (usa build, patch, minor o major)" >&2; exit 1 ;;
esac
build=$((build + 1))

nueva="$major.$minor.$patch+$build"
# sed compatible con macOS y Linux
sed -i.bak -E "s/^version:.*/version: $nueva/" "$PUBSPEC" && rm -f "$PUBSPEC.bak"

echo "🔢 Versión: $actual → $nueva"
