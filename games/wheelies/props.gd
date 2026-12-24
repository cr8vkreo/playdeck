extends RefCounted
# What stands beside the road. Each is one mesh, made once and planted many times.
const Make := preload("make.gd")
static func at(x: float, y: float, z: float, s := Vector3.ONE, t := Vector3.ZERO) -> Transform3D: return Make.at(Vector3(x, y, z), s, t)
static func col(h: String) -> Color: return Color(h)
static func mesh(id: String, tone := Color.WHITE) -> ArrayMesh:
	var b := Make.new()
	match id:
		"tree": # a ball of wool on a pencil
			b.add(Make.rod(0.32, 0.32, 3.4, 6), at(0, 1.7, 0), col("e9a63c"), 1); b.add(Make.ball(1.9, 18), at(0, 4.4, 0), tone, 5); for i in 5: b.add(Make.hoop(1.86, 1.96, 26), at(0, 4.4, 0, Vector3.ONE, Vector3(i * 0.7, i * 1.1, i * 0.5)), tone.lightened(0.12), 5)
		"pine": # paper cones
			b.add(Make.rod(0.3, 0.3, 1.2, 10), at(0, 0.6, 0), col("b9824f"), 3); for i in 3: b.add(Make.rod(2.0 - i * 0.45, 0.12, 2.2, 12), at(0, 2.0 + i * 1.25, 0), tone.lightened(i * 0.07), 3)
		"flower":
			b.add(Make.rod(0.07, 0.07, 2.2, 6), at(0, 1.1, 0), col("3f9b46"), 5); for i in 6: b.add(Make.ball(0.42, 10), at(cos(i * TAU / 6) * 0.55, 2.35 + sin(i * TAU / 6) * 0.55, 0, Vector3(1, 1, 0.35)), tone, 0)
			b.add(Make.rod(0.38, 0.38, 0.2, 18), at(0, 2.35, 0.08, Vector3.ONE, Vector3(PI / 2, 0, 0)), col("ffc53d"), 1); for i in 4: b.add(Make.ball(0.06, 6), at(cos(i * PI / 2 + 0.8) * 0.14, 2.35 + sin(i * PI / 2 + 0.8) * 0.14, 0.2), col("7a4a12"), 1)
		"cushion":
			b.add(Make.ball(2.6, 22), at(0, 1.0, 0, Vector3(1.1, 0.62, 1.1)), tone, 0); b.add(Make.hoop(2.75, 2.95, 34), at(0, 1.0, 0), tone.lightened(0.3), 5); b.add(Make.rod(0.35, 0.35, 0.2, 16), at(0, 2.58, 0), col("fff1d6"), 1)
		"reel": # a cotton reel, big as a house
			for y: float in [0.3, 4.3]: b.add(Make.rod(1.7, 1.7, 0.6, 26), at(0, y, 0), col("d9a566"), 3)
			b.add(Make.rod(1.2, 1.2, 3.6, 26), at(0, 2.3, 0), tone, 5); for i in 9: b.add(Make.hoop(1.1, 1.38, 26), at(0, 0.8 + i * 0.38, 0), tone.darkened(0.06 * (i % 2)), 5)
		"peg": # the fence: clothes pegs
			for sx: int in [-1, 1]: b.add(BoxMesh.new(), at(sx * 0.15, 0.62, 0, Vector3(0.24, 1.5, 0.34), Vector3(0, 0, -sx * 0.05)), tone, 3)
			b.add(Make.rod(0.16, 0.16, 0.42, 8), at(0, 0.72, 0, Vector3.ONE, Vector3(PI / 2, 0, 0)), col("c9d2dc"), 2)
		"wafer": b.add(Make.block(Vector3(0.5, 1.25, 2.9), 0.12, 1), at(0, 0.5, 0), tone, 3); for i in 4: for y: float in [0.25, 0.8]: b.add(Make.rod(0.09, 0.09, 0.05, 5), at(-0.26, y, -1.05 + i * 0.7), col("7a4a22"), 0); b.add(Make.rod(0.09, 0.09, 0.05, 5), at(0.26, y, -1.05 + i * 0.7), col("7a4a22"), 0)
		"flap": b.add(Make.block(Vector3(0.16, 1.3, 2.9), 0.04, 1), at(0, 0.5, 0, Vector3.ONE, Vector3(0, 0, 0.0)), tone, 3); b.add(Make.block(Vector3(0.18, 0.3, 0.5), 0.02, 1), at(0, 0.95, 0.7), col("f3e6bf"), 3)
		"mug":
			b.add(Make.rod(5.0, 5.4, 12.0, 30), at(0, 6, 0), tone, 1); b.add(Make.hoop(4.9, 5.7, 34), at(0, 12, 0), tone.lightened(0.2), 1); b.add(Make.rod(4.9, 4.9, 0.3, 30), at(0, 11.4, 0), col("3a2015"), 1); b.add(Make.hoop(2.0, 3.0, 26), at(6.0, 6.2, 0, Vector3.ONE, Vector3(PI / 2, 0, 0)), tone, 1); b.add(Make.rod(5.12, 5.24, 2.4, 30), at(0, 6.2, 0), col("fff1d6"), 1)
		"tin":
			b.add(Make.rod(3.6, 3.6, 10.0, 28), at(0, 5, 0), col("dfe6ef"), 2); b.add(Make.rod(3.68, 3.68, 6.6, 28), at(0, 5, 0), tone, 3); b.add(Make.ball(1.9, 18), at(0, 5, 3.0, Vector3(1, 1, 0.4)), col("fff1d6"), 3); for y: float in [0.1, 9.9]: b.add(Make.hoop(3.4, 3.85, 30), at(0, y, 0), col("dfe6ef"), 2)
		"jar":
			b.add(Make.rod(3.4, 3.4, 8.0, 26), at(0, 4, 0), tone, 1); b.add(Make.rod(3.7, 3.7, 1.8, 26), at(0, 8.8, 0), col("e5484d"), 0); b.add(Make.block(Vector3(3.6, 3.0, 0.3), 0.1, 1), at(0, 4, 3.35), col("fff1d6"), 3); b.add(Make.hoop(3.3, 3.75, 28), at(0, 7.9, 0), col("fff1d6"), 5)
		"shaker": b.add(Make.rod(1.9, 1.5, 6.4, 20), at(0, 3.2, 0), tone, 1); b.add(Make.ball(1.65, 20), at(0, 6.4, 0, Vector3(1, 0.8, 1)), col("dfe6ef"), 2); for i in 7: b.add(Make.ball(0.16, 6), at(cos(i) * 0.7, 7.55, sin(i) * 0.7), col("20202b"), 1)
		"fork": b.add(Make.block(Vector3(0.7, 9.0, 0.24), 0.1, 2), at(0, 4.5, 0), col("dfe6ef"), 2); b.add(Make.block(Vector3(2.4, 1.2, 0.26), 0.12, 2), at(0, 9.4, 0), col("dfe6ef"), 2); for i in 4: b.add(Make.block(Vector3(0.34, 3.4, 0.22), 0.1, 2), at(-0.95 + i * 0.63, 11.4, 0), col("dfe6ef"), 2)
		"lamp": b.add(Make.rod(0.08, 0.08, 40, 6), at(0, 26, 0), col("20202b"), 1); b.add(Make.rod(4.2, 1.0, 3.4, 26), at(0, 4.6, 0), tone, 2); b.add(Make.ball(1.6, 18), at(0, 2.9, 0), col("fff0b8"), 4)
		"box": b.add(Make.block(Vector3(8, 7, 8), 0.12, 1), at(0, 3.5, 0), tone, 3); b.add(Make.block(Vector3(8.06, 0.12, 1.3), 0.02, 1), at(0, 7.0, 0), col("f3e6bf"), 3); for s: int in [-1, 1]: b.add(Make.block(Vector3(0.06, 2.2, 1.3), 0.02, 1), at(s * 4.0, 5.9, 0), col("f3e6bf"), 3); b.add(Make.block(Vector3(8, 0.14, 3.4), 0.04, 1), at(0, 7.6, s * 5.2, Vector3.ONE, Vector3(s * 0.5, 0, 0)), tone.lightened(0.08), 3)
		"pillar": b.add(Make.block(Vector3(8, 7, 8), 0.12, 1), at(0, 3.5, 0), tone, 3); b.add(Make.block(Vector3(8.06, 1.2, 8.06), 0.02, 1), at(0, 4.6, 0), col("f3e6bf"), 3)
		"cactus": b.add(Make.block(Vector3(1.1, 5.2, 0.4), 0.2, 2), at(0, 2.6, 0), tone, 3); for s: int in [-1, 1]: b.add(Make.block(Vector3(1.6, 0.8, 0.4), 0.2, 2), at(s * 1.1, 2.4 + s * 0.5, 0), tone, 3); b.add(Make.block(Vector3(0.8, 2.0, 0.4), 0.2, 2), at(s * 1.7, 3.2 + s * 0.5, 0), tone, 3); b.add(Make.block(Vector3(0.4, 4.6, 1.2), 0.2, 2), at(0, 2.3, 0), tone.darkened(0.12), 3); b.add(Make.ball(0.4, 10), at(0, 5.3, 0.1), col("ff5d8f"), 0)
		"tubes": for i in 3: b.add(Make.rod(1.3, 1.3, 5.0 + i * 2.2, 22), at(-2.4 + i * 2.4, 2.5 + i * 1.1, (i % 2) * 1.6), tone.lightened(i * 0.05), 3); b.add(Make.rod(1.05, 1.05, 0.1, 22), at(-2.4 + i * 2.4, 5.0 + i * 2.2 + 0.0, (i % 2) * 1.6), col("5b3a2c"), 3)
		"pole": b.add(Make.rod(0.10, 0.08, 4.2, 8), at(0, 1.2, 0), col("5a4a86"), 3); b.add(Make.ball(0.3, 12), at(0, 3.4, 0), tone, 4)
		"star": b.add(Make.cut(points(5, 1.6, 0.75), 0.5), at(0, 0, -0.25), tone, 4); b.add(Make.rod(0.03, 0.03, 60, 5), at(0, 31, 0), col("8f86c9"), 5)
		"cloud": for k in 7: b.add(Make.ball(1.0, 12), at(-3.0 + k, 0.5 * sin(k * 1.3) + (0.7 if k in [2, 3, 4] else 0.0), 0.3 * cos(k * 2.0), Vector3.ONE * (0.9 + 0.8 * sin((k + 1) / 8.0 * PI))), tone, 0)
		"arch":
			for s: int in [-1, 1]: b.add(Make.rod(0.75, 0.75, 8.0, 6), at(s * 9.4, 4, 0), col("ffc53d"), 1); b.add(Make.rod(0.75, 0.05, 1.7, 6), at(s * 9.4, 8.85, 0), col("ecc890"), 3); b.add(Make.rod(0.8, 0.8, 0.8, 16), at(s * 9.4, 0.4, 0), col("ff8fb0"), 0)
			b.add(Make.block(Vector3(18.0, 2.3, 0.6), 0.2, 2), at(0, 6.9, 0), col("fff1d6"), 0); for i in 27: b.add(Make.block(Vector3(0.62, 0.62, 0.66), 0.04, 1), at(-8.45 + i * 0.65, 7.55 if i % 2 else 6.25, 0), col("20202b"), 0)
		"bunting": for i in 9: b.add(Make.cut(PackedVector2Array([Vector2(-0.6, 0), Vector2(0.6, 0), Vector2(0, -1.3)]), 0.06), at(-7.6 + i * 1.9, -1.1 * (1.0 - pow((i - 4) / 4.0, 2.0)), 0), [col("ff5d8f"), col("ffc53d"), col("3fa7f0"), col("58c04c")][i % 4], 0)
		"yarn": b.add(Make.ball(1.0, 22), at(0, 0, 0), tone, 5); for i in 7: b.add(Make.hoop(0.97, 1.05, 30), at(0, 0, 0, Vector3.ONE, Vector3(i * 0.7, i * 1.3, i * 0.4)), tone.lightened(0.1 * (i % 3)), 5)
		"mouse":
			b.add(Make.ball(1.0, 20), at(0, -0.1, 0, Vector3(0.75, 0.8, 1.05)), tone, 0); for s: int in [-1, 1]: b.add(Make.ball(0.34, 12), at(s * 0.42, 0.62, 0.45, Vector3(1, 1, 0.4)), col("ff9fb8"), 0); b.add(Make.ball(0.09, 8), at(s * 0.26, 0.22, 0.90), col("17171f"), 1)
			b.add(Make.ball(0.13, 8), at(0, 0.0, 1.06), col("ff7f9f"), 0); b.add(Make.rod(0.05, 0.05, 0.5, 8), at(0, 0.5, -0.85, Vector3.ONE, Vector3(-0.7, 0, 0)), col("ffc53d"), 2); for s: int in [-1, 1]: b.add(Make.hoop(0.08, 0.2, 14), at(s * 0.18, 0.82, -1.05, Vector3.ONE, Vector3(0.9, 0, 0)), col("ffc53d"), 2)
		"biscuit": b.add(Make.rod(1.0, 1.0, 0.3, 26), at(0, 0, 0, Vector3.ONE, Vector3(PI / 2, 0, 0)), tone, 0); for i in 9: b.add(Make.ball(0.12, 8), at(cos(i * 2.4) * (0.2 + 0.07 * i), sin(i * 2.4) * (0.2 + 0.07 * i), 0.15), col("5b3322"), 1); b.add(Make.ball(0.12, 8), at(cos(i * 2.4 + 1.0) * (0.2 + 0.07 * i), sin(i * 2.4 + 1.0) * (0.2 + 0.07 * i), -0.15), col("5b3322"), 1)
		"tube": b.add(Make.rod(0.95, 0.95, 2.2, 24), at(0, 0, 0, Vector3.ONE, Vector3(0, 0, PI / 2)), tone, 3); for s: int in [-1, 1]: b.add(Make.rod(0.74, 0.74, 0.04, 24), at(s * 1.1, 0, 0, Vector3.ONE, Vector3(0, 0, PI / 2)), col("5b3a2c"), 3)
		"parcel": # what the items come in
			b.add(Make.block(Vector3(1.15, 1.15, 1.15), 0.10, 2), at(0, 0, 0), tone, 0); b.add(Make.block(Vector3(1.19, 1.19, 0.24), 0.05, 1), at(0, 0, 0), col("fff1d6"), 5); b.add(Make.block(Vector3(0.24, 1.19, 1.19), 0.05, 1), at(0, 0, 0), col("fff1d6"), 5); for s: int in [-1, 1]: b.add(Make.ball(0.22, 10), at(s * 0.2, 0.68, 0, Vector3(1.2, 0.7, 0.6), Vector3(0, 0, s * 0.4)), col("fff1d6"), 0)
		"coin": b.add(Make.rod(0.42, 0.42, 0.12, 22), at(0, 0, 0, Vector3.ONE, Vector3(PI / 2, 0, 0)), tone, 1); b.add(Make.hoop(0.32, 0.45, 22), at(0, 0, 0, Vector3(1, 1.5, 1), Vector3(PI / 2, 0, 0)), tone.lightened(0.25), 1); for i in 4: b.add(Make.ball(0.06, 6), at(cos(i * PI / 2 + 0.8) * 0.14, sin(i * PI / 2 + 0.8) * 0.14, 0, Vector3(1, 1, 1.4)), col("7a4a12"), 1)
		"fizz": can(b, 0.0, 1.0)
		"fizz3": for i in 3: can(b, (i - 1) * 0.62, 0.82)
		"wrap": b.add(Make.block(Vector3(1.5, 1.5, 0.08), 0.1, 2), at(0, 0, 0), col("9fdcff"), 1); for i in 16: b.add(Make.ball(0.16, 12), at(-0.54 + (i % 4) * 0.36, -0.54 + (i / 4) * 0.36, 0.06, Vector3(1, 1, 0.7)), col("d9f4ff"), 1)
		"gold":
			for y: float in [-0.55, 0.55]: b.add(Make.rod(0.62, 0.62, 0.2, 24), at(0, y, 0), col("d9a566"), 3)
			b.add(Make.rod(0.46, 0.46, 0.95, 24), at(0, 0, 0), col("ffc21f"), 2); for i in 7: b.add(Make.hoop(0.42, 0.53, 24), at(0, -0.42 + i * 0.14, 0), col("ffd84a"), 2)
		"wash":
			b.add(Make.block(Vector3(1.4, 1.5, 0.9), 0.14, 3), at(0, 0, 0), col("f7fbff"), 1); b.add(Make.hoop(0.36, 0.54, 26), at(0, -0.12, 0.45, Vector3.ONE, Vector3(PI / 2, 0, 0)), col("c9d2dc"), 2); b.add(Make.rod(0.40, 0.40, 0.06, 24), at(0, -0.12, 0.46, Vector3.ONE, Vector3(PI / 2, 0, 0)), col("ff5a4a"), 4)
			for i in 3: b.add(Make.ball(0.09, 10), at(-0.45 + i * 0.26, 0.58, 0.46), [col("e5484d"), col("ffc53d"), col("3fa7f0")][i], 1)
		"buttons": for i in 2: b.add(Make.rod(0.5, 0.5, 0.18, 26), at(-0.3 + i * 0.6, 0.18 - i * 0.36, i * 0.2, Vector3.ONE, Vector3(PI / 2, 0, 0)), [col("ffc53d"), col("ff5d8f")][i], 1); b.add(Make.hoop(0.38, 0.54, 26), at(-0.3 + i * 0.6, 0.18 - i * 0.36, 0.06 + i * 0.2, Vector3.ONE, Vector3(PI / 2, 0, 0)), [col("ffd97a"), col("ff94b6")][i], 1); for j in 4: b.add(Make.ball(0.075, 8), at(-0.3 + i * 0.6 + cos(j * PI / 2 + 0.8) * 0.17, 0.18 - i * 0.36 + sin(j * PI / 2 + 0.8) * 0.17, 0.10 + i * 0.2), col("4a2f1a"), 1)
		"marbles": for i in 5: b.add(Make.ball(0.24, 12), at(cos(i * 1.3) * 0.5 * (1 if i else 0), 0.24, sin(i * 1.3) * 0.5 * (1 if i else 0)), [col("3fa7f0"), col("ff5d8f"), col("58c04c"), col("ffc53d"), col("7a5cff")][i], 1)
		"plane":
			for s: int in [-1, 1]: wing(b, [Vector3(0, 0.05, 0.9), Vector3(s * 0.7, 0.16, -0.7), Vector3(0, 0.05, -0.7)], [col("ffffff"), col("d5e6ff")][(s + 1) / 2]); wing(b, [Vector3(0, 0.05, 0.9), Vector3(s * 0.03, -0.3, -0.7), Vector3(0, 0.05, -0.7)], col("5aa0e8"))
		"needle": b.add(Make.rod(0.02, 0.13, 3.0, 12), at(0, 0, 0, Vector3.ONE, Vector3(-PI / 2, 0, 0)), col("e9eef4"), 2); b.add(Make.hoop(0.12, 0.24, 14), at(0, 0, -1.6, Vector3(1, 1, 1.6), Vector3(0, 0, PI / 2)), col("e9eef4"), 2); b.add(Make.pill(0.05, 1.6), at(0, 0.0, -2.5, Vector3.ONE, Vector3(PI / 2, 0, 0)), col("ff3d5a"), 4)
	return b.done()
