# Every sound of the vigil, made from nothing: metal, bells, water, voices and the score. sounds.py OUT
import sys, os, subprocess, numpy as np
from scipy import signal as sg
O = sys.argv[1].rstrip("/") + "/"; SR = 44100; rng = np.random.default_rng(23)
def save(n, x, peak=0.9, q=4, stereo=False):
    x = np.asarray(x, float); x = x / (np.abs(x).max() + 1e-9) * peak
    if not stereo: x = x[:, None]
    if n not in LOOPS: x[:48] *= np.linspace(0, 1, 48)[:, None]; x[-900:] *= np.linspace(1, 0, 900)[:, None]
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", str(x.shape[1]), "-i", "-", "-c:a", "libvorbis", "-q:a", str(q), O + n + ".ogg"], input=x.astype(np.float32).tobytes(), check=True)
LOOPS = {"wind", "sea", "menu", "boss", "boss2", "dawn", "fire_loop"}
T = lambda L: np.arange(int(L * SR)) / SR
def band(x, lo=None, hi=None, o=2):
    if lo: x = sg.sosfilt(sg.butter(o, lo, "hp", fs=SR, output="sos"), x)
    if hi: x = sg.sosfilt(sg.butter(o, hi, "lp", fs=SR, output="sos"), x)
    return x
def white(L): return rng.normal(size=int(L * SR))
def fall(L, half): return 0.5 ** (T(L) / half)
def thump(L, a, b, half, k=28): f = b + (a - b) * np.exp(-T(L) * k); return np.sin(2 * np.pi * np.cumsum(f) / SR) * fall(L, half)
def noise(L, lo, hi, half): return band(white(L), lo, hi) * fall(L, half)
def ring(L, parts, half): t = T(L); return sum(a * np.sin(2 * np.pi * f * t + rng.uniform(0, 6)) * 0.5 ** (t / (half * h)) for f, a, h in parts)
def put(x, y, at, g=1.0):
    a = int(at * SR); n = min(len(y), len(x) - a)
    if n > 0: x[a:a + n] += y[:n] * g
    return x
def room(x, size=1.0, wet=0.3, dark=3800, long=None):
    L = 2.4 * size; ir = band(white(L), 180, dark) * fall(L, 0.30 * size); ir[:int(0.012 * SR)] = 0; ir /= np.sqrt((ir ** 2).sum())
    y = np.pad(x, (0, int((long if long is not None else L * 0.7) * SR))); return y + wet * sg.fftconvolve(y, ir)[:len(y)]
def soft(x, d=2.0): x = x / (np.abs(x).max() + 1e-9); return np.tanh(x * d) / np.tanh(d)
STEEL = [(1, 1, 1), (2.32, .8, .8), (3.87, .7, .6), (5.11, .55, .5), (6.9, .45, .4), (9.3, .3, .3), (12.1, .2, .2)]
def steel(L, f, half, bright=1.0): return ring(L, [(f * m * rng.uniform(.985, 1.015), a * (bright if m > 4 else 1), h) for m, a, h in STEEL if f * m < 17000], half)
def bell(L, f, half):
    P = [(0.5, .55, 1.5), (1, 1, 1), (1.19, .75, .9), (1.5, .4, .7), (2, .8, .8), (2.52, .35, .5), (3.01, .4, .45), (4.1, .3, .35), (5.4, .2, .25), (6.8, .12, .2)]
    t = T(L); return sum(a * (np.sin(2 * np.pi * f * m * t) + .8 * np.sin(2 * np.pi * f * m * 1.0018 * t + 1)) * 0.5 ** (t / (half * h)) for m, a, h in P) + 0.7 * np.pad(noise(0.05, 800, 6000, 0.008), (0, int(L * SR) - int(0.05 * SR)))
def whoosh(L, mid, wide, lo, hi):
    t = T(L); e = np.exp(-((t - mid) / wide) ** 2); n = white(L); a = band(n, lo, hi); b = band(n, lo * 2.2, hi * 1.9); return a * e + b * e ** 3 * 0.8
