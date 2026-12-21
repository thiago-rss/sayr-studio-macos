#!/usr/bin/env bash
# Sayr Studio macOS — Pipeline de Assinatura Developer ID, Universal Binary, Notarização Apple & Certificação auval
# Uso:
#   SIGN_IDENTITY="Developer ID Application: Seu Nome (TEAMID)" \
#   NOTARY_PROFILE="sayr-notary" \
#   bash scripts/notarize-and-certify.sh [--universal] [--dmg]

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
APP_VERSION="$(tr -d '[:space:]' < "$ROOT_DIR/VERSION" 2>/dev/null || echo "41.0.0")"
APP_BUNDLE="$ROOT_DIR/build/Sayr Studio.app"
APP_ENTITLEMENTS="$ROOT_DIR/Sources/SayrStudio/SayrStudio.entitlements"
AUV3_ENTITLEMENTS="$ROOT_DIR/Sources/SayrAUv3/SayrAUv3.entitlements"

BUILD_UNIVERSAL=0
BUILD_DMG=0
for arg in "$@"; do
  case "$arg" in
    --universal) BUILD_UNIVERSAL=1 ;;
    --dmg) BUILD_DMG=1 ;;
  esac
done

ARCH_TAG="arm64"
if [[ "$BUILD_UNIVERSAL" -eq 1 ]]; then
  ARCH_TAG="universal"
fi
ARCHIVE_ZIP="$ROOT_DIR/build/Sayr-Studio-v${APP_VERSION}-${ARCH_TAG}.zip"
DMG_PATH="$ROOT_DIR/build/Sayr-Studio-v${APP_VERSION}-${ARCH_TAG}.dmg"

echo "==> [1/5] Compilando App Nativo v${APP_VERSION} + 3 Extensões AUv3 (${ARCH_TAG})..."
if [[ "$BUILD_UNIVERSAL" -eq 1 ]]; then
  bash "$SCRIPT_DIR/build-app.sh" --universal
  bash "$SCRIPT_DIR/build-auv3.sh" --universal
else
  bash "$SCRIPT_DIR/build-app.sh"
  bash "$SCRIPT_DIR/build-auv3.sh"
fi

if [[ -n "${SIGN_IDENTITY:-}" ]]; then
  echo "==> [2/5] Assinando as 3 extensões AUv3 e bundle com Developer ID ($SIGN_IDENTITY)..."
  for ext in SayrAUv3.appex SayrRetunerAUv3.appex SayrResonatorAUv3.appex; do
    if [[ -d "$APP_BUNDLE/Contents/PlugIns/$ext" ]]; then
      codesign --force --options runtime --timestamp --sign "$SIGN_IDENTITY" \
        --entitlements "$AUV3_ENTITLEMENTS" \
        "$APP_BUNDLE/Contents/PlugIns/$ext"
    fi
  done
  codesign --force --deep --options runtime --timestamp --sign "$SIGN_IDENTITY" \
    --entitlements "$APP_ENTITLEMENTS" \
    "$APP_BUNDLE"
else
  echo "==> [2/5] SIGN_IDENTITY não definida — mantendo assinatura ad-hoc local."
fi

echo "==> [3/5] Verificando assinatura estrita (codesign --verify --deep --strict)..."
codesign --verify --deep --strict --verbose=2 "$APP_BUNDLE"

if [[ "$BUILD_DMG" -eq 1 ]]; then
  echo "==> [3b/5] Empacotando DMG ($DMG_PATH)..."
  rm -f "$DMG_PATH"
  hdiutil create -volname "Sayr Studio v${APP_VERSION}" \
    -srcfolder "$APP_BUNDLE" \
    -ov -format UDZO "$DMG_PATH" >/dev/null
  if [[ -n "${SIGN_IDENTITY:-}" ]]; then
    codesign --force --timestamp --sign "$SIGN_IDENTITY" "$DMG_PATH"
  fi
fi

if [[ -n "${SIGN_IDENTITY:-}" && -n "${NOTARY_PROFILE:-}" ]]; then
  echo "==> [4/5] Submetendo para Apple Notary Service (xcrun notarytool)..."
  if [[ "$BUILD_DMG" -eq 1 && -f "$DMG_PATH" ]]; then
    xcrun notarytool submit "$DMG_PATH" --keychain-profile "$NOTARY_PROFILE" --wait
    xcrun stapler staple "$DMG_PATH"
  else
    rm -f "$ARCHIVE_ZIP"
    ditto -c -k --keepParent "$APP_BUNDLE" "$ARCHIVE_ZIP"
    xcrun notarytool submit "$ARCHIVE_ZIP" --keychain-profile "$NOTARY_PROFILE" --wait
  fi
  xcrun stapler staple "$APP_BUNDLE"
  spctl --assess --type exec --verbose "$APP_BUNDLE"
else
  echo "==> [4/5] NOTARY_PROFILE não definida — pulando submissão ao Apple Notary Service."
fi

echo "==> [5/5] Validando todas as 3 extensões AUv3 e auval..."
bash "$SCRIPT_DIR/validate-auv3.sh"
if command -v auval >/dev/null 2>&1 && [[ -n "${SIGN_IDENTITY:-}" ]]; then
  echo "    Registrando PlugIns no pluginkit e executando auval (aumu + aumi + aufx)..."
  for ext in SayrAUv3.appex SayrRetunerAUv3.appex SayrResonatorAUv3.appex; do
    if [[ -d "$APP_BUNDLE/Contents/PlugIns/$ext" ]]; then
      pluginkit -a "$APP_BUNDLE/Contents/PlugIns/$ext" || true
    fi
  done
  auval -v aumu s24t Sayr
  auval -v aumi sret Sayr
  auval -v aufx sres Sayr
else
  echo "    Nota: para auval local ad-hoc use: bash scripts/validate-auv3.sh --auval"
fi

echo "✓ Pipeline de certificação Sayr Studio v${APP_VERSION} (${ARCH_TAG}) concluído!"
