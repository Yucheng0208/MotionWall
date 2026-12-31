#!/bin/bash
# Builds dist/MotionWall.app. Usage: Scripts/build-app.sh [--install | --universal]
# --universal builds for both Apple silicon and Intel, and needs the full Xcode.
set -euo pipefail
cd "$(dirname "$0")/.."

[[ "$(uname)" == Darwin ]] || { echo "This script must run on macOS." >&2; exit 1; }

BUILD=(swift build -c release)
[[ "${1:-}" != --universal ]] || BUILD+=(--arch arm64 --arch x86_64)
"${BUILD[@]}" --product MotionWall
BIN="$("${BUILD[@]}" --show-bin-path)/MotionWall"
APP="dist/MotionWall.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp Assets/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
cp "$BIN" "$APP/Contents/MacOS/MotionWall"
cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleIdentifier</key><string>app.motionwall.MotionWall</string>
    <key>CFBundleName</key><string>MotionWall</string>
    <key>CFBundleIconFile</key><string>AppIcon</string>
    <key>CFBundleExecutable</key><string>MotionWall</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>0.3.0</string>
    <key>CFBundleVersion</key><string>4</string>
    <key>CFBundleDevelopmentRegion</key><string>en</string>
    <key>CFBundleLocalizations</key><array><string>en</string><string>zh-Hant</string><string>zh-Hans</string><string>ja</string><string>ko</string><string>ms</string><string>id</string><string>vi</string><string>th</string></array>
    <key>LSMinimumSystemVersion</key><string>14.0</string>
    <key>NSHighResolutionCapable</key><true/>
    <key>NSAppTransportSecurity</key><dict><key>NSAllowsArbitraryLoadsInWebContent</key><true/></dict>
</dict>
</plist>
PLIST
plutil -lint "$APP/Contents/Info.plist"
codesign --force --sign - "$APP" # Ad-hoc: enough to run on the Mac that built it.
echo "Built $APP"

if [[ "${1:-}" == --install ]]; then
    # A copy that is still running would keep the old version in use.
    if pkill -x MotionWall; then
        for _ in {1..50}; do pgrep -x MotionWall >/dev/null || break; sleep 0.1; done
    fi
    rm -rf /Applications/MotionWall.app
    ditto "$APP" /Applications/MotionWall.app
    LOG="$HOME/Library/Logs/MotionWall.log"
    rm -f "$LOG"
    open /Applications/MotionWall.app
    for _ in {1..80}; do [[ -f "$LOG" ]] && break; sleep 0.1; done
    echo "--- MotionWall $(git rev-parse --short HEAD 2>/dev/null || true)"
    if [[ -f "$LOG" ]]; then
        cat "$LOG"
    else
        echo "MotionWall did not finish launching. Running: $(pgrep -x MotionWall || echo no)"
        CRASH="$(ls -t "$HOME"/Library/Logs/DiagnosticReports/MotionWall*.ips 2>/dev/null | head -1 || true)"
        [[ -z "$CRASH" ]] || { echo "$CRASH"; grep -E '"(type|signal|indicator|symbol)"' "$CRASH" | head -25; }
    fi
fi
