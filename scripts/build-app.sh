#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MACOS_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
ROOT_DIR="$(cd "$MACOS_DIR/.." && pwd)"

APP_NAME="Sayr Studio"
BUNDLE_ID="labs.sayraudio.studio.macos"
VERSION="$(tr -d '[:space:]' < "$MACOS_DIR/VERSION" 2>/dev/null || echo "35.0.0")"
BUILD_DIR="$MACOS_DIR/build"
APP_BUNDLE="$BUILD_DIR/$APP_NAME.app"
UNIVERSAL=0
if [[ "${1:-}" == "--universal" ]]; then
  UNIVERSAL=1
fi

mkdir -p "$BUILD_DIR"
SDK="$(xcrun --show-sdk-path)"
ARCH="$(uname -m)"
BIN_PATH="$BUILD_DIR/SayrStudio"

build_arch() {
  local target_arch="$1"
  local obj_out="$BUILD_DIR/SayrDSPKernel_${target_arch}.o"
  local bin_out="$BUILD_DIR/SayrStudio_${target_arch}"
  echo "==> Compilando SayrDSP Core C++20 (${target_arch}) + Accelerate vDSP..."
  clang++ -O3 -std=c++20 -c \
    -arch "${target_arch}" \
    -mmacosx-version-min=14.0 \
    -isysroot "$SDK" \
    "$MACOS_DIR/Sources/SayrDSPKernel/SayrDSPKernel.cpp" \
    -o "$obj_out"

  echo "==> Compilando Sayr Studio nativo (${target_arch}, swiftc Release + C++20 Bridge)..."
  # shellcheck disable=SC2046
  swiftc -O -parse-as-library \
    -target "${target_arch}-apple-macosx14.0" \
    -sdk "$SDK" \
    -import-objc-header "$MACOS_DIR/Sources/SayrDSPKernel/SayrDSPKernel.h" \
    -framework AppKit \
    -framework SwiftUI \
    -framework AVFoundation \
    -framework AudioToolbox \
    -framework CoreAudio \
    -framework CoreAudioKit \
    -framework CoreMIDI \
    -framework CoreBluetooth \
    -framework Network \
    -framework Accelerate \
    -framework Metal \
    -framework MetalKit \
    -lc++ \
    "$obj_out" \
    $(find "$MACOS_DIR/Sources/SayrStudio" -name '*.swift' | sort) \
    -o "$bin_out"
}

if [[ "$UNIVERSAL" -eq 1 ]]; then
  echo "==> Build Universal (arm64 + x86_64) v${VERSION}..."
  build_arch "arm64"
  build_arch "x86_64"
  lipo -create -output "$BIN_PATH" "$BUILD_DIR/SayrStudio_arm64" "$BUILD_DIR/SayrStudio_x86_64"
else
  build_arch "$ARCH"
  cp "$BUILD_DIR/SayrStudio_${ARCH}" "$BIN_PATH"
fi

if [[ ! -f "$BIN_PATH" ]]; then
  echo "Erro: binário SayrStudio não encontrado em $BIN_PATH"
  exit 1
fi

echo "==> Montando bundle nativo: $APP_BUNDLE"
rm -rf "$APP_BUNDLE"
mkdir -p "$APP_BUNDLE/Contents/MacOS"
mkdir -p "$APP_BUNDLE/Contents/Resources"

cp "$BIN_PATH" "$APP_BUNDLE/Contents/MacOS/SayrStudio"
chmod +x "$APP_BUNDLE/Contents/MacOS/SayrStudio"

ICON_SRC="$MACOS_DIR/Resources/AppIcon.icns"
if [[ -f "$ICON_SRC" ]]; then
  cp "$ICON_SRC" "$APP_BUNDLE/Contents/Resources/AppIcon.icns"
else
  echo "Aviso: AppIcon.icns não encontrado em $ICON_SRC" >&2
fi

SHADER_SRC="$MACOS_DIR/Sources/SayrStudio/Shaders/SayrShaders.metal"
if [[ -f "$SHADER_SRC" ]]; then
  cp "$SHADER_SRC" "$APP_BUNDLE/Contents/Resources/SayrShaders.metal"
  if xcrun --find metal >/dev/null 2>&1 && xcrun --find metallib >/dev/null 2>&1; then
    xcrun -sdk macosx metal -c "$SHADER_SRC" -o "$BUILD_DIR/SayrShaders.air" \
      && xcrun -sdk macosx metallib "$BUILD_DIR/SayrShaders.air" -o "$APP_BUNDLE/Contents/Resources/default.metallib" || true
  fi
fi

