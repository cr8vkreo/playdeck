extends RefCounted
# What stands beside the road. Each is one mesh, made once and planted many times.
const Make := preload("make.gd")
const Kit := preload("kit.gd")
static func at(x: float, y: float, z: float, s := Vector3.ONE, t := Vector3.ZERO) -> Transform3D: return Make.at(Vector3(x, y, z), s, t)
static func col(h: String) -> Color: return Color(h)
static func mesh(id: String, tone := Color.WHITE) -> ArrayMesh:
	var b := Make.new()
	match id:
		"mug":
			b.add(Make.rod(5.0, 5.4, 12.0, 30), at(0, 6, 0), tone, 1); b.add(Make.hoop(4.9, 5.7, 34), at(0, 12, 0), tone.lightened(0.2), 1); b.add(Make.rod(4.9, 4.9, 0.3, 30), at(0, 11.4, 0), col("3a2015"), 1); b.add(Make.hoop(2.0, 3.0, 26), at(6.0, 6.2, 0, Vector3.ONE, Vector3(PI / 2, 0, 0)), tone, 1); b.add(Make.rod(5.12, 5.24, 2.4, 30), at(0, 6.2, 0), col("fff1d6"), 1)
		"shaker": b.add(Make.rod(1.9, 1.5, 6.4, 20), at(0, 3.2, 0), tone, 1); b.add(Make.ball(1.65, 20), at(0, 6.4, 0, Vector3(1, 0.8, 1)), col("dfe6ef"), 2); for i in 7: b.add(Make.ball(0.16, 6), at(cos(i) * 0.7, 7.55, sin(i) * 0.7), col("20202b"), 1)
		"fork": b.add(Make.block(Vector3(0.7, 9.0, 0.24), 0.1, 2), at(0, 4.5, 0), col("dfe6ef"), 2); b.add(Make.block(Vector3(2.4, 1.2, 0.26), 0.12, 2), at(0, 9.4, 0), col("dfe6ef"), 2); for i in 4: b.add(Make.block(Vector3(0.34, 3.4, 0.22), 0.1, 2), at(-0.95 + i * 0.63, 11.4, 0), col("dfe6ef"), 2)
		"pole": b.add(Make.rod(0.10, 0.08, 4.2, 8), at(0, 1.2, 0), col("5a4a86"), 3); b.add(Make.ball(0.3, 12), at(0, 3.4, 0), tone, 4)
		# ---- the skatepark
		"palm":
			var top := Vector3.ZERO
			for i in 7:
				var a := Vector3(0.10 * i * i * 0.36, i * 1.15, 0)
				var c := Vector3(0.10 * (i + 1) * (i + 1) * 0.36, (i + 1) * 1.15, 0)
				b.add(Make.rod(0.36 - i * 0.026, 0.30 - i * 0.026, 1.22, 9), at((a.x + c.x) * 0.5, (a.y + c.y) * 0.5, 0, Vector3.ONE, Vector3(0, 0, -(c.x - a.x) / 1.15)), col("5a3a3c") if i % 2 else col("6a4644"), 6)
				top = c
			for i in 9:
				var w := i * TAU / 9.0 + 0.2
				var f := Vector3(cos(w), 0, sin(w))
				var r := Vector3(-f.z, 0, f.x)
				for q in 4:
					var u0 := q / 4.0
					var u1 := (q + 1) / 4.0
					var p0 := top + f * 3.1 * u0 + Vector3.UP * (0.9 * sin(u0 * 2.6) - 1.9 * u0 * u0)
					var p1 := top + f * 3.1 * u1 + Vector3.UP * (0.9 * sin(u1 * 2.6) - 1.9 * u1 * u1)
					var w0 := 0.62 * sin(u0 * 2.7 + 0.35)
					var w1 := 0.62 * sin(u1 * 2.7 + 0.35) if q < 3 else 0.02
					var g := tone.lightened(0.10 * u1) if i % 2 else tone.darkened(0.12)
					for o: int in [-1, 1]:
						wing(b, [p0, p1, p0 + r * o * w0 + Vector3.DOWN * w0 * 0.45], g)
						wing(b, [p1, p1 + r * o * w1 + Vector3.DOWN * w1 * 0.45, p0 + r * o * w0 + Vector3.DOWN * w0 * 0.45], g.darkened(0.10))
			for i in 3: b.add(Make.ball(0.26, 9), at(top.x + cos(i * 2.1) * 0.34, top.y - 0.25, sin(i * 2.1) * 0.34), col("4a2a1c"), 1)
		"spray": # a spray can, big as a house
			b.add(Make.rod(1.5, 1.5, 6.0, 26), at(0, 3.1, 0), tone, 1); b.add(Make.rod(1.53, 1.53, 1.5, 26), at(0, 2.7, 0), col("14101f"), 1); b.add(Make.rod(1.53, 1.53, 0.22, 26), at(0, 3.75, 0), col("f6f1e8"), 1); b.add(Make.rod(1.53, 1.53, 0.22, 26), at(0, 1.65, 0), col("f6f1e8"), 1)
			for y: float in [0.1, 6.1]: b.add(Make.hoop(1.38, 1.62, 28), at(0, y, 0), col("cfd6e6"), 2)
			b.add(Make.rod(1.42, 0.62, 0.8, 26), at(0, 6.5, 0), col("cfd6e6"), 2); b.add(Make.rod(0.52, 0.48, 0.8, 18), at(0, 7.25, 0), col("f6f1e8"), 1); b.add(Make.ball(0.12, 8), at(0, 7.35, 0.47), col("14101f"), 1)
			for i in 5: b.add(Make.rod(0.10, 0.10, 0.5 + (i * 7 % 4) * 0.35, 7), at(cos(i * 0.5 - 0.4) * 1.52, 5.6 - (i * 7 % 4) * 0.17, sin(i * 0.5 - 0.4) * 1.52), tone.lightened(0.25), 1)
		"street": # a lamp that is already on
			b.add(Make.rod(0.16, 0.10, 8.0, 8), at(0, 4, 0), col("241a38"), 2); b.add(Make.rod(0.34, 0.24, 0.7, 8), at(0, 0.35, 0), col("241a38"), 2)
			b.add(Make.rod(0.07, 0.07, 2.2, 7), at(0, 8.0, 1.0, Vector3.ONE, Vector3(PI / 2 - 0.12, 0, 0)), col("241a38"), 2); b.add(Make.block(Vector3(0.5, 0.16, 1.0), 0.06, 1), at(0, 8.12, 2.2), col("241a38"), 2); b.add(Make.block(Vector3(0.40, 0.08, 0.86), 0.03, 1), at(0, 8.02, 2.2), tone, 7)
		"cone":
			b.add(Make.block(Vector3(0.95, 0.10, 0.95), 0.03, 1), at(0, 0.05, 0), col("1c1628"), 1); b.add(Make.rod(0.34, 0.07, 1.1, 14), at(0, 0.62, 0), col("ff5a14"), 1); b.add(Make.rod(0.262, 0.205, 0.24, 14), at(0, 0.62, 0), col("f6f1e8"), 1)
		"slab": # a wall to paint on; the paint comes from world.gd
			b.add(Make.block(Vector3(12.4, 6.4, 0.8), 0.06, 1), at(0, 3.0, 0), col("5a5068"), 6); b.add(Make.block(Vector3(12.8, 0.35, 1.1), 0.05, 1), at(0, 6.3, 0), col("3a3248"), 6)
		"board": # the same, on two legs, for whoever pays
			b.add(Make.block(Vector3(12.6, 6.6, 0.35), 0.05, 1), at(0, 8.6, 0), col("1c1430"), 2); for q: int in [-1, 1]: b.add(Make.rod(0.22, 0.22, 6.0, 8), at(q * 4.2, 2.6, -0.1), col("3a3248"), 2)
			for q in 4: b.add(Make.rod(0.05, 0.05, 1.3, 5), at(-4.5 + q * 3.0, 12.2, 0.6, Vector3.ONE, Vector3(PI / 2, 0, 0)), col("3a3248"), 2); b.add(Make.block(Vector3(0.7, 0.14, 0.3), 0.05, 1), at(-4.5 + q * 3.0, 12.15, 1.25), col("fff0c0"), 7)
		"quarter": # a quarter pipe, with its rail
			for i in 8:
				var a := i / 8.0 * PI / 2
				var c := (i + 1) / 8.0 * PI / 2
				var p0 := Vector3(0, 3.4 * (1.0 - cos(a)), -3.4 * sin(a))
				var p1 := Vector3(0, 3.4 * (1.0 - cos(c)), -3.4 * sin(c))
				var m := (p0 + p1) * 0.5
				b.add(Make.block(Vector3(8.0, 0.16, p0.distance_to(p1) + 0.05), 0.02, 1), at(0, m.y, m.z, Vector3.ONE, Vector3(atan2(p1.y - p0.y, p0.z - p1.z), 0, 0)), tone if i % 4 == 3 else col("6a6076"), 6)
				for o: int in [-1, 1]: b.add(BoxMesh.new(), at(o * 3.95, m.y * 0.5, m.z, Vector3(0.12, maxf(0.05, m.y), 0.5)), col("2e2640"), 6)
			b.add(Make.block(Vector3(8.0, 0.24, 2.0), 0.04, 1), at(0, 3.36, -4.4), col("4a4260"), 6); b.add(Make.rod(0.09, 0.09, 8.0, 8), at(0, 3.5, -3.45, Vector3.ONE, Vector3(0, 0, PI / 2)), col("dfe6f5"), 2); b.add(Make.block(Vector3(8.0, 3.3, 0.14), 0.02, 1), at(0, 1.65, -5.35), col("2e2640"), 6)
			b.add(Make.rod(0.06, 0.06, 8.0, 7), at(0, 4.6, -5.3, Vector3.ONE, Vector3(0, 0, PI / 2)), col("ffb21a"), 2); for i in 5: b.add(Make.rod(0.05, 0.05, 1.2, 6), at(-3.9 + i * 1.95, 4.0, -5.3), col("ffb21a"), 2)
		"stack": # speakers, piled up
			for i in 3:
				var y := 1.25 + i * 2.55
				b.add(Make.block(Vector3(2.7 - i * 0.2, 2.5, 2.0), 0.10, 1), at(0, y, 0), col("17112a"), 1); b.add(Make.hoop(0.78, 1.02, 24), at(0, y, 1.0, Vector3.ONE, Vector3(PI / 2, 0, 0)), tone, 7 if i == 1 else 2)
				b.add(Make.rod(0.80, 0.80, 0.08, 24), at(0, y, 1.0, Vector3.ONE, Vector3(PI / 2, 0, 0)), col("2c2444"), 1); b.add(Make.ball(0.34, 14), at(0, y, 1.0, Vector3(1, 1, 0.6)), col("cfd6e6"), 2)
		"jersey": # the wall beside the road
			b.add(Make.block(Vector3(0.62, 0.42, 3.0), 0.06, 1), at(0, 0.10, 0), col("4c4460"), 6); b.add(Make.block(Vector3(0.34, 0.95, 3.0), 0.06, 1), at(0, 0.62, 0), tone, 6); b.add(Make.block(Vector3(0.36, 0.20, 3.0), 0.05, 1), at(0, 0.99, 0), col("f6f1e8"), 6)
		"wire": # across the road, with somebody's shoes on it
			for i in 12:
				var x := -9.2 + i * 1.533 + 0.77
				var y := -1.1 * (1.0 - pow((i - 5.5) / 5.5, 2.0))
				var y1 := -1.1 * (1.0 - pow((i + 0.5 - 5.5) / 5.5, 2.0))
				b.add(Make.rod(0.035, 0.035, 1.56, 5), at(x, y, 0, Vector3.ONE, Vector3(0, 0, PI / 2 + (y1 - y) * 1.2)), col("120a26"), 1)
				if i % 2 == 0: b.add(Make.ball(0.16, 9), at(x, y - 0.22, 0), [col("ffb21a"), col("ff5a14"), col("17c3b2")][i / 2 % 3], 7)
		"tuft": for i in 7: wing(b, [Vector3(cos(i * 0.9) * 0.4, 0, sin(i * 0.9) * 0.4), Vector3(cos(i * 0.9 + 0.5) * 0.4, 0, sin(i * 0.9 + 0.5) * 0.4), Vector3(cos(i * 0.9 + 0.2) * (0.7 + 0.1 * (i % 3)), 0.9 + 0.35 * (i % 3), sin(i * 0.9 + 0.2) * (0.7 + 0.1 * (i % 3)))], tone.lightened(0.05 * (i % 3)))
		# ---- the diner
		"soda":
			b.add(Make.rod(3.6, 3.6, 9.4, 28), at(0, 5, 0), tone, 2); b.add(Make.rod(3.64, 3.64, 1.0, 28), at(0, 6.9, 0), col("f6f1e8"), 1); b.add(Make.rod(3.64, 3.64, 0.35, 28), at(0, 5.9, 0), col("f6f1e8"), 1); b.add(Make.rod(3.64, 3.64, 2.2, 28), at(0, 3.0, 0), col("14101f"), 1)
			for q: int in [0, 1]: b.add(Make.rod(3.0 if q == 0 else 3.6, 3.6 if q == 0 else 2.9, 0.5, 28), at(0, 0.1 + q * 9.8, 0), col("cfd6e6"), 2)
			b.add(Make.hoop(2.6, 2.95, 28), at(0, 10.1, 0), col("cfd6e6"), 2); b.add(Make.hoop(0.35, 0.75, 14), at(0, 10.2, 0.7), col("e8edf8"), 2)
		"sauce": # hot sauce, and it means it
			b.add(Make.rod(2.1, 2.1, 7.0, 22), at(0, 3.5, 0), tone, 1); b.add(Make.rod(2.1, 0.75, 2.2, 22), at(0, 8.1, 0), tone, 1); b.add(Make.rod(0.75, 0.70, 1.8, 16), at(0, 10.1, 0), tone, 1); b.add(Make.rod(0.95, 0.85, 1.6, 16), at(0, 11.4, 0), col("1f8a3a"), 1)
			b.add(Make.rod(2.14, 2.14, 3.4, 22), at(0, 3.6, 0), col("14101f"), 1); for q: float in [2.0, 5.2]: b.add(Make.rod(2.17, 2.17, 0.24, 22), at(0, q, 0), col("ffb21a"), 1)
			for i in 3: b.add(Make.cut(flame(1.15), 0.06), at(sin(i * TAU / 3) * 2.13, 2.5, cos(i * TAU / 3) * 2.13, Vector3.ONE, Vector3(0, i * TAU / 3, 0)), col("ff5a14"), 7); b.add(Make.cut(flame(0.62), 0.08), at(sin(i * TAU / 3) * 2.17, 2.6, cos(i * TAU / 3) * 2.17, Vector3.ONE, Vector3(0, i * TAU / 3, 0)), col("ffd23a"), 7)
		"stool":
			b.add(Make.rod(2.6, 2.6, 0.4, 26), at(0, 0.2, 0), col("cfd6e6"), 2); b.add(Make.rod(0.45, 0.45, 9.0, 14), at(0, 4.7, 0), col("e8edf8"), 2); b.add(Make.hoop(1.8, 2.1, 26), at(0, 3.0, 0), col("e8edf8"), 2); b.add(Make.rod(3.0, 3.0, 0.7, 28), at(0, 9.3, 0), col("e8edf8"), 2); b.add(Make.ball(3.0, 26), at(0, 9.8, 0, Vector3(1, 0.36, 1)), tone, 1)
		"jukebox":
			b.add(Make.block(Vector3(5.4, 6.4, 3.0), 0.25, 2), at(0, 3.2, 0), col("3a1424"), 1); b.add(Make.rod(2.7, 2.7, 3.0, 30), at(0, 6.4, 0, Vector3.ONE, Vector3(PI / 2, 0, 0)), col("3a1424"), 1)
			for i in 3:
				var r := 2.55 - i * 0.34
				var c := [col("ff2f3c"), col("ffb21a"), col("14e0cc")][i] as Color
				for q in 14:
					var a := PI * (q + 0.5) / 14.0
					b.add(Make.rod(0.11, 0.11, r * PI / 14.0 * 1.06, 7), at(cos(a) * r, 6.4 + sin(a) * r, 1.55, Vector3.ONE, Vector3(0, 0, a)), c, 7)
				for o: int in [-1, 1]: b.add(Make.rod(0.11, 0.11, 5.2, 7), at(o * r, 3.8, 1.55), c, 7)
			b.add(Make.rod(1.35, 1.35, 0.12, 28), at(0, 6.3, 1.5, Vector3.ONE, Vector3(PI / 2, 0, 0)), col("100c1a"), 1); b.add(Make.rod(0.45, 0.45, 0.16, 20), at(0, 6.3, 1.5, Vector3.ONE, Vector3(PI / 2, 0, 0)), col("ffb21a"), 1)
			b.add(Make.block(Vector3(3.0, 1.0, 0.3), 0.08, 1), at(0, 4.2, 1.5), col("f6e8c8"), 4); for i in 6: b.add(Make.rod(0.06, 0.06, 2.6, 6), at(-1.0 + i * 0.4, 1.9, 1.55), col("cfd6e6"), 2)
			b.add(Make.block(Vector3(5.8, 0.5, 3.4), 0.1, 1), at(0, 0.25, 0), col("cfd6e6"), 2)
		"ring": # a lamp of nothing but light
			b.add(Make.rod(0.06, 0.06, 40, 5), at(0, 24.6, 0), col("120a26"), 1); b.add(Make.hoop(2.9, 3.3, 34), at(0, 4.6, 0), tone, 7); b.add(Make.hoop(1.7, 1.95, 28), at(0, 4.1, 0), col("fff0c8"), 7)
			for i in 3: b.add(Make.rod(0.04, 0.04, 3.2, 5), at(cos(i * TAU / 3) * 1.55, 4.7, sin(i * TAU / 3) * 1.55, Vector3.ONE, Vector3(sin(i * TAU / 3) * 1.45, 0, -cos(i * TAU / 3) * 1.45)), col("241a38"), 2)
		"rail":
			b.add(Make.block(Vector3(0.42, 0.78, 3.04), 0.16, 2), at(0, 0.34, 0), col("a01420"), 1); b.add(Make.rod(0.07, 0.07, 3.06, 8), at(0, 1.02, 0, Vector3.ONE, Vector3(PI / 2, 0, 0)), tone, 7); for q: int in [-1, 1]: b.add(Make.rod(0.09, 0.09, 0.95, 8), at(0, 0.62, q * 1.45), col("e8edf8"), 2)
			for y: float in [-0.02, 0.70]: b.add(Make.block(Vector3(0.46, 0.09, 3.04), 0.03, 1), at(0, y, 0), col("e8edf8"), 2)
		"leg": b.add(Make.rod(1.5, 1.5, 10.0, 18), at(0, 5, 0), col("9aa4bc"), 2); for y: float in [0.3, 9.7]: b.add(Make.rod(2.4, 2.4, 0.6, 20), at(0, y, 0), col("e8edf8"), 2)
		# ---- the canyon
		"spire": # layer upon layer, the soft ones worn away
			var y := -1.5
			for i in 9:
				var h := 1.5 + 0.9 * absf(sin(i * 2.7))
				var r := (4.3 - i * 0.30) * (1.0 if i % 2 == 0 else 0.80) + 0.25 * sin(i * 4.1)
				b.add(Make.rod(r * 1.06, r * 0.94, h, 9), at(sin(i * 1.3) * 0.35, y + h * 0.5, cos(i * 1.9) * 0.35, Vector3(1, 1, 0.86), Vector3(0, i * 0.23, 0.02 * sin(i * 3.0))), (tone if i % 2 == 0 else tone.darkened(0.34)).lerp(Color("d8773a"), 0.05 * i), 6)
				y += h
			b.add(Make.ball(2.3, 9), at(0.3, y + 0.1, 0, Vector3(1.05, 0.42, 0.9), Vector3(0, 0.4, 0.1)), tone.lerp(Color("d8773a"), 0.4), 6)
		"rock": for i in 4: b.add(Make.ball(1.0, 7), at(cos(i * 1.9) * 1.1, 0.5 + 0.2 * (i % 2), sin(i * 1.9) * 1.1, Vector3(1.5 - i * 0.15, 1.1 + 0.3 * (i % 2), 1.3), Vector3(i, i * 0.7, 0)), tone.darkened(0.08 * (i % 3)), 6)
		"tnt":
			b.add(Make.block(Vector3(6, 5, 6), 0.10, 1), at(0, 2.5, 0), col("8a4a22"), 3); for q in 4: b.add(Make.block(Vector3(6.1, 0.5, 0.3), 0.04, 1), at(0, 0.5 + (q % 2) * 4.0, 3.0 if q < 2 else -3.0), col("5a2c14"), 3); b.add(Make.block(Vector3(0.3, 0.5, 6.1), 0.04, 1), at(3.0 if q < 2 else -3.0, 0.5 + (q % 2) * 4.0, 0), col("5a2c14"), 3)
			for q: int in [-1, 1]: b.add(Make.block(Vector3(4.0, 2.2, 0.2), 0.05, 1), at(0, 2.5, q * 3.02), col("c8221a"), 1); word(b, "BOOM", 1.15, at(0, 2.5, q * 3.16, Vector3.ONE, Vector3(0, 0.0 if q > 0 else PI, 0)), col("fff4dc"), 1)
			for i in 5: b.add(Make.rod(0.42, 0.42, 3.0, 12), at(-1.7 + i * 0.86, 5.7, (i % 2) * 0.9 - 0.4, Vector3.ONE, Vector3(0.1 * (i - 2), 0, 0.12 * (i - 2))), col("e8252f"), 1); b.add(Make.rod(0.05, 0.05, 0.6, 5), at(-1.7 + i * 0.86 - 0.18 * (i - 2), 7.4, (i % 2) * 0.9 - 0.4 + 0.15 * (i - 2)), col("fff0c0"), 7)
		"bigone": # the good fireworks
			b.add(Make.rod(0.3, 0.3, 12.0, 8), at(-1.3, 6.0, 0), col("6a4424"), 3); b.add(Make.rod(1.2, 1.2, 6.5, 22), at(0, 8.4, 0), tone, 1); b.add(Make.rod(1.35, 0.03, 2.6, 22), at(0, 12.9, 0), col("ffb21a"), 1); for i in 3: b.add(Make.rod(1.23, 1.23, 0.5, 22), at(0, 6.4 + i * 1.7, 0), col("f6f1e8") if i != 1 else col("120a26"), 1)
			b.add(Make.rod(0.5, 1.0, 0.7, 16), at(0, 4.9, 0), col("120a26"), 1); b.add(Make.rod(0.06, 0.06, 1.6, 6), at(0.2, 4.1, 0, Vector3.ONE, Vector3(0, 0, 0.3)), col("fff0c0"), 7); for i in 3: b.add(Make.block(Vector3(0.12, 1.9, 1.3), 0.05, 1), at(sin(i * TAU / 3) * 1.6, 5.9, cos(i * TAU / 3) * 1.6, Vector3.ONE, Vector3(0, i * TAU / 3, 0)), col("ffb21a"), 1)
		"battery": # ready to go off
			b.add(Make.block(Vector3(6.2, 0.7, 3.4), 0.08, 1), at(0, 0.35, 0), col("4a2a18"), 3); for i in 8: b.add(Make.rod(0.55, 0.55, 4.0, 14), at(-2.2 + (i % 4) * 1.46, 2.6, -0.75 + (i / 4) * 1.5), [tone, col("ffb21a"), col("8a3cff"), col("17c3b2")][(i * 3 + i / 4) % 4], 1); b.add(Make.rod(0.42, 0.42, 0.06, 14), at(-2.2 + (i % 4) * 1.46, 4.6, -0.75 + (i / 4) * 1.5), col("120a26"), 1); b.add(Make.rod(0.57, 0.57, 0.4, 14), at(-2.2 + (i % 4) * 1.46, 3.4, -0.75 + (i / 4) * 1.5), col("f6f1e8"), 1)
		"cactus":
			b.add(Make.pill(0.62, 6.0), at(0, 2.9, 0), tone, 1); for q: int in [-1, 1]: b.add(Make.rod(0.36, 0.36, 1.4, 10), at(q * 0.95, 2.4 + q * 0.5, 0, Vector3.ONE, Vector3(0, 0, PI / 2)), tone, 1); b.add(Make.pill(0.38, 2.3), at(q * 1.6, 3.2 + q * 0.5, 0), tone, 1)
			for i in 6: for y in 4: b.add(Make.rod(0.03, 0.0, 0.3, 4), at(cos(i * TAU / 6) * 0.68, 1.2 + y * 1.15, sin(i * TAU / 6) * 0.68, Vector3.ONE, Vector3(sin(i * TAU / 6) * 1.5, 0, -cos(i * TAU / 6) * 1.5)), col("ffe0b0"), 1)
		"guard":
			b.add(Make.block(Vector3(0.14, 0.52, 3.04), 0.05, 1), at(0, 0.68, 0), col("ffb21a"), 1); for i in 3: b.add(Make.block(Vector3(0.17, 0.60, 0.42), 0.01, 1), at(0, 0.68, -1.0 + i, Vector3.ONE, Vector3(0.55, 0, 0)), col("14101f"), 1); b.add(Make.block(Vector3(0.26, 1.3, 0.24), 0.03, 1), at(0.0, 0.25, 0), col("4a3a44"), 2)
		"column": b.add(Make.block(Vector3(6.6, 7, 6.6), 0.4, 1), at(0, 3.5, 0), tone, 6); for y: float in [1.0, 5.8]: b.add(Make.block(Vector3(6.9, 0.6, 6.9), 0.08, 1), at(0, y, 0), col("3a2c38"), 2)
		# ---- over the start, everywhere on the ground
		"gate":
			for q: int in [-1, 1]:
				for x: int in [-1, 1]: for z: int in [-1, 1]: b.add(Make.rod(0.10, 0.10, 9.0, 7), at(q * 9.8 + x * 0.55, 4.5, z * 0.55), col("9aa4bc"), 2)
				for i in 6: b.add(Make.rod(0.05, 0.05, 1.9, 5), at(q * 9.8, 0.9 + i * 1.45, 0.55, Vector3.ONE, Vector3(0, 0, 0.72 if i % 2 else -0.72)), col("9aa4bc"), 2)
				b.add(Make.block(Vector3(1.7, 2.3, 1.4), 0.08, 1), at(q * 9.8, 2.2, 0.15), col("17112a"), 1); b.add(Make.hoop(0.46, 0.66, 20), at(q * 9.8, 2.3, 0.86, Vector3.ONE, Vector3(PI / 2, 0, 0)), tone, 7); b.add(Make.ball(0.26, 10), at(q * 9.8, 2.3, 0.84), col("cfd6e6"), 2)
			b.add(Make.block(Vector3(21.4, 1.9, 0.7), 0.08, 1), at(0, 8.2, 0), col("17112a"), 1); for y: float in [7.18, 9.22]: b.add(Make.rod(0.07, 0.07, 21.4, 7), at(0, y, 0.3, Vector3.ONE, Vector3(0, 0, PI / 2)), tone, 7); b.add(Make.rod(0.07, 0.07, 21.4, 7), at(0, y, -0.3, Vector3.ONE, Vector3(0, 0, PI / 2)), tone, 7)
			for q: int in [-1, 1]:
				word(b, "WHEELIES", 1.5, at(0, 8.2, q * 0.37, Vector3.ONE, Vector3(0, 0.0 if q > 0 else PI, 0)), col("ffd23a"), 7)
				for i in 8: for y in 3: for e: int in [-1, 1]: if (i + y) % 2 == 0: b.add(Make.block(Vector3(0.52, 0.52, 0.06), 0.01, 1), at(e * (6.6 + i * 0.52), 7.68 + y * 0.52, q * 0.36), col("f6f1e8"), 1)
		# ---- what rolls about
		"tyre": b.add(Make.hoop(0.52, 1.0, 26), at(0, 0, 0, Vector3(1, 1.5, 1), Vector3(PI / 2, 0, 0)), col("17121f"), 6); b.add(Make.rod(0.56, 0.56, 0.30, 20), at(0, 0, 0, Vector3.ONE, Vector3(PI / 2, 0, 0)), col("cfd6e6"), 2); for i in 5: b.add(Make.block(Vector3(0.18, 0.5, 0.36), 0.04, 1), at(sin(i * TAU / 5) * 0.28, cos(i * TAU / 5) * 0.28, 0, Vector3.ONE, Vector3(0, 0, -i * TAU / 5)), tone, 1)
		"donut":
			b.add(Make.hoop(0.32, 1.0, 26), at(0, 0, 0, Vector3(1, 1.1, 1), Vector3(PI / 2, 0, 0)), col("c8863c"), 1); for q: int in [-1, 1]: b.add(Make.hoop(0.36, 0.96, 26), at(0, 0, q * 0.09, Vector3(1, 0.95, 1), Vector3(PI / 2, 0, 0)), tone, 1); for i in 14: b.add(Make.pill(0.035, 0.18), at(cos(i * 2.4) * (0.5 + 0.03 * (i % 6)), sin(i * 2.4) * (0.5 + 0.03 * (i % 6)), q * 0.40, Vector3.ONE, Vector3(0, 0, i * 1.3)), [col("ffb21a"), col("17c3b2"), col("f6f1e8"), col("ff4a1c")][i % 4], 1)
		"skate": # one roller skate on its way to table nine
			b.add(Make.block(Vector3(0.62, 0.14, 1.7), 0.05, 1), at(0, -0.38, 0), col("cfd6e6"), 2); b.add(Make.ball(0.5, 16), at(0, -0.08, 0.42, Vector3(0.70, 0.62, 1.05)), tone, 1); b.add(Make.rod(0.38, 0.33, 1.1, 16), at(0, 0.28, -0.42), tone, 1); b.add(Make.ball(0.5, 14), at(0, -0.10, -0.35, Vector3(0.72, 0.55, 0.9)), tone, 1); b.add(Make.hoop(0.27, 0.43, 18), at(0, 0.82, -0.42), col("f6f1e8"), 1)
			for i in 4: b.add(Make.rod(0.03, 0.03, 0.5, 5), at(0, 0.14 + i * 0.13, 0.12 - i * 0.05, Vector3.ONE, Vector3(0, 0, PI / 2 + (0.35 if i % 2 else -0.35))), col("f6f1e8"), 1)
			for q in 4: b.add(Make.rod(0.25, 0.25, 0.2, 16), at((q % 2) * 0.62 - 0.31, -0.62, 0.5 if q < 2 else -0.5, Vector3.ONE, Vector3(0, 0, PI / 2)), col("ffb21a"), 1)
		"barrel":
			b.add(Make.rod(0.92, 0.92, 2.2, 24), at(0, 0, 0, Vector3.ONE, Vector3(0, 0, PI / 2)), tone, 1); for q: float in [-1.0, -0.36, 0.36, 1.0]: b.add(Make.hoop(0.86, 1.0, 24), at(q, 0, 0, Vector3.ONE, Vector3(0, 0, PI / 2)), col("3a3444"), 2)
			for q: int in [-1, 1]: b.add(Make.rod(0.8, 0.8, 0.05, 22), at(q * 1.1, 0, 0, Vector3.ONE, Vector3(0, 0, PI / 2)), col("ffb21a"), 1)
			for i in 3: b.add(Make.cut(flame(0.55), 0.05), at(0, cos(i * TAU / 3) * 0.92, sin(i * TAU / 3) * 0.92, Vector3.ONE, Vector3(-PI / 2 + i * TAU / 3, 0, 0)), col("ffd23a"), 7)
		# ---- what comes out of the boxes
		"yarn": # the Eight Ball
			b.add(Make.ball(1.0, 26), at(0, 0, 0), col("0c0a14"), 1); for q: int in [-1, 1]: b.add(Make.rod(0.5, 0.5, 0.06, 22), at(0, 0, q * 0.90, Vector3.ONE, Vector3(PI / 2, 0, 0)), col("f6f1e8"), 1); word(b, "8", 0.62, at(0, 0, q * 0.93, Vector3.ONE, Vector3(0, 0.0 if q > 0 else PI, 0)), col("0c0a14"), 1)
		"star": b.add(Make.cut(points(5, 1.6, 0.75), 0.5), at(0, 0, -0.25), tone, 4); b.add(Make.rod(0.03, 0.03, 60, 5), at(0, 31, 0), col("8f86c9"), 5)
		"cloud": for k in 7: b.add(Make.ball(1.0, 12), at(-3.0 + k, 0.5 * sin(k * 1.3) + (0.7 if k in [2, 3, 4] else 0.0), 0.3 * cos(k * 2.0), Vector3.ONE * (0.9 + 0.8 * sin((k + 1) / 8.0 * PI))), tone, 0)
		"arch":
			for s: int in [-1, 1]: b.add(Make.rod(0.75, 0.75, 8.0, 6), at(s * 9.4, 4, 0), col("ffc53d"), 1); b.add(Make.rod(0.75, 0.05, 1.7, 6), at(s * 9.4, 8.85, 0), col("ecc890"), 3); b.add(Make.rod(0.8, 0.8, 0.8, 16), at(s * 9.4, 0.4, 0), col("ff8fb0"), 0)
			b.add(Make.block(Vector3(18.0, 2.3, 0.6), 0.2, 2), at(0, 6.9, 0), col("fff1d6"), 0); for i in 27: b.add(Make.block(Vector3(0.62, 0.62, 0.66), 0.04, 1), at(-8.45 + i * 0.65, 7.55 if i % 2 else 6.25, 0), col("20202b"), 0)
		"bunting": for i in 9: b.add(Make.cut(PackedVector2Array([Vector2(-0.6, 0), Vector2(0.6, 0), Vector2(0, -1.3)]), 0.06), at(-7.6 + i * 1.9, -1.1 * (1.0 - pow((i - 4) / 4.0, 2.0)), 0), [col("ff5d8f"), col("ffc53d"), col("3fa7f0"), col("58c04c")][i % 4], 0)
		"parcel": # what the items come in: a case, and it glows at the seams
			b.add(Make.block(Vector3(1.12, 1.12, 1.12), 0.05, 1), at(0, 0, 0), col("1c1238"), 1)
			for a: int in [-1, 1]: for c: int in [-1, 1]: b.add(Make.rod(0.055, 0.055, 1.14, 6), at(a * 0.55, 0, c * 0.55), col("e8edf8"), 2); b.add(Make.rod(0.055, 0.055, 1.14, 6), at(a * 0.55, c * 0.55, 0, Vector3.ONE, Vector3(PI / 2, 0, 0)), col("e8edf8"), 2); b.add(Make.rod(0.055, 0.055, 1.14, 6), at(0, a * 0.55, c * 0.55, Vector3.ONE, Vector3(0, 0, PI / 2)), col("e8edf8"), 2); for d: int in [-1, 1]: b.add(Make.ball(0.13, 8), at(a * 0.55, c * 0.55, d * 0.55), col("e8edf8"), 2)
			for i in 4: b.add(Make.cut(bolt(0.80), 0.06), Make.at(Vector3(sin(i * PI / 2) * 0.56, 0, cos(i * PI / 2) * 0.56), Vector3.ONE, Vector3(0, i * PI / 2, 0)), col("ffb21a"), 7)
		"coin": # a bottle cap
			b.add(Make.rod(0.40, 0.36, 0.10, 21), at(0, 0, 0, Vector3.ONE, Vector3(PI / 2, 0, 0)), tone, 2); for i in 21: b.add(Make.ball(0.062, 5), at(cos(i * TAU / 21) * 0.41, sin(i * TAU / 21) * 0.41, -0.03, Vector3(1, 1, 1.3)), tone.lightened(0.12), 2)
			for q: int in [-1, 1]: b.add(Make.rod(0.29, 0.29, 0.03, 20), at(0, 0, q * 0.055, Vector3.ONE, Vector3(PI / 2, 0, 0)), col("c8221a"), 1); b.add(Make.cut(points(5, 0.23, 0.10), 0.03), at(0, 0, q * 0.06, Vector3.ONE, Vector3(0, 0.0 if q > 0 else PI, 0)), col("fff4dc"), 1)
		"fizz": can(b, 0.0, 1.0)
		"fizz3": for i in 3: can(b, (i - 1) * 0.62, 0.82)
		"wrap": # a hubcap, held up like a shield
			b.add(Make.rod(0.78, 0.70, 0.14, 28), at(0, 0, 0, Vector3.ONE, Vector3(PI / 2, 0, 0)), col("cfd6e6"), 2); b.add(Make.hoop(0.66, 0.82, 30), at(0, 0, 0.06, Vector3.ONE, Vector3(PI / 2, 0, 0)), col("f4f7ff"), 2); for i in 8: b.add(Make.block(Vector3(0.13, 0.42, 0.10), 0.03, 1), at(sin(i * TAU / 8) * 0.42, cos(i * TAU / 8) * 0.42, 0.10, Vector3.ONE, Vector3(0, 0, -i * TAU / 8)), col("5a6480"), 2)
			b.add(Make.ball(0.24, 16), at(0, 0, 0.10, Vector3(1, 1, 0.6)), col("ff5a14"), 1)
		"gold": # a chain that heavy
			for i in 12: b.add(Make.hoop(0.075, 0.165, 12), at(cos(i * PI / 11) * 0.62, 0.42 - sin(i * PI / 11) * 0.80, 0, Vector3(1, 1.3, 1.35), Vector3(PI / 2 * (i % 2), 0, -i * PI / 11) if i % 2 else Vector3(PI / 2, 0, 0)), col("ffc21f"), 2)
			b.add(Make.rod(0.34, 0.34, 0.12, 26), at(0, -0.70, 0, Vector3.ONE, Vector3(PI / 2, 0, 0)), col("ffc21f"), 2); b.add(Make.hoop(0.27, 0.37, 24), at(0, -0.70, 0.05, Vector3.ONE, Vector3(PI / 2, 0, 0)), col("ffe27a"), 2); word(b, "W", 0.5, at(0, -0.70, 0.08), col("fff2c0"), 1)
		"wash": # the bass, dropped
			b.add(Make.block(Vector3(1.5, 1.6, 0.9), 0.10, 2), at(0, 0, 0), col("1c1238"), 1); b.add(Make.hoop(0.50, 0.66, 28), at(0, -0.10, 0.45, Vector3.ONE, Vector3(PI / 2, 0, 0)), col("b45aff"), 7); b.add(Make.rod(0.52, 0.52, 0.05, 26), at(0, -0.10, 0.45, Vector3.ONE, Vector3(PI / 2, 0, 0)), col("3a2c60"), 1); b.add(Make.ball(0.24, 14), at(0, -0.10, 0.47, Vector3(1, 1, 0.6)), col("e8edf8"), 2)
			for i in 5: b.add(Make.block(Vector3(0.14, 0.08 + 0.10 * ((i * 3) % 4), 0.04), 0.01, 1), at(-0.44 + i * 0.22, 0.60, 0.46), col("17c3b2"), 7)
		"buttons": # two caps
			for i in 2:
				var m := at(-0.26 + i * 0.52, 0.20 - i * 0.40, i * 0.22, Vector3.ONE * 1.35)
				b.add(Make.rod(0.40, 0.36, 0.10, 21), m * at(0, 0, 0, Vector3.ONE, Vector3(PI / 2, 0, 0)), col("ffb21a"), 2); for q in 21: b.add(Make.ball(0.062, 5), m * at(cos(q * TAU / 21) * 0.41, sin(q * TAU / 21) * 0.41, -0.03, Vector3(1, 1, 1.3)), col("ffd06a"), 2)
				b.add(Make.rod(0.29, 0.29, 0.03, 20), m * at(0, 0, 0.055, Vector3.ONE, Vector3(PI / 2, 0, 0)), col("c8221a"), 1); b.add(Make.cut(points(5, 0.23, 0.10), 0.03), m * at(0, 0, 0.06), col("fff4dc"), 1)
		"marbles": # loose bolts
			for i in 5:
				var m := at(cos(i * 1.3) * 0.52 * (1 if i else 0), 0.13, sin(i * 1.3) * 0.52 * (1 if i else 0), Vector3.ONE, Vector3(0, i * 1.1, PI / 2 if i % 2 else 0.0))
				b.add(Make.rod(0.25, 0.25, 0.17, 6), m, [col("cfd6e6"), col("ffb21a"), col("9aa4bc")][i % 3], 2); b.add(Make.rod(0.12, 0.12, 0.18, 12), m, col("120a26"), 1) if i % 2 == 0 else b.add(Make.rod(0.11, 0.11, 0.62, 10), m * at(0, 0.32, 0), col("9aa4bc"), 2)
		"plane": # a record, thrown
			b.add(Make.rod(0.95, 0.95, 0.05, 34), at(0, 0, 0), col("100c1a"), 1); for i in 4: b.add(Make.hoop(0.42 + i * 0.13, 0.445 + i * 0.13, 34), at(0, 0.02, 0), col("3a3154"), 1); b.add(Make.rod(0.33, 0.33, 0.07, 24), at(0, 0, 0), col("ff5a14"), 1); b.add(Make.rod(0.16, 0.16, 0.08, 18), at(0, 0, 0), col("ffd23a"), 1); b.add(Make.rod(0.04, 0.04, 0.10, 8), at(0, 0, 0), col("100c1a"), 1)
			b.add(Make.hoop(0.92, 0.99, 34), at(0, 0, 0), col("ffb21a"), 7)
		"needle": # the one that was for a birthday
			b.add(Make.rod(0.24, 0.24, 1.7, 16), at(0, 0, 0.1, Vector3.ONE, Vector3(PI / 2, 0, 0)), col("e8252f"), 1); b.add(Make.rod(0.30, 0.0, 0.7, 16), at(0, 0, 1.3, Vector3.ONE, Vector3(PI / 2, 0, 0)), col("ffb21a"), 1); for i in 3: b.add(Make.rod(0.25, 0.25, 0.16, 16), at(0, 0, -0.45 + i * 0.5, Vector3.ONE, Vector3(PI / 2, 0, 0)), col("f6f1e8") if i != 1 else col("120a26"), 1); b.add(Make.block(Vector3(0.05, 0.42, 0.55), 0.02, 1), at(sin(i * TAU / 3) * 0.36, cos(i * TAU / 3) * 0.36, -0.62, Vector3.ONE, Vector3(0, 0, -i * TAU / 3)), col("ffb21a"), 1)
			b.add(Make.rod(0.05, 0.05, 2.4, 6), at(0.0, -0.30, -0.8, Vector3.ONE, Vector3(PI / 2, 0, 0)), col("8a5a30"), 3); b.add(Make.rod(0.20, 0.02, 1.1, 12), at(0, 0, -1.3, Vector3.ONE, Vector3(-PI / 2, 0, 0)), col("ffd23a"), 7)
	return b.done()
