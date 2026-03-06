#!/bin/bash
# build.sh — Compiles PromptScout and wraps it in a .app bundle.
# Requires: Xcode Command Line Tools  →  xcode-select --install
set -e

APP_NAME="PromptScout"
ROOT="$(cd "$(dirname "$0")" && pwd)"
APP_BUNDLE="$ROOT/.build/$APP_NAME.app"
MACOS_DIR="$APP_BUNDLE/Contents/MacOS"

# ── 1. Check for Swift ────────────────────────────────────────────────────────
if ! command -v swift &>/dev/null; then
    echo ""
    echo "  Swift not found."
    echo ""
    echo "  Install Xcode Command Line Tools (free, ~300 MB):"
    echo "    xcode-select --install"
    echo ""
    echo "  Then re-run this script."
    exit 1
fi

echo "Swift: $(swift --version 2>&1 | head -1)"
echo ""

# ── 2. Compile ────────────────────────────────────────────────────────────────
echo "==> Compiling PromptScout (this takes ~60 s the first time)..."
cd "$ROOT"
swift build -c release 2>&1

BINARY="$ROOT/.build/release/$APP_NAME"
if [ ! -f "$BINARY" ]; then
    echo ""
    echo "Build failed — binary not found at: $BINARY"
    exit 1
fi

# ── 3. Assemble .app bundle ───────────────────────────────────────────────────
echo "==> Assembling .app bundle..."
rm -rf "$APP_BUNDLE"
mkdir -p "$MACOS_DIR"

cp "$BINARY" "$MACOS_DIR/$APP_NAME"
echo "APPL????" > "$APP_BUNDLE/Contents/PkgInfo"

# Embed Info.plist (LSUIElement hides the Dock icon — menu-bar-only app)
cat > "$APP_BUNDLE/Contents/Info.plist" << 'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>  <string>en</string>
    <key>CFBundleExecutable</key>         <string>PromptScout</string>
    <key>CFBundleIdentifier</key>         <string>com.promptscout.app</string>
    <key>CFBundleInfoDictionaryVersion</key> <string>6.0</string>
    <key>CFBundleName</key>               <string>PromptScout</string>
    <key>CFBundlePackageType</key>        <string>APPL</string>
    <key>CFBundleShortVersionString</key> <string>1.0</string>
    <key>CFBundleVersion</key>            <string>1</string>
    <key>LSMinimumSystemVersion</key>     <string>13.0</string>
    <key>LSUIElement</key>                <true/>
    <key>NSHumanReadableCopyright</key>   <string>Copyright © 2025. All rights reserved.</string>
</dict>
</plist>
PLIST

# ── 4. Ad-hoc code-sign (required for macOS to launch the bundle) ─────────────
echo "==> Signing (ad-hoc)..."
codesign --force --deep --sign - "$APP_BUNDLE"

# ── 5. Launch ─────────────────────────────────────────────────────────────────
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  Build succeeded!  →  $APP_BUNDLE"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "  Launching app..."
echo "  Look for the magnifying-glass (🔍) icon in your menu bar."
echo ""

open "$APP_BUNDLE"
