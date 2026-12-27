#!/usr/bin/env bash
set -euo pipefail

# Build an unsigned arm64 iOS .ipa from the exported Xcode project on macOS (Xcode required)
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
XCODE_PROJ="$SCRIPT_DIR/build/ios/SummerCourtyard3D.xcodeproj"
OUT_DIR="$SCRIPT_DIR/build/ios_out"
IPA_PATH="$SCRIPT_DIR/build/SummerCourtyard3D-unsigned.ipa"

if [ ! -d "$XCODE_PROJ" ]; then
  echo "Xcode project not found at $XCODE_PROJ. Export iOS preset from Godot 4.8 first."
  exit 1
fi

rm -rf "$OUT_DIR" "$SCRIPT_DIR/build/Payload" "$IPA_PATH"
mkdir -p "$OUT_DIR"

xcodebuild \
  -project "$XCODE_PROJ" \
  -scheme "SummerCourtyard3D" \
  -configuration Release \
  -sdk iphoneos \
  -destination "generic/platform=iOS" \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY="" \
  DEVELOPMENT_TEAM="" \
  CONFIGURATION_BUILD_DIR="$OUT_DIR" \
  build

mkdir -p "$SCRIPT_DIR/build/Payload"
cp -R "$OUT_DIR/SummerCourtyard3D.app" "$SCRIPT_DIR/build/Payload/"
(cd "$SCRIPT_DIR/build" && zip -qr "$IPA_PATH" Payload)
rm -rf "$SCRIPT_DIR/build/Payload"

echo "Built unsigned IPA: $IPA_PATH"
ls -lh "$IPA_PATH"