def voice(L, f0, f1, forms, breath=0.3, rough=0.3, env=None, sub=0.0):          # throat, mouth
    t = T(L); f = np.interp(t / L, [0, .15, .6, 1], [f0 * .9, f0, (f0 + f1) / 2, f1]) * (1 + rough * 0.10 * band(white(L), None, 30) * 14); ph = np.cumsum(f) / SR
    s = 2 * (ph % 1) - 1; s = s * (1 - sub) + sub * (2 * ((ph * .5) % 1) - 1); s = s * (1 + rough * band(white(L), 20, 90) * 6) + breath * white(L); o = 0
    for fr, bw, g in forms: b, a = sg.iirpeak(fr, fr / bw, fs=SR); o = o + g * sg.lfilter(b, a, s)
    e = np.interp(t / L, [0, .08, .5, 1], [0, 1, .7, 0]) if env is None else np.interp(t / L, *env); return band(o * e, 60, 7000)
AH = [(700, 130, 1), (1150, 150, .7), (2600, 250, .35)]; OH = [(420, 100, 1), (800, 120, .7), (2400, 260, .2)]; UH = [(560, 120, 1), (980, 150, .6), (2350, 260, .25)]
# feet, cloth and plate
for i in range(5): save(f"step{i+1}", noise(.22, 300, 2600 + 250 * i, .022) * .7 + thump(.22, 120 + 9 * i, 62, .022) + noise(.22, 2500, 8000, .008) * .3, .6)
for i in range(4):
    x = noise(.42, 500, 3600, .05) * .9; t = T(.42)
    for j in range(7): f = rng.uniform(500, 1700); d = rng.uniform(.01, .2); x = put(x, np.sin(2 * np.pi * f * T(.06) * (1 + T(.06) * 7)) * fall(.06, .012), d, .35)
    save(f"step_wet{i+1}", x + thump(.42, 110, 55, .03) * .6, .6)
for i in range(4):
    x = np.zeros(int(.3 * SR))
    for j in range(4): x = put(x, steel(.16, rng.uniform(900, 2300), .014, 1.4), rng.uniform(0, .10), rng.uniform(.3, 1))
    save(f"clank{i+1}", x, .45)
for i in range(3):
    save(f"swing_small{i+1}", whoosh(.42, .15, .052, 500 + 60 * i, 3000 + 300 * i) + .10 * steel(.42, 2400 + 200 * i, .10), .55); save(f"swing_big{i+1}", whoosh(.65, .24, .10, 170 + 20 * i, 1500 + 150 * i) + .5 * whoosh(.65, .26, .07, 900, 4200), .8)
# blows
def flesh(L=.5): return noise(L, 250, 2600, .035) * 1.0 + thump(L, 190, 58, .05) * 1.3 + noise(L, 2600, 9000, .010) * .7 + put(np.zeros(int(L * SR)), noise(.25, 700, 2200, .03), .035, .6)
for i in range(3):
    save(f"hit{i+1}", room(soft(flesh() + .16 * steel(.5, 1500 + 150 * i, .05), 2.4), .5, .16, long=.2), .92); save(f"hit_armour{i+1}", room(soft(flesh() * .8 + .55 * steel(.5, 760 + 90 * i, .07, 1.2) + noise(.5, 3000, 10000, .008), 2.2), .6, .22, long=.25), .92)
    save(f"block{i+1}", room(soft(steel(.6, 540 + 70 * i, .10, 1.3) + thump(.6, 170, 70, .05) * 1.1 + noise(.6, 1500, 9000, .012) * 1.1, 1.8), .6, .22, long=.3), .85)
