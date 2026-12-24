# The sound of a ball going through a chain net, made from nothing: a rush of
# small steel links hitting each other. Writes net1.ogg to net4.ogg.
# python chains.py games/hoops/sfx
import subprocess, sys, tempfile, os
import numpy as np
from scipy.io import wavfile
RATE = 44100

def link(rng, length):
    """One link struck: a few partials that do not belong together, dying fast."""
    t = np.arange(length) / RATE
    base = rng.uniform(2300, 5200)
    out = np.zeros(length)
    for ratio, loud, die in ((1.0, 1.0, 34), (1.53, 0.7, 46), (2.27, 0.55, 62), (2.98, 0.35, 90)):
        f = base * ratio * rng.uniform(0.98, 1.02)
        if f < 17000:
            out += loud * np.sin(2 * np.pi * f * t + rng.uniform(0, 6.28)) * np.exp(-t * die * rng.uniform(0.7, 1.5))
    snap = rng.normal(size=length) * np.exp(-t * 700) * 0.5
    return out * np.minimum(1, t * 6000) + snap

def take(seed):
    rng = np.random.default_rng(seed)
    n = int(RATE * 0.95)
    out = np.zeros(n)
    # the ball pushes in (dense), the chains fall back (a second crowd), and a few stragglers
    crowds = [(0.00, 0.10, 46, 1.0), (0.13, 0.13, 34, 0.62), (0.30, 0.36, 22, 0.25)]
    for start, wide, many, loud in crowds:
        for _ in range(many):
            at = int(RATE * (start + abs(rng.normal(0, wide * 0.5))))
            size = int(RATE * 0.16)
            if at + size < n:
                out[at:at + size] += link(rng, size) * loud * rng.uniform(0.25, 1.0)
    # leather against steel underneath
    t = np.arange(n) / RATE
    noise = np.convolve(rng.normal(size=n), np.ones(9) / 9, "same")
    out += noise * 2.6 * np.exp(-((t - 0.05) / 0.045) ** 2)
    out = np.tanh(out / np.max(np.abs(out)) * 1.6)
    out *= np.minimum(1, (n - np.arange(n)) / (0.08 * RATE))
    return (out / np.max(np.abs(out)) * 0.86 * 32767).astype(np.int16)

for k in range(4):
    with tempfile.TemporaryDirectory() as d:
        wav = os.path.join(d, "a.wav")
        wavfile.write(wav, RATE, take(40 + k))
        subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", wav, "-c:a", "libvorbis", "-q:a", "5",
                        os.path.join(sys.argv[1], f"net{k + 1}.ogg")], check=True)
