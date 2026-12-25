# The song of Lantern Loop, made from nothing. night.py OUT_DIR
# The instruments come from the workshop of Scraps.
import os, sys, re
import numpy as np
here = os.path.dirname(os.path.abspath(__file__)); src = open(os.path.join(here, "..", "scraps", "sounds.py")).read()
exec(src[:src.index("SFX = {")]); exec(src[src.index("fan = lambda"):src.index('SFX["finish"]')]); exec(src[src.index("def song("):src.index("SONGS = {")])
rng = np.random.default_rng(11)
def loop(x, s=.12):                                  # the end melts into the start
    n = int(R * s); y = x[:-n].copy(); u = np.linspace(0, 1, n); y[:n] = y[:n] * np.sqrt(u) + x[-n:] * np.sqrt(1 - u); return y
A7 = (45, (61, 64, 67)); E7 = (40, (59, 62, 68)); Bm = (47, (59, 62, 66)); A = (45, (61, 64, 69)); D = (38, (62, 66, 69)); E = (40, (59, 64, 68)); Fsm = (42, (57, 61, 66))
SONGS = {
 "night": song(140, [Am, Am, F, G, Am, C, Dm, E7, F, G, Em, Am, Dm, G, Am, E7], line("""76/.5 81/.5 84/.5 81/.5 88/1 84/1|83/.5 81/.5 76/1 -/2|77/.5 81/.5 84/.5 81/.5 89/1 88/.5 84/.5|86/2 83/1 79/1|76/.5 81/.5 84/.5 81/.5 88/1 91/1|88/1 84/1 79/2|81/.5 -/.5 86/.5 -/.5 89/1 86/1|88/1 83/.5 80/.5 76/2|89/1.5 88/.5 84/1 81/1|86/1.5 84/.5 83/1 79/1|83/.5 88/.5 91/1 88/1 83/1|84/2 81/2|86/.5 84/.5 81/.5 77/.5 74/1 77/1|79/.5 83/.5 86/1 83/1 79/1|81/1 84/1 88/1 84/1|83/.5 80/.5 83/.5 86/.5 88/2"""), "bar", .06),
}
out = sys.argv[1]; os.makedirs(out, exist_ok=True); exec(src[src.index("import subprocess"):].split("\n")[0]) if "\nimport subprocess" in src else None
import subprocess
def save(name, x, peak, q):
    x = x / np.abs(x).max() * peak; x = np.tanh(x * 1.15) / np.tanh(1.15) if name in SONGS else x; ch = 1 if x.ndim == 1 else 2
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "f32le", "-ar", str(R), "-ac", str(ch), "-i", "-", "-c:a", "libvorbis", "-q:a", str(q), f"{out}/{name}.ogg"], input=x.astype("<f4").tobytes(), check=True)
for k, x in SONGS.items(): save(k, x, .75, 2)