static func points(n: int, a: float, c: float) -> PackedVector2Array:
	var o := PackedVector2Array()
	for i in n * 2: o.append(Vector2(sin(i * PI / n), cos(i * PI / n)) * (a if i % 2 == 0 else c))
	return o
# Seen from both sides.
static func wing(b: RefCounted, p: Array, c: Color) -> void:
	var n: Vector3 = (p[1] - p[0]).cross(p[2] - p[0]).normalized()
	for side: int in [1, -1]:
		var from: int = b.v.size()
		for q: Vector3 in p: b.v.append(q); b.n.append(n * side); b.c.append(c); b.m.append(Vector2(3, 0))
		b.idx.append_array(PackedInt32Array([from, from + 2, from + 1] if side > 0 else [from, from + 1, from + 2]))
static func can(b: RefCounted, x: float, s: float) -> void:
	b.add(Make.rod(0.38 * s, 0.38 * s, 1.15 * s, 22), at(x, 0, 0), col("ff4f5e"), 2)
	b.add(Make.rod(0.385 * s, 0.385 * s, 0.34 * s, 22), at(x, 0, 0), col("fff1d6"), 1)
	for q: int in [-1, 1]: b.add(Make.rod(0.38 * s if q > 0 else 0.29 * s, 0.29 * s if q > 0 else 0.38 * s, 0.12 * s, 22), at(x, q * 0.63 * s, 0), col("dfe6ef"), 2)
	for i in 5: b.add(Make.ball(0.07 * s, 8), at(x + sin(i * 2.4) * 0.22 * s, (0.86 + 0.1 * i) * s, cos(i * 2.4) * 0.12), col("bfeaff"), 1)
