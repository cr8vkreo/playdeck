# Sounds and the song of Run It Back. sounds.py OUT
# The song lasts exactly sixteen bars at 90 beats a minute (42.67 s), because so does the job. Five layers of the same
# length: what always runs, and one for each take. All of it is made here from nothing; steps, cloth and the fall are
# the project's own CC0 mixes from the games beside this one.
import sys, os, shutil
here = os.path.dirname(os.path.abspath(__file__)); root = os.path.dirname(os.path.dirname(here))
exec(open(root + "/tools/vigil/sounds.py").read().split("# feet, cloth and plate")[0]); rng = np.random.default_rng(16)
LOOPS = {"bed", "drums", "bass", "keys", "lead", "menu"}; G = root + "/games/"; R = os.environ.get("RINGSIDE", "/home/user/playdeck/games/ringside") + "/sfx/"
def take(new, old): shutil.copy(old + ".ogg", O + new + ".ogg")
for i in range(4): take(f"step{i+1}", G + f"lantern/sfx/step{i+1}")
for a, b in [("cloth", "recoil/sfx/cloth"), ("grab", "recoil/sfx/grab"), ("slam", "lantern/sfx/slam"), ("grunt", "clash/sfx/b_h1")]: take(a, G + b)
note = lambda n: 440 * 2 ** ((n - 69) / 12); B = 60 / 90; S16 = B / 4; LONG = int(round(B * 64 * SR))
def when(bar, s): return bar * 4 * B + s * S16 + (S16 * .17 if int(s) % 2 and s == int(s) else 0)       # the off sixteenths lean back
def lay(st, bar, s, y, g=1.0, pan=0.0):
    a = int(when(bar, s) * SR); y = y if y.ndim == 2 else np.stack([y * np.cos((pan + 1) * np.pi / 4), y * np.sin((pan + 1) * np.pi / 4)], 1) * 1.414; n = min(len(y), len(st) - a); st[a:a + n] += y[:n] * g; 
    if n < len(y): m = len(y) - n; st[:m] += y[n:] * g * .6       # what still rings goes round to the start
new = lambda: np.zeros((LONG, 2))
def grit(x, d=1.6, hi=11000): return band(np.round(soft(x, d) * 400) / 400, None, hi)                    # through an old sampler
def kick(): return grit(thump(.42, 165, 50, .085, 38) + noise(.42, 1200, 5000, .005) * .5, 2.6, 7000)
def snare(k=0): return grit(noise(.34, 700, 7500, .055) + thump(.34, 235 + 12 * k, 180, .04) * 1.1 + noise(.34, 180, 900, .03) * .6, 2.0, 9500) * .9
def hat(L=.07, h=.012): return band(noise(L, 6000, 14000, h), 5000, None)
def bass(n, L, slide=0): t = T(L); f = note(n + slide * np.exp(-t * 22)); p = 2 * np.pi * np.cumsum(np.ones(len(t)) * f) / SR; e = np.interp(t, [0, .006, .12, L * .85, L], [0, 1, .75, .55, 0]); return np.tanh((np.sin(p) + .35 * np.sin(2 * p) * np.exp(-t * 9) + .12 * np.sin(3 * p) * np.exp(-t * 16)) * 1.5) * e
def ep(n, L, v=1.0):
    t = T(L); f = note(n); m = np.sin(2 * np.pi * f * t) * (1.5 * v * np.exp(-t * 3.2) + .25); bell_ = np.sin(2 * np.pi * f * 14 * t) * np.exp(-t * 26) * .10 * v; return (np.sin(2 * np.pi * f * t + m) + bell_) * np.exp(-t * 1.5) * np.interp(t, [0, .004, L - .05, L], [0, 1, .8, 0]) * (1 + .12 * np.sin(2 * np.pi * 5.2 * t))
def chord(ns, L, v=1.0): return sum(ep(n, L, v) for n in ns) / len(ns) ** .7
def soul(ns, L, f="ah"):                       # a choir off an old record, pitched up
    o = 0
    for n in ns:
        for d in (-.06, .05): t = T(L); f0 = note(n + d) * (1 + .010 * np.sin(2 * np.pi * 5.6 * t + n)); s = 2 * ((np.cumsum(f0) / SR) % 1) - 1; o = o + sum(a * sg.lfilter(*sg.iirpeak(fr, fr / bw, fs=SR), s) for fr, bw, a in [(880, 160, 1), (1450, 200, .8), (3000, 320, .4)])
    e = np.interp(T(L), [0, .03, L * .75, L], [0, 1, .8, 0]); return grit(band(o * e, 200, 6500), 1.5, 6000)
