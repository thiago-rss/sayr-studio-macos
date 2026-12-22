#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MACOS_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
BUILD_DIR="$MACOS_DIR/build/auv3"
APP_BUNDLE="$MACOS_DIR/build/Sayr Studio.app"
APPEX_DIR="$BUILD_DIR/SayrAUv3.appex"
RETUNER_APPEX_DIR="$BUILD_DIR/SayrRetunerAUv3.appex"
RESONATOR_APPEX_DIR="$BUILD_DIR/SayrResonatorAUv3.appex"
TAPE_APPEX_DIR="$BUILD_DIR/SayrTapeAUv3.appex"
BODY_APPEX_DIR="$BUILD_DIR/SayrBodyAUv3.appex"
KINETIX_APPEX_DIR="$BUILD_DIR/SayrKinetixAUv3.appex"
OPTIC_APPEX_DIR="$BUILD_DIR/SayrOpticAUv3.appex"
OUDRIG_APPEX_DIR="$BUILD_DIR/SayrOudRigAUv3.appex"
VERSION="$(tr -d '[:space:]' < "$MACOS_DIR/VERSION" 2>/dev/null || echo "46.0.0")"

UNIVERSAL=0
if [[ "${1:-}" == "--universal" ]]; then
  UNIVERSAL=1
fi

mkdir -p \
  "$APPEX_DIR/Contents/MacOS" \
  "$RETUNER_APPEX_DIR/Contents/MacOS" \
  "$RESONATOR_APPEX_DIR/Contents/MacOS" \
  "$TAPE_APPEX_DIR/Contents/MacOS" \
  "$BODY_APPEX_DIR/Contents/MacOS" \
  "$KINETIX_APPEX_DIR/Contents/MacOS" \
  "$OPTIC_APPEX_DIR/Contents/MacOS" \
  "$OUDRIG_APPEX_DIR/Contents/MacOS"

SDK="$(xcrun --show-sdk-path)"
ARCH="$(uname -m)"

build_kernels_arch() {
  local target_arch="$1"
  echo "==> [Core C++20] Compilando SayrDSPKernel + SayrDreamDSPKernel + SayrOudRigKernel (${target_arch})..."
  clang++ -O3 -std=c++20 -c \
    -arch "$target_arch" \
    -mmacosx-version-min=14.0 \
    -isysroot "$SDK" \
    "$MACOS_DIR/Sources/SayrDSPKernel/SayrDSPKernel.cpp" \
    -o "$BUILD_DIR/SayrDSPKernel_${target_arch}.o"

  clang++ -O3 -std=c++20 -c \
    -arch "$target_arch" \
    -mmacosx-version-min=14.0 \
    -isysroot "$SDK" \
    "$MACOS_DIR/Sources/SayrDSPKernel/SayrDreamDSPKernel.cpp" \
    -o "$BUILD_DIR/SayrDreamDSPKernel_${target_arch}.o"

  clang++ -O3 -std=c++20 -c \
    -arch "$target_arch" \
    -mmacosx-version-min=14.0 \
    -isysroot "$SDK" \
    "$MACOS_DIR/Sources/SayrDSPKernel/SayrOudRigKernel.cpp" \
    -o "$BUILD_DIR/SayrOudRigKernel_${target_arch}.o"
}

build_instrument_arch() {
  local target_arch="$1"
  local obj_out="$BUILD_DIR/SayrDSPKernel_${target_arch}.o"
  local bin_out="$BUILD_DIR/SayrAUv3_${target_arch}"
  echo "==> [AUv3 1/8] Compilando SayrAUv3 (${target_arch}, aumu/s24t/Sayr)..."
  swiftc -O -parse-as-library -application-extension \
    -module-name SayrAUv3 \
    -target "${target_arch}-apple-macosx14.0" \
    -sdk "$SDK" \
    -import-objc-header "$MACOS_DIR/Sources/SayrDSPKernel/SayrDSPKernel.h" \
    -Xlinker -e -Xlinker _NSExtensionMain \
    -framework Foundation \
    -framework AudioToolbox \
    -framework AVFoundation \
    -framework Accelerate \
    -framework CoreAudioKit \
    -framework SwiftUI \
    -framework AppKit \
    -lc++ \
    "$obj_out" \
    "$MACOS_DIR/Sources/SayrAUv3Shared/SayrSharedVaultTuningWatcher.swift" \
    "$MACOS_DIR/Sources/SayrAUv3Shared/SayrStudioVisualKit.swift" \
    "$MACOS_DIR/Sources/SayrAUv3Shared/SayrAudioControlKit.swift" \
    "$MACOS_DIR/Sources/SayrAUv3/SayrAUv3AudioUnit.swift" \
    "$MACOS_DIR/Sources/SayrAUv3/SayrAUv3ViewController.swift" \
    -o "$bin_out"
}

