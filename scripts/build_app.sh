#!/bin/bash
set -euo pipefail

# Default to CFBundleShortVersionString from Info.plist when no version argument is passed
if [ -n "${1:-}" ] && [[ "${1:-}" != --* ]]; then
    VERSION="$1"
    shift
else
    VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' Info.plist 2>/dev/null || echo '1.8.0')"
fi

SKIP_DMG=false
for arg in "$@"; do
    case "$arg" in
        --no-dmg) SKIP_DMG=true ;;
        *)
            echo "Unknown option: $arg" >&2
            exit 1
            ;;
    esac
done

echo "========================================"
echo "  Building WhispNotes v${VERSION} Release  "
echo "========================================"

# 1. Compile Swift executable in release mode
echo "==> Compiling Swift Release Binary..."
swift build -c release

BINARY_PATH=".build/release/swift-whispnotes"
if [ ! -f "$BINARY_PATH" ]; then
    echo "Error: Release binary not found at $BINARY_PATH"
    exit 1
fi

# 2. Setup Bundle Directory
APP_DIR="build/WhispNotes.app"
echo "==> Constructing $APP_DIR bundle..."
rm -rf "$APP_DIR"
mkdir -p "$APP_DIR/Contents/MacOS"
mkdir -p "$APP_DIR/Contents/Resources"

# 3. Copy Executable, Info.plist, and PkgInfo
cp "$BINARY_PATH" "$APP_DIR/Contents/MacOS/WhispNotes"
chmod +x "$APP_DIR/Contents/MacOS/WhispNotes"

cp Info.plist "$APP_DIR/Contents/Info.plist"
echo "APPL????" > "$APP_DIR/Contents/PkgInfo"

# 4. Generate AppIcon.icns from single 1024x1024 source PNG
ICON_SRC="assets/AppIcon-1024.png"
if [ -f "$ICON_SRC" ]; then
    echo "==> Generating AppIcon.icns from $ICON_SRC..."
    ICONSET_DIR="build/AppIcon.iconset"
    rm -rf "$ICONSET_DIR"
    mkdir -p "$ICONSET_DIR"

    sips -z 16 16     "$ICON_SRC" --out "$ICONSET_DIR/icon_16x16.png"      >/dev/null
    sips -z 32 32     "$ICON_SRC" --out "$ICONSET_DIR/icon_16x16@2x.png"   >/dev/null
    sips -z 32 32     "$ICON_SRC" --out "$ICONSET_DIR/icon_32x32.png"      >/dev/null
    sips -z 64 64     "$ICON_SRC" --out "$ICONSET_DIR/icon_32x32@2x.png"   >/dev/null
    sips -z 128 128   "$ICON_SRC" --out "$ICONSET_DIR/icon_128x128.png"    >/dev/null
    sips -z 256 256   "$ICON_SRC" --out "$ICONSET_DIR/icon_128x128@2x.png" >/dev/null
    sips -z 256 256   "$ICON_SRC" --out "$ICONSET_DIR/icon_256x256.png"    >/dev/null
    sips -z 512 512   "$ICON_SRC" --out "$ICONSET_DIR/icon_256x256@2x.png" >/dev/null
    sips -z 512 512   "$ICON_SRC" --out "$ICONSET_DIR/icon_512x512.png"    >/dev/null
    cp "$ICON_SRC"                      "$ICONSET_DIR/icon_512x512@2x.png"

    iconutil -c icns "$ICONSET_DIR" -o "$APP_DIR/Contents/Resources/AppIcon.icns"
    rm -rf "$ICONSET_DIR"
    echo "    - Generated AppIcon.icns"
else
    echo "Warning: Icon source $ICON_SRC not found; bundle will use default macOS icon."
fi

# 5. Code Sign Bundle
echo "==> Code signing WhispNotes.app..."
if [ -f "WhispNotes.entitlements" ]; then
    codesign --force --deep --options runtime --entitlements WhispNotes.entitlements -s - "$APP_DIR"
else
    codesign --force --deep -s - "$APP_DIR"
fi

echo "==> Verifying signature..."
codesign -v --verbose "$APP_DIR"

if [ "$SKIP_DMG" = true ]; then
    echo ""
    echo "========================================"
    echo "  App Bundle Completed (--no-dmg)       "
    echo "  App Bundle : $APP_DIR"
    echo "========================================"
    exit 0
fi

# 6. Build DMG Package
echo "==> Packaging DMG Installer..."
DMG_STAGE="build/dmg_stage"
DMG_OUTPUT="build/WhispNotes-${VERSION}.dmg"

rm -rf "$DMG_STAGE" "$DMG_OUTPUT"
mkdir -p "$DMG_STAGE"

cp -R "$APP_DIR" "$DMG_STAGE/"
ln -s /Applications "$DMG_STAGE/Applications"

hdiutil create -volname "WhispNotes" -srcfolder "$DMG_STAGE" -ov -format UDZO "$DMG_OUTPUT"
rm -rf "$DMG_STAGE"

echo ""
echo "========================================"
echo "  Build & Packaging Completed Successfully! "
echo "  App Bundle : $APP_DIR"
echo "  DMG Output : $DMG_OUTPUT"
echo "========================================"