def scratch(L, moves):                          # a hand on a record: a sung note, dragged back and forth
    t = T(L); v = np.interp(t, *zip(*moves)); p = np.cumsum(v) / SR; src = soul([65], 1.4)[: int(1.3 * SR)]; hiss = band(white(1.4), 900, 7000) * .22; src = src / np.abs(src).max() + hiss[:len(src)]; x = np.interp((p * SR) % (len(src) - 2), np.arange(len(src)), src) * np.minimum(1, np.abs(v) * 1.6); return grit(band(x, 250, 9000), 1.8, 9000)
def horn(n, L, fall_=0): t = T(L); f = note(n - 1.2 * np.exp(-t * 26) - fall_ * np.clip((t - L * .6) / (L * .4), 0, 1) ** 2); p = np.cumsum(f * np.ones(len(t))) / SR; s = sum(np.sin(2 * np.pi * k * p) / k * np.exp(-((k - 1) * .16) * (1 + 2.2 * np.exp(-t * 14))) for k in range(1, 11)); return s * np.interp(t, [0, .025, .1, L * .8, L], [0, 1, .75, .7, 0])
def crackle(st, k=900, g=.10):
    for a in rng.uniform(0, LONG / SR - .1, k): lay_ = noise(.012, 1500, 9000, .002) * rng.uniform(.1, 1) ** 3; i = int(a * SR); st[i:i + len(lay_)] += (lay_ * g)[:, None]
CH = {"F": (53, 60, 63, 67, 68), "D": (49, 60, 63, 65, 68), "B": (46, 61, 65, 68, 72), "C": (48, 58, 64, 67, 75), "A": (44, 60, 63, 67, 70), "G": (43, 58, 61, 65, 67)}
WAY = "FDBC FDBC ADGC FDBC".replace(" ", "")
def bed():
    x = new(); crackle(x)
    for b in range(16):
        c = CH[WAY[b]]; L = 4 * B + .3; t = T(L); pad = sum(np.sin(2 * np.pi * note(n) * t + rng.uniform(0, 6)) + .4 * np.sin(2 * np.pi * note(n) * 2.003 * t) for n in c[1:4]) * np.interp(t, [0, .5, L - .4, L], [0, 1, 1, 0]); lay(x, b, 0, band(pad, 150, 1400), .035)
        for q in range(4): lay(x, b, q * 4, band(noise(.05, 1800, 5200, .007), 1500, None), .34 if q else .5, .1); lay(x, b, q * 4 + 2, hat(.05, .007), .10, -.2)
    return x
