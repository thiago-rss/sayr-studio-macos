#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MACOS_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
APP_BUNDLE="$MACOS_DIR/build/Sayr Studio.app"
AUV3_DIR="$MACOS_DIR/build/auv3"

echo "==> [Smoke Test] Verificando integridade do Sayr Studio.app + 8 extensões AUv3 embutidas..."

require_file() {
  if [[ ! -e "$1" ]]; then
    echo "FAIL [Smoke]: arquivo/diretório ausente: $1" >&2
    exit 1
  fi
}

require_file "$APP_BUNDLE/Contents/Info.plist"
require_file "$APP_BUNDLE/Contents/MacOS/SayrStudio"
require_file "$APP_BUNDLE/Contents/Resources/AppIcon.icns"
[[ -x "$APP_BUNDLE/Contents/MacOS/SayrStudio" ]] || { echo "FAIL [Smoke]: SayrStudio não é executável" >&2; exit 1; }

ARCH_OUT="$(file "$APP_BUNDLE/Contents/MacOS/SayrStudio")"
echo "INFO [Smoke App Binary]: $ARCH_OUT"
echo "$ARCH_OUT" | grep -q "Mach-O" || { echo "FAIL [Smoke]: binário SayrStudio inválido" >&2; exit 1; }

plutil -lint "$APP_BUNDLE/Contents/Info.plist" >/dev/null
otool -L "$APP_BUNDLE/Contents/MacOS/SayrStudio" | grep -q "Accelerate" || { echo "FAIL [Smoke]: framework Accelerate não linkado" >&2; exit 1; }
otool -L "$APP_BUNDLE/Contents/MacOS/SayrStudio" | grep -q "AVFAudio\|AVFoundation" || { echo "FAIL [Smoke]: framework AVFoundation/AVFAudio não linkado" >&2; exit 1; }

EXPECTED_VER="$(tr -d '[:space:]' < "$MACOS_DIR/VERSION" 2>/dev/null || echo "")"
if [[ -n "$EXPECTED_VER" && -x "/usr/libexec/PlistBuddy" ]]; then
  APP_VER="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$APP_BUNDLE/Contents/Info.plist")"
  [[ "$APP_VER" == "$EXPECTED_VER" ]] || {
    echo "FAIL [Smoke]: divergência de versão no App (VERSION=$EXPECTED_VER, App=$APP_VER)" >&2
    exit 1
  }
fi

check_auv3() {
  local name="$1"
  local au_type="$2"
  local au_subtype="$3"
  local standalone="$AUV3_DIR/${name}.appex"
  local embedded="$APP_BUNDLE/Contents/PlugIns/${name}.appex"

  require_file "$standalone/Contents/Info.plist"
  require_file "$standalone/Contents/MacOS/$name"
  require_file "$embedded/Contents/Info.plist"
  require_file "$embedded/Contents/MacOS/$name"
  [[ -x "$standalone/Contents/MacOS/$name" ]] || { echo "FAIL [Smoke]: $name não é executável" >&2; exit 1; }
  [[ -x "$embedded/Contents/MacOS/$name" ]] || { echo "FAIL [Smoke]: $name embutido não é executável" >&2; exit 1; }

  plutil -lint "$standalone/Contents/Info.plist" >/dev/null
  plutil -lint "$embedded/Contents/Info.plist" >/dev/null
  grep -q "<string>${au_type}</string>" "$embedded/Contents/Info.plist" || { echo "FAIL [Smoke]: ${name} tipo ${au_type} ausente" >&2; exit 1; }
  grep -q "<string>${au_subtype}</string>" "$embedded/Contents/Info.plist" || { echo "FAIL [Smoke]: ${name} subtipo ${au_subtype} ausente" >&2; exit 1; }
  grep -q "<string>Sayr</string>" "$embedded/Contents/Info.plist" || { echo "FAIL [Smoke]: ${name} fabricante Sayr ausente" >&2; exit 1; }

  if [[ -n "$EXPECTED_VER" && -x "/usr/libexec/PlistBuddy" ]]; then
    local ext_ver
    ext_ver="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$embedded/Contents/Info.plist")"
    [[ "$ext_ver" == "$EXPECTED_VER" ]] || {
      echo "FAIL [Smoke]: divergência de versão em ${name} (VERSION=$EXPECTED_VER, Info.plist=$ext_ver)" >&2
      exit 1
    }
  fi
}

check_auv3 "SayrAUv3"          "aumu" "s24t"
check_auv3 "SayrRetunerAUv3"   "aumi" "sret"
check_auv3 "SayrResonatorAUv3" "aufx" "sres"
check_auv3 "SayrTapeAUv3"      "aufx" "stpe"
check_auv3 "SayrBodyAUv3"      "aufx" "sbdy"
check_auv3 "SayrKinetixAUv3"   "aumi" "sknx"
check_auv3 "SayrOpticAUv3"     "aumu" "sopt"
check_auv3 "SayrOudRigAUv3"    "aufx" "soud"

for ext in sayrpack sayrproj scl musicxml; do
  grep -q "<string>${ext}</string>" "$APP_BUNDLE/Contents/Info.plist" || { echo "FAIL [Smoke]: DocumentType .${ext} ausente em Info.plist" >&2; exit 1; }
done

echo "PASS [Smoke]: Sayr Studio.app v${EXPECTED_VER:-ok} + 8 PlugIns AUv3 embutidos (s24t, sret, sres, stpe, sbdy, sknx, sopt, soud) + DocumentTypes validados com sucesso!"
