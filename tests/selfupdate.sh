#!/bin/bash
# The launcher updating itself, with real exported programs and a feed on this
# machine signed by a throwaway key. Needs Godot's Linux export template.
# Covers: an old program fetching a newer pack and opening it, starting again
# without a connection, a forged pack, and dropping a pack that cannot run.
set -eu
cd "$(dirname "$0")/.."
root=$PWD
tmp=$(mktemp -d)
openssl genrsa -out "$tmp/test.pem" 2048 2>/dev/null
port=$((20000 + RANDOM % 20000))
fails=0
say() { if [ "$1" = "$2" ]; then echo "PASS $3"; else echo "FAIL $3: got '$1', wanted '$2'"; fails=$((fails+1)); fi; }

cp -a app "$tmp/app"
rm -rf "$tmp/app/addons"
openssl rsa -in "$tmp/test.pem" -pubout -out "$tmp/app/catalog.pub" 2>/dev/null
version() { sed -i "s/^config\/version=.*/config\/version=\"$1\"/" "$tmp/app/project.godot"; }
# Prints which launcher really runs, from a script that packs replace, and
# closes again.
probe='	print("LIBRARY MARK ", ProjectSettings.get_setting("application/config/version")); get_tree().quit.call_deferred()'
sed -i "0,/^func _ready():/s||func _ready():\n${probe/MARK/one}|" "$tmp/app/library.gd"
version 9.0.0
godot --headless --path "$tmp/app" --import >/dev/null 2>&1 || true
mkdir -p "$tmp/bin"
godot --headless --path "$tmp/app" --export-release Linux "$tmp/bin/old" >"$tmp/old.log" 2>&1

publish() { # version, word printed by its library
  version "$1"
  sed -i "s/print(\"LIBRARY [a-z]*/print(\"LIBRARY $2/" "$tmp/app/library.gd"
  rm -rf "$tmp/out"; mkdir -p "$tmp/out" "$tmp/www/releases/v$1"
  godot --headless --path "$tmp/app" --export-pack 'Launcher pack' "$tmp/out/CR8V-Launcher.pck" >"$tmp/pack.log" 2>&1
  head -c 1000 /dev/urandom > "$tmp/out/Playdeck-Linux.x86_64"
  mkdir -p "$tmp/repo/games" "$tmp/repo/tools"
  cp -r "$root/games/corner_plus" "$tmp/repo/games/"; cp "$root"/tools/*.py "$tmp/repo/tools/"
  rm -rf "$tmp/repo/app"; cp -a "$tmp/app" "$tmp/repo/app"
  python3 "$tmp/repo/tools/publish.py" "$tmp/www" --launcher "$tmp/out" --key "$tmp/test.pem" >/dev/null
  cp "$tmp/out/CR8V-Launcher.pck" "$tmp/www/releases/v$1/"
}
export XDG_DATA_HOME="$tmp/data" XDG_CONFIG_HOME="$tmp/config"
start() { timeout 40 "$tmp/bin/old" --headless --quit-after "2000" -- "--updates=http://127.0.0.1:$port/" 2>&1 | sed -n 's/^LIBRARY //p'; }
kept() { ls "$XDG_DATA_HOME/godot/app_userdata/Playdeck/launcher" 2>/dev/null | tr '\n' ' '; }

say "$(start)" "one 9.0.0" "no connection opens the built-in launcher"
mkdir -p "$tmp/www"
python3 -m http.server "$port" --bind 127.0.0.1 --directory "$tmp/www" >/dev/null 2>&1 &
server=$!
trap 'kill $server 2>/dev/null || true' EXIT
sleep 1
publish 9.0.1 two
ls -la "$tmp/out/CR8V-Launcher.pck" | awk '{print "pack size " $5}'
say "$(start)" "two 9.0.1" "an update is fetched, checked and opened in one start"
head -c 5000 /dev/urandom >> "$tmp/www/releases/v9.0.1/CR8V-Launcher.pck"
publish 9.0.2 three
printf 'x' | dd of="$tmp/www/releases/v9.0.2/CR8V-Launcher.pck" bs=1 seek=9000 conv=notrunc 2>/dev/null
say "$(start)" "two 9.0.1" "an altered pack is refused and the last good one opens"
# A signed pack whose library cannot start.
publish 9.0.3 four
cp "$tmp/app/library.gd" "$tmp/library.good"
printf 'extends Control\nfunc _ready():\n\tOS.crash("bad pack")\n' > "$tmp/app/library.gd"
godot --headless --path "$tmp/app" --import >/dev/null 2>&1 || true
publish 9.0.3 four
for i in 1 2 3; do start >/dev/null 2>&1 || true; done
say "$(start)" "two 9.0.1" "a pack that crashes three times is dropped"
cp "$tmp/library.good" "$tmp/app/library.gd"
publish 9.0.4 five
say "$(start)" "five 9.0.4" "and the next good one is taken"
kill $server; sleep 0.3
say "$(start)" "five 9.0.4" "it stays with no connection"
echo "kept: $(kept)"
echo "Self-update failures $fails"
exit $fails
