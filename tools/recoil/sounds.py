# The range's sounds. sounds.py GUNS(The Free Firearm Library, unpacked, CC0) CLICKS(CC0 handling sounds) OUT
import sys, subprocess, os, numpy as np
from scipy import signal as sg
G, K, O = [a.rstrip("/") + "/" for a in sys.argv[1:4]]; SR = 44100; rng = np.random.default_rng(11)
def load(f): return np.frombuffer(subprocess.run(["ffmpeg", "-v", "error", "-i", f, "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"], capture_output=True).stdout, np.float32).astype(float)
def save(n, x, peak=0.92, q=5): 
    x = x / (np.abs(x).max() + 1e-9) * peak; x[:32] *= np.linspace(0, 1, 32); x[-400:] *= np.linspace(1, 0, 400)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", str(q), O + n + ".ogg"], input=x.astype(np.float32).tobytes(), check=True)
def band(x, lo=None, hi=None, o=2):
    if lo: x = sg.sosfilt(sg.butter(o, lo, "hp", fs=SR, output="sos"), x)
    if hi: x = sg.sosfilt(sg.butter(o, hi, "lp", fs=SR, output="sos"), x)
    return x
def cut(x, t, L, lead=0.004):
    a = int((t - 0.03) * SR); w = x[max(0, a):a + int(0.12 * SR)]; on = max(0, a) + int(np.argmax(np.abs(w) > 0.25 * np.abs(w).max())); s = max(0, on - int(lead * SR)); y = x[s:s + int(L * SR)].copy(); return np.pad(y, (0, int(L * SR) - len(y)))
def pitch(x, r): return np.interp(np.arange(0, len(x) - 1, r), np.arange(len(x)), x)
def fit(x, n): return np.pad(x, (0, max(0, n - len(x))))[:n]
def fade(x, half): return x * 0.5 ** (np.arange(len(x)) / SR / half)
def thump(L, f0, f1, half): t = np.arange(int(L * SR)) / SR; f = f1 + (f0 - f1) * np.exp(-t * 28); return np.sin(2 * np.pi * np.cumsum(f) / SR) * 0.5 ** (t / half)
def noise(L, lo, hi, half): return fade(band(rng.normal(size=int(L * SR)), lo, hi), half)
def ring(L, parts, half): t = np.arange(int(L * SR)) / SR; return sum(a * np.sin(2 * np.pi * f * t + p) * 0.5 ** (t / (half * h)) for f, a, h, p in parts)
def shot(near, far, L, half, sub, drive, r=1.0, crack=0.5):
    n = int(L * SR); a = fit(pitch(cut(*near, L * 1.3), r), n); b = fit(pitch(cut(*far, L * 1.3), r * 0.97), n); a /= np.abs(a).max(); b /= np.abs(b).max()
    head = np.exp(-np.arange(n) / SR / 0.035); x = band(a, 55) * (1 + 0.8 * head) + 0.42 * band(b, 90, 5200); x += thump(L, sub, sub * 0.42, 0.045) * 0.75; x += band(rng.normal(size=n), 2600, 11000) * np.exp(-np.arange(n) / SR / 0.006) * crack
    x = np.tanh(x * drive) / np.tanh(drive); return fade(band(x, 38), half)
W = {k: load(G + v) for k, v in dict(ar="AR-15/D_32P.wav", ar2="AR-15/D_24P.wav", bl="Savage 10 .300 Blackout/T_27P.wav", bl2="Savage 10 .300 Blackout/T_17P.wav", p1="1911/A_42P.wav", p2="1911/A_34P.wav", b1="Bersa/F_47P.wav", b2="Bersa/F_41P.wav", n1="Nova/O_21P.wav", n2="Nova/O_17P.wav", w1="Model 12/K_22P.wav", m1="Mosin Nagant/M_21P.wav", m2="Mosin Nagant/M_26P.wav", a1="Arisaka/E_25P.wav", c1="Carl Gustav M45/G_31P.wav", c2="Carl Gustav M45/G_20P.wav").items()}
for i, (t, u, r) in enumerate(((0.70, 0.54, 1.0), (5.64, 3.91, 0.985), (0.70, 3.91, 1.03), (5.64, 0.54, 1.015))): save(f"rifle{i+1}", shot((W["ar"], t), (W["ar2"], u), 0.95, 0.16, 135, 2.4, r))
for i, (t, u, r) in enumerate(((0.31, 0.34, 1.10), (3.5, 5.26, 1.12), (6.72, 0.34, 1.08), (3.5, 0.34, 1.14))): save(f"smg{i+1}", shot((W["c1"], t), (W["c2"], u), 0.75, 0.12, 165, 2.0, r, 0.4), 0.85)
for i, (t, u, r) in enumerate(((0.94, 1.54, 1.06), (5.0, 6.65, 1.04), (0.94, 6.65, 1.09))): save(f"pistol{i+1}", shot((W["p1"], t), (W["p2"], u), 0.95, 0.15, 150, 2.1, r))
for i, (t, u, r) in enumerate(((0.43, 0.69, 0.94), (3.46, 3.70, 0.92), (0.43, 3.70, 0.90))): save(f"shotgun{i+1}", shot((W["n1"], t), (W["n2"], u), 1.5, 0.28, 95, 2.8, r, 0.6), 0.97)
for i, (t, u, r) in enumerate(((1.03, 1.13, 0.95), (5.01, 6.10, 0.93), (9.15, 10.74, 0.96))): save(f"sniper{i+1}", shot((W["m1"], t), (W["m2"], u), 2.2, 0.42, 85, 3.2, r, 0.7), 0.98)
# hands on metal: recordings, with a little body underneath
c = {n: load(K + n) for n in ("reload.wav", "assaultriflereload1_0.wav", "gunreload1.wav", "shotguncock_0.wav", "clipload1.wav", "clipload2.wav", "singlebullet1.wav", "equipment_clicks3.wav", "shot/ShotgunSounds/Rack.mp3", "shot/ShotgunSounds/Subsequent Shells.mp3", "shot/ShotgunSounds/First Shell.mp3")}
def hand(n, src, t, L, r=1.0, low=0.35, peak=0.8, half=0.10, hi=None):
    x = cut(c[src], t, L * max(1, r) + 0.02); x = pitch(x, r)[:int(L * SR)]; x = np.tanh(band(x / np.abs(x).max(), 120, hi) * 1.6); x = fade(x, half) + fit(thump(min(L, 0.2), 190, 95, 0.022), len(x)) * low; save(n, x, peak)
