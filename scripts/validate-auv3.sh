#!/usr/bin/env bash
set -euo pipefail

# Strict AUv3 Validation, Code Signing, Notarization & auval Pipeline (8 AUv3 Plugins)
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MACOS_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
BUILD_DIR="$MACOS_DIR/build/auv3"
APP_BUNDLE="$MACOS_DIR/build/Sayr Studio.app"
ENTITLEMENTS="$MACOS_DIR/Sources/SayrAUv3/SayrAUv3.entitlements"

SIGN_IDENTITY=""
NOTARY_PROFILE=""
RUN_AUVAL=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --sign)
      SIGN_IDENTITY="${2:-}"
      shift 2
      ;;
    --notarize-profile)
      NOTARY_PROFILE="${2:-}"
      shift 2
      ;;
    --auval)
      RUN_AUVAL=1
      shift
      ;;
    *)
      echo "Uso: $0 [--sign \"Developer ID Application: ...\"] [--notarize-profile PROFILE] [--auval]" >&2
      exit 1
      ;;
  esac
done

verify_bundle() {
  local bundle="$1"
  local bin_name="$2"
  local expected_type="$3"
  local expected_subtype="$4"
  local expected_mfg="$5"

  echo "==> [Validate AUv3] Inspecionando $(basename "$bundle") ($expected_type/$expected_subtype/$expected_mfg)..."
  [[ -d "$bundle" ]] || { echo "FAIL: bundle ausente: $bundle" >&2; exit 1; }
  [[ -f "$bundle/Contents/Info.plist" ]] || { echo "FAIL: Info.plist ausente em $bundle" >&2; exit 1; }
  [[ -f "$bundle/Contents/MacOS/$bin_name" ]] || { echo "FAIL: binário ausente: $bin_name" >&2; exit 1; }

  plutil -lint "$bundle/Contents/Info.plist" >/dev/null
  grep -q "<key>CFBundleExecutable</key>" "$bundle/Contents/Info.plist"
  grep -q "<string>${expected_type}</string>" "$bundle/Contents/Info.plist"
  grep -q "<string>${expected_subtype}</string>" "$bundle/Contents/Info.plist"
  grep -q "<string>${expected_mfg}</string>" "$bundle/Contents/Info.plist"
  grep -q "<key>sandboxSafe</key>" "$bundle/Contents/Info.plist"

  local arch_info
  arch_info="$(file "$bundle/Contents/MacOS/$bin_name")"
  echo "    Mach-O: $arch_info"
  echo "$arch_info" | grep -q "Mach-O 64-bit executable" || {
    echo "FAIL: binário .appex precisa ser Mach-O 64-bit executable (_NSExtensionMain), encontrado: $arch_info" >&2
    exit 1
  }

  if [[ -n "$SIGN_IDENTITY" ]]; then
    echo "    Assinando com Developer ID: $SIGN_IDENTITY (Hardened Runtime)..."
    codesign --force --options runtime --timestamp --entitlements "$ENTITLEMENTS" --sign "$SIGN_IDENTITY" "$bundle"
  fi

  codesign --verify --deep --strict "$bundle"
  echo "    ✓ Assinatura verificada (codesign --verify --deep --strict)"
}

verify_bundle "$BUILD_DIR/SayrAUv3.appex"          "SayrAUv3"          "aumu" "s24t" "Sayr"
verify_bundle "$BUILD_DIR/SayrRetunerAUv3.appex"   "SayrRetunerAUv3"   "aumi" "sret" "Sayr"
verify_bundle "$BUILD_DIR/SayrResonatorAUv3.appex" "SayrResonatorAUv3" "aufx" "sres" "Sayr"
verify_bundle "$BUILD_DIR/SayrTapeAUv3.appex"      "SayrTapeAUv3"      "aufx" "stpe" "Sayr"
verify_bundle "$BUILD_DIR/SayrBodyAUv3.appex"      "SayrBodyAUv3"      "aufx" "sbdy" "Sayr"
verify_bundle "$BUILD_DIR/SayrKinetixAUv3.appex"   "SayrKinetixAUv3"   "aumi" "sknx" "Sayr"
verify_bundle "$BUILD_DIR/SayrOpticAUv3.appex"     "SayrOpticAUv3"     "aumu" "sopt" "Sayr"
verify_bundle "$BUILD_DIR/SayrOudRigAUv3.appex"    "SayrOudRigAUv3"    "aufx" "soud" "Sayr"