def drums():
    x = new(); K = [[0, 7, 10], [0, 3, 10, 14], [0, 7, 10], [0, 6, 9, 11]]
    for b in range(16):
        k = K[b % 4] if b < 15 else [0, 3, 6, 8]
        for s in k: lay(x, b, s, kick(), 1.0)
        for s in (4, 12): lay(x, b, s, snare(), .92); lay(x, b, s, noise(.22, 900, 5000, .05), .18, .5)
        for s in range(16):
            if s % 2 == 0: lay(x, b, s, hat(), (.42, .26)[s % 4 // 2], .25)
            elif rng.random() < .28: lay(x, b, s, hat(.05, .006), .16, .25)
        if b % 4 == 1: lay(x, b, 15, snare(1) * .5, .4)
        if b % 4 == 3: [lay(x, b, s, snare(2), g) for s, g in ((13, .35), (14.5, .5), (15, .6))]; lay(x, b, 14, hat(.35, .09), .4, .25)
        if b in (4, 8, 12): lay(x, b, 0, noise(1.8, 3500, 12000, .4), .22, -.3)
    return x
def basses():
    x = new(); root_ = {"F": 41, "D": 37, "B": 34, "C": 36, "A": 44, "G": 43}
    for b in range(16):
        r = root_[WAY[b]]; r = r - 12 if r > 40 else r; P = [(0, 5, 0), (7, 2, 0), (10, 3, 7 if b % 2 else 12), (14, 2, 10 if b % 2 else -2)] if b % 4 != 3 else [(0, 3, 0), (3, 3, 12), (6, 2, 10), (9, 2, 7), (11, 2, 4), (14, 2, 1)]
        for s, l, d in P: lay(x, b, s, bass(r + d, l * S16 * 1.02, -3 if s == 0 and b % 2 else 0), .9)
    return x
def keys():
    x = new()
    for b in range(16):
        c = CH[WAY[b]]; lay(x, b, 0, chord(c, 1.5), .50, -.25); lay(x, b, 6, chord(c[1:], .5, 1.3), .36, -.25)
        if b % 2: lay(x, b, 11, chord([n + 12 for n in c[2:]], .7, .9), .26, .3)
        if b >= 4: v = [c[1] + 12, c[3] + 12] if b % 2 == 0 else [c[2] + 12, c[4] + 12]; lay(x, b, 2 if b % 2 == 0 else 3, soul(v, .62), .30, .15); lay(x, b, 8, soul([q + (2 if b % 4 == 2 else 0) for q in v], 1.0), .26, .15)
    y = room(x.mean(1), .8, .22, long=0)[:LONG]; return x + y[:, None] * .35
def lead():
    x = new(); W = [(0, 0), (.02, 2.2), (.09, 1.6), (.10, -2.4), (.19, -1.8), (.20, 0), (.3, 0)]; Z = [(0, 0), (.02, 3), (.06, 2.4), (.07, -3), (.12, -2.6), (.13, 3), (.18, 2.4), (.19, -3), (.26, -2), (.27, 1.2), (.5, .9), (.52, 0), (.6, 0)]
    H_ = {4: [(0, 72, 3), (3, 75, 2), (6, 77, 5)], 6: [(0, 77, 2), (2, 75, 2), (4, 72, 4), (10, 70, 4)], 8: [(0, 75, 6), (8, 79, 6)], 9: [(0, 77, 5), (6, 75, 2), (8, 72, 6)], 10: [(0, 73, 6), (8, 77, 6)], 11: [(0, 76, 4), (4, 79, 4), (8, 82, 7)], 12: [(0, 80, 3), (3, 79, 2), (6, 77, 6)], 13: [(4, 75, 2), (6, 77, 2), (8, 80, 6)], 14: [(0, 82, 3), (3, 80, 2), (6, 77, 4), (12, 75, 3)], 15: [(0, 76, 3), (3, 79, 3), (6, 82, 2), (8, 84, 8)]}
    for b in range(16):
        for s, n, l in H_.get(b, []): L = l * S16 * .98; lay(x, b, s, horn(n - 12, L, 2 if l > 5 else 0) + .6 * horn(n - 19, L), .20, .3); lay(x, b, s, horn(n - 11.94, L), .10, -.4)
        if b % 2: lay(x, b, 13, scratch(.3, W), .42, -.35)
        if b % 4 == 3: lay(x, b, 10, scratch(.6, Z), .45, -.35)
        if b < 4 and b % 2 == 0: lay(x, b, 14, scratch(.3, W), .4, -.35)
    y = room(x.mean(1), 1.0, .3, long=0)[:LONG]; return x + y[:, None] * .4
def out(n, x, g): x = np.tanh(x * g); subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", "-", "-c:a", "libvorbis", "-q:a", "4", O + n + ".ogg"], input=x.astype(np.float32).tobytes(), check=True); print(n, round(len(x) / SR, 3), "s, loud", round(float(np.sqrt((x ** 2).mean())), 3)); return x
L_ = [out("bed", bed(), 1.0), out("drums", drums(), .62), out("bass", basses(), .42), out("keys", keys(), .85), out("lead", lead(), .95)]
m = sum(L_); 
if len(sys.argv) > 2: x = m / np.abs(m).max() * .95; subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", "-", sys.argv[2]], input=x.astype(np.float32).tobytes(), check=True)
# ---- what the place says
Z_ = lambda L: np.zeros(int(L * SR))
def clunk(f, L=.5): return thump(L, f * 1.8, f, .05) + steel(L, f * 5, .05, 1.2) * .5 + noise(L, 600, 5000, .012)
save("lever", room(put(put(Z_(1.0), clunk(110), 0), clunk(80), .13, 1.2), .7, .3, long=.3), .9); save("hum_off", room(put(ring(1.0, [(60, 1, 1), (120, .8, 1), (240, .5, 1), (480, .3, 1)], .18) * np.linspace(1, 0, int(SR)), noise(.2, 2000, 9000, .02), 0, .5), .5, .2, long=.2), .7)
save("hum_on", room(ring(.7, [(120, .8, 1), (240, .7, 1), (720, .5, 1), (1440, .25, 1)], .2) * np.minimum(1, T(.7) * 12), .5, .2, long=.2), .6)
x = Z_(1.0); [put(x, steel(.12, 700 + 40 * i, .012, 1.4), .02 + i * .055, .7) for i in range(7)]; save("wheel", room(put(x, clunk(150), 0, .8), .6, .25, long=.2), .8)
x = Z_(3.4); put(x, clunk(60, 1.0), 0, 1.4); put(x, clunk(70, 1.0), .28, 1.0); put(x, band(white(2.4), 60, 420) * np.interp(T(2.4), [0, .3, 1.8, 2.4], [0, 1, .8, 0]) * .5, .5); put(x, whoosh(2.0, .9, .5, 90, 900), .4, .8); put(x, bell(2.2, 523, .5), .32, .18); put(x, bell(2.2, 784, .5), .46, .16); save("vault", room(x, 1.3, .4), .92)
x = Z_(2.0); put(x, whoosh(1.2, .6, .3, 90, 800), 0, .8); put(x, clunk(52, 1.0), .85, 1.6); save("vault_shut", room(x, 1.2, .4), .9)
save("got", room(sum(put(Z_(1.6), ep(n, 1.4, 1.2), .07 * i, .7) for i, n in enumerate((65, 72, 77, 80))), .9, .35), .7); save("home", room(sum(put(Z_(2.4), horn(n, .5 if i < 3 else 1.3), at, .4) for i, (n, at) in enumerate(((65, 0), (68, .16), (72, .33), (77, .5)))) + put(Z_(2.4), kick(), .5, 1.0) + put(Z_(2.4), noise(1.6, 3500, 12000, .4), .5, .25), .9, .3), .85)
x = scratch(1.1, [(0, 1.2), (.05, 3.5), (.12, 3), (.3, 1.4), (.6, .3), (.8, 0), (1.1, 0)]); save("cut", room(put(x, clunk(70), .0, .8), .5, .15, long=.3), .92)
t = T(1.9); f = np.interp(t, [0, .15, 1.5, 1.9], [500, 1900, 2600, 200]); x = band(white(1.9), 700, 5000) * .25 + sum(np.sin(2 * np.pi * np.cumsum(f * k) / SR) * a for k, a in ((1, .30), (1.5, .16))) * (.6 + .4 * np.sin(2 * np.pi * np.interp(t, [0, 1.5, 1.9], [9, 24, 5]) * t)); x += sum(put(Z_(1.9), scratch(.3, [(0, -2), (.1, -3), (.2, -1), (.3, 0)]), a, .5) for a in (.05, .3, .5, .7, .85, 1.0, 1.12, 1.25)); save("rewind", grit(x * np.interp(t, [0, .03, 1.7, 1.9], [0, 1, 1, 0]), 1.5, 7000), .75)
save("tape_on", put(clunk(140, .3), clunk(90, .25), .06), .7); save("tape_off", clunk(105, .3), .7); save("skip", room(scratch(.45, [(0, 3), (.05, -4), (.1, 4), (.15, -4), (.2, 3), (.3, .2), (.45, 0)]), .4, .15, long=.1), .7); save("one", room(ring(.5, [(1568, 1, 1), (2349, .6, .7), (3136, .3, .5)], .08), .5, .25, long=.2), .4)
save("seen", room(soft(sum(horn(n, .28) for n in (62, 63, 68)), 1.6), .5, .2, long=.2), .6); save("play", put(clunk(170, .5), put(Z_(.5), noise(.4, 300, 2500, .08), .08, .4), 0), .75); save("woke", room(voice(.7, 118, 92, UH, .4, .5), .5, .2, long=.2), .6)
save("pick", band(noise(.05, 1800, 6000, .006), 1200, None) + thump(.05, 900, 600, .006) * .5, .4); save("yes", put(clunk(200, .22), ep(77, .2, 1), .02, .5), .6); save("no", thump(.22, 160, 110, .04) + noise(.22, 200, 900, .02), .5); save("page", scratch(.3, [(0, 1.5), (.08, 2), (.14, -1.5), (.24, -1), (.3, 0)]), .45); save("spool", band(white(.5), 1200, 6000) * .2, .2)
# the title: the same song, heard through a wall
f = sg.butter(3, 650, "lp", fs=SR, output="sos"); y = sg.sosfilt(f, L_[0] * .9 + L_[1] * .8 + L_[2] * .8 + L_[3] * .9, axis=0) * 1.3 + L_[0] * .5 + sg.sosfilt(sg.butter(2, 2400, "lp", fs=SR, output="sos"), L_[3], axis=0) * .5; out("menu", y, .8)