build_retuner_arch() {
  local target_arch="$1"
  local bin_out="$BUILD_DIR/SayrRetunerAUv3_${target_arch}"
  echo "==> [AUv3 2/8] Compilando SayrRetunerAUv3 (${target_arch}, aumi/sret/Sayr)..."
  swiftc -O -parse-as-library -application-extension \
    -module-name SayrRetunerAUv3 \
    -target "${target_arch}-apple-macosx14.0" \
    -sdk "$SDK" \
    -Xlinker -e -Xlinker _NSExtensionMain \
    -framework Foundation \
    -framework AudioToolbox \
    -framework AVFoundation \
    -framework CoreAudioKit \
    -framework SwiftUI \
    -framework AppKit \
    "$MACOS_DIR/Sources/SayrAUv3Shared/SayrSharedVaultTuningWatcher.swift" \
    "$MACOS_DIR/Sources/SayrAUv3Shared/SayrStudioVisualKit.swift" \
    "$MACOS_DIR/Sources/SayrAUv3Shared/SayrAudioControlKit.swift" \
    "$MACOS_DIR/Sources/SayrRetunerAUv3/SayrRetunerAudioUnit.swift" \
    "$MACOS_DIR/Sources/SayrRetunerAUv3/SayrRetunerViewController.swift" \
    -o "$bin_out"
}

build_resonator_arch() {
  local target_arch="$1"
  local obj_out="$BUILD_DIR/SayrDSPKernel_${target_arch}.o"
  local bin_out="$BUILD_DIR/SayrResonatorAUv3_${target_arch}"
  echo "==> [AUv3 3/8] Compilando SayrResonatorAUv3 (${target_arch}, aufx/sres/Sayr)..."
  swiftc -O -parse-as-library -application-extension \
    -module-name SayrResonatorAUv3 \
    -target "${target_arch}-apple-macosx14.0" \
    -sdk "$SDK" \
    -import-objc-header "$MACOS_DIR/Sources/SayrDSPKernel/SayrDSPKernel.h" \
    -Xlinker -e -Xlinker _NSExtensionMain \
    -framework Foundation \
    -framework AudioToolbox \
    -framework AVFoundation \
    -framework Accelerate \
    -framework CoreAudioKit \
    -framework SwiftUI \
    -framework AppKit \
    -lc++ \
    "$obj_out" \
    "$MACOS_DIR/Sources/SayrAUv3Shared/SayrSharedVaultTuningWatcher.swift" \
    "$MACOS_DIR/Sources/SayrAUv3Shared/SayrStudioVisualKit.swift" \
    "$MACOS_DIR/Sources/SayrAUv3Shared/SayrAudioControlKit.swift" \
    "$MACOS_DIR/Sources/SayrResonatorAUv3/SayrResonatorAudioUnit.swift" \
    "$MACOS_DIR/Sources/SayrResonatorAUv3/SayrResonatorViewController.swift" \
    -o "$bin_out"
}

build_dream_plugin_arch() {
  local idx="$1"
  local mod_name="$2"
  local code_desc="$3"
  local target_arch="$4"
  local au_swift="$5"
  local vc_swift="$6"
  local obj_out="$BUILD_DIR/SayrDreamDSPKernel_${target_arch}.o"
  local bin_out="$BUILD_DIR/${mod_name}_${target_arch}"
  echo "==> [AUv3 ${idx}/8] Compilando ${mod_name} (${target_arch}, ${code_desc})..."
  swiftc -O -parse-as-library -application-extension \
    -module-name "$mod_name" \
    -target "${target_arch}-apple-macosx14.0" \
    -sdk "$SDK" \
    -import-objc-header "$MACOS_DIR/Sources/SayrDSPKernel/SayrDreamDSPKernel.h" \
    -Xlinker -e -Xlinker _NSExtensionMain \
    -framework Foundation \
    -framework AudioToolbox \
    -framework AVFoundation \
    -framework CoreAudioKit \
    -framework SwiftUI \
    -framework AppKit \
    -lc++ \
    "$obj_out" \
    "$MACOS_DIR/Sources/SayrAUv3Shared/SayrSharedVaultTuningWatcher.swift" \
    "$MACOS_DIR/Sources/SayrAUv3Shared/SayrStudioVisualKit.swift" \
    "$MACOS_DIR/Sources/SayrAUv3Shared/SayrAudioControlKit.swift" \
    "$MACOS_DIR/Sources/SayrDreamSuite/DreamObservatoryVisualKit.swift" \
    "$au_swift" \
    "$vc_swift" \
    -o "$bin_out"
}

