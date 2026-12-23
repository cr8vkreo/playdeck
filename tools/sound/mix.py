"""Mixes the punches, falls, steps and grunts of Ringside II.

    python tools/sound/mix.py SOURCES OUT

SOURCES holds the unpacked public domain (CC0) recordings listed in
games/ringside/sfx/LICENSE-SOUNDS.txt. Every hit is three or four of them laid
on top of each other at the same instant, a low sweep underneath, and the
sound of a hall behind it, so the game plays one full sound and not a pile of
thin ones. Needs numpy, scipy and ffmpeg.
"""
import glob, os, subprocess, sys
import numpy as np
from scipy.signal import butter, sosfilt, fftconvolve

R = 44100
src, out = sys.argv[1], sys.argv[2]
rng = np.random.default_rng(364)


def load(pattern):
    f = sorted(glob.glob(os.path.join(src, pattern)))[0]
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", f, "-ac", "1", "-ar", str(R), "-f", "f32le", "-"], capture_output=True).stdout
    return np.frombuffer(raw, np.float32).astype(float)


def cut(x, below=None, above=None):
    if above: x = sosfilt(butter(2, above, "highpass", fs=R, output="sos"), x)
    if below: x = sosfilt(butter(3, below, "lowpass", fs=R, output="sos"), x)
    return x


def onset(x):
    e = np.abs(x)
    at = int(np.argmax(e > 0.35 * e.max()))
    return x[max(0, at - 60):]


def bend(x, pitch):
    n = int(len(x) / pitch)
    return np.interp(np.linspace(0, len(x) - 1, n), np.arange(len(x)), x)


def clip(pattern, gain=1.0, pitch=1.0, below=None, above=None, fall=None, late=0.0):
    x = cut(bend(onset(load(pattern)), pitch), below, above)
    x = x / max(1e-6, np.abs(x).max())
    if fall: x = x * np.exp(-np.arange(len(x)) / R / fall)
    return np.concatenate([np.zeros(int(late * R)), x]) * gain


def low(high, deep, fall, gain, late=0.0):
    t = np.arange(int(R * fall * 6)) / R
    f = deep + (high - deep) * np.exp(-t * 28)
    x = np.sin(2 * np.pi * np.cumsum(f) / R) * np.exp(-t / fall) * np.minimum(1, t * 700)
    return np.concatenate([np.zeros(int(late * R)), x]) * gain


def noise(seconds):
    return rng.normal(0, 1, int(R * seconds))


def hall(seconds, dark):
    t = np.arange(int(R * seconds)) / R
    ir = cut(rng.normal(0, 1, len(t)) * np.exp(-t / (seconds * 0.24)), dark, 180)
    for at, gain in [(0.011, 5), (0.019, 4), (0.031, 3), (0.047, 2.4)]:
        ir[int(at * R)] += gain * 3
    return ir / np.sqrt((ir ** 2).sum())


SMALL, BIG = hall(0.35, 3800), hall(1.1, 2900)


def mix(layers, room=0.1, drive=1.4, big=False, seconds=None):
    n = max(len(x) for x in layers)
    x = sum(np.pad(l, (0, n - len(l))) for l in layers)
    x = x / np.abs(x).max()
    x = np.tanh(x * drive) / np.tanh(drive)
    wet = fftconvolve(x, BIG if big else SMALL)
    x = np.pad(x, (0, len(wet) - len(x))) + wet / max(1e-6, np.abs(wet).max()) * room
    if seconds: x = x[:int(seconds * R)]
    loud = np.where(np.abs(x) > 0.004 * np.abs(x).max())[0]
    x = x[:loud[-1] + 1]
    k = min(len(x), int(0.03 * R))
    x[-k:] *= np.linspace(1, 0, k)
    return x


def save(name, x, level=None, peak=0.93):
    """The same loudness for every take of a sound, never above the peak."""
    n = int(0.05 * R)
    loudest = max(np.sqrt(np.mean(x[i:i + n] ** 2)) for i in range(0, max(1, len(x) - n), n // 4))
    if level: x = x * min(level / loudest, peak / np.abs(x).max())
    else: x = x * peak / np.abs(x).max()
    path = os.path.join(out, name + ".ogg")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    p = subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(R), "-ac", "1", "-i", "-", "-map_metadata", "-1", "-c:a", "libvorbis", "-q:a", "3", path], stdin=subprocess.PIPE)
    p.communicate(x.astype(np.float32).tobytes())


