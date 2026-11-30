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
ditto --norsrc --noextattr "$APP" "$FINAL_APP"
VERIFIED=false
for ATTEMPT in 1 2 3 4 5; do
    xattr -cr "$FINAL_APP"
    if codesign --verify --deep --strict "$FINAL_APP"; then
        VERIFIED=true
        break
    fi
    sleep 0.25
done
if [ "$VERIFIED" != true ]; then
    echo "App verification failed after publishing; the app is not ready to share." >&2
    exit 1
fi
echo "Built $FINAL_APP — open it in Finder to meet TinyMe."