save("deep", room(soft(flesh(.9) + .5 * whoosh(.9, .10, .05, 600, 5000) + put(np.zeros(int(.9 * SR)), noise(.5, 200, 1600, .10), .12, .9) + thump(.9, 90, 38, .16), 2.6), .9, .25), .97)
save("hurt", room(soft(flesh() + thump(.5, 120, 45, .09) * .8, 2.8), .5, .15, long=.2), .92)
save("parry", room(steel(1.6, 1180, .34, 1.6) + .9 * steel(1.6, 1770, .22, 1.5) + noise(1.6, 2500, 14000, .02) * 2.0 + thump(1.6, 240, 90, .05) * 1.2, 1.3, .35, 7000), .95)
save("break", room(soft(steel(.8, 330, .09, 1.4) + noise(.8, 200, 5000, .05) * 1.4 + thump(.8, 130, 42, .12) * 1.6, 2), .8, .25), .92)
save("stagger", room(bell(1.6, 196, .28) * .7 + thump(1.6, 110, 40, .14) * 1.4 + noise(1.6, 300, 3000, .06), 1.1, .3), .92)
save("roll", whoosh(.55, .13, .08, 220, 1500) * .8 + put(np.zeros(int(.55 * SR)), noise(.3, 150, 900, .04) + thump(.3, 100, 50, .04), .26, .7) + put(np.zeros(int(.55 * SR)), steel(.2, 1400, .02), .22, .15), .6)
save("slip", whoosh(.4, .12, .05, 1200, 6000), .4)
x = np.zeros(int(1.0 * SR))
for d in (.08, .36, .62): x = put(x, np.sin(2 * np.pi * np.cumsum(260 + 240 * T(.11) / .11) / SR) * np.hanning(len(T(.11))), d, 1); x = put(x, noise(.12, 300, 1500, .03), d, .5)
save("drink", x, .6); save("healed", room(sum(ring(1.6, [(f, 1, 1), (f * 2, .3, .6)], .4) for f in (392, 494, 587)) * np.minimum(1, T(1.6) / .12) + band(white(1.6), 2500, 7000) * np.exp(-((T(1.6) - .25) / .2) ** 2) * .5, 1.2, .5), .6)
save("slam", room(soft(thump(1.4, 110, 28, .22) * 1.8 + noise(1.4, 80, 1800, .08) * 1.6 + noise(1.4, 1500, 7000, .03) * .6, 2.6), 1.4, .35, 2600), .98)
t = T(1.6); save("splash_big", band(white(1.6), 300, 5200) * (np.exp(-((t - .10) / .07) ** 2) + .55 * np.exp(-((t - .38) / .22) ** 2)) + thump(1.6, 95, 38, .12) * 1.2, .9)
save("fire", soft(band(white(1.5), 90, 1500) * np.interp(T(1.5), [0, .06, .3, 1.5], [0, 1, .6, 0]) * (1 + .5 * band(white(1.5), None, 18) * 20) + noise(1.5, 1500, 6000, .10) * .4, 1.8), .9)
save("toll", room(bell(5.5, 98, 1.5) + .5 * thump(5.5, 80, 40, .3), 2.0, .45, 3400, .5), .97); save("toll_low", room(bell(3.2, 65.4, .8) * .8 + thump(3.2, 70, 30, .3), 1.8, .4, 2200, .4), .9)
save("ember", band(white(.8), 300, 3500) * np.interp(T(.8), [0, .25, .8], [0, 1, 0]) + ring(.8, [(740, .5, 1), (1108, .3, 1)], .15) * .5, .55); save("cut_water", whoosh(.8, .16, .09, 900, 7000) + .6 * whoosh(.8, .28, .16, 300, 2400) + .1 * steel(.8, 2093, .2), .8)
save("vanish", room(band(white(1.0), 700, 5000) * np.interp(T(1.0), [0, .5, 1], [0, 1, 0]) ** 2 + ring(1.0, [(1318, .3, 1), (1396, .3, 1)], .3) * .4, 1.4, .6), .6)
# voices
for i in range(3): save(f"grunt{i+1}", voice(.32, 150 - 9 * i, 100, UH, .5, .5), .75); save(f"husk_go{i+1}", room(voice(.62, 105 + 14 * i, 66, UH, .9, 1.2, sub=.5), .8, .2, long=.3), .7)
save("husk_wake", room(voice(1.3, 88, 62, OH, 1.1, 1.3, ([0, .3, .7, 1], [0, .8, 1, 0]), .5), 1.0, .3), .75)
for i in range(2): save(f"sold_go{i+1}", room(voice(.5, 138 - 14 * i, 92, AH, .5, .8, sub=.3), .6, .2, long=.2), .7); save(f"knight_go{i+1}", room(voice(.75, 92 - 8 * i, 58, OH, .5, 1.0, sub=.5), 1.0, .3), .8); save(f"boss_go{i+1}", room(voice(.95, 78 - 7 * i, 48, OH, .6, 1.1, sub=.6), 1.4, .35), .85)
save("sold_wake", room(voice(.7, 118, 128, OH, .5, .7, sub=.3), .8, .25), .7); save("knight_wake", room(voice(1.4, 74, 52, OH, .6, 1.2, sub=.6) + np.pad(steel(.5, 700, .06), (0, int(1.4 * SR) - int(.5 * SR))) * .15, 1.2, .35), .8)
save("boss_bellward", room(voice(2.6, 58, 40, OH, .7, 1.3, ([0, .2, .6, 1], [0, 1, .8, 0]), .7) + .30 * bell(2.6, 98, .9), 2.0, .5), .95)
x = sum(voice(2.6, f, f * .84, AH, .25, .25, ([0, .25, .7, 1], [0, 1, .7, 0])) for f in (392, 415, 523, 311)); save("boss_maren", room(x, 2.4, .8, 6000), .85)
save("boss_king", room(voice(2.6, 66, 44, AH, .8, 1.5, ([0, .15, .6, 1], [0, 1, .8, 0]), .6) + .5 * band(white(2.6), 80, 900) * np.interp(T(2.6), [0, .3, 2.6], [0, 1, 0]), 2.0, .45), .95)
for i in range(2): save(f"fall_foe{i+1}", room(put(voice(1.2, 98 - 12 * i, 44, OH, 1.0, 1.0, sub=.4), thump(.4, 110, 42, .06) + noise(.4, 200, 2400, .05) + .2 * steel(.4, 900, .04), .75, .8), .9, .25), .75)
save("fall_boss", room(voice(3.0, 74, 30, OH, .8, 1.3, ([0, .1, .5, 1], [0, 1, .6, 0]), .7) + .5 * bell(3.0, 73.4, 1.0) + thump(3.0, 60, 25, .5), 2.4, .5), .97)
# things
x = np.zeros(int(2.6 * SR))
for i in range(16): x = put(x, steel(.2, rng.uniform(260, 420), .03) + noise(.2, 200, 2000, .02), .05 + i * .135 + rng.uniform(0, .02), rng.uniform(.5, 1))
save("gate", room(x + band(white(2.6), 80, 500) * .25 * np.interp(T(2.6), [0, .1, 2.2, 2.6], [0, 1, 1, 0]), 1.2, .3), .8)
CH = lambda L, fs, half, a=.03: sum(ring(L, [(f, 1, 1), (f * 2.0, .4, .6), (f * 3.01, .15, .4)], half) for f in fs) * np.minimum(1, T(L) / a)
save("lit", room(soft(band(white(3.2), 100, 1800) * np.interp(T(3.2), [0, .08, .5, 3.2], [0, 1, .25, 0]) * .9 + CH(3.2, (146.8, 220, 293.7, 440, 554.4), .9, .1) * .35 + bell(3.2, 293.7, .9) * .25, 1.3), 2.2, .5), .9)
save("rest", room(CH(2.2, (220, 329.6, 440), .6, .15) + .2 * bell(2.2, 440, .5), 1.8, .5), .6); save("raise", room(CH(2.0, (293.7, 440, 587.3, 740), .5) + .4 * bell(2.0, 587.3, .5), 1.6, .5), .7); save("got", room(bell(1.8, 523.3, .45) + .6 * put(np.zeros(int(1.8 * SR)), bell(1.6, 784, .4), .12), 1.4, .4), .6)
save("got_light", room(band(white(1.6), 1200, 6000) * np.interp(T(1.6), [0, .5, 1.6], [0, 1, 0]) ** 2 * .7 + CH(1.6, (392, 587.3), .5, .3) * .5, 1.5, .6), .65); save("draw", room(whoosh(.5, .12, .07, 1500, 8000) * .7 + steel(.5, 1900, .10, 1.4) * .5, .6, .2, long=.2), .6); save("lock", ring(.08, [(1500, 1, 1), (2300, .5, 1)], .012), .4)
save("dead", room(bell(4.2, 82.4, 1.3) * .8 + CH(4.2, (82.4, 97.9, 123.5), 1.2, .4) * .5 + thump(4.2, 60, 28, .5), 2.4, .5, 2400), .9); save("won", room(CH(5.0, (146.8, 220, 293.7, 370, 440), 1.7, .5) * .6 + bell(5.0, 146.8, 1.6) * .6, 2.6, .6), .92); save("great", room(soft(band(white(5.5), 60, 900) * np.interp(T(5.5), [0, 1.2, 2.2, 5.5], [0, .6, 1, 0]) + CH(5.5, (73.4, 146.8, 220, 293.7, 370, 587.3), 2.2, 1.5) * .7, 1.3), 2.6, .5), .95)
save("pick", ring(.07, [(880, 1, 1), (1320, .4, .8)], .012) + noise(.07, 1500, 6000, .005) * .3, .4); save("yes", room(ring(.3, [(587, 1, 1), (880, .7, 1), (1760, .2, .5)], .05), .6, .2, long=.2), .5); save("no", ring(.25, [(185, 1, 1), (196, .9, 1)], .05), .5)
# air and water, going round without a seam
def loop(x, f): n = int(f * SR); r = np.linspace(0, 1, n); x = x.copy(); x[:n] = x[:n] * np.sqrt(r) + x[-n:] * np.sqrt(1 - r); return x[:-n]
L = 22; t = T(L); g = .55 + .30 * np.sin(2 * np.pi * t / 11) + .15 * np.sin(2 * np.pi * t / 5.5 + 1); w = band(white(L), 70, 420) * g; b, a = sg.iirpeak(620, 7, fs=SR); w += .9 * sg.lfilter(b, a, white(L)) * np.clip(np.sin(2 * np.pi * t / 7.3), 0, 1) ** 2; save("wind", loop(w, 2), .5, 2)
L = 24; t = T(L); s = 0
for ph in (0, 3.1, 5.6): e = (np.sin(2 * np.pi * (t + ph) / 8) * .5 + .5) ** 3; s = s + band(white(L), 120, 900) * e + band(white(L), 900, 5000) * np.roll(e, int(.5 * SR)) ** 2 * .35
save("sea", loop(s, 3), .6, 2)
# ---- the score: bowed strings, a choir, low drums and the bell, in D minor
def note(n): return 440 * 2 ** ((n - 69) / 12)
def strings(L, n, a=.5, r=.8, bright=1500, g=1.0):
    t = T(L); x = 0
    for d in (-.09, -.03, .04, .10): f = note(n + d) * (1 + .0028 * np.sin(2 * np.pi * (4.7 + d) * t + d * 40) * np.minimum(1, t / 1.2)); x = x + 2 * ((np.cumsum(f) / SR + rng.uniform()) % 1) - 1
    x = band(x, note(n) * .7, bright, 2) + .04 * band(white(L), 1500, 5000); return x * np.interp(t, [0, a, max(a, L - r), L], [0, 1, .9, 0]) * g
