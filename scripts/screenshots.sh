#!/usr/bin/env bash
# Boots the largest iPhone Simulator, opens each tab and saves a screenshot.
# Usage: scripts/screenshots.sh <path to .app> <output folder>
set -euo pipefail

APP="$1"
OUT="$2"
mkdir -p "$OUT"

BUNDLE_ID=$(/usr/libexec/PlistBuddy -c "Print CFBundleIdentifier" "$APP/Info.plist")

# Prefer a "Pro Max" iPhone (6.9"/6.7" screenshots are what App Store Connect asks for).
DEVICE=$(xcrun simctl list devices available | grep -E "iPhone [0-9]+ Pro Max" | tail -1 | sed -E 's/.*\(([0-9A-F-]{36})\).*/\1/')
if [ -z "$DEVICE" ]; then
  DEVICE=$(xcrun simctl list devices available | grep -E "iPhone" | tail -1 | sed -E 's/.*\(([0-9A-F-]{36})\).*/\1/')
fi
echo "Using simulator $DEVICE"

xcrun simctl boot "$DEVICE" || true
xcrun simctl bootstatus "$DEVICE" -b
xcrun simctl status_bar "$DEVICE" override --time "9:41" --batteryState charged --batteryLevel 100 --wifiBars 3 --cellularBars 4 || true
xcrun simctl install "$DEVICE" "$APP"

# First launch shows the welcome guide.
xcrun simctl launch "$DEVICE" "$BUNDLE_ID"
sleep 5
xcrun simctl io "$DEVICE" screenshot "$OUT/0-welcome.png"

shot() { # shot <file name> <launch arguments...>
  local name="$1"; shift
  xcrun simctl terminate "$DEVICE" "$BUNDLE_ID" 2>/dev/null || true
  xcrun simctl launch "$DEVICE" "$BUNDLE_ID" -skipOnboarding YES "$@"
  sleep 5
  xcrun simctl io "$DEVICE" screenshot "$OUT/$name.png"
}

shot 1-remote   -startTab 0
shot 2-routines -startTab 1
shot 3-rooms    -startTab 2
shot 4-settings -startTab 3
shot 5-running  -startTab 1 -screenshotScene running
shot 6-editor   -startTab 1 -screenshotScene editor
shot 7-voicelab -startTab 3 -screenshotScene voicelab
# Family mode stays on after this launch, so it must be the last one.
shot 8-family   -screenshotScene family

ls -la "$OUT"
