#!/bin/bash
# The Developer page: codes, betas beside the stable game, an editable copy,
# and playing a changed one. Throwaway key, no network.
set -eu
cd "$(dirname "$0")/.."; root=$PWD; tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
openssl genrsa -out "$tmp/k.pem" 2048 2>/dev/null
cp -a app "$tmp/app"; openssl rsa -in "$tmp/k.pem" -pubout -out "$tmp/app/catalog.pub" 2>/dev/null
tools/sign_bundled.sh "$tmp/k.pem" "$tmp/app"
python3 tools/pack.py games/ringside "$tmp/beta.deck" --key "$tmp/k.pem" --beta mike --label MIKE --build 29000000 >/dev/null
python3 - "$tmp" <<'P'
import json,pathlib,sys; sys.path.insert(0,'tools'); import betas
t=pathlib.Path(sys.argv[1]); line=(t/'beta.deck').read_bytes().split(b'\n',1)[0].decode()
def feed(name,text,made):
    who=betas.people(text); (t/name).write_text(json.dumps({'format':1,'games':[],'launcher':'','beta':[line],'access':betas.sign({'format':1,'kind':'access','made':made,'people':who},t/'k.pem')}))
feed('open.json','',100); feed('codes.json','Darius:Abcd-1234-efgh:*\nSam:SSSS-SSSS-SSSS:other',200); feed('changed.json','Darius:ZZZZ-1234-ZZZZ:*',300)
P
XDG_DATA_HOME="$tmp/data" timeout 60 godot --headless --path "$tmp/app" -s "$root/tests/studio.gd" -- "$tmp" 2>&1 | grep -v "^Godot\|^$" | head -90; exit "${PIPESTATUS[0]}"
