# Sounds and music of Lantern Row. sounds.py OUT
# Blows, falls, steps and breath are the project's own CC0 mixes, taken from the games beside this one; the rest and all the music is made here from nothing.
import sys, os, shutil
here = os.path.dirname(os.path.abspath(__file__)); root = os.path.dirname(os.path.dirname(here))
exec(open(root + "/tools/vigil/sounds.py").read().split("# feet, cloth and plate")[0]); rng = np.random.default_rng(88)
src2 = open(root + "/tools/vigil/sounds.py").read(); exec(src2[src2.index("def note(n)"):src2.index("def tune(")])
LOOPS = {"rain", "menu", "walk", "row", "boss"}; G = root + "/games/"; R = os.environ.get("RINGSIDE", "/home/user/playdeck/games/ringside") + "/sfx/"
def take(new, old): shutil.copy(old + ".ogg", O + new + ".ogg")
for i in range(4): take(f"hit{i+1}", R + ["jab1", "jab3", "cross2", "cross5"][i]); take(f"hit_big{i+1}", R + f"heavy{i+1}"); take(f"body{i+1}", R + f"drop{i+1}"); take(f"block{i+1}", R + f"guard{i+1}"); take(f"swing{i+1}", R + f"swing{i+1}"); take(f"step{i+1}", R + f"step{i+1}"); take(f"step_wet{i+1}", G + f"vigil/sfx/step_wet{i+1}")
for i in range(3): take(f"swing_big{i+1}", G + f"vigil/sfx/swing_big{i+1}"); take(f"wood{i+1}", G + f"recoil/sfx/wood{i+1}"); take(f"pipe{i+1}", G + f"recoil/sfx/steel{i+1}"); take(f"swing_foe{i+1}", R + f"swing{i+2}")
for i, n in enumerate(["a_h1", "a_h2", "b_h1", "b_h3", "c_h2"]): take(f"grunt{i+1}", G + "clash/sfx/" + n)
for a, b in [("cloth", "recoil/sfx/cloth"), ("pick_up", "recoil/sfx/grab"), ("slip", "vigil/sfx/slip"), ("rise", "vigil/sfx/fire"), ("rain", "redline/sfx/rain"), ("gate", "recoil/sfx/slide_back")]: take(a, G + b)
# ---- made here
def wood(L, f, half): return ring(L, [(f, 1, 1), (f * 2.76, .5, .5), (f * 5.4, .25, .3)], half) + noise(L, 900, 6000, .004) * .8
def gong(L, f): t = T(L); x = sum(a * np.sin(2 * np.pi * f * m * t * (1 + .004 * np.exp(-t * 2)) + rng.uniform(0, 6)) * 0.5 ** (t / h) * np.minimum(1, t / d) for m, a, h, d in [(1, 1, 1.6, .01), (1.48, .7, 1.4, .02), (2.02, .7, 1.2, .05), (2.71, .6, 1, .12), (3.4, .5, .8, .2), (4.18, .45, .6, .25), (5.3, .35, .5, .3)]); return x + noise(L, 100, 900, .06) * .7
def pluck(n, L=2.2, bright=.5, g=.9965, bend=0.0):
    f = note(n); N = SR / f - .5; k = int(N); fr = N - k; x = np.zeros(int(L * SR)); b = band(white(.03), None, 1200 + 7000 * bright); x[:len(b)] += b * np.linspace(1, 0, len(b)); a = np.zeros(k + 3); a[0] = 1; q = g ** (k / 100.0 * 1.0); a[k] -= q * .5 * (1 - fr); a[k + 1] -= q * .5; a[k + 2] -= q * .5 * fr; y = sg.lfilter([1], a, x)
    if bend: t = T(L); p = np.clip(t * SR * 1.0 + bend * np.cumsum(np.exp(-((t - .28) / .10) ** 2)) * .06, 0, len(y) - 1); y = np.interp(p, np.arange(len(y)), y)
    y = band(y, 70, None); return y / (np.abs(y).max() + 1e-9) * np.minimum(1, (L - T(L)) / .08)
