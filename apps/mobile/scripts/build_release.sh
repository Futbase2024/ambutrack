#!/usr/bin/env bash
# Compila la app móvil pasando la clave de Sentry (SENTRY_DSN).
#
# Uso:  scripts/build_release.sh <apk|appbundle|ipa> [prod|dev]
#
# La clave se toma, por este orden:
#   1. la variable de entorno SENTRY_DSN
#   2. el archivo apps/mobile/.sentry_dsn (una línea; está en .gitignore)
# Sin clave la app se compila igual, pero sin monitor de errores.
set -euo pipefail

cd "$(dirname "$0")/.."

TARGET="${1:-}"
FLAVOR="${2:-prod}"

case "$TARGET" in
  apk|appbundle|ipa) ;;
  *) echo "Uso: $0 <apk|appbundle|ipa> [prod|dev]" >&2; exit 1 ;;
esac

case "$FLAVOR" in
  prod) ENTRY="lib/main_android.dart" ;;
  dev)  ENTRY="lib/main_android_dev.dart" ;;
  *) echo "Flavor no válido: $FLAVOR (prod|dev)" >&2; exit 1 ;;
esac

DSN="${SENTRY_DSN:-}"
if [[ -z "$DSN" && -f .sentry_dsn ]]; then
  DSN="$(tr -d '[:space:]' < .sentry_dsn)"
fi

DEFINES=()
if [[ -n "$DSN" ]]; then
  DEFINES+=("--dart-define=SENTRY_DSN=$DSN")
  echo "🛰️  Sentry: activado"
else
  echo "⚠️  Sentry: SIN clave (define SENTRY_DSN o crea apps/mobile/.sentry_dsn). Se compila sin monitor de errores."
fi

FLUTTER="flutter"
if command -v fvm >/dev/null 2>&1; then
  FLUTTER="fvm flutter"
fi

echo "🔨 $FLUTTER build $TARGET --flavor $FLAVOR -t $ENTRY"
$FLUTTER build "$TARGET" --release --flavor "$FLAVOR" -t "$ENTRY" ${DEFINES[@]+"${DEFINES[@]}"}
