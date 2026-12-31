"""Put somebody's changed copy of a game together with ours.

  python3 tools/bring.py COPY                    what is different, file by file
  python3 tools/bring.py COPY --beta mike        make the branch beta/mike of it
  python3 tools/bring.py COPY --take a.gd,sfx    merge those parts into games/

COPY is a folder or zip made by "Get an editable copy" in the launcher. Its
STARTED-FROM.json names the build it began with, so three versions can be
compared: that build, theirs, and ours today. Where both sides changed the
same lines, --take leaves both between <<<<<<< and >>>>>>> to choose from.
Nothing inside the copy is run.
"""
import argparse, difflib, json, pathlib, re, shutil, subprocess, sys, tempfile, zipfile
P = pathlib.Path; ROOT = P(__file__).resolve().parent.parent
TEXT = {'.gd', '.tscn', '.gdshader', '.gdshaderinc', '.tres', '.json', '.txt'}; KEEP = TEXT | {'.ogg', '.jpg', '.woff2', '.jpeg', '.png', '.glb', '.webp', '.wav', '.ttf', '.otf', '.bin'}
def git(*a, raw=False, ok=False):
    r = subprocess.run(['git', *a], cwd=ROOT, capture_output=True)
    if r.returncode and not ok: raise SystemExit(r.stderr.decode())
    return r.stdout if raw else r.stdout.decode().strip()
def open_copy(path, tmp):
    if path.is_file():
        with zipfile.ZipFile(path) as z:
            total = 0
            for i in z.infolist():
                n = P(i.filename)
                if i.is_dir() or n.is_absolute() or '..' in n.parts or n.suffix.lower() not in KEEP | {'.md', '.py', '.blend', '.png', '.wav', '.godot'}: continue
                total += i.file_size
                if i.file_size > 100 << 20 or total > shutil.disk_usage('.').free // 2: raise SystemExit('A file in the ZIP is over 100 MiB, the most GitHub takes, or the disk is too full for all of it.')
                t = tmp / 'copy' / n; t.parent.mkdir(parents=True, exist_ok=True)
                with z.open(i) as src, t.open('wb') as dst: shutil.copyfileobj(src, dst, 262144)
        path = tmp / 'copy'
    spec = path / 'game.json'
    if not spec.is_file(): spec = next(iter(sorted(path.glob('*/game.json'))), None)
    if not spec: raise SystemExit('There is no game.json in that copy.')
    return spec.parent
def files(folder):
    out = {}
    for f in sorted(folder.rglob('*')):
        n = f.relative_to(folder)
        if f.is_symlink() or not f.is_file() or f.suffix not in KEEP or any(p.startswith('.') for p in n.parts) or n.name.startswith('check_') or n.as_posix() in ('game.json', 'STARTED-FROM.json', 'READ ME FIRST.txt'): continue
        out[n.as_posix()] = f.read_bytes()
    return out
def tree(commit, gid):
    base = f'games/{gid}/'; out = {}
    for n in git('ls-tree', '-r', '--name-only', commit, base).splitlines():
        s = P(n)
        if s.suffix in KEEP and not s.name.startswith('check_') and n != base + 'game.json': out[n[len(base):]] = git('show', f'{commit}:{n}', raw=True)
    return out
def start(gid, came):
    """The commit of the build a copy began with."""
    where = [f"origin/beta/{came['beta']}"] if came.get('beta') and git('rev-parse', '-q', '--verify', f"origin/beta/{came['beta']}", ok=True) else ['HEAD']
    if 'beta' in came: return git('rev-parse', where[0])
    for c in git('log', '--format=%H', where[0], '--', f'games/{gid}/game.json').splitlines():
        if json.loads(git('show', f'{c}:games/{gid}/game.json'))['build'] == came['build']: last = c; break
    else: raise SystemExit(f"Build {came['build']} of {gid} is not in the history here.")
    return last
