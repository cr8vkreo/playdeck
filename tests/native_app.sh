#!/bin/bash
# Games made with Godot's own export (format 2), in the launcher: installing,
# opening, leaving, updating and going back in one go, what they borrow, and
# what is refused. Games in two parts, too: an update fetches only what changed. Once in the editor's engine, once in a finished program when
# the export templates are there. Throwaway key, no network.
# HUGE=1 tests/native_app.sh does something else: one game of 4.7 GB through all
# of it. That takes some minutes and 20 GB of disk, which it gives back.
set -eu
export HUGE=${HUGE:-0}
cd "$(dirname "$0")/.."; root=$PWD; tmp=$(mktemp -d); server=; trap 'kill $server 2>/dev/null || true; rm -rf "$tmp"' EXIT
openssl genrsa -out "$tmp/k.pem" 2048 2>/dev/null
cp -a app "$tmp/app"; openssl rsa -in "$tmp/k.pem" -pubout -out "$tmp/app/catalog.pub" 2>/dev/null
tools/sign_bundled.sh "$tmp/k.pem" "$tmp/app"
python3 - "$tmp" <<'P'
import base64,hashlib,json,pathlib,subprocess,sys,zipfile; sys.path.insert(0,'tools'); import betas,native
t=pathlib.Path(sys.argv[1]); key=t/'k.pem'
KEY='Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":0,"physical_keycode":%d,"key_label":0,"unicode":0,"location":0,"echo":false,"script":null)'
def game(name,number,ticks):
    g=t/'src'/name; g.mkdir(parents=True)
    w=lambda n,s: (g/n).write_text(s)
    w('game.json',json.dumps(dict(id='natty',version=f'0.{number}.0',build=number,title='Natty',genre='TEST',players='1 PLAYER',notes='n',controls='c',native=True)))
    w('project.godot',f'config_version=5\n[application]\nconfig/name="Natty"\n[input]\nnatty_jump={{\n"deadzone": 0.35,\n"events": [{KEY%74}]\n}}\nui_accept={{\n"deadzone": 0.5,\n"events": [{KEY%75}]\n}}\n[physics]\ncommon/physics_ticks_per_second={ticks}\n[shader_globals]\nnatty_glow={{\n"type": "color",\n"value": Color(1, 0.5, 0, 1)\n}}\n')
    w('runner.gd',f'class_name NattyRunner\nextends RefCounted\nstatic var made := 0\nfunc number() -> int:\n\tmade += 1\n\treturn {number}\n')
    w('fast.gd','class_name NattyFast\nextends NattyRunner\nfunc twice() -> int: return number() * 2\n')
    w('glow.gdshader','shader_type canvas_item;\nglobal uniform vec4 natty_glow : source_color;\nvoid fragment() { COLOR = natty_glow; }\n')
    w('words.json','{"hello": %d}'%number); w('trophies.json','[{"id":"one","tier":"bronze","name":"One"}]')
    w('ring.gd','''extends Node2D
var fast: NattyFast = NattyFast.new()
var runner := NattyRunner.new()
func answer() -> Array:
	var f := FileAccess.open("user://mark.txt", FileAccess.READ_WRITE if FileAccess.file_exists("user://mark.txt") else FileAccess.WRITE)
	f.seek_end(); f.store_string(str(runner.number())); f.close()
	return [runner.number(), fast.twice(), fast is NattyRunner, JSON.parse_string(FileAccess.get_file_as_string("res://words.json")).hello, $Pic.texture.get_width(), InputMap.has_action("natty_jump"), Engine.physics_ticks_per_second]
''')
    w('Ring.tscn','[gd_scene format=3]\n[ext_resource type="Script" path="res://ring.gd" id="1"]\n[ext_resource type="Texture2D" path="res://pic.png" id="2"]\n[ext_resource type="Shader" path="res://glow.gdshader" id="3"]\n[sub_resource type="ShaderMaterial" id="m"]\nshader = ExtResource("3")\n[node name="Ring" type="Node2D"]\nscript = ExtResource("1")\n[node name="Pic" type="Sprite2D" parent="."]\nposition = Vector2(300, 300)\ntexture = ExtResource("2")\n[node name="Glow" type="ColorRect" parent="."]\nmaterial = SubResource("m")\noffset_left = 500.0\noffset_right = 700.0\noffset_bottom = 200.0\n')
    subprocess.run(['python3','-c','import sys,zlib,struct;n=int(sys.argv[2]);c=lambda k,d:struct.pack(">I",len(d))+k+d+struct.pack(">I",zlib.crc32(k+d));open(sys.argv[1],"wb").write(b"\\x89PNG\\r\\n\\x1a\\n"+c(b"IHDR",struct.pack(">IIBBBBB",n,n,8,2,0,0,0))+c(b"IDAT",zlib.compress((b"\\0"+b"\\x40\\x90\\xff"*n)*n))+c(b"IEND",b""))',str(g/'pic.png'),str(32*number)],check=True)
    return g
