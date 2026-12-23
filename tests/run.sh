#!/bin/bash
set -e
cd "$(dirname "$0")/.."
tempdir=$(mktemp -d)
# Run against a copy of the launcher that trusts a throwaway key, with the
# built-in games and the Corner fixture signed by it. No real key needed.
openssl genrsa -out "$tempdir/test.pem" 2048 2>/dev/null
cp -a app "$tempdir/app"
mkdir -p "$tempdir/feed"
openssl rsa -in "$tempdir/test.pem" -pubout -out "$tempdir/app/catalog.pub" 2>/dev/null
tools/sign_bundled.sh "$tempdir/test.pem" "$tempdir/app" "$tempdir/feed"
testscript=$(realpath tests/check.gd)
fixture="$tempdir/feed/Corner-0.2.0.deck"
cd "$tempdir/app"
export XDG_CONFIG_HOME="$tempdir/config" XDG_CACHE_HOME="$tempdir/cache"
XDG_DATA_HOME="$tempdir/server" godot --headless "$@" -s "$testscript" -- --isolated --host "$tempdir/stop" "$fixture" >"$tempdir/host.log" 2>&1 &
pid=$!
trap 'touch "$tempdir/stop"' EXIT
for t in {1..80}; do grep -q READY "$tempdir/host.log" && break; sleep 0.1; done
cat "$tempdir/host.log"
XDG_DATA_HOME="$tempdir/client" godot --headless "$@" -s "$testscript" --quit-after 1800 -- --isolated --touch "$fixture"
touch "$tempdir/stop"
wait "$pid"
cat "$tempdir/host.log"
