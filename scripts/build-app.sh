#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
swift build -c release
BIN_DIR="$(swift build -c release --show-bin-path)"
APP="build/TinyMe.app"
mkdir -p "$APP/Contents/MacOS"
cp "$BIN_DIR/TinyMe" "$APP/Contents/MacOS/TinyMe"
mkdir -p "$APP/Contents/Resources"
for RESOURCE in "$BIN_DIR"/*.bundle; do
    if [ -d "$RESOURCE" ]; then
        ditto "$RESOURCE" "$APP/Contents/Resources/$(basename "$RESOURCE")"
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
# Synced Documents folders can attach Finder metadata that codesign rejects.
# Clear extended attributes only from this generated app bundle.
# iCloud may reattach Finder metadata during a bundle copy. Retry cleanup/signing
# briefly, but always require a valid signature before reporting a usable build.
SIGNED=false
for ATTEMPT in 1 2 3; do
    xattr -cr "$APP"
    if codesign --force --sign - "$APP" && codesign --verify --deep --strict "$APP"; then
        SIGNED=true
        break
    fi
    sleep 0.25
done
if [ "$SIGNED" != true ]; then
    echo "Signing failed after metadata cleanup; the app is not ready to share." >&2
    exit 1
fi
echo "Built $APP — open it in Finder to meet TinyMe."
