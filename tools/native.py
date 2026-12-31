"""Pack a game with Godot's own export.

  python3 tools/native.py export GAME ID BUILD OUT.zip     one game, on this machine
  python3 tools/native.py prepare UPDATES OUT              every game that needs it, for the publisher

A game with "native": true in its game.json is an ordinary Godot project. Godot
imports it and exports it (--export-pack), so models, pictures and sounds arrive
ready to use. It is staged under res://games/ID/BUILD/ first: that way several
games fit into one launcher without touching each other.

A game of some size is published in two packs for the same folder: the base, sent
once, and beside it the files that changed since. An update is only the second one.

The publisher runs "prepare" before the signing key is on the machine, as Godot
opens the projects here. pack.py then signs what lies in PLAYDECK_NATIVE.
"""
import contextlib, hashlib, json, os, pathlib, re, shutil, struct, subprocess, sys, tempfile, zipfile
P = pathlib.Path
ROOT = P(__file__).resolve().parent.parent
TEXT = {'.gd', '.tscn', '.gdshader', '.gdshaderinc', '.tres', '.json', '.txt', '.cfg'}
RAW = ['*.json', '*.txt', '*.cfg', '*.csv', '*.dat', '*.bin']      # read with FileAccess, so they travel as they are
CASE = {'cover.jpg', 'preview.ogv', 'shot1.jpg', 'shot2.jpg', 'shot3.jpg', 'about.json'}
PRESET = '''[preset.0]
name="pack"
platform="Linux"
runnable=false
export_filter="all_resources"
include_filter="{0}"
exclude_filter=""
script_export_mode=2
[preset.0.options]
binary_format/architecture="x86_64"
texture_format/s3tc_bptc=true
texture_format/etc2_astc=false
'''

def files(folder):
    """Everything that belongs to the game, without what Godot or git keep beside it."""
    for f in sorted(folder.rglob('*')):
        rel = f.relative_to(folder)
        if f.is_symlink(): raise SystemExit(f'{rel} is a link. Put the file itself there.')
        if f.is_file() and not any(x.startswith('.') for x in rel.parts): yield f, rel.as_posix()

def source(folder):
    """What the game is made of. As long as this stays the same, the published build stays too."""
    h = hashlib.sha256()
    for f, name in files(folder):
        h.update(f'{name}\0{f.stat().st_size}\0'.encode())
        with f.open('rb') as src: shutil.copyfileobj(src, type('', (), {'write': staticmethod(h.update)}))
    return h.hexdigest()

def engine(): return '.'.join(os.environ.get('GODOT_VERSION', '4.8').split('.')[:2])

def renderer(folder):
    """The renderer the project asks for. The launcher starts itself anew with it when it is not its own."""
    f = P(folder) / 'project.godot'; m = re.search(r'^renderer/rendering_method="(\w+)"', section(f.read_text(encoding='utf-8'), 'rendering'), re.M) if f.is_file() else None
    how = m.group(1) if m else 'gl_compatibility'
    if how not in ('gl_compatibility', 'mobile', 'forward_plus'): raise SystemExit(f'project.godot: unknown renderer {how}')
    return how

def link(src, to):
    """A second name for the same file, or a copy where that cannot be: large games should not need the disk twice."""
    try: os.link(src, to)
    except OSError: shutil.copy(src, to)

def add(src, item, to):
    """One file from one ZIP into another, a piece at a time."""
    new = zipfile.ZipInfo(item.filename); new.compress_type = zipfile.ZIP_DEFLATED; new.file_size = item.file_size
    with src.open(item) as a, to.open(new, 'w') as b: shutil.copyfileobj(a, b, 1024**2)

def next_build(was, at): return max(at, was['build'] + 1) if was else at

def section(text, name):
    """One [section] of a Godot settings file, word for word."""
    m = re.search(rf'^\[{re.escape(name)}\][^\n]*\n(.*?)(?=^\[[\w./]+\][ \t]*$|\Z)', text, re.M | re.S)
    return m.group(1).strip() if m else ''

def uids(path):
    """Godot's list of uid:// numbers. It has one per program, the launcher's own, so a game's is lent to it."""
    b = path.read_bytes(); at = 4
    for _ in range(struct.unpack_from('<I', b)[0]):
        number, long = struct.unpack_from('<qi', b, at); at += 12; yield b[at:at + long].decode(), number; at += long

