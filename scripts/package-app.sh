#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
CONFIGURATION="release"
APP_NAME="Yumouse"
VERSION="${1:-0.1.0}"
BUILD="${2:-1}"
APP_DIR="$ROOT_DIR/dist/${APP_NAME}_$VERSION.app"
EXECUTABLE="$ROOT_DIR/.build/$CONFIGURATION/YumouseApp"
HELPER="$ROOT_DIR/.build/$CONFIGURATION/YumouseHelper"

cd "$ROOT_DIR"
swift build -c "$CONFIGURATION"

rm -rf "$APP_DIR"
mkdir -p "$APP_DIR/Contents/MacOS" "$APP_DIR/Contents/Resources" "$APP_DIR/Contents/Helpers"
cp "$EXECUTABLE" "$APP_DIR/Contents/MacOS/$APP_NAME"
cp "$HELPER" "$APP_DIR/Contents/Helpers/YumouseHelper"

cat > "$APP_DIR/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleExecutable</key>
    <string>Yumouse</string>
    <key>CFBundleIdentifier</key>
    <string>com.yuxi.yumouse</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>Yumouse</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>$VERSION</string>
    <key>CFBundleVersion</key>
    <string>$BUILD</string>
    <key>LSMinimumSystemVersion</key>
    <string>26.0</string>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSPrincipalClass</key>
    <string>NSApplication</string>
</dict>
</plist>
PLIST

codesign --force --sign - "$APP_DIR/Contents/Helpers/YumouseHelper" >/dev/null
codesign --force --deep --sign - "$APP_DIR" >/dev/null
echo "$APP_DIR"
