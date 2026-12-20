#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MACOS_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
APP_BUNDLE="$MACOS_DIR/build/Sayr Studio.app"
AUV3_BUNDLE="$MACOS_DIR/build/auv3/SayrAUv3.appex"
RETUNER_BUNDLE="$MACOS_DIR/build/auv3/SayrRetunerAUv3.appex"

echo "==> [Smoke Test] Verificando integridade de bundle macOS & AUv3 (Instrumento + MIDI FX Retuner)..."

require_file() {
  if [[ ! -e "$1" ]]; then
    echo "FAIL [Smoke]: arquivo/diretório ausente: $1" >&2
    exit 1
  fi
}

require_file "$APP_BUNDLE/Contents/Info.plist"
require_file "$APP_BUNDLE/Contents/MacOS/SayrStudio"
require_file "$APP_BUNDLE/Contents/Resources/AppIcon.icns"
require_file "$AUV3_BUNDLE/Contents/Info.plist"
require_file "$AUV3_BUNDLE/Contents/MacOS/SayrAUv3"
require_file "$RETUNER_BUNDLE/Contents/Info.plist"
require_file "$RETUNER_BUNDLE/Contents/MacOS/SayrRetunerAUv3"

# Verify Mach-O architecture and executable permissions
[[ -x "$APP_BUNDLE/Contents/MacOS/SayrStudio" ]] || { echo "FAIL [Smoke]: SayrStudio não é executável" >&2; exit 1; }
[[ -x "$AUV3_BUNDLE/Contents/MacOS/SayrAUv3" ]] || { echo "FAIL [Smoke]: SayrAUv3 não é executável" >&2; exit 1; }
[[ -x "$RETUNER_BUNDLE/Contents/MacOS/SayrRetunerAUv3" ]] || { echo "FAIL [Smoke]: SayrRetunerAUv3 não é executável" >&2; exit 1; }

ARCH_OUT="$(file "$APP_BUNDLE/Contents/MacOS/SayrStudio")"
echo "INFO [Smoke App Binary]: $ARCH_OUT"
echo "$ARCH_OUT" | grep -q "Mach-O" || { echo "FAIL [Smoke]: binário SayrStudio inválido" >&2; exit 1; }

# Verify Info.plist XML validity
plutil -lint "$APP_BUNDLE/Contents/Info.plist" >/dev/null
plutil -lint "$AUV3_BUNDLE/Contents/Info.plist" >/dev/null
plutil -lint "$RETUNER_BUNDLE/Contents/Info.plist" >/dev/null

# Verify AUv3 AudioComponents registration metadata (aumu/s24t/Sayr + aumi/sret/Sayr)
grep -q "<string>aumu</string>" "$AUV3_BUNDLE/Contents/Info.plist" || { echo "FAIL [Smoke]: AUv3 type aumu ausente" >&2; exit 1; }
grep -q "<string>s24t</string>" "$AUV3_BUNDLE/Contents/Info.plist" || { echo "FAIL [Smoke]: AUv3 subtype s24t ausente" >&2; exit 1; }
grep -q "<string>Sayr</string>" "$AUV3_BUNDLE/Contents/Info.plist" || { echo "FAIL [Smoke]: AUv3 manufacturer Sayr ausente" >&2; exit 1; }
grep -q "<string>aumi</string>" "$RETUNER_BUNDLE/Contents/Info.plist" || { echo "FAIL [Smoke]: AUv3 MIDI FX type aumi ausente" >&2; exit 1; }
grep -q "<string>sret</string>" "$RETUNER_BUNDLE/Contents/Info.plist" || { echo "FAIL [Smoke]: AUv3 MIDI FX subtype sret ausente" >&2; exit 1; }
grep -q "<string>Sayr</string>" "$RETUNER_BUNDLE/Contents/Info.plist" || { echo "FAIL [Smoke]: AUv3 MIDI FX manufacturer Sayr ausente" >&2; exit 1; }

# Verify binary links Accelerate & AVFoundation frameworks
otool -L "$APP_BUNDLE/Contents/MacOS/SayrStudio" | grep -q "Accelerate" || { echo "FAIL [Smoke]: framework Accelerate não linkado" >&2; exit 1; }
otool -L "$APP_BUNDLE/Contents/MacOS/SayrStudio" | grep -q "AVFAudio\|AVFoundation" || { echo "FAIL [Smoke]: framework AVFoundation/AVFAudio não linkado" >&2; exit 1; }

# Frente 6: Verify embedded AUv3 PlugIns inside Sayr Studio.app/Contents/PlugIns/ + version parity + DocumentTypes
EMBEDDED_AUV3="$APP_BUNDLE/Contents/PlugIns/SayrAUv3.appex"
EMBEDDED_RETUNER="$APP_BUNDLE/Contents/PlugIns/SayrRetunerAUv3.appex"
require_file "$EMBEDDED_AUV3/Contents/MacOS/SayrAUv3"
require_file "$EMBEDDED_RETUNER/Contents/MacOS/SayrRetunerAUv3"
plutil -lint "$EMBEDDED_AUV3/Contents/Info.plist" >/dev/null
plutil -lint "$EMBEDDED_RETUNER/Contents/Info.plist" >/dev/null

EXPECTED_VER="$(tr -d '[:space:]' < "$MACOS_DIR/VERSION" 2>/dev/null || echo "")"
if [[ -n "$EXPECTED_VER" && -x "/usr/libexec/PlistBuddy" ]]; then
  APP_VER="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$APP_BUNDLE/Contents/Info.plist")"
  AUV3_VER="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$EMBEDDED_AUV3/Contents/Info.plist")"
  RET_VER="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$EMBEDDED_RETUNER/Contents/Info.plist")"
  [[ "$APP_VER" == "$EXPECTED_VER" && "$AUV3_VER" == "$EXPECTED_VER" && "$RET_VER" == "$EXPECTED_VER" ]] || {
    echo "FAIL [Smoke]: divergência de versão (VERSION=$EXPECTED_VER, App=$APP_VER, AUv3=$AUV3_VER, Retuner=$RET_VER)" >&2
    exit 1
  }
fi

for ext in sayrpack sayrproj scl musicxml; do
  grep -q "<string>${ext}</string>" "$APP_BUNDLE/Contents/Info.plist" || { echo "FAIL [Smoke]: DocumentType .${ext} ausente em Info.plist" >&2; exit 1; }
done

echo "PASS [Smoke]: Bundle Sayr Studio.app v${EXPECTED_VER:-ok} + Embedded PlugIns AUv3 (aumu/s24t/Sayr + aumi/sret/Sayr) + DocumentTypes validados com sucesso!"
