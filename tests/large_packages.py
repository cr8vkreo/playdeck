"""Exercise the real launcher data path with disposable keys and loopback HTTP."""
import base64, functools, http.server, json, os, pathlib, shutil, subprocess, sys, tempfile, threading, zipfile
P = pathlib.Path
root = P(__file__).resolve().parents[1]
sys.path.insert(0, str(root/'tools'))
from publish_media import publish

class Server(http.server.SimpleHTTPRequestHandler):
    requests = []
    def do_GET(self):
        self.requests.append(self.path)
        if self.path.endswith('part-001.bin') and self.requests.count(self.path) == 1:
            self.send_error(503)
            return
        super().do_GET()
    def log_message(self,*args): pass

with tempfile.TemporaryDirectory() as directory:
    tmp = P(directory)
    app = tmp/'app'; src = tmp/'game'; out = tmp/'out'; decks = out/'decks'
    for folder in (app,src,decks): folder.mkdir(parents=True)
    for name in ('studio','keep','vault','native','parts','wifi','releases'):
        shutil.copy(root/'app'/(name+'.gd'), app)
    shutil.copy(root/'tools/demo_media.gd', app)
    shutil.copy(root/'tests/large_packages.gd', app)
    (app/'project.godot').write_text('config_version=5\n[application]\nconfig/version="0.38.0"\n')
    (app/'home.gd').write_text('extends Node\nstatic func clock_text(): return ""\n')
    key=tmp/'key.pem'
    subprocess.run(['openssl','genrsa','-out',key,'2048'],check=True,stderr=subprocess.DEVNULL)
    subprocess.run(['openssl','pkey','-in',key,'-pubout','-out',app/'catalog.pub'],check=True)
    (src/'Ring.tscn').write_text('[gd_scene load_steps=2 format=3]\n[ext_resource type="Script" path="res://ring.gd" id="1"]\n[node name="Toy" type="Node"]\nscript = ExtResource("1")\n')
    (src/'ring.gd').write_text('extends Node\nvar media := "res://optional/test.bin"\n')
    (src/'sample.png').write_bytes(base64.b64decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII='))
    def pack(n):
        spec = dict(id='toy',version=f'1.0.{n}',build=n,title='Toy',genre='TEST',players='1',notes='Test',controls='None')
        (src/'game.json').write_text(json.dumps(spec))
        dst=decks/f'toy-{n}.deck'
        subprocess.run([sys.executable,root/'tools/pack.py',src,dst,'--key',key],check=True)
        with dst.open('rb') as f: return f.readline().strip().decode()
    pack(1)
    (src/'optional').mkdir()
    (src/'optional/test.bin').write_bytes(b'bonus')
    with (src/'big.bin').open('wb') as f: f.truncate(int(os.environ.get('DECK_TEST_MIB','34'))<<20)
    line=pack(2)
    with zipfile.ZipFile(tmp/'demo.zip','w',compression=zipfile.ZIP_DEFLATED) as z:
        z.writestr('game.json',(src/'game.json').read_bytes())
        z.writestr('Ring.tscn',(src/'Ring.tscn').read_bytes())
        z.writestr('a.bin',bytes(36<<20))
        z.writestr('b.bin',bytes(36<<20))
    (out/'feed.json').write_text(json.dumps(dict(format=1,games=[line],beta=[],launcher='')))
    def fake_upload(tag,wanted,batches):
        destination=out/'releases'/tag
        destination.mkdir(parents=True)
        for some in batches:
            for part in some: shutil.copy(part,destination)
        assert {p.name:p.stat().st_size for p in destination.iterdir()}==wanted
    publish(out,fake_upload)
    assert not (decks/'toy-2.deck').exists() and (decks/'toy-1.deck').exists()
    with http.server.ThreadingHTTPServer(('127.0.0.1',0),functools.partial(Server,directory=str(out))) as server:
        threading.Thread(target=server.serve_forever,daemon=True).start()
        url='http://127.0.0.1:%s/' % server.server_port
        run=subprocess.run(['godot','--headless','--path',app,'-s','large_packages.gd','--',str(tmp),url],
            env=dict(os.environ,XDG_DATA_HOME=str(tmp/'data'),HOME=str(tmp)),text=True,stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,timeout=240)
        print(run.stdout)
        assert run.returncode == 0 and "All package checks passed" in run.stdout and "ERROR:" not in run.stdout
        assert sum(x.endswith('part-000.bin') for x in Server.requests)==2, Server.requests
        server.shutdown()