cat > "$APP_BUNDLE/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key>
  <string>$APP_NAME</string>
  <key>CFBundleDisplayName</key>
  <string>$APP_NAME</string>
  <key>CFBundleIdentifier</key>
  <string>$BUNDLE_ID</string>
  <key>CFBundleVersion</key>
  <string>$VERSION</string>
  <key>CFBundleShortVersionString</key>
  <string>$VERSION</string>
  <key>CFBundleExecutable</key>
  <string>SayrStudio</string>
  <key>CFBundlePackageType</key>
  <string>APPL</string>
  <key>CFBundleIconFile</key>
  <string>AppIcon</string>
  <key>LSMinimumSystemVersion</key>
  <string>14.0</string>
  <key>NSHighResolutionCapable</key>
  <true/>
  <key>NSMicrophoneUsageDescription</key>
  <string>O Sayr Studio usa o microfone para análise microtonal de entonação em tempo real no Melograph.</string>
  <key>NSBluetoothAlwaysUsageDescription</key>
  <string>O Sayr Studio usa Bluetooth Low Energy para conectar controladores e teclados BLE-MIDI sem fio.</string>
  <key>NSLocalNetworkUsageDescription</key>
  <string>O Sayr Studio usa a rede local (opcionalmente) para sincronização OSC UDP com DAWs e controladores.</string>
  <key>CFBundleURLTypes</key>
  <array>
    <dict>
      <key>CFBundleURLName</key>
      <string>Sayr Studio State &amp; Classroom Deep Links</string>
      <key>CFBundleURLSchemes</key>
      <array>
        <string>sayr</string>
        <string>sayrassign</string>
      </array>
    </dict>
  </array>
  <key>CFBundleDocumentTypes</key>
  <array>
    <dict>
      <key>CFBundleTypeExtensions</key>
      <array>
        <string>sayrpack</string>
      </array>
      <key>CFBundleTypeName</key>
      <string>Sayr Session Pack</string>
      <key>CFBundleTypeRole</key>
      <string>Editor</string>
    </dict>
    <dict>
      <key>CFBundleTypeExtensions</key>
      <array>
        <string>sayrproj</string>
      </array>
      <key>CFBundleTypeName</key>
      <string>Sayr Unified Project</string>
      <key>CFBundleTypeRole</key>
      <string>Editor</string>
    </dict>
    <dict>
      <key>CFBundleTypeExtensions</key>
      <array>
        <string>scl</string>
      </array>
      <key>CFBundleTypeName</key>
      <string>Scala Microtonal Scale</string>
      <key>CFBundleTypeRole</key>
      <string>Viewer</string>
    </dict>
    <dict>
      <key>CFBundleTypeExtensions</key>
      <array>
        <string>musicxml</string>
      </array>
      <key>CFBundleTypeName</key>
      <string>MusicXML 4.0 Microtonal Score</string>
      <key>CFBundleTypeRole</key>
      <string>Viewer</string>
    </dict>
  </array>
</dict>
</plist>
EOF

# Frente 6 + Fase 6: Embutir extensões AUv3 em Contents/PlugIns/ se já tiverem sido compiladas
if [[ -d "$BUILD_DIR/auv3/SayrAUv3.appex" || -d "$BUILD_DIR/auv3/SayrRetunerAUv3.appex" || -d "$BUILD_DIR/auv3/SayrResonatorAUv3.appex" ]]; then
  mkdir -p "$APP_BUNDLE/Contents/PlugIns"
  for appex in "$BUILD_DIR/auv3/SayrAUv3.appex" "$BUILD_DIR/auv3/SayrRetunerAUv3.appex" "$BUILD_DIR/auv3/SayrResonatorAUv3.appex"; do
    if [[ -d "$appex" ]]; then
      rm -rf "$APP_BUNDLE/Contents/PlugIns/$(basename "$appex")"
      cp -R "$appex" "$APP_BUNDLE/Contents/PlugIns/"
    fi
  done
fi

# Assinatura ad-hoc inside-out com entitlements (Microfone, BLE-MIDI, Rede Local OSC)
if command -v codesign >/dev/null 2>&1; then
  echo "==> Assinando bundle macOS (ad-hoc + entitlements)..."
  for embedded in "$APP_BUNDLE/Contents/PlugIns/SayrAUv3.appex" "$APP_BUNDLE/Contents/PlugIns/SayrRetunerAUv3.appex" "$APP_BUNDLE/Contents/PlugIns/SayrResonatorAUv3.appex"; do
    if [[ -d "$embedded" ]]; then
      codesign --force --sign - \
        --entitlements "$MACOS_DIR/Sources/SayrAUv3/SayrAUv3.entitlements" \
        "$embedded" >/dev/null 2>&1 || true
    fi
  done
  codesign --force --sign - \
    --entitlements "$MACOS_DIR/Sources/SayrStudio/SayrStudio.entitlements" \
    "$APP_BUNDLE" >/dev/null 2>&1 || true
fi

echo "✓ Bundle macOS nativo gerado com sucesso em:"
echo "  $APP_BUNDLE"