if [[ -n "$NOTARY_PROFILE" ]]; then
  echo "==> [Notarize] Enviando pacote AUv3 (8 plugins) para Apple Notary Service (profile: $NOTARY_PROFILE)..."
  ZIP_PATH="$BUILD_DIR/SayrAUv3-Suite.zip"
  rm -f "$ZIP_PATH"
  ditto -c -k --keepParent "$BUILD_DIR" "$ZIP_PATH"
  xcrun notarytool submit "$ZIP_PATH" --keychain-profile "$NOTARY_PROFILE" --wait
  echo "✓ Notarização concluída."
fi

if [[ "$RUN_AUVAL" -eq 1 ]]; then
  echo "==> [auval] Registrando Sayr Studio.app e 8 extensões embutidas (LaunchServices + pluginkit)..."
  LSREGISTER="/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister"

  if [[ -d "$APP_BUNDLE" && -x "$LSREGISTER" ]]; then
    "$LSREGISTER" -f -R "$APP_BUNDLE" >/dev/null 2>&1 || true
  fi

  ALL_NAMES=(SayrAUv3 SayrRetunerAUv3 SayrResonatorAUv3 SayrTapeAUv3 SayrBodyAUv3 SayrKinetixAUv3 SayrOpticAUv3 SayrOudRigAUv3)
  ALL_IDS=(
    labs.sayraudio.studio.macos.auv3
    labs.sayraudio.studio.macos.retuner.auv3
    labs.sayraudio.studio.macos.resonator.auv3
    labs.sayraudio.studio.macos.tape.auv3
    labs.sayraudio.studio.macos.body.auv3
    labs.sayraudio.studio.macos.kinetix.auv3
    labs.sayraudio.studio.macos.optic.auv3
    labs.sayraudio.studio.macos.oudrig.auv3
  )

  PK_ALL=""
  for p in "${ALL_NAMES[@]}"; do
    target="$BUILD_DIR/${p}.appex"
    [[ -d "$APP_BUNDLE/Contents/PlugIns/${p}.appex" ]] && target="$APP_BUNDLE/Contents/PlugIns/${p}.appex"
    PK_ALL+="$(pluginkit -a "$target" 2>&1 || true)"
  done

  if echo "$PK_ALL" | grep -qi "Connection invalid"; then
    echo "WARN: pluginkit bloqueado por sandbox de subshell (Connection invalid)." >&2
    echo "      Execute 'bash scripts/validate-auv3.sh --auval' diretamente no Terminal.app." >&2
    exit 0
  fi

  for bid in "${ALL_IDS[@]}"; do
    pluginkit -e use -i "$bid" >/dev/null 2>&1 || true
  done
  killall -9 AudioComponentRegistrar >/dev/null 2>&1 || true
  sleep 1

  echo "==> [auval 1/8] Validando Sayr Studio Instrumento (aumu / s24t / Sayr)..."
  auval -v aumu s24t Sayr
  echo "==> [auval 2/8] Validando Sayr Microtonal Retuner (aumi / sret / Sayr)..."
  auval -v aumi sret Sayr
  echo "==> [auval 3/8] Validando Sayr Resonator (aufx / sres / Sayr)..."
  auval -v aufx sres Sayr
  echo "==> [auval 4/8] Validando Sayr Tape (aufx / stpe / Sayr)..."
  auval -v aufx stpe Sayr
  echo "==> [auval 5/8] Validando Sayr Body (aufx / sbdy / Sayr)..."
  auval -v aufx sbdy Sayr
  echo "==> [auval 6/8] Validando Sayr Kinetix (aumi / sknx / Sayr)..."
  auval -v aumi sknx Sayr
  echo "==> [auval 7/8] Validando Sayr Optic (aumu / sopt / Sayr)..."
  auval -v aumu sopt Sayr
  echo "==> [auval 8/8] Validando Sayr Oud Rig (aufx / soud / Sayr)..."
  auval -v aufx soud Sayr
  echo "✓ Apple auval validou todos os 8 plugins AUv3!"
fi

echo "✓ Pipeline de validação AUv3 (8 plugins · Mach-O Executable, Info.plist, Sandbox, Codesign) concluído com sucesso!"
