# Off the Block: its song and its sounds, made from nothing. sounds.py OUT [song|noises]
# The song comes in nine parts of the same length. One is always there, each gold record brings back another.
import sys, os, shutil
here = os.path.dirname(os.path.abspath(__file__)); root = os.path.dirname(os.path.dirname(here)); part = sys.argv[2] if len(sys.argv) > 2 else "all"
src_w = open(root + "/tools/wheelies/sounds.py").read(); here_ = here; exec(src_w.split("def sundown")[0].replace('__file__', '"' + here + '/x.py"')); rng = np.random.default_rng(31); part = sys.argv[2] if len(sys.argv) > 2 else "all"
LOOPS = {"wheels", "roll", "wire"}
def seq(L, *q): x = np.zeros(int(L * SR)); [put(x, y, a, g) for y, a, g in q]; return x
CH = {"D": (50, 57, 60, 65, 69), "G": (43, 58, 62, 65, 69), "B": (46, 57, 62, 65, 69), "A": (45, 55, 61, 64, 70), "C": (48, 58, 62, 64, 67), "F": (41, 57, 60, 64, 67)}; WAY = "DDGGBBAADDGGBCAA"; LOW = {"D": 38, "G": 31, "B": 34, "A": 33, "C": 36, "F": 29}
def strum(n, L): t = T(L); f = note(n); y = sum(np.sin(2 * np.pi * f * k * t * (1 + .0004 * k * k)) * np.exp(-t * (2.6 + 1.5 * k)) / k * abs(np.sin(k * .62)) for k in range(1, 12)); return y * np.minimum(1, t / .002) * np.minimum(1, (L - t) / .02)
def song():
    at_speed(94, .20); P = {}
    x = P["home"] = new(); crackle(x, 420, .06)
    for b in range(16):
        c = CH[WAY[b]]; lay(x, b, 0, chord(c, 1.5), .40, -.22); lay(x, b, 6 if b % 2 else 10, chord(c[1:], .5, 1.3), .24, .22)
        for s in (4, 12): lay(x, b, s, noise(.09, 1400, 6000, .008), .30, .15)
    pads(x, CH, WAY, .022)
    x = P["shelf"] = new(); drums(x, [[0, 6, 10], [0, 3, 10], [0, 6, 10], [0, 3, 7, 10]], (4, 12), lambda b: [(s, (.34, .16, .25, .14)[s % 4]) for s in range(0, 16, 1 if b % 4 == 3 else 2)])
    x = P["bass"] = new()
    for b in range(16):
        r = LOW[WAY[b]]
        for s, l, d in ([(0, 4, 0), (6, 2, 0), (8, 1, 12), (10, 4, 0), (14, 2, 7)] if b % 2 == 0 else [(0, 3, 0), (3, 2, 10), (6, 3, 12), (10, 2, 7), (13, 1, 10), (14, 2, 12)]): lay(x, b, s, bass(r + d, l * S16 * .95, -4 if s == 0 and b % 2 else 0), .44)
    x = P["spin"] = new(); m1 = [(0, 0), (.02, 3), (.06, 2.4), (.07, -3), (.12, -2.6), (.13, 3), (.18, 2.4), (.19, -3), (.26, -2), (.27, 1.2), (.5, .9), (.52, 0), (.6, 0)]; m2 = [(0, 0), (.02, 2.2), (.09, 1.6), (.10, -2.4), (.19, -1.8), (.20, 0), (.3, 0)]
    for b in range(16):
        if b % 4 == 1: lay(x, b, 8, scratch(.3, m2), .34, -.4); lay(x, b, 11, scratch(.3, m2), .26, -.2)
        if b % 4 == 3: lay(x, b, 8, scratch(.6, m1), .42, -.35); lay(x, b, 14, scratch(.3, m2), .34, .3)
        if b % 4 == 2: lay(x, b, 2, scratch(.3, m2), .28, .35)
    x = P["train"] = new()
    for b in range(16):
        for s in range(16): lay(x, b, s, noise(.07, 5000, 13000, .018 if s % 4 == 2 else .010), (.15, .07, .20, .09)[s % 4], .45)
        for s in (0, 3, 6, 10, 12): lay(x, b, s, cowbell(), .055 if s else .08, -.45)
        if b % 4 == 3: lay(x, b, 12, sum(np.sin(2 * np.pi * note(n) * T(.7) * 1.0) + .4 * np.sin(4 * np.pi * note(n) * T(.7)) for n in (69, 72, 76)) * np.interp(T(.7), [0, .05, .5, .7], [0, 1, .8, 0]), .035, .3)
    x = P["strike"] = new()
    for b in range(16):
        c = CH[WAY[b]]
        for s, l, g in ([(0, 2, 1), (3, 2, .8)] if b % 4 == 0 else [(10, 1.5, .7), (12, 3, 1)] if b % 4 == 1 else [(6, 2, .8), (8, 5, 1)] if b % 4 == 2 else [(0, 2, .9), (4, 2, .9), (7, 2, .8), (10, 5, 1)]): lay(x, b, s, sum(horn(n, l * S16) for n in c[1:4]), .085 * g, -.15); lay(x, b, s, horn(c[4] , l * S16), .10 * g, .25)
    x = P["dark"] = new()
    for b in range(0, 16, 2):
        c = CH[WAY[b]]; lay(x, b, 0, soul((c[3], c[4]), 1.5), .20, .25); lay(x, b, 10, soul((c[3] + (2 if b % 4 else 0), c[4] + 3), 1.0), .17, -.25)
        t = T(8 * B); lay(x, b, 0, band(sum(np.sin(2 * np.pi * note(n - 12) * t + rng.uniform(0, 6) + .3 * np.sin(2 * np.pi * 4.6 * t)) + .5 * np.sin(4 * np.pi * note(n - 12) * t) for n in c[1:5]), 120, 1300) * np.interp(t, [0, .8, 8 * B - .5, 8 * B], [0, 1, 1, 0]), .030)
    x = P["wire"] = new()
    for b in range(16):
        c = CH[WAY[b]]; A_ = [c[1], c[3], c[4], c[3] + 12, c[4], c[3], c[2], c[4]]
        for i, s in enumerate((0, 2, 3, 5, 8, 10, 11, 13)): lay(x, b, s, strum(A_[(i + b) % 8], .7), .17 if i % 4 else .22, .35 if i % 2 else -.05)
    x = P["beats"] = new()
    tune(x, [(0, 0, 74, 3), (0, 3, 77, 3), (0, 6, 81, 6), (0, 12, 79, 4), (1, 0, 77, 3), (1, 3, 76, 3), (1, 6, 74, 8), (2, 0, 77, 3), (2, 3, 79, 3), (2, 6, 82, 6), (2, 12, 81, 4), (3, 0, 79, 10), (4, 0, 81, 3), (4, 3, 79, 3), (4, 6, 77, 6), (4, 12, 74, 4), (5, 0, 77, 10), (6, 0, 76, 4), (6, 4, 79, 4), (6, 8, 81, 6), (7, 0, 85, 12),
             (8, 0, 86, 3), (8, 3, 84, 3), (8, 6, 81, 6), (8, 12, 79, 4), (9, 0, 81, 10), (10, 0, 82, 3), (10, 3, 81, 3), (10, 6, 79, 6), (10, 12, 77, 4), (11, 0, 79, 10), (12, 0, 77, 3), (12, 3, 79, 3), (12, 6, 81, 8), (13, 0, 82, 3), (13, 3, 84, 3), (13, 6, 86, 8), (14, 0, 85, 6), (14, 6, 88, 6), (14, 12, 85, 4), (15, 0, 81, 12)], 0, .13, .1, "square")
    all_ = 0
    for n in P:
        x = P[n]; y = room(x.mean(1), .7, .16, long=0)[:LONG]; x = x + y[:, None] * .15; deep = sg.sosfiltfilt(sg.butter(2, 170, "lp", fs=SR, output="sos"), x, axis=0); P[n] = deep * .46 + (x - deep); all_ = all_ + P[n]
    k = .80 / np.abs(np.tanh(all_ / np.sqrt((all_ ** 2).mean()) * .22)).max() * .22 / np.sqrt((all_ ** 2).mean()) * .72
    for n, x in P.items():
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", "-", "-c:a", "libvorbis", "-q:a", "0", O + "song_" + n + ".ogg"], input=np.clip(x * k, -1, 1).astype(np.float32).tobytes(), check=True); print(n, round(len(x) / SR, 3), "s loud", round(float(np.sqrt(((x * k) ** 2).mean())), 3), "peak", round(float(np.abs(x * k).max()), 2), os.path.getsize(O + "song_" + n + ".ogg") // 1024, "KB")
    print("all", round(float(np.sqrt(((all_ * k) ** 2).mean())), 3), round(float(np.abs(all_ * k).max()), 2))
    if os.environ.get("MIX"): subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", "-", os.environ["MIX"]], input=np.clip(all_ * k, -1, 1).astype(np.float32).tobytes(), check=True)
