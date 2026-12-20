#!/usr/bin/env bash
# Build Trickbook.app without Xcode. Usage: ./build.sh [debug|release]
set -euo pipefail
cd "$(dirname "$0")"

CONFIG="${1:-release}"
swift build -c "$CONFIG"
BIN_DIR="$(swift build -c "$CONFIG" --show-bin-path)"

APP="dist/Trickbook.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

cp "$BIN_DIR/Trickbook" "$APP/Contents/MacOS/Trickbook"
cp Support/Info.plist "$APP/Contents/Info.plist"

# SwiftPM resource bundles are not used at the app root (they cannot be
# code-signed there). Copy the SwiftMath fonts where the patched lookup
# expects them: Contents/Resources/mathFonts.bundle.
if [ -d "$BIN_DIR/SwiftMath_SwiftMath.bundle/mathFonts.bundle" ]; then
    cp -R "$BIN_DIR/SwiftMath_SwiftMath.bundle/mathFonts.bundle" "$APP/Contents/Resources/"
fi

# Plain seed copy for the app's primary content lookup.
cp -R Sources/TrickCore/Seed "$APP/Contents/Resources/Seed"

if [ -f Assets/AppIcon.icns ]; then
    cp Assets/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
    /usr/libexec/PlistBuddy -c "Add :CFBundleIconFile string AppIcon" "$APP/Contents/Info.plist" 2>/dev/null || \
        /usr/libexec/PlistBuddy -c "Set :CFBundleIconFile AppIcon" "$APP/Contents/Info.plist"
fi

codesign --force --deep --sign - "$APP" >/dev/null 2>&1 || codesign --force --sign - "$APP"
echo "Built $APP"
