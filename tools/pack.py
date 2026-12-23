"""Build a signed, namespaced Playdeck module from a trusted game folder."""
import argparse, base64, hashlib, io, json, os, pathlib, re, subprocess, zipfile
P=pathlib.Path
ap=argparse.ArgumentParser()
ap.add_argument('game',type=P)
ap.add_argument('output',type=P)
ap.add_argument('--key',type=P,default=P(os.environ.get('PLAYDECK_KEY','../DeckPrivate/catalog.pem')))
args=ap.parse_args()
d=json.loads((args.game/'game.json').read_text())
assert re.fullmatch('[a-z][a-z0-9_]{0,31}',d['id']) and 0<d['build']<2**31
entry=d.pop("entry","Ring.tscn")
assert (args.game/entry).is_file() and entry.endswith(".tscn")
assert not (args.game/"Ring.tscn").exists() or entry=="Ring.tscn"
for field in ['title','genre','players','controls','notes','version']: assert isinstance(d[field],str)
d['format']=1
base=f"games/{d['id']}/{d['build']}/"
buf=io.BytesIO()
with zipfile.ZipFile(buf,'w') as z:
 for f in sorted(args.game.rglob('*')):
  name=f.relative_to(args.game).as_posix()
  if not f.is_file() or f.suffix not in ('.gd','.tscn','.gdshader','.tres','.json','.txt','.ogg','.jpg','.woff2') or name=='game.json' or f.name.startswith('check_') or name.startswith('.'):continue
  if name==entry: name="Ring.tscn"
  # Sounds are stored as they are; the game loads them at run time.
  if f.suffix in ('.ogg','.jpg','.woff2'):
   z.writestr(zipfile.ZipInfo(base+name),f.read_bytes(),compress_type=zipfile.ZIP_STORED)
   continue
  text=f.read_text().replace('res://','res://'+base).replace('user://','user://saves/'+d['id']+'/')
  z.writestr(zipfile.ZipInfo(base+name),text,compress_type=zipfile.ZIP_DEFLATED)
raw=buf.getvalue()
d.update(size=len(raw),sha256=hashlib.sha256(raw).hexdigest())
meta=json.dumps(d,separators=(',',':'),sort_keys=True).encode()
sig=subprocess.run(['openssl','dgst','-sha256','-sign',str(args.key)],input=meta,stdout=subprocess.PIPE,check=True).stdout
header=base64.b64encode(meta)+b'.'+base64.b64encode(sig)+b'\n'
assert len(header)<8192 and len(raw)<32*1024*1024
args.output.write_bytes(header+raw)
print(args.output, d['version'],len(raw))
