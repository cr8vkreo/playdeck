# What the night in the rail yard needs to be heard: rain, thunder, a train, a siren, the knife, the charge, and two pieces
# of music. All worked out here, nothing recorded. sounds_raid.py OUT [names]
import sys, subprocess, numpy as np
from scipy import signal as sg
O = sys.argv[1].rstrip("/") + "/"; ONLY = sys.argv[2:]; SR = 44100; rng = np.random.default_rng(11)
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
t = T(0.34); x = flt(white(0.34), 2600, 9000) * np.interp(t, [0, 0.02, 0.11, 0.15, 0.34], [0, 0.35, 1.0, 0.1, 0]) + 0.5 * np.pad(bell(0.22, [(3850, 1, 1), (5230, .6, .7), (7410, .4, .5)], 0.05), (int(.12 * SR), 0))[:len(t)]; save("knife_out", x, 0.55)
x = flt(white(0.30), 500, 3600) * np.interp(T(0.30), [0, 0.05, 0.13, 0.30], [0, 1, 0.35, 0]) * (1 + 0.6 * np.sign(np.sin(2 * np.pi * 34 * T(0.30)))); save("knife_pull", x, 0.5)
for i in range(2):
    t = T(0.30); x = np.sin(2 * np.pi * np.cumsum(70 + 160 * np.exp(-t * 34)) / SR) * 0.5 ** (t / 0.03) + 0.8 * flt(white(0.30), 900, 5200 - 900 * i) * 0.5 ** (t / 0.014) + 0.45 * flt(white(0.30), 300, 1500) * np.interp(t, [0, 0.03, 0.09, 0.30], [0, 0.2, 1, 0]); save(f"stab{i+1}", x, 0.85)
x = low(flt(white(0.6), 180, 900), 700) * np.interp(T(0.6), [0, 0.04, 0.22, 0.6], [0, 1, 0.5, 0]); f = 150 + 40 * np.exp(-T(0.6) * 6); x += 0.6 * low(sg.sawtooth(2 * np.pi * np.cumsum(f) / SR), 650) * np.interp(T(0.6), [0, 0.03, 0.12, 0.35, 0.6], [0, 1, 0.6, 0.1, 0]); save("gasp", x, 0.5)
# weather
L = 9.0; a = np.stack([flt(white(L), 900, 9500, 1) for _ in range(2)], 1) * 0.5 + np.stack([low(white(L), 420) for _ in range(2)], 1) * 0.7
for _ in range(900): d = T(0.03); g = rng.uniform(0.2, 1.5); p = rng.uniform(0.2, 0.8); y = np.sin(2 * np.pi * rng.uniform(1500, 5200) * d) * 0.5 ** (d / 0.004) * g; put(a, np.stack([y * (1 - p), y * p], 1), rng.uniform(0, L - 0.05), 2.2)
save("rain", ring(a, 1.0), 0.5, True, "2")
for i in range(3):
    L = 6.5; t = T(L); e = np.zeros(len(t)); s = 0.02 + 0.10 * i
    for k in range(9): e += rng.uniform(0.3, 1) * np.where(t > s, np.exp(-(t - s) / rng.uniform(0.3, 1.1)), 0); s += rng.uniform(0.12, 0.6)
    x = low(white(L), 95 + 40 * (2 - i)) * e * 7 + low(white(L), 380) * e ** 1.5 * 1.1; x[:int(.5 * SR)] += (flt(white(0.5), 700, 5000) * 0.5 ** (T(0.5) / 0.05) * 5 if i == 0 else 0); save(f"thunder{i+1}", x, 0.9, False, "2")
# the train: wheels over the joints, two and two
beat = 0.82; L = beat * 8; a = np.stack([low(white(L + 1), 160) * 3.2 + flt(white(L + 1), 260, 1500) * 0.35 for _ in range(2)], 1); a = ring(a, 1.0)
for k in range(8):
    for d, g in ((0.0, 1.0), (0.11, 0.8), (0.40, 0.55), (0.50, 0.45)):
        c = T(0.16); y = np.sin(2 * np.pi * (95 + 9 * (k % 2)) * c) * 0.5 ** (c / 0.022) * 2.6 + flt(white(0.16), 700, 3600) * 0.5 ** (c / 0.012) * 1.3 + bell(0.16, [(1180, .3, 1), (1730, .2, .8)], 0.03); q = 0.35 + 0.3 * (d > 0.3)
        for ch, w in ((0, 1 - q), (1, q)): wrap(a[:, ch], y, k * beat + d, g * w * 1.7)
