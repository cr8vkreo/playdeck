"""Run a game straight from its folder, without packing, signing or the launcher.

    python tools/play.py redline                     play it
    python tools/play.py redline --shot look.png     a picture after 3 seconds, then close (--after 8 for later)
    python tools/play.py redline --edit              open it in the Godot editor, to look around

Godot sees a copy that is brought up to date each time, so nothing appears in games/. Change the
files in games/, not in the copy. Its saves are its own: the ones of the launcher are never touched.
Godot is taken from GODOT_PATH, or found on PATH, or where it is installed on Windows.
"""
import argparse, os, pathlib, shutil, subprocess, sys, tempfile
P = pathlib.Path; ROOT = P(__file__).resolve().parent.parent
PROJECT = '''config_version=5
[application]
config/name="Playdeck desk {id}"
run/main_scene="res://{entry}"
[display]
window/size/viewport_width=1280
window/size/viewport_height=800
window/stretch/mode="canvas_items"
window/stretch/aspect="expand"
[physics]
3d/physics_engine="Jolt Physics"
[rendering]
renderer/rendering_method="gl_compatibility"
textures/vram_compression/import_etc2_astc=true
'''

def godot():
    asked = os.environ.get('GODOT_PATH')
    if asked: return asked
    local = P(os.environ.get('LOCALAPPDATA', '/nowhere')) / 'Programs/Godot/4.7.2/Godot_v4.7.2-stable_win64_console.exe'
    found = str(local) if local.is_file() else shutil.which('godot')
    if not found: raise SystemExit('Godot 4.7.2 was not found. Set GODOT_PATH.')
    return found

def mirror(src, dst):
    """Copy what changed and take away what is gone. What Godot made itself stays."""
    want = {f.relative_to(src) for f in src.rglob('*') if f.is_file() and not any(p.startswith('.') for p in f.relative_to(src).parts)}
    done = 0
    for r in want:
        a, b = src / r, dst / r
        s = a.stat()
        if b.is_file() and (b.stat().st_size, b.stat().st_mtime_ns) == (s.st_size, s.st_mtime_ns): continue
        b.parent.mkdir(parents=True, exist_ok=True); shutil.copy2(a, b); done += 1
    for f in list(dst.rglob('*')):
        r = f.relative_to(dst)
        if not f.is_file() or r in want or r.parts[0] == '.godot' or r == P('project.godot'): continue
        if f.suffix in ('.import', '.uid') and r.with_suffix('') in want: continue
        f.unlink()
    return done

def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('game', help='a folder in games/, or a path'); ap.add_argument('--shot', type=P); ap.add_argument('--after', type=float, default=3)
    ap.add_argument('--edit', action='store_true'); ap.add_argument('--desk', type=P, default=P(tempfile.gettempdir()) / 'playdeck-desk')
    a = ap.parse_args()
    src = ROOT / 'games' / a.game
    if not src.is_dir(): src = P(a.game).resolve()
    if not (src / 'game.json').is_file(): raise SystemExit(f'There is no game {a.game}. There are: ' + ', '.join(sorted(p.parent.name for p in (ROOT / 'games').glob('*/game.json'))))
    import json
    d = json.loads((src / 'game.json').read_text(encoding='utf-8')); desk = a.desk / d['id']; desk.mkdir(parents=True, exist_ok=True)
    print(d['title'], d['version'], '-', mirror(src, desk), 'files brought up to date', flush=True)
    text = PROJECT.format(id=d['id'], entry=d.get('entry', 'Ring.tscn')); spec = desk / 'project.godot'
    if not spec.is_file() or (not a.edit and spec.read_text(encoding='utf-8') != text): spec.write_text(text, encoding='utf-8', newline='\n')
    run = [godot(), '--path', str(desk)]
    if a.edit: return subprocess.call([*run, '--editor'])
    if not a.shot: return subprocess.call(run)
    with tempfile.TemporaryDirectory() as t:
        # Godot's own film mode writes one picture per frame, at a steady pace however slow the machine is.
        code = subprocess.call([*run, '--resolution', '1280x800', '--fixed-fps', '10', '--write-movie', str(P(t) / 'f.png'), '--quit-after', str(max(2, int(a.after * 10)))])
        made = sorted(P(t).glob('f*.png'))
        if not made: raise SystemExit('No picture came out. Godot ended with ' + str(code))
        a.shot.parent.mkdir(parents=True, exist_ok=True); shutil.copy(made[-1], a.shot); print('picture:', a.shot.resolve())
    return code

if __name__ == '__main__': sys.exit(main())
