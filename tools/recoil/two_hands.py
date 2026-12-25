# The pistol in millimetres: the web behind the tang, the wrist straight behind the barrel.
alone = solid([GUN])
CURL = lambda a, b: [0, a, b, b * 0.55]
firing = Lay("R", alone, (20, -64, 150), (0.10, -0.06, -0.99), (-0.93, 0, -0.30),
    dict(web=((1, -22, 90), 5), hand=((20, -64, 150), 14.0), pad1=((-19, -19, 14), 3), f21=((29, -30, 32), 0.6), pad2=((6, -36, -12), 5), pad3=((-13, -57, 26), 8), pad4=((-13, -78, 34), 8), pad5=((-12, -98, 42), 8)),
    [[0, 0, 0, 0], CURL(0.35, 0.8), CURL(0.75, 1.2), CURL(0.75, 1.2), CURL(0.75, 1.2)], {"palm": 3, (3, 2): 4, (4, 2): 4, (5, 2): 4, (3, 3): 4, (4, 3): 4, (5, 3): 4, (1, 3): 2, "free": 1}, 250).go()
R = firing.out(); OUT = json.load(open(GRIPS)); OUT["pistol"]["grip"] = R
# the finger off the trigger lies along the frame
straight = Lay("R", alone, R["at"], (0, 0, -1), (-1, 0, 0), {}, R["fingers"], {}); straight.R0 = np.array(R["turn"]).reshape(3, 3); straight.w0 = np.array(R["at"])
def lie(q): return 4e4 * ((straight.h.pad({2: q}, 2, H) - np.array([17, -20, -42]) / 1000) ** 2).sum() + 9e5 * sum((np.minimum(far(alone, straight.h.points({2: list(q)}, 2, j, H)) + 0.001, 0) ** 2).sum() for j in (1, 2, 3)) + 3 * (np.minimum(q[1:], 0) ** 2).sum()
H = straight.frame(np.zeros(26)); q = least(lie, np.array([0, 0.1, 0.1, 0.05]), method="Nelder-Mead", options=dict(maxiter=500)).x
OUT["pistol"]["safe"] = {**R, "fingers": [R["fingers"][0], [round(float(v), 3) for v in q]] + R["fingers"][2:]}
both = solid([GUN, posed("R", R)], bones(R))
helping = Lay("L", both, (-60, -50, 120), (0.24, -0.10, -0.96), (0.95, 0.05, 0.10),
    dict(pad1=((-19, -20, -26), 4), f21=((-40, -58, -2), 1.5), f51=((-34, -104, 18), 0.8), hand=((-60, -50, 120), 4)),
    [[0, 0, 0, 0], CURL(1.05, 1.0), CURL(1.05, 1.0), CURL(1.05, 1.0), CURL(1.05, 1.0)], {"palm": 6, (2, 2): 4, (3, 2): 4, (4, 2): 4, (5, 2): 3, (2, 3): 4, (3, 3): 4, (4, 3): 4, (5, 3): 3, (1, 3): 2}, 90).go()
OUT["pistol"]["fore"] = helping.out()
json.dump(OUT, open(GRIPS, "w"), separators=(",", ":"))
