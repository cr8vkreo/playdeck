"""Hand out codes for the betas, and take them away.

    python tools/codes.py add NAME [GAME ...]    make a code; without a game: all of them
    python tools/codes.py remove NAME
    python tools/codes.py list                   who has one (--show: the codes too)
    python tools/codes.py send                   put the list on GitHub and publish it

The list stays on this computer, in DeckPrivate beside the repository (or --file, or PLAYDECK_CODES).
GitHub never shows a secret again, so keep a copy of that file. Names can be read in the public feed: use nicknames.
"""
import argparse, os, pathlib, re, secrets, shutil, subprocess
from betas import people
ROOT = pathlib.Path(__file__).resolve().parent.parent
REPOSITORY = 'cr8vkreo/playdeck'
LETTERS = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789'          # nothing that is easily misread

def gh(*args, **more):
    # On Windows gh may be signed in inside WSL only.
    run = ['gh'] if shutil.which('gh') else ['wsl.exe', '--', 'gh']
    return subprocess.run([*run, *args, '-R', REPOSITORY], check=True, **more)

def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('what', choices=['add', 'remove', 'list', 'send']); ap.add_argument('name', nargs='?'); ap.add_argument('games', nargs='*')
    ap.add_argument('--show', action='store_true'); ap.add_argument('--file', type=pathlib.Path, default=os.environ.get('PLAYDECK_CODES', ROOT.parent / 'DeckPrivate/developers.txt'))
    a = ap.parse_args(); path = pathlib.Path(a.file).resolve()
    if path.is_relative_to(ROOT): raise SystemExit('Keep the list outside the repository.')
    lines = path.read_text(encoding='utf-8').splitlines() if path.is_file() else []
    named = lambda line: line.split(':')[0].strip().lower()
    if a.what in ('add', 'remove'):
        if not a.name or not re.fullmatch(r'[\w .-]{1,20}', a.name) or named(a.name) == '': raise SystemExit('Say who: a name of up to 20 letters.')
        there = [x for x in lines if ':' in x and named(x) == a.name.strip().lower()]
        if a.what == 'add':
            if there: raise SystemExit(f'{a.name} has a code. Remove it first to make a new one.')
            code = '-'.join(''.join(secrets.choice(LETTERS) for _ in range(4)) for _ in range(4))
            lines.append(f"{a.name.strip()} : {code} : {', '.join(a.games) or '*'}"); print(f'{a.name}: {code}')
        else:
            if not there: raise SystemExit(f'{a.name} has no code.')
            lines = [x for x in lines if x not in there]; print(f'{a.name} is off the list.')
        people('\n'.join(lines)); path.parent.mkdir(parents=True, exist_ok=True)
        part = path.with_suffix('.part'); part.write_text('\n'.join(lines) + '\n', encoding='utf-8', newline='\n'); part.replace(path)
        print('Not in force until: python tools/codes.py send')
    elif a.what == 'list':
        rows = [[p.strip() for p in x.split(':')] for x in lines if x.strip() and not x.startswith('#')]
        for n, code, games in rows: print(f"{n:20} {'all games' if games == '*' else games}{'   ' + code if a.show else ''}")
        if not rows: print('Nobody has a code.')
    else:
        who = people('\n'.join(lines))
        if not who: raise SystemExit('The list is empty. Launchers before 0.38.1 would open betas to everybody, so keep one code: your own.')
        gh('secret', 'set', 'DEVELOPERS', input='\n'.join(lines).encode()); gh('workflow', 'run', 'publish.yml', '--ref', 'main')
        print(f'{len(who)} codes sent. They work in a few minutes, when "Publish updates" has finished.')

if __name__ == '__main__': main()