static func points(n: int, a: float, c: float) -> PackedVector2Array:
	var o := PackedVector2Array()
	for i in n * 2: o.append(Vector2(sin(i * PI / n), cos(i * PI / n)) * (a if i % 2 == 0 else c))
	return o
static func bolt(h: float) -> PackedVector2Array:
	var o := PackedVector2Array()
	for q: Vector2 in [Vector2(0.10, 0.5), Vector2(-0.28, -0.06), Vector2(-0.04, -0.06), Vector2(-0.12, -0.5), Vector2(0.28, 0.10), Vector2(0.04, 0.10), Vector2(0.20, 0.5)]: o.append(q * h)
	return o
static func flame(h: float) -> PackedVector2Array:
	var o := PackedVector2Array()
	for q: Vector2 in [Vector2(0, 0), Vector2(0.42, 0.18), Vector2(0.52, 0.55), Vector2(0.34, 0.95), Vector2(0.30, 0.66), Vector2(0.12, 1.45), Vector2(-0.12, 0.92), Vector2(-0.26, 1.18), Vector2(-0.52, 0.55), Vector2(-0.42, 0.18)]: o.append(q * h)
	return o
# Letters that stand out: h high, in the middle.
static func word(b: RefCounted, s: String, h: float, t: Transform3D, c: Color, kind: int) -> void:
	var m := TextMesh.new()
	m.font = Kit.big()
	m.font_size = 48
	m.pixel_size = h / 48.0
	m.depth = h * 0.12
	m.curve_step = 4.0
	m.text = s
	if m.get_faces().size() > 0: b.add(m, t, c, kind)
