#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
root=$(cd .. && pwd)
version=$(sed -n 's|^config/version="\(.*\)"|\1|p' app/project.godot)
out="$root/Playdeck-v$version"
build="$root/DeckBuild"
mkdir -p "$out"
cp "$build/Playdeck.apk" "$out/Playdeck-Android.apk"
for platform in Windows Ubuntu; do
  cp Godot-*.txt START-HERE.md feed/Corner-0.2.0.deck "$build/$platform/"
done
cp "$build/Playdeck-Mac.zip" "$out/Playdeck-macOS.zip"
zip -qj "$out/Playdeck-macOS.zip" Godot-*.txt START-HERE.md feed/Corner-0.2.0.deck
cd "$build"
zip -qr "$out/Playdeck-Windows.zip" Windows
tar -czf "$out/Playdeck-Ubuntu.tar.gz" Ubuntu
cd "$out"
sha256sum Playdeck-Android.apk Playdeck-Windows.zip Playdeck-macOS.zip Playdeck-Ubuntu.tar.gz > SHA256SUMS.txt
chmod 644 Playdeck-* SHA256SUMS.txt
