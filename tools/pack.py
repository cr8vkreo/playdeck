"""Build a signed, namespaced Playdeck module from a trusted game folder."""
import argparse, base64, hashlib, shutil, sys, tempfile, json, os, pathlib, re, subprocess, zipfile
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import native
P=pathlib.Path
ap=argparse.ArgumentParser()
ap.add_argument('game',type=P)
ap.add_argument('output',type=P)
ap.add_argument('--key',type=P,default=P(os.environ.get('PLAYDECK_KEY','../DeckPrivate/catalog.pem')))
# A beta sits beside the real game: a name of its own, and so its own saves.
ap.add_argument('--beta',metavar='NAME',help='publish as a beta, e.g. mike')
ap.add_argument('--label',default='')
ap.add_argument('--build',type=int)
args=ap.parse_args()
# Never follow a link out of the folder: it could carry a file of this machine.
for f in [args.game/'game.json',*args.game.rglob('*')]:
 if f.is_symlink(): raise SystemExit(f'{f} is a link. Put the file itself there.')
d=json.loads((args.game/'game.json').read_text())
if args.beta:
 KNOWN=('id','version','build','title','genre','players','seats','notes','controls','entry')
 d={k:v for k,v in d.items() if k in KNOWN}
 assert re.fullmatch('[a-z0-9]{1,14}',args.beta)
 d.update(beta=True,base=d['id'],branch=args.beta,title=d['title']+' · '+(args.label or 'BETA')[:18],id=d['id']+'__'+args.beta)
if args.build: d['build']=args.build
assert re.fullmatch('[a-z][a-z0-9_]{0,31}',d['id']) and 0<d['build']<2**31
entry=d.pop("entry","Ring.tscn")
assert (args.game/entry).is_file() and entry.endswith(".tscn")
assert not (args.game/"Ring.tscn").exists() or entry=="Ring.tscn"
for field in ['title','genre','players','controls','notes','version']: assert isinstance(d[field],str)
d['format']=1
base=f"games/{d['id']}/{d['build']}/"
MAX = 512 * 1024**2
TEXT = {'.gd', '.tscn', '.gdshader', '.gdshaderinc', '.tres', '.json', '.txt'}
MEDIA = {'.ogg', '.jpg', '.jpeg', '.woff2', '.png', '.webp', '.glb', '.wav', '.ttf', '.otf', '.bin'}
BLOCK = 1024**2
# These fields must always be derived from the package, never the project.
for k in ('extra', 'delivery', 'case', 'source', 'engine', 'at', 'include', 'exclude', 'renderer'): d.pop(k, None)
is_native = json.loads((args.game/'game.json').read_text()).get('native') is True
d.pop('native', None)
if entry.startswith('optional/') or not (args.game/entry).resolve().is_relative_to(args.game.resolve()):
    raise SystemExit('The entry scene must be inside the base game.')
def fingerprint(path):
    digest = hashlib.sha256()
    with path.open('rb') as src:
        for piece in iter(lambda: src.read(BLOCK), b''):
            digest.update(piece)
    size = path.stat().st_size
    if not 0 < size <= MAX:
        raise SystemExit(f'{path.name} exceeds 512 MiB or is empty')
    return dict(size=size, sha256=digest.hexdigest())

