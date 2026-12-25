import sys, subprocess, numpy as np
from scipy import signal as sg
O = sys.argv[1].rstrip("/") + "/"; ONLY = sys.argv[2:]; SR = 44100; rng = np.random.default_rng(29)
def save(n, x, peak, loop=False, q="3"):
    if ONLY and not any(n.startswith(o) for o in ONLY): return
    x = np.asarray(x, float); x = x / np.abs(x).max() * peak
    if not loop:
        f = min(400, x.shape[0] // 4); w = np.ones(x.shape[0]); w[:32] = np.linspace(0, 1, 32); w[-f:] = np.linspace(1, 0, f); x = x * (w if x.ndim == 1 else w[:, None])
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", str(1 if x.ndim == 1 else 2), "-i", "-", "-c:a", "libvorbis", "-q:a", q, O + n + ".ogg"], input=x.astype(np.float32).tobytes(), check=True)
def T(L): return np.arange(int(L * SR)) / SR
def flt(x, lo, hi, n=2): return sg.sosfilt(sg.butter(n, (lo, hi), "bp", fs=SR, output="sos"), x, axis=0)
def low(x, f, n=2): return sg.sosfilt(sg.butter(n, f, "lp", fs=SR, output="sos"), x, axis=0)
def white(L): return rng.normal(size=int(L * SR))
def ring(x, fade):        # the end runs into the beginning
    f = int(fade * SR); a = x[:-f].copy(); w = np.linspace(0, 1, f); w = w if x.ndim == 1 else w[:, None]; a[:f] = a[:f] * np.sqrt(w) + x[-f:] * np.sqrt(1 - w); return a
def put(out, x, at, g=1.0): i = int(at * SR); n = min(len(x), len(out) - i); out[i:i + n] += x[:n] * g
def wrap(out, x, at, g=1.0):
    i = int(at * SR) % len(out); idx = (i + np.arange(len(x))) % len(out); np.add.at(out, idx, x * g)
def bell(L, fs, half): t = T(L); return sum(a * np.sin(2 * np.pi * f * t + i) * 0.5 ** (t / (half * h)) for i, (f, a, h) in enumerate(fs))
# the knife
# What the night on the pier needs to be heard: the drowned, the sea, boards, a claw machine, bells, and a fairground organ
# with a waltz of our own. All worked out here, nothing recorded. sounds_pier.py OUT [names]
def env(L, pts): return np.interp(T(L), [p[0] for p in pts], [p[1] for p in pts])
def voice(L, f, forms, breath, rough):       # a throat full of water: a buzz through a mouth, a rattle on top
    t = T(L); ph = 2 * np.pi * np.cumsum(f * (1 + 0.02 * np.sin(2 * np.pi * 5.3 * t) + rough * 0.06 * low(white(L), 30))) / SR; x = sg.sawtooth(ph) + 0.5 * sg.sawtooth(ph * 0.5) + breath * white(L) * 0.8; x *= 1 + rough * np.sign(np.sin(2 * np.pi * np.cumsum(24 + 9 * np.sin(2 * np.pi * 1.7 * t)) / SR)) * 0.5
    y = np.zeros(len(t)); n = 24; seg = len(t) // n
    for (fc, bw, g) in forms:
        for k in range(n):          # the mouth moves while it moans
            a = max(0, k * seg - seg // 2); b = min(len(t), (k + 1) * seg + seg // 2); u = (k + 0.5) / n; c = fc[0] + (fc[1] - fc[0]) * u; w = np.hanning(b - a) if b - a > 2 else 1; y[a:b] += flt(x[a:b], max(60, c - bw), c + bw, 1) * w * g
    return y
def echo(x, more, taps):
    y = np.concatenate([x, np.zeros(int(more * SR))]); z = y.copy()
    for d, g, f in taps: s = int(d * SR); z[s:] += low(y, f)[:len(y) - s] * g
    return z
def bubbles(L, n, g=1.0):
    y = np.zeros(int(L * SR))
    for _ in range(n): d = T(0.07); f = rng.uniform(260, 900); put(y, np.sin(2 * np.pi * np.cumsum(f * (1 + 5 * d)) / SR) * 0.5 ** (d / 0.014) * rng.uniform(0.2, 1), rng.uniform(0, L - 0.08), g)
    return y
M = [(1.7, 92, (430, 610), (950, 780), 0.35), (2.3, 74, (520, 360), (1120, 820), 0.5), (1.3, 118, (380, 700), (1300, 1050), 0.3), (2.6, 84, (600, 420), (900, 1150), 0.6)]
for i, (L, f, a, b, r) in enumerate(M):
    t = T(L); p = f * np.interp(t, [0, L * .3, L * .7, L], [0.86, 1.12, 1.0, 0.72]); x = voice(L, p, [(a, 110, 1.0), (b, 140, 0.55), ((2500, 2300), 300, 0.12)], 0.5, r) * env(L, [(0, 0), (L * .22, 1), (L * .6, .8), (L, 0)]); x += bubbles(L, 9, 0.35) * np.abs(x).max(); save(f"moan{i+1}", echo(x, 0.5, [(.07, .22, 1400), (.19, .16, 900), (.33, .10, 700)]), 0.75, False, "2")
for i in range(3):
    L = 0.62; t = T(L); x = voice(L, 150 + 30 * i + 90 * np.exp(-t * 7), [((760, 560), 170, 1), ((1500, 1200), 240, .7), ((2900, 2500), 420, .35)], 1.1, 0.7) * env(L, [(0, 0), (.05, 1), (.3, .7), (L, 0)]); w = flt(white(L), 700, 4200) * env(L, [(0, 0), (.22, .2), (.33, 1), (.44, .1), (L, 0)]); save(f"claw{i+1}", x / np.abs(x).max() + 0.35 * w / np.abs(w).max(), 0.8, False, "2")
for i in range(2):
    L = 1.5; x = voice(L, (120 - 25 * i) * np.interp(T(L), [0, .2, L], [1.25, 1.0, .5]), [((640, 340), 130, 1), ((1200, 700), 170, .6)], 0.8, 0.8) * env(L, [(0, 0), (.04, 1), (.5, .6), (1.3, 0), (L, 0)]); save(f"drown{i+1}", x / np.abs(x).max() + bubbles(L, 34, 0.55), 0.8, False, "2")
    L = 1.3; x = low(white(L), 900 + 300 * i) * env(L, [(0, 0), (.02, 1), (.12, .55), (.5, .2), (L, 0)]) * 1.5 + flt(white(L), 1500, 8000) * env(L, [(0, 0), (.05, .8), (.3, .35), (.9, .06), (L, 0)]); save(f"splash{i+1}", x / np.abs(x).max() + bubbles(L, 26, 0.3), 0.8, False, "2")
    L = 0.7; x = np.zeros(int(L * SR))
    for k in range(9): c = T(0.10); put(x, flt(white(0.10), 500 + 180 * k, 6500) * 0.5 ** (c / rng.uniform(.004, .016)), 0.02 + 0.018 * k + rng.uniform(0, .03), rng.uniform(.4, 1.1))
    c = T(0.4); put(x, sum(np.sin(2 * np.pi * f * c) * 0.5 ** (c / h) for f, h in ((185 + 30 * i, .05), (330, .035), (512, .02))) * 0.7, 0.01); put(x, flt(white(0.2), 900, 3000) * 0.5 ** (T(0.2) / .03) * .6, 0.42); save(f"crack{i+1}", x, 0.9, False, "2")
    L = 0.42; t = T(L); x = np.zeros(len(t))
    for k in range(16): c = T(0.02); put(x, flt(white(0.02), 1800, 12000) * 0.5 ** (c / .003), rng.uniform(0, .3), rng.uniform(.3, 1.2))
    x += 0.45 * np.sign(np.sin(2 * np.pi * (100 + 20 * i) * t)) * low(white(L), 6000) * env(L, [(0, 1), (.3, .5), (L, 0)]); save(f"zap{i+1}", x, 0.65, False, "2")
x = np.zeros(int(.5 * SR))
for at, g in ((0.0, 1), (0.16, .8)): c = T(0.14); put(x, bell(0.14, [(2100, .35, 1), (3300, .25, .6), (420, 1, 2)], .035) + flt(white(.14), 400, 3800) * 0.5 ** (c / .006) * 1.3, at, g)
save("nail", x, 0.8)
L = 0.5; x = flt(white(L), 250, 2600) * 0.5 ** (T(L) / .035) + bubbles(L, 20, .5) + 1.2 * np.sin(2 * np.pi * np.cumsum(60 + 190 * np.exp(-T(L) * 28)) / SR) * 0.5 ** (T(L) / .05); save("pulp", x, 0.9)
L = 0.8; x = low(white(L), 900) * 0.5 ** (T(L) / .07) * 2 + np.sin(2 * np.pi * np.cumsum(48 + 150 * np.exp(-T(L) * 20)) / SR) * 0.5 ** (T(L) / .1) * 1.5
for k in range(40): c = T(.02); put(x, flt(white(.02), 3000, 11000) * 0.5 ** (c / .003), .08 + rng.exponential(.18) % .65, rng.uniform(.05, .35))
save("pop", x, 0.95)
# metal and money
def coins(n, L):
    x = np.zeros(int(L * SR))
    for k in range(n): f = rng.uniform(3200, 5600); put(x, bell(.28, [(f, 1, 1), (f * 1.47, .7, .6), (f * 2.09, .4, .35)], rng.uniform(.02, .06)), rng.uniform(0, L - .3) if k else 0, rng.uniform(.4, 1))
    return x
save("coins", coins(7, .75), 0.5); tone = lambda f, L, h: bell(L, [(f, 1, 1), (f * 2.0, .7, .5), (f * 2.76, .5, .45), (f * 5.4, .25, .3), (f * 0.5, 1.3, .35)], h)
save("bell", tone(620, 3.2, .55), 0.85); x = tone(98, 4.0, .9) + 0.4 * voice(4.0, np.full(int(4 * SR), 46.0), [((300, 200), 90, 1)], .6, .6) * env(4.0, [(0, 0), (.6, 1), (2.6, .5), (4, 0)]); save("bell_deep", x, 0.9, False, "2")
x = np.zeros(int(1.1 * SR)); put(x, flt(white(.12), 300, 3000) * 0.5 ** (T(.12) / .012), 0, 1.0); put(x, bell(.7, [(210, 1, 1), (347, .8, .7), (590, .5, .5), (1330, .2, .4)], .09) * 1.1 + flt(white(.7), 200, 2600) * 0.5 ** (T(.7) / .02) * 1.6, .27); save("lever", x, 0.95)
L = 3.2; t = T(L); x = sum(sg.sawtooth(2 * np.pi * np.cumsum(f * np.interp(t, [0, 1.4, L], [.2, 1, 1])) / SR + i) for i, f in enumerate((60, 120.4, 180.6))); x = low(x, 900) * env(L, [(0, 0), (.3, .5), (1.4, 1), (2.4, .3), (L, 0)]) * .4
for at in (.55, .8, .95, 1.4, 1.75): put(x, flt(white(.18), 900, 7000) * 0.5 ** (T(.18) / .02) + bell(.18, [(120, 1, 1.5)], .05), at, 1.1)
save("power", x, 0.85, False, "2")
L = 1.7; x = np.zeros(int(L * SR))
for k in range(11): put(x, flt(white(.07), 500, 2600) * 0.5 ** (T(.07) / .01) + bell(.07, [(160 + 12 * k, 1, 1)], .02), .09 * k + .05, .8)
x += low(white(L), 260) * env(L, [(0, 0), (.1, 1), (1.1, 1), (1.4, 0), (L, 0)]) * 1.4; put(x, bell(.4, [(96, 1, 2), (173, .6, 1)], .08), 1.15, 1.0); save("gate", x, 0.85, False, "2")
# little tunes, all on the same music box
def box_(notes, step, L, h=.16, oct_=1.0):
    x = np.zeros(int(L * SR))
    for i, n in enumerate(notes):
        if n is None: continue
        for m in (n if isinstance(n, tuple) else (n,)): f = 440 * 2 ** ((m - 69) / 12) * oct_; put(x, bell(min(1.6, L - i * step - .01), [(f, 1, 1), (f * 3.0, .4, .4), (f * 5.9, .15, .2)], h), i * step, .8)
    return x
save("card", box_([69, 72, 76, 81, None, 80, (81, 84, 88)], .11, 2.0, .22), 0.7); save("prize", box_([88, 91, 95, 100], .06, 1.1, .12), 0.6); save("prize_take", box_([(76, 81), (81, 85), (85, 88), (88, 93)], .08, 1.5, .2), 0.7); save("prize_end", box_([81, 76, 72], .11, .8, .08), 0.5)
save("claw_song", box_([69, 76, 72, 76, 70, 77, 73, 77, 71, 78, 74, 78, 72, 79, 75, 79, 76, 81, 77, 81, 80, 83, 80, 88], .125, 3.4, .10), 0.6, False, "2"); x = box_([(45, 57, 60), None, None, (44, 56, 59), None, (45, 52, 57, 64)], .22, 3.0, .5, 1.0); y = low(white(3.0), 200) * env(3.0, [(0, 0), (.3, 1), (3, 0)]); save("round", x / np.abs(x).max() + .3 * y / np.abs(y).max(), 0.8, False, "2")
save("round_end", box_([(69, 72, 76), None, (68, 71, 76), None, (69, 72, 76, 81)], .17, 2.6, .45), 0.7, False, "2"); x = box_([69, 68, 65, 64, 60, 59, 57, None, (45, 52, 57)], .21, 4.2, .4); w = 1 - .0; save("lost", echo(x, .6, [(.11, .3, 1800), (.27, .22, 1200)]), 0.75, False, "2")
L = 2.4; t = T(L); x = flt(white(L), 200, 1800) * env(L, [(0, 0), (.08, 1), (.5, .3), (L, 0)]) + 1.5 * sum(np.sin(2 * np.pi * f * t * (1 + .02 * t)) * env(L, [(0, 0), (.3, 1), (1.2, .6), (L, 0)]) for f in (440, 660, 880)) * .25; save("candle", x, 0.85, False, "2")
# the sea under the boards; and what it sounds like when it comes up
def loop_noise(L, bands, swell, per):
    a = np.zeros((int((L + 1) * SR), 2))
    for ch in range(2):
        for lo_, hi_, g in bands: a[:, ch] += flt(white(L + 1), lo_, hi_, 1) * g
        a[:, ch] *= 1 + swell * np.sin(2 * np.pi * T(L + 1) / per + ch * 1.2)
    return ring(a, 1.0)
save("sea", loop_noise(12.0, [(40, 300, 1.6), (300, 1600, .5), (1600, 5000, .12)], .55, 6.0), 0.5, True, "1")
a = loop_noise(12.0, [(30, 160, 2.2), (200, 900, .4)], .3, 4.0); t = T(12.0)
for f, d in ((55.0, 0), (58.25, 1), (82.5, 2), (110.0, 3)): a += (low(sg.sawtooth(2 * np.pi * round(f * 12) / 12 * t + d), 330) * (.5 + .5 * np.sin(2 * np.pi * t / 12 * (1 + d % 3) + d)))[:, None] * .55
for k in range(6): wrap(a[:, k % 2], tone(116.5 if k % 2 else 110, 2.8, .7), 2.0 * k, .8)
save("tide", a, 0.75, True, "1")
# ---- the organ in the carousel: a waltz in A minor, thirty-two bars, a little out of tune because of the salt
Q = 60 / 156.0; BAR = 3 * Q; N = 32; out = np.zeros(int(BAR * N * SR))
MEL = [(76, 2), (72, 1), (69, 2), (71, 1), (72, 1), (74, 1), (72, 1), (71, 3), (74, 2), (71, 1), (68, 2), (69, 1), (71, 1), (72, 1), (71, 1), (69, 3), (76, 2), (77, 1), (76, 2), (72, 1), (81, 1), (79, 1), (77, 1), (76, 3), (74, 2), (76, 1), (77, 1), (76, 1), (74, 1), (72, 1), (71, 1), (68, 1), (69, 3),
       (72, 1), (76, 1), (79, 1), (84, 2), (83, 1), (81, 1), (79, 1), (77, 1), (76, 3), (74, 1), (77, 1), (81, 1), (86, 2), (84, 1), (83, 1), (81, 1), (79, 1), (84, 3), (81, 2), (80, 1), (81, 2), (76, 1), (77, 1), (76, 1), (74, 1), (72, 3), (71, 1), (72, 1), (74, 1), (76, 1), (72, 1), (71, 1), (69, 3), (69, 3)]
CH = "Am Am Am E E E E Am Am Am F Am Dm Dm E Am C C F C Dm Dm G C F F Am Am E E Am Am".split(); HARM = {"Am": (45, 57, 60, 64), "E": (40, 56, 59, 64), "F": (41, 57, 60, 65), "Dm": (38, 57, 62, 65), "C": (48, 55, 60, 64), "G": (43, 55, 59, 62)}
def pipe(m, L, bright, det=0.0):
    t = T(L); f = 440 * 2 ** ((m - 69) / 12) * (1 + det) * (1 + .004 * np.sin(2 * np.pi * 5.6 * t)); p = 2 * np.pi * np.cumsum(f) / SR; x = np.sin(p) + bright * (.5 * np.sin(2 * p) + .42 * np.sin(3 * p) + .22 * np.sin(4 * p) + .2 * np.sin(5 * p)); x += .10 * flt(white(L), 1200, 4200) * np.exp(-t * 28); return x * np.interp(t, [0, .018, L - .035, L], [0, 1, .92, 0])
at = 0.0
for m, b in MEL:
    L = b * Q * .94
    for d, g in ((0, .5), (12, .3)): wrap(out, pipe(m + d, L, .8, .0035 if d else -.002), at, g)
    if b >= 2 and m > 70: wrap(out, pipe(m - (3 if m % 12 in (0, 7, 4) else 4), L, .4), at, .22)
    at += b * Q
for k, c in enumerate(CH):
    h = HARM[c]; wrap(out, pipe(h[0], Q * .85, 1.1), k * BAR, .62)
    for j in (1, 2):
        for m in h[1:]: wrap(out, pipe(m, Q * .42, .5, .002 * (m % 3)), k * BAR + j * Q, .17)
        wrap(out, flt(white(.05), 3000, 9000) * 0.5 ** (T(.05) / .009), k * BAR + j * Q, .16)
    wrap(out, low(white(.16), 140) * 0.5 ** (T(.16) / .03) * 5, k * BAR, .30)
    if k % 8 == 7: [wrap(out, bell(.5, [(2637 * 2 ** (s / 12), 1, 1), (5100, .3, .4)], .08), k * BAR + Q * (1 + s / 8), .16) for s in (0, 3, 7, 12)]
save("organ", out, 0.7, True, "2"); print("bars", at / BAR, "seconds", len(out) / SR)