def deck(out,zip_,**more):
    b=zip_.read_bytes(); d=dict(id='natty',version='0.1.0',build=1,title='Natty',genre='TEST',players='1 PLAYER',notes='n',controls='c',format=2,engine='4.8',source='0'*64,size=len(b),sha256=hashlib.sha256(b).hexdigest()); d.update(more)
    (t/out).write_bytes(betas.sign(d,key).encode()+b'\n'+b)
one,two=game('one',1,90),game('two',2,120)
for g,id,at,out in [(one,'natty',1,'1.zip'),(two,'natty',2,'2.zip'),(two,'natty','past','p.zip'),(one,'fixed','live','a.zip'),(two,'fixed','live','b.zip')]: native.export(g,id,at,t/out)
deck('one.deck',t/'1.zip'); deck('two.deck',t/'2.zip',version='0.2.0',build=2)
deck('fixed1.deck',t/'a.zip',id='fixed',build=1,at='live'); deck('fixed2.deck',t/'b.zip',id='fixed',build=2,at='live')
deck('ahead.deck',t/'2.zip',version='0.3.0',build=3,engine='4.99'); deck('other.deck',t/'2.zip',version='0.3.0',build=3,engine='5.0'); deck('past.deck',t/'p.zip',version='0.3.0',build=3,engine='4.7',at='past')
deck('bright.deck',t/'2.zip',id='bright',build=5,renderer='forward_plus'); deck('strange.deck',t/'2.zip',id='strange',build=5,renderer='opengl3 --script x')
deck('later.deck',t/'2.zip',build=4,format=3); deck('at.deck',t/'2.zip',build=4,at='../x')
with zipfile.ZipFile(t/'2.zip') as a, zipfile.ZipFile(t/'odd.zip','w') as z:
    for n in a.namelist(): z.writestr(n,a.read(n))
    z.writestr('library.gd','extends Node')
deck('odd.deck',t/'odd.zip',id='odd',at='2')
# A game in two parts: what the first build had is the base, a deck has only what changed since.
www=t/'www'; (www/'decks').mkdir(parents=True)
import os
(one/'blob.bin').write_bytes(os.urandom(17*2**20)); (two/'blob.bin').write_bytes((one/'blob.bin').read_bytes())
for g,at,out in [(one,'live','base1.zip'),(two,'live','whole2.zip'),(two,'later','base2.zip')]: native.export(g,'duo',at,t/out)
def rest(new,old,at,out):
    with zipfile.ZipFile(new) as n, zipfile.ZipFile(old) as o, zipfile.ZipFile(out,'w',zipfile.ZIP_DEFLATED) as z:
        have=set(o.namelist())
        for x in n.namelist():
            if x==f'games/duo/{at}/settings.cfg' or x not in have or n.read(x)!=o.read(x): z.writestr(x,n.read(x))
def base(f):
    b=f.read_bytes(); sha=hashlib.sha256(b).hexdigest(); to=www/'releases'/f'content-{sha}'; to.mkdir(parents=True)
    for i in range(0,len(b),16*2**20): (to/f'part-{i//(16*2**20):03d}.bin').write_bytes(b[i:i+16*2**20])
    return dict(size=len(b),sha256=sha)
b1,b2=base(t/'base1.zip'),base(t/'base2.zip')
rest(t/'base1.zip',t/'base1.zip','live',t/'d1.zip'); rest(t/'whole2.zip',t/'base1.zip','live',t/'d2.zip'); rest(t/'base2.zip',t/'base2.zip','later',t/'d3.zip')
for n,at,b in [(1,'live',b1),(2,'live',b1),(3,'later',b2)]: deck(f'www/decks/duo-{n}.deck',t/f'd{n}.zip',id='duo',title='Duo',version=f'0.{n}.0',build=n,at=at,extra=b)
(t/'alone').mkdir(); (t/'alone/duo.deck').write_bytes((www/'decks/duo-3.deck').read_bytes()); (t/'usb').mkdir(); (t/'usb/duo.deck').write_bytes((www/'decks/duo-3.deck').read_bytes()); (t/'usb'/f"base-{b2['sha256']}.zip").write_bytes((t/'base2.zip').read_bytes())
if os.environ['HUGE']!='0':
    # Every 64 KiB block has its number in it, so a wrong offset shows.
    import shutil
    shutil.rmtree(www/'releases'); big=t/'huge.zip'; shutil.copy(t/'base1.zip',big)
    with zipfile.ZipFile(big,'a',zipfile.ZIP_STORED) as z:
        with z.open(zipfile.ZipInfo('games/duo/live/huge.bin'),'w',force_zip64=True) as f:
            for i in range(4700*16): f.write(i.to_bytes(8,'little')*8192)
        z.writestr('games/duo/live/last.bin',b''.join(i.to_bytes(8,'little') for i in range(100000)))
    with big.open('rb') as f: b1=dict(size=big.stat().st_size,sha256=hashlib.file_digest(f,'sha256').hexdigest())
    for n in (1,2): deck(f'www/decks/duo-{n}.deck',t/f'd{n}.zip',id='duo',title='Duo',version=f'0.{n}.0',build=n,at='live',extra=b1)
    (t/'stick').mkdir(); shutil.copy(www/'decks/duo-1.deck',t/'stick/duo.deck'); os.link(big,t/f"stick/base-{b1['sha256']}.zip")
