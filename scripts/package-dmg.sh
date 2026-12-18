#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MACOS_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
APP_BUNDLE="$MACOS_DIR/build/Sayr Studio.app"
DIST_DIR="$MACOS_DIR/build/dist"
STAGE_DIR="$DIST_DIR/dmg-stage"
VERSION="${1:-4.3.0}"
DMG_NAME="Sayr-Studio-${VERSION}-macOS-arm64.dmg"
DMG_PATH="$DIST_DIR/$DMG_NAME"

if [[ ! -d "$APP_BUNDLE" ]]; then
  echo "==> Bundle não encontrado; compilando primeiro..."
  bash "$SCRIPT_DIR/build-app.sh"
fi

rm -rf "$STAGE_DIR" "$DMG_PATH"
mkdir -p "$STAGE_DIR"

cp -R "$APP_BUNDLE" "$STAGE_DIR/Sayr Studio.app"
ln -s /Applications "$STAGE_DIR/Applications"

echo "==> Gerando imagem DMG de distribuição: $DMG_PATH..."
hdiutil create \
  -volname "Sayr Studio" \
  -srcfolder "$STAGE_DIR" \
  -ov -format UDZO \
  "$DMG_PATH" >/dev/null

rm -rf "$STAGE_DIR"
shasum -a 256 "$DMG_PATH" > "${DMG_PATH}.sha256"

echo "✓ DMG de distribuição gerado:"
echo "  $DMG_PATH"
echo "  SHA-256: $(cat "${DMG_PATH}.sha256")"
