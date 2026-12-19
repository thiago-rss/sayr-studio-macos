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

echo "PASS [Smoke]: Bundle Sayr Studio.app + AUv3 Instrument (aumu/s24t/Sayr) + AUv3 MIDI FX Retuner (aumi/sret/Sayr) validados com sucesso!"
