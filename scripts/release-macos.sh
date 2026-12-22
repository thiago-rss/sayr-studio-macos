#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MACOS_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
DIST_DIR="$MACOS_DIR/build/dist"
APP_BUNDLE="$MACOS_DIR/build/Sayr Studio.app"
VERSION="$(tr -d '[:space:]' < "$MACOS_DIR/VERSION" 2>/dev/null || echo "35.0.0")"

UNIVERSAL_FLAG=""
ARCH_LABEL="$(uname -m)"
if [[ "${1:-}" == "--universal" ]]; then
  UNIVERSAL_FLAG="--universal"
  ARCH_LABEL="universal"
fi

echo "==> [Release v${VERSION} (${ARCH_LABEL})] 1/5 Bateria de testes C++20 + Swift..."
bash "$SCRIPT_DIR/run-tests.sh"

echo "==> [Release v${VERSION} (${ARCH_LABEL})] 2/5 Compilando Sayr Studio.app..."
bash "$SCRIPT_DIR/build-app.sh" ${UNIVERSAL_FLAG}

echo "==> [Release v${VERSION} (${ARCH_LABEL})] 3/5 Compilando e embutindo extensões AUv3 em Contents/PlugIns/..."
bash "$SCRIPT_DIR/build-auv3.sh" ${UNIVERSAL_FLAG}

# Assinatura opcional Developer ID (Hardened Runtime) quando SIGN_IDENTITY está definido
ALL_AUV3_APPEX=(
  SayrAUv3.appex
  SayrRetunerAUv3.appex
  SayrResonatorAUv3.appex
  SayrTapeAUv3.appex
  SayrBodyAUv3.appex
  SayrKinetixAUv3.appex
  SayrOpticAUv3.appex
  SayrOudRigAUv3.appex
)
if [[ -n "${SIGN_IDENTITY:-}" ]]; then
  echo "==> [Release] Assinando inside-out todos os 8 AUv3s com Developer ID: ${SIGN_IDENTITY}..."
  for ext in "${ALL_AUV3_APPEX[@]}"; do
    appex="$APP_BUNDLE/Contents/PlugIns/$ext"
    if [[ -d "$appex" ]]; then
      codesign --force --options runtime --timestamp \
        --entitlements "$MACOS_DIR/Sources/SayrAUv3/SayrAUv3.entitlements" \
        --sign "$SIGN_IDENTITY" "$appex"
    fi
  done
  codesign --force --options runtime --timestamp \
    --entitlements "$MACOS_DIR/Sources/SayrStudio/SayrStudio.entitlements" \
    --sign "$SIGN_IDENTITY" "$APP_BUNDLE"
  codesign --verify --deep --strict --verbose=2 "$APP_BUNDLE"
fi

echo "==> [Release v${VERSION} (${ARCH_LABEL})] 4/5 Executando Smoke Test de distribuição..."
bash "$SCRIPT_DIR/smoke-test.sh"

echo "==> [Release v${VERSION} (${ARCH_LABEL})] 5/5 Empacotando DMG + SHA-256..."
STAGE_DIR="$DIST_DIR/dmg-stage"
DMG_NAME="Sayr-Studio-${VERSION}-macOS-${ARCH_LABEL}.dmg"
DMG_PATH="$DIST_DIR/$DMG_NAME"
rm -rf "$STAGE_DIR" "$DMG_PATH"
mkdir -p "$STAGE_DIR"
cp -R "$APP_BUNDLE" "$STAGE_DIR/Sayr Studio.app"
ln -s /Applications "$STAGE_DIR/Applications"

hdiutil create \
  -volname "Sayr Studio ${VERSION}" \
  -srcfolder "$STAGE_DIR" \
  -ov -format UDZO \
  "$DMG_PATH" >/dev/null
rm -rf "$STAGE_DIR"

if [[ -n "${SIGN_IDENTITY:-}" ]]; then
  codesign --force --timestamp --sign "$SIGN_IDENTITY" "$DMG_PATH"
fi

if [[ -n "${NOTARY_PROFILE:-}" ]]; then
  echo "==> [Release] Submetendo DMG para notarização Apple (profile: ${NOTARY_PROFILE})..."
  xcrun notarytool submit "$DMG_PATH" --keychain-profile "$NOTARY_PROFILE" --wait
  xcrun stapler staple "$DMG_PATH"
fi

shasum -a 256 "$DMG_PATH" > "${DMG_PATH}.sha256"

echo "✓ Release Sayr Studio v${VERSION} (${ARCH_LABEL}) concluído:"
echo "  App:     $APP_BUNDLE"
echo "  DMG:     $DMG_PATH"
echo "  SHA-256: $(cat "${DMG_PATH}.sha256")"
