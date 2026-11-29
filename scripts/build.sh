#!/bin/bash
# Builds "Clipboard History.app" into build/ with only the Xcode command-line tools (no Xcode project).
#   scripts/build.sh            build a universal app (Apple silicon + Intel)
#   scripts/build.sh --install  also copy it to /Applications and open it
# Signs ad-hoc by default. Set SIGN_IDENTITY to a certificate name in your keychain to keep the
# Accessibility permission across rebuilds (ad-hoc builds lose it each time).
set -euo pipefail
cd "$(dirname "$0")/.."

APP="build/Clipboard History.app"
rm -rf build && mkdir -p build "$APP/Contents/MacOS" "$APP/Contents/Resources"

for arch in arm64 x86_64; do
  swiftc -O -target "$arch-apple-macosx14.0" -framework Carbon -o "build/ClipboardHistory-$arch" Sources/*.swift
done
lipo -create build/ClipboardHistory-arm64 build/ClipboardHistory-x86_64 -output "$APP/Contents/MacOS/ClipboardHistory"
rm build/ClipboardHistory-arm64 build/ClipboardHistory-x86_64

cp Resources/Info.plist "$APP/Contents/Info.plist"
[ -f Resources/AppIcon.icns ] && cp Resources/AppIcon.icns "$APP/Contents/Resources/"
codesign --force --deep -s "${SIGN_IDENTITY:--}" "$APP"
echo "Built $APP"

if [ "${1:-}" = "--install" ]; then
  pkill -x ClipboardHistory || true
  rm -rf "/Applications/Clipboard History.app"
  cp -R "$APP" /Applications/
  xattr -dr com.apple.quarantine "/Applications/Clipboard History.app" 2>/dev/null || true
  open "/Applications/Clipboard History.app"
  echo "Installed to /Applications"
fi
