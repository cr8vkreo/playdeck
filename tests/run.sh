#!/bin/bash
set -e
cd "$(dirname "$0")/.."
tempdir=$(mktemp -d)
# Run against a copy of the launcher that trusts a throwaway key, with the
# built-in games and a sample game (tests/sample) signed by it. No real key needed.
openssl genrsa -out "$tempdir/test.pem" 2048 2>/dev/null
cp -a app "$tempdir/app"
mkdir -p "$tempdir/feed" "$tempdir/first"
openssl rsa -in "$tempdir/test.pem" -pubout -out "$tempdir/app/catalog.pub" 2>/dev/null
tools/sign_bundled.sh "$tempdir/test.pem" "$tempdir/app"
# The client already has the sample's first build; the host has the update.
cp tests/sample/* "$tempdir/first/"
sed -i 's/"build": 2/"build": 1/; s/0\.2\.0/0.1.0/' "$tempdir/first/game.json"
mine="$tempdir/client/godot/app_userdata/Playdeck/modules"
mkdir -p "$mine"
python3 tools/pack.py "$tempdir/first" "$mine/sample-1.deck" --key "$tempdir/test.pem" >/dev/null
python3 tools/pack.py tests/sample "$tempdir/feed/sample.deck" --key "$tempdir/test.pem" >/dev/null
testscript=$(realpath tests/check.gd)
fixture="$tempdir/feed/sample.deck"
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
