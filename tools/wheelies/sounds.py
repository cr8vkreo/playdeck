# All sounds and songs of Wheelies, made from nothing. sounds.py OUT_DIR
# The instruments come from the workshop of Scraps.
import os, sys, re
import numpy as np
here = os.path.dirname(os.path.abspath(__file__)); src = open(os.path.join(here, "..", "scraps", "sounds.py")).read()
exec(src[:src.index("SFX = {")]); exec(src[src.index("fan = lambda"):src.index('SFX["finish"]')]); exec(src[src.index("def song("):src.index("SONGS = {")])
rng = np.random.default_rng(11)
def loop(x, s=.12):                                  # the end melts into the start
    n = int(R * s); y = x[:-n].copy(); u = np.linspace(0, 1, n); y[:n] = y[:n] * np.sqrt(u) + x[-n:] * np.sqrt(1 - u); return y
def motor(f, teeth, dirt, hard):                     # a wind-up toy: a cog that rattles over a hum
    s = 2.0 + .12; t = T(s); w = 1 + .010*np.sin(2*np.pi*6*t); ph = np.cumsum(f*w)/R; x = np.zeros_like(t)
    for k, g in [(1, .55), (2, .42), (3, .26), (4, .18), (5, .10), (6, .07), (8, .05)]: x += g*np.sin(2*np.pi*k*ph + k*.7)
    c = (ph*teeth) % 1; x += hard*band(noise(s), 900, 5200)*np.exp(-c*9)*.5
    return loop(np.tanh(x*(1 + dirt)) * (0.86 + .14*np.sin(2*np.pi*ph*.5)))