def refuse(folder, names):
    """What would run while Godot imports the project, or cannot work inside the launcher."""
    for name in names:
        f = folder / name
        if name.endswith(('.gdextension', '.dll', '.so', '.dylib', '.cs')) or f.name == 'plugin.cfg': raise SystemExit(f'{name}: a game brings no programs or editor plugins')
        if name.endswith('.gd') and re.search(r'^\s*@tool\b|^\s*extends\s+Editor', f.read_text(encoding='utf-8'), re.M): raise SystemExit(f'{name}: scripts that run in the editor stay out of the package. Name it check_... or list it under "exclude" in game.json')
        if name.endswith('.import') and re.search(r'^import_script/path="[^"]+"', f.read_text(encoding='utf-8'), re.M): raise SystemExit(f'{name}: import scripts are not allowed')
    project = folder / 'project.godot'
    if project.is_file() and section(project.read_text(encoding='utf-8'), 'autoload'): raise SystemExit('project.godot: the launcher owns the running program, so a game has no autoloads. Use preload with static variables, or a node in the entry scene')
    if (folder / 'optional').is_dir(): raise SystemExit('optional/ is for the old packages. Everything can be in a native one')

def godot(project, *args):
    env = {k: os.environ[k] for k in ('PATH', 'HOME', 'LANG') if k in os.environ}      # never a secret
    r = subprocess.run(['godot', '--headless', '--path', str(project), *args], env=env, capture_output=True, text=True, timeout=4 * 3600)
    log = r.stdout + r.stderr; bad = [x for x in log.splitlines() if re.search(r'SCRIPT ERROR|Parse Error|Failed to load|Error importing|Cannot export', x)]
    if r.returncode or bad: raise SystemExit('Godot could not pack the game: ' + (' | '.join(bad[:4]) or log[-600:]))
    return log

@contextlib.contextmanager
def turn():
    """One export at a time on this machine: Godot 4.8 builds every pack in the same file, /tmp/packtmp."""
    with open(P(tempfile.gettempdir()) / 'native-export.lock', 'w') as f:
        try: import fcntl; fcntl.flock(f, fcntl.LOCK_EX)
        except ImportError: pass
        yield

