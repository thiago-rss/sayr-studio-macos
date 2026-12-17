#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MACOS_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
BUILD_DIR="$MACOS_DIR/build"
APP_BUNDLE="$BUILD_DIR/Sayr Studio.app"
ARCH="$(uname -m)"
VERSION="15.0.0"
DMG_STAGING="$BUILD_DIR/dmg-staging"
DMG_OUT="$BUILD_DIR/Sayr-Studio-v${VERSION}-macOS-${ARCH}.dmg"

bash "$SCRIPT_DIR/build-app.sh"

echo "==> Preparando imagem DMG: $DMG_OUT"
rm -rf "$DMG_STAGING" "$DMG_OUT"
mkdir -p "$DMG_STAGING"
cp -R "$APP_BUNDLE" "$DMG_STAGING/"
ln -s /Applications "$DMG_STAGING/Applications"

hdiutil create \
  -volname "Sayr Studio v${VERSION}" \
  -srcfolder "$DMG_STAGING" \
  -ov \
  -format UDZO \
  "$DMG_OUT"

rm -rf "$DMG_STAGING"
echo "✓ DMG gerado com sucesso: $DMG_OUT"
