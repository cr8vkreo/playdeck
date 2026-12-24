extends RefCounted
# The things in a level, put together from felt, wood, metal and thread. The middle of a cell is the middle of the thing.
const Make := preload("make.gd")
const F := 0; const P := 1; const M := 2; const W := 3; const G := 4; const T := 5
const WOOD := Color("c08a54"); const STEEL := Color("c9d2dd"); const GOLD := Color("ffc53d"); const RED := Color("e5484d"); const BLUE := Color("3f7ff0"); const CREAM := Color("fff1d6"); const INK := Color("20202b")
static var kept := {}
static func get_(k: String) -> ArrayMesh:
	if not kept.has(k): var b := Make.new(); build(b, k); kept[k] = b.done()
	return kept[k]
static func at(x: float, y: float, z: float, s := Vector3.ONE, turn := Vector3.ZERO) -> Transform3D: return Make.at(Vector3(x, y, z), s, turn)
static func eye(b: Variant, x: float, y: float, z: float, r := 0.07, cross := false) -> void:
	b.add(Make.ball(r * 1.55, 14), at(x, y, z - r * 0.35, Vector3(1, 1.1, 0.55)), Color("fffaf0"), P); b.add(Make.ball(r, 12), at(x + r * 0.25, y, z + r * 0.35, Vector3(1, 1.15, 0.6)), INK, P); b.add(Make.ball(r * 0.32, 8), at(x + r * 0.1, y + r * 0.5, z + r * 0.95), Color.WHITE, G)
	if cross: b.add(Make.block(Vector3(r * 4.0, r * 0.9, r), r * 0.3, 1), at(x, y + r * 1.75, z + r * 0.3, Vector3.ONE, Vector3(0, 0, -0.42 * signf(x))), Color("5a2f1c"), F)
static func button(b: Variant, r: float, c: Color, k: int) -> void:
	b.add(Make.rod(r * 0.92, r * 0.92, r * 0.24, 24), at(0, 0, 0, Vector3.ONE, Vector3(PI / 2, 0, 0)), c, k); b.add(Make.hoop(r * 0.78, r * 1.08, 26), at(0, 0, 0, Vector3(1, 1.35, 1), Vector3(PI / 2, 0, 0)), c.lightened(0.12), k)
	for i in 4: var a := PI / 4 + i * PI / 2; for s: int in [-1, 1]: b.add(Make.rod(r * 0.13, r * 0.13, 0.01, 10), at(cos(a) * r * 0.32, sin(a) * r * 0.32, s * r * 0.125, Vector3.ONE, Vector3(PI / 2, 0, 0)), c.darkened(0.65), F)
	for s: int in [-1, 1]: for q in 2: b.add(Make.pill(r * 0.06, r * 0.82), at(0, 0, s * r * 0.16, Vector3.ONE, Vector3(0, 0, PI / 4 + q * PI / 2)), CREAM, T)
static func box_seams(b: Variant, c: Color, r := 0.485) -> void:
	for i in 5: for s: Array in [[-0.32 + i * 0.16, 0.34, 0.0], [-0.32 + i * 0.16, -0.34, 0.0], [0.34, -0.32 + i * 0.16, PI / 2], [-0.34, -0.32 + i * 0.16, PI / 2]]: b.add(Make.pill(0.016, 0.10), at(s[0], s[1], r, Vector3.ONE, Vector3(0, 0, s[2] + PI / 2)), c, T)
static func star(n := 5, r := 0.5, k := 0.46) -> PackedVector2Array:
	var o := PackedVector2Array()
	for i in n * 2: var a := PI / 2 + i * PI / n; o.append(Vector2(cos(a), sin(a)) * r * (1.0 if i % 2 == 0 else k))
	return o