def choir(L, n, forms=AH, a=.7, r=1.0): t = T(L); return sum(voice(L, note(n + d), note(n + d), forms, .12, .15, ([0, min(.45, a / L), max(.5, 1 - r / L), 1], [0, 1, .9, 0])) for d in (-.08, 0, .09))
def drum(L=1.6, f=62): return soft(thump(L, f * 2.0, f, .22) * 1.4 + noise(L, 60, 700, .05) * .7 + noise(L, 1200, 4000, .012) * .25, 1.8)
def tock(L=.35): return thump(L, 420, 210, .025) + noise(L, 800, 5000, .015) * .6
def pan(x, p): return np.stack([x * np.cos((p + 1) * np.pi / 4), x * np.sin((p + 1) * np.pi / 4)], 1)
def add(M, x, at, g=1.0, p=0.0):
    y = pan(x, p) * g; n = len(M); a = int(at * SR) % n
    while len(y):
        m = min(len(y), n - a); M[a:a + m] += y[:m]; y = y[m:]; a = 0          # what rings past the end comes back at the start
def hall(M, size, wet, dark):
    n = len(M); o = M.copy()
    for c in (0, 1): ir = band(white(3.5 * size), 150, dark) * fall(3.5 * size, .45 * size); ir /= np.sqrt((ir ** 2).sum()); o[:, c] += wet * np.real(np.fft.ifft(np.fft.fft(M[:, c]) * np.fft.fft(np.pad(ir, (0, n - len(ir))))))
    return o
