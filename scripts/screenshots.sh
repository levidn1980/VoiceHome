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

names=(1-remote 2-routines 3-rooms 4-settings)
for tab in 0 1 2 3; do
  xcrun simctl terminate "$DEVICE" "$BUNDLE_ID" 2>/dev/null || true
  xcrun simctl launch "$DEVICE" "$BUNDLE_ID" -startTab "$tab" -skipOnboarding YES
  sleep 5
  xcrun simctl io "$DEVICE" screenshot "$OUT/${names[$tab]}.png"
done

ls -la "$OUT"