T = "x_wet_towel_on/wet_towel_on_body/*-%02d.flac"     # bare skin, wet
F = "x_wet_towel_on/wet_towel_on_floor/*-%02d.flac"    # a weight on a hard floor
H = "x_independent_/hits/hit%02d.*"                     # knocks
S = "x_rpg/*/footstep%02d.ogg"

# ---- Punches ---------------------------------------------------------------
for i, (t, h) in enumerate([(8, 10), (15, 12), (17, 14), (18, 17), (23, 18), (20, 11)]):
    save("jab%d" % (i + 1), mix([clip(T % t, 0.62, 0.95, 7800, 700, 0.045), clip(H % h, 0.9, 0.86, 5200, 150, 0.075), clip(F % (3 + i), 0.55, 1.1, 1500, 90, 0.06), low(150, 82, 0.045, 0.6)], 0.09, 1.5, seconds=0.42), 0.36)
for i, (t, h, g) in enumerate([(2, 1, 28), (3, 3, 29), (9, 6, 27), (10, 13, 26), (7, 16, 29), (13, 4, 28)]):
    save("cross%d" % (i + 1), mix([clip(T % t, 0.6, 0.86, 6800, 500, 0.06), clip(H % h, 0.85, 0.82, 4800, 120, 0.1), clip(H % g, 0.6, 0.85, 2200, 60, 0.12), low(140, 62, 0.075, 0.85)], 0.12, 1.8, seconds=0.55), 0.42)
for i, (t, h, g) in enumerate([(4, 19, 5), (5, 20, 1), (6, 21, 4), (25, 24, 9), (26, 22, 16), (34, 36, 3)]):
    save("heavy%d" % (i + 1), mix([clip(T % t, 0.62, 0.74, 5600, 300, 0.08), clip(H % h, 0.95, 0.8, 3200, 45, 0.17), clip(H % g, 0.5, 0.72, 4200, 200, 0.1), clip(F % (i + 1), 0.5, 0.8, 1300, 70, 0.12), low(135, 46, 0.13, 1.05)], 0.17, 2.3, True, 0.95), 0.5)
for i, (f, h) in enumerate([(3, 34), (5, 7), (7, 33), (8, 8), (9, 22), (10, 27)]):
    save("body%d" % (i + 1), mix([clip(F % f, 0.8, 0.8, 1900, 60, 0.1), clip(H % h, 0.95, 0.74, 1250, 45, 0.15), clip(T % (12 + i), 0.24, 0.62, 2600, 300, 0.05), low(120, 54, 0.1, 0.95)], 0.08, 2.0, seconds=0.5), 0.46)
for i, (h, t) in enumerate([(25, 1), (29, 14), (26, 28), (32, 30), (37, 33), (31, 31)]):
    save("guard%d" % (i + 1), mix([clip(H % h, 0.9, 0.95, 2600, 130, 0.06), clip(T % t, 0.34, 0.7, 3400, 500, 0.04), clip("x_rpg/*/%s.ogg" % ["handleSmallLeather", "dropLeather", "handleSmallLeather2"][i % 3], 0.22, 1.0, 4000, 300, 0.09), low(170, 105, 0.03, 0.4)], 0.06, 1.3, seconds=0.32), 0.34)
for i, t in enumerate([19, 21, 24, 32]):
    save("light%d" % (i + 1), mix([clip(T % t, 0.6, 1.0, 5200, 900, 0.03), clip(H % (10 + i), 0.35, 1.05, 2800, 250, 0.035)], 0.05, 1.1, seconds=0.24), 0.2)
for i, (t, h, g) in enumerate([(4, 35, 19), (5, 2, 21), (11, 35, 20)]):
    save("ko%d" % (i + 1), mix([clip(T % t, 0.75, 0.62, 5200, 220, 0.12), clip(H % h, 0.9, 0.7, 2600, 35, 0.3), clip(H % g, 0.9, 0.66, 3600, 40, 0.22), clip(F % (4 + i), 0.5, 0.6, 1600, 60, 0.16, 0.012), low(130, 34, 0.32, 1.25)], 0.34, 2.8, True, 1.9), 0.56)

# ---- The floor -------------------------------------------------------------
def boards(gain, late=0.0):
    x = noise(0.6)
    x = cut(x, 170, 70) * np.exp(-np.arange(len(x)) / R / 0.09)
    return np.concatenate([np.zeros(int(late * R)), x / np.abs(x).max()]) * gain


