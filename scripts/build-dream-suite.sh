#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MACOS_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
BUILD_DIR="$MACOS_DIR/build/dream-suite"
APP_BUNDLE="$MACOS_DIR/build/Sayr Dream Suite.app"
AUV3_DIR="$MACOS_DIR/build/auv3"
SDK="$(xcrun --sdk macosx --show-sdk-path)"
ARCH="$(uname -m)"
VERSION="$(cat "$MACOS_DIR/VERSION" 2>/dev/null || echo "49.0.0")"

mkdir -p "$BUILD_DIR"

echo "==> [Sayr Dream Suite] Compilando Observatório Modular macOS (${ARCH}, v${VERSION})..."
swiftc -O -parse-as-library \
  -module-name SayrDreamSuite \
  -target "${ARCH}-apple-macosx14.0" \
  -sdk "$SDK" \
  -framework Foundation \
  -framework SwiftUI \
  -framework AppKit \
  -framework AVFoundation \
  -framework AudioToolbox \
  -framework CoreAudioKit \
  "$MACOS_DIR/Sources/SayrAUv3Shared/SayrSharedVaultTuningWatcher.swift" \
  "$MACOS_DIR/Sources/SayrAUv3Shared/SayrStudioVisualKit.swift" \
  "$MACOS_DIR/Sources/SayrAUv3Shared/SayrAudioControlKit.swift" \
  "$MACOS_DIR/Sources/SayrDreamSuite/DreamObservatoryVisualKit.swift" \
  "$MACOS_DIR/Sources/SayrDreamSuite/DreamSuiteAUv3Host.swift" \
  "$MACOS_DIR/Sources/SayrDreamSuite/SayrDreamSuiteApp.swift" \
  -o "$BUILD_DIR/SayrDreamSuite"

DREAM_PLUGINS=(
  SayrTapeAUv3
  SayrBodyAUv3
  SayrKinetixAUv3
  SayrOpticAUv3
)

MISSING_AUV3=0
for p in "${DREAM_PLUGINS[@]}"; do
  if [ ! -d "$AUV3_DIR/${p}.appex" ]; then
    MISSING_AUV3=1
  fi
done
if [ "$MISSING_AUV3" -eq 1 ]; then
  echo "==> Compilando os AUv3s ausentes..."
  bash "$SCRIPT_DIR/build-auv3.sh"
fi

echo "==> Montando bundle: $APP_BUNDLE"
rm -rf "$APP_BUNDLE"
mkdir -p "$APP_BUNDLE/Contents/MacOS" "$APP_BUNDLE/Contents/PlugIns" "$APP_BUNDLE/Contents/Resources"
cp "$BUILD_DIR/SayrDreamSuite" "$APP_BUNDLE/Contents/MacOS/SayrDreamSuite"

# Embute ícone macOS Retina (.icns) e emblemas visuais oficiais dos 4 motores
if [ -f "$MACOS_DIR/Resources/DreamSuiteIcon.icns" ]; then
  cp "$MACOS_DIR/Resources/DreamSuiteIcon.icns" "$APP_BUNDLE/Contents/Resources/AppIcon.icns"
fi
for asset in dream-suite-emblem.png tape-icon.png kinetix-icon.png body-icon.png optic-icon.png; do
  if [ -f "$MACOS_DIR/Resources/VisualAssets/$asset" ]; then
    cp "$MACOS_DIR/Resources/VisualAssets/$asset" "$APP_BUNDLE/Contents/Resources/$asset"
  fi
done

cat << EOF > "$APP_BUNDLE/Contents/Info.plist"
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleDevelopmentRegion</key>
  <string>pt-BR</string>
  <key>CFBundleExecutable</key>
  <string>SayrDreamSuite</string>
  <key>CFBundleIconFile</key>
  <string>AppIcon</string>
  <key>CFBundleIdentifier</key>
  <string>labs.sayraudio.dream-suite</string>
  <key>CFBundleInfoDictionaryVersion</key>
  <string>6.0</string>
  <key>CFBundleName</key>
  <string>Sayr Dream Suite</string>
  <key>CFBundlePackageType</key>
  <string>APPL</string>
  <key>CFBundleShortVersionString</key>
  <string>${VERSION}</string>
  <key>CFBundleVersion</key>
  <string>${VERSION}</string>
  <key>LSMinimumSystemVersion</key>
  <string>14.0</string>
  <key>NSHighResolutionCapable</key>
  <true/>
</dict>
</plist>
EOF

echo "==> Embutindo e assinando inside-out os 4 plugins AUv3 da Dream Suite em Sayr Dream Suite.app/Contents/PlugIns/..."
for p in "${DREAM_PLUGINS[@]}"; do
  cp -R "$AUV3_DIR/${p}.appex" "$APP_BUNDLE/Contents/PlugIns/${p}.appex"
  codesign --force --sign - --entitlements "$MACOS_DIR/Sources/SayrAUv3/SayrAUv3.entitlements" "$APP_BUNDLE/Contents/PlugIns/${p}.appex" >/dev/null 2>&1 || true
done

codesign --force --sign - --entitlements "$MACOS_DIR/Sources/SayrStudio/SayrStudio.entitlements" "$APP_BUNDLE" >/dev/null 2>&1 || true
touch "$APP_BUNDLE"

echo "✓ Sayr Dream Suite.app v${VERSION} + 4 AUv3s Dream Suite + Ícone Retina gerado com sucesso:"
echo "  $APP_BUNDLE"
ls -1 "$APP_BUNDLE/Contents/PlugIns"
