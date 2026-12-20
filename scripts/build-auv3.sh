#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MACOS_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
BUILD_DIR="$MACOS_DIR/build/auv3"
APP_BUNDLE="$MACOS_DIR/build/Sayr Studio.app"
APPEX_DIR="$BUILD_DIR/SayrAUv3.appex"
RETUNER_APPEX_DIR="$BUILD_DIR/SayrRetunerAUv3.appex"
VERSION="$(tr -d '[:space:]' < "$MACOS_DIR/VERSION" 2>/dev/null || echo "40.0.0")"

UNIVERSAL=0
if [[ "${1:-}" == "--universal" ]]; then
  UNIVERSAL=1
fi

mkdir -p "$APPEX_DIR/Contents/MacOS" "$RETUNER_APPEX_DIR/Contents/MacOS"
SDK="$(xcrun --show-sdk-path)"
ARCH="$(uname -m)"

build_instrument_arch() {
  local target_arch="$1"
  local obj_out="$BUILD_DIR/SayrDSPKernel_${target_arch}.o"
  local bin_out="$BUILD_DIR/SayrAUv3_${target_arch}"
  echo "==> [AUv3 1/2] Compilando SayrDSPKernel C++20 (${target_arch})..."
  clang++ -O3 -std=c++20 -c \
    -arch "$target_arch" \
    -mmacosx-version-min=14.0 \
    -isysroot "$SDK" \
    "$MACOS_DIR/Sources/SayrDSPKernel/SayrDSPKernel.cpp" \
    -o "$obj_out"

  echo "==> [AUv3 1/2] Compilando executável XPC SayrAUv3 (${target_arch}, aumu/s24t/Sayr)..."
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
    "$MACOS_DIR/Sources/SayrAUv3/SayrAUv3AudioUnit.swift" \
    "$MACOS_DIR/Sources/SayrAUv3/SayrAUv3ViewController.swift" \
    -o "$bin_out"
}

build_retuner_arch() {
  local target_arch="$1"
  local bin_out="$BUILD_DIR/SayrRetunerAUv3_${target_arch}"
  echo "==> [AUv3 2/2] Compilando executável XPC SayrRetunerAUv3 (${target_arch}, aumi/sret/Sayr)..."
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
    "$MACOS_DIR/Sources/SayrRetunerAUv3/SayrRetunerAudioUnit.swift" \
    "$MACOS_DIR/Sources/SayrRetunerAUv3/SayrRetunerViewController.swift" \
    -o "$bin_out"
}

if [[ "$UNIVERSAL" -eq 1 ]]; then
  echo "==> Build AUv3 Universal (arm64 + x86_64) v${VERSION}..."
  build_instrument_arch "arm64"
  build_instrument_arch "x86_64"
  lipo -create -output "$APPEX_DIR/Contents/MacOS/SayrAUv3" "$BUILD_DIR/SayrAUv3_arm64" "$BUILD_DIR/SayrAUv3_x86_64"

  build_retuner_arch "arm64"
  build_retuner_arch "x86_64"
  lipo -create -output "$RETUNER_APPEX_DIR/Contents/MacOS/SayrRetunerAUv3" "$BUILD_DIR/SayrRetunerAUv3_arm64" "$BUILD_DIR/SayrRetunerAUv3_x86_64"
else
  build_instrument_arch "$ARCH"
  cp "$BUILD_DIR/SayrAUv3_${ARCH}" "$APPEX_DIR/Contents/MacOS/SayrAUv3"

  build_retuner_arch "$ARCH"
  cp "$BUILD_DIR/SayrRetunerAUv3_${ARCH}" "$RETUNER_APPEX_DIR/Contents/MacOS/SayrRetunerAUv3"
fi

chmod +x "$APPEX_DIR/Contents/MacOS/SayrAUv3" "$RETUNER_APPEX_DIR/Contents/MacOS/SayrRetunerAUv3"

cp "$MACOS_DIR/Sources/SayrAUv3/Info.plist" "$APPEX_DIR/Contents/Info.plist"
cp "$MACOS_DIR/Sources/SayrRetunerAUv3/Info.plist" "$RETUNER_APPEX_DIR/Contents/Info.plist"

if [[ -x "/usr/libexec/PlistBuddy" ]]; then
  /usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString ${VERSION}" "$APPEX_DIR/Contents/Info.plist"
  /usr/libexec/PlistBuddy -c "Set :CFBundleVersion ${VERSION}" "$APPEX_DIR/Contents/Info.plist"
  /usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString ${VERSION}" "$RETUNER_APPEX_DIR/Contents/Info.plist"
  /usr/libexec/PlistBuddy -c "Set :CFBundleVersion ${VERSION}" "$RETUNER_APPEX_DIR/Contents/Info.plist"
fi

codesign --force --sign - --entitlements "$MACOS_DIR/Sources/SayrAUv3/SayrAUv3.entitlements" "$APPEX_DIR" >/dev/null 2>&1 || true
codesign --force --sign - --entitlements "$MACOS_DIR/Sources/SayrAUv3/SayrAUv3.entitlements" "$RETUNER_APPEX_DIR" >/dev/null 2>&1 || true

# Embutir ambas extensões AUv3 em Sayr Studio.app/Contents/PlugIns/ e reassinar inside-out
if [[ -d "$APP_BUNDLE/Contents" ]]; then
  echo "==> Embutindo extensões AUv3 em Sayr Studio.app/Contents/PlugIns/..."
  mkdir -p "$APP_BUNDLE/Contents/PlugIns"
  rm -rf "$APP_BUNDLE/Contents/PlugIns/SayrAUv3.appex" "$APP_BUNDLE/Contents/PlugIns/SayrRetunerAUv3.appex"
  cp -R "$APPEX_DIR" "$APP_BUNDLE/Contents/PlugIns/SayrAUv3.appex"
  cp -R "$RETUNER_APPEX_DIR" "$APP_BUNDLE/Contents/PlugIns/SayrRetunerAUv3.appex"
  if command -v codesign >/dev/null 2>&1; then
    codesign --force --sign - --entitlements "$MACOS_DIR/Sources/SayrAUv3/SayrAUv3.entitlements" "$APP_BUNDLE/Contents/PlugIns/SayrAUv3.appex" >/dev/null 2>&1 || true
    codesign --force --sign - --entitlements "$MACOS_DIR/Sources/SayrAUv3/SayrAUv3.entitlements" "$APP_BUNDLE/Contents/PlugIns/SayrRetunerAUv3.appex" >/dev/null 2>&1 || true
    codesign --force --sign - --entitlements "$MACOS_DIR/Sources/SayrStudio/SayrStudio.entitlements" "$APP_BUNDLE" >/dev/null 2>&1 || true
  fi
fi

echo "✓ Extensões AUv3 v${VERSION} (Mach-O XPC executable + _NSExtensionMain) geradas e embutidas:"
echo "  1) Instrumento: $APPEX_DIR (aumu / s24t / Sayr)"
echo "  2) MIDI FX:     $RETUNER_APPEX_DIR (aumi / sret / Sayr)"
echo "  Para validar com auval:"
echo "  bash scripts/validate-auv3.sh --auval"
