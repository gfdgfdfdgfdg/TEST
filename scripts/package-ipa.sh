#!/usr/bin/env bash
# Packages the built .app into an unsigned .ipa and prints verification data.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP="$ROOT/build/Build/Products/Release-iphoneos/TEST.app"
OUT_DIR="$ROOT/build/ipa"
IPA="$OUT_DIR/TEST-unsigned.ipa"

if [[ ! -d "$APP" ]]; then
  echo "error: app bundle not found at $APP" >&2
  exit 1
fi

rm -rf "$OUT_DIR" "$ROOT/build/Payload"
mkdir -p "$OUT_DIR" "$ROOT/build/Payload"
cp -R "$APP" "$ROOT/build/Payload/TEST.app"

# Sanity checks before zipping.
test -f "$ROOT/build/Payload/TEST.app/TEST" || { echo "error: missing executable" >&2; exit 1; }
plutil -lint "$ROOT/build/Payload/TEST.app/Info.plist"

( cd "$ROOT/build" && /usr/bin/zip -qry "$IPA" Payload )

echo "IPA: $IPA"
echo "Size: $(du -h "$IPA" | cut -f1)"
echo "Bundle ID: $(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$APP/Info.plist")"
echo "Version: $(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$APP/Info.plist")"
lipo -info "$APP/TEST"
unzip -l "$IPA" | head -20
shasum -a 256 "$IPA" | tee "$OUT_DIR/TEST-unsigned.ipa.sha256"
