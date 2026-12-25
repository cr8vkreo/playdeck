# Sounds and beats of Wheelies, made from nothing. sounds.py OUT [songs|noises]     (Lantern Loop has its own song: night.py)
import sys, os
here = os.path.dirname(os.path.abspath(__file__)); root = os.path.dirname(os.path.dirname(here)); part = sys.argv[2] if len(sys.argv) > 2 else "all"
exec(open(root + "/tools/vigil/sounds.py").read().split("# feet, cloth and plate")[0]); rng = np.random.default_rng(7); LOOPS = {"engine1", "engine2", "engine3", "engine4", "skid", "grass", "wind"}
src = open(root + "/tools/runback/sounds.py").read(); note = lambda n: 440 * 2 ** ((n - 69) / 12)
def at_speed(bpm, lean=.17):
    global B, S16, LONG, SWING; B = 60 / bpm; S16 = B / 4; LONG = int(round(B * 64 * SR)); SWING = lean
at_speed(100)
def when(bar, s): return bar * 4 * B + s * S16 + (S16 * SWING if int(s) % 2 and s == int(s) else 0)
exec(src[src.index("def lay("):src.index("CH = {")])
def clap(): return grit(sum(put(np.zeros(int(.3 * SR)), noise(.25, 900, 6500, .045 if i == 3 else .006), i * .011) for i in range(4)), 1.8, 9000)
def cowbell(): return band(np.sign(np.sin(2 * np.pi * 562 * T(.25))) + np.sign(np.sin(2 * np.pi * 845 * T(.25))), 500, 5000) * fall(.25, .05)
def glide(ns, L, wave="saw"):                    # one long line that slides from note to note: ns = [(second, note)]
    t = T(L); q = np.zeros(len(t)); cur = ns[0][1]; f = np.interp(t, [a for a, _ in ns], [n for _, n in ns]); step = np.zeros(len(t)); step[:] = ns[0][1]
    for a, n in ns: step[int(a * SR):] = n
    k = np.exp(-1 / (.028 * SR)); f = sg.lfilter([1 - k], [1, -k], step - step[0]) + step[0]; f = note(f + .18 * np.sin(2 * np.pi * 5.4 * t) * np.clip(t * 2, 0, 1)); p = np.cumsum(f) / SR
    s = (2 * (p % 1) - 1) if wave == "saw" else np.sin(2 * np.pi * p) + .25 * np.sin(4 * np.pi * p) if wave == "sine" else np.sign(np.sin(2 * np.pi * p)) * .6
    return band(s, 180, 4200 if wave == "saw" else 6000)
def tune(x, line, L_, g, pan=0., wave="saw", echo=.3):          # line: (bar, sixteenth, note or None, how long)
    e = np.zeros(LONG); ns = []
    for b, s, n, l in line:
        a = when(b, s); ns.append((a, n)); i, k = int(a * SR), int((a + l * S16 * .96) * SR); e[i:k] = 1
    e = sg.lfilter([1 - np.exp(-1 / (.012 * SR))], [1, -np.exp(-1 / (.012 * SR))], e); y = glide(ns, LONG / SR, wave)[:LONG]; y = np.pad(y, (0, LONG - len(y))) * e
    d = int(3 * S16 * SR); y = y + echo * np.roll(y, d) + echo ** 2 * np.roll(y, 2 * d); x += np.stack([y * (1 - max(0, pan)), y * (1 + min(0, pan))], 1) * g
def tight(x, amount=.5):                         # the kick pushes everything else down for a moment
    return x
def drums(x, K, S, hats, fill=True, k=1.0, snap=snare, lazy=0.):
    for b in range(16):
        for s in K[b % len(K)]: lay(x, b, s, kick(), k)
        for s in S: lay(x, b, s + lazy, snap(), .8); lay(x, b, s + lazy, noise(.25, 900, 6000, .05), .15, .5)
        for s, g in hats(b): lay(x, b, s, hat(.06, .010), g, .25)
        if b % 4 == 3 and fill: [lay(x, b, s, snare(2), g) for s, g in ((13, .30), (14, .42), (14.5, .3), (15, .55))]; lay(x, b, 14, hat(.35, .09), .35, -.25)
        if b in (0, 8): lay(x, b, 0, noise(1.8, 3500, 12000, .4), .20, -.3)
