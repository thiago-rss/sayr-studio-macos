#!/usr/bin/env bash
set -euo pipefail

# Wrapper legado mantido por compatibilidade — delega ao pipeline oficial release-macos.sh.
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
echo "==> [Aviso] package-dmg.sh foi consolidado em release-macos.sh; delegando..."
exec bash "$SCRIPT_DIR/release-macos.sh" "$@"