def tune(name, beat, bars, f, size=1.4, wet=.5, dark=3600, peak=.85, drive=1.2): M = np.zeros((int(beat * 4 * bars * SR), 2)); f(M, beat, beat * 4); M = hall(M, size, wet, dark); M = M / np.abs(M).max(); save(name, np.tanh(M * drive), peak, 3, True)
def menu(M, b, B):
    H = [(38, 57, 62, 65), (34, 58, 62, 65), (41, 57, 60, 65), (36, 55, 60, 64), (38, 57, 62, 65), (43, 58, 62, 67), (45, 57, 61, 64), (38, 57, 62, 69)]; tune_ = [(0, 74, 2), (2, 77, 1), (3, 76, 1), (4, 74, 3), (7, 72, 1), (8, 72, 2), (10, 69, 2), (12, 67, 3), (15, 69, 1), (16, 74, 2), (18, 77, 1), (19, 81, 1), (20, 79, 3), (23, 77, 1), (24, 76, 2), (26, 73, 2), (28, 74, 4)]
    for i, h in enumerate(H):
        add(M, strings(B * 1.25, h[0], 1.2, 1.4, 500), i * B, .30); add(M, strings(B * 1.2, h[0] + 12, 1.3, 1.4, 700), i * B, .16, -.4)
        for j, n in enumerate(h[1:]): add(M, choir(B * 1.2, n, OH, 1.2, 1.5), i * B, .55, (j - 1) * .5)
        if i % 2 == 0: add(M, bell(7, note(50), 1.8), i * B, .16, .3)
    for s, n, l in tune_: add(M, strings(l * b * 1.15, n, .25, .5, 2600), s * b, .11, .15)