def export(folder, gid, at, out):
    """The whole game as Godot packs it, for res://games/GID/AT/. Returns what each scene and model in it was made of."""
    folder, out = P(folder), P(out).resolve(); d = json.loads((folder / 'game.json').read_text(encoding='utf-8')); entry = d.get('entry', 'Ring.tscn')
    leave = {'game.json', 'project.godot', 'export_presets.cfg', 'settings.cfg', 'STARTED-FROM.json', 'READ ME FIRST.txt', *d.get('exclude', [])}
    names = [n for _, n in files(folder) if n not in leave and not n.startswith('case/') and not P(n).name.startswith('check_') and not n.endswith('.md')]
    names = [n for n in names if not (n.endswith(('.import', '.uid')) and n.rsplit('.', 1)[0] not in names)]
    refuse(folder, names); base = f'games/{gid}/{at}/'
    if entry not in names: raise SystemExit(f'{entry} is missing')
    text = lambda s: re.sub(r'res://(?!\.godot)', 'res://' + base, s).replace('user://', f'user://saves/{gid}/')
    with tempfile.TemporaryDirectory() as t:
        p = P(t) / 'project'
        for n in names:
            to = p / base / ('Ring.tscn' if n == entry else n); to.parent.mkdir(parents=True, exist_ok=True)
            if n.endswith('.import'):
                # Only the choices made for this file. Where the result lies is found out anew.
                s = (folder / n).read_text(encoding='utf-8'); to.write_text('[remap]\n' + ''.join(x + '\n' for x in section(s, 'remap').splitlines() if re.match('(importer|importer_version|type)=', x)) + f'\n[deps]\nsource_file="res://{base}{n[:-7]}"\n\n[params]\n' + text(section(s, 'params')) + '\n', encoding='utf-8', newline='\n')
            elif P(n).suffix in TEXT:
                to.write_text(text((folder / n).read_text(encoding='utf-8')), encoding='utf-8', newline='\n')
            else: link((folder / n).resolve(), to)      # Godot only reads these
        own = (folder / 'project.godot').read_text(encoding='utf-8') if (folder / 'project.godot').is_file() else ''
        parts = {k: section(own, k) for k in ('importer_defaults', 'shader_globals')}
        (p / 'project.godot').write_text('config_version=5\n[application]\nconfig/name="pack"\n[rendering]\nrenderer/rendering_method="' + renderer(folder) + '"\nrenderer/rendering_method.mobile="gl_compatibility"\ntextures/vram_compression/import_s3tc_bptc=true\n' + ''.join(f'[{k}]\n{text(v)}\n' for k, v in parts.items() if v), encoding='utf-8')
        (p / 'export_presets.cfg').write_text(PRESET.format(','.join(RAW + list(d.get('include', [])))), encoding='utf-8')
        godot(p, '--import')
        # The settings of the game that matter while it runs. The launcher lends them to it.
        ticks = re.search(r'^common/physics_ticks_per_second=(\d+)', section(own, 'physics'), re.M); known = p / '.godot/global_script_class_cache.cfg'
        fps = re.search(r'^run/max_fps=(\d+)', section(own, 'application'), re.M)
        classes = re.search(r'^list=.*', known.read_text(encoding='utf-8'), re.M | re.S) if known.is_file() else None
        lend = {'input': text(section(own, 'input')), 'shader_globals': parts['shader_globals'] and text(parts['shader_globals']), 'physics': f'ticks={ticks.group(1)}' if ticks else '', 'display': f'max_fps={fps.group(1)}' if fps else '', 'classes': classes.group().strip() if classes else '',
                'uids': 'list=' + json.dumps({k: v for k, v in uids(p / '.godot/uid_cache.bin') if k.startswith('res://' + base)}, indent=0)}
        (p / base / 'settings.cfg').write_text(''.join(f'[{k}]\n{v}\n\n' for k, v in lend.items() if v), encoding='utf-8')
        made = P(t) / 'made.zip'
        with turn(): godot(p, '--export-pack', 'pack', str(made))
        with zipfile.ZipFile(made) as z, zipfile.ZipFile(P(t) / 'clean.zip', 'w', zipfile.ZIP_DEFLATED) as c:
            have = set(z.namelist())
            if base + 'Ring.tscn' not in have and base + 'Ring.tscn.remap' not in have: raise SystemExit('Godot left out the entry scene')
            # The launcher has these for itself.
            for i in z.infolist():
                if i.filename in ('project.binary', 'export_presets.cfg', '.godot/uid_cache.bin', '.godot/global_script_class_cache.cfg', '.godot/extension_list.cfg'): continue
                if not i.filename.startswith((base, '.godot/imported/', '.godot/exported/')): raise SystemExit(f'Unexpected file in the export: {i.filename}')
                add(z, i, c)
        made.unlink()
        # Godot gives the parts of a scene new random numbers each time. Whether one is still the same shows in the file it came from.
        made_of = {}
        for n in names:
            if P(n).suffix not in ('.tscn', '.tres', '.glb', '.gltf', '.fbx', '.blend', '.obj'): continue
            h = hashlib.sha256((p / base / n if n != entry else p / base / 'Ring.tscn').read_bytes())
            if n + '.import' in names: h.update(text((folder / (n + '.import')).read_text(encoding='utf-8')).encode())
            made_of[hashlib.md5(f"res://{base}{'Ring.tscn' if n == entry else n}".encode()).hexdigest()] = h.hexdigest()
        shutil.move(P(t) / 'clean.zip', out)
    return made_of

SPLIT = int(os.environ.get('NATIVE_SPLIT', 4 * 1024**2))      # smaller games stay in one piece

def contents(pack, made_of):
    """Name -> [check, packed size] of every file in a pack."""
    out = {}
    with zipfile.ZipFile(pack) as z:
        for i in z.infolist():
            origin = next((made_of[m] for m in re.findall('[0-9a-f]{32}', i.filename) if m in made_of), None) if i.filename.startswith('.godot/') and i.filename.endswith(('.scn', '.res')) else None
            out[i.filename] = [origin or f'{i.CRC:08x}-{i.file_size}', i.compress_size]
    return out