def pads(x, ch, way, g=.03):
    for b in range(16):
        c = ch[way[b]]; L = 4 * B + .3; t = T(L); y = sum(np.sin(2 * np.pi * note(n) * t + rng.uniform(0, 6)) + .4 * np.sin(2 * np.pi * note(n) * 2.003 * t) for n in c[1:4]) * np.interp(t, [0, .4, L - .4, L], [0, 1, 1, 0]); lay(x, b, 0, band(y, 150, 1500), g)
def sundown():                                   # the park: top down, sun low, a whistle on top
    at_speed(104, .20); x = new(); crackle(x, 300, .05); ch = {"D": (50, 57, 60, 65, 69), "G": (43, 59, 62, 65, 69), "C": (48, 55, 59, 64, 67), "A": (45, 55, 61, 64, 67)}; way = "DDGGDDGGCCGGDDAA"
    drums(x, [[0, 6, 10], [0, 3, 8, 10], [0, 6, 10], [0, 3, 7, 10]], (4, 12), lambda b: [(s, (.36, .20)[s % 4 // 2]) for s in range(0, 16, 2)] + [(15, .14)], snap=clap); pads(x, ch, way, .022)
    for b in range(16):
        r = {"D": 38, "G": 31, "C": 36, "A": 33}[way[b]]
        for s, l, d in ([(0, 3, 0), (3, 1, 0), (6, 2, 12), (8, 2, 0), (10, 2, 10), (13, 1, 12), (14, 2, 7)] if b % 2 == 0 else [(0, 3, 0), (4, 2, 7), (6, 2, 0), (8, 1, 12), (10, 3, 10), (14, 2, 7)]): lay(x, b, s, bass(r + d, l * S16 * .95, -5 if d == 12 else 0), .42)
        for s in (2, 7, 10): lay(x, b, s, chord(ch[way[b]][1:], .28, 1.4), .30, -.3)
        for s in range(0, 16, 2): lay(x, b, s, cowbell(), .035 if s % 4 else .06, .4)
    tune(x, [(0, 0, 81, 6), (0, 6, 84, 2), (0, 8, 81, 4), (0, 12, 79, 4), (1, 0, 77, 8), (1, 10, 74, 2), (1, 12, 77, 4), (2, 0, 79, 6), (2, 6, 81, 2), (2, 8, 79, 4), (2, 12, 77, 4), (3, 0, 74, 12), (8, 0, 88, 6), (8, 6, 86, 2), (8, 8, 84, 8), (9, 0, 83, 4), (9, 4, 84, 4), (9, 8, 79, 8), (10, 0, 86, 6), (10, 6, 84, 2), (10, 8, 83, 8), (11, 0, 81, 14), (12, 0, 81, 4), (12, 4, 84, 4), (12, 8, 86, 8), (13, 0, 89, 6), (13, 6, 86, 10), (14, 0, 85, 8), (14, 8, 88, 8), (15, 0, 85, 6), (15, 6, 81, 8)], 0, .15, .2, "saw")
    for b in (3, 7, 11, 15): lay(x, b, 8, scratch(.6, [(0, 0), (.02, 3), (.06, 2.4), (.07, -3), (.12, -2.6), (.13, 3), (.18, 2.4), (.19, -3), (.26, -2), (.27, 1.2), (.5, .9), (.52, 0), (.6, 0)]), .30, -.35)
    return x
def allnight():                                  # the diner: electric, neon, up all night
    at_speed(112, 0); x = new(); ch = {"E": (52, 59, 62, 67, 71), "C": (48, 59, 64, 67, 71), "A": (45, 60, 64, 67, 71), "B": (47, 57, 63, 66, 69)}; way = "EEEECCAAEEEECCBB"
    drums(x, [[0, 3, 10], [0, 6, 7, 10], [0, 3, 10], [0, 3, 6, 11]], (4, 12), lambda b: [(s, (.34, .10, .24, .10)[s % 4]) for s in range(16)] + ([(14.5, .2), (15.5, .2)] if b % 2 else []), snap=clap); pads(x, ch, way, .026)
    for b in range(16):
        r = {"E": 40, "C": 36, "A": 33, "B": 35}[way[b]]
        for s, l, d in ((0, 2, 0), (2, 1, 12), (3, 2, 0), (6, 2, 12), (8, 2, 0), (10, 2, 7), (12, 1, 10), (13, 1, 0), (14, 2, 12)): lay(x, b, s, soft(bass(r + d, l * S16 * .8), 2.4), .30)
        c = ch[way[b]]; A_ = [c[1], c[2], c[3], c[4], c[3], c[2], c[4], c[3]]
        for s in range(16): t = T(.16); n = A_[s % 8] + 12; y = band(np.sign(np.sin(2 * np.pi * note(n) * t)), 300, 900 + 3200 * (.5 + .5 * np.sin(2 * np.pi * (b * 16 + s) / 64))) * fall(.16, .04); lay(x, b, s, y, .075, -.5 if s % 2 else .5)
        if b % 4 == 2: lay(x, b, 0, soul((67, 71), .9), .20, .2)
        if b % 4 == 3: lay(x, b, 0, soul((66, 69) if way[b] != "C" else (67, 72), .9), .20, -.2); lay(x, b, 10, scratch(.3, [(0, 0), (.02, 2.2), (.09, 1.6), (.10, -2.4), (.19, -1.8), (.20, 0), (.3, 0)]), .35, -.35)
    tune(x, [(4, 0, 76, 3), (4, 3, 79, 3), (4, 6, 83, 6), (5, 0, 81, 3), (5, 3, 79, 3), (5, 6, 76, 8), (6, 0, 79, 3), (6, 3, 81, 3), (6, 6, 84, 6), (7, 0, 83, 12), (12, 0, 88, 3), (12, 3, 86, 3), (12, 6, 83, 6), (13, 0, 84, 3), (13, 3, 83, 3), (13, 6, 79, 8), (14, 0, 81, 3), (14, 3, 83, 3), (14, 6, 87, 8), (15, 0, 85, 3), (15, 3, 87, 3), (15, 6, 90, 8)], 0, .12, -.15, "square")
    return x
def boomtown():                                  # the canyon: horns, a whistle from an old film, and the hats run
    at_speed(140, 0); x = new(); ch = {"D": (50, 57, 62, 65, 69), "B": (46, 58, 62, 65, 70), "G": (43, 58, 62, 67, 70), "A": (45, 57, 61, 64, 67)}; way = "DDBBGGAADDBBGGAA"
    def h(b): o = [(s, .30 if s % 4 == 0 else .20) for s in range(0, 16, 2)]; return o + ([(s / 3 + 12, .16) for s in range(1, 12)] if b % 4 == 1 else [(s / 2 + 6, .16) for s in range(1, 4)] if b % 4 == 2 else [(s / 4 + 14, .15) for s in range(1, 8)] if b % 4 == 3 else [])
    drums(x, [[0, 6], [3, 10, 14], [0, 6, 14], [2, 10]], (8,), h, k=1.1, snap=lambda: snare() + np.pad(clap(), (0, max(0, int(.34 * SR) - int(.3 * SR))))[:int(.34 * SR)] * .5); pads(x, ch, way, .03)
    for b in range(16):
        r = {"D": 38, "B": 34, "G": 31, "A": 33}[way[b]]
        for s, l, d in ([(0, 6, 0), (6, 8, 0)] if b % 2 == 0 else [(3, 6, 0), (10, 3, 12), (14, 2, 7)]): lay(x, b, s, soft(bass(r + d, l * S16 * 1.1, -4 if s == 10 else 0), 2.2), .52)
        c = ch[way[b]]
        for s, l, g in ([(0, 3, 1), (3, 3, .8), (6, 6, 1)] if b % 2 == 0 else [(10, 2, .8), (12, 4, 1)]): lay(x, b, s, sum(horn(n - 12, l * S16) for n in c[1:4]), .085 * g, -.2); lay(x, b, s, horn(c[0], l * S16), .12 * g, .2)
        for s in (0, 2, 3, 6, 8, 10, 11, 14): n = c[1 + (s * 5 + b) % 4]; t = T(.5); y = np.sin(2 * np.pi * note(n) * t + 2.2 * np.sin(2 * np.pi * note(n) * 3 * t) * np.exp(-t * 22)) * fall(.5, .09) * (1 + .5 * np.sin(2 * np.pi * 7 * t)); lay(x, b, s, y, .06, .45)
    tune(x, [(0, 0, 81, 2), (0, 2, 86, 2), (0, 4, 81, 2), (0, 6, 86, 2), (0, 8, 81, 10), (2, 0, 77, 4), (2, 4, 79, 4), (2, 8, 74, 16), (4, 0, 82, 4), (4, 4, 81, 4), (4, 8, 79, 8), (5, 0, 77, 8), (5, 8, 79, 8), (6, 0, 81, 24), (8, 0, 81, 2), (8, 2, 86, 2), (8, 4, 81, 2), (8, 6, 86, 2), (8, 8, 89, 12), (10, 0, 86, 4), (10, 4, 84, 4), (10, 8, 82, 16), (12, 0, 79, 4), (12, 4, 82, 4), (12, 8, 86, 8), (13, 0, 84, 8), (13, 8, 82, 8), (14, 0, 81, 4), (14, 4, 85, 4), (14, 8, 88, 20)], 0, .10, .1, "sine", .4)
    return x
def garage():                                    # the menu: a slow one, for choosing
    at_speed(90, .22); x = new(); crackle(x, 700, .09); ch = {"C": (48, 58, 63, 67, 70), "F": (53, 60, 63, 68, 72), "A": (44, 60, 63, 67, 70), "G": (43, 59, 62, 65, 68)}; way = "CCFFAAGGCCFFAAGG"
    drums(x, [[0, 7, 10], [0, 3, 10], [0, 7, 10], [0, 6, 9]], (4, 12), lambda b: [(s, (.34, .22)[s % 4 // 2]) for s in range(0, 16, 2)]); pads(x, ch, way, .03)
    for b in range(16):
        r = {"C": 36, "F": 29, "A": 32, "G": 31}[way[b]]; c = ch[way[b]]
        for s, l, d in ([(0, 5, 0), (7, 2, 0), (10, 4, 12)] if b % 2 == 0 else [(0, 4, 0), (6, 2, 10), (10, 2, 7), (13, 2, 12)]): lay(x, b, s, bass(r + d, l * S16, -3 if s == 0 and b % 2 else 0), .42)
        lay(x, b, 0, chord(c, 1.6), .42, -.25); lay(x, b, 7, chord(c[1:], .5, 1.3), .28, .25)
        if b >= 8: lay(x, b, 2, soul((c[2] + 12, c[4] + 12), .6), .20, .15); lay(x, b, 9, soul((c[3] + 12, c[4] + 12), .8), .17, .15)
        if b % 4 == 3: lay(x, b, 10, scratch(.6, [(0, 0), (.02, 3), (.06, 2.4), (.07, -3), (.12, -2.6), (.13, 3), (.18, 2.4), (.19, -3), (.26, -2), (.27, 1.2), (.5, .9), (.52, 0), (.6, 0)]), .34, -.35)
    return x
LOWS = {"sundown": .42, "allnight": .42, "boomtown": .34, "garage": .42}       # so that small speakers still sing the tune
if part in ("all", "songs"):
    for n, f in (("sundown", sundown), ("allnight", allnight), ("boomtown", boomtown), ("garage", garage)):
        x = f(); y = room(x.mean(1), .7, .16, long=0)[:LONG]; x = x + y[:, None] * .15; deep = sg.sosfiltfilt(sg.butter(2, 170, "lp", fs=SR, output="sos"), x, axis=0); x = deep * LOWS[n] + (x - deep); x = x / np.sqrt((x ** 2).mean()) * .20; x = np.tanh(x * 1.1); x = x / np.abs(x).max() * .72
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", "-", "-c:a", "libvorbis", "-q:a", "2", O + n + ".ogg"], input=x.astype(np.float32).tobytes(), check=True); print(n, round(len(x) / SR, 2), "s, loud", round(float(np.sqrt((x ** 2).mean())), 3))
if part == "songs": sys.exit()
# ---- noises
Z = lambda L: np.zeros(int(L * SR))
def loop(x, s=.12): n = int(SR * s); y = x[:-n].copy(); u = np.linspace(0, 1, n); y[:n] = y[:n] * np.sqrt(u) + x[-n:] * np.sqrt(1 - u); return y
def motor(f, beats, bark, low_, hiss=.2):        # an engine: every cylinder coughs once a turn, no two the same
    L = 2.12; n = L * SR; t = T(L); w = 1 + .012 * band(white(L), None, 9) * 20; ph = np.cumsum(f * np.clip(w, .97, 1.03)) / SR; c = (ph * beats) % 1; k = np.floor(ph * beats).astype(int); g = np.random.default_rng(3).uniform(.72, 1.0, beats)[k % beats]
    x = np.exp(-c * 5) * np.sin(2 * np.pi * c * bark) * g + .5 * np.sin(2 * np.pi * ph) + .35 * np.sin(4 * np.pi * ph + 1); x += hiss * band(white(L), 700, 5200) * np.exp(-c * 7) * g; return loop(band(soft(x, 2.4), low_, 5200))
def squeal(lo, hi, f, L=1.72): t = T(L); a = np.cumsum(830 + 60 * np.sin(2 * np.pi * 7 * t) + 40 * band(white(L), None, 12) * 12) / SR; return loop(band(white(L), lo, hi) * (.55 + .3 * np.sin(2 * np.pi * f * t)) * .6 + (.30 * np.sin(2 * np.pi * a) + .16 * np.sin(4.02 * np.pi * a) + .1 * np.sin(6.1 * np.pi * a)) * (.7 + .3 * np.sin(2 * np.pi * 23 * t)))
def stab(ns, L=.5, g=1.): return grit(sum(horn(n, L) for n in ns), 1.6, 8000) * g
def boom(L=1.6): return thump(L, 150, 34, .22, 14) * 1.3 + noise(L, 60, 900, .12) * 2 + noise(L, 1500, 9000, .05)
def sparks(L, many): x = Z(L); [put(x, noise(.02, 3000, 14000, .002), rng.uniform(.05, L - .05) ** 1.0, rng.uniform(.1, .7)) for _ in range(many)]; return x * np.linspace(1, .15, len(x))
def slide(a, b, L, half, k=1.): t = T(L); f = a * (b / a) ** (np.clip(t / L, 0, 1) ** k); return np.sin(2 * np.pi * np.cumsum(f) / SR) * fall(L, half)
def zap(n, L=.4): t = T(L); p = np.cumsum(note(n) * (1 + .5 * np.exp(-t * 30))) / SR; return band((2 * (p % 1) - 1) + (2 * ((p * 1.5) % 1) - 1) * .7 + (2 * ((p * 2.01) % 1) - 1) * .5, 200, 6500) * fall(L, .07) + noise(L, 3500, 12000, .02) * .6
def clack(L=.18, f=1900): return ring(L, [(f, 1, 1), (f * 1.53, .7, .7), (f * 2.41, .5, .5)], .012) + noise(L, 1500, 8000, .004)
def tin(L=.4, f=2600, h=.05): return ring(L, [(f, 1, 1), (f * 1.41, .7, .8), (f * 1.93, .5, .6), (f * 2.7, .35, .4)], h) + noise(L, 4000, 14000, .004) * .5
def click(): return noise(.05, 1500, 7000, .005) + thump(.05, 800, 400, .006) * .6
sc = lambda L, *m: scratch(L, m)
N = {
 "engine1": motor(54, 2, 3, 50), "engine2": motor(74, 4, 2, 90, .12), "engine3": motor(42, 2, 2, 36, .1), "engine4": motor(50, 4, 4, 40, .3), "skid": squeal(500, 4200, 27), "grass": loop(band(white(1.72), 150, 1500) * (.6 + .4 * np.sin(2 * np.pi * 14 * T(1.72))) + sparks(1.72, 160) * .25), "wind": loop(band(white(2.12), 250, 1400) * (.7 + .3 * np.sin(2 * np.pi * T(2.12)))),
 "hop": put(thump(.16, 170, 330, .03, -6) * .6, noise(.1, 500, 3000, .015), 0, .6), "land": put(thump(.2, 150, 60, .04), noise(.15, 200, 1800, .025), 0, .8), "wall": put(put(thump(.35, 170, 60, .06), steel(.35, 420, .04), 0, .35), noise(.3, 300, 4500, .03), 0, .9), "knock": put(put(thump(.3, 220, 80, .04), steel(.3, 640, .03), 0, .3), noise(.2, 500, 4000, .015), 0, .8),
 "tier1": zap(57), "tier2": zap(64, .45), "tier3": put(zap(69, .6), zap(76, .5), .05), "boost": room(put(whoosh(.8, .12, .22, 200, 1600), slide(70, 190, .6, .2), 0, .8), .4, .2, long=.1), "fizz": room(put(put(clack(.9, 1500), whoosh(.9, .18, .3, 900, 5000), 0, 1.), thump(.4, 120, 50, .1), .03, 1.), .4, .15, long=.1),
 "trick": sc(.4, (0, 0), (.02, 3), (.07, 2.4), (.08, -3), (.15, -2.6), (.16, 3), (.26, 2), (.3, 0), (.4, 0)), "jump": put(whoosh(.5, .16, .16, 300, 1800), slide(150, 420, .35, .12), 0, .5), "slipped": whoosh(.8, .25, .25, 400, 2600),
 "box": room(put(put(put(Z(.6), clack(.15, 900), 0, .8), clack(.15, 1300), .06, .8), stab((57, 60, 64), .28), .09, .35), .4, .2, long=.15), "wheel": click(), "got": room(stab((60, 63, 67), .35), .4, .25, long=.2), "coin": put(put(Z(.4), tin(.35, 2900), 0, .8), tin(.3, 3900), .05, .7),
 "throw": whoosh(.35, .09, .08, 400, 2600), "yarn": put(put(Z(.6), clack(.2, 1700), 0), noise(.5, 120, 900, .12), .02, .8), "bounce": clack(.2, 2100), "plane": put(whoosh(.55, .12, .16, 700, 3800), sc(.3, (0, 3), (.1, 2), (.2, 1), (.3, 0)), 0, .5), "marbles": sum(put(Z(.8), tin(.25, 1500 + (i * 577) % 1900, .02), d, .8 - .06 * i) for i, d in enumerate((0, .06, .11, .19, .24, .33, .41, .52))),
 "wrap": room(steel(.9, 620, .16), .4, .2, long=.1), "popped": put(put(steel(.7, 480, .08), noise(.4, 600, 7000, .05), 0, 1.), steel(.4, 900, .04), .09, .6), "gold": room(put(sum(put(Z(1.2), tin(.2, 3300 + 170 * (i % 5), .02), i * .035, .35) for i in range(10)), stab((60, 64, 67, 72), .7), .18, .4), .6, .25, long=.3),
 "wash": put(slide(170, 27, 1.7, .9, .5) * (1 + .5 * np.sin(2 * np.pi * np.interp(T(1.7), [0, 1.7], [11, 4]) * T(1.7))) * 1.3, sc(.4, (0, 3), (.1, -3), (.2, 2), (.4, 0)), 0, .4), "needle": put(slide(700, 2900, 1.0, .7) * .5, whoosh(1.0, .3, .4, 900, 5000), 0, .9), "buttons": sum(put(Z(.6), tin(.3, f), a, .8) for f, a in ((2900, 0), (3900, .05), (2900, .16), (4300, .21))),
 "hit": room(put(put(thump(.6, 190, 45, .1) * 1.2, noise(.4, 400, 6000, .05), 0, 1.), sc(.45, (0, 2.5), (.15, -2), (.3, -.6), (.45, 0)), .04, .5), .4, .2, long=.1), "burst": room(put(put(Z(2.2), boom(), 0), sparks(1.8, 260), .25, .8), .9, .3, long=.4), "broke": put(clack(.3, 1200), noise(.3, 500, 7000, .035), 0, 1.),
 "fell": put(slide(520, 90, 1.0, .5) * .7, whoosh(1.0, .5, .4, 300, 1500), 0, .6), "back": room(put(whoosh(.6, .2, .2, 300, 2000), stab((57, 60, 64), .3), .22, .3), .4, .2, long=.1), "burnt": put(sum(put(Z(.8), thump(.2, 160, 60, .03) + noise(.2, 200, 3000, .02), a, g) for a, g in ((0, 1), (.13, .8), (.22, .6), (.37, .5))), noise(.7, 1200, 7000, .2), 0, .25),
 "beep": room(put(kick()[:int(.4 * SR)] * 1.0, stab((45, 52, 57), .22), 0, .45), .4, .2, long=.1), "go": room(put(put(Z(1.4), kick(), 0), stab((57, 61, 64, 69), .9), 0, .5), .6, .3, long=.3) , "lap": put(sc(.5, (0, 0), (.02, 3), (.06, 2.4), (.07, -3), (.12, -2.6), (.13, 3), (.2, 2), (.24, 0), (.5, 0)), stab((60, 64, 67), .3), .2, .4),
 "last": room(put(put(Z(1.5), sum(put(Z(1.5), stab((57, 61, 64), .13), i * .16, .5) for i in range(4)), 0), stab((62, 66, 69, 74), .7), .64, .6), .5, .25, long=.2), "passed": whoosh(.3, .08, .07, 500, 2500),
 "pick": click(), "yes": put(clack(.25, 700), ep(69, .22, 1), .01, .45), "no": thump(.22, 160, 110, .04) + noise(.22, 200, 900, .02), "puff": noise(.14, 300, 2200, .02),
}
def fanfare(ns, L):                              # brass over two bars of drums
    x = Z(L); [put(x, horn(n, l) + .7 * horn(n - 5, l) + .6 * horn(n - 12, l), a, .35) for n, a, l in ns]; [put(x, kick(), a, .9) for a in (0, .30, .75, 1.2)]; [put(x, clap(), a, .6) for a in (.6, 1.8)]; put(x, noise(1.8, 3500, 12000, .4), 0, .2); put(x, noise(1.8, 3500, 12000, .4), 1.2, .2); return room(soft(x, 1.6), .7, .25, long=.3)
N["finish"] = fanfare([(67, 0, .14), (67, .15, .14), (70, .30, .28), (72, .60, .28), (75, .9, .28), (77, 1.2, .9)], 2.4); N["win"] = fanfare([(72, 0, .14), (72, .15, .14), (75, .30, .28), (72, .60, .14), (77, .75, .28), (79, 1.05, .14), (84, 1.2, 1.3)], 2.8)
N["lose"] = room(put(put(Z(1.7), sc(1.1, (0, 1.2), (.05, 1.1), (.4, .7), (.8, .2), (1.1, 0)), 0, .7), stab((57, 60, 63), .6), .75, .35), .5, .25, long=.2)
SOFT = {"pick": .4, "hop": .6, "land": .55, "wheel": .45, "passed": .5, "yes": .6, "no": .5}
for k, x in N.items(): save(k, x if k in LOOPS else np.concatenate([x, np.zeros(400)]), SOFT.get(k, .85), 3)
print(len(N), "noises")
