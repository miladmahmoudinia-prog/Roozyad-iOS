#!/usr/bin/env bash
set -euo pipefail

DEVICE=$(xcrun simctl list devices available -j | python3 -c 'import json,sys; data=json.load(sys.stdin)["devices"]; candidates=[d for runtime,devices in data.items() if "iOS" in runtime for d in devices if d.get("isAvailable") and d["name"].startswith("iPhone")]; assert candidates, "No available iPhone simulator"; print(next((d["udid"] for d in candidates if "Pro Max" in d["name"]),candidates[0]["udid"]))')
APP=build/Build/Products/Debug-iphonesimulator/Roozyad.app
BUNDLE=ir.tavalodyad.app
xcrun simctl boot "$DEVICE" || true
xcrun simctl bootstatus "$DEVICE" -b
xcrun simctl status_bar "$DEVICE" override --time "9:41" --dataNetwork wifi --wifiMode active --wifiBars 3 --cellularMode active --cellularBars 4 --batteryState discharging --batteryLevel 100 || echo 'Status bar override unavailable; continuing with actual screenshots'
xcrun simctl install "$DEVICE" "$APP"
mkdir -p screenshots
for item in "01-home:home" "02-editor:editor" "03-filters:filter" "04-greeting:greeting" "05-settings:settings"; do
  name="${item%%:*}"
  page="${item##*:}"
  xcrun simctl terminate "$DEVICE" "$BUNDLE" || true
  xcrun simctl launch "$DEVICE" "$BUNDLE" --roozyad-screenshot "$page"
  sleep 5
  xcrun simctl io "$DEVICE" screenshot "screenshots/$name.png"
done
ls -lh screenshots
