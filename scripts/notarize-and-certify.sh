#!/usr/bin/env bash
# Sayr Studio macOS — Pipeline de Assinatura Developer ID, Notarização Apple & Certificação auval (v39.0.0)
# Uso:
#   SIGN_IDENTITY="Developer ID Application: Seu Nome (TEAMID)" \
#   NOTARY_PROFILE="sayr-notary" \
#   bash scripts/notarize-and-certify.sh

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
APP_BUNDLE="$ROOT_DIR/build/Sayr Studio.app"
DMG_ZIP="$ROOT_DIR/build/Sayr-Studio-v39.0.0-arm64.zip"

echo "==> [1/5] Compilando App Nativo + Extensões AUv3..."
bash "$SCRIPT_DIR/build-app.sh"
bash "$SCRIPT_DIR/build-auv3.sh"

if [[ -n "${SIGN_IDENTITY:-}" ]]; then
  echo "==> [2/5] Assinando extensões AUv3 e bundle com Developer ID ($SIGN_IDENTITY)..."
  codesign --force --options runtime --timestamp --sign "$SIGN_IDENTITY" \
    --entitlements "$ROOT_DIR/Resources/SayrAUv3.entitlements" \
    "$APP_BUNDLE/Contents/PlugIns/SayrAUv3.appex"
  codesign --force --options runtime --timestamp --sign "$SIGN_IDENTITY" \
    --entitlements "$ROOT_DIR/Resources/SayrAUv3.entitlements" \
    "$APP_BUNDLE/Contents/PlugIns/SayrRetunerAUv3.appex"
  codesign --force --deep --options runtime --timestamp --sign "$SIGN_IDENTITY" \
    --entitlements "$ROOT_DIR/Resources/SayrStudio.entitlements" \
    "$APP_BUNDLE"
else
  echo "==> [2/5] SIGN_IDENTITY não definida — mantendo assinatura ad-hoc local."
fi

echo "==> [3/5] Verificando assinatura estrita (codesign --verify --deep --strict)..."
codesign --verify --deep --strict --verbose=2 "$APP_BUNDLE"

if [[ -n "${SIGN_IDENTITY:-}" && -n "${NOTARY_PROFILE:-}" ]]; then
  echo "==> [4/5] Submetendo para Apple Notary Service (xcrun notarytool)..."
  rm -f "$DMG_ZIP"
  ditto -c -k --keepParent "$APP_BUNDLE" "$DMG_ZIP"
  xcrun notarytool submit "$DMG_ZIP" --keychain-profile "$NOTARY_PROFILE" --wait
  xcrun stapler staple "$APP_BUNDLE"
  spctl --assess --type exec --verbose "$APP_BUNDLE"
else
  echo "==> [4/5] NOTARY_PROFILE não definida — pulando submissão ao Apple Notary Service."
fi

echo "==> [5/5] Validando extensões AUv3 e auval..."
bash "$SCRIPT_DIR/validate-auv3.sh"
if command -v auval >/dev/null 2>&1 && [[ -n "${SIGN_IDENTITY:-}" ]]; then
  echo "    Registrando PlugIns no pluginkit e executando auval..."
  pluginkit -a "$APP_BUNDLE/Contents/PlugIns/SayrAUv3.appex" || true
  pluginkit -a "$APP_BUNDLE/Contents/PlugIns/SayrRetunerAUv3.appex" || true
  auval -v aumu s24t Sayr
  auval -v aumi sret Sayr
else
  echo "    Nota: auval requer assinatura Developer ID para registro completo no AudioComponentRegistrar."
fi

echo "✓ Pipeline de certificação Sayr Studio v39.0.0 concluído!"
