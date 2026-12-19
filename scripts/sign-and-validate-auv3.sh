#!/usr/bin/env bash
set -euo pipefail

# Wrapper legado mantido por compatibilidade — delega ao pipeline unificado validate-auv3.sh.
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
echo "==> [Aviso] sign-and-validate-auv3.sh foi consolidado em validate-auv3.sh; delegando..."

ARGS=("--auval")
if [[ -n "${CODESIGN_IDENTITY:-}" && "${CODESIGN_IDENTITY}" != "-" ]]; then
  ARGS=("--sign" "${CODESIGN_IDENTITY}" "--auval")
fi
exec bash "$SCRIPT_DIR/validate-auv3.sh" "${ARGS[@]}" "$@"