hand("mag_out", "reload.wav", 0.10, 0.36, 0.95, 0.25); hand("mag_in", "assaultriflereload1_0.wav", 0.27, 0.34, 0.92, 0.7, 0.92); hand("mag_touch", "clipload2.wav", 0.07, 0.14, 0.9, 0.2, 0.45)
hand("bolt_back", "gunreload1.wav", 0.15, 0.30, 1.0, 0.3, 0.8); hand("bolt_home", "assaultriflereload1_0.wav", 1.04, 0.34, 1.0, 0.7, 0.95); hand("slide_back", "clipload1.wav", 0.08, 0.20, 1.05, 0.2, 0.7); hand("slide_home", "reload.wav", 1.04, 0.36, 1.05, 0.5, 0.9)
hand("pump_back", "shot/ShotgunSounds/Rack.mp3", 0.63, 0.20, 0.95, 0.4, 0.9); hand("pump_home", "shotguncock_0.wav", 0.05, 0.30, 0.95, 0.8, 0.95); hand("shell_in", "shot/ShotgunSounds/Subsequent Shells.mp3", 0.90, 0.26, 1.0, 0.5, 0.85); hand("shell_touch", "shot/ShotgunSounds/Subsequent Shells.mp3", 0.68, 0.16, 1.0, 0.1, 0.5)
hand("bolt_up", "equipment_clicks3.wav", 2.18, 0.20, 0.95, 0.3, 0.8); hand("bolt_down", "equipment_clicks3.wav", 3.28, 0.20, 0.9, 0.5, 0.85); hand("dry", "equipment_clicks3.wav", 5.10, 0.12, 1.2, 0.15, 0.6, 0.04); hand("switch", "equipment_clicks3.wav", 6.40, 0.12, 1.3, 0.1, 0.5, 0.04)
def cloth(L, peaks, lo=500, hi=4200): t = np.arange(int(L * SR)) / SR; e = sum(a * np.exp(-((t - m) / w) ** 2) for m, w, a in peaks); return band(rng.normal(size=len(t)), lo, hi) * e * (0.7 + 0.3 * band(rng.normal(size=len(t)), None, 40) * 12)
save("cloth", cloth(0.34, ((0.07, 0.04, 1), (0.18, 0.05, 0.6))), 0.5); save("draw", cloth(0.42, ((0.08, 0.05, 1), (0.24, 0.05, 0.9))) + 0.5 * fit(cut(c["clipload2.wav"], 0.07, 0.2), int(0.42 * SR)), 0.6); save("grab", cloth(0.12, ((0.03, 0.02, 1),), 300, 2600) + fit(thump(0.1, 160, 80, 0.02), int(0.12 * SR)) * 0.8, 0.6); save("swing", cloth(0.30, ((0.11, 0.055, 1),), 260, 2400), 0.7)
save("slide", cloth(0.75, ((0.10, 0.08, 1), (0.34, 0.20, 0.75)), 180, 3600), 0.7); save("butt", thump(0.3, 220, 60, 0.05) + 0.5 * noise(0.3, 400, 3000, 0.03), 0.95)
for i in range(4): save(f"step{i+1}", thump(0.2, 130 + 14 * i, 60, 0.025) * 0.8 + noise(0.2, 500, 3200 + 300 * i, 0.022) * 0.35, 0.6)
save("land", thump(0.35, 120, 45, 0.06) + noise(0.35, 200, 1800, 0.045) * 0.5, 0.8)
# what the shots hit
P = [(823, 1, 1, 0.3), (1277, .8, .9, 1.1), (2089, .75, .7, 2.0), (2931, .5, .5, .4), (4022, .4, .35, 2.4), (5377, .3, .25, .9)]
for i, k in enumerate((1.0, 0.93, 1.09)): save(f"steel{i+1}", ring(1.0, [(f * k, a, h, p) for f, a, h, p in P], 0.13) + noise(1.0, 1500, 9000, 0.006) * 1.2 + thump(1.0, 300, 140, 0.02) * 0.6, 0.85)
for i in range(3): save(f"wood{i+1}", thump(0.25, 420 + 60 * i, 170, 0.02) + noise(0.25, 700, 5200, 0.018) * 0.55, 0.8); save(f"dirt{i+1}", noise(0.32, 180, 2300 + 300 * i, 0.04) + thump(0.32, 150, 70, 0.03) * 0.6, 0.7)
for i, k in enumerate((1.0, 1.12, 0.9)): save(f"case{i+1}", sum(np.roll(fit(ring(0.12, [(4180 * k, 1, 1, 0), (6630 * k, .7, .8, 1), (9210 * k, .4, .6, 2)], 0.018), int(0.6 * SR)), int(d * SR)) * a for d, a in ((0, 1), (0.13, .55), (0.21, .35), (0.26, .2))), 0.4)
for i, k in enumerate((1.0, 0.92)): save(f"hull{i+1}", sum(np.roll(fit(ring(0.1, [(1180 * k, 1, 1, 0), (2150 * k, .5, .8, 1)], 0.012), int(0.5 * SR)), int(d * SR)) * a for d, a in ((0, 1), (0.12, .5), (0.19, .3))), 0.45)
save("magfall", ring(0.4, [(640, 1, 1, 0), (1490, .8, .8, 1), (2730, .5, .5, 2)], 0.03) + noise(0.4, 300, 4000, 0.02), 0.6)
# what tells you that you hit
save("hit", noise(0.07, 1800, 9000, 0.006) + ring(0.07, [(1750, .7, 1, 0), (2600, .5, .7, 1)], 0.010), 0.8); save("head", ring(0.32, [(2350, 1, 1, 0), (3525, .6, .8, 1), (4700, .3, .6, 2)], 0.05) + noise(0.32, 2500, 9000, 0.005), 0.8); save("down", ring(0.22, [(980, 1, 1, 0), (1470, .7, 1, 1)], 0.04) + thump(0.22, 260, 110, 0.03) * 0.9 + noise(0.22, 1500, 8000, 0.007), 0.9)
save("beep", ring(0.16, [(988, 1, 4, 0), (1976, .25, 3, 0)], 0.05), 0.5); save("go", ring(0.55, [(1480, 1, 3, 0), (2960, .3, 2, 0)], 0.09), 0.7); save("bad", ring(0.4, [(196, 1, 3, 0), (208, .9, 3, 0), (392, .5, 2, 0), (588, .3, 2, 0)], 0.07), 0.7); save("done", np.concatenate([ring(0.13, [(784, 1, 4, 0)], 0.06), ring(0.13, [(988, 1, 4, 0)], 0.06), ring(0.6, [(1319, 1, 3, 0), (2637, .2, 2, 0)], 0.10)]), 0.6)
save("pick", ring(0.05, [(2100, 1, 1, 0)], 0.008) + noise(0.05, 2000, 8000, 0.004) * 0.4, 0.4); save("yes", ring(0.16, [(1250, 1, 1, 0), (1870, .6, 1, 1)], 0.03) + thump(0.16, 200, 90, 0.02) * 0.5, 0.55); save("motor", band(np.sign(np.sin(2 * np.pi * 72 * np.arange(int(0.5 * SR)) / SR)) * 0.4 + rng.normal(size=int(0.5 * SR)) * 0.4, 90, 900) * np.hanning(int(0.5 * SR)), 0.35)
# open air: wind and a far-off place of work
t = np.arange(int(14 * SR)) / SR; w = band(rng.normal(size=len(t)), 70, 520) * (0.65 + 0.35 * np.sin(2 * np.pi * t / 7 + 1)) + 0.25 * band(rng.normal(size=len(t)), 900, 2600) * (0.5 + 0.5 * np.sin(2 * np.pi * t / 3.5)) ** 2; n = int(1.5 * SR); r = np.linspace(0, 1, n); w[:n] = w[:n] * np.sqrt(r) + w[-n:] * np.sqrt(1 - r); w = w[:-n]; x = w / np.abs(w).max() * 0.5
subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "2", O + "wind.ogg"], input=x.astype(np.float32).tobytes(), check=True)
print(len(os.listdir(O)), "sounds", sum(os.path.getsize(O + f) for f in os.listdir(O)) // 1024, "KB")
