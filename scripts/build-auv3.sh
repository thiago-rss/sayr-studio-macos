#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MACOS_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
BUILD_DIR="$MACOS_DIR/build/auv3"
APPEX_DIR="$BUILD_DIR/SayrAUv3.appex"
RETUNER_APPEX_DIR="$BUILD_DIR/SayrRetunerAUv3.appex"

mkdir -p "$APPEX_DIR/Contents/MacOS" "$RETUNER_APPEX_DIR/Contents/MacOS"
SDK="$(xcrun --show-sdk-path)"
ARCH="$(uname -m)"

echo "==> [AUv3 1/2] Compilando SayrDSPKernel C++20..."
clang++ -O3 -std=c++20 -c \
  -arch "$ARCH" \
  -mmacosx-version-min=14.0 \
  -isysroot "$SDK" \
  "$MACOS_DIR/Sources/SayrDSPKernel/SayrDSPKernel.cpp" \
  -o "$BUILD_DIR/SayrDSPKernel.o"

echo "==> [AUv3 1/2] Compilando módulo Swift SayrAUv3AudioUnit + SayrAUv3ViewController (aumu/s24t/Sayr)..."
swiftc -O -emit-library \
  -module-name SayrAUv3 \
  -target "${ARCH}-apple-macosx14.0" \
  -sdk "$SDK" \
  -import-objc-header "$MACOS_DIR/Sources/SayrDSPKernel/SayrDSPKernel.h" \
  -framework AudioToolbox \
  -framework AVFoundation \
  -framework Accelerate \
  -framework CoreAudioKit \
  -framework SwiftUI \
  -framework AppKit \
  -lc++ \
  "$BUILD_DIR/SayrDSPKernel.o" \
  "$MACOS_DIR/Sources/SayrAUv3/SayrAUv3AudioUnit.swift" \
  "$MACOS_DIR/Sources/SayrAUv3/SayrAUv3ViewController.swift" \
  -o "$APPEX_DIR/Contents/MacOS/SayrAUv3"

cp "$MACOS_DIR/Sources/SayrAUv3/Info.plist" "$APPEX_DIR/Contents/Info.plist"
codesign --force --sign - --entitlements "$MACOS_DIR/Sources/SayrAUv3/SayrAUv3.entitlements" "$APPEX_DIR" >/dev/null 2>&1 || true

echo "==> [AUv3 2/2] Compilando SayrRetunerAUv3 MIDI FX Retuner Microtonal (aumi/sret/Sayr)..."
swiftc -O -emit-library \
  -module-name SayrRetunerAUv3 \
  -target "${ARCH}-apple-macosx14.0" \
  -sdk "$SDK" \
  -framework AudioToolbox \
  -framework AVFoundation \
  -framework CoreAudioKit \
  -framework SwiftUI \
  -framework AppKit \
  "$MACOS_DIR/Sources/SayrRetunerAUv3/SayrRetunerAudioUnit.swift" \
  "$MACOS_DIR/Sources/SayrRetunerAUv3/SayrRetunerViewController.swift" \
  -o "$RETUNER_APPEX_DIR/Contents/MacOS/SayrRetunerAUv3"

cp "$MACOS_DIR/Sources/SayrRetunerAUv3/Info.plist" "$RETUNER_APPEX_DIR/Contents/Info.plist"
codesign --force --sign - --entitlements "$MACOS_DIR/Sources/SayrAUv3/SayrAUv3.entitlements" "$RETUNER_APPEX_DIR" >/dev/null 2>&1 || true

echo "✓ Extensões AUv3 geradas em:"
echo "  1) Instrumento: $APPEX_DIR (aumu / s24t / Sayr)"
echo "  2) MIDI FX:     $RETUNER_APPEX_DIR (aumi / sret / Sayr)"
echo "  Para validar com auval (após assinatura Developer ID):"
echo "  bash scripts/validate-auv3.sh"