def flute(n, L, g=1.0, slide=0.0): t = T(L); f = note(n + slide * np.exp(-t * 14)) * (1 + .006 * np.sin(2 * np.pi * 5.1 * t) * np.clip((t - .35) * 2, 0, 1)); p = 2 * np.pi * np.cumsum(f) / SR; e = np.interp(t, [0, .06, L * .7, L], [0, 1, .8, 0]); return (np.sin(p) + .28 * np.sin(2 * p) + .10 * np.sin(3 * p) + .10 * band(white(L), 1500, 5000)) * e * g
def erhu(n, L, slide=-1.5): t = T(L); f = note(n + slide * np.exp(-t * 11)) * (1 + .009 * np.sin(2 * np.pi * 5.6 * t) * np.clip((t - .2) * 3, 0, 1)); s = 2 * ((np.cumsum(f) / SR) % 1) - 1; o = sum(a * sg.lfilter(*sg.iirpeak(fr, fr / bw, fs=SR), s) for fr, bw, a in [(520, 200, 1), (1250, 260, .9), (2600, 500, .5)]) + .05 * band(white(L), 1800, 6000); return o * np.interp(t, [0, .05, L * .75, L], [0, 1, .9, 0])
def kick(): return soft(thump(.5, 150, 46, .10, 34) + noise(.5, 1500, 7000, .004) * .25, 2.2)
def snare(): return soft(noise(.32, 900, 8500, .05) + thump(.32, 260, 175, .035) * .9, 1.8) * .8
def hat(o=False): return noise(.30 if o else .09, 6500, 15000, .07 if o else .014)
def sub(n, L): t = T(L); return np.tanh(np.sin(2 * np.pi * note(n) * t) * 1.8 + .25 * np.sin(4 * np.pi * note(n) * t)) * np.interp(t, [0, .008, L * .8, L], [0, 1, .8, 0])
def taiko(f=70): return soft(thump(1.4, f * 1.9, f, .20) * 1.4 + noise(1.4, 80, 900, .04) * .8 + noise(1.4, 1500, 5000, .008) * .3, 1.9)
x = room(wood(.5, 900, .03) + noise(.5, 2500, 11000, .012) * .9 + thump(.5, 330, 150, .03), .5, .25, long=.3); save("parry", x, .9)
x = room(soft(thump(.9, 120, 48, .12) + noise(.9, 200, 2400, .05) + put(np.zeros(int(.9 * SR)), wood(.6, 300, .06), .02, .9), 2.0), .8, .3, long=.6); save("break", x, .95)
save("slam", room(soft(thump(1.0, 130, 40, .16) * 1.4 + noise(1.0, 120, 3000, .07) + noise(1.0, 3000, 9000, .02) * .3, 2.4), .7, .25, long=.5), .97)
save("warn", room(ring(1.0, [(1320, 1, 1), (1975, .6, .8), (2640, .5, .6), (3960, .2, .3)], .14) + whoosh(1.0, .10, .06, 1500, 6000) * .4, .6, .3, long=.3), .6)
x = np.zeros(int(2.6 * SR)); put(x, whoosh(1.0, .34, .16, 120, 1500), 0, 1.2); put(x, gong(2.2, 98), .30, .5); save("focus", room(x, 1.0, .35), .9)
save("fallen", room(put(np.zeros(int(4 * SR)), gong(3.8, 65), 0) + put(np.zeros(int(4 * SR)), thump(1.4, 80, 32, .3), 0), 1.4, .5), .9)
save("won", room(put(put(put(np.zeros(int(4.2 * SR)), gong(4, 131), 0, .8), pluck(69, 2.5, .7), .25, .6), pluck(76, 2.5, .7), .45, .6), 1.4, .45), .85)
save("clear", room(put(put(np.zeros(int(2 * SR)), pluck(64, 1.8, .6), 0, .7), pluck(69, 1.8, .7), .16, .8), 1.0, .4), .6)
save("pick", wood(.16, 760, .016), .45); save("yes", room(put(wood(.3, 620, .022), wood(.2, 930, .022), .07), .5, .25, long=.2), .6); save("no", wood(.22, 240, .03), .5)
save("page", room(whoosh(.7, .22, .10, 300, 2600), .8, .3, long=.3), .5)
save("gift", room(sum(put(np.zeros(int(3 * SR)), pluck(n, 2.4, .6), .11 * i, .6) for i, n in enumerate((57, 64, 69, 72, 76, 81))), 1.4, .5), .7)
# ---- the score, all in A: a zither, a bowed string, a bamboo flute, and drums from the street
def song(name, bpm, bars, f, size=1.2, wet=.28, dark=4200, peak=.85, drive=1.5): b = 60 / bpm; M = np.zeros((int(round(b * 4 * bars * SR)), 2)); D = M.copy(); f(M, D, b); M = hall(M, size, wet, dark); M = M / np.abs(M).max(); D = D / (np.abs(D).max() + 1e-9); M = M * (.62 if D.any() else 1) + D * .75; save(name, np.tanh(M / np.abs(M).max() * drive), peak, 4, True)
CH = [(45, (57, 60, 64)), (41, (57, 60, 65)), (43, (55, 59, 62)), (40, (55, 59, 64))]
def pad(M, b, i, h, g=.11):
    for j, n in enumerate(h): add(M, strings(b * 4.6, n, .6, 1.0, 900), i * 4 * b, g, (j - 1) * .5)