for i in range(4):
    save("drop%d" % (i + 1), mix([clip(F % (2 + i * 2), 0.85, 0.62, 1500, 45, 0.16), clip(H % [35, 2, 7, 8][i], 0.7, 0.66, 900, 35, 0.2), boards(0.8), low(95, 40, 0.2, 1.0),
        clip(F % (1 + i * 2), 0.42, 0.9, 1900, 80, 0.09, 0.10 + 0.03 * i), clip(H % [15, 28, 27, 34][i], 0.3, 0.9, 1200, 60, 0.08, 0.21 + 0.02 * i), clip("x_rpg/*/cloth%d.ogg" % (i + 1), 0.16, 0.9, 5000, 500, 0.3)], 0.22, 1.9, True, 1.5), 0.42)
for i in range(8):
    save("step%d" % (i + 1), mix([clip(S % i, 0.7, 0.92, 2600, 110, 0.05), boards(0.55) * 1.0, low(120, 78, 0.028, 0.5)], 0.06, 1.1, seconds=0.26), 0.2)
for i in range(4):
    # A rubber sole turning on canvas: a rasp that slides in pitch.
    n = int(R * (0.075 + 0.02 * i)); t = np.arange(n) / R
    f = 1050 + 190 * i + (520 - 260 * (i % 2)) * t / t[-1] + 60 * np.sin(2 * np.pi * 47 * t)
    x = np.sign(np.sin(2 * np.pi * np.cumsum(f) / R)) * 0.5 + 0.5 * rng.normal(0, 1, n)
    x = cut(x, 4200, 900) * np.sin(np.pi * t / t[-1]) ** 0.7
    save("squeak%d" % (i + 1), mix([x / np.abs(x).max()], 0.08, 1.0, seconds=0.3), 0.1)

# ---- Arms ------------------------------------------------------------------
for i in range(5):
    # Cloth and air: noise through a band that rises and falls with the arm.
    s = [0.17, 0.19, 0.21, 0.26, 0.3][i]; n = int(R * s); t = np.linspace(0, 1, n)
    x = np.zeros(n); raw = noise(s)
    for lo, hi, at in [(250, 700, 0.35), (500, 1300, 0.55), (900, 2300, 0.68)]:
        x += cut(raw, hi * (1 - 0.12 * i), lo) * np.exp(-((t - at) / 0.2) ** 2) * [1.4, 1.0, 0.6][[250, 500, 900].index(lo)]
    x += 0.5 * np.pad(clip("x_rpg/*/cloth%d.ogg" % (i % 4 + 1), 1, 1.2, 4200, 600), (0, n))[:n] * np.sin(np.pi * t)
    save("swing%d" % (i + 1), mix([x / np.abs(x).max()], 0.03, 1.0), 0.2)

# ---- Breath and voices -----------------------------------------------------
for i in range(6):
    # The sharp breath out with every punch: tss, hsh, fff.
    s = 0.13 + 0.015 * i; n = int(R * s); t = np.arange(n) / R; raw = noise(s)
    top = [(4200, 7600), (2300, 5200), (3300, 6400)][i % 3]
    x = cut(raw, top[1], top[0]) + 0.45 * cut(raw, 2100, 900) + 0.3 * cut(raw, 700, 300)
    x = x * np.minimum(1, t / 0.012) * np.exp(-np.maximum(0, t - 0.035) / 0.034)
    save("breath%d" % (i + 1), mix([x / np.abs(x).max()], 0.05, 1.2, seconds=0.3), 0.13)


