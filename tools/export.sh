#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")/../app"
root=$(cd ../.. && pwd)
keys="$root/DeckPrivate"
out="$root/DeckBuild"
mkdir -p "$out/Windows" "$out/Ubuntu"
bt="${ANDROID_BUILD_TOOLS:-/tmp/playdata/sdk/build-tools/35.0.0}"
godot --headless --import > "$out/import.log" 2>&1
godot --headless --export-release 'Android ATOTO' "$out/unsigned.apk" >"$out/export-apk.log" 2>&1
"$bt/zipalign" -f -P 16 4 "$out/unsigned.apk" "$out/aligned.apk"
"$bt/apksigner" sign --ks "$keys/playdeck.p12" --ks-key-alias playdeck --ks-pass "file:$keys/password" --out "$out/Playdeck.apk" "$out/aligned.apk"
"$bt/apksigner" verify --verbose "$out/Playdeck.apk" >"$out/verify.log"
"$bt/zipalign" -c -P 16 4 "$out/Playdeck.apk"
"$bt/aapt" dump badging "$out/Playdeck.apk" > "$out/android.txt"
echo 'APK verified'
godot --headless --export-release Linux "$out/Ubuntu/Playdeck.x86_64" >"$out/export-linux.log" 2>&1
godot --headless --export-release 'Windows Desktop' "$out/Windows/Playdeck.exe" >"$out/export-win.log" 2>&1
godot --headless --export-release macOS "$out/Playdeck-Mac.zip" >"$out/export-mac.log" 2>&1
echo 'Desktop builds exported'
