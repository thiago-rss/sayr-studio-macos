#!/usr/bin/env bash
set -euo pipefail

# ADR-002 / ADR-003 (Pilar 2 — Sayr Audio Plugins):
# Compila, assina e valida exclusivamente os 8 plugins AUv3 de forma independente do app pedagógico.
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MACOS_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
VERSION="$(tr -d '[:space:]' < "$MACOS_DIR/VERSION" 2>/dev/null || echo "46.0.0")"

echo "================================================================"
echo "  Sayr Audio Plugins (Pilar 2 · ADR-003) — Standalone Build v${VERSION}"
echo "================================================================"

bash "$SCRIPT_DIR/audit-module-boundaries.sh"
bash "$SCRIPT_DIR/build-auv3.sh" "$@"
bash "$SCRIPT_DIR/validate-auv3.sh"

echo ""
echo "✓ Pilar 2 (Sayr Audio Plugins v${VERSION} — 8 AUv3s) compilado e validado com independência total:"
for appex in \
  SayrAUv3.appex \
  SayrRetunerAUv3.appex \
  SayrResonatorAUv3.appex \
  SayrTapeAUv3.appex \
  SayrBodyAUv3.appex \
  SayrKinetixAUv3.appex \
  SayrOpticAUv3.appex \
  SayrOudRigAUv3.appex; do
  path="$MACOS_DIR/build/auv3/$appex"
  if [[ -d "$path" ]]; then
    size="$(du -sh "$path" | awk '{print $1}')"
    echo "  • $appex ($size) -> $path"
  fi
done