def skid(lo, hi, f, s=1.6): t = T(s + .12); return loop(band(noise(s + .12), lo, hi)*(.6 + .4*np.sin(2*np.pi*f*t)) + .25*np.sin(2*np.pi*np.cumsum(560 + 40*np.sin(2*np.pi*9*t))/R)*(.5 + .5*np.sin(2*np.pi*31*t)))
SFX = {
 "engine1": motor(62, 1, .4, .5), "engine2": motor(70, 2, .7, .7), "engine3": motor(50, 1, 1.2, .35), "engine4": motor(78, 2, .2, .5),
 "skid": skid(300, 2600, 23), "grass": skid(120, 900, 14), "wind": loop(band(noise(2.12), 250, 1400)*(.7 + .3*np.sin(2*np.pi*1.0*T(2.12)))),
 "hop": add(sweep(240, 460, .11)*env(.11, .003, .07)*.6, band(noise(.05), 400, 2500)*env(.05, .001, .015)*.4),
 "land": add(thump(100, .13)*.7, band(noise(.1), 200, 1500)*env(.1, .001, .025)*.5), "wall": add(bar(48, .22, 1)*.7, band(noise(.12), 300, 2500)*env(.12, .001, .03)*.8, thump(105, .14)*.6),
 "knock": add(bar(57, .2, 1)*.7, thump(130, .12)*.6, rim()*.4),
 "tier1": add(bell(81, .35)*.5, rim()*.4), "tier2": add(bell(86, .4)*.5, bell(81, .35)*.3, rim()*.4), "tier3": add(bell(93, .5)*.5, bell(86, .5)*.4, bell(81, .4)*.3, rim()*.4),
 "boost": add(band(noise(.65), 300, 5200)*env(.65, .012, .22)*.8, sweep(180, 720, .5, .6)*env(.5, .01, .2)*.5), "fizz": add(band(noise(.9), 2200, 9500)*env(.9, .01, .3)*.6, add(*[at(sweep(400 + 60*i, 1100 + 90*i, .06)*env(.06, .002, .03)*.35, i*.05) for i in range(9)]), thump(85, .2)*.8),
 "trick": add(sweep(420, 1300, .24, .8)*env(.24, .01, .13)*.5, at(bell(88, .5)*.35, .08)), "jump": add(sweep(240, 620, .3)*env(.3, .02, .16)*.45, band(noise(.3), 400, 2200)*env(.3, .05, .1)*.4),
 "slipped": add(band(noise(.6), 500, 3800)*env(.6, .10, .2)*.8, sweep(300, 900, .5)*env(.5, .05, .2)*.3),
 "box": add(rip(.18, 1400, 7500, 52)*env(.18, .002, .08)*.55, *[at(bar(n, .3)*.45, .04 + i*.05) for i, n in enumerate((76, 83, 88))]), "wheel": add(bar(83, .06)*.5, rim()*.35), "got": add(bar(79, .25)*.6, at(bar(86, .4)*.65, .07), at(bell(91, .5)*.25, .07)),
 "coin": add(bar(88, .25)*.7, at(bar(93, .3)*.7, .05)), "throw": add(sweep(300, 800, .2)*env(.2, .01, .1)*.5, band(noise(.2), 500, 3000)*env(.2, .03, .07)*.5),
 "yarn": add(sweep(520, 260, .2)*env(.2, .005, .09)*.5, band(noise(.2), 300, 2200)*env(.2, .01, .07)*.6), "bounce": add(sweep(300, 520, .12)*env(.12, .002, .06)*.6, thump(140, .1)*.4), "plane": add(band(noise(.4), 900, 6000)*env(.4, .04, .12)*.6, sweep(600, 1400, .3)*env(.3, .02, .14)*.3),
 "marbles": add(*[at(bar(91 + (i*5) % 9, .12, .8)*(.55 - .04*i), d) for i, d in enumerate((0, .05, .11, .15, .22, .3, .36, .47))]), "wrap": add(*[at(band(noise(.03), 700, 6000)*env(.03, .0005, .006), d) for d in (0, .04, .07, .13, .16, .22)]), "popped": add(*[at(add(band(noise(.05), 500, 7000)*env(.05, .0005, .009), sweep(500, 200, .05)*.4), d) for d in (0, .03, .05, .09, .1, .14, .17, .2, .26)]),
 "gold": add(*[at(add(bell(n, .9)*.45, bar(n - 12, .5)*.4), i*.07) for i, n in enumerate([76, 79, 83, 88, 91, 95])]), "wash": add(band(noise(1.0), 1500, 9000)*env(1.0, .05, .35)*.6, sweep(900, 180, .9)*env(.9, .02, .5)*.5), "needle": add(sweep(1800, 700, .6)*env(.6, .02, .35)*.35, bell(96, .9)*.4, band(noise(.5), 1500, 8000)*env(.5, .02, .16)*.4),
 "buttons": add(*[at(bar(n, .25)*.6, i*.08) for i, n in enumerate((88, 93, 88, 95))]), "hit": add(rip(.24, 600, 5200, 46)*env(.24, .001, .09)*.8, thump(90, .22)*.8, at(sweep(700, 220, .6)*env(.6, .02, .3)*.4, .05)), "burst": add(thump(45, .8)*1.2, low(noise(.8), 900)*env(.8, .001, .2)*1.6, at(bell(98, .7)*.4, .02)), "broke": add(rip(.15, 700, 6000, 60)*env(.15, .001, .05)*.7, bar(62, .15)*.3),
 "fell": add(sweep(900, 160, .9)*env(.9, .03, .6)*.5), "back": add(*[at(bar(n, .5)*.6, i*.08) for i, n in enumerate([67, 72, 76])]), "burnt": add(rip(.5, 200, 2500, 22)*env(.5, .002, .2)*.8, thump(70, .3)*.7),
 "beep": add(bar(72, .3)*.9, bell(72, .3)*.3), "go": add(bar(84, .7), bell(84, .9)*.5, bar(79, .6)*.5), "lap": add(*[at(bar(n, .4)*.65, i*.09) for i, n in enumerate([79, 84, 88])]), "last": add(*[at(add(bar(n, .4)*.6, bell(n, .5)*.3), i*.10) for i, n in enumerate([76, 79, 84, 79, 84, 88])]),
 "passed": bar(74, .2)*.5, "pick": add(bar(79, .08)*.5, rim()*.18), "yes": add(bar(76, .2)*.6, at(bar(83, .3)*.6, .05)), "no": add(bar(62, .2)*.7, at(bar(57, .25)*.7, .08)), "puff": band(noise(.12), 300, 2200)*env(.12, .004, .04)*.7,
}
SFX["finish"] = add(fan([(72, 0, .1), (76, .1, .1), (79, .2, .1), (84, .3, .28), (81, .6, .12), (84, .74, .12), (88, .88, .8)]), *[at(clap()*.6, t) for t in (.3, .88, 1.04, 1.2)], at(add(*[pluck(n, 1.4, .6)*.4 for n in (48, 55, 64, 67)]), .88))
SFX["win"] = add(fan([(79, 0, .14), (79, .16, .06), (79, .24, .06), (84, .32, .3), (81, .64, .14), (84, .8, .14), (88, .96, .3), (86, 1.28, .14), (91, 1.44, 1.0)]), at(add(*[pluck(n, 1.6, .6)*.4 for n in (48, 55, 60, 64)]), 1.44), *[at(clap()*.5, t) for t in (.32, .96, 1.44, 1.6, 1.76)])
SFX["lose"] = add(*[at(add(pluck(n, .8, .4)*.7, flute(n, .24)*.3), i*.2) for i, n in enumerate([72, 71, 69, 64])])
A7 = (45, (61, 64, 67)); E7 = (40, (59, 62, 68)); Bm = (47, (59, 62, 66)); A = (45, (61, 64, 69)); D = (38, (62, 66, 69)); E = (40, (59, 64, 68)); Fsm = (42, (57, 61, 66))
SONGS = {
 "sunny": song(152, [D, D, G, A, D, Bm, G, A, G, D, Em, A, G, A, D, A7], line("""78/.5 81/.5 86/1 85/.5 86/.5 81/1|78/.5 76/.5 74/1 78/.5 81/.5 78/1|79/.5 83/.5 86/1 88/.5 86/.5 83/1|81/.5 79/.5 76/1 81/2|78/.5 81/.5 86/1 90/.5 88/.5 86/1|83/1 86/.5 83/.5 81/1 78/1|79/.5 78/.5 76/.5 74/.5 79/1 83/1|81/3 -/1|91/1 90/.5 88/.5 86/1 83/1|86/1.5 81/.5 78/1 74/1|76/.5 79/.5 83/1 88/1 86/.5 83/.5|85/1 81/1 76/1 -/1|83/.5 -/.5 86/.5 -/.5 91/1 90/.5 88/.5|85/.5 -/.5 88/.5 -/.5 81/2|86/.5 86/.5 81/.5 78/.5 74/1 78/1|81/.5 83/.5 85/.5 88/.5 85/1 -/1"""), "uke", .10),
 "night": song(140, [Am, Am, F, G, Am, C, Dm, E7, F, G, Em, Am, Dm, G, Am, E7], line("""76/.5 81/.5 84/.5 81/.5 88/1 84/1|83/.5 81/.5 76/1 -/2|77/.5 81/.5 84/.5 81/.5 89/1 88/.5 84/.5|86/2 83/1 79/1|76/.5 81/.5 84/.5 81/.5 88/1 91/1|88/1 84/1 79/2|81/.5 -/.5 86/.5 -/.5 89/1 86/1|88/1 83/.5 80/.5 76/2|89/1.5 88/.5 84/1 81/1|86/1.5 84/.5 83/1 79/1|83/.5 88/.5 91/1 88/1 83/1|84/2 81/2|86/.5 84/.5 81/.5 77/.5 74/1 77/1|79/.5 83/.5 86/1 83/1 79/1|81/1 84/1 88/1 84/1|83/.5 80/.5 83/.5 86/.5 88/2"""), "bar", .06),
 "garage": song(112, [G, Em, C, D, G, Em, Am, D, C, D, Bm, Em, Am, D, G, D], line("""71/1 74/.5 79/1.5 78/.5 74/.5|76/2 71/1 -/1|72/1 76/.5 79/1.5 76/1|74/3 -/1|71/1 74/.5 79/1.5 81/.5 83/.5|79/2 76/2|72/.5 76/.5 81/1 79/1 76/1|78/2 74/1 -/1|76/1.5 79/.5 84/1 79/1|78/1 81/.5 78/.5 74/2|78/1 74/1 83/1 78/1|79/3 -/1|81/1 79/.5 76/.5 72/1 76/1|78/1 76/.5 74/.5 69/2|74/.5 79/.5 83/1 81/.5 79/.5 74/1|78/1 74/1 -/2"""), "flute", .12),
}
out = sys.argv[1]; os.makedirs(out, exist_ok=True); exec(src[src.index("import subprocess"):].split("\n")[0]) if "\nimport subprocess" in src else None
import subprocess
def save(name, x, peak, q):
    x = x / np.abs(x).max() * peak; x = np.tanh(x * 1.15) / np.tanh(1.15) if name in SONGS else x; ch = 1 if x.ndim == 1 else 2
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "f32le", "-ar", str(R), "-ac", str(ch), "-i", "-", "-c:a", "libvorbis", "-q:a", str(q), f"{out}/{name}.ogg"], input=x.astype("<f4").tobytes(), check=True)
LOOPS = ("engine", "skid", "grass", "wind"); QUIET = {"pick": .4, "hop": .6, "land": .5, "wheel": .45, "passed": .4}
for k, x in SFX.items(): save(k, x if k.startswith(LOOPS) else np.concatenate([x, np.zeros(400)]), QUIET.get(k, .8), 3)
for k, x in SONGS.items(): save(k, x, .75, 2)
