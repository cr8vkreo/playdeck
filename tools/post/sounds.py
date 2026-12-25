# Sounds and the one tune of the sorting hall. sounds.py OUT
# Everything is made here from nothing, apart from the steps, which are the project's own CC0 mixes.
import sys, os, shutil
here = os.path.dirname(os.path.abspath(__file__)); root = os.path.dirname(os.path.dirname(here))
src = open(root + "/tools/vigil/sounds.py").read(); exec(src.split("# feet, cloth and plate")[0]); exec(src[src.index("def note(n)"):src.index("def tune(")]); rng = np.random.default_rng(12)
LOOPS = {"night", "belt", "wheels", "chain", "tick"}
R = os.environ.get("RINGSIDE", "/home/user/playdeck/games/ringside") + "/sfx/"
for i in range(4): shutil.copy(R + f"step{i+1}.ogg", O + f"step{i+1}.ogg")
def wood(L, f, half): return ring(L, [(f, 1, 1), (f * 2.76, .5, .5), (f * 5.4, .25, .3)], half) + noise(L, 900, 6000, .004) * .8
def seq(L, *q): x = np.zeros(int(L * SR)); [put(x, y, a, g) for y, a, g in q]; return x
def slide(L, a, b, p=1.0): t = T(L); f = a * (b / a) ** ((t / L) ** p); return np.sin(2 * np.pi * np.cumsum(f) / SR)
def loop(x, fade=.25): n = int(fade * SR); k = np.linspace(0, 1, n); y = x[:-n].copy(); y[:n] = y[:n] * np.sqrt(k) + x[-n:] * np.sqrt(1 - k); return y
def hup(L, f0, f1, vow): return voice(L, f0, f1, vow, .10, .10, ([0, .06, .35, .75, 1], [0, 1, .8, .25, 0]))
UH, OH, AH = [(620, 130, 1), (1180, 170, .6), (2600, 300, .22)], [(480, 110, 1), (900, 130, .6), (2500, 300, .15)], [(760, 140, 1), (1300, 180, .7), (2700, 300, .25)]
# him
for i, (a, b) in enumerate(((215, 300), (235, 320))): save(f"jump{i+1}", seq(.34, (hup(.17, a, b, UH), .0, .8), (whoosh(.3, .07, .06, 300, 1800), 0, .8), (noise(.12, 200, 1800, .02), 0, .5)), .75)
save("jump2", seq(.55, (hup(.13, 240, 330, UH), 0, .7), (hup(.22, 300, 430, AH), .13, .8), (whoosh(.5, .16, .12, 400, 2600), 0, 1.0)), .8)
for i in range(3): save(f"land{i+1}", soft(thump(.30, 150 + 12 * i, 62, .045) + noise(.30, 150, 1500, .022) * .8, 1.6), .85)
save("whoosh", whoosh(.42, .14, .09, 350, 2600), .6)
save("skid", band(white(.32), 900, 5200) * np.interp(T(.32), [0, .03, .2, .32], [0, 1, .5, 0]) * (1 + .5 * np.sign(np.sin(2 * np.pi * 63 * T(.32)))) + noise(.32, 200, 900, .06) * .4, .5)
save("bonk", seq(.5, (wood(.4, 330, .05), 0, 1), (thump(.3, 210, 110, .05), 0, 1.0), (hup(.20, 330, 190, UH), .03, .55)), .85)
save("bounce", seq(.6, (soft(thump(.4, 170, 70, .08) + noise(.4, 200, 1800, .04), 1.6), 0, .9), (slide(.34, 170, 520, .8) * fall(.34, .10), .02, .5), (hup(.24, 300, 460, AH), .10, .6)), .9)
save("slam", room(soft(thump(.8, 150, 42, .13) * 1.3 + noise(.8, 150, 2600, .05) + noise(.8, 2500, 8000, .015) * .3, 2.2), .6, .22, long=.35), .95)
save("flat", seq(.95, (soft(thump(.5, 170, 50, .10) + noise(.5, 200, 3000, .03), 2), 0, 1), (slide(.55, 700, 90, .6) * fall(.55, .16), .03, .45), (hup(.45, 260, 120, OH), .10, .55)), .92)
save("pop", seq(.6, (slide(.10, 180, 900) * fall(.10, .06), 0, .8), (noise(.05, 700, 6000, .006), .09, .7), (hup(.22, 260, 420, AH), .10, .7)), .85)
save("grab", seq(.25, (thump(.2, 220, 120, .025), 0, .8), (noise(.2, 600, 4000, .012), 0, .7), (noise(.25, 300, 2000, .03), .03, .5)), .7)
save("cloth", noise(.3, 500, 4500, .06) * np.interp(T(.3), [0, .04, .3], [0, 1, .4]), .45)
save("take", seq(.35, (thump(.2, 190, 110, .03), 0, .7), (noise(.3, 400, 3500, .05), 0, .7), (hup(.13, 200, 235, UH), .04, .55)), .7)
save("throw", seq(.45, (hup(.20, 250, 340, AH), 0, .7), (whoosh(.42, .10, .07, 300, 2200), 0, 1.1)), .8)
# the hall
for i in range(3): save(f"box{i+1}", soft(wood(.35, 175 + 30 * i, .035) + thump(.35, 160, 85, .045) + noise(.35, 300, 2600, .015) * .6, 1.5), .85); save(f"sack{i+1}", soft(thump(.4, 110 + 8 * i, 58, .07) + noise(.4, 150, 1300, .05) * .9, 1.4), .8)
save("lever", room(seq(.7, (steel(.5, 420, .05), .10, .7), (thump(.3, 180, 80, .05), .10, 1), (steel(.2, 900, .02), 0, .4), (noise(.3, 200, 900, .05), .12, .5)), .5, .25, long=.3), .85)
save("hook", room(steel(.8, 760, .12) + noise(.8, 1500, 7000, .008) * .8 + thump(.8, 240, 150, .03) * .6, .6, .25, long=.4), .75)
save("ding", room(bell(1.8, 2350, .5), .5, .2, long=.3), .7)
save("press_warn", seq(.4, *[(steel(.10, 620, .02), .055 * i, .5) for i in range(6)], (band(white(.36), 1800, 6000) * .25, 0, 1)), .5)
save("press", room(soft(thump(1.0, 130, 38, .16) * 1.4 + steel(1.0, 190, .10) * .5 + noise(1.0, 120, 3000, .05), 2.4), .8, .28, long=.5), .97)
save("chute", seq(2.0, (band(white(1.8), 250, 1500) * np.interp(T(1.8), [0, .1, .7, 1.8], [0, 1, .8, 0]), 0, 1.0), (slide(1.4, 240, 980, .7) * np.interp(T(1.4), [0, .1, 1.4], [0, .5, 0]), .1, .5), *[(wood(.2, 260 + 40 * i, .02), .15 + .13 * i, .5) for i in range(7)]), .85)
save("bell", room(sum(put(np.zeros(int(4.2 * SR)), bell(2.6, 523, .9), .75 * i, 1) for i in range(3)), 1.3, .4), .85)
save("letter", room(seq(1.1, (noise(.12, 1500, 8000, .02), 0, .5), *[(bell(.9, f, .25), .02 + .08 * i, .5) for i, f in enumerate((1047, 1319, 1568))]), .6, .3, long=.3), .6)
save("won", room(seq(2.8, *[(bell(1.6, 440 * 2 ** ((n - 69) / 12), .5), t, g) for t, n, g in ((0, 67, .6), (.14, 72, .6), (.28, 76, .7), (.42, 79, .8), (.80, 77, .6), (.94, 81, .7), (1.08, 84, 1.0))]), 1.1, .35), .7)
save("pick", wood(.14, 820, .014), .4); save("yes", seq(.35, (soft(thump(.2, 190, 90, .03) + noise(.2, 300, 3000, .012), 2), 0, 1), (wood(.2, 520, .02), .01, .4)), .7); save("no", wood(.2, 210, .03), .5); save("page", noise(.4, 700, 6500, .07) * np.interp(T(.4), [0, .06, .4], [0, 1, .3]), .4)
def go_round(L, f, k): t = T(L); return band(white(L), 120, 900) * (1 + .5 * np.sin(2 * np.pi * f * t)) * .5 + sum(np.sin(2 * np.pi * 46 * j * t + rng.uniform(0, 6)) / j for j in (1, 2, 3, 5)) * k
b = go_round(4.25, 6, .20); [put(b, wood(.12, 300 + 60 * (i % 2), .012), i * .25, .5) for i in range(16)]; save("belt", loop(b), .5)
w = go_round(3.25, 9, .08); [put(w, steel(.10, 500 + 90 * (i % 3), .01), i * .1875, .22) for i in range(16)]; save("wheels", loop(w), .55)
c = np.zeros(int(2.25 * SR)); [put(c, steel(.12, 1100 + 130 * (i % 4), .015), i * .125 + .01 * (i % 2), .6) for i in range(17)]; save("chain", loop(c + band(white(2.25), 300, 1200) * .06), .45)
save("tick", seq(2.0, (wood(.1, 1500, .008), .0, 1), (wood(.1, 1150, .008), 1.0, .8)), .25)
# ---- the tune: a slow beat for the night shift. An electric piano, a round bass, a lazy drum, dust on the record
def keys(L, n, g=1.0): t = T(L); f = note(n); i = 1.6 * np.exp(-t * 5) + .25; x = np.sin(2 * np.pi * f * t + i * np.sin(2 * np.pi * f * t)) + .22 * np.sin(2 * np.pi * f * 7 * t) * np.exp(-t * 16); return x * np.exp(-t * 1.5) * np.minimum(1, t / .004) * np.minimum(1, (L - t) / .06) * (1 + .22 * np.sin(2 * np.pi * 4.6 * t)) * g
def bass(L, n): t = T(L); f = note(n) * (1 + .05 * np.exp(-t * 40)); return np.tanh(1.6 * np.sin(2 * np.pi * np.cumsum(f) / SR) + .35 * np.sin(4 * np.pi * np.cumsum(f) / SR)) * np.interp(t, [0, .008, L * .75, L], [0, 1, .7, 0])
def kick(): return soft(thump(.42, 135, 48, .085, 36) + noise(.42, 900, 4000, .004) * .3, 2)
def snare(): return soft(noise(.28, 700, 7000, .045) + thump(.28, 235, 170, .035) * .9 + wood(.28, 480, .015) * .3, 1.7)
def hat(o=False): return noise(.26 if o else .07, 6000, 13000, .06 if o else .012)
def vibes(L, n): t = T(L); f = note(n); return (np.sin(2 * np.pi * f * t) + .30 * np.sin(2 * np.pi * f * 4 * t) * np.exp(-t * 9) + .06 * np.sin(2 * np.pi * f * 10 * t) * np.exp(-t * 30)) * np.exp(-t * 2.3) * (1 + .3 * np.sin(2 * np.pi * 5.2 * t)) * np.minimum(1, t / .002) * np.minimum(1, (L - t) / .05)
bpm = 82; b = 60 / bpm; bars = 16; M = np.zeros((int(round(b * 4 * bars * SR)), 2)); D = M.copy(); SW = .10
CH = [(38, (57, 60, 65, 69)), (43, (59, 62, 65, 69)), (36, (55, 59, 64, 67)), (33, (55, 61, 64, 70)), (38, (57, 60, 65, 72)), (43, (59, 62, 65, 71)), (40, (55, 59, 62, 67)), (33, (55, 61, 64, 73))]
for i in range(bars):
    r, h = CH[i % 8]; s = i * 4
    for t, L, g in ((0, 2.4, .20), (2.5 + SW, 1.1, .14)): [add(M, keys(L * b, n), (s + t) * b + .012 * j, g, (j - 1.5) * .28) for j, n in enumerate(h)]
    for t, n, L in ((0, r, 1.3), (1.5 + SW, r, .4), (2.5 + SW, r + (7 if i % 2 else 12), .8), (3.5 + SW, r + 5 if i % 4 == 3 else r, .4)): add(D, bass(L * b, n), (s + t) * b, .42)
    for t, g in ((0, 1), (1.5 + SW, .55), (2.5 + SW, .85)) + (((3.75, .5),) if i % 4 == 3 else ()): add(D, kick(), (s + t) * b, .85 * g)
    for t in (1, 3): add(D, snare(), (s + t) * b + .012, .50, .04)
    if i % 2: add(D, snare(), (s + 3.75 + SW * .5) * b, .13, -.1)
    for t in range(8): add(D, hat(t == 7 and i % 4 == 1), (s + t * .5 + (SW if t % 2 else 0)) * b, .15 if t % 2 == 0 else .10, .3)
