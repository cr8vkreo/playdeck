# Everything you hear in CR8V Scraps, made from nothing: plucked strings, wooden bars, felt thumps. Usage: sounds.py OUT_FOLDER
import subprocess, sys, os
import numpy as np
from scipy.signal import butter, sosfilt, lfilter
R = 44100; rng = np.random.default_rng(5)
def T(s): return np.arange(int(R * s)) / R
def band(x, lo, hi): return sosfilt(butter(2, [max(20, lo) / (R / 2), min(hi, 20000) / (R / 2)], "band", output="sos"), x)
def low(x, f): return sosfilt(butter(2, f / (R / 2), output="sos"), x)
def env(s, a, d): t = T(s); return np.minimum(1, t / max(a, 1e-4)) * np.exp(-t / d)
def noise(s): return rng.standard_normal(int(R * s))
def hz(n): return 440 * 2 ** ((n - 69) / 12)
def fit(x, n): return np.pad(x, (0, max(0, n - len(x))))[:n]
def add(*xs): n = max(map(len, xs)); return sum(fit(x, n) for x in xs)
def at(x, s): return np.concatenate([np.zeros(int(R * s)), x])
def pluck(n, s=1.2, bright=0.5, damp=0.996):
    f = hz(n); p = int(R / f - 0.5); b = low(rng.uniform(-1, 1, p), 1200 + 7000 * bright); b -= b.mean(); x = np.zeros(int(R * s)); x[:p] = b
    a = np.zeros(p + 2); a[0] = 1; a[p] = -damp / 2; a[p + 1] = -damp / 2; y = lfilter([1], a, x); return y / (np.abs(y).max() + 1e-9) * np.minimum(1, T(s)[::-1] / 0.03)
def bar(n, s=0.9, hard=0.4):                        # marimba
    f = hz(n); t = T(s); return (np.sin(2*np.pi*f*t) * np.exp(-t*5.5) + 0.35*np.sin(2*np.pi*f*3.93*t)*np.exp(-t*16) + hard*0.25*np.sin(2*np.pi*f*9.6*t)*np.exp(-t*45)) * np.minimum(1, t/0.002) * 0.75
