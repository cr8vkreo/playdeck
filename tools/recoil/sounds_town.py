# What the town needs to be heard besides the range: a bullet passing, a bullet landing on somebody, on you, and a heart. sounds_town.py OUT
import sys, subprocess, numpy as np
from scipy import signal as sg
O = sys.argv[1].rstrip("/") + "/"; SR = 44100; rng = np.random.default_rng(5)
def save(n, x, peak): x = x / np.abs(x).max() * peak; x[:32] *= np.linspace(0, 1, 32); x[-400:] *= np.linspace(1, 0, 400); subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "5", O + n + ".ogg"], input=x.astype(np.float32).tobytes(), check=True)
def band(x, lo, hi): return sg.sosfilt(sg.butter(2, (lo, hi), "bp", fs=SR, output="sos"), x)
def T(L): return np.arange(int(L * SR)) / SR
def noise(L, lo, hi, half): t = T(L); return band(rng.normal(size=len(t)), lo, hi) * 0.5 ** (t / half)
def thump(L, a, b, half): t = T(L); return np.sin(2 * np.pi * np.cumsum(b + (a - b) * np.exp(-t * 28)) / SR) * 0.5 ** (t / half)
for i in range(3):          # a dry crack, then the air closing behind it
    t = T(0.30); n = rng.normal(size=len(t)); f = 5200 - 700 * i; sweep = np.sin(2 * np.pi * np.cumsum(f * np.exp(-t * 9) + 500) / SR); x = noise(0.30, 2200, 12000, 0.003) * 2.2 + (0.35 * sweep + band(n, 1400, 7000)) * np.exp(-((t - 0.035) / 0.045) ** 2) * 0.5; save(f"whip{i+1}", x, 0.8)
    save(f"flesh{i+1}", thump(0.22, 260 - 20 * i, 80, 0.022) + noise(0.22, 350, 2400 + 300 * i, 0.016) * 0.9, 0.8)
for i in range(2): save(f"hurt{i+1}", thump(0.34, 170 - 25 * i, 48, 0.055) * 1.2 + noise(0.34, 250, 1500, 0.02), 0.9)
t = T(0.55); two = np.zeros(len(t)); a = thump(0.25, 90, 44, 0.05); two[:len(a)] += a; k = int(0.19 * SR); two[k:k + len(a)] += a * 0.7; save("heart", two, 0.9)