save("train", a, 0.75, True)
def horn(fs, L): t = T(L); e = np.interp(t, [0, 0.10, L - 0.45, L], [0, 1, 0.9, 0]); return sum(low(sg.sawtooth(2 * np.pi * np.cumsum(f * (1 - 0.03 * np.exp(-t * 14)) + 0.7 * np.sin(2 * np.pi * 5.1 * t + i)) / SR), 2100) for i, f in enumerate(fs)) * e
x = np.zeros(int(4.6 * SR)); put(x, horn([311, 370, 415, 494, 622], 1.3), 0.0); put(x, horn([311, 370, 415, 494, 622], 2.4), 1.55); y = x.copy()
for d, g in ((0.21, .35), (0.37, .28), (0.61, .2), (0.93, .13)): put(y, low(x, 1300)[:len(x) - int(d * SR)], d, g)
save("horn", y, 0.8)
# siren: up and down, a round trip of 6 s
t = T(6.0); f = 420 + 250 * (0.5 - 0.5 * np.cos(2 * np.pi * t / 6.0)); ph = np.cumsum(f) / SR; ph *= round(ph[-1]) / ph[-1]; x = low(sg.square(2 * np.pi * ph) * 0.5 + sg.sawtooth(4 * np.pi * ph) * 0.3, 2300); save("siren", x, 0.6, True)
# radio
t = T(0.16); x = flt(white(0.16), 700, 3400) * np.interp(t, [0, 0.01, 0.10, 0.16], [0, 1, 0.8, 0]); x[:int(.035 * SR)] += 1.5 * np.sin(2 * np.pi * 1380 * T(0.035)); save("radio", x, 0.42)
t = T(0.10); save("tick", np.sin(2 * np.pi * 2210 * t) * 0.5 ** (t / 0.018) + .4 * np.sin(2 * np.pi * 3320 * t) * 0.5 ** (t / .01), 0.45)
# the charge and what comes down after it
L = 5.0; t = T(L); x = np.sin(2 * np.pi * np.cumsum(27 + 75 * np.exp(-t * 7)) / SR) * 0.5 ** (t / 0.42) * 3 + low(white(L), 240) * 0.5 ** (t / 0.7) * 6 + flt(white(L), 500, 7000) * 0.5 ** (t / 0.07) * 2.4
for _ in range(60): d = T(0.12); put(x, flt(white(0.12), 900, 5200) * 0.5 ** (d / 0.012), rng.uniform(0.5, 3.4), rng.uniform(0.1, 0.5))
save("boom", np.tanh(x * 0.8), 0.98)
L = 4.4; t = T(L); f = 92 + 46 * np.sin(2 * np.pi * 0.23 * t) + 25 * np.sin(2 * np.pi * 1.7 * t) + 14 * np.sin(2 * np.pi * 4.3 * t); x = flt(sg.sawtooth(2 * np.pi * np.cumsum(f) / SR) + 0.5 * sg.sawtooth(2 * np.pi * np.cumsum(f * 2.76) / SR), 180, 2600) * np.interp(t, [0, 0.3, 1.2, 2.1, 3.0, 4.4], [0, 0.5, 0.35, 1.0, 0.8, 0]) * (0.6 + 0.4 * np.abs(low(white(L), 9)) / 0.02).clip(0, 1.6)
save("groan", x, 0.6)
L = 3.0; t = T(L); x = np.sin(2 * np.pi * np.cumsum(38 + 60 * np.exp(-t * 11)) / SR) * 0.5 ** (t / 0.28) * 3 + low(white(L), 700) * 0.5 ** (t / 0.22) * 3 + bell(L, [(143, 1, 1), (231, .8, .8), (387, .7, .6), (611, .5, .45), (984, .35, .3), (1570, .2, .2)], 0.5) * 0.9
save("crash", np.tanh(x), 0.95)
x = flt(white(1.6), 1500, 9000) * np.interp(T(1.6), [0, 0.03, 0.4, 1.6], [0, 1, 0.5, 0]); save("hiss", x, 0.4)
t = T(1.5); x = sg.sawtooth(2 * np.pi * np.cumsum(np.interp(t, [0, 0.5, 1.5], [46, 50, 62])) / SR); save("riser", low(np.cumsum(white(1.5)) * 0, 100) + low(x, 900) * (t / 1.5) ** 2 + flt(white(1.5), 500, 6000) * (t / 1.5) ** 4 * 1.5, 0.6)
# ---- music. E minor, 70 to the minute felt in halves; the quiet one breathes and ticks, the loud one drives
B = 60 / 140
def note(n): return 440 * 2 ** ((n - 69) / 12)
def pad(n, L, cut): t = T(L); x = sum(sg.sawtooth(2 * np.pi * note(n) * d * t + p) for d, p in ((1, 0), (1.004, 1), (0.996, 2), (0.5, .5))); return low(x, cut) * np.interp(t, [0, min(.7, L / 3), L - .8, L], [0, 1, .8, 0])
def pluck(n, L=0.5, cut=1800): t = T(L); return low(sg.square(2 * np.pi * note(n) * t, 0.3), cut) * 0.5 ** (t / 0.075)
def kick(): t = T(0.5); return np.sin(2 * np.pi * np.cumsum(43 + 150 * np.exp(-t * 32)) / SR) * 0.5 ** (t / 0.10)
def sub(n, L): t = T(L); return np.tanh(1.6 * np.sin(2 * np.pi * np.cumsum(note(n) + 40 * np.exp(-t * 40)) / SR)) * np.interp(t, [0, .004, L * .7, L], [0, 1, .7, 0])
def snare(): t = T(0.34); return flt(white(0.34), 1100, 9000) * 0.5 ** (t / 0.045) + 0.7 * np.sin(2 * np.pi * 190 * t) * 0.5 ** (t / 0.03)
def hat(h=.012): t = T(0.12); return flt(white(0.12), 7000, 15000) * 0.5 ** (t / h)
def tom(f): t = T(0.7); return np.sin(2 * np.pi * np.cumsum(f + f * .8 * np.exp(-t * 18)) / SR) * 0.5 ** (t / 0.13) + .3 * low(white(.7), 500) * 0.5 ** (t / .03)
bars = 16; N = int(bars * 4 * B * SR); roots = [40, 40, 36, 38] * 4
q = np.zeros((N, 2)); r = np.zeros((N, 2))
def st(out, x, at, g, p=0.5): wrap(out[:, 0], x, at, g * np.cos(p * np.pi / 2) * 1.2); wrap(out[:, 1], x, at, g * np.sin(p * np.pi / 2) * 1.2)
for b in range(0, bars, 2):
    n = [40, 43, 36, 38][(b // 2) % 4]; at = b * 4 * B
    st(q, pad(n + 12, 8 * B + .8, 480), at, .22, .35); st(q, pad(n + 19, 8 * B + .8, 620), at, .13, .7); st(q, sub(n - 12, 6 * B), at, .30); st(r, pad(n + 12, 8 * B + .5, 1100), at, .13, .3); st(r, pad(n + 15 if n != 36 else n + 16, 8 * B + .5, 1300), at, .09, .7)
for b in range(bars):
    at = b * 4 * B; n = roots[b]
    for s in range(16): st(q, hat(.006), at + s * B / 4, .10 if s % 4 else .22, .3 + .4 * (s % 2))
    st(q, tom(62), at, .55); st(q, tom(62), at + B * 2.75, .3)
    if b % 4 == 3: st(q, pluck(n + 31, .8, 1400), at + B * 2, .18, .75); st(q, pluck(n + 27, .8, 1400), at + B * 3, .15, .25)
    for s, g in ((0, 1), (3, .7), (7, .55), (10, .95)): st(r, kick(), at + s * B / 4 * 1.0, .9 * g)
    st(r, sub(n - 12, B * 1.4), at, .50); st(r, sub(n - 12, B * 1.0), at + B * 2.5, .42); st(r, snare(), at + B * 2, .55)
    for s in range(16):
        st(r, hat(.010 if s % 4 != 2 else .05), at + s * B / 4, .16 if s % 2 else .24, .62)
        if b % 2 and s >= 12: st(r, hat(.007), at + (s + .5) * B / 4, .15, .4)
        a = [0, 0, 12, 0, 7, 0, 10, 12, 0, 0, 12, 0, 15, 12, 10, 7][s]; st(r, pluck(n + 12 + a, .3, 1200 + 900 * (b >= 8)), at + s * B / 4, .17, .3 + .4 * (s % 2))
    if b % 4 == 3: [st(r, tom(f), at + (3 + i / 4) * B, .5, .3 + .15 * i) for i, f in enumerate((130, 110, 88, 70))]
    if b % 8 == 0: st(r, flt(white(2.2), 3000, 14000) * 0.5 ** (T(2.2) / .5), at, .22)
save("quiet", np.tanh(q * 1.1), 0.7, True, "3"); save("loud", np.tanh(r * 1.2), 0.85, True, "3")
