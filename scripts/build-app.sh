#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
swift build -c release
BIN_DIR="$(swift build -c release --show-bin-path)"
FINAL_APP="build/TinyMe.app"
# Assemble outside synced Documents: Finder metadata can race codesign there.
STAGING_ROOT="$(mktemp -d "${TMPDIR:-/tmp}/tinyme-build.XXXXXX")"
trap 'rm -rf "$STAGING_ROOT"' EXIT
APP="$STAGING_ROOT/TinyMe.app"
mkdir -p "$APP/Contents/MacOS"
cp "$BIN_DIR/TinyMe" "$APP/Contents/MacOS/TinyMe"
mkdir -p "$APP/Contents/Resources"
ICONSET="$STAGING_ROOT/TinyMe.iconset"
mkdir -p "$ICONSET"
for SIZE in 16 32 128 256 512; do
    sips -z "$SIZE" "$SIZE" Sources/TinyMe/StudioResources/tiny-icon.png --out "$ICONSET/icon_${SIZE}x${SIZE}.png" >/dev/null
    sips -z "$((SIZE * 2))" "$((SIZE * 2))" Sources/TinyMe/StudioResources/tiny-icon.png --out "$ICONSET/icon_${SIZE}x${SIZE}@2x.png" >/dev/null
done
iconutil --convert icns "$ICONSET" --output "$APP/Contents/Resources/TinyMe.icns"
for RESOURCE in "$BIN_DIR"/*.bundle; do
    if [ -d "$RESOURCE" ]; then
        ditto --norsrc --noextattr "$RESOURCE" "$APP/Contents/Resources/$(basename "$RESOURCE")"
    fi
done
cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleName</key><string>TinyMe</string>
<key>CFBundleIconFile</key><string>TinyMe</string>
<key>CFBundleIdentifier</key><string>local.tinyme.companion</string>
<key>CFBundleExecutable</key><string>TinyMe</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>0.1.0</string>
<key>CFBundleVersion</key><string>1</string>
<key>LSMinimumSystemVersion</key><string>13.0</string>
<key>LSUIElement</key><true/>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST
# Only generated build artifacts are cleaned; source and personal files are untouched.
xattr -cr "$APP"
codesign --force --sign - "$APP"
codesign --verify --deep --strict "$APP"
mkdir -p "$(dirname "$FINAL_APP")"
# Preserve a clean signed copy even when Finder later adds metadata to the synced app.
ARCHIVE="build/TinyMe-macOS.zip"
ditto -c -k --norsrc --noextattr --keepParent "$APP" "$STAGING_ROOT/TinyMe-macOS.zip"
ditto -x -k "$STAGING_ROOT/TinyMe-macOS.zip" "$STAGING_ROOT/check"
codesign --verify --deep --strict "$STAGING_ROOT/check/TinyMe.app"
python3 scripts/check-public-bundle.py "$STAGING_ROOT/TinyMe-macOS.zip"
ditto --norsrc --noextattr "$APP" "$FINAL_APP"
codesign --verify --deep "$FINAL_APP"
# Verify all published contents again without the sync provider's Finder attributes.
ditto --norsrc --noextattr "$FINAL_APP" "$STAGING_ROOT/published/TinyMe.app"
codesign --verify --deep --strict "$STAGING_ROOT/published/TinyMe.app"
python3 scripts/check-public-bundle.py "$FINAL_APP"
cp "$STAGING_ROOT/TinyMe-macOS.zip" "$ARCHIVE"
echo "Built $FINAL_APP and $ARCHIVE — open the app in Finder to meet TinyMe."