# Seen from both sides.
static func wing(b: RefCounted, p: Array, c: Color) -> void:
	var n: Vector3 = (p[1] - p[0]).cross(p[2] - p[0]).normalized()
	for side: int in [1, -1]:
		var from: int = b.v.size()
		for q: Vector3 in p: b.v.append(q); b.n.append(n * side); b.c.append(c); b.m.append(Vector2(3, 0))
		b.idx.append_array(PackedInt32Array([from, from + 2, from + 1] if side > 0 else [from, from + 1, from + 2]))
static func can(b: RefCounted, x: float, s: float) -> void:
	b.add(Make.rod(0.38 * s, 0.38 * s, 1.15 * s, 22), at(x, 0, 0), col("e8252f"), 2)
	b.add(Make.rod(0.385 * s, 0.385 * s, 0.42 * s, 22), at(x, 0, 0), col("120a26"), 1)
	b.add(Make.cut(bolt(0.40 * s), 0.03), at(x, 0, 0.37 * s), col("ffb21a"), 7)
	for q: int in [-1, 1]: b.add(Make.rod(0.38 * s if q > 0 else 0.29 * s, 0.29 * s if q > 0 else 0.38 * s, 0.12 * s, 22), at(x, q * 0.63 * s, 0), col("dfe6ef"), 2)
	for i in 5: b.add(Make.ball(0.07 * s, 8), at(x + sin(i * 2.4) * 0.22 * s, (0.86 + 0.1 * i) * s, cos(i * 2.4) * 0.12), col("bfeaff"), 1)