static func build(b: Variant, k: String) -> void:
	match k:
		"o": button(b, 0.27, Color("ff8a3c"), P)
		"O": button(b, 0.46, GOLD, M)
		"B": b.add(Make.block(Vector3(0.97, 0.97, 0.97), 0.16, 4), at(0, 0, 0), Color("e07a4a"), F); box_seams(b, CREAM); b.add(Make.rod(0.07, 0.07, 0.05, 14), at(0, 0, 0.48, Vector3.ONE, Vector3(PI / 2, 0, 0)), Color("b84f2c"), P)
		"C": b.add(Make.block(Vector3(0.96, 0.62, 1.3), 0.13, 3), at(0, 0.17, 0), Color("d9a05b"), W); for x: float in [-0.25, 0.0, 0.25]: b.add(Make.rod(0.04, 0.04, 0.02, 10), at(x, 0.17, 0.65, Vector3.ONE, Vector3(PI / 2, 0, 0)), Color("8a5526"), F); for z: float in [-0.4, 0.0, 0.4]: b.add(Make.rod(0.045, 0.045, 0.02, 10), at(x, 0.481, z), Color("8a5526"), F)
		"?", "!":
			var c := Color("7a5cff") if k == "?" else RED; var q := GOLD if k == "?" else CREAM; b.add(Make.block(Vector3(0.96, 0.96, 0.96), 0.07, 2), at(0, 0, 0), c, F); b.add(Make.block(Vector3(0.2, 0.985, 0.985), 0.05, 1), at(0, 0, 0), q, P); b.add(Make.block(Vector3(0.985, 0.2, 0.985), 0.05, 1), at(0, 0, 0), q, P)
			if k == "?": for s: int in [-1, 1]: b.add(Make.hoop(0.05, 0.17, 16), at(s * 0.13, 0, 0.52, Vector3(1.2, 1, 0.8), Vector3(PI / 2, 0, 0)), q, P)
			else: b.add(Make.block(Vector3(0.46, 0.46, 0.08), 0.03, 1), at(0, 0, 0.5, Vector3.ONE, Vector3(0, 0, 0.12)), Color("4fc3a1"), F); for i in 4: b.add(Make.pill(0.02, 0.13), Transform3D(Basis(Vector3.BACK, i * PI / 2 + 0.12), Vector3(0, 0, 0.545)) * at(0.2, 0, 0, Vector3.ONE, Vector3(0, 0, PI / 2)), CREAM, T)
		"e": b.add(Make.block(Vector3(0.94, 0.94, 0.94), 0.05, 1), at(0, 0, 0), Color("a9825a"), W); b.add(Make.block(Vector3(0.95, 0.14, 0.95), 0.03, 1), at(0, 0, 0), Color("c7a77d"), W)
		"s":
			for i in 4: b.add(Make.hoop(0.24, 0.32, 20), at(0, -0.42 + i * 0.13, 0, Vector3.ONE, Vector3(0.12, 0, 0.1)), STEEL, M)
			b.add(Make.block(Vector3(0.86, 0.14, 0.86), 0.06, 2), at(0, 0.08, 0), Color("35c2a5"), F); b.add(Make.block(Vector3(0.9, 0.1, 0.9), 0.04, 1), at(0, -0.47, 0), WOOD, W)
		"f":
			b.add(Make.block(Vector3(0.98, 0.5, 1.2), 0.07, 2), at(0, -0.25, 0), Color("4b5b7a"), P); b.add(Make.hoop(0.36, 0.46, 26), at(0, 0.06, 0), Color("e9eef7"), P)
			for i in 3: b.add(Make.hoop(0.10 + i * 0.1, 0.12 + i * 0.1, 20), at(0, 0.10, 0), STEEL, M)
		"blades": for i in 3: b.add(Make.ball(0.17, 10), Transform3D(Basis(Vector3.UP, i * TAU / 3), Vector3.ZERO) * at(0.18, 0.02, 0, Vector3(1.0, 0.16, 0.7), Vector3(0.4, 0, 0)), Color("ffd166"), P)
		"-":
			b.add(Make.block(Vector3(1.0, 0.24, 1.5), 0.05, 1), at(0, 0.38, -0.2), Color("e9b765"), W)
			for i in 5: b.add(Make.block(Vector3(0.025, 0.12 if i == 0 else 0.07, 0.01), 0.003, 1), at(-0.4 + i * 0.2, 0.44 if i else 0.42, 0.553), INK, F)
		"<", ">":
			var d := -1.0 if k == "<" else 1.0; b.add(Make.block(Vector3(1.0, 0.94, 1.7), 0.05, 1), at(0, 0, -0.25), Color("3b3f52"), P); b.add(Make.block(Vector3(1.0, 0.12, 1.74), 0.03, 1), at(0, 0.44, -0.25), Color("23252f"), F)
			for x: float in [-0.25, 0.25]: b.add(Make.cut(PackedVector2Array([Vector2(-0.16 * d, 0.2), Vector2(0.02 * d, 0.2), Vector2(0.18 * d, 0.0), Vector2(0.02 * d, -0.2), Vector2(-0.16 * d, -0.2), Vector2(0.0, 0.0)]), 0.03), at(x, -0.05, 0.6), GOLD, P)
		"x_r", "x_b": b.add(Make.block(Vector3(0.96, 0.96, 0.96), 0.12, 3), at(0, 0, 0), Color("e9e4d8"), P); b.add(Make.rod(0.36, 0.36, 0.1, 24), at(0, 0, 0.48, Vector3.ONE, Vector3(PI / 2, 0, 0)), RED if k == "x_r" else BLUE, P); b.add(Make.rod(0.34, 0.30, 0.12, 24), at(0, -0.5, 0), RED if k == "x_r" else BLUE, P)
		"r_on", "b_on": var c := RED if k == "r_on" else BLUE; b.add(Make.block(Vector3(0.97, 0.97, 1.2), 0.12, 3), at(0, 0, 0), c, F); box_seams(b, CREAM, 0.6)
		"r_off", "b_off":
			var c := (RED if k == "r_off" else BLUE).lightened(0.15)
			for s: int in [-1, 1]: for i in 3: b.add(Make.pill(0.035, 0.22), at(-0.3 + i * 0.3, s * 0.44, 0.3, Vector3.ONE, Vector3(0, 0, PI / 2)), c, T); b.add(Make.pill(0.035, 0.22), at(s * 0.44, -0.3 + i * 0.3, 0.3), c, T)
		"k": b.add(Make.hoop(0.10, 0.22, 20), at(0, 0.2, 0, Vector3.ONE, Vector3(PI / 2, 0, 0)), GOLD, M); b.add(Make.rod(0.05, 0.05, 0.5, 10), at(0, -0.18, 0), GOLD, M); for y: float in [-0.38, -0.22]: b.add(Make.block(Vector3(0.18, 0.08, 0.07), 0.02, 1), at(0.11, y, 0), GOLD, M)
		"D": b.add(Make.block(Vector3(0.96, 0.98, 1.3), 0.06, 2), at(0, 0, 0), Color("8b5e3c"), W); b.add(Make.block(Vector3(0.42, 0.36, 0.14), 0.06, 2), at(0, -0.06, 0.68), GOLD, M); b.add(Make.hoop(0.10, 0.17, 18), at(0, 0.13, 0.68, Vector3.ONE, Vector3(PI / 2, 0, 0)), STEEL, M); b.add(Make.rod(0.05, 0.05, 0.02, 10), at(0, -0.04, 0.755, Vector3.ONE, Vector3(PI / 2, 0, 0)), INK, F)
		"^", "v":
			var s := 1.0 if k == "^" else -1.0; b.add(Make.block(Vector3(0.96, 0.2, 0.9), 0.09, 3), at(0, -0.42 * s, 0), Color("b23a6b"), F)
			for q: Array in [[-0.3, 0.15], [0.0, -0.1], [0.3, 0.12], [-0.15, -0.28], [0.17, 0.3]]: b.add(Make.rod(0.045 if s > 0 else 0.0, 0.0 if s > 0 else 0.045, 0.62, 8), at(q[0], -0.06 * s, q[1]), STEEL, M)
		"flag0", "flag1": b.add(Make.rod(0.045, 0.045, 2.0, 10), at(-0.25, 0.5, 0), WOOD, W); b.add(Make.ball(0.09, 12), at(-0.25, 1.53, 0), GOLD, M); b.add(Make.cut(PackedVector2Array([Vector2(0, 0.35), Vector2(0.95, 0.05), Vector2(0, -0.3)]), 0.05), at(-0.22, 1.1, 0), Color("9aa3b5") if k == "flag0" else Color("35c2a5"), F); b.add(Make.rod(0.3, 0.22, 0.14, 16), at(-0.25, -0.44, 0), Color("6b4a2f"), W)
		"G":
			b.add(Make.rod(0.95, 0.95, 0.22, 30), at(0, -0.39, 0), WOOD, W); b.add(Make.rod(0.95, 0.95, 0.22, 30), at(0, 1.55, 0), WOOD, W); b.add(Make.rod(0.72, 0.72, 1.75, 30), at(0, 0.58, 0), Color("ff5d8f"), T); b.add(Make.rod(0.3, 0.3, 0.05, 18), at(0, 1.68, 0), INK, F)
			b.add(Make.cut(star(5, 0.55, 0.5), 0.16), at(0, 2.35, -0.08), GOLD, M); b.add(Make.rod(0.04, 0.04, 0.6, 8), at(0, 1.85, 0), WOOD, W)
		"lift": b.add(Make.block(Vector3(3.0, 0.26, 1.3), 0.12, 3), at(0, -0.13, -0.1), Color("f0c987"), W); b.add(Make.block(Vector3(2.5, 0.05, 0.9), 0.02, 1), at(0, 0.012, -0.1), Color("4fc3a1"), F); for x: float in [-1.2, 1.2]: b.add(Make.rod(0.012, 0.012, 16.0, 6), at(x, 8.0, -0.1), CREAM, T); b.add(Make.rod(0.09, 0.09, 0.04, 12), at(x, 0.03, -0.1), Color("d0605e"), P)
		"peg":
			for s: int in [-1, 1]: b.add(Make.block(Vector3(0.24, 0.86, 0.34), 0.05, 2), at(s * 0.14, 0.06, 0, Vector3.ONE, Vector3(0, 0, s * -0.10)), Color("d6a062"), W)
			b.add(Make.hoop(0.09, 0.17, 16), at(0, 0.06, 0.02, Vector3(1, 4.2, 1), Vector3(PI / 2, 0, 0)), STEEL, M); for s: int in [-1, 1]: eye(b, s * 0.13, 0.32, 0.2, 0.062, true)
		"hop":
			b.add(Make.ball(0.44, 20), at(0, -0.02, 0, Vector3(1, 0.82, 1)), Color("58c04c"), P); b.add(Make.hoop(0.34, 0.5, 24), at(0, -0.24, 0, Vector3(1, 0.8, 1)), Color("3b8f3a"), P)
			for s: int in [-1, 1]: b.add(Make.ball(0.17, 14), at(s * 0.2, 0.31, 0.1), Color("58c04c"), P); eye(b, s * 0.2, 0.34, 0.24, 0.07)
			b.add(Make.pill(0.02, 0.36), at(0, 0.05, 0.43, Vector3.ONE, Vector3(0, 0, PI / 2)), INK, F)
		"moth": b.add(Make.pill(0.17, 0.62), at(0, 0, 0, Vector3.ONE, Vector3(0, 0, 0.5)), Color("8d7bb8"), F); for i in 3: b.add(Make.hoop(0.12, 0.2, 16), at(-0.10 + i * 0.09, -0.12 + i * 0.12, 0, Vector3(1, 0.8, 1), Vector3(0, 0, -0.9)), Color("d9cdf5"), F); for s: int in [-1, 1]: eye(b, 0.05 + s * 0.09, 0.2, 0.17, 0.06); b.add(Make.pill(0.012, 0.26), at(0.08 + s * 0.08, 0.4, 0.04, Vector3.ONE, Vector3(0, 0, -s * 0.5)), INK, T); b.add(Make.ball(0.035, 8), at(0.08 + s * 0.14, 0.52, 0.04), GOLD, F)
		"wing": b.add(Make.cut(PackedVector2Array([Vector2(0, -0.05), Vector2(0.18, 0.34), Vector2(0.52, 0.5), Vector2(0.72, 0.28), Vector2(0.6, 0.02), Vector2(0.5, -0.24), Vector2(0.22, -0.26)]), 0.04), at(0, 0, 0), Color("c3b2f2"), F); b.add(Make.ball(0.1, 12), at(0.48, 0.24, 0.05, Vector3(1, 1, 0.3)), Color("ff9f6b"), F)
		"cushion":
			b.add(Make.ball(0.46, 22), at(0, -0.02, 0, Vector3(1, 0.80, 1)), Color("dc3f45"), F); for i in 6: b.add(Make.hoop(0.44, 0.475, 26), at(0, -0.02, 0, Vector3(1, 1, 0.81), Vector3(PI / 2, i * PI / 6, 0)), Color("8f2430"), T)
			for i in 5: b.add(Make.ball(0.16, 8), Transform3D(Basis(Vector3.UP, i * TAU / 5), Vector3(0, 0.35, 0)) * at(0.15, 0, 0, Vector3(1, 0.25, 0.5)), Color("3f9b46"), F)
			for q: Array in [[0.0, 0.0, 0], [0.5, 0.2, 1], [-0.5, 0.2, 2], [0.85, -0.2, 3], [-0.85, -0.2, 4], [0.25, -0.5, 1], [-0.25, 0.55, 3]]: var t := Transform3D(Basis.from_euler(Vector3(q[1], 0, -q[0])), Vector3.ZERO); b.add(Make.rod(0.014, 0.014, 0.34, 6), t * at(0, 0.5, 0), STEEL, M); b.add(Make.ball(0.055, 10), t * at(0, 0.68, 0), [GOLD, BLUE, Color.WHITE, Color("35c2a5"), Color("ff8a3c")][q[2]], P)
			for s: int in [-1, 1]: eye(b, s * 0.15, 0.04, 0.42, 0.065, true)
		"roller", "cutter":
			var r := 0.6; b.add(Make.hoop(r * 0.62, r * 0.80, 30), at(0, 0, 0, Vector3(1, 3.4, 1), Vector3(PI / 2, 0, 0)), STEEL, M); for i in 14: b.add(Make.rod(0.11, 0.0, 0.2, 4), Transform3D(Basis(Vector3.BACK, i * TAU / 14), Vector3.ZERO) * at(0, r * 0.90, 0, Vector3(1, 1, 2.0)), STEEL, M)
			for i in 3: b.add(Make.pill(0.05, r * 1.35), at(0, 0, 0, Vector3.ONE, Vector3(0, 0, i * PI / 3)), RED, P)
			b.add(Make.rod(0.14, 0.14, 0.5, 16), at(0, 0, 0, Vector3.ONE, Vector3(PI / 2, 0, 0)), RED, P)
		"yarn": b.add(Make.ball(0.2, 16), at(0, 0, 0), Color("ff5d8f"), T); for i in 4: b.add(Make.hoop(0.17, 0.215, 20), at(0, 0, 0, Vector3.ONE, Vector3(i * 0.8, i * 1.3, 0)), Color("ffa6c1"), T)
		"patch": b.add(Make.block(Vector3(0.6, 0.6, 0.14), 0.05, 2), at(0, 0, 0), Color("4fc3a1"), F); b.add(Make.cut(PackedVector2Array([Vector2(0, -0.19), Vector2(0.18, 0.0), Vector2(0.17, 0.12), Vector2(0.09, 0.16), Vector2(0, 0.09), Vector2(-0.09, 0.16), Vector2(-0.17, 0.12), Vector2(-0.18, 0.0)]), 0.05), at(0, 0, 0.06), Color("ff5d8f"), F); for i in 8: var a := i * TAU / 8; b.add(Make.pill(0.018, 0.12), at(cos(a) * 0.27, sin(a) * 0.27, 0.07, Vector3.ONE, Vector3(0, 0, a + PI / 2)), CREAM, T)
		"iron":
			var sole := PackedVector2Array([Vector2(-1.35, 0), Vector2(1.0, 0), Vector2(1.55, 0.16), Vector2(1.3, 0.34), Vector2(-1.3, 0.34)]); b.add(Make.cut(sole, 1.5), at(0, 0, -0.75), STEEL, M); b.add(Make.block(Vector3(2.5, 0.75, 1.3), 0.3, 4), at(-0.1, 0.66, 0), Color("e2453f"), P); b.add(Make.block(Vector3(2.3, 0.1, 1.34), 0.04, 1), at(-0.1, 0.42, 0), CREAM, P)
			for x: float in [-0.95, 0.6]: b.add(Make.block(Vector3(0.24, 0.6, 0.3), 0.08, 2), at(x, 1.2, 0, Vector3.ONE, Vector3(0, 0, 0.12)), INK, P)
			b.add(Make.pill(0.19, 2.1), at(-0.18, 1.5, 0, Vector3.ONE, Vector3(0, 0, PI / 2)), INK, P); b.add(Make.rod(0.2, 0.2, 0.08, 20), at(-0.75, 0.72, 0.65, Vector3.ONE, Vector3(PI / 2, 0, 0)), CREAM, P); b.add(Make.pill(0.03, 0.16), at(-0.70, 0.77, 0.7, Vector3.ONE, Vector3(0, 0, -0.8)), RED, P)
			for s: int in [-1, 1]: eye(b, 0.42 + s * 0.27, 0.78, 0.66, 0.13); b.add(Make.block(Vector3(0.44, 0.1, 0.1), 0.03, 1), at(0.42 + s * 0.27, 1.02, 0.7, Vector3.ONE, Vector3(0, 0, -0.45 * s * -1.0)), INK, P)
		"bomb": b.add(Make.ball(0.36, 22), at(0, 0, 0), Color("2a2a38"), P); b.add(Make.rod(0.12, 0.12, 0.1, 14), at(0, 0.36, 0), Color("6b6f85"), M); b.add(Make.rod(0.025, 0.025, 0.24, 8), at(0.05, 0.5, 0, Vector3.ONE, Vector3(0, 0, -0.4)), CREAM, T); b.add(Make.ball(0.08, 10), at(0.11, 0.63, 0), Color("ffb02e"), G); eye(b, -0.12, 0.05, 0.32, 0.06, true); eye(b, 0.12, 0.05, 0.32, 0.06, true)
		"slide_h", "slide_v":
			b.add(Make.block(Vector3(1.0, 0.2, 0.5), 0.09, 2), at(0, 0, 0), Color("f0c987"), W); for s: int in [-1, 1]: b.add(Make.cut(PackedVector2Array([Vector2(-0.16, 0), Vector2(0.16, 0), Vector2(0, 0.2)]), 0.1), at(s * 0.62 if k == "slide_h" else 0.0, 0.0 if k == "slide_h" else s * 0.2, 0, Vector3.ONE, Vector3(0, 0, (-s * PI / 2) if k == "slide_h" else (0.0 if s > 0 else PI))), Color("35c2a5"), F)
		"start": b.add(Make.rod(0.05, 0.05, 1.0, 10), at(-0.3, 0.1, 0), WOOD, W); b.add(Make.block(Vector3(0.8, 0.42, 0.1), 0.05, 2), at(0.05, 0.38, 0.05), Color("ff8a3c"), F); b.add(Make.cut(PackedVector2Array([Vector2(-0.2, 0.06), Vector2(0.05, 0.06), Vector2(0.05, 0.15), Vector2(0.25, 0), Vector2(0.05, -0.15), Vector2(0.05, -0.06), Vector2(-0.2, -0.06)]), 0.04), at(0.05, 0.38, 0.1), CREAM, F)
		"die":
			b.add(Make.block(Vector3(0.9, 0.9, 0.9), 0.14, 4), at(0, 0, 0), Color("fff6e4"), P); var turns := [Basis.IDENTITY, Basis(Vector3.RIGHT, -PI / 2), Basis(Vector3.UP, PI / 2), Basis(Vector3.UP, -PI / 2), Basis(Vector3.RIGHT, PI / 2), Basis(Vector3.UP, PI)]
			var pips := [[Vector2.ZERO], [Vector2(-1, 1), Vector2(1, -1)], [Vector2(-1, 1), Vector2.ZERO, Vector2(1, -1)], [Vector2(-1, 1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1)], [Vector2(-1, 1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2.ZERO], [Vector2(-1, 1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(-1, 0), Vector2(1, 0)]]
			for i in 6: for q: Vector2 in pips[i]: b.add(Make.rod(0.085, 0.085, 0.03, 14), Transform3D(turns[i], Vector3.ZERO) * at(q.x * 0.24, q.y * 0.24, 0.445, Vector3.ONE, Vector3(PI / 2, 0, 0)), RED if i == 0 else INK, P)
		"space+", "space-", "space?", "space>", "space!":
			var c: Color = {"+": BLUE, "-": RED, "?": Color("7a5cff"), ">": Color("35c2a5"), "!": Color("ff8a3c")}[k[5]]; b.add(Make.rod(0.62, 0.62, 0.14, 30), at(0, 0.02, 0), c, F); b.add(Make.hoop(0.56, 0.70, 30), at(0, 0.09, 0, Vector3(1, 0.8, 1)), CREAM, F)
			match k[5]:
				"+": b.add(Make.block(Vector3(0.5, 0.05, 0.15), 0.02, 1), at(0, 0.11, 0), CREAM, F); b.add(Make.block(Vector3(0.15, 0.05, 0.5), 0.02, 1), at(0, 0.11, 0), CREAM, F)
				"-": b.add(Make.block(Vector3(0.5, 0.05, 0.15), 0.02, 1), at(0, 0.11, 0), CREAM, F)
				"?": b.add(Make.cut(star(5, 0.4, 0.5), 0.05), at(0, 0.09, 0, Vector3.ONE, Vector3(-PI / 2, 0, 0)), GOLD, F)
				">": for i in 2: b.add(Make.hoop(0.16 + i * 0.14, 0.23 + i * 0.14, 22), at(0, 0.11, 0, Vector3(1, 0.6, 1)), CREAM, F)
				"!": for s: int in [-1, 1]: b.add(Make.block(Vector3(0.16, 0.05, 0.36), 0.06, 2), at(s * 0.15, 0.11, 0, Vector3.ONE, Vector3(0, s * 0.35, 0)), CREAM, F)
		"spool": b.add(Make.rod(0.36, 0.36, 0.1, 26), at(0, -0.33, 0), GOLD, M); b.add(Make.rod(0.36, 0.36, 0.1, 26), at(0, 0.33, 0), GOLD, M); b.add(Make.rod(0.25, 0.25, 0.6, 26), at(0, 0, 0), Color("ffe27a"), T); b.add(Make.cut(star(5, 0.3, 0.5), 0.1), at(0, 0.62, -0.05), GOLD, M)
		"pencil": b.add(Make.rod(0.26, 0.26, 6.0, 6), at(0, 0, 0), Color("ffc53d"), P); b.add(Make.rod(0.26, 0.05, 0.7, 12), at(0, 3.35, 0), Color("f0cfa0"), W); b.add(Make.rod(0.08, 0.0, 0.2, 10), at(0, 3.68, 0), INK, P); b.add(Make.rod(0.27, 0.27, 0.4, 16), at(0, -3.1, 0), STEEL, M); b.add(Make.rod(0.26, 0.24, 0.4, 16), at(0, -3.4, 0), Color("ff8fb0"), F)
		_: b.add(Make.ball(0.2), at(0, 0, 0), Color.MAGENTA, F)
# ---- stickers: a felt shape on a white backing
const TONES := ["ffffff", "ff5d8f", "ffc53d", "ff8a3c", "7a5cff", "3fa7f0", "35c2a5", "58c04c", "e5484d", "20202b"]
static func ring(r: float, n: int, at_ := Vector2.ZERO, sq := Vector2.ONE) -> PackedVector2Array:
	var o := PackedVector2Array()
	for i in n: var a := TAU * i / n; o.append(at_ + Vector2(cos(a), sin(a)) * r * sq)
	return o
static func shape(id: int) -> Array:
	match id:
		0: return [star(5, 0.5, 0.5)]
		1:
			var o := PackedVector2Array()
			for i in 32: var a := TAU * i / 32; o.append(Vector2(16.0 * pow(sin(a), 3), 13.0 * cos(a) - 5.0 * cos(2 * a) - 2.0 * cos(3 * a) - cos(4 * a) + 2.0) / 34.0)
			return [o]
		2:
			var o := PackedVector2Array()
			for i in 40: var a := TAU * i / 40; o.append(Vector2(cos(a), sin(a)) * (0.36 + 0.13 * cos(a * 5.0)))
			return [o, ring(0.13, 16)]
		3: return [PackedVector2Array([Vector2(-0.5, 0.15), Vector2(0.05, 0.15), Vector2(0.05, 0.4), Vector2(0.5, 0), Vector2(0.05, -0.4), Vector2(0.05, -0.15), Vector2(-0.5, -0.15)])]
		4: return [PackedVector2Array([Vector2(0.1, 0.5), Vector2(-0.3, -0.05), Vector2(-0.02, -0.05), Vector2(-0.12, -0.5), Vector2(0.32, 0.12), Vector2(0.03, 0.12)])]
		5: return [PackedVector2Array([Vector2(-0.45, -0.32), Vector2(-0.5, 0.3), Vector2(-0.22, 0.05), Vector2(0, 0.42), Vector2(0.22, 0.05), Vector2(0.5, 0.3), Vector2(0.45, -0.32)]), ring(0.08, 12, Vector2(0, -0.12))]
		6: return [PackedVector2Array([Vector2(-0.12, -0.3), Vector2(-0.12, 0.45), Vector2(0.4, 0.3), Vector2(0.4, 0.08), Vector2(0.0, 0.2), Vector2(0.0, -0.3)]), ring(0.18, 16, Vector2(-0.16, -0.3), Vector2(1.1, 0.85))]
		7: return [ring(0.46, 28), ring(0.07, 10, Vector2(-0.16, 0.12), Vector2(0.8, 1.5)), ring(0.07, 10, Vector2(0.16, 0.12), Vector2(0.8, 1.5)), PackedVector2Array([Vector2(-0.24, -0.08), Vector2(0.24, -0.08), Vector2(0.16, -0.24), Vector2(0, -0.30), Vector2(-0.16, -0.24)])]
		8: return [PackedVector2Array([Vector2(-0.45, -0.4), Vector2(-0.3, -0.05), Vector2(-0.12, 0.25), Vector2(0.2, 0.42), Vector2(0.48, 0.45), Vector2(0.45, 0.12), Vector2(0.25, -0.18), Vector2(-0.05, -0.32), Vector2(-0.35, -0.36)])]
		9: return [PackedVector2Array([Vector2(0, 0.5), Vector2(0.2, 0.14), Vector2(0.31, -0.12), Vector2(0.26, -0.33), Vector2(0.1, -0.46), Vector2(-0.1, -0.46), Vector2(-0.26, -0.33), Vector2(-0.31, -0.12), Vector2(-0.2, 0.14)])]
		10:
			var o := PackedVector2Array()
			for i in 18: var a := PI * 0.35 + (TAU - PI * 0.7) * i / 17.0; o.append(Vector2(cos(a), sin(a)) * 0.46)
			for i in 12: var a := (TAU - PI * 0.42) - (TAU - PI * 0.84) * i / 11.0; o.append(Vector2(0.16, 0) + Vector2(cos(a), sin(a)) * 0.38)
			return [o]
		11: return [star(12, 0.5, 0.72), ring(0.24, 20)]
		12: return [ring(0.24, 20, Vector2(0, -0.16), Vector2(1.15, 0.9)), ring(0.11, 14, Vector2(-0.32, 0.08), Vector2(0.9, 1.2)), ring(0.12, 14, Vector2(-0.12, 0.27), Vector2(0.9, 1.2)), ring(0.12, 14, Vector2(0.12, 0.27), Vector2(0.9, 1.2)), ring(0.11, 14, Vector2(0.32, 0.08), Vector2(0.9, 1.2))]
		13: return [ring(0.46, 28), ring(0.33, 24), ring(0.19, 20)]
		14: return [PackedVector2Array([Vector2(-0.45, 0.28), Vector2(-0.28, 0.45), Vector2(0, 0.17), Vector2(0.28, 0.45), Vector2(0.45, 0.28), Vector2(0.17, 0), Vector2(0.45, -0.28), Vector2(0.28, -0.45), Vector2(0, -0.17), Vector2(-0.28, -0.45), Vector2(-0.45, -0.28), Vector2(-0.17, 0)])]
	return [PackedVector2Array([Vector2(-0.13, -0.45), Vector2(-0.1, -0.05), Vector2(-0.48, -0.02), Vector2(-0.4, 0.26), Vector2(-0.18, 0.44), Vector2(0.18, 0.44), Vector2(0.4, 0.26), Vector2(0.48, -0.02), Vector2(0.1, -0.05), Vector2(0.13, -0.45)]), ring(0.09, 12, Vector2(-0.17, 0.2)), ring(0.07, 12, Vector2(0.14, 0.28))]
static func sticker(id: int, col: int) -> ArrayMesh:
	var key := "st%d_%d" % [id, col]
	if not kept.has(key):
		var b := Make.new(); var c := Color(TONES[col]); var list := shape(id); var under := c.darkened(0.45) if c.v > 0.5 else Color.WHITE
		for i in list.size():
			# Loose toes get their own backing, details lie on top.
			var on: bool = i > 0 and id != 12 and id != 6
			if not on: for q: PackedVector2Array in Geometry2D.offset_polygon(list[i], 0.055, Geometry2D.JOIN_ROUND): b.add(Make.cut(q, 0.05), at(0, 0, 0), Color("fff6e4"), F)
			b.add(Make.cut(list[i], 0.045), at(0, 0, 0.05 + (0.04 * i if on else 0.0)), (c if i == 2 and id == 13 else under) if on else c, F)
		kept[key] = b.done()
	return kept[key]