build_oudrig_arch() {
  local target_arch="$1"
  local obj_out="$BUILD_DIR/SayrOudRigKernel_${target_arch}.o"
  local bin_out="$BUILD_DIR/SayrOudRigAUv3_${target_arch}"
  echo "==> [AUv3 8/8] Compilando SayrOudRigAUv3 (${target_arch}, aufx/soud/Sayr)..."
  swiftc -O -parse-as-library -application-extension \
    -module-name SayrOudRigAUv3 \
    -target "${target_arch}-apple-macosx14.0" \
    -sdk "$SDK" \
    -import-objc-header "$MACOS_DIR/Sources/SayrDSPKernel/SayrOudRigKernel.h" \
    -Xlinker -e -Xlinker _NSExtensionMain \
    -framework Foundation \
    -framework AudioToolbox \
    -framework AVFoundation \
    -framework CoreAudioKit \
    -framework SwiftUI \
    -framework AppKit \
    -lc++ \
    "$obj_out" \
    "$MACOS_DIR/Sources/SayrAUv3Shared/SayrSharedVaultTuningWatcher.swift" \
    "$MACOS_DIR/Sources/SayrAUv3Shared/SayrStudioVisualKit.swift" \
    "$MACOS_DIR/Sources/SayrAUv3Shared/SayrAudioControlKit.swift" \
    "$MACOS_DIR/Sources/SayrOudRigAUv3/SayrOudRigAudioUnit.swift" \
    "$MACOS_DIR/Sources/SayrOudRigAUv3/SayrOudRigViewController.swift" \
    -o "$bin_out"
}

build_all_for_arch() {
  local a="$1"
  build_kernels_arch "$a"
  build_instrument_arch "$a"
  build_retuner_arch "$a"
  build_resonator_arch "$a"
  build_dream_plugin_arch "4" "SayrTapeAUv3" "aufx/stpe/Sayr" "$a" \
    "$MACOS_DIR/Sources/SayrTapeAUv3/SayrTapeAudioUnit.swift" \
    "$MACOS_DIR/Sources/SayrTapeAUv3/SayrTapeViewController.swift"
  build_dream_plugin_arch "5" "SayrBodyAUv3" "aufx/sbdy/Sayr" "$a" \
    "$MACOS_DIR/Sources/SayrBodyAUv3/SayrBodyAudioUnit.swift" \
    "$MACOS_DIR/Sources/SayrBodyAUv3/SayrBodyViewController.swift"
  build_dream_plugin_arch "6" "SayrKinetixAUv3" "aumi/sknx/Sayr" "$a" \
    "$MACOS_DIR/Sources/SayrKinetixAUv3/SayrKinetixAudioUnit.swift" \
    "$MACOS_DIR/Sources/SayrKinetixAUv3/SayrKinetixViewController.swift"
  build_dream_plugin_arch "7" "SayrOpticAUv3" "aumu/sopt/Sayr" "$a" \
    "$MACOS_DIR/Sources/SayrOpticAUv3/SayrOpticAudioUnit.swift" \
    "$MACOS_DIR/Sources/SayrOpticAUv3/SayrOpticViewController.swift"
  build_oudrig_arch "$a"
}

ALL_PLUGINS=(
  SayrAUv3
  SayrRetunerAUv3
  SayrResonatorAUv3
  SayrTapeAUv3
  SayrBodyAUv3
  SayrKinetixAUv3
  SayrOpticAUv3
  SayrOudRigAUv3
)

