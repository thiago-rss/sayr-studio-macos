#!/usr/bin/env bash
set -euo pipefail

# Wrapper legado mantido por compatibilidade — delega ao pipeline oficial release-macos.sh.
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
echo "==> [Aviso] build-dmg.sh foi consolidado em release-macos.sh; delegando..."
if [[ -n "${APPLE_CODESIGN_IDENTITY:-}" && -z "${SIGN_IDENTITY:-}" ]]; then
  export SIGN_IDENTITY="$APPLE_CODESIGN_IDENTITY"
fi
exec bash "$SCRIPT_DIR/release-macos.sh" "$@"
