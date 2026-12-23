#!/bin/bash
# Two sides of an online match in one process, over a made-up link that
# delays every message, with the games packed by a throwaway key.
set -e
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
openssl genrsa -out "$tmp/test.pem" 2048 2>/dev/null
cp -a app "$tmp/app"
mkdir -p "$tmp/feed"
openssl rsa -in "$tmp/test.pem" -pubout -out "$tmp/app/catalog.pub" 2>/dev/null
tools/sign_bundled.sh "$tmp/test.pem" "$tmp/app" "$tmp/feed"
test=$(realpath tests/duel.gd)
export XDG_DATA_HOME="$tmp/data" XDG_CONFIG_HOME="$tmp/config" XDG_CACHE_HOME="$tmp/cache"
cd "$tmp/app"
for id in ${@:-ringside ringside_i}; do
	WHAT=$id timeout -k 3 100 stdbuf -oL godot --headless -s "$test" 2>&1 | grep --line-buffered -E "PASS|FAIL|SCRIPT|res://.*gd:|failures"
	[ "${PIPESTATUS[0]}" = 0 ] || exit 1
done
