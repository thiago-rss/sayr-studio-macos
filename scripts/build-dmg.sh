#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MACOS_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
BUILD_DIR="$MACOS_DIR/build"
APP_BUNDLE="$BUILD_DIR/Sayr Studio.app"
VERSION="34.0.0"
DMG_NAME="Sayr-Studio-${VERSION}-macOS.dmg"
DMG_PATH="$BUILD_DIR/$DMG_NAME"
STAGE_DIR="$BUILD_DIR/dmg-stage"

if [[ ! -d "$APP_BUNDLE" ]]; then
  echo "==> Bundle não encontrado. Executando build-app.sh primeiro..."
  bash "$SCRIPT_DIR/build-app.sh" "$@"
fi

echo "==> Preparando imagem .dmg estilizada: $DMG_NAME"
rm -rf "$STAGE_DIR" "$DMG_PATH"
mkdir -p "$STAGE_DIR"
cp -R "$APP_BUNDLE" "$STAGE_DIR/"
ln -s /Applications "$STAGE_DIR/Applications"

if [[ -n "${APPLE_CODESIGN_IDENTITY:-}" ]]; then
  echo "==> Assinando bundle com Developer ID: $APPLE_CODESIGN_IDENTITY"
  codesign --deep --force --options runtime --timestamp \
    --sign "$APPLE_CODESIGN_IDENTITY" \
    "$STAGE_DIR/Sayr Studio.app"
fi

hdiutil create -volname "Sayr Studio $VERSION" \
  -srcfolder "$STAGE_DIR" \
  -ov -format UDZO \
  "$DMG_PATH"

rm -rf "$STAGE_DIR"

echo "✓ Instalador .dmg gerado com sucesso em:"
echo "  $DMG_PATH"
if [[ -z "${APPLE_CODESIGN_IDENTITY:-}" ]]; then
  echo "  Dica de notarização Apple Developer:"
  echo "  APPLE_CODESIGN_IDENTITY=\"Developer ID Application: ...\" bash desktop-macos/scripts/build-dmg.sh"
  echo "  xcrun notarytool submit \"$DMG_PATH\" --keychain-profile \"SayrNotary\" --wait"
fi