tune("menu", .82, 8, menu, 1.8, .7)
def fight(M, b, B, hot):
    R = [38, 38, 41, 36, 38, 38, 34, 33]; Q = [(62, 65, 69), (62, 65, 70), (60, 65, 69), (60, 64, 67), (62, 65, 69), (62, 67, 70), (62, 65, 70), (61, 64, 69)]; e = b / 2
    for i in range(8):
        for s in (0, 3, 6) if i % 2 == 0 else (0, 3, 5, 6, 7): add(M, drum(1.6, 58), i * B + s * e, .85 if s == 0 else .55)
        for s in range(16 if hot else 8): add(M, tock(), i * B + s * (e / 2 if hot else e), .10 + .10 * (s % 4 == 0), .5 if s % 2 else -.5)
        for s in range(8): add(M, strings(e * 1.05, R[i] + (12 if s % 4 == 3 else 0), .012, .06, 1300 if not hot else 2000), i * B + s * e, .40, -.15); add(M, strings(e * 1.0, R[i] + 12 + (0, 0, 7, 0, 3, 0, 7, 5)[s], .012, .06, 2200), i * B + s * e, .16 + .05 * hot, .35)
        for j, n in enumerate(Q[i]): add(M, choir(B * 1.1, n + (12 if hot and j == 2 else 0), AH, .15, .6), i * B, .55 + .2 * hot, (j - 1) * .6); add(M, strings(B * 1.1, n, .2, .5, 1900), i * B, .10, (1 - j) * .6)
        if i % 4 == 0: add(M, bell(6, note(38), 1.4), i * B, .45); add(M, noise(2.5, 2500, 9000, .5), i * B, .10)
    top = [(0, 74, 3), (3, 77, 1), (4, 76, 2), (6, 74, 2), (8, 72, 3), (11, 74, 1), (12, 76, 4), (16, 77, 3), (19, 81, 1), (20, 82, 2), (22, 79, 2), (24, 77, 3), (27, 74, 1), (28, 73, 4)]
    for s, n, l in top: add(M, strings(l * b * 1.05, n, .08, .3, 3000), s * b, .15 + .05 * hot, .1); add(M, strings(l * b * 1.05, n - 12, .08, .3, 1600), s * b, .15, -.2)
tune("boss", .50, 8, lambda M, b, B: fight(M, b, B, 0), 1.1, .35, 3400, .88, 1.9); tune("boss2", .43, 8, lambda M, b, B: fight(M, b, B, 1), 1.1, .32, 4200, .9, 2.3)
def dawn(M, b, B):
    H = [(38, 57, 62, 66), (43, 59, 62, 67), (45, 57, 61, 64), (38, 57, 62, 66), (35, 59, 62, 66), (43, 59, 62, 67), (45, 61, 64, 69), (38, 62, 66, 69)]; top = [(0, 78, 3), (3, 76, 1), (4, 74, 4), (8, 76, 3), (11, 78, 1), (12, 81, 4), (16, 83, 3), (19, 81, 1), (20, 79, 2), (22, 78, 2), (24, 76, 4), (28, 74, 4)]
    for i, h in enumerate(H):
        add(M, strings(B * 1.2, h[0], .8, 1.0, 600), i * B, .30)
        for j, n in enumerate(h[1:]): add(M, choir(B * 1.2, n, AH, .8, 1.2), i * B, .6, (j - 1) * .5); add(M, strings(B * 1.2, n, .7, 1.0, 1800), i * B, .09, (1 - j) * .5)
        add(M, bell(6, note(62 if i % 2 == 0 else 57), 1.5), i * B, .12, .3)
    for s, n, l in top: add(M, strings(l * b * 1.15, n, .3, .6, 3200), s * b, .13)
tune("dawn", .72, 8, dawn, 1.9, .7, 4600)
print(len(os.listdir(O)), "sounds", sum(os.path.getsize(O + f) for f in os.listdir(O)) // 1024, "KB")