def bell(n, s=1.2): f = hz(n); t = T(s); return sum(g*np.sin(2*np.pi*f*k*t)*np.exp(-t*d) for k, g, d in [(1, .7, 4), (2.76, .3, 7), (5.4, .16, 11), (8.9, .08, 18)]) * np.minimum(1, t/0.001)
def flute(n, s, vib=5.2): f = hz(n); t = T(s); ph = 2*np.pi*f*t + 0.12*np.sin(2*np.pi*vib*t)*np.minimum(1, t/0.25); e = np.minimum(1, t/0.03)*np.minimum(1, (s-t)/0.06); return (np.sin(ph) + .16*np.sin(2*ph) + .05*np.sin(3*ph) + 0.05*band(noise(s), f*.8, f*3)) * e * 0.6
def sweep(a, b, s, curve=1.0): t = T(s); f = a * (b / a) ** ((t / s) ** curve); return np.sin(2*np.pi*np.cumsum(f)/R)
def thump(f=75, s=0.22): t = T(s); return np.sin(2*np.pi*np.cumsum(f*(1+2.2*np.exp(-t*45)))/R)*np.exp(-t*17)
def shake(s=0.07): return band(noise(s), 5000, 12000)*env(s, .006, .02)*0.5
def clap(): return add(*[at(band(noise(.09), 900, 5200)*env(.09, .001, .018), d) for d in (0, .011, .021)])*0.55
def rim(): return band(noise(.05), 1500, 6000)*env(.05, .0005, .008) + fit(bar(84, .05), int(R*.05))*.5
def rip(s, lo, hi, rate=60): t = T(s); return band(noise(s), lo, hi)*(0.45+0.55*(np.sin(2*np.pi*rate*t*(1+.4*t/s)) > 0))
SFX = {
 "jump": add(sweep(260, 620, .16)*env(.16, .004, .09)*.7, band(noise(.08), 800, 4000)*env(.08, .001, .02)*.25),
 "hover": add(rip(.26, 500, 2600, 34)*env(.26, .02, .13)*.5, sweep(420, 700, .24)*env(.24, .02, .12)*.35),
 "land": add(thump(95, .14)*.7, band(noise(.1), 200, 1500)*env(.1, .001, .025)*.5),
 "wall": add(band(noise(.09), 400, 3000)*env(.09, .001, .03)*.6, sweep(330, 700, .13)*env(.13, .003, .07)*.55),
 "spin": sweep(300, 900, .18, .7)*env(.18, .01, .12)*.5,
 "slam": add(thump(58, .4)*1.1, band(noise(.25), 80, 900)*env(.25, .001, .07)*.9),
 "button": add(bar(88, .25)*.7, at(bar(93, .3)*.7, .05)),
 "gold": add(*[at(bell(n, 1.0)*.6, i*.075) for i, n in enumerate([76, 79, 83, 88])]),
 "present": add(rip(.2, 1200, 7000, 48)*env(.2, .002, .09)*.55, at(add(bar(76), bar(83))*.55, .06)),
 "break1": add(rip(.24, 500, 5000, 42)*env(.24, .001, .08)*.9, thump(110, .16)*.6), "break2": add(rip(.2, 700, 6000, 55)*env(.2, .001, .07)*.9, thump(125, .14)*.6),
 "knock": add(bar(55, .2, 1)*.8, rim()*.5), "crack": rip(.12, 1500, 7000, 90)*env(.12, .001, .05)*.6, "crumble": rip(.34, 400, 4200, 70)*env(.34, .002, .12)*.8,
 "squash1": add(sweep(520, 170, .16)*env(.16, .002, .09)*.8, band(noise(.1), 300, 2500)*env(.1, .001, .03)*.6), "squash2": add(sweep(600, 200, .15)*env(.15, .002, .08)*.8, band(noise(.1), 300, 2500)*env(.1, .001, .03)*.6),
 "flip": add(sweep(300, 800, .12)*env(.12, .002, .06)*.6, bar(60, .2)*.6), "head": add(sweep(340, 760, .12)*env(.12, .002, .07)*.6, bar(64, .2)*.5), "bonk": add(bar(50, .3, 1)*.9, thump(120, .12)*.7),
 "pop": add(band(noise(.09), 300, 6000)*env(.09, .0005, .02)*1.2, at(sweep(700, 150, .5)*env(.5, .02, .25)*.45, .03)), "ouch": add(rip(.2, 700, 5000, 50)*env(.2, .001, .08)*.8, sweep(420, 210, .22)*env(.22, .003, .12)*.5),
 "patch": add(*[at(bar(n, .5)*.7, i*.08) for i, n in enumerate([72, 76, 79, 84])]), "free": add(band(noise(.05), 800, 7000)*env(.05, .0005, .012), at(add(bar(79), bar(84))*.5, .03)),
 "spring": add(*(np.sin(2*np.pi*np.cumsum(180*(1+1.9*T(.42)/.42)*(1+.10*np.sin(2*np.pi*22*T(.42))))/R)*env(.42, .004, .2)*.7, bell(67, .3)*.25)),
 "switch": add(bar(48, .3, 1)*.9, rim(), at(bar(60, .3, 1)*.7, .08)), "key": add(*[at(bell(n, .5)*.4, i*.05) for i, n in enumerate([91, 95, 98])]), "open": add(rim(), at(bar(52, .3, 1), .07), at(add(bar(67), bar(71), bar(74))*.4, .16)),
 "half": add(*[at(bar(n, .6)*.7, i*.09) for i, n in enumerate([67, 71, 74, 79])]), "lift": sweep(240, 420, .12)*env(.12, .005, .08)*.6, "throw": add(sweep(300, 800, .2)*env(.2, .01, .1)*.5, band(noise(.2), 500, 3000)*env(.2, .03, .07)*.5),
 "yarn": add(sweep(700, 420, .1)*env(.1, .002, .05)*.5, band(noise(.08), 600, 3500)*env(.08, .003, .03)*.4), "puff": band(noise(.12), 300, 2200)*env(.12, .004, .04)*.7, "poke": band(noise(.12), 500, 3200)*env(.12, .02, .04)*.6,
 "clang": add(bell(45, 1.4), bell(52, 1.2)*.7, band(noise(.1), 1000, 8000)*env(.1, .0005, .02)), "steam": band(noise(.8), 1500, 9000)*env(.8, .03, .3)*.6, "again": add(*[at(pluck(n, .7), i*.12)*.7 for i, n in enumerate([67, 64, 60])]),
 "boom": add(thump(45, .8)*1.2, low(noise(.8), 900)*env(.8, .001, .2)*1.6, rip(.4, 500, 5000, 40)*env(.4, .001, .12)*.6), "tick": add(rim()*.6, bar(86, .06)*.5), "dice": add(*[at(rim()*(.9-.1*i), d) for i, d in enumerate((0, .07, .13, .2, .25))]),
 "hop": add(bar(74, .18)*.7, band(noise(.05), 400, 2500)*env(.05, .001, .015)*.4), "plus": add(*[at(bar(n, .4)*.65, i*.07) for i, n in enumerate([79, 83, 86])]), "minus": add(*[at(bar(n, .5)*.75, i*.13) for i, n in enumerate([60, 56, 51])]),
 "spool": add(*[at(add(bell(n, 1.4)*.5, bar(n-12, .8)*.5), t) for n, t in [(72, 0), (76, .1), (79, .2), (84, .3), (83, .42), (84, .5), (88, .62)]]), "beep": bar(76, .25)*.9, "go": add(bar(88, .6), bell(76, .8)*.5),
 "pick": add(bar(79, .08)*.5, rim()*.18), "yes": add(bar(76, .2)*.6, at(bar(83, .3)*.6, .05)), "no": add(bar(62, .2)*.7, at(bar(57, .25)*.7, .08)), "put": add(band(noise(.05), 500, 4000)*env(.05, .001, .012)*.7, bar(67, .1)*.5), "wipe": band(noise(.09), 1200, 6000)*env(.09, .01, .03)*.6,
 "step1": band(noise(.05), 250, 1500)*env(.05, .002, .014), "step2": band(noise(.05), 300, 1800)*env(.05, .002, .012), "step3": band(noise(.05), 220, 1300)*env(.05, .002, .016),
}
fan = lambda seq: add(*[at(add(pluck(n, 1.1, .8)*.6, bar(n, .7)*.5, flute(n, d)*.35), t) for n, t, d in seq])
SFX["finish"] = add(fan([(67, 0, .16), (72, .16, .16), (76, .32, .16), (79, .48, .3), (76, .8, .14), (79, .96, .7), (84, .96, .9)]), *[at(clap()*.6, t) for t in (.48, .96, 1.12, 1.28)], at(add(*[pluck(n, 1.4, .6)*.4 for n in (48, 55, 64, 67)]), .96))
SFX["win"] = add(fan([(72, 0, .12), (72, .13, .12), (72, .26, .12), (76, .4, .3), (74, .72, .14), (76, .88, .14), (79, 1.04, .8)]), at(add(*[pluck(n, 1.6, .6)*.4 for n in (48, 55, 60, 64)]), 1.04))
SFX["lose"] = add(*[at(add(pluck(n, .8, .4)*.7, flute(n, .28)*.3), i*.26) for i, n in enumerate([67, 66, 65, 64])])
# ---- songs: chords, a tune, a bass, hands
def song(bpm, chords, tune, lead, swing=0.0, drums=True, night=False):
    b = 60 / bpm; n = int(len(chords) * 4 * b * R); out = np.zeros((n + R * 3, 2))
    def put(x, beat, g, pan=0.0):
        eighth = beat * 2; beat += swing / 2 if abs(eighth % 2 - 1) < 1e-6 else 0; i = int(beat * b * R); out[i:i+len(x), 0] += x * g * (1 - max(0, pan)); out[i:i+len(x), 1] += x * g * (1 + min(0, pan))
    for c, (root, notes) in enumerate(chords):
        o = c * 4; put(low(pluck(root, 1.4, .25), 900), o, .55); put(low(pluck(root + 7, 1.0, .25), 900), o + 2, .45); put(low(pluck(root + (12 if c % 2 else 4 if False else 0), .8, .25), 900), o + 3, .28)
        for k, beat in enumerate((0.5, 1, 1.5, 2.5, 3, 3.5) if not night else (0, .5, 1, 1.5, 2, 2.5, 3, 3.5)):
            if night: put(bar(notes[k % len(notes)] + (12 if k > 3 else 0), 1.2, .1), o + beat, .16, -.4 if k % 2 else .4)
            else: [put(pluck(m, .5 if k % 2 else .28, .55), o + beat + j * .018, .13, .35) for j, m in enumerate(notes)]
        if drums:
            for beat in (0, 2) + ((3.5,) if c % 4 == 3 else ()): put(thump(68, .2), o + beat, .5)
            for beat in (1, 3): put(clap() if not night else rim(), o + beat, .22 if not night else .12, -.15)
            for k in range(8): put(shake(), o + k / 2, .10 if k % 2 else .06, .5)
    for beat, m, d in tune:
        if lead == "bar": put(bar(m, .9, .5), beat, .42, -.1); put(pluck(m, .7, .8), beat, .14, .2)
        elif lead == "flute": put(flute(m, d * b * .95), beat, .30, -.1); put(bar(m - 12, .8), beat, .12, .3)
        else: put(pluck(m, 1.0, .9, .998), beat, .34, -.1); put(bell(m + 12, .6), beat, .05, .3)
    out[:R * 3] += out[n:n + R * 3] ; out = out[:n]                       # the tail rings into the start
    wet = np.zeros_like(out)
    for d, g in ((.031, .16), (.047, .12), (.071, .09), (.113, .06)): wet += np.roll(out[:, ::-1], int(d * R), 0) * g
    return out + wet
