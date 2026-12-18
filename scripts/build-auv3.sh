#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MACOS_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
BUILD_DIR="$MACOS_DIR/build/auv3"
APPEX_DIR="$BUILD_DIR/SayrAUv3.appex"

mkdir -p "$APPEX_DIR/Contents/MacOS"
SDK="$(xcrun --show-sdk-path)"
ARCH="$(uname -m)"

echo "==> [AUv3] Compilando SayrDSPKernel C++20..."
clang++ -O3 -std=c++20 -c \
  -arch "$ARCH" \
  -mmacosx-version-min=14.0 \
  -isysroot "$SDK" \
  "$MACOS_DIR/Sources/SayrDSPKernel/SayrDSPKernel.cpp" \
  -o "$BUILD_DIR/SayrDSPKernel.o"

echo "==> [AUv3] Compilando módulo Swift SayrAUv3AudioUnit + SayrAUv3ViewController..."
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

echo "✓ Extensão AUv3 gerada em: $APPEX_DIR"
echo "  Para registrar no macOS após assinatura Developer ID:"
echo "  pluginkit -a \"$APPEX_DIR\" && auval -v aumu s24t Sayr"