if [[ "$UNIVERSAL" -eq 1 ]]; then
  echo "==> Build AUv3 Universal (arm64 + x86_64) v${VERSION}..."
  build_all_for_arch "arm64"
  build_all_for_arch "x86_64"
  for p in "${ALL_PLUGINS[@]}"; do
    lipo -create -output "$BUILD_DIR/${p}.appex/Contents/MacOS/${p}" "$BUILD_DIR/${p}_arm64" "$BUILD_DIR/${p}_x86_64"
  done
else
  build_all_for_arch "$ARCH"
  for p in "${ALL_PLUGINS[@]}"; do
    cp "$BUILD_DIR/${p}_${ARCH}" "$BUILD_DIR/${p}.appex/Contents/MacOS/${p}"
  done
fi

for p in "${ALL_PLUGINS[@]}"; do
  chmod +x "$BUILD_DIR/${p}.appex/Contents/MacOS/${p}"
  mkdir -p "$BUILD_DIR/${p}.appex/Contents/Resources"
  for asset in tape-icon.png kinetix-icon.png body-icon.png optic-icon.png dream-suite-emblem.png production-hub-emblem.png; do
    if [[ -f "$MACOS_DIR/Resources/VisualAssets/${asset}" ]]; then
      cp "$MACOS_DIR/Resources/VisualAssets/${asset}" "$BUILD_DIR/${p}.appex/Contents/Resources/${asset}"
    fi
  done
  cp "$MACOS_DIR/Sources/${p}/Info.plist" "$BUILD_DIR/${p}.appex/Contents/Info.plist"
  if [[ -x "/usr/libexec/PlistBuddy" ]]; then
    /usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString ${VERSION}" "$BUILD_DIR/${p}.appex/Contents/Info.plist"
    /usr/libexec/PlistBuddy -c "Set :CFBundleVersion ${VERSION}" "$BUILD_DIR/${p}.appex/Contents/Info.plist"
  fi
  codesign --force --sign - --entitlements "$MACOS_DIR/Sources/SayrAUv3/SayrAUv3.entitlements" "$BUILD_DIR/${p}.appex" >/dev/null 2>&1 || true
done

# Embutir as 8 extensões AUv3 em Sayr Studio.app/Contents/PlugIns/ e reassinar inside-out
if [[ -d "$APP_BUNDLE/Contents" ]]; then
  echo "==> Embutindo 8 extensões AUv3 em Sayr Studio.app/Contents/PlugIns/..."
  mkdir -p "$APP_BUNDLE/Contents/PlugIns"
  for p in "${ALL_PLUGINS[@]}"; do
    rm -rf "$APP_BUNDLE/Contents/PlugIns/${p}.appex"
    cp -R "$BUILD_DIR/${p}.appex" "$APP_BUNDLE/Contents/PlugIns/${p}.appex"
    if command -v codesign >/dev/null 2>&1; then
      codesign --force --sign - --entitlements "$MACOS_DIR/Sources/SayrAUv3/SayrAUv3.entitlements" "$APP_BUNDLE/Contents/PlugIns/${p}.appex" >/dev/null 2>&1 || true
    fi
  done
  if command -v codesign >/dev/null 2>&1; then
    codesign --force --sign - --entitlements "$MACOS_DIR/Sources/SayrStudio/SayrStudio.entitlements" "$APP_BUNDLE" >/dev/null 2>&1 || true
  fi
fi

echo "✓ 8 Extensões AUv3 v${VERSION} (Mach-O XPC executable + _NSExtensionMain) geradas e embutidas:"
echo "  1) Instrumento: $APPEX_DIR (aumu / s24t / Sayr)"
echo "  2) MIDI FX:     $RETUNER_APPEX_DIR (aumi / sret / Sayr)"
echo "  3) Audio FX:    $RESONATOR_APPEX_DIR (aufx / sres / Sayr)"
echo "  4) Audio FX:    $TAPE_APPEX_DIR (aufx / stpe / Sayr — Sayr Tape)"
echo "  5) Audio FX:    $BODY_APPEX_DIR (aufx / sbdy / Sayr — Sayr Body)"
echo "  6) MIDI FX:     $KINETIX_APPEX_DIR (aumi / sknx / Sayr — Sayr Kinetix)"
echo "  7) Instrumento: $OPTIC_APPEX_DIR (aumu / sopt / Sayr — Sayr Optic)"
echo "  8) Audio FX:    $OUDRIG_APPEX_DIR (aufx / soud / Sayr — Sayr Oud Rig)"
echo "  Para validar com auval:"
echo "  bash scripts/validate-auv3.sh --auval"
