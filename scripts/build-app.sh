#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
CONFIG="${CONFIG:-release}"
APP="$ROOT/dist/BatteryPulse.app"
IDENTITY="${CODESIGN_IDENTITY:--}"

cd "$ROOT"

echo "==> Building BatteryPulse app and CLI ($CONFIG)"
swift build -c "$CONFIG" --product BatteryPulseApp
swift build -c "$CONFIG" --product batterypulse

BIN="$(swift build -c "$CONFIG" --show-bin-path)"

echo "==> Assembling $APP"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

cp "$BIN/BatteryPulseApp" "$APP/Contents/MacOS/BatteryPulseApp"
cp "$BIN/batterypulse" "$APP/Contents/Resources/batterypulse"
cp "$ROOT/Resources/Info.plist" "$APP/Contents/Info.plist"

if [ ! -f "$ROOT/Resources/AppIcon.icns" ]; then
    swift "$ROOT/scripts/make-icon.swift" "$ROOT/Resources/AppIcon.icns"
fi

if [ -f "$ROOT/Resources/AppIcon.icns" ]; then
    cp "$ROOT/Resources/AppIcon.icns" "$APP/Contents/Resources/AppIcon.icns"
fi

xattr -cr "$APP"

echo "==> Signing with identity: $IDENTITY"
if [ "$IDENTITY" = "-" ]; then
    codesign --force --deep --sign - "$APP"
else
    codesign --force --deep --options runtime --timestamp --sign "$IDENTITY" "$APP"
fi

echo "==> Built $APP"
