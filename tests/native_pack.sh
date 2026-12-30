#!/bin/bash
# Games packed by Godot itself, from the project to the feed: nothing is packed
# twice, the builds before stay, and the key is never needed to open a project.
set -u
cd "$(dirname "$0")/.."; ROOT=$PWD; T=$(mktemp -d); export PYTHONDONTWRITEBYTECODE=1; trap 'rm -rf "$T"' EXIT
bad=0; ok() { if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; bad=$((bad+1)); fi; }
g() { git -c user.name=t -c user.email=t@example.com -c commit.gpgsign=false "$@"; }
openssl genrsa -out "$T/key.pem" 2048 2>/dev/null
mkdir -p "$T/src/games/toy/case" "$T/src/app" "$T/out"; cp -r tools "$T/src/"; rm -rf "$T/src/tools/__pycache__"; cd "$T/src"; echo '{"developers": []}' > developers.json
cat > games/toy/game.json <<J
{"id":"toy","version":"1.0.0","build":3,"native":true,"title":"Toy","genre":"g","players":"p","notes":"n","controls":"c"}
J
printf '[gd_scene format=3]\n[ext_resource type="Script" path="res://toy.gd" id="1"]\n[ext_resource type="Texture2D" path="res://dot.png" id="2"]\n[node name="Toy" type="Sprite2D"]\nscript = ExtResource("1")\ntexture = ExtResource("2")\n' > games/toy/Ring.tscn
printf 'extends Sprite2D\nvar kept := "user://a.cfg"\nfunc _ready(): print("toy ", ToyPart.new().name_of(), " ", kept, " ", texture.get_class())\n' > games/toy/toy.gd
printf 'class_name ToyPart\nfunc name_of(): return "part"\n' > games/toy/part.gd
printf '[input]\nhop={\n"deadzone": 0.5,\n"events": []\n}\n\n[physics]\ncommon/physics_ticks_per_second=120\n' > games/toy/project.godot
python3 - <<'P'
import base64; open('games/toy/dot.png','wb').write(base64.b64decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII='))
P
printf 'x' > games/toy/case/cover.jpg; echo '{"sub":"s"}' > games/toy/case/about.json
g init -qb main; g add -A; g commit -qm one; git clone -q --bare . "$T/origin.git"; git remote add origin "$T/origin.git"; git fetch -q
echo '{"format":1,"games":[],"launcher":"l"}' > "$T/out/feed.json"
# As on GitHub: always from a fresh, thin copy of main.
go() { rm -rf "$T/native" "$T/ci"; git clone -q --depth 1 --branch main "file://$T/origin.git" "$T/ci"; (cd "$T/ci" && publish_); }
publish_() { python3 tools/native.py prepare "$T/out" "$T/native" > "$T/log" 2>&1 && PLAYDECK_NATIVE="$T/native" python3 tools/publish.py "$T/out" --key "$T/key.pem" >> "$T/log" 2>&1 && PLAYDECK_NATIVE="$T/native" DEVELOPERS="" python3 tools/betas.py "$T/out" --key "$T/key.pem" >> "$T/log" 2>&1; }
look() { python3 -I - "$T/out/feed.json" "$1" <<'P'
import base64,json,sys
o=lambda l:json.loads(base64.b64decode(l.split('.')[0])); f=json.load(open(sys.argv[1])); n=[o(x) for x in f.get('native',[])]; b=[o(x) for x in f['beta']]
print(eval(sys.argv[2]))
P
}
names() { python3 -I -c "import sys,zipfile; print(*zipfile.ZipFile(sys.argv[1]).namelist(), sep=chr(10))" "$T/toy.zip"; }
read_() { python3 -I -c "import sys,zipfile; print(zipfile.ZipFile(sys.argv[1]).read(sys.argv[2]).decode())" "$T/toy.zip" "$1"; }
exports() { grep -c '^exported' "$T/log"; }
go; ok "a full release is packed" '[ "$(exports)" = 1 ] && [ -f "$T/out/decks/toy-3.deck" ]'
ok "and only listed where new launchers look" '[ "$(look "f[\"games\"]==[] and n[0][\"format\"]==2 and n[0][\"engine\"]==\"4.8\"")" = True ]'
ok "its cover lies beside it" '[ -f "$T/out/cases/$(look "n[0][\"case\"][\"sha256\"]").case" ]'
tail -c +$(($(head -1 "$T/out/decks/toy-3.deck" | wc -c)+1)) "$T/out/decks/toy-3.deck" > "$T/toy.zip"
ok "only its own files are inside, prepared by Godot" 'names | grep -q "^.godot/imported/dot.png-.*ctex$" && ! names | grep -vE "^(games/toy/3/|.godot/(imported|exported)/)"'
ok "with its buttons, ticks and class names" 'read_ games/toy/3/settings.cfg | tr -d "\n" | grep -q "hop=.*ticks=120.*ToyPart.*res://games/toy/3/part.gd"'
one=$(look 'f["native"]'); go; ok "running again packs nothing and changes nothing" '[ "$(exports)" = 0 ] && [ "$(look "f[\"native\"]")" = "$one" ]'
echo '# x' >> games/toy/part.gd; g commit -qam x; git push -q origin main; go; ok "changed files with the old build number are refused" 'grep -q "Raise build" "$T/log"'; g reset -q --hard HEAD~1; git push -qf origin main
g checkout -qb beta/next; at=1000000000
for n in 1 2 3 4; do echo "# $n" >> games/toy/part.gd; at=$((at+600)); GIT_COMMITTER_DATE="@$at +0000" g commit -qam "$n"; git push -q origin beta/next; g checkout -q main; go; g checkout -q beta/next; done
ok "each beta is packed once" '[ "$(exports)" = 1 ]'
ok "the last three builds stay, older ones go" '[ "$(ls "$T/out/decks" | grep -c toy__next)" = 3 ] && [ -f "$T/out/decks/toy__next-$(look "b[0][\"build\"]").deck" ]'
was=$(look 'b[0]["build"]'); g revert --no-edit HEAD >/dev/null; git push -q origin beta/next; g checkout -q main; go
ok "taking a change back reaches players as a new build" '[ "$(look "b[0][\"build\"]")" -gt "$was" ]'
g checkout -q beta/next; printf '@tool\nextends Node\n' > games/toy/evil.gd; g add -A; g commit -qm evil; git push -q origin beta/next; g checkout -q main; line=$(look 'f["beta"]'); go
ok "nothing that runs in the editor is opened" 'grep -q "Could not export toy__next: evil.gd" "$T/log"'; ok "and people keep the build they have" '[ "$(look "f[\"beta\"]")" = "$line" ]'
git push -q origin :beta/next; go; ok "a removed beta goes with all its builds" '[ -z "$(ls "$T/out/decks" | grep toy__)" ] && [ -f "$T/out/decks/toy-3.deck" ]'
# In two packs: the big one goes out once.
export NATIVE_SPLIT=1; g checkout -qb beta/big main; g rm -qr --cached games/toy >/dev/null; mv games/toy games/duo; sed -i 's/"toy"/"duo"/; s/"Toy"/"Duo"/' games/duo/game.json; printf '[gd_scene format=3]\n[node name="A" type="Node3D"]\n[node name="B" type="Node3D" parent="."]\n' > games/duo/more.tscn
step() { at=$((at+600)); g add -A; GIT_COMMITTER_DATE="@$at +0000" g commit -qm "$1"; git push -q origin beta/big; g checkout -q main; go; g checkout -q beta/big; }
inside() { python3 -I - "$1" <<'P'
import sys,zipfile,io; b=open(sys.argv[1],'rb').read(); print(*sorted(n.split('/')[-1] for n in zipfile.ZipFile(io.BytesIO(b[b.index(b'\n')+1:])).namelist()))
P
}
deck() { echo "$T/out/decks/duo__big-$(look "b[0][\"build\"]").deck"; }
step start; first=$(look 'b[0]["extra"]["sha256"]'); ok "a larger game comes as a base and a small deck" '[ "$(inside "$(deck)")" = settings.cfg ] && [ "$(sha256sum < "$(deck | sed s/deck$/pck/)" | cut -c1-64)" = "$first" ]'
folder=$(look 'b[0]["at"]'); rm "$T"/out/decks/*.pck      # publish_media.py has sent it
export NATIVE_SPLIT=100000; echo 'var y := 1' >> games/duo/toy.gd; step small
ok "an update holds only what changed" '[ "$(inside "$(deck)")" = "settings.cfg toy.gdc" ] && [ "$(look "b[0][\"extra\"][\"sha256\"]")" = "$first" ] && [ "$(look "b[0][\"at\"]")" = "$folder" ] && [ -z "$(ls "$T/out/decks" | grep pck)" ]'
printf '[node name="C" type="Node3D" parent="."]\n' >> games/duo/more.tscn; step scene; ok "a changed scene goes along, others do not" 'inside "$(deck)" | grep -q "more.scn" && ! inside "$(deck)" | grep -q "Ring.scn"'
export NATIVE_SPLIT=1; head -c 60000 /dev/urandom | base64 > games/duo/big.txt; step large; ok "too much change makes a new base" '[ "$(look "b[0][\"extra\"][\"sha256\"]")" != "$first" ] && [ "$(look "b[0][\"at\"]")" != "$folder" ] && [ "$(inside "$(deck)")" = settings.cfg ]'
g checkout -qf main; git push -q origin :beta/big; go; ok "and its list goes with the game" '[ -z "$(ls "$T/out/bases")" ]'
[ $bad = 0 ] || tail -20 "$T/log"
cd "$ROOT"; echo "FAILURES $bad"; exit $((bad>0))