(t/'bases.json').write_text(json.dumps([b1,b2]))
line=lambda n:(t/n).read_bytes().split(b'\n',1)[0].decode()
def feed(name,**more): (t/name).write_text(json.dumps(dict(dict(format=1,games=[],launcher=''),**more)))
for n in (1,2,3): feed(f'duo{n}.json',native=[line(f'www/decks/duo-{n}.deck')])
feed('feed.json',native=[line('two.deck'),line('later.deck')]); feed('ahead.json',native=[line('ahead.deck')]); bad=line('two.deck'); feed('forged.json',native=[bad[:-8]+('AAAA' if bad[-8:-4]!='AAAA' else 'BBBB')+bad[-4:]])
P
python3 tools/pack.py tests/sample "$tmp/old.deck" --key "$tmp/k.pem" >/dev/null
[ -d "$tmp/app/.godot" ] || timeout 100 godot --headless --path "$tmp/app" --import >/dev/null 2>&1 || true
cat > "$tmp/serve.py" <<'P'
# Notes what is asked for. The second piece of a base fails the first time.
import functools,http.server,os,re,sys
seen=[]
class S(http.server.SimpleHTTPRequestHandler):
    def do_GET(self):
        seen.append(self.path); open(sys.argv[2],'a').write(self.path+'\n')
        if os.environ['HUGE']=='0' and self.path.endswith('part-001.bin') and seen.count(self.path)==1: return self.send_error(503)
        big=re.fullmatch('/releases/content-[0-9a-f]{64}(?:-([0-9]+))?/part-([0-9]{3,}).bin',self.path)
        if big and os.environ['HUGE']!='0': return self.piece(int(big[1] or 0),int(big[2]))
        super().do_GET()
    def piece(self,release,n):
        # Pieces of 5 MiB, so that there are more than 900. One breaks off in the middle.
        size=5*2**20
        if release!=n//900: return self.send_error(404)
        with open(sys.argv[1]+'/../huge.zip','rb') as f: f.seek(n*size); data=f.read(size)
        self.send_response(200); self.send_header('Content-Length',str(len(data))); self.end_headers()
        if n==925 and seen.count(self.path)==1: self.wfile.write(data[:size//2]); self.wfile.flush(); return self.connection.close()
        self.wfile.write(data)
    def log_message(self,*a): pass
http.server.ThreadingHTTPServer(('127.0.0.1',int(sys.argv[3])),functools.partial(S,directory=sys.argv[1])).serve_forever()
P
run() {
	port=$((20000 + RANDOM % 20000)); : > "$tmp/asked"; rm -f "$tmp/stop"
	python3 "$tmp/serve.py" "$tmp/www" "$tmp/asked" "$port" 2>/dev/null & server=$!
	# Another device on the same Wi-Fi, with the game.
	XDG_DATA_HOME="$tmp/$1-host" timeout $((HUGE ? 1500 : 100)) "${@:2}" "$tmp" --host >"$tmp/$1-host.log" 2>&1 & host=$!
	XDG_DATA_HOME="$tmp/$1" timeout $((HUGE ? 1500 : 90)) "${@:2}" "$tmp" "http://127.0.0.1:$port/" $([ $HUGE = 0 ] || echo --huge) >"$tmp/$1.log" 2>&1 || bad=1
	touch "$tmp/stop"; wait $host || true; kill $server 2>/dev/null || true
	 grep -E "^(PASS|FAIL|TIME|Engine|Native)|ERROR" -A1 "$tmp/$1.log" | grep -vE "^--|^WARNING" | sed "s/^/$1: /" | head -90
	if grep -q "invalid UID" "$tmp/$1.log"; then echo "$1: FAIL a uid:// number was not known"; bad=1; fi; }
bad=0
run editor godot --headless --path "$tmp/app" -s "$root/tests/native_app.gd" --
if [ $HUGE = 0 ] && [ -n "$(ls "$HOME"/.local/share/godot/export_templates/4.8*/linux_release.x86_64 2>/dev/null)" ]; then
	# A finished program runs no script from outside, so there the test is the
	# program itself. That also gives the launcher a class name of its own to keep.
	(echo "class_name NativeTest"; cat "$root/tests/native_app.gd") > "$tmp/app/native_test.gd"
	printf '[gd_scene format=3]\n[node name="Blank" type="Node"]\n' > "$tmp/app/Blank.tscn"
	sed -i 's|^run/main_scene=.*|run/main_scene="res://Blank.tscn"\nrun/main_loop_type="NativeTest"|' "$tmp/app/project.godot"
	godot --headless --path "$tmp/app" --import >/dev/null 2>&1 || true
	# The lock is the one in tools/native.py: two exports at once spoil each other.
	mkdir -p "$tmp/bin"; flock "${TMPDIR:-/tmp}/native-export.lock" godot --headless --path "$tmp/app" --export-release Linux "$tmp/bin/play" >"$tmp/export.log" 2>&1
	run finished "$tmp/bin/play" --headless --
fi
exit $bad
