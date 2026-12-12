#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
mode="${1:-ipa}"
mkdir -p build Assets.xcassets/AppIcon.appiconset
sips -z 1024 1024 ../fastlane/metadata/android/en-US/images/icon.png --out Assets.xcassets/AppIcon.appiconset/icon.png >/dev/null
cat > Assets.xcassets/Contents.json <<'JSON'
{"info":{"author":"xcode","version":1}}
JSON
cat > Assets.xcassets/AppIcon.appiconset/Contents.json <<'JSON'
{"images":[{"filename":"icon.png","idiom":"universal","platform":"ios","size":"1024x1024"}],"info":{"author":"xcode","version":1}}
JSON
xcodegen generate --spec project.yml
if [[ "$mode" == "ipa" ]]; then
  configuration="${TOMATO_CONFIGURATION:-Debug}"
  xcodebuild -jobs 2 -project Tomato.xcodeproj -scheme Tomato -configuration "$configuration" -destination 'generic/platform=iOS' -derivedDataPath "$PWD/build/device" ARCHS=arm64 ONLY_ACTIVE_ARCH=NO CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY= ENABLE_DEBUG_DYLIB=NO build
  app="$PWD/build/device/Build/Products/$configuration-iphoneos/Tomato.app"
  test -f "$app/Tomato"
  archs=$(xcrun lipo -archs "$app/Tomato")
  echo "Device executable architectures: $archs"
  [[ "$archs" == "arm64" ]]
  xcrun vtool -show-build "$app/Tomato" | tee build/device-platform.txt
  grep -Eiq '^[[:space:]]*platform[[:space:]]+(IOS|2)[[:space:]]* build/device-platform.txt
  /usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$app/Info.plist"
  rm -rf build/Payload build/Tomato-iOS-unsigned.ipa
  mkdir -p build/Payload
  ditto "$app" build/Payload/Tomato.app
  (cd build && zip -qry Tomato-iOS-unsigned.ipa Payload)
  unzip -tq build/Tomato-iOS-unsigned.ipa
elif [[ "$mode" == "test" ]]; then
  xcodebuild -jobs 2 -project Tomato.xcodeproj -scheme Tomato -configuration Debug -destination 'generic/platform=iOS Simulator' -derivedDataPath "$PWD/build/simulator" ARCHS=arm64 ONLY_ACTIVE_ARCH=NO CODE_SIGNING_ALLOWED=NO ENABLE_DEBUG_DYLIB=NO build
  device=$(xcrun simctl list devices available -j | python3 -c 'import json,sys; d=json.load(sys.stdin)["devices"]; print(next(v["udid"] for k,vs in reversed(list(d.items())) if "iOS" in k for v in vs if v["name"].startswith("iPhone")))')
  xcrun simctl boot "$device" || true
  xcrun simctl bootstatus "$device" -b
  app="$PWD/build/simulator/Build/Products/Debug-iphonesimulator/Tomato.app"
  codesign --force --sign - "$app"
  xcrun simctl install "$device" "$app"
  xcrun simctl launch "$device" dev.acops.tomato
  sleep 8
  xcrun simctl io "$device" screenshot build/Tomato-simulator.png
else
  echo "Usage: $0 [ipa|test]" >&2
  exit 2
fi
 build/device-platform.txt
  /usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$app/Info.plist"
  rm -rf build/Payload build/Tomato-iOS-unsigned.ipa
  mkdir -p build/Payload
  ditto "$app" build/Payload/Tomato.app
  (cd build && zip -qry Tomato-iOS-unsigned.ipa Payload)
  unzip -tq build/Tomato-iOS-unsigned.ipa
elif [[ "$mode" == "test" ]]; then
  xcodebuild -jobs 2 -project Tomato.xcodeproj -scheme Tomato -configuration Debug -destination 'generic/platform=iOS Simulator' -derivedDataPath "$PWD/build/simulator" ARCHS=arm64 ONLY_ACTIVE_ARCH=NO CODE_SIGNING_ALLOWED=NO ENABLE_DEBUG_DYLIB=NO build
  device=$(xcrun simctl list devices available -j | python3 -c 'import json,sys; d=json.load(sys.stdin)["devices"]; print(next(v["udid"] for k,vs in reversed(list(d.items())) if "iOS" in k for v in vs if v["name"].startswith("iPhone")))')
  xcrun simctl boot "$device" || true
  xcrun simctl bootstatus "$device" -b
  app="$PWD/build/simulator/Build/Products/Debug-iphonesimulator/Tomato.app"
  codesign --force --sign - "$app"
  xcrun simctl install "$device" "$app"
  xcrun simctl launch "$device" dev.acops.tomato
  sleep 8
  xcrun simctl io "$device" screenshot build/Tomato-simulator.png
else
  echo "Usage: $0 [ipa|test]" >&2
  exit 2
fi
