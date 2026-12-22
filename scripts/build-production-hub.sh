#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MACOS_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
BUILD_DIR="$MACOS_DIR/build/production-hub"
APP_BUNDLE="$MACOS_DIR/build/Sayr Production Hub.app"
AUV3_DIR="$MACOS_DIR/build/auv3"
SDK="$(xcrun --sdk macosx --show-sdk-path)"
ARCH="$(uname -m)"
VERSION="$(cat "$MACOS_DIR/VERSION" 2>/dev/null || echo "49.0.0")"

mkdir -p "$BUILD_DIR"

echo "==> [Sayr Production Hub] Compilando Integrador Microtonal & Rack Core (${ARCH}, v${VERSION})..."
swiftc -O -parse-as-library \
  -module-name SayrProductionHub \
  -target "${ARCH}-apple-macosx14.0" \
  -sdk "$SDK" \
  -framework Foundation \
  -framework SwiftUI \
  -framework AppKit \
  -framework AVFoundation \
  -framework AudioToolbox \
  -framework CoreAudioKit \
  -framework CoreMIDI \
  -framework UniformTypeIdentifiers \
  "$MACOS_DIR/Sources/SayrAUv3Shared/SayrSharedVaultTuningWatcher.swift" \
  "$MACOS_DIR/Sources/SayrAUv3Shared/SayrStudioVisualKit.swift" \
  "$MACOS_DIR/Sources/SayrAUv3Shared/SayrAudioControlKit.swift" \
  "$MACOS_DIR/Sources/SayrProductionHub/ProductionHubAudioMidiBridge.swift" \
  "$MACOS_DIR/Sources/SayrProductionHub/ProductionHubVaultAndDiagnostics.swift" \
  "$MACOS_DIR/Sources/SayrProductionHub/ProductionHubAUv3HostRack.swift" \
  "$MACOS_DIR/Sources/SayrProductionHub/SayrProductionHubApp.swift" \
  -o "$BUILD_DIR/SayrProductionHub"

# Embute os 4 Core Production AUv3s (a Dream Suite é distribuída separadamente em Sayr Dream Suite.app)
CORE_PLUGINS=(
  SayrAUv3
  SayrRetunerAUv3
  SayrResonatorAUv3
  SayrOudRigAUv3
)

MISSING_AUV3=0
for p in "${CORE_PLUGINS[@]}"; do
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
cp "$BUILD_DIR/SayrProductionHub" "$APP_BUNDLE/Contents/MacOS/SayrProductionHub"

# Embute ícone macOS Retina (.icns) e emblemas visuais oficiais
if [ -f "$MACOS_DIR/Resources/ProductionHubIcon.icns" ]; then
  cp "$MACOS_DIR/Resources/ProductionHubIcon.icns" "$APP_BUNDLE/Contents/Resources/AppIcon.icns"
fi
for asset in production-hub-emblem.png dream-suite-emblem.png; do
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
  <string>SayrProductionHub</string>
  <key>CFBundleIconFile</key>
  <string>AppIcon</string>
  <key>CFBundleIdentifier</key>
  <string>labs.sayraudio.production-hub</string>
  <key>CFBundleInfoDictionaryVersion</key>
  <string>6.0</string>
  <key>CFBundleName</key>
  <string>Sayr Production Hub</string>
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

echo "==> Embutindo e assinando inside-out os 4 plugins Core AUv3 em Sayr Production Hub.app/Contents/PlugIns/..."
for p in "${CORE_PLUGINS[@]}"; do
  cp -R "$AUV3_DIR/${p}.appex" "$APP_BUNDLE/Contents/PlugIns/${p}.appex"
  codesign --force --sign - --entitlements "$MACOS_DIR/Sources/SayrAUv3/SayrAUv3.entitlements" "$APP_BUNDLE/Contents/PlugIns/${p}.appex" >/dev/null 2>&1 || true
done

codesign --force --sign - --entitlements "$MACOS_DIR/Sources/SayrStudio/SayrStudio.entitlements" "$APP_BUNDLE" >/dev/null 2>&1 || true
touch "$APP_BUNDLE"

echo "✓ Sayr Production Hub.app v${VERSION} (Integrador Microtonal + 4 Core AUv3s + Ícone Retina) gerado com sucesso:"
echo "  $APP_BUNDLE"
ls -1 "$APP_BUNDLE/Contents/PlugIns"
