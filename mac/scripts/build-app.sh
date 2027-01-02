#!/bin/bash
# Build the macOS GenP-Auto.app bundle and a DMG installer.
# The app bundles the release UI, the genp-engine binary and the Mac profiles,
# so it opens by double-click without GENP_ENGINE / GENP_APPS_ROOT env vars.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
DIST="$ROOT/mac/dist"
APP="$DIST/GenP-Auto.app"
CONF="$ROOT/ui/src-tauri/tauri.conf.json"
VERSION_LINE="$(grep -m1 '"version"' "$CONF" | sed -E 's/.*"version"[[:space:]]*:[[:space:]]*"([^"]+)".*/\1/')"
SHORT="${VERSION_LINE%%+*}"
BUILD="${VERSION_LINE#*+}"
if [ "$BUILD" = "$VERSION_LINE" ]; then BUILD="$SHORT"; fi

echo "==> Building release engine and UI ($SHORT+$BUILD)"
cargo build --release --manifest-path "$ROOT/mac/rust/Cargo.toml" -p genp-cli
cargo build --release --manifest-path "$ROOT/ui/src-tauri/Cargo.toml"

ENGINE="$ROOT/mac/rust/target/release/genp-engine"
UI="$ROOT/ui/src-tauri/target/release/genp-auto-ui"
test -x "$ENGINE"
test -x "$UI"

echo "==> Staging $APP"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources/engine" "$APP/Contents/Resources/profiles/macos"
cp "$UI" "$APP/Contents/MacOS/genp-auto-ui"
cp "$ENGINE" "$APP/Contents/Resources/engine/genp-engine"
cp "$ROOT"/mac/profiles/macos/*.ini "$APP/Contents/Resources/profiles/macos/"
printf 'APPL????' > "$APP/Contents/PkgInfo"

# App icon from the existing 256x256 PNG.
ICONSET="$DIST/icon.iconset"
rm -rf "$ICONSET"
mkdir -p "$ICONSET"
SRC="$ROOT/ui/src-tauri/icons/icon.png"
make_icon() {
  local size="$1" name="$2"
  sips -z "$size" "$size" "$SRC" --out "$ICONSET/$name" >/dev/null
}
make_icon 16 icon_16x16.png
make_icon 32 icon_16x16@2x.png
make_icon 32 icon_32x32.png
make_icon 64 icon_32x32@2x.png
make_icon 128 icon_128x128.png
make_icon 256 icon_128x128@2x.png
make_icon 256 icon_256x256.png
make_icon 512 icon_256x256@2x.png
make_icon 512 icon_512x512.png
make_icon 1024 icon_512x512@2x.png
iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/icon.icns"
rm -rf "$ICONSET"

cat > "$APP/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleDevelopmentRegion</key><string>en</string>
  <key>CFBundleDisplayName</key><string>GenP-Auto</string>
  <key>CFBundleExecutable</key><string>genp-auto-ui</string>
  <key>CFBundleIconFile</key><string>icon.icns</string>
  <key>CFBundleIdentifier</key><string>com.leg1tfx.genpauto</string>
  <key>CFBundleInfoDictionaryVersion</key><string>6.0</string>
  <key>CFBundleName</key><string>GenP-Auto</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$SHORT</string>
  <key>CFBundleVersion</key><string>$BUILD</string>
  <key>LSMinimumSystemVersion</key><string>11.0</string>
  <key>NSHighResolutionCapable</key><true/>
</dict>
</plist>
EOF
plutil -lint "$APP/Contents/Info.plist" >/dev/null

echo "==> Ad-hoc signing"
codesign --force --deep --sign - --timestamp=none "$APP"
codesign --verify --deep --strict "$APP"

echo "==> Creating DMG"
STAGE="$DIST/dmg-stage"
rm -rf "$STAGE"
mkdir -p "$STAGE"
cp -R "$APP" "$STAGE/"
ln -s /Applications "$STAGE/Applications"
DMG="$DIST/GenP-Auto-$SHORT-macOS-$(uname -m).dmg"
rm -f "$DMG"
hdiutil create -volname "GenP-Auto" -srcfolder "$STAGE" -ov -format UDZO "$DMG" >/dev/null
rm -rf "$STAGE"

echo "==> Done"
echo "App: $APP"
echo "DMG: $DMG"