def throat(name, f, a, b, longest, level, below=5200):
    x = load(f)[int(a * R):int(b * R)][:int(longest * R)]
    x = cut(x, below, 110)
    n = len(x); k = min(n // 2, int(0.09 * R))
    x[:220] *= np.linspace(0, 1, 220); x[-k:] *= np.linspace(1, 0, k) ** 1.5
    save("voice/" + name, mix([x / np.abs(x).max()], 0.10, 1.2), level)


Y = "x_yell/*/%s.wav"
WHO = {
    "a": ([("1yell1", .30, .62), ("1yell9", .24, .45), ("1yell15", .26, .59), ("1yell2", .14, .58), ("1yell16", .53, .85)], [("1yell6", .48, 1.0), ("1yell7", .51, .92), ("1yell12", .29, .82), ("1yell14", .06, .53)], [("1yell3", .75, 1.42), ("1yell11", .72, 1.29)]),
    "b": ([("2yell1", .40, .78), ("2yell7", .59, 1.0), ("2yell10", .07, .5), ("2yell2", .36, .75), ("2yell9", .28, .66)], [("2yell10", .07, .66), ("2yell9", .28, .94), ("2yell11", .31, 1.01), ("2yell7", .59, 1.16)], [("2yell8", .15, 1.24), ("2yell5", .30, 1.53)]),
    "c": ([("3grunt1", .52, .85), ("3grunt4", .25, .5), ("3grunt5", .13, .5), ("3yell3", .24, .54), ("3yell4", .21, .62)], [("3grunt3", .0, .5), ("3grunt2", .28, 1.0), ("3yell5", .54, 1.2), ("3yell12", .08, .8)], [("3yell8", .17, 1.0), ("3yell2", .24, 1.5)]),
    "d": ([("yell7", .18, .6), ("yell12", .21, .69), ("yell13", .31, .78), ("yell3", .42, .85), ("yell8", .37, .8)], [("yell3", .42, 1.14), ("yell8", .37, 1.11), ("yell6", .32, 1.0), ("yell7", .18, .77)], [("yell4", .46, 1.5), ("yell1", 1.47, 2.62)]),
}
for who, (effort, hurt, down) in WHO.items():
    for i, (f, a, b) in enumerate(effort): throat("%s_e%d" % (who, i + 1), Y % f, a, b, 0.34, 0.22, 4200)
    for i, (f, a, b) in enumerate(hurt): throat("%s_h%d" % (who, i + 1), Y % f, a, b, 0.42, 0.24)
    for i, (f, a, b) in enumerate(down): throat("%s_d%d" % (who, i + 1), Y % f, a, b, 1.3, 0.3)
P = "death_pain_grunts.wav"
for i, (a, b) in enumerate([(6.93, 7.33), (29.85, 30.26), (8.35, 9.06)]): throat("p_h%d" % (i + 1), P, a, b, 0.42, 0.24)
for i, (a, b) in enumerate([(.49, 1.78), (31.52, 32.46), (35.96, 37.2)]): throat("p_d%d" % (i + 1), P, a, b, 1.3, 0.3)
W = "female_hurt_grunts_groans_1.ogg"
for i, (a, b) in enumerate([(3.70, 4.08), (2.09, 2.5), (.44, .82), (7.33, 7.7), (11.68, 12.05)]): throat("f_e%d" % (i + 1), W, a, b, 0.34, 0.22, 5600)
for i, (a, b) in enumerate([(.44, 1.08), (2.09, 2.66), (7.33, 8.05), (3.70, 4.08)]): throat("f_h%d" % (i + 1), W, a, b, 0.42, 0.24, 6200)
for i, (a, b) in enumerate([(9.38, 10.25), (4.96, 6.05)]): throat("f_d%d" % (i + 1), W, a, b, 1.1, 0.3, 6200)

# The robot: servos and a dented chest.
for i in range(5):
    s = 0.24 + 0.03 * i; t = np.arange(int(R * s)) / R
    f = 130 + 90 * i + 420 * (t / s) ** 1.5
    x = np.sign(np.sin(2 * np.pi * np.cumsum(f) / R)) * 0.35 + 0.5 * np.sin(2 * np.pi * np.cumsum(f * 2.01) / R)
    save("voice/r_e%d" % (i + 1), mix([cut(x, 2600, 200) * np.sin(np.pi * t / s) ** 0.6], 0.08, 1.3), 0.16)
for i in range(4):
    s = 0.36; t = np.arange(int(R * s)) / R
    f = 520 - 60 * i - 300 * t / s
    x = np.sin(2 * np.pi * np.cumsum(f) / R + 3 * np.sin(2 * np.pi * (61 + 9 * i) * t)) * np.exp(-t / 0.12)
    save("voice/r_h%d" % (i + 1), mix([x, clip("x_sfx100/*metal_hit_%02d.ogg" % (i % 2 + 1), 0.7, 0.8 + 0.08 * i, 4200, 200, 0.12)], 0.1, 1.5), 0.24)
for i in range(2):
    s = 1.2; t = np.arange(int(R * s)) / R
    f = 420 * np.exp(-t * (1.6 + i)) + 40
    x = np.sin(2 * np.pi * np.cumsum(f) / R + 2 * np.sin(2 * np.pi * 47 * t)) * np.minimum(1, (s - t) * 5)
    save("voice/r_d%d" % (i + 1), mix([x], 0.15, 1.6), 0.26)
