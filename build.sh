#!/bin/zsh
# Builds MeetingAlarm.app into ./build. Pass --install to copy it to ~/Applications.
# Set SIGN_IDENTITY to a "Developer ID Application: ..." identity to sign for distribution
# (defaults to ad-hoc signing, fine for running on this Mac).
set -euo pipefail
cd "$(dirname "$0")"

APP=build/MeetingAlarm.app
SIGN_IDENTITY="${SIGN_IDENTITY:--}"

swift build -c release
BIN="$(swift build -c release --show-bin-path)/MeetingAlarm"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/MeetingAlarm"
cp Resources/Info.plist "$APP/Contents/Info.plist"
cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"

if [[ "$SIGN_IDENTITY" == "-" ]]; then
  codesign --force --sign - "$APP"
else
  codesign --force --options runtime --timestamp --sign "$SIGN_IDENTITY" "$APP"
fi
echo "Built $APP"

if [[ "${1:-}" == "--install" ]]; then
  mkdir -p ~/Applications
  pkill -x MeetingAlarm 2>/dev/null || true
  rm -rf ~/Applications/MeetingAlarm.app
  cp -R "$APP" ~/Applications/
  echo "Installed to ~/Applications/MeetingAlarm.app"
  open ~/Applications/MeetingAlarm.app
fi
