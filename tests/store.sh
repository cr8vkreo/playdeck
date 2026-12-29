#!/bin/bash
# The CR8V Store: shelves, installing, updating, stopping, removing, betas,
# and telling when a game leaves beta. Throwaway key, own little server.
set -eu
cd "$(dirname "$0")/.."; root=$PWD; tmp=$(mktemp -d); server=; trap 'kill $server 2>/dev/null; rm -rf "$tmp"' EXIT
openssl genrsa -out "$tmp/k.pem" 2048 2>/dev/null
cp -a app "$tmp/app"; openssl rsa -in "$tmp/k.pem" -pubout -out "$tmp/app/catalog.pub" 2>/dev/null
tools/sign_bundled.sh "$tmp/k.pem" "$tmp/app"
mkdir -p "$tmp/www/decks"
python3 - "$tmp" <<'P'
import json,pathlib,shutil,subprocess,sys; sys.path.insert(0,'tools'); import betas
t=pathlib.Path(sys.argv[1]); www=t/'www'
def pack(id,build,version,title,*more):
    src=t/f'{id}{build}'; shutil.copytree('tests/sample',src)
    g=json.loads((src/'game.json').read_text()); g.update(id=id,build=build,version=version,title=title,notes=f'Notes of {version}.')
    (src/'game.json').write_text(json.dumps(g)); out=t/'x.deck'
    subprocess.run([sys.executable,'tools/pack.py',src,out,'--key',t/'k.pem',*more],check=True,stdout=subprocess.DEVNULL)
    line=out.read_bytes().split(b'\n',1)[0].decode(); return line,out
def put(line,out,name): shutil.copy(out,www/'decks'/name); return line
def feed(name,games,beta): (www/name).write_text(json.dumps({'format':1,'games':games,'launcher':'','beta':beta,'access':access}))
access=betas.sign({'format':1,'kind':'access','made':100,'people':betas.people('Tess:BETA-BETA-BETA:clash\nOther:ELSE-ELSE-ELSE:puzzle')},t/'k.pem')
one=put(*pack('puzzle',1,'1.0.0','Puzzle Box'),'puzzle-1.deck')
race=put(*pack('racer',1,'1.0.0','Night Racer'),'racer-1.deck')
two=put(*pack('puzzle',2,'1.1.0','Puzzle Box'),'puzzle-2.deck')
line,out=pack('clash',5,'0.5.0','CR8V Clash','--beta','next','--label','BETA','--build','29000000')
beta=put(line,out,'clash__next-29000000.deck')
line,out=pack('clash',6,'0.6.0','CR8V Clash','--beta','next','--label','BETA','--build','29000001')
beta2=put(line,out,'clash__next-29000001.deck')
full=put(*pack('clash',9,'1.0.0','CR8V Clash'),'clash-9.deck')
many=[pack(f'game{i}',1,'1.0.0',f'Game {i}')[0] for i in range(9)]
feed('first.json',[one,race],[beta]); feed('second.json',[two,race,full]+many,[beta]); feed('third.json',[two,race,full]+many,[beta2])
P
port=$((20000 + RANDOM % 20000)); python3 -m http.server "$port" --bind 127.0.0.1 --directory "$tmp/www" >/dev/null 2>&1 & server=$!
sleep 1
XDG_DATA_HOME="$tmp/data" timeout 80 godot --headless --path "$tmp/app" -s "$root/tests/store.gd" -- "$tmp/www" "http://127.0.0.1:$port/" 2>&1 | grep -v "^Godot\|^$" | head -90; exit "${PIPESTATUS[0]}"
