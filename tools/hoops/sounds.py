# Makes the ball, rim, board, net, fence and signal sounds of CR8V Hoops from
# nothing but sums: every object rings at its own set of pitches, struck by a
# short burst of noise. sounds.py OUT
import sys, os, subprocess, tempfile, wave
import numpy as np
R = 44100; rng = np.random.default_rng(4)
def t(n): return np.arange(int(n * R)) / R
def noise(n): return rng.standard_normal(int(n * R))
def band(x, lo, hi):
    f = np.fft.rfft(x); k = np.fft.rfftfreq(len(x), 1 / R); f *= 1 / (1 + (np.maximum(lo, 1) / np.maximum(k, 1)) ** 6) * 1 / (1 + (k / hi) ** 6); return np.fft.irfft(f, len(x))
def ring(n, modes, jitter=0.0):
    x = t(n); y = np.zeros(len(x))
    for f, a, d in modes: y += a * np.sin(2 * np.pi * f * (1 + rng.uniform(-jitter, jitter)) * x + rng.uniform(0, 0.6)) * np.exp(-x / d)
    return y
def fit(*xs):
    n = max(len(x) for x in xs); y = np.zeros(n)
    for x in xs: y[:len(x)] += x
    return y
def env(n, a, d): x = t(n); return np.minimum(1, x / a) * np.exp(-x / d)
def room(x, amount=0.10, size=0.28):
    n = int(size * R); ir = rng.standard_normal(n) * np.exp(-np.arange(n) / R / (size / 4.5)); ir[:int(0.012 * R)] *= 0.1; w = np.convolve(x, band(ir, 200, 5200))[:len(x) + n]; w = w / (np.abs(w).max() + 1e-9) * np.abs(x).max(); y = np.zeros(len(w)); y[:len(x)] = x; return y + w * amount