def merged(tmp, a, base, b):
    f = [tmp / x for x in ('ours', 'base', 'theirs')]
    for p, d in zip(f, (a, base, b)): p.write_bytes(d)
    r = subprocess.run(['git', 'merge-file', '-p', '-L', 'ours', '-L', 'start', '-L', 'theirs', *map(str, f)], capture_output=True)
    return r.stdout, r.returncode
def main():
    ap = argparse.ArgumentParser(); ap.add_argument('copy', type=P); ap.add_argument('--beta'); ap.add_argument('--take'); a = ap.parse_args(); tmp = P(tempfile.mkdtemp())
    try:
        folder = open_copy(a.copy, tmp); gid = json.loads((folder / 'game.json').read_text())['id']; assert re.fullmatch('[a-z][a-z0-9_]{0,31}', gid) and (ROOT / 'games' / gid).is_dir()
        came = json.loads((folder / 'STARTED-FROM.json').read_text()); at = start(gid, came); old, theirs, ours = tree(at, gid), files(folder), files(ROOT / 'games' / gid)
        print(f"{gid}: began with {came['version']} build {came['build']} ({at[:7]})"); mine, both = [], []
        for n in sorted(set(old) | set(theirs)):
            if theirs.get(n) == old.get(n): continue
            what = 'new' if n not in old else 'taken out' if n not in theirs else 'changed'; note = ''
            if n in old and n in theirs and P(n).suffix in TEXT:
                s = [x[0] for x in difflib.ndiff(old[n].decode(errors='replace').splitlines(), theirs[n].decode(errors='replace').splitlines())]; note = f"  +{s.count('+')} -{s.count('-')} lines"
            if ours.get(n) == old.get(n): clash = ''
            elif ours.get(n) == theirs.get(n): clash = '  (we have the same)'
            elif P(n).suffix in TEXT and all(n in x for x in (old, ours, theirs)): clash = '  (we changed it too: ' + (f'{merged(tmp, ours[n], old[n], theirs[n])[1]} places to choose)' if merged(tmp, ours[n], old[n], theirs[n])[1] else 'fits together)')
            else: clash = '  (we changed it too: one or the other)'
            mine.append(n); print(f'  {what:9} {n}{note}{clash}')
        print(f'{len(mine)} files differ from where it began.')
        if a.take:
            want = [x.strip().strip('/') for x in a.take.split(',')]
            for n in mine:
                if not any(n == w or n.startswith(w + '/') for w in want): continue
                t = ROOT / 'games' / gid / n
                if n not in theirs: t.unlink(missing_ok=True); print('took out', n); continue
                data, left = (merged(tmp, ours[n], old[n], theirs[n]) if P(n).suffix in TEXT and n in old and n in ours else (theirs[n], 0)); t.parent.mkdir(parents=True, exist_ok=True); t.write_bytes(data); print('took', n, f'- {left} places to choose' if left else '')
        if a.beta:
            assert re.fullmatch('[A-Za-z0-9-]{1,14}', a.beta); w = tmp / 'tree'; git('worktree', 'add', '-q', '-B', f'beta/{a.beta}', str(w), at)
            try:
                g = w / 'games' / gid
                for n in mine:
                    if n in theirs: (g / n).parent.mkdir(parents=True, exist_ok=True); (g / n).write_bytes(theirs[n])
                    else: (g / n).unlink(missing_ok=True)
                # The workflow on that branch has to be the one that knows betas.
                y = '.github/workflows/publish.yml'; (w / y).write_bytes(git('show', f'HEAD:{y}', raw=True))
                subprocess.run(['git', 'add', '-A'], cwd=w, check=True); subprocess.run(['git', 'commit', '-qm', f'Beta of {gid} by {a.beta}'], cwd=w, check=True); print(f'branch beta/{a.beta} is ready to push')
            finally: git('worktree', 'remove', '--force', str(w))
    finally: shutil.rmtree(tmp, ignore_errors=True)
if __name__ == '__main__': main()
