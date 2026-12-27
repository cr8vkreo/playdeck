#!/bin/bash
# Serves a feed signed with a throwaway key and runs tests/online.gd.
set -e
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
openssl genrsa -out "$tmp/test.pem" 2048 2>/dev/null
openssl rsa -in "$tmp/test.pem" -pubout -out "$tmp/test.pub" 2>/dev/null
version=$(sed -n 's/^config\/version="\(.*\)"/\1/p' app/project.godot)
mkdir -p "$tmp/www/releases/v$version" "$tmp/bin"
for name in CR8V-Launcher.pck Playdeck-Linux.x86_64 CR8V-Launcher-Windows.zip CR8V-Launcher-macOS.zip Playdeck-Android.apk; do
  head -c 4096 /dev/urandom > "$tmp/bin/$name"
  cp "$tmp/bin/$name" "$tmp/www/releases/v$version/"
done
python3 tools/publish.py "$tmp/www" --launcher "$tmp/bin" --key "$tmp/test.pem" >/dev/null
port=$((20000 + RANDOM % 20000))
python3 -m http.server "$port" --bind 127.0.0.1 --directory "$tmp/www" >/dev/null 2>&1 &
server=$!
trap 'kill $server' EXIT
sleep 1
export XDG_DATA_HOME="$tmp/data" XDG_CONFIG_HOME="$tmp/config"
godot --headless --path app -s "$(realpath tests/online.gd)" -- "http://127.0.0.1:$port/" "$tmp/test.pub"