RIFF = [(0, 69), (.75, 72), (1.5, 74), (2.5, 76), (3, 74), (3.5, 72), (4, 69), (5.5, 67), (6, 69), (7, 64)]
def row(M, D, b, hot=True):
    for i in range(8):
        r, h = CH[(i // 2) % 4]; pad(M, b, i, h); s = i * 4
        if i % 2 == 0:
            for t, n in RIFF: add(M, pluck(n, 1.8, .6, bend=.5 if t in (2.5, 6) else 0), (s + t) * b, .50, -.25 + .1 * (n % 5))
        elif i in (3, 7):
            for t, n in [(4.0 - 4, 76), (.5, 79), (1, 81), (2, 79), (2.75, 76)]: add(M, flute(n, b * 1.0, .30, -1), (s + t) * b, .5, .35)
        if hot:
            for t in (0, 1.75, 2.5): add(D, kick(), (s + t) * b, 1.0)
            if i % 4 == 3: add(D, kick(), (s + 3.5) * b, .8)
            for t in (1, 3): add(D, snare(), (s + t) * b, .62, .05); add(D, wood(.2, 520, .02), (s + t) * b, .25, -.3)
            for t in range(8): add(D, hat(t == 7 and i % 2 == 1), (s + t * .5 + (.08 if t % 2 else 0)) * b, .20 if t % 2 == 0 else .13, .3)
            for t, L in ((0, 1.4), (1.75, .6), (2.5, 1.2)): add(D, sub(r - 12 + 12, L * b), (s + t) * b, .42)
        else: add(M, sub(r, b * 3), s * b, .18); add(M, taiko(60), s * b, .16)
def boss(M, D, b):
    for i in range(8):
        r, h = CH[[0, 0, 1, 1, 2, 2, 3, 3][i]]; pad(M, b, i, h, .09); s = i * 4
        for t in np.arange(0, 4, .5): add(M, pluck(r + 12 + (12 if t % 1 else 0), .5, .9, .990), (s + t) * b, .40, -.3 if t % 1 else .3)
        for t, g in ((0, 1), (.75, .6), (1.5, .8), (2, 1), (3, .7), (3.5, .85)): add(D, taiko(66 if g > .75 else 88), (s + t) * b, .85 * g, .2 - .4 * (g < .75))
        for t in (0, 2): add(D, kick(), (s + t) * b, .8)
        for t in (1, 3): add(D, snare(), (s + t) * b, .55)
        for t in range(16): add(D, hat(), (s + t * .25) * b, .10 + .06 * (t % 4 == 0), .35)
        add(D, sub(r, b * 1.8), s * b, .40); add(D, sub(r, b * 1.2), (s + 2.5) * b, .36)
        if i % 4 == 3: add(M, gong(3, 110), s * b, .25)
    for t, n, L in [(0, 69, 2), (2, 72, 1), (3, 74, 1), (4, 76, 3), (7, 74, 1), (8, 77, 2), (10, 76, 1), (11, 74, 1), (12, 72, 4), (16, 74, 2), (18, 71, 1), (19, 74, 1), (20, 79, 3), (23, 74, 1), (24, 76, 2), (26, 71, 2), (28, 68, 4)]: add(M, erhu(n, L * b * 1.05), t * b, .34, .1)
def menu(M, D, b):
    for i in range(8):
        r, h = CH[(i // 2) % 4]; pad(M, b, i, h, .10); add(M, sub(r, b * 3.6), i * 4 * b, .16)
    for t, n in [(0, 57), (.5, 64), (1, 69), (2, 72), (3, 76), (5, 74), (6, 72), (7, 69), (8, 53), (8.5, 60), (9, 65), (10, 69), (11, 72), (13, 76), (14, 72), (16, 55), (16.5, 62), (17, 67), (18, 71), (19, 74), (21, 79), (22, 74), (23, 71), (24, 52), (24.5, 59), (25, 64), (26, 68), (27, 71), (28, 76), (30, 71)]: add(M, pluck(n, 3.2, .45, .998, .5 if t % 4 == 3 else 0), t * b, .55, -.35 + .12 * (n % 7))
    for t, n, L in [(4, 76, 3), (12, 77, 2), (14, 76, 2), (20, 79, 3), (28, 80, 1), (29, 83, 3)]: add(M, flute(n, L * b, .3, -2), t * b, .5, .3)
song("menu", 66, 8, menu, 2.0, .45); song("walk", 86, 8, lambda M, D, b: row(M, D, b, False), 1.8, .4); song("row", 86, 8, row); song("boss", 104, 8, boss, 1.4, .3)
print(sum(os.path.getsize(O + f) for f in os.listdir(O) if f.endswith(".ogg")) // 1024, "KB")