def split(folder, gid, build, out, base):
    """OUT/GID-BUILD.zip, what a player with the base still needs, and .json, what pack.py puts in the signed line. A new base comes as .base.zip and .base.json."""
    name = f'{gid}-{build}'; whole = out / f'{name}.whole'; to = out / f'{name}.zip'
    if base and base.get('engine') == engine():
        now = contents(whole, export(folder, gid, base['at'], whole)); changed = [n for n in now if now[n][0] != base['files'].get(n) or n.endswith('/settings.cfg')]
        if sum(now[n][1] for n in changed) <= max(SPLIT, base['extra']['size'] // 3):
            with zipfile.ZipFile(whole) as z, zipfile.ZipFile(to, 'w', zipfile.ZIP_DEFLATED) as c:
                for n in changed: add(z, z.getinfo(n), c)
            whole.unlink(); (out / f'{name}.json').write_text(json.dumps({'at': base['at'], 'extra': base['extra']})); return
    now = contents(whole, export(folder, gid, build, whole))
    if whole.stat().st_size <= SPLIT: whole.rename(to); return
    with zipfile.ZipFile(whole) as z, zipfile.ZipFile(to, 'w', zipfile.ZIP_DEFLATED) as c:
        for n in now:
            if n.endswith('/settings.cfg'): add(z, z.getinfo(n), c)
    with whole.open('rb') as src: extra = {'size': whole.stat().st_size, 'sha256': hashlib.file_digest(src, 'sha256').hexdigest()}
    whole.rename(out / f'{name}.base.zip'); (out / f'{name}.json').write_text(json.dumps({'at': str(build), 'extra': extra}))
    (out / f'{name}.base.json').write_text(json.dumps({'at': str(build), 'engine': engine(), 'extra': extra, 'files': {n: v[0] for n, v in now.items()}}, indent=0, sort_keys=True))

def case(folder, out):
    """The cover, clip and words a game shows in the launcher, as one file. None without a case/ folder."""
    folder = P(folder) / 'case'
    if not folder.is_dir(): return None
    have = {f.name: f for f in folder.iterdir() if not f.name.startswith('.')}
    if set(have) - CASE or 'cover.jpg' not in have: raise SystemExit(f'case/ needs cover.jpg and may have {", ".join(sorted(CASE))}, nothing else')
    if 'about.json' in have: assert isinstance(json.loads(have['about.json'].read_text(encoding='utf-8')), dict)
    with zipfile.ZipFile(out, 'w') as z:
        for n in sorted(have): z.writestr(zipfile.ZipInfo(n), have[n].read_bytes())
    if out.stat().st_size > 32 * 1024**2: raise SystemExit('case/ is larger than 32 MiB')
    return {'size': out.stat().st_size, 'sha256': hashlib.sha256(out.read_bytes()).hexdigest()}

def prepare(updates, out):
    """Export what the next publish will need, and nothing it already has."""
    import betas
    out.mkdir(parents=True, exist_ok=True); feed = updates / 'feed.json'; feed = json.loads(feed.read_text()) if feed.is_file() else {}
    before = {m['id']: m for x in feed.get('games', []) + feed.get('native', []) + feed.get('beta', []) if (m := betas.opened(x))}; jobs = []; tmp = P(tempfile.mkdtemp())
    try:
        for spec in sorted(ROOT.glob('games/*/game.json')):
            d = json.loads(spec.read_text(encoding='utf-8'))
            if d.get('native') and before.get(d['id'], {}).get('source') != source(spec.parent): jobs.append((spec.parent, d['id'], d['build']))
        for folder, slug, _, at, person in betas.found(tmp):
            d = json.loads((folder / 'game.json').read_text(encoding='utf-8')); gid = f"{d['id']}__{slug}"; was = before.get(gid)
            if d.get('native') and not person and (was or {}).get('source') != source(folder): jobs.append((folder, gid, next_build(was, at)))
        for folder, gid, build in jobs:
            base = updates / 'bases' / f'{gid}.json'
            try: split(folder, gid, build, out, json.loads(base.read_text()) if base.is_file() else None); print(f'exported {gid} build {build}')
            except (SystemExit, subprocess.SubprocessError, zipfile.BadZipFile) as e: print(f'::warning::Could not export {gid}: {str(e)[:400]}')
    finally: shutil.rmtree(tmp, ignore_errors=True); betas.git('worktree', 'prune')

if __name__ == '__main__':
    a = sys.argv[1:]
    if len(a) == 5 and a[0] == 'export': export(a[1], a[2], a[3], a[4])
    elif len(a) == 3 and a[0] == 'prepare': prepare(P(a[1]), P(a[2]))
    else: raise SystemExit(__doc__)