MEL = [(2, 69, .5), (2.5, 72, .5), (3, 74, 1), (4.5, 76, .5), (5, 74, 1.5), (8, 72, .5), (8.5, 71, .5), (9, 67, 1.5), (12.5, 70, .5), (13, 73, .5), (13.5, 76, 1.5), (18, 77, .5), (18.5, 76, .5), (19, 74, 1), (20.5, 71, 1), (22, 67, 1), (24.5, 66 + 1, .5), (25, 71, .5), (25.5, 74, 1.5), (28.5, 73, .5), (29, 70, .5), (29.5, 69, 2)]
for t, n, L in MEL: add(M, vibes(max(1.2, L * b * 1.6), n), (32 + t + (SW if t % 1 else 0)) * b, .26, .25)
for t, n, L in MEL[::3]: add(M, vibes(1.4, n - 12), (t + (SW if t % 1 else 0)) * b, .12, -.35)
M = hall(M, 1.1, .22, 3600); M = band(M.T, 60, 5200).T; M /= np.abs(M).max(); D /= np.abs(D).max(); dust = np.zeros(len(M)); k = rng.integers(0, len(M) - 400, 260); dust[k] = rng.normal(size=260) * .5; dust = band(dust, 1200, 7000) * .5 + band(rng.normal(size=len(M)), 800, 6000) * .004
save("night", np.tanh((M * .62 + D * .70 + dust[:, None] * .5) * 1.25), .82, 3, True)
print(sum(os.path.getsize(O + f) for f in os.listdir(O) if f.endswith(".ogg")) // 1024, "KB", len([f for f in os.listdir(O) if f.endswith('.ogg')]))