def out(name, x, peak=0.89):
    x = x - np.mean(x); x = np.tanh(x / np.abs(x).max() * 1.25); x = x / np.abs(x).max() * peak; f = min(400, len(x) // 4); x[-f:] *= np.linspace(1, 0, f)
    with tempfile.NamedTemporaryFile(suffix=".wav") as w:
        q = wave.open(w.name, "wb"); q.setnchannels(1); q.setsampwidth(2); q.setframerate(R); q.writeframes((x * 32767).astype("<i2").tobytes()); q.close(); subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", w.name, "-c:a", "libvorbis", "-q:a", "5", os.path.join(D, name + ".ogg")], check=True)
D = sys.argv[1]; os.makedirs(D, exist_ok=True)
for i in range(5):                                       # leather on asphalt: a thump, the air inside, a slap
    k = rng.uniform(0.95, 1.05); x = t(0.30); f = 78 * k + 95 * np.exp(-x / 0.011); low = np.sin(2 * np.pi * np.cumsum(f) / R) * np.exp(-x / 0.050); air = ring(0.30, [(236 * k, 0.40, 0.042), (418 * k, 0.24, 0.030), (655 * k, 0.12, 0.020), (1010 * k, 0.07, 0.012)], 0.02)
    slap = band(noise(0.05), 900, 6200) * env(0.05, 0.0006, 0.0055) * 0.42; grit = band(noise(0.10), 2200, 9000) * env(0.10, 0.002, 0.018) * 0.05; out("bounce%d" % (i + 1), room(fit(low * 1.1, air, slap, grit), 0.10))
IRON = [(312, 0.8, 0.26), (498, 0.7, 0.34), (741, 0.9, 0.30), (1033, 0.7, 0.24), (1467, 0.55, 0.20), (1904, 0.42, 0.15), (2588, 0.28, 0.11), (3391, 0.18, 0.07), (4720, 0.10, 0.05)]
for i in range(4):                                       # a dead steel ring with a spring behind it
    k = rng.uniform(0.96, 1.04); m = [(f * k, a * rng.uniform(0.4, 1.0), d * rng.uniform(0.55, 0.9)) for f, a, d in IRON]; thud = ring(0.2, [(118, 1.0, 0.05), (187, 0.6, 0.04)]); tick = band(noise(0.03), 1500, 9000) * env(0.03, 0.0004, 0.004) * 0.7; rattle = np.zeros(int(0.5 * R))
    for q in range(3): s = int((0.045 + q * 0.052 + rng.uniform(0, 0.01)) * R); r = ring(0.12, [(1200 * k, 0.12, 0.02), (2400 * k, 0.08, 0.015)]) * 0.6 ** q; rattle[s:s + len(r)] += r
    out("rim%d" % (i + 1), room(fit(ring(0.6, m), thud, tick, rattle), 0.12))
for i in range(3):
    k = rng.uniform(0.95, 1.05); b = ring(0.40, [(92 * k, 1.0, 0.07), (151 * k, 0.8, 0.09), (233 * k, 0.7, 0.07), (347 * k, 0.5, 0.05), (560 * k, 0.3, 0.035), (905 * k, 0.16, 0.02)], 0.02); out("glass%d" % (i + 1), room(fit(b, band(noise(0.03), 700, 5000) * env(0.03, 0.0005, 0.006) * 0.5), 0.12))
for i in range(4):                                       # cord: a rush of small snaps, brighter at the start
    n = 0.42; x = t(n); y = np.zeros(len(x)); a = band(noise(n), 1500, 7800) * (np.exp(-((x - 0.045) / 0.030) ** 2) + 0.55 * np.exp(-((x - 0.125) / 0.05) ** 2) + 0.13 * np.exp(-((x - 0.24) / 0.07) ** 2)); y += a * 0.55
    for q in range(26): s = int(rng.uniform(0.015, 0.20) * R); c = band(noise(0.012), 1800, 9000) * env(0.012, 0.0004, 0.0022) * rng.uniform(0.3, 1.3); y[s:s + len(c)] += c[:len(y) - s]
    y += band(noise(n), 260, 900) * np.exp(-((x - 0.07) / 0.045) ** 2) * 0.35; out("net%d" % (i + 1), room(y, 0.07))
for i in range(2):
    n = 0.8; y = np.zeros(int(n * R))
    for q in range(34): s = int(min(0.6, rng.exponential(0.12)) * R); c = ring(0.10, [(rng.uniform(1700, 5200), 0.5, 0.018), (rng.uniform(800, 1700), 0.3, 0.02)]) * rng.uniform(0.2, 1.0) * np.exp(-s / R / 0.2); y[s:s + len(c)] += c
    out("fence%d" % (i + 1), room(y, 0.12), 0.7)
for i in range(3):                                       # slam: rim, board and the pole all at once
    k = rng.uniform(0.95, 1.05); m = [(f * k * 0.92, a, d * 1.25) for f, a, d in IRON]; boom = ring(0.9, [(54, 1.6, 0.16), (83, 1.3, 0.14), (131, 1.0, 0.10), (205, 0.7, 0.08)]); wob = ring(0.9, [(312, 0.5, 0.30), (498, 0.4, 0.35)]) * (0.6 + 0.4 * np.sin(2 * np.pi * 13 * t(0.9))); out("slam%d" % (i + 1), room(fit(ring(0.8, m) * 0.75, boom, wob, band(noise(0.06), 500, 7000) * env(0.06, 0.0005, 0.010) * 1.3), 0.18, 0.5), 0.95)
hands = lambda k: band(noise(0.07), 500 * k, 3400 * k) * env(0.07, 0.0008, 0.011)
for i in range(3): out("catch%d" % (i + 1), room(fit(hands(rng.uniform(0.9, 1.1)), ring(0.1, [(190, 0.7, 0.02), (330, 0.4, 0.016)])), 0.06), 0.8)
def bell(f, n=0.9, d=0.28): return ring(n, [(f, 1.0, d), (f * 2.0, 0.45, d * 0.7), (f * 3.01, 0.22, d * 0.45), (f * 4.2, 0.10, d * 0.25)])
def after(x, s): return np.concatenate([np.zeros(int(s * R)), x])
out("green", room(fit(bell(880), after(bell(1318.5), 0.055), after(bell(1760, 1.1, 0.36), 0.11), after(band(noise(0.35), 5000, 12000) * env(0.35, 0.02, 0.08) * 0.10, 0.08)), 0.16, 0.6), 0.8)
x = t(1.5); fall = 420 * np.exp(-x / 0.35) + 38; out("dark", room(fit(np.sin(2 * np.pi * np.cumsum(fall) / R) * np.exp(-x / 0.55), band(noise(0.5), 60, 900) * env(0.5, 0.003, 0.12) * 0.8, ring(1.5, [(55, 1.0, 0.6), (82.5, 0.5, 0.5)]), ring(0.12, [(2100, 0.7, 0.02), (3300, 0.5, 0.015)])), 0.2, 0.7), 0.95)
x = t(0.9); up = 60 + 520 * (x / 0.9) ** 2; out("bright", room(np.sin(2 * np.pi * np.cumsum(up) / R) * np.minimum(1, x / 0.5) * np.where(x > 0.8, (0.9 - x) / 0.1, 1) + band(noise(0.9), 800, 6000) * (x / 0.9) ** 3 * 0.35, 0.12), 0.7)
out("buzz", fit(*[ring(0.8, [(f, a, 9)]) for f, a in [(196, 1), (198.5, 0.9), (392, 0.6), (589, 0.5), (787, 0.3), (1180, 0.2)]]) * np.minimum(1, np.minimum(t(0.8) / 0.01, (0.8 - t(0.8)) / 0.05)), 0.6)
out("tick", ring(0.08, [(1150, 1, 0.012), (2300, 0.4, 0.008)]), 0.5)
out("snap", room(fit(band(noise(0.05), 900, 9000) * env(0.05, 0.0005, 0.007), ring(0.35, [(70, 1.2, 0.09), (110, 0.6, 0.07)])), 0.15), 0.85)
print("sounds", len(os.listdir(D)))
