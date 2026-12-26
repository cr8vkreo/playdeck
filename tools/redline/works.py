# A steelworks at night. works.py OUT/ (steel.txt) : furnace, stoves, stacks, halls, pipe bridges, a crane over the road and its ladle, heaps, coils. Origin on the ground, the road lies towards -x.
import sys, math, numpy as np
import shapes as S
from shapes import Form
P = {}
IRON, RUST, DARK, PIPE, LIT, HOT = "4a4744", "6b4632", "2b2a2b", "77706a", "ffd9a0", "ff7a24"
def works(f): P[f.__name__] = f; return f
def slab(f, x0, x1, y0, y1, z0, z1, c, g=0.0): f.box(((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), (abs(x1 - x0), abs(y1 - y0), abs(z1 - z0)), c, g)
def turned(f, at, prof, col, n=18, glow=0.0): f.tube([[at[0], y, at[1]] for y, _ in prof], [r for _, r in prof], col, n)          # a body of revolution: heights and radii
def hoop(f, at, y, r, thick, col, n=18, m=4):          # a pipe that runs round something, level
    a = np.linspace(0, 2 * math.pi, n + 1); q = np.arange(m) * 2 * math.pi / m; f.solid([np.stack([at[0] + math.cos(k) * (r + thick * np.cos(q)), y + thick * np.sin(q), at[1] + math.sin(k) * (r + thick * np.cos(q))], 1) for k in a], col)
def ring(f, at, y, r, col=DARK, n=18, wide=1.3):          # a walkway round a body, with its rail and lamps
    f.tube([[at[0], y - 0.14, at[1]], [at[0], y, at[1]]], [r + wide, r + wide], col, n); a = np.arange(n) * 2 * math.pi / n
    pts = np.stack([at[0] + np.cos(a) * (r + wide), np.full(n, y + 1.1), at[1] + np.sin(a) * (r + wide)], 1); hoop(f, at, y + 1.1, r + wide, 0.06, PIPE, n)
    for k in range(0, n, 3): f.box((pts[k][0], y + 0.55, pts[k][2]), (0.08, 1.1, 0.08), PIPE)
    for k in range(0, n, 6): f.box((at[0] + math.cos(a[k]) * (r + 0.25), y + 2.1, at[1] + math.sin(a[k]) * (r + 0.25)), (0.4, 0.3, 0.4), LIT, 1.0)
def brace(f, a, b, w, col, n=6, r=0.14):          # a square lattice from a to b, w wide
    a, b = np.array(a, float), np.array(b, float); d = (b - a) / np.linalg.norm(b - a); u = np.cross(d, [0, 0, 1.0]); u = u / np.linalg.norm(u) if np.linalg.norm(u) > 0.1 else np.array([1.0, 0, 0]); v = np.cross(d, u); C = [u * w / 2 * i + v * w / 2 * j for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    for c in C: f.tube([a + c, b + c], r, col, 4)
    for k in range(n):
        p, q = a + (b - a) * k / n, a + (b - a) * (k + 1) / n
        for j in range(4): f.tube([p + C[j], q + C[(j + 1) % 4]] if k % 2 else [p + C[(j + 1) % 4], q + C[j]], r * 0.6, col, 4)
@works
def furnace():          # 52 m: the shaft on its columns, the hot mouth at its foot, three stoves, the great pipe coming down, the lift for the ore
    f = Form(); slab(f, -11, 11, 0, 4.6, -11, 11, "3a3836"); slab(f, -11.4, 11.4, 4.6, 5.2, -11.4, 11.4, DARK); slab(f, -11.1, -10.9, 0.6, 3.6, -5.5, 5.5, HOT, 1.0)
    for x in (-8, 8):
        for z in (-8, 8): f.tube([[x, 5, z], [x * 0.92, 30, z * 0.92]], 0.55, IRON, 8)
    turned(f, (0, 0), [(5, 5.0), (9, 5.0), (12, 6.6), (17, 6.4), (30, 4.3), (33, 3.6), (35, 3.8), (36, 2.4), (41, 2.2)], RUST, 20); f.tube([[0, 8.6, 0], [0, 9.6, 0]], [5.25, 5.25], HOT, 20, 1.0); hoop(f, (0, 0), 12.2, 8.0, 0.75, PIPE, 16, 8)
    for a in np.linspace(0, 2 * math.pi, 13)[:-1]: f.tube([[math.cos(a) * 8.0, 11.8, math.sin(a) * 8.0], [math.cos(a) * 5.4, 9.8, math.sin(a) * 5.4]], 0.24, PIPE, 5)
    for y, r in ((14.6, 6.6), (21, 5.9), (27, 4.9), (34.6, 3.9)): ring(f, (0, 0), y, r)
    slab(f, -2.6, 2.6, 41, 44.5, -2.6, 2.6, IRON); [f.tube([[x, 41, 0], [x, 49, 0]], 0.5, PIPE, 7) for x in (-1.6, 1.6)]
    f.tube([[0, 40, 2], [0, 47, 5], [0, 48, 10], [0, 40, 16], [0, 22, 21], [0, 15, 21]], 1.35, PIPE, 10); turned(f, (0, 21), [(3, 1.0), (7, 4.0), (16, 4.0), (19, 1.4)], RUST, 14); [f.tube([[x, 0, 21 + z], [x, 8, 21 + z]], 0.3, IRON, 6) for x in (-3, 3) for z in (-3, 3)]
    brace(f, (9, 1, -26), (0.5, 44, -3.2), 3.0, RUST, 12, 0.22); slab(f, 6, 12, 0, 5, -30, -23, "3a3836")
    for k in range(3): z = 8 + 0 * k; x = 18 + k * 8.4; turned(f, (x, -6), [(0, 3.4), (24, 3.4), (26.5, 2.8), (28, 1.4), (28.6, 0.2)], "5e5550", 16); ring(f, (x, -6), 20, 3.4, DARK, 12, 0.9); f.tube([[x, 24, -2.4], [x, 24, 0.5], [x, 12, 0.5]], 0.7, PIPE, 7)
    f.tube([[6, 12.2, 0.5], [36, 12.2, 0.5]], 0.95, PIPE, 9); f.tube([[31, 0, 6], [31, 44, 6]], [2.0, 1.3], "8a5a48", 12); f.box((31, 43.2, 4.6), (0.5, 0.5, 0.3), "ff2a1c", 1.0)
    for z in np.linspace(-9, 9, 5): f.box((-11.15, 4.2, z), (0.3, 0.35, 0.9), LIT, 1.0)
    return f
@works
def stack():          # a chimney of 62 m, red and white at the top, with the lamps that warn aircraft
    f = Form(); h = np.linspace(0, 44, 6); f.tube([[0, y, 0] for y in h], 2.7 - h * 0.020, "6f645b", 14)
    for k in range(5): y = 44 + k * 3.6; f.tube([[0, y, 0], [0, y + 3.6, 0]], [2.7 - y * 0.020, 2.7 - (y + 3.6) * 0.020], ("b8392c", "c9c4ba")[k % 2], 14)
    f.tube([[0, 62, 0], [0, 62.6, 0]], 1.62, DARK, 14); [f.box((math.cos(a) * r, y, math.sin(a) * r), (0.6, 0.6, 0.6), "ff2a1c", 1.0) for y, r in ((61, 1.7), (40, 2.15)) for a in (0.4, 2.0, 3.6, 5.2)]; return f
@works
def cooler():          # a cooling tower
    f = Form(); y = np.linspace(4, 58, 10); r = 15.5 * np.sqrt(1 + ((y - 44) / 33) ** 2); f.tube([[0, v, 0] for v in y], r, "7d7973", 26); a = np.arange(26) * 2 * math.pi / 26; [f.tube([[math.cos(q) * 25.5, 0, math.sin(q) * 25.5], [math.cos(q + 0.12) * r[0], 4.2, math.sin(q + 0.12) * r[0]]], 0.4, "6b6763", 5) for q in a]; [f.box((math.cos(q) * 16.9, 58.3, math.sin(q) * 16.9), (0.7, 0.6, 0.7), "ff2a1c", 1.0) for q in a[::7]]; return f
@works
def tank():          # a gas holder in its frame
    f = Form(); turned(f, (0, 0), [(0, 11), (15, 11), (17.5, 7), (18.4, 0.3)], "5c6660", 24); a = np.arange(12) * 2 * math.pi / 12
    for q in a: f.tube([[math.cos(q) * 12.2, 0, math.sin(q) * 12.2], [math.cos(q) * 12.2, 24, math.sin(q) * 12.2]], 0.22, IRON, 5)
    for h in (12, 24): hoop(f, (0, 0), h, 12.2, 0.2, IRON, 12, 5)
    [f.box((math.cos(q) * 12.2, 24.5, math.sin(q) * 12.2), (0.5, 0.4, 0.5), LIT, 1.0) for q in a[::3]]; return f
@works
def mill():          # a rolling mill, 52 m long along the road: saw-tooth roof, glowing windows, one gate wide open
    f = Form(); slab(f, -11, 11, 0, 13, -26, 26, "4d4a47")
    for k in range(8): z = -26 + k * 6.5; f.solid([[[x, 13, z], [x, 17.2, z], [x, 13, z + 6.5]] for x in (-11, 11)], "35363a"); f.box((0, 15.2, z - 0.06), (20.5, 2.7, 0.08), "ff9a48", 0.80)
    for k in range(13): z = -24 + k * 4; f.box((-11.12, 6.5, z + 2), (0.35, 13, 0.35), IRON)
    for k in range(12): z = -22 + k * 4; f.box((-11.05, 9.6, z), (0.1, 3.4, 2.7), "ff8a34" if k % 5 else "ffc878", 0.72 if k % 3 else 0.5); f.box((-11.09, 9.6, z), (0.06, 3.5, 0.12), DARK); f.box((-11.09, 9.6, z), (0.06, 0.12, 2.8), DARK)
    slab(f, -11.1, -10.96, 0.1, 6.8, 5.4, 12.6, HOT, 0.95); slab(f, -11.4, -11.0, 6.8, 7.6, 4.8, 13.2, "d8a51c"); [slab(f, -11.4, -11.0, 0, 6.8, z, z + 0.6, "d8a51c") for z in (4.8, 12.6)]
    for z in (-18, -6, 20): f.box((-11.7, 7.3, z), (1.1, 0.25, 0.7), LIT, 1.0)
    f.tube([[-9, 13, -20], [-9, 25, -20]], 0.9, PIPE, 9); f.tube([[-9, 13, 16], [-9, 23, 16]], 0.7, PIPE, 9); return f
@works
def rack():          # 16 m of pipes beside the road, on legs
    f = Form()
    for z in (-6, 6): [slab(f, x - 0.18, x + 0.18, 0, 7.4, z - 0.18, z + 0.18, IRON) for x in (-1.6, 1.6)]; [slab(f, -2.0, 2.0, y, y + 0.3, z - 0.2, z + 0.2, IRON) for y in (4.4, 7.2)]
    for x, y, r, c in ((-1.2, 5.25, 0.52, PIPE), (0.15, 5.05, 0.34, "8a5a3c"), (1.2, 5.15, 0.42, "667076"), (-0.7, 8.25, 0.72, "8d8478"), (1.05, 7.95, 0.42, RUST)): f.tube([[x, y, -8], [x, y, 8]], r, c, 9); [f.tube([[x, y, z - 0.1], [x, y, z + 0.1]], r * 1.22, DARK, 9) for z in (-4, 4)]
    f.box((-1.9, 4.2, 0), (0.3, 0.2, 1.2), LIT, 1.0); return f
@works
def belt():          # a covered conveyor over the road: 64 m along x, it climbs towards +x; at least 9 m clear above the road
    f = Form(); y = lambda x: 11.0 + (x + 32) * 0.13; f.solid([[[x, y(x) - 1.6, -1.8], [x, y(x) + 1.3, -1.8], [x, y(x) + 2.0, 0], [x, y(x) + 1.3, 1.8], [x, y(x) - 1.6, 1.8]] for x in (-32, 32)], "5a5048")
    for x in np.arange(-30, 31, 5): [f.box((x, y(x) + 0.35, z), (2.6, 0.8, 0.06), "ffb060", 0.55) for z in (-1.83, 1.83)]; [f.box((x + 2.5, y(x + 2.5) - 0.1, z), (0.2, 3.1, 0.12), DARK) for z in (-1.86, 1.86)]
    for x in (-17, 17): [f.tube([[x + d, -1, z], [x + d * 0.4, y(x) - 1.6, z * 0.8]], 0.26, IRON, 6) for d in (-2, 2) for z in (-1.9, 1.9)]; [f.tube([[x - 1.5, h, z], [x + 1.5, h, z]], 0.12, IRON, 5) for h in (4, 8) for z in (-1.8, 1.8)]
    return f
@works
def overcrane():          # the crane's bridge over the road: 40 m along x, its rail 14 m up; the ladle hangs from it
    f = Form()
    for x in (-19, 19): [f.tube([[x, -1, z], [x, 13.4, z * 0.7]], 0.42, "b8861c", 7) for z in (-4, 4)]; [f.tube([[x, h, -4 + h * 0.09], [x, h, 4 - h * 0.09]], 0.2, "b8861c", 6) for h in (5, 10)]
    for z in (-2.4, 2.4): slab(f, -22, 22, 13.4, 15.2, z - 0.45, z + 0.45, "b8861c"); [slab(f, x, x + 1.1, 13.36, 13.9, z - 0.47, z + 0.47, "1c1b1a") for x in np.arange(-22, 21, 2.2)]
    [f.box((x, 13.3, z), (0.8, 0.16, 0.5), LIT, 1.0) for x in (-12, 0, 12) for z in (-2.4, 2.4)]; slab(f, 19.6, 23, 10.2, 13.2, -1.6, 1.6, "3b4a52"); slab(f, 19.55, 19.7, 11.4, 12.7, -1.2, 1.2, "ffdca8", 0.8); return f
@works
def ladle():          # hangs from its own origin (the rail): trolley, ropes, the pot with liquid steel in it
    f = Form(); slab(f, -2.2, 2.2, 0, 1.1, -2.6, 2.6, "3b3a38"); [f.tube([[x, 0, z], [x, -3.0, z]], 0.07, DARK, 4) for x in (-0.5, 0.5) for z in (-2.0, 2.0)]; slab(f, -0.4, 0.4, -3.4, -3.0, -2.5, 2.5, "b8861c"); [slab(f, -0.2, 0.2, -5.0, -3.3, z - 0.12, z + 0.12, IRON) for z in (-2.2, 2.2)]
    f.tube([[0, -6.6, 0], [0, -6.4, 0], [0, -3.9, 0], [0, -3.7, 0]], [1.45, 1.6, 2.0, 2.1], "3a3230", 18); f.tube([[0, -5.4, 0], [0, -5.1, 0]], 1.98, IRON, 18); f.tube([[0, -3.86, 0], [0, -3.72, 0]], 2.14, HOT, 18, 1.0); [f.box((math.cos(a) * 2.02, -4.3 - 0.35 * (k % 3), math.sin(a) * 2.02), (0.13, 0.9 + 0.5 * (k % 3), 0.13), HOT, 1.0) for k, a in enumerate((0.3, 1.7, 2.6, 4.0, 5.1))]; f.tube([[0, -3.72, 0], [0, -3.66, 0]], 1.85, "ffb040", 18, 1.0); return f
@works
def heap():          # ore, coal or slag
    r = np.random.default_rng(3); f = Form(); a = np.arange(16) * 2 * math.pi / 16; R = []
    for t in np.linspace(0, 1, 6): q = (1 - t) ** 0.9; w = 1 + 0.10 * np.sin(a * 3 + t * 2) + 0.05 * r.normal(size=16); R.append(np.stack([np.cos(a) * 9 * q * w, np.full(16, 6.6 * t - 0.3), np.sin(a) * 9 * q * w], 1))
    f.solid(R, "ffffff"); return f
@works
def coils():          # strip steel, rolled up and stacked in a pyramid; the axes lie along x
    f = Form()
    for y, n in ((0.95, 4), (2.6, 3)):
        for k in range(n): z = (k - (n - 1) / 2) * 1.96; f.tube([[-0.8, y, z], [0.8, y, z]], 0.95, "8c9094", 16); [f.box((x, y, z), (0.05, 0.62, 0.62), "1c1c1e") for x in (-0.82, 0.82)]
    return f
@works
def pot():          # a slag pot on its rail wagon, still glowing
    f = Form(); slab(f, -1.3, 1.3, 0.9, 1.4, -3.6, 3.6, DARK); [f.tube([[x - 0.1, 0.5, z], [x + 0.1, 0.5, z]], 0.5, "1a1a1c", 10) for x in (-0.8, 0.8) for z in (-2.4, 2.4)]; f.tube([[0, 1.2, 0], [0, 1.6, 0], [0, 3.2, 0], [0, 3.4, 0]], [0.9, 1.4, 1.9, 2.0], "4a3a34", 14); f.tube([[0, 3.36, 0], [0, 3.42, 0]], 1.8, "ff8a2c", 14, 1.0); return f
@works
def spout():          # feeds a runner: a tilted trough on a frame, 8 m up; the steel falls from its end at x = 0, z = 0; the supply lies towards +z
    f = Form(); [f.tube([[x, 0, z], [x, h, z]], 0.24, IRON, 6) for x in (-1.5, 1.5) for z, h in ((-1.6, 8.2), (3.0, 9.0))]; [slab(f, -1.7, 1.7, h, h + 0.3, z - 0.2, z + 0.2, IRON) for z, h in ((-1.6, 6.4), (3.0, 7.2))]; [f.tube([[x, 1, -1.6], [x, 6, 3.0]], 0.12, IRON, 5) for x in (-1.5, 1.5)]
    for x in (-0.95, 0.95): f.solid([[[x + d, y, z], [x + d, y + 1.3, z]] and [[x - 0.14, y, z], [x + 0.14, y, z], [x + 0.14, y + 1.3, z], [x - 0.14, y + 1.3, z]] for d, y, z in ((0, 6.9, -0.6), (0, 8.1, 5.4))], "3a3230")
    f.solid([[[-0.85, y, z], [0.85, y, z], [0.85, y + 0.25, z], [-0.85, y + 0.25, z]] for y, z in ((6.9, -0.6), (8.1, 5.4))], "3a3230"); f.solid([[[-0.8, y, z], [0.8, y, z], [0.8, y + 0.12, z], [-0.8, y + 0.12, z]] for y, z in ((7.5, -0.5), (8.7, 5.4))], "ffa838", 1.0)
    turned(f, (0, 7.6), [(6.6, 1.5), (7.2, 2.3), (11.2, 2.6), (11.6, 2.3)], "4a3a34", 14); [f.tube([[x, 0, z], [x, 8, z]], 0.3, IRON, 6) for x in (-2.3, 2.3) for z in (6, 9.4)]; return f
@works
def spill_():          # slag that ran over the road: 24 m of it along z, 13 m wide, thick at +x; black crust, the glow comes from the cracks
    r = np.random.default_rng(9); f = Form(); n, m = 25, 13; U, W = np.meshgrid(np.linspace(-1, 1, n), np.linspace(-1, 1, m), indexing="ij"); reach = 0.55 + 0.45 * np.clip(1 + 0.35 * np.sin(U * 7) + 0.25 * np.sin(U * 13 + 1), 0, 1.2) * np.clip(1 - np.abs(U) ** 4, 0, 1); h = np.clip(1 - np.abs(U) ** 3, 0, 1) ** 0.5 * (0.12 + 0.55 * np.clip((W + 1) / 2, 0, 1)) * np.clip((W + reach) * 4, 0, 1) * (1 + r.normal(size=U.shape) * 0.16); V, F = S.grid(np.stack([W * 6.5, h * 1.3 - 0.05, U * 12], 2)); f.add(V, F, "ff7a24", 0.9)
    return f
def all_parts(): return [(n.rstrip("_"), g().get()) for n, g in P.items()]
if __name__ == "__main__":
    out = {}
    for n, g in all_parts(): V, N, C, F = S.dress(*g, 60.0 if n in ("heap", "spill") else 25.0, True, 4.0, 16); out[n] = (V, N, C, F); print(n, len(F), end="  ")
    S.save(sys.argv[1].rstrip("/") + "/steel.txt", out); print()
