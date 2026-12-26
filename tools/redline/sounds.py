# Every sound in the game, worked out from numbers. sounds.py OUT/ [names,to,write]
import sys, subprocess, numpy as np, scipy.signal as sg
O = sys.argv[1].rstrip("/") + "/"; SR = 44100; r = np.random.default_rng(11)
ONLY = sys.argv[2].split(',') if len(sys.argv) > 2 else []
def save(n, x, peak=0.9, q=4, loop=False):
    if ONLY and n not in ONLY: return
    x = np.asarray(x, float); x = x / (np.abs(x).max() + 1e-9) * peak
    if not loop: x[:64] *= np.linspace(0, 1, 64)[:, None] if x.ndim > 1 else np.linspace(0, 1, 64); e = min(1200, len(x) // 4); x[-e:] *= np.linspace(1, 0, e)[:, None] if x.ndim > 1 else np.linspace(1, 0, e)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "2" if x.ndim > 1 else "1", "-i", "-", "-c:a", "libvorbis", "-q:a", str(q), O + n + ".ogg"], input=x.astype(np.float32).tobytes(), check=True)
def T(s): return np.arange(int(s * SR)) / SR
def band(x, lo=None, hi=None, o=2):
    if lo: x = sg.sosfilt(sg.butter(o, lo, "hp", fs=SR, output="sos"), x, axis=0)
    if hi: x = sg.sosfilt(sg.butter(o, hi, "lp", fs=SR, output="sos"), x, axis=0)
    return x
def ns(s): return r.normal(size=int(s * SR))
def around(x, s): n = int(s * SR); f = int(0.25 * SR); y = x[f:f + n].copy(); w = np.linspace(0, 1, f); y[-f:] = y[-f:] * np.sqrt(1 - w) + x[:f] * np.sqrt(w); return y          # ends meet
def res(x, f, q): b, a = sg.iirpeak(f, q, fs=SR); return sg.lfilter(b, a, x)
# ---- engines: a pulse for every firing, uneven like the real thing, through a pipe that rings
def engine(n, rev, cyl, uneven, tones, dirt, hi):
    # rev = turns a second at pitch 1; a whole number of cycles so it loops
    s = 1.6; cyc = rev / 2; m = round(s * cyc); s = m / cyc; L = int(s * SR); x = np.zeros(L); pat = 1 + uneven * r.normal(size=cyl); off = uneven * 0.05 * r.normal(size=cyl)
    for c in range(m):
        for k in range(cyl): p = (c + (k + off[k]) / cyl) / cyc * SR; i = int(p); w = int(SR / rev / cyl * 1.6); t = np.arange(w) / w; q = pat[k] * (1 + 0.10 * r.normal()) * (np.exp(-t * 9) * np.sin(t * 5.5) + 0.35 * np.exp(-t * 26) * r.normal(size=w) * dirt); j = (i + np.arange(w)) % L; np.add.at(x, j, q)
    y = np.tile(x, 3); y = sum(res(y, f, q) * g for f, q, g in tones) + 0.35 * y; y = np.tanh(y / y.std() * 0.75); y = band(y, 45, hi); save(n, y[L:2 * L], 0.8, 5, True)
engine("low", 32, 8, 0.16, [(95, 1.6, 1.3), (190, 2, 0.9), (420, 2, 0.6), (900, 3, 0.3)], 0.8, 3200); engine("high", 78, 8, 0.07, [(210, 1.5, 0.9), (640, 2, 1.0), (1250, 3, 0.8), (2400, 3, 0.45)], 0.9, 7500)
engine("vee", 82, 10, 0.05, [(320, 1.4, 0.8), (820, 2.2, 1.1), (1750, 3, 0.9), (3100, 3, 0.5)], 0.7, 9000)
save("squeal", around(band(res(ns(2.6), 880, 14) * 1.2 + res(ns(2.6), 1240, 18) + res(ns(2.6), 640, 9) * 0.7 + ns(2.6) * 0.03, 350, 4500) * (1 + 0.35 * band(ns(2.6), None, 14) / 0.02 * 0.02), 2.0), 0.7, 4, True)
save("wind", around(band(ns(3.6), 250, 2200, 1) * (1 + 0.5 * np.sin(2 * np.pi * T(3.6) / 1.2)), 3.0), 0.6, 3, True); save("scrape", around(band(ns(2.0), 700, 7000) * (0.5 + np.abs(band(ns(2.0), None, 40)) * 14) + res(ns(2.0), 2300, 20), 1.5), 0.7, 4, True)
t = T(2.0); save("burn", around(band(ns(2.4), 60, 900, 1) * 1.2 + band(ns(2.4), 1800, 6000) * 0.35, 2.0), 0.8, 4, True); save("rain", around(band(ns(3.0), 900, 9000, 1), 2.5), 0.4, 3, True)
t = T(4.0); f = 760 + 480 * (0.5 - 0.5 * np.cos(2 * np.pi * t / 4.0 * 1)) ; ph = np.cumsum(f) / SR; ph = ph * round(ph[-1]) / ph[-1]; w = sg.sawtooth(2 * np.pi * ph, 0.5) + 0.4 * np.sin(4 * np.pi * ph); save("siren", band(np.tanh(w * 1.2), 500, 4200), 0.7, 4, True)
t = T(1.0); f = np.where((t * 7).astype(int) % 2 == 0, 1350, 900); save("yelp", band(sg.sawtooth(2 * np.pi * np.cumsum(f) / SR, 0.5), 600, 4000), 0.6, 4)
# ---- things that happen once
def hit(n, s, low, metal, noise, glass=0.0): t = T(s); x = np.sin(2 * np.pi * (low * t + 18 * (1 - np.exp(-t * 28)) / 28 * 4)) * np.exp(-t * 9) * 1.3 + band(ns(s), 120, 3800, 1) * np.exp(-t * noise) * 1.1; x += sum(np.sin(2 * np.pi * f * t + r.uniform(0, 6)) * np.exp(-t * d) * a for f, d, a in [(r.uniform(260, 2600), r.uniform(7, 24), metal * r.uniform(0.1, 0.4)) for _ in range(16)]); x += glass * sum(np.roll(np.sin(2 * np.pi * r.uniform(2800, 7800) * t) * np.exp(-t * r.uniform(18, 50)), int(r.uniform(0.02, 0.5) * SR)) * r.uniform(0.05, 0.25) for _ in range(40)); save(n, np.tanh(x * 1.3), 0.95, 5)
hit("thump", 0.5, 62, 0.4, 16); hit("knock", 0.35, 90, 0.8, 24); hit("crunch", 1.2, 48, 1.3, 7, 0.8); hit("smash", 1.8, 40, 1.5, 4.5, 1.6); hit("metal", 2.2, 36, 2.4, 3.2, 0.2)
t = T(3.2); x = band(ns(3.2), 30, 700, 1) * np.exp(-t * 1.9) * 2 + np.sin(2 * np.pi * (34 * t + 3 * (1 - np.exp(-t * 14)))) * np.exp(-t * 2.4) * 2 + band(ns(3.2), 900, 6000) * np.exp(-t * 7); save("boom", np.tanh(x * 1.2), 0.97, 5)
t = T(0.55); save("whoosh", band(ns(0.55), 300, 3400, 1) * np.sin(np.pi * t / 0.55) ** 2, 0.7); t = T(0.9); save("light", band(ns(0.9), 80, 2600, 1) * np.exp(-t * 5) + np.sin(2 * np.pi * (70 * t - 20 * t ** 2)) * np.exp(-t * 6) * 1.4, 0.9)
t = T(0.35); save("shift", band(ns(0.35), 200, 2400) * np.exp(-t * 26) + np.sin(2 * np.pi * 85 * t) * np.exp(-t * 30), 0.5); t = T(0.5); save("pop", np.tanh((band(ns(0.5), 70, 1800, 1) * np.exp(-t * 34)) * 6 + np.roll(band(ns(0.5), 70, 1800, 1) * np.exp(-t * 40), 5200) * 4), 0.6)
def tone(fs, s, d, h=(1, 0.35, 0.15)): t = T(s); return sum(np.sin(2 * np.pi * f * (k + 1) * t) * a for f in fs for k, a in enumerate(h)) * np.exp(-t * d) 
save("beep", tone([440], 0.28, 9), 0.6); save("go", tone([880, 1320], 0.8, 5), 0.75); save("pick", tone([1180], 0.07, 50), 0.3); save("yes", np.concatenate([tone([740], 0.06, 20), tone([1110], 0.18, 18)]), 0.4); save("no", tone([300], 0.12, 20), 0.35)
x = np.concatenate([tone([392, 523], 0.10, 6), tone([523, 659], 0.10, 6), tone([784, 1047], 0.5, 6)]); save("gain", x, 0.5); t = T(1.4); x = np.sin(2 * np.pi * (46 * t + 5 * (1 - np.exp(-t * 20)))) * np.exp(-t * 3.4) * 1.6 + band(ns(1.4), 1500, 9000) * np.exp(-t * 6) * 0.35 + tone([196, 233, 294], 1.4, 3, (1, 0.6, 0.4, 0.25)) * 0.22; save("felled", np.tanh(x * 1.2), 0.9)
t = T(1.6); save("warn", sum(np.where((t * 6).astype(int) % 2 == 0, 1, 0) * np.sin(2 * np.pi * f * t) * a for f, a in ((620, 1), (1240, 0.4), (930, 0.4))) * np.exp(-t * 1.4), 0.5); t = T(0.5); save("radio", band(ns(0.5), 900, 3000) * (np.exp(-t * 30) + (t > 0.36) * np.exp(-(t - 0.36) * 40)) + 0.25 * np.sin(2 * np.pi * 1650 * t) * (t > 0.1) * (t < 0.18), 0.5)
# ---- music: slow heavy drums under quick hats, a bass that slides, and a synth line
def song(n, bpm, roots, scale, lead, seed, bars=16, dark=1.0):
    q = np.random.default_rng(seed); beat = 60 / bpm; L = int(bars * 4 * beat * SR); out = np.zeros((L, 2)); at = lambda b: int(b * beat * SR)
    def put(x, b, g=1.0, pan=0.0): i = at(b) % L; m = len(x); j = (i + np.arange(m)) % L; out[j, 0] += x * g * (1 - max(0, pan)); out[j, 1] += x * g * (1 + min(0, pan))
    note = lambda k: 55 * 2 ** ((k) / 12)
    t = T(0.42); kick = np.tanh((np.sin(2 * np.pi * (46 * t + 11 * (1 - np.exp(-t * 34)))) * np.exp(-t * 8) + band(q.normal(size=len(t)), 2000) * np.exp(-t * 200) * 0.3) * 1.8); t = T(0.32); snare = band(q.normal(size=len(t)), 900, 9000) * np.exp(-t * 15) * 0.7 + np.sin(2 * np.pi * (190 * t)) * np.exp(-t * 24) * 0.7; clap = sum(np.roll(band(q.normal(size=len(t)), 1100, 6500) * np.exp(-t * 26), int(k * 0.011 * SR)) for k in range(3)) * 0.35; t = T(0.06); hat = band(q.normal(size=len(t)), 7500) * np.exp(-t * 90) * 0.5; t = T(0.3); ohat = band(q.normal(size=len(t)), 7000) * np.exp(-t * 14) * 0.35
    for b in range(bars):
        fill = b % 8 == 7; part = b // 8
        for p in ([0, 1.5, 2.75] if b % 2 == 0 else [0, 0.75, 2.5]): put(kick, b * 4 + p, 0.95)
        put(snare + clap, b * 4 + 2 * 0 + 1, 0.0); put(np.pad(snare, (0, 0)) , b * 4 + 2, 0.75); put(clap, b * 4 + 2, 1.0)
        for k in range(16): roll = (k in (6, 14) and q.random() < 0.6); [put(hat, b * 4 + k / 4 + j / 12 / 1.0 * 0.5, (0.34 if k % 2 else 0.6) * (0.7 if j else 1), 0.25) for j in range(3 if roll else 1)] if k % 2 == 0 or part == 1 or q.random() < 0.35 else None
        put(ohat, b * 4 + 3.5, 0.5, -0.3)
        if fill: [put(snare, b * 4 + 3 + j / 6, 0.25 + j * 0.08) for j in range(6)]
        root = roots[b % len(roots)]
        for p, d, sh in ([(0, 1.4, 0), (1.5, 1.1, 0), (2.75, 1.2, 12 if b % 4 == 3 else 0)] if b % 2 == 0 else [(0, 0.7, 0), (0.75, 1.6, 0), (2.5, 1.4, -2 if b % 4 == 1 else 3)]):
            t = T(d * beat); f0 = note(root + sh) / 1.0; f = f0 * (1 + 0.5 * np.exp(-t * 40)); ph = 2 * np.pi * np.cumsum(f) / SR; x = np.tanh(np.sin(ph) * 2.2) * 0.8 + 0.12 * band(sg.sawtooth(ph * 2), 100, 700); e = np.minimum(1, t * 300) * np.minimum(1, (t[-1] - t) * 60 + 0.001); put(x * e, b * 4 + p, 0.62)
        # pad
        t = T(4 * beat); ch = [root + 12 + scale[i] for i in (0, 2, 4)]; x = sum(sg.sawtooth(2 * np.pi * note(c + 12) * (1 + d) * t + q.uniform(0, 6)) for c in ch for d in (-0.004, 0.004)); x = band(x, 180, 900 + 900 * part * (1 / dark)) * (0.55 + 0.45 * np.abs(np.sin(np.pi * t / beat)) ** 0.7); put(x * np.minimum(1, t * 6) * np.minimum(1, (t[-1] - t) * 12), b * 4, 0.045, 0.0)
        # line
        for k, st in enumerate(lead):
            if st is None or (part == 0 and b % 4 < 2 and k % 4 == 3): continue
            t = T(0.22 * beat * 2); f = note(root % 12 + 24 + scale[st % 7] + 12 * (st // 7)); x = sg.square(2 * np.pi * f * t, 0.3) * 0.5 + sg.sawtooth(2 * np.pi * f * 1.005 * t) * 0.5; x = band(x, 300, 2600 + 1800 * np.sin(b / bars * 2 * np.pi)) * np.exp(-t * 9); [put(x, b * 4 + k / 4 + e * 0.75, 0.13 * 0.45 ** e, (0.5 if (k + e) % 2 else -0.5)) for e in range(3)]
    side = np.ones(L); 
    for b in range(bars):
        for p in ([0, 1.5, 2.75] if b % 2 == 0 else [0, 0.75, 2.5]): i = at(b * 4 + p); m = int(0.16 * SR); side[i:i + m] = np.minimum(side[i:i + m], 0.62 + 0.38 * np.linspace(0, 1, m)[:len(side[i:i + m])])
    save(n, np.tanh(out * side[:, None] * 1.1), 0.88, 4, True)
m = [0, 2, 3, 5, 7, 8, 10]
song("song_race", 146, [0, 0, 8, 8, 5, 5, 3, 7], m, [0, None, 4, 2, None, 7, 4, None, 6, None, 4, 2, 9, None, 7, 4], 3); song("song_chase", 156, [-2, -2, -2, 1, -2, -2, 6, 5], m, [0, 0, None, 0, 1, None, 0, None, 0, 0, None, 5, 4, None, 1, None], 5, 16, 0.7); song("song_menu", 92, [3, 3, -1, -1, 0, 0, 1, 1], m, [0, None, None, 4, None, None, 7, None, None, 6, None, None, 4, None, 2, None], 8, 8, 2.0)

# ---- crashes in layers, and what moves beside the road
r = np.random.default_rng(23)
def drops(s, n, lo, hi, d0, d1, a, late): t = T(s); x = np.zeros(len(t)); [np.add.at(x, slice(i, None), np.sin(2 * np.pi * r.uniform(lo, hi) * t[:len(t) - i]) * np.exp(-t[:len(t) - i] * r.uniform(d0, d1)) * r.uniform(*a)) for i in (int(min(s * 0.9, r.exponential(late)) * SR) for _ in range(n))]; return x
def slam(s, at): t = T(s); x = np.zeros(len(t)); [np.add.at(x, slice(i, None), (np.sin(2 * np.pi * (f * t[:len(t) - i] + 0.9 * (1 - np.exp(-t[:len(t) - i] * 40)))) * np.exp(-t[:len(t) - i] * 13) * 1.5 + band(r.normal(size=len(t) - i), 90, 2600, 1) * np.exp(-t[:len(t) - i] * 26)) * g) for i, f, g in ((int(a * SR), f, g) for a, f, g in at)]; return x
t = T(1.7); save("glass", band(r.normal(size=len(t)), 2500) * np.exp(-t * 30) * 0.8 + drops(1.7, 130, 2600, 9500, 14, 60, (0.05, 0.3), 0.28), 0.8, 5)
s = 1.5; t = T(s); buckle = sum(sg.sosfilt(sg.butter(2, [f * 0.94, f * 1.06], "bp", fs=SR, output="sos"), r.normal(size=len(t))) * np.exp(-((t - a) / w) ** 2) * 5 for f, a, w in [(r.uniform(180, 1500), r.uniform(0.02, 0.6), r.uniform(0.03, 0.12)) for _ in range(26)]); save("crush", np.tanh((slam(s, [(0, 44, 1.6), (0.07, 61, 0.7), (0.19, 53, 0.5)]) + buckle * 0.55 + band(r.normal(size=len(t)), 300, 5000) * np.exp(-t * 9) * 0.7) * 1.5), 0.97, 5)
s = 0.9; t = T(s); save("roll", np.tanh((slam(s, [(0, 52, 1.3), (0.05, 88, 0.4)]) + drops(s, 14, 240, 1700, 9, 26, (0.05, 0.25), 0.05) + band(r.normal(size=len(t)), 1200, 6000) * np.exp(-((t - 0.16) / 0.12) ** 2) * 0.35) * 1.3), 0.93, 5)
s = 3.4; t = T(s); env = np.minimum(1, t * 2) * np.exp(-np.maximum(0, t - 1.6) * 1.8); save("rumble", np.tanh((band(r.normal(size=len(t)), 28, 190, 2) * 3.2 * env + slam(s, [(a, r.uniform(40, 75), r.uniform(0.2, 0.7)) for a in np.sort(r.uniform(0.3, 2.6, 11))]) * 0.8 + band(r.normal(size=len(t)), 700, 3800) * env * np.abs(band(r.normal(size=len(t)), None, 9)) * 30 * 0.25) * 1.1), 0.9)
save("rock", np.tanh(slam(0.9, [(0, 38, 1.8), (0.09, 70, 0.4)]) * 1.4), 0.95)
t = T(2.6); e = np.minimum(1, t * 9) * np.minimum(1, (2.6 - t) * 5); save("horn", band(np.tanh(sum(sg.sawtooth(2 * np.pi * f * (1 - 0.012 * np.exp(-t * 6)) * t) for f in (277, 311, 370, 415, 494)) * 0.5) * e, 200, 3600), 0.8); t = T(1.6); save("bell", sum(np.roll(tone([1568, 2093, 3951], 1.6, 9, (1, 0.5)), int(k * 0.21 * SR)) * (T(1.6) >= k * 0.21) for k in range(5)), 0.55)
t = T(2.2); f = 210 + 60 * np.sin(2 * np.pi * 0.7 * t) + band(r.normal(size=len(t)), None, 6) * 900; save("creak", band(sg.sawtooth(2 * np.pi * np.cumsum(f) / SR) * np.maximum(0, np.sin(2 * np.pi * 1.4 * t)) ** 2, 300, 3200) + res(r.normal(size=len(t)), 610, 30) * 0.12, 0.5)
t = T(1.9); save("splash", band(r.normal(size=len(t)), 250, 6500, 1) * np.minimum(1, t * 30) * np.exp(-t * 3.0) + band(r.normal(size=len(t)), 60, 400) * np.exp(-t * 7) * 1.4, 0.85); t = T(3.0); save("gust", band(r.normal(size=len(t)), 160, 1300, 1) * np.sin(np.pi * t / 3.0) ** 2 * (1 + 0.6 * np.sin(2 * np.pi * 2.3 * t)), 0.75)
x = np.concatenate([tone([523, 784], 0.11, 7), tone([659, 988], 0.11, 7), tone([784, 1175], 0.11, 7), tone([1047, 1568], 0.7, 5)]); save("gate", x, 0.55)
# an aeroplane with one good engine and one that coughs, coming over and going away; and tyres that let go once
t = T(7.0); x = (t - 2.7) * 75.0; q = np.sqrt(x * x + 18.0 ** 2); rate = 1.0 / (1.0 + 75.0 * x / q / 340.0); ph = np.cumsum(rate) / SR; prop = lambda f, k: np.tanh(sum(np.sin(2 * np.pi * f * n * ph + n * k) / n ** 0.7 for n in range(1, 12)) * 0.8); cough = (np.sin(2 * np.pi * 3.1 * t) + np.sin(2 * np.pi * 4.7 * t) > -0.2) * 1.0; cough = np.convolve(cough, np.ones(900) / 900, "same"); save("prop", band((prop(78, 0.4) + prop(71, 1.9) * cough + band(ns(7.0), 300, 3000, 1) * 0.8) * (22.0 / q) ** 0.9, 50, 4200), 0.95, 4)
t = T(1.7); x = ns(1.7); f = 1.0 - 0.10 * t; save("skid", band(res(x, 860, 15) * 1.2 + res(x, 1190, 18) + res(x, 640, 9) * 0.7, 350, 4500) * np.minimum(1, t * 25) * np.exp(-np.maximum(0, t - 0.8) * 4.0), 0.75, 4)
# points: a short pluck that is played higher and higher, and the run of notes when the pot goes into the score
t = T(0.42); save("link", (np.sin(2 * np.pi * 523.25 * t + 2.2 * np.exp(-t * 30) * np.sin(2 * np.pi * 1569.8 * t)) + 0.35 * np.sin(2 * np.pi * 1046.5 * t) * np.exp(-t * 14) + 0.12 * np.sin(2 * np.pi * 2637 * t) * np.exp(-t * 26)) * np.exp(-t * 11) + band(ns(0.42), 3000, 9000) * np.exp(-t * 160) * 0.5, 0.6)
t = T(1.15); x = np.zeros(len(t))
for i, f in enumerate((523.25, 659.26, 783.99, 1046.5, 1318.5, 1568.0)): a = int(i * 0.052 * SR); u = t[:len(t) - a]; x[a:] += (np.sin(2 * np.pi * f * u + 1.6 * np.exp(-u * 22) * np.sin(2 * np.pi * 3 * f * u)) + 0.3 * np.sin(2 * np.pi * 2 * f * u + 0.7)) * np.exp(-u * (9 - i)) * (0.55 + 0.09 * i)
a = int(0.30 * SR); u = t[:len(t) - a]; x[a:] += np.sin(2 * np.pi * (58 * u + 3.0 * (1 - np.exp(-u * 26)))) * np.exp(-u * 9) * 1.5 + band(ns(len(u) / SR + 0.01)[:len(u)], 5000, 12000) * np.exp(-u * 7) * 0.16; save("bank", np.tanh(x * 0.8), 0.8)