if part in ("all", "song"): song()
if part == "song": sys.exit()
# ---- noises
R = os.environ.get("RINGSIDE", "/home/user/playdeck/games/ringside") + "/sfx/"
for i in range(4): shutil.copy(R + f"step{i+1}.ogg", O + f"step{i+1}.ogg")
Z = lambda L: np.zeros(int(L * SR))
def wood(L, f, half): return ring(L, [(f, 1, 1), (f * 2.76, .5, .5), (f * 5.4, .25, .3)], half) + noise(L, 900, 6000, .004) * .8
def tin(L=.4, f=2600, h=.05): return ring(L, [(f, 1, 1), (f * 1.41, .7, .8), (f * 1.93, .5, .6), (f * 2.7, .35, .4)], h) + noise(L, 4000, 14000, .004) * .5
def slide(L, a, b, p=1.0): t = T(L); f = a * (b / a) ** ((t / L) ** p); return np.sin(2 * np.pi * np.cumsum(f) / SR)
def loop(x, fade=.25): n = int(fade * SR); k = np.linspace(0, 1, n); y = x[:-n].copy(); y[:n] = y[:n] * np.sqrt(k) + x[-n:] * np.sqrt(1 - k); return y
def hup(L, f0, f1, vow): return voice(L, f0, f1, vow, .10, .10, ([0, .06, .35, .75, 1], [0, 1, .8, .25, 0]))
UH, OH, AH = [(560, 130, 1), (1080, 170, .6), (2450, 300, .22)], [(440, 110, 1), (840, 130, .6), (2300, 300, .15)], [(690, 140, 1), (1200, 180, .7), (2550, 300, .25)]
stab = lambda ns, L=.5, g=1.: grit(sum(horn(n, L) for n in ns), 1.6, 8000) * g
def vibe(L, n): t = T(L); f = note(n); return (np.sin(2 * np.pi * f * t) + .35 * np.sin(2 * np.pi * f * 4 * t) * np.exp(-t * 10) + .10 * np.sin(2 * np.pi * f * 9.2 * t) * np.exp(-t * 30)) * np.exp(-t * 5) * np.minimum(1, t / .002) * np.minimum(1, (L - t) / .05)
# him: a young voice, but not a small one
for i, (a, b) in enumerate(((165, 235), (185, 255))): save(f"jump{i+1}", seq(.34, (hup(.17, a, b, UH), .0, .8), (whoosh(.3, .07, .06, 300, 1800), 0, .8), (noise(.12, 200, 1800, .02), 0, .5)), .7)
save("jump_2", seq(.5, (hup(.24, 210, 320, AH), 0, .85), (whoosh(.45, .12, .10, 400, 2400), 0, 1.0)), .75)
save("jump_3", seq(.75, (hup(.13, 220, 260, UH), 0, .7), (hup(.38, 270, 390, AH), .13, .9), (whoosh(.7, .22, .16, 400, 3000), 0, 1.1)), .82)
save("long", seq(.6, (hup(.32, 250, 210, AH), 0, .85), (whoosh(.6, .14, .14, 300, 2600), 0, 1.2)), .8)
for i in range(3): save(f"land{i+1}", soft(thump(.30, 150 + 12 * i, 62, .045) + noise(.30, 150, 1500, .022) * .8, 1.6), .85)
save("whoosh", whoosh(.42, .14, .09, 350, 2600), .6)
save("skid", band(white(.32), 900, 5200) * np.interp(T(.32), [0, .03, .2, .32], [0, 1, .5, 0]) * (1 + .5 * np.sign(np.sin(2 * np.pi * 63 * T(.32)))) + noise(.32, 200, 900, .06) * .4, .5)
save("bonk", seq(.5, (wood(.4, 330, .05), 0, 1), (thump(.3, 210, 110, .05), 0, 1.0), (hup(.20, 250, 150, UH), .03, .55)), .85)
save("butt", seq(.6, (wood(.5, 240, .07), 0, 1), (thump(.5, 170, 60, .08), 0, 1.3), (noise(.3, 300, 4500, .02), 0, .7)), .92)
save("ram", seq(.5, (noise(.12, 500, 2600, .05) * np.interp(T(.12), [0, .03, .12], [0, 1, .2]), 0, .9), (whoosh(.45, .12, .12, 250, 2200), .04, 1.3), (hup(.16, 150, 175, OH), .05, .6)), .8)
save("bounce", seq(.6, (soft(thump(.4, 170, 70, .08) + noise(.4, 200, 1800, .04), 1.6), 0, .9), (slide(.34, 170, 520, .8) * fall(.34, .10), .02, .5), (hup(.24, 210, 330, AH), .10, .6)), .9)
save("slam", room(soft(thump(.8, 150, 42, .13) * 1.3 + noise(.8, 150, 2600, .05) + noise(.8, 2500, 8000, .015) * .3, 2.2), .6, .22, long=.35), .95)
save("grab", seq(.25, (thump(.2, 220, 120, .025), 0, .8), (noise(.2, 600, 4000, .012), 0, .7), (noise(.25, 300, 2000, .03), .03, .5)), .7)
for i in range(2): save(f"cloth{i+1}", noise(.26, 420 + 120 * i, 3900, .05) * np.interp(T(.26), [0, .04, .26], [0, 1, .4]), .42)
save("up", seq(.42, (noise(.3, 300, 2600, .06), .05, .7), (hup(.22, 150, 200, UH), .04, .7), (thump(.2, 170, 90, .03), .28, .4)), .6)
save("ouch", seq(.6, (soft(thump(.3, 190, 60, .06), 2), 0, 1), (hup(.34, 330, 190, AH), .03, 1.0)), .88)
save("out", room(seq(1.8, *[(vibe(.8, n), a, .7) for n, a in ((69, 0), (67, .16), (65, .32), (62, .50), (57, .74))], (scratch(.9, [(0, 1.2), (.05, 1.1), (.4, .7), (.8, .1), (.9, 0)]), .72, .6)), .5, .25, long=.3), .8)
# the room
save("beat", seq(.7, (vibe(.7, 74), 0, 1), (noise(.05, 5000, 12000, .008), 0, .25)), .62)
save("bass", room(seq(1.4, (soft(thump(1.3, 95, 34, .30) * 1.6, 2.4), 0, 1.2), (stab((38, 45, 50), .5), 0, .35), (slide(.5, 90, 420, .7) * fall(.5, .2), .02, .3)), .5, .2, long=.2), .97)
save("mad", seq(.55, *[(tin(.06, 1900 + 60 * i, .006), .040 * i, .5) for i in range(12)], (slide(.5, 300, 620, 1.4) * np.interp(T(.5), [0, .1, .45, .5], [0, .25, .4, 0]), 0, .5)), .55)
save("swat", room(seq(.7, (tin(.5, 820, .06), 0, 1), (thump(.4, 210, 70, .06), 0, 1.2), (noise(.2, 800, 6000, .02), 0, .6)), .4, .2, long=.1), .9)
save("pop", seq(.7, (noise(.12, 500, 7000, .02), 0, .9), (slide(.5, 260, 900, .5) * (1 + .7 * np.sin(2 * np.pi * 21 * T(.5))) * fall(.5, .16), .01, .4), *[(tin(.2, 2300 + 480 * i, .02), .07 + .07 * i, .5) for i in range(4)]), .8)
save("toot", room(sum(np.sin(2 * np.pi * note(n) * T(.9)) + .45 * np.sin(4 * np.pi * note(n) * T(.9)) + .2 * np.sin(6 * np.pi * note(n) * T(.9)) for n in (69, 72, 76, 81)) * np.interp(T(.9), [0, .04, .28, .32, .36, .8, .9], [0, 1, .9, .1, 1, .85, 0]) + band(white(.9), 1500, 6000) * .12, .5, .25, long=.25), .75)
for i in range(3): save(f"pin{i+1}", seq(.45, (wood(.4, 520 + 90 * i, .045), 0, 1), (wood(.3, 860 + 70 * i, .02), .015, .6), (thump(.2, 260, 150, .02), 0, .5)), .85)
save("strike", room(seq(3.0, (stab((62, 65, 69), .16), 0, .8), (stab((62, 65, 69), .16), .17, .8), (stab((65, 69, 74), .9), .34, 1.0), (kick(), 0, .9), (kick(), .34, 1), (clap(), .17, .7), (noise(1.8, 3500, 12000, .4), .34, .25), *[(vibe(.8, n), .5 + .07 * i, .4) for i, n in enumerate((74, 77, 81, 84, 86))]), .7, .28, long=.3), .85)
save("found", room(seq(2.6, *[(vibe(1.0, n), .075 * i, .5) for i, n in enumerate((62, 65, 69, 72, 74, 77, 81))], (stab((62, 65, 69, 74), 1.1), .56, .8), (kick(), .56, 1.1), (noise(1.8, 3500, 12000, .45), .56, .28), (scratch(.3, [(0, 0), (.02, 2.2), (.09, 1.6), (.10, -2.4), (.19, -1.8), (.20, 0), (.3, 0)]), .28, .6)), .7, .28, long=.3), .86)
save("shows", room(seq(1.5, *[(vibe(1.0, n), .09 * i, .6) for i, n in enumerate((74, 81, 86, 89))]), .7, .35, long=.4), .6)
save("ding", room(bell(1.4, 1760, .4), .4, .2, long=.2), .6)
save("pick", wood(.14, 820, .014), .4); save("yes", seq(.35, (soft(thump(.2, 190, 90, .03) + noise(.2, 300, 3000, .012), 2), 0, 1), (vibe(.3, 69), .01, .45)), .7); save("no", wood(.2, 210, .03), .5); save("page", noise(.4, 700, 6500, .07) * np.interp(T(.4), [0, .06, .4], [0, 1, .3]), .4)
w = band(white(3.25), 120, 800) * .5; [put(w, wood(.12, 620 + 90 * (i % 2), .010), i * .1875 + (.05 if i % 2 else 0), .34) for i in range(16)]; save("wheels", loop(w), .5)
r_ = band(white(2.25), 60, 700) * (1 + .4 * np.sin(2 * np.pi * 4 * T(2.25))); save("roll", loop(r_), .6)
z = band(white(2.25), 1800, 7000) * .5 + sum(np.sin(2 * np.pi * f * T(2.25) + 3 * np.sin(2 * np.pi * 7 * T(2.25))) * a for f, a in ((610, .16), (1230, .10), (1870, .06))); save("wire", loop(z), .5)
