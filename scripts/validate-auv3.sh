#!/usr/bin/env bash
set -euo pipefail

# Frente 3: Strict AUv3 Validation, Code Signing, Notarization & auval Pipeline
# Usage:
#   bash scripts/validate-auv3.sh
#   bash scripts/validate-auv3.sh --sign "Developer ID Application: Your Name (TEAMID)"
#   bash scripts/validate-auv3.sh --sign "Developer ID Application: ..." --notarize-profile "sayr-notary"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MACOS_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
BUILD_DIR="$MACOS_DIR/build/auv3"
INST_APPEX="$BUILD_DIR/SayrAUv3.appex"
RETUNER_APPEX="$BUILD_DIR/SayrRetunerAUv3.appex"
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
  grep -q "<string>${expected_type}</string>" "$bundle/Contents/Info.plist"
  grep -q "<string>${expected_subtype}</string>" "$bundle/Contents/Info.plist"
  grep -q "<string>${expected_mfg}</string>" "$bundle/Contents/Info.plist"
  grep -q "<key>sandboxSafe</key>" "$bundle/Contents/Info.plist"

  local arch_info
  arch_info="$(file "$bundle/Contents/MacOS/$bin_name")"
  echo "    Mach-O: $arch_info"
  echo "$arch_info" | grep -q "Mach-O 64-bit"

  if [[ -n "$SIGN_IDENTITY" ]]; then
    echo "    Assinando com Developer ID: $SIGN_IDENTITY (Hardened Runtime)..."
    codesign --force --options runtime --timestamp --entitlements "$ENTITLEMENTS" --sign "$SIGN_IDENTITY" "$bundle"
  fi

  codesign --verify --deep --strict "$bundle"
  echo "    ✓ Assinatura verificada (codesign --verify --deep --strict)"
}

verify_bundle "$INST_APPEX" "SayrAUv3" "aumu" "s24t" "Sayr"
verify_bundle "$RETUNER_APPEX" "SayrRetunerAUv3" "aumi" "sret" "Sayr"

if [[ -n "$NOTARY_PROFILE" ]]; then
  echo "==> [Notarize] Enviando pacote AUv3 para Apple Notary Service (profile: $NOTARY_PROFILE)..."
  ZIP_PATH="$BUILD_DIR/SayrAUv3-Suite.zip"
  rm -f "$ZIP_PATH"
  ditto -c -k --keepParent "$BUILD_DIR" "$ZIP_PATH"
  xcrun notarytool submit "$ZIP_PATH" --keychain-profile "$NOTARY_PROFILE" --wait
  echo "✓ Notarização concluída."
fi

if [[ "$RUN_AUVAL" -eq 1 ]]; then
  echo "==> [auval] Registrando extensões via pluginkit e validando com Apple auval..."
  PK_OUT1="$(pluginkit -a "$INST_APPEX" 2>&1 || true)"
  PK_OUT2="$(pluginkit -a "$RETUNER_APPEX" 2>&1 || true)"
  if echo "$PK_OUT1$PK_OUT2" | grep -qi "Connection invalid"; then
    echo "WARN: pluginkit bloqueado por sandbox de subshell (Connection invalid)." >&2
    echo "      Execute 'bash scripts/validate-auv3.sh --auval' diretamente no Terminal.app para registrar e rodar o Apple auval." >&2
    exit 0
  fi
  auval -v aumu s24t Sayr
  auval -v aumi sret Sayr
  echo "✓ Apple auval validou ambos os plugins (aumu/s24t/Sayr e aumi/sret/Sayr)!"
fi

echo "✓ Pipeline de validação AUv3 (Mach-O, Info.plist, Sandbox, Codesign) concluído com sucesso!"
