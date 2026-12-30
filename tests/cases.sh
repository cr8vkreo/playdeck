#!/bin/bash
# What a game shows of itself: its case is fetched, checked, kept and drawn,
# and without one the launcher uses its own pictures. Throwaway key, own server.
set -eu
cd "$(dirname "$0")/.."; root=$PWD; tmp=$(mktemp -d); server=; trap 'kill $server 2>/dev/null; rm -rf "$tmp"' EXIT
openssl genrsa -out "$tmp/k.pem" 2048 2>/dev/null
cp -a app "$tmp/app"; openssl rsa -in "$tmp/k.pem" -pubout -out "$tmp/app/catalog.pub" 2>/dev/null
tools/sign_bundled.sh "$tmp/k.pem" "$tmp/app"
mkdir -p "$tmp/www/cases" "$tmp/www/decks"
python3 - "$tmp" <<'P'
import hashlib,io,json,pathlib,subprocess,sys,zipfile; sys.path.insert(0,'tools'); import betas
t=pathlib.Path(sys.argv[1]); www=t/'www'; key=t/'k.pem'; app=pathlib.Path('app')
subprocess.run([sys.executable,'tools/pack.py','tests/sample',t/'x.deck','--key',key],check=True,stdout=subprocess.DEVNULL)
body=(t/'x.deck').read_bytes().split(b'\n',1)[1]; base=betas.opened((t/'x.deck').read_bytes().split(b'\n',1)[0].decode())
cover,shot,film=[(app/n).read_bytes() for n in ('cover_vigil.jpg','shop/vigil_1.jpg','play_vigil.ogv')]
about=dict(sub='A word below',tint='12ab34',pitch='Pitch from the case',told=['First line','Second line',7,'x'*500],past=[['0.0.1','The very first one'],'bad',[1,2]])
def case(files,publish=True):
    b=io.BytesIO()
    with zipfile.ZipFile(b,'w') as z:
        for n,data in files.items(): z.writestr(n,data)
    b=b.getvalue(); sha=hashlib.sha256(b).hexdigest()
    if publish: (www/'cases'/f'{sha}.case').write_bytes(b if publish is True else publish(b))
    return dict(size=len(b),sha256=sha)
def line(id,build,**more):
    d=dict(base,id=id,build=build,title=id.capitalize(),notes='Plain notes'); d.update(more); return betas.sign(d,key)
def feed(name,*games): (t/name).write_text(json.dumps(dict(format=1,games=list(games),launcher='',access=access,beta=[secret])))
access=betas.sign(dict(format=1,kind='access',made=1,people=betas.people('Tess:BETA-BETA-BETA:hidden')),key)
full=lambda word: {'cover.jpg':cover,'preview.ogv':film,'shot1.jpg':shot,'shot2.jpg':shot,'about.json':json.dumps(dict(about,sub=word))}
hidden=case({'cover.jpg':cover}); secret=line('hidden__next',3,base='hidden',beta=True,case=hidden)
one,two=case(full('One')),case(full('Two')); small=case({'cover.jpg':cover,'about.json':'{"tint":"red","sub":9,"told":"no","past":{}}','readme.txt':'x'})
flip=lambda b: b[:200]+bytes([b[200]^1])+b[201:]
wrong=case({'cover.jpg':cover+b'1'},flip); longer=case({'cover.jpg':cover+b'2'},lambda b:b+b'more')
evil=[case({'cover.jpg':cover,n:'evil'}) for n in ('../evil.gd','/evil.gd','a/evil.jpg','..\\evil.gd','C:evil.gd')]
nocover=case({'about.json':'{}'}); nopic=case({'cover.jpg':b'not a picture'}); bomb=dict(size=33*2**20,sha256='a'*64)
big=io.BytesIO()
with zipfile.ZipFile(big,'w',zipfile.ZIP_DEFLATED) as z: z.writestr('cover.jpg',b'\0'*(70*2**20))
(www/'cases'/f'{hashlib.sha256(big.getvalue()).hexdigest()}.case').write_bytes(big.getvalue()); big=dict(size=len(big.getvalue()),sha256=hashlib.sha256(big.getvalue()).hexdigest())
gone=case({'cover.jpg':cover+b'3'},False)
bad=dict(wrong=wrong,longer=longer,nocover=nocover,nopic=nopic,big=big,gone=gone,huge=bomb,**{f'evil{i}':c for i,c in enumerate(evil)})
rest=[line(n,1,case=c) for n,c in bad.items()]+[line('small',1,case=small),line('plain',1)]
feed('first.json',line('puzzle',1,case=one),*rest); feed('second.json',line('puzzle',2,case=two),line('plain',1))
(t/'names.json').write_text(json.dumps(dict(one=one['sha256'],two=two['sha256'],small=small['sha256'],hidden=hidden['sha256'],bad=list(bad))))
P
port=$((20000 + RANDOM % 20000)); python3 -m http.server "$port" --bind 127.0.0.1 --directory "$tmp/www" >"$tmp/asked" 2>&1 & server=$!
sleep 1
XDG_DATA_HOME="$tmp/data" timeout 80 godot --headless --path "$tmp/app" -s "$root/tests/cases.gd" -- "$tmp" "http://127.0.0.1:$port/" 2>&1 | grep -v "^Godot\|^$" | head -90; code="${PIPESTATUS[0]}"
[ -z "$(find "$tmp" -name 'evil*' -not -path "$tmp/www/*")" ] && echo "PASS no hostile file was written anywhere" || { echo "FAIL a hostile file was written"; code=1; }
exit $code
