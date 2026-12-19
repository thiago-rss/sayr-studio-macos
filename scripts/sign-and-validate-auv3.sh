#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MACOS_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
APP_BUNDLE="$MACOS_DIR/build/Sayr Studio.app"
APPEX_BUNDLE="$APP_BUNDLE/Contents/PlugIns/SayrAUv3.appex"
ENTITLEMENTS="$MACOS_DIR/Sources/SayrAUv3/SayrAUv3.entitlements"
APP_ENTITLEMENTS="$MACOS_DIR/Sources/SayrStudio/SayrStudio.entitlements"
IDENTITY="${CODESIGN_IDENTITY:--}"

if [[ ! -d "$APP_BUNDLE" ]]; then
  echo "==> App não encontrado; compilando Sayr Studio.app..."
  bash "$SCRIPT_DIR/build-app.sh"
fi

if [[ ! -d "$APPEX_BUNDLE" ]]; then
  echo "==> AUv3 não encontrado; compilando SayrAUv3.appex..."
  bash "$SCRIPT_DIR/build-auv3.sh"
fi

echo "==> [1/3] Assinando SayrAUv3.appex e Sayr Studio.app (identidade: ${IDENTITY})..."
if [[ "$IDENTITY" == "-" ]]; then
  codesign --force --sign - --entitlements "$ENTITLEMENTS" "$APPEX_BUNDLE"
  codesign --force --deep --sign - --entitlements "$APP_ENTITLEMENTS" "$APP_BUNDLE"
else
  codesign --force --options runtime --timestamp --sign "$IDENTITY" --entitlements "$ENTITLEMENTS" "$APPEX_BUNDLE"
  codesign --force --options runtime --timestamp --sign "$IDENTITY" --entitlements "$APP_ENTITLEMENTS" "$APP_BUNDLE"
fi

echo "==> [2/3] Registrando extensão no PlugInKit..."
pluginkit -a "$APPEX_BUNDLE" || true
pluginkit -m -D -p com.apple.AudioUnit-UI -i labs.sayraudio.studio.auv3 || true

echo "==> [3/3] Validando Audio Unit com auval (aumu s24t Sayr)..."
if command -v auval >/dev/null 2>&1; then
  auval -v aumu s24t Sayr || {
    echo "AVISO: auval retornou erro. Em macOS com SIP ativo, extensões AUv3 assinadas ad-hoc podem exigir assinatura Developer ID para registro pelo CoreAudio Component Manager."
    exit 0
  }
  echo "✓ AUv3 Sayr 24-TET validado com sucesso pelo auval!"
else
  echo "AVISO: ferramenta auval não encontrada neste ambiente."
fi