C = (36, (60, 64, 67)); G = (43, (59, 62, 67)); Am = (45, (60, 64, 69)); F = (41, (60, 65, 69)); Dm = (38, (62, 65, 69)); Em = (40, (59, 64, 67)); D7 = (38, (60, 62, 66)); Bb = (46, (58, 62, 65)); Eb = (39, (58, 63, 67)); Ab = (44, (60, 63, 68)); Cm = (36, (60, 63, 67)); Gm = (43, (58, 62, 67)); Fm = (41, (60, 65, 68))
def line(s):                                         # "beat:note,length ..." per bar of 4
    o = []
    for i, bar_ in enumerate(s.strip().split("|")):
        t = 0.0
        for w in bar_.split():
            m, d = w.split("/"); d = float(d)
            if m != "-": o.append((i * 4 + t, int(m), d))
            t += d
    return o
SONGS = {
 "day": song(126, [C, C, F, G, C, Am, F, G, F, G, Em, Am, Dm, G, C, G], line("""76/.5 79/.5 84/1 83/.5 79/.5 76/1|74/.5 76/.5 79/1 -/2|81/.5 81/.5 84/.5 81/.5 79/1 77/1|79/1.5 74/.5 76/1 -/1|76/.5 79/.5 84/1 86/.5 84/.5 79/1|81/.5 79/.5 76/1 -/1 72/.5 76/.5|77/1 81/1 84/1 81/1|79/3 -/1|81/1.5 84/.5 81/1 77/1|79/1.5 83/.5 79/1 74/1|76/.5 79/.5 76/.5 74/.5 71/1 76/1|72/2 76/1 81/1|77/.5 77/.5 81/.5 84/.5 86/1 84/1|83/1 79/1 81/.5 83/.5 86/1|84/2 79/1 76/1|79/1 83/1 86/1 -/1"""), "bar", .10),
 "dusk": song(104, [Am, F, C, G, Am, F, Dm, Em, F, G, C, Am, Dm, Em, Am, Em], line("""69/1.5 72/.5 76/2|77/1 76/1 72/2|79/1.5 76/.5 72/2|74/3 -/1|69/1.5 72/.5 76/1 81/1|77/2 76/1 74/1|74/1 77/1 81/1 77/1|76/3 -/1|81/1.5 79/.5 77/1 72/1|79/1.5 77/.5 74/2|76/1 79/1 84/2|81/3 -/1|77/1 76/1 74/2|79/1 76/1 71/2|72/1 71/1 69/2|-/4"""), "flute", .06, True, True),
 "party": song(138, [F, F, Bb, C, F, Dm, Gm, C, Bb, C, Am, Dm, Gm, C, F, C], line("""72/.5 -/.5 77/.5 -/.5 81/.5 79/.5 77/1|76/.5 77/.5 79/.5 77/.5 72/2|74/.5 -/.5 77/.5 -/.5 82/.5 81/.5 79/1|79/.5 81/.5 79/.5 76/.5 72/2|72/.5 -/.5 77/.5 -/.5 81/.5 84/.5 81/1|86/1 84/.5 81/.5 77/2|82/.5 81/.5 79/1 82/1 79/1|76/1 79/1 84/1 -/1|86/1.5 84/.5 82/1 77/1|84/1.5 82/.5 79/1 76/1|81/.5 84/.5 81/.5 79/.5 76/2|77/1 81/1 86/2|82/.5 82/.5 79/.5 82/.5 86/1 82/1|84/1 79/1 76/1 79/1|77/2 81/1 84/1|89/1 88/.5 84/.5 79/1 76/1"""), "uke", .12),
}
out = sys.argv[1]; os.makedirs(out, exist_ok=True)
def save(name, x, peak, q):
    x = x / np.abs(x).max() * peak; x = np.tanh(x * 1.15) / np.tanh(1.15) if name in SONGS else x; ch = 1 if x.ndim == 1 else 2
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "f32le", "-ar", str(R), "-ac", str(ch), "-i", "-", "-c:a", "libvorbis", "-q:a", str(q), f"{out}/{name}.ogg"], input=x.astype("<f4").tobytes(), check=True)
QUIET = {"step1": .25, "step2": .25, "step3": .25, "pick": .4, "hop": .6, "land": .5, "wipe": .4, "put": .5, "tick": .6}
for k, x in SFX.items(): save(k, np.concatenate([x, np.zeros(400)]), QUIET.get(k, .8), 3)
for k, x in SONGS.items(): save(k, x, .75, 2)