with tempfile.TemporaryDirectory(dir=args.output.parent) as temp:
    tmp = P(temp).resolve()
    archive = tmp / 'module.zip'
    extras = []
    if is_native:
        # Godot has packed it. The publisher does that before the key is here; on this machine it happens now.
        ready = os.environ.get('PLAYDECK_NATIVE')
        if ready:
            ready = P(ready) / f"{d['id']}-{d['build']}.zip"
            if not ready.is_file(): raise SystemExit(f'{ready.name} was not exported')
            shutil.copy(ready, archive); more = ready.with_suffix('.json')
            if more.is_file(): d.update(json.loads(more.read_text()))
            base_pack = ready.with_suffix('.base.zip')      # only when there is a new one
        elif os.environ.get('GITHUB_ACTIONS'): raise SystemExit('Godot never opens a project beside the signing key. Is .github/workflows/publish.yml on this branch the one from main?')
        else: native.export(args.game, d['id'], d['build'], archive)
        # Launchers before 0.40 do not know format 2. See publish.py for how they are kept from it.
        d.update(format=2, engine=native.engine(), source=native.source(args.game))
        if native.renderer(args.game) != 'gl_compatibility': d['renderer'] = native.renderer(args.game)
    else:
      with zipfile.ZipFile(archive, 'w') as z:
        for f in sorted(args.game.rglob('*')):
            rel = f.relative_to(args.game)
            name = rel.as_posix()
            if not f.is_file() or any(x.startswith('.') for x in rel.parts):
                continue
            if name in ('game.json', 'project.godot', 'STARTED-FROM.json', 'READ ME FIRST.txt') or name.startswith('case/') or f.name.startswith('check_') or f.suffix in ('.import', '.uid', '.md'):
                continue
            if ':' in name or chr(92) in name:
                raise SystemExit(f'Invalid resource path: {name}')
            if name.startswith('optional/'):
                if f.suffix not in MEDIA:
                    raise SystemExit(f'{name}: optional packs are data only')
                extras.append([base + name, str(f.resolve())])
                continue
            item = zipfile.ZipInfo(base + ('Ring.tscn' if name == entry else name))
            if f.suffix in MEDIA:
                # Match writestr's deterministic file metadata on old packages.
                item.file_size = f.stat().st_size
                if item.file_size > MAX: raise SystemExit(f'{name} exceeds 512 MiB')
                with f.open('rb') as src, z.open(item, 'w') as out:
                    shutil.copyfileobj(src, out, BLOCK)
            elif f.suffix in TEXT:
                text = f.read_text().replace('res://','res://'+base).replace('user://','user://saves/'+d['id']+'/')
                z.writestr(item, text, compress_type=zipfile.ZIP_DEFLATED)
            else:
                raise SystemExit(f'{name} cannot travel in a package. Convert it to a supported resource.')
    d.update(fingerprint(archive))
    shown = native.case(args.game, tmp / 'case')
    if shown: d['case'] = shown
    if d['size'] >= 32 * BLOCK:
        d['delivery'] = 'parts-v1'
    if extras:
        if sum(P(path).stat().st_size for _, path in extras) > MAX:
            raise SystemExit('Optional media exceed 512 MiB')
        pack = tmp / 'media.pck'
        spec = tmp / 'files.json'
        spec.write_text(json.dumps(extras))
        script = P(__file__).resolve().with_name('media_pack.gd')
        # Do not open the supplied game as a project or inherit signing secrets.
        env = {k: os.environ[k] for k in ('PATH','HOME','LANG') if k in os.environ}
        subprocess.run(['godot','--headless','--script',str(script),'--',str(spec),str(pack)],
                       cwd=tmp, env=env, check=True, timeout=300)
        d['extra'] = fingerprint(pack)
    meta=json.dumps(d,separators=(',',':'),sort_keys=True).encode()
    sig=subprocess.run(['openssl','dgst','-sha256','-sign',str(args.key)],input=meta,stdout=subprocess.PIPE,check=True).stdout
    header=base64.b64encode(meta)+b'.'+base64.b64encode(sig)+bytes([10])
    if len(header)>=8192: raise SystemExit('Package metadata exceeds the header limit')
    with (tmp/'signed').open('wb') as out, archive.open('rb') as src:
        out.write(header)
        shutil.copyfileobj(src,out,BLOCK)
    if extras: pack.replace(args.output.with_suffix('.pck'))
    elif is_native and ready and base_pack.is_file(): shutil.copy(base_pack, args.output.with_suffix('.pck'))
    if shown: (tmp / 'case').replace(args.output.with_suffix('.case'))
    (tmp/'signed').replace(args.output)
print(args.output, d['version'],d['size'])
