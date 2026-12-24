extends RefCounted
# Keepsakes for the avatar: a piece from each game, opened by one of its
# trophies. Eight to wear, eight that stand beside you. Built like the rest of the
# figure (persona.gd), so they need no files either.
const PAPER := Color("f4f3ee")
const GOLD := Color("ffc93f")

static func worn(p, which: int, k: float, belly: float, puff: float):
	match which:
		1: belt(p, belly, puff)
		2: cape(p, k, puff)
		3: net(p, k, puff)
		4: vest(p, k, belly, puff)
		5: scarf(p, k, puff)
		6: wreath(p, k, puff)
		7: buttons(p, k, puff)
		8: plates(p, k, puff)

static func beside(p, which: int):
	var at := Vector3(0.56, 0, 0.10)
	match which:
		1: bell(p, at)
		2: flag(p, at + Vector3(0.02, 0, -0.16))
		3: hoop_ball(p, at + Vector3(0, 0, 0.06))
		4: target(p, at + Vector3(0, 0, -0.04))
		5: pom(p, at + Vector3(0, 0, 0.04))
		6: racer(p, at + Vector3(-0.06, 0, 0.10))
		7: yarn(p, at + Vector3(0, 0, 0.04))
		8: lantern(p, at + Vector3(0, 0, 0.02))

static func block(p, at: Vector3, size: Vector3, ink: Color, kind := "gloss", turn := Basis.IDENTITY):
	var m := BoxMesh.new()
	m.size = size
	return p.put(m, ink, kind, Transform3D(turn, at))

static func disc(p, at: Vector3, r: float, tall: float, ink: Color, kind := "gloss", turn := Basis.IDENTITY, top := -1.0):
	var m := CylinderMesh.new()
	m.bottom_radius = r
	m.top_radius = r if top < 0.0 else top
	m.height = tall
	m.radial_segments = 28
	m.rings = 1
	return p.put(m, ink, kind, Transform3D(turn, at))

# Many thin cords as one shape.
static func cords(p, pairs: Array, thick: float, ink: Color):
	var a := PackedVector3Array()
	var n := PackedVector3Array()
	var idx := PackedInt32Array()
	for q in pairs:
		var way: Vector3 = (q[1] - q[0]).normalized()
		var x := way.cross(Vector3.UP if absf(way.y) < 0.9 else Vector3.RIGHT).normalized()
		var y := way.cross(x)
		var from := a.size()
		for end in 2:
			for i in 7:
				var out := x * cos(i * TAU / 6) + y * sin(i * TAU / 6)
				a.append(q[end] + out * thick)
				n.append(out)
		for i in 6: idx.append_array(PackedInt32Array([from + i, from + i + 1, from + i + 7, from + i + 1, from + i + 8, from + i + 7]))
	return p.put(p.surface(a, n, idx), ink, "cloth")

# ---- To wear ---------------------------------------------------------------
# Around the waist: a wide strap and a plate like a dinner plate.
static func belt(p, belly: float, puff: float):
	var r := 0.262 * belly + puff
	p.turned([[r - 0.02, 0.545], [r + 0.008, 0.555], [r + 0.012, 0.61], [r + 0.008, 0.665], [r - 0.02, 0.675]], Color("7a1420"), "gloss", 0.86)
	var z := (r + 0.012) * 0.86
	p.ball(Vector3(0, 0.61, z), Vector3(0.135, 0.105, 0.026), GOLD, "metal")
	p.ball(Vector3(0, 0.61, z + 0.012), Vector3(0.098, 0.074, 0.024), Color("c98a1c"), "metal")
	p.ball(Vector3(0, 0.61, z + 0.024), Vector3(0.050, 0.050, 0.020), Color("e8313f"), "gloss")
	for i in 10:
		var w := i * TAU / 10
		p.ball(Vector3(cos(w) * 0.115, 0.61 + sin(w) * 0.088, z + 0.016), Vector3.ONE * 0.0105, Color("dff4ff"), "metal")
	for s in [-1.0, 1.0]:
		var w: float = 0.88 * s
		p.ball(Vector3(sin(w) * (r + 0.012), 0.61, cos(w) * (r + 0.012) * 0.86), Vector3(0.058, 0.050, 0.018), GOLD, "metal", Basis(Vector3.UP, w))

# Down the back, wider than the shoulders so it shows from the front.
static func cape(p, k: float, puff: float):
	var back := 0.17 if p.look[p.EXTRA] == 4 else 0.0
	var a := PackedVector3Array()
	var n := PackedVector3Array()
	var idx := PackedInt32Array()
	const DOWN := 18
	const OVER := 41
	var spot := func (u: float, t: float) -> Vector3:
		t = clampf(t, 0.0, 1.0)
		var x := u * lerpf(0.235 * k + puff, 0.47, pow(t, 0.8))
		var z := -(0.13 + puff + 0.22 * pow(t, 0.7) + back * smoothstep(0.0, 0.3, t)) + absf(u) * absf(u) * lerpf(0.15, 0.17, t)
		return Vector3(x, lerpf(1.075 - absf(u) * 0.045, 0.13 + 0.02 * cos(u * 9.0), t), z + sin(u * 14.0) * 0.024 * t)
	for i in DOWN:
		for j in OVER:
			var u := j / (OVER - 1.0) * 2.0 - 1.0
			var t := i / (DOWN - 1.0)
			a.append(spot.call(u, t))
			var x: Vector3 = spot.call(u + 0.02, t) - spot.call(u - 0.02, t)
			var y: Vector3 = spot.call(u, t + 0.02) - spot.call(u, t - 0.02)
			n.append(y.cross(x).normalized())
	p.grid(DOWN, OVER, idx)
	p.put(p.surface(a, n, idx), Color("5a2bd6"), "cloth")
	for s in [-1.0, 1.0]:
		var side := []
		for i in 7: side.append(spot.call(s, i / 6.0))
		p.tube(side, 0.014, GOLD, "metal")
	var hem := []
	for i in 21: hem.append(spot.call(i / 10.0 - 1.0, 1.0))
	p.tube(hem, 0.014, GOLD, "metal")
	p.tube([Vector3(-0.225 * k - puff, 1.03, -0.02), Vector3(-0.14, 1.03, 0.15 * k + puff), Vector3(0, 1.00, 0.20 * k + puff), Vector3(0.14, 1.03, 0.15 * k + puff), Vector3(0.225 * k + puff, 1.03, -0.02)], 0.030, Color("4a20b8"), "cloth", 0.8)
	p.ball(Vector3(0, 0.995, 0.225 * k + puff), Vector3(0.044, 0.044, 0.018), GOLD, "metal")
	p.ball(Vector3(0, 0.995, 0.238 * k + puff), Vector3(0.022, 0.022, 0.014), Color("35e0ff"), "glow")

# Cut down after the last game and hung round the neck.
static func net(p, k: float, puff: float):
	var rows := [[0.150, 1.085], [0.225, 1.035], [0.268, 0.965], [0.286, 0.885], [0.290, 0.800]]
	var at := func (i: int, j: int) -> Vector3:
		var w := (j + (i % 2) * 0.5) * TAU / 14.0
		var r: float = rows[i][0] * lerpf(1.0, k, minf(1.0, i * 0.5)) + puff * minf(1.0, i * 0.5)
		return Vector3(sin(w) * r, rows[i][1] + 0.012 * cos(w * 3.0) * i, cos(w) * r * 0.86)
	var pairs := []
	for i in rows.size() - 1:
		for j in 14:
			var o := j + (1 if i % 2 else 0)
			pairs.append([at.call(i, j), at.call(i + 1, o)])
			pairs.append([at.call(i, j), at.call(i + 1, o - 1)])
	cords(p, pairs, 0.0095, PAPER)
	var ring := []
	for j in 21:
		var w := j * TAU / 20.0
		ring.append(Vector3(sin(w) * 0.150, 1.09, cos(w) * 0.150 * 0.86))
	p.tube(ring, 0.017, Color("ff6a1f"), "gloss")

# Over the top, with pockets.
static func vest(p, k: float, belly: float, puff: float):
	var ink := Color("5d6647")
	var dark := Color("3b412f")
	var low: float = 0.232 * lerpf(1.0, belly, 0.9) + puff + 0.03
	p.turned([[low - 0.03, 0.655], [low, 0.665], [low + 0.004, 0.74], [0.262 * k + puff + 0.018, 0.88], [0.246 * k + puff + 0.010, 0.955], [0.205 * k + puff, 0.965]], ink, "cloth", 0.84)
	for s in [-1.0, 1.0]:
		p.tube([Vector3(0.115 * s * k, 0.94, 0.20 * k + puff), Vector3(0.128 * s * k, 1.045, 0.10 + puff), Vector3(0.130 * s * k, 1.075 + puff, -0.02), Vector3(0.122 * s * k, 0.96, -0.19 * k - puff)], 0.040, dark, "cloth", 0.55)
	var z := (low + 0.004) * 0.84
	for i in 3:
		var x := (i - 1) * 0.112
		var turn := Basis(Vector3.UP, x * 2.6)
		var deep := z - absf(x) * 0.30
		block(p, Vector3(x, 0.735, deep + 0.012), Vector3(0.088, 0.115, 0.050), dark, "cloth", turn)
		block(p, Vector3(x, 0.780, deep + 0.018), Vector3(0.094, 0.034, 0.054), ink.lightened(0.10), "cloth", turn)
		p.ball(Vector3(x, 0.772, deep + 0.048), Vector3(0.010, 0.010, 0.006), GOLD, "metal")
	block(p, Vector3(0.0, 0.885, 0.262 * k * 0.84 + puff + 0.018), Vector3(0.15, 0.052, 0.018), Color("ff8a1e"), "glow")
	block(p, Vector3(-0.150 * k, 0.885, 0.185 * k + puff + 0.018), Vector3(0.036, 0.105, 0.036), Color("20222b"), "gloss", Basis(Vector3.UP, -0.6))
	p.tube([Vector3(-0.158 * k, 0.93, 0.185 * k + puff), Vector3(-0.158 * k, 1.03, 0.175 * k + puff)], 0.006, Color("20222b"), "gloss", 1.0, false)

# Sewn from leftovers, with one end hanging.
static func scarf(p, k: float, puff: float):
	var inks := [Color("ff6fa5"), Color("ffc53a"), Color("35c6b4"), Color("f4f3ee"), Color("ff7a2f"), Color("5a8cff")]
	var at := func (w: float) -> Vector3: return Vector3(sin(w) * (0.150 + puff * 0.5), 1.085 + 0.02 * cos(w * 2.0) - 0.022 * cos(w), cos(w) * (0.150 + puff * 0.5) * 0.98)
	for i in 10:
		var a := i * TAU / 10.0
		p.tube([at.call(a), at.call(a + TAU / 20.0), at.call(a + TAU / 10.0)], 0.064, inks[i % 6], "cloth", 0.9)
	var z := 0.235 * k + puff
	var hang := [Vector3(0.085, 1.045, 0.165 + puff), Vector3(0.100, 0.965, z), Vector3(0.105, 0.885, z + 0.018), Vector3(0.100, 0.805, z + 0.016), Vector3(0.095, 0.725, z + 0.008)]
	for i in 4: p.tube([hang[i], hang[i + 1]], 0.060, inks[(i * 2 + 1) % 6], "cloth", 0.42, false)
	for i in 5: p.tube([Vector3(0.050 + i * 0.022, 0.70, z + 0.006), Vector3(0.046 + i * 0.024, 0.635, z + 0.010)], 0.009, inks[(i + 2) % 6], "cloth", 1.0, false)
	p.ball(Vector3(0.102, 0.925, z + 0.044), Vector3(0.036, 0.036, 0.010), Color("e23636"), "gloss")
	for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]: p.ball(Vector3(0.102 + q.x * 0.010, 0.925 + q.y * 0.010, z + 0.053), Vector3.ONE * 0.0048, PAPER, "gloss")

# The big one they hang on whoever wins.
static func wreath(p, k: float, puff: float):
	var leaf := [Color("1f8f45"), Color("2fb35c"), Color("177a3a")]
	var line := []
	for i in 27:
		var t := i / 26.0 * 2.0 - 1.0
		var w := t * 2.55
		line.append(Vector3(sin(w) * (0.195 * k + puff), 1.065 - 0.27 * pow(maxf(0.0, cos(w * 0.5)), 1.6), cos(w) * 0.10 - 0.01 + (0.17 * k + puff) * pow(maxf(0.0, cos(w * 0.5)), 1.1)))
	p.tube(line, 0.040, leaf[2])
	for i in line.size() - 1:
		var way: Vector3 = (line[i + 1] - line[i]).normalized()
		if i < 13: way = -way
		var out: Vector3 = way.cross(Vector3(0, 0.25, 1)).normalized()
		for q in 3:
			var side: Vector3 = (out * [-1.0, 1.0, 0.0][q] + Vector3(0, 0, [0.35, 0.35, 1.0][q])).normalized()
			var grow: Vector3 = (-way * 0.8 + side * 0.75).normalized()
			p.ball(line[i] + side * 0.046 + grow * 0.018, Vector3(0.020, 0.052, 0.011), leaf[(i + q) % 3], "gloss", Basis(Quaternion(Vector3.UP, grow)))
	var low: Vector3 = line[13] + Vector3(0, -0.005, 0.055)
	p.ball(low, Vector3(0.050, 0.050, 0.024), GOLD, "metal")
	for s in [-1.0, 1.0]:
		p.ball(low + Vector3(0.068 * s, 0.012, -0.006), Vector3(0.056, 0.034, 0.018), Color("e01f2d"), "gloss", Basis(Vector3.BACK, 0.35 * s))
		p.tube([low + Vector3(0.012 * s, -0.03, 0), low + Vector3(0.040 * s, -0.10, -0.002), low + Vector3(0.062 * s, -0.165, 0.002)], 0.025, Color("e01f2d"), "gloss", 0.35)

# ---- To stand beside you ---------------------------------------------------
static func bell(p, c: Vector3):
	var wood := Color("6b3a1c")
	block(p, c + Vector3(0, 0.025, 0), Vector3(0.36, 0.05, 0.24), wood, "gloss")
	block(p, c + Vector3(0, 0.24, -0.075), Vector3(0.28, 0.42, 0.035), wood.lightened(0.10), "gloss")
	var front := Basis(Vector3.RIGHT, PI / 2)
	p.turned([[0.142, -0.030], [0.150, -0.014], [0.132, 0.018], [0.090, 0.052], [0.030, 0.070], [0.0, 0.071]], GOLD, "metal", 1.0, 0.0, c + Vector3(0, 0.265, -0.030), front)
	p.ball(c + Vector3(0, 0.265, 0.046), Vector3(0.024, 0.024, 0.016), Color("e8edf4"), "metal")
	p.tube([c + Vector3(0.065, 0.075, 0.075), c + Vector3(0.105, 0.215, 0.080)], 0.012, Color("20222b"), "gloss", 1.0, false)
	p.ball(c + Vector3(0.108, 0.232, 0.080), Vector3(0.030, 0.026, 0.026), Color("e8edf4"), "metal")
	for s in [-1.0, 1.0]: p.ball(c + Vector3(0.12 * s, 0.425, -0.055), Vector3(0.012, 0.012, 0.008), Color("e8edf4"), "metal")

static func flag(p, c: Vector3):
	disc(p, c + Vector3(0, 0.03, 0), 0.105, 0.06, Color("3a3f55"), "gloss", Basis.IDENTITY, 0.075)
	p.tube([c + Vector3(0, 0.05, 0), c + Vector3(0, 1.30, 0)], 0.017, Color("cfd9e4"), "metal", 1.0, false)
	p.ball(c + Vector3(0, 1.335, 0), Vector3.ONE * 0.036, GOLD, "metal")
	# The cloth waves and ends in two points.
	var a := PackedVector3Array()
	var n := PackedVector3Array()
	var idx := PackedInt32Array()
	var spot := func (u: float, v: float) -> Vector3:
		var cut := 0.055 * (1.0 - absf(v * 2.0 - 1.0)) * smoothstep(0.7, 1.0, u)
		return c + Vector3(-0.008 - v * 0.25 + 0.125, 1.23 - u * 0.60 + cut, 0.028 + sin(u * 7.0 + v * 2.0) * 0.020)
	for i in 21:
		for j in 11:
			var u := i / 20.0
			var v := j / 10.0
			a.append(spot.call(u, v))
			n.append(((spot.call(u, v + 0.02) - spot.call(u, v - 0.02)).cross(spot.call(u + 0.02, v) - spot.call(u - 0.02, v))).normalized())
	p.grid(21, 11, idx)
	p.put(p.surface(a, n, idx), Color("e0293f"), "cloth")
	p.tube([c + Vector3(-0.14, 1.235, 0.03), c + Vector3(0.14, 1.235, 0.03)], 0.014, Color("cfd9e4"), "metal", 1.0, false)
	# Two swords crossed, and a spark between them.
	for s in [-1.0, 1.0]:
		p.tube([c + Vector3(-0.075 * s, 0.84, 0.058), c + Vector3(0.070 * s, 1.09, 0.058)], 0.011, PAPER, "glow", 0.6, false)
		p.tube([c + Vector3(-0.078 * s, 0.905, 0.060), c + Vector3(-0.022 * s, 0.872, 0.060)], 0.009, GOLD, "glow", 0.6, false)
	p.ball(c + Vector3(0, 0.972, 0.066), Vector3(0.026, 0.026, 0.010), GOLD, "glow")

static func hoop_ball(p, c: Vector3):
	var r := 0.185
	var o := c + Vector3(0, r, 0)
	var turn := Basis.from_euler(Vector3(0.35, 0.5, 0.25))
	p.ball(o, Vector3.ONE * r, Color("e8712a"), "cloth")
	var lines := [[], [], [], []]
	for i in 25:
		var w := i * TAU / 24.0
		lines[0].append(o + turn * Vector3(cos(w), sin(w), 0) * r)
		lines[1].append(o + turn * Vector3(cos(w), 0, sin(w)) * r)
		for s in 2:
			var side := 1.0 if s else -1.0
			var q := Vector3(side * (0.62 + 0.20 * cos(w * 2.0)), sin(w), cos(w))
			lines[2 + s].append(o + turn * Vector3(q.x, q.y * sqrt(1.0 - q.x * q.x), q.z * sqrt(1.0 - q.x * q.x)).normalized() * r)
	for l in lines: p.tube(l, 0.0075, Color("221611"), "cloth")

static func target(p, c: Vector3):
	var steel := Color("3a3f4a")
	for s in [-1.0, 1.0]: p.tube([c + Vector3(0.12 * s, 0.015, 0.10), c + Vector3(0, 0.12, 0), c + Vector3(0.12 * s, 0.015, -0.10)], 0.014, steel, "gloss", 1.0, false)
	p.tube([c + Vector3(0, 0.10, 0), c + Vector3(0, 0.52, 0)], 0.018, steel, "gloss", 1.0, false)
	var front := Basis(Vector3.RIGHT, PI / 2)
	var o := c + Vector3(0, 0.66, 0.01)
	for i in 5: disc(p, o + Vector3(0, 0, i * 0.004), [0.215, 0.178, 0.132, 0.086, 0.040][i], 0.024, [Color("20222b"), PAPER, Color("e8313f"), PAPER, Color("e8313f")][i], "gloss", front)
	for q in [Vector2(0.012, 0.020), Vector2(-0.030, -0.012), Vector2(0.046, -0.038), Vector2(0.004, -0.004)]: p.ball(o + Vector3(q.x, q.y, 0.030), Vector3(0.013, 0.013, 0.004), Color("15161c"), "cloth")

# The pink one from Scraps, small enough to take along.
static func pom(p, c: Vector3):
	var pink := Color("ff6fa5")
	var o := c + Vector3(0, 0.215, 0)
	p.ball(o, Vector3(0.175, 0.170, 0.150), pink)
	# Fluff: many small tufts all over it.
	for i in 70:
		var y := 1.0 - (i + 0.5) / 35.0
		var w := i * 2.39996
		var d := Vector3(cos(w) * sqrt(1.0 - y * y), y, sin(w) * sqrt(1.0 - y * y))
		if d.z > 0.72 and absf(d.y - 0.05) < 0.5: continue
		p.ball(o + d * Vector3(0.168, 0.163, 0.143), Vector3(0.034, 0.042, 0.034), pink.lightened(0.10 * float(i % 3)), "cloth", Basis(Quaternion(Vector3.UP, d)) if d.y > -0.99 else Basis.IDENTITY)
	for s in [-1.0, 1.0]:
		p.ball(c + Vector3(0.075 * s, 0.032, 0.030), Vector3(0.055, 0.034, 0.072), Color("c93f7c"))
		p.ball(o + Vector3(0.185 * s, -0.015, 0.035), Vector3(0.040, 0.058, 0.040), Color("c93f7c"), "cloth", Basis(Vector3.BACK, 0.7 * s))
		p.ball(o + Vector3(0.058 * s, 0.030, 0.146), Vector3(0.034, 0.040, 0.016), Color("17120f"), "gloss")
		p.ball(o + Vector3(0.058 * s + 0.010, 0.046, 0.160), Vector3.ONE * 0.010, Color.WHITE, "glow")
		p.ball(o + Vector3(0.105 * s, -0.022, 0.132), Vector3(0.024, 0.015, 0.008), Color("ffc0d6"))
	p.tube([o + Vector3(-0.030, -0.022, 0.157), o + Vector3(0, -0.042, 0.160), o + Vector3(0.030, -0.022, 0.157)], 0.0065, Color("17120f"), "gloss")
	p.tube([o + Vector3(0, 0.16, 0), o + Vector3(0.015, 0.235, 0)], 0.009, Color("2f8f4a"), "cloth", 1.0, false)
	for s in [-1.0, 1.0]: p.ball(o + Vector3(0.015 + 0.036 * s, 0.248, 0), Vector3(0.040, 0.016, 0.024), Color("49c26a"), "gloss", Basis(Vector3.BACK, 0.45 * s))

static func racer(p, c: Vector3):
	var turn := Basis(Vector3.UP, 0.62)
	var at := func (x: float, y: float, z: float) -> Vector3: return c + turn * Vector3(x, y, z)
	var red := Color("e0162b")
	var black := Color("15161c")
	# Low and wide: the nose is at +z.
	p.ball(at.call(0, 0.082, 0.0), Vector3(0.118, 0.048, 0.265), red, "gloss", turn)
	p.ball(at.call(0, 0.098, -0.085), Vector3(0.120, 0.052, 0.160), red, "gloss", turn)
	for s in [-1.0, 1.0]:
		p.ball(at.call(0.088 * s, 0.088, 0.150), Vector3(0.044, 0.044, 0.088), red.darkened(0.06), "gloss", turn)
		p.ball(at.call(0.092 * s, 0.092, -0.145), Vector3(0.046, 0.052, 0.092), red.darkened(0.06), "gloss", turn)
		for z in [0.150, -0.145]:
			disc(p, at.call(0.106 * s, 0.056, z), 0.056, 0.042, black, "cloth", turn * Basis(Vector3.BACK, PI / 2))
			disc(p, at.call(0.119 * s, 0.056, z), 0.034, 0.022, GOLD, "metal", turn * Basis(Vector3.BACK, PI / 2))
		p.ball(at.call(0.070 * s, 0.098, 0.222), Vector3(0.026, 0.011, 0.020), Color("eaf7ff"), "glow", turn)
		p.ball(at.call(0.062 * s, 0.106, -0.236), Vector3(0.032, 0.010, 0.012), Color("ff3a3a"), "glow", turn)
		p.tube([at.call(0.070 * s, 0.13, -0.205), at.call(0.070 * s, 0.182, -0.220)], 0.008, black, "gloss", 1.0, false)
	p.ball(at.call(0, 0.128, -0.030), Vector3(0.082, 0.056, 0.130), black, "gloss", turn)
	p.ball(at.call(0, 0.142, -0.050), Vector3(0.066, 0.046, 0.085), red, "gloss", turn)
	block(p, at.call(0, 0.188, -0.225), Vector3(0.235, 0.012, 0.062), black, "gloss", turn)
	for s in [-1.0, 1.0]: p.tube([at.call(0.022 * s, 0.128, 0.170), at.call(0.022 * s, 0.132, 0.110)], 0.012, PAPER, "gloss", 0.35, false)

# Nine big buttons on a string.
static func buttons(p, k: float, puff: float):
	var inks := [Color("ff5d6c"), Color("ffc53d"), Color("38b6ff"), Color("5fd068"), Color("9a6bff")]
	var at := func (w: float) -> Vector3: return Vector3(sin(w) * (0.200 * k + puff + 0.012), 0.925 + 0.135 * (1.0 - cos(w * 0.5)), cos(w) * (0.215 * k + puff + 0.010) * (1.0 if cos(w) > 0.0 else 0.9) + 0.028)
	var ring := []
	for i in 33: ring.append(at.call(i * TAU / 32.0 - PI))
	p.tube(ring, 0.0075, PAPER, "cloth")
	for i in 9:
		var w := (i - 4) * 0.34
		var o: Vector3 = at.call(w)
		var out := Vector3(sin(w), 0.18, cos(w)).normalized()
		var side := Vector3.UP.cross(out).normalized()
		var turn := Basis(side, out, side.cross(out))
		var r: float = [0.047, 0.040, 0.036, 0.033, 0.030][absi(i - 4)]
		var ink: Color = inks[(i * 2) % 5]
		disc(p, o + out * 0.012, r, 0.013, ink, "gloss", turn)
		disc(p, o + out * 0.019, r * 0.72, 0.008, ink.darkened(0.22), "gloss", turn)
		for q in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			disc(p, o + out * 0.0225 + turn * Vector3(q.x * r * 0.25, 0, q.y * r * 0.25), r * 0.13, 0.004, Color("2a1a30"), "cloth", turn)

# As big as in the race, with its end trailing off.
static func yarn(p, c: Vector3):
	var pink := Color("ff5fa8")
	var o := c + Vector3(0, 0.205, 0)
	p.ball(o, Vector3.ONE * 0.188, pink.darkened(0.25), "cloth")
	for part in 5:
		var turn := Basis.from_euler([Vector3(0.3, 0, 0.5), Vector3(1.3, 0.6, 0), Vector3(-0.5, 0, 1.6), Vector3(0.9, 0, -0.9), Vector3(2.2, 0.4, 0.8)][part])
		for i in 5:
			var h := (i - 2) * 0.030
			var r := sqrt(0.193 * 0.193 - h * h)
			var line := []
			for j in 21: line.append(o + turn * Vector3(cos(j * TAU / 20.0) * r, h, sin(j * TAU / 20.0) * r))
			p.tube(line, 0.0135, pink.lightened(0.07 * float((i + part) % 3)), "cloth")
	var end := []
	for i in 12: end.append(c + Vector3(0.10 + i * 0.020, 0.014, 0.12 + 0.045 * sin(i * 0.9)))
	p.tube(end, 0.0125, pink, "cloth", 1.0, false)

# Steel for the shoulders and the throat, with the edges of a keeper.
static func plates(p, k: float, puff: float):
	var steel := Color("a9b6c8")
	var gold := Color("d9a944")
	var loop := []
	for i in 25:
		var a := i * TAU / 24.0
		loop.append(Vector3(sin(a) * (0.128 + puff * 0.5), 1.105 - 0.030 * cos(a), cos(a) * (0.122 + puff * 0.5)))
	p.tube(loop, 0.036, steel.darkened(0.15), "metal", 1.0)
	p.tube(loop.map(func (v): return v + Vector3(0, 0.030, 0)), 0.010, gold, "metal", 1.0)
	for s in [-1.0, 1.0]:
		for i in 3:
			var turn := Basis(Vector3.BACK, s * (-0.35 - i * 0.40))
			var o := Vector3((0.225 * k + puff + i * 0.034) * s, 1.030 - i * 0.040, -0.004)
			var r := Vector3(0.106 - i * 0.008, 0.052, 0.122 - i * 0.010)
			p.ball(o, r, steel.darkened(i * 0.10), "metal", turn)
			var rim := []
			for j in 21: rim.append(o + turn * Vector3(cos(j * TAU / 20.0) * r.x * 1.01, -0.004, sin(j * TAU / 20.0) * r.z * 1.01))
			p.tube(rim, 0.0085, gold, "metal", 1.0)
		p.tube([Vector3(0.115 * s, 1.075, 0.120 + puff), Vector3(0.060 * s, 1.000, 0.200 * k + puff), Vector3(0, 0.955, 0.232 * k + puff)], 0.013, Color("5a3a22"), "cloth", 0.6, false)
	p.ball(Vector3(0, 0.950, 0.240 * k + puff), Vector3(0.034, 0.040, 0.014), gold, "metal")
	p.ball(Vector3(0, 0.948, 0.252 * k + puff), Vector3(0.015, 0.020, 0.008), Color("ffb347"), "glow")

# One of the lanterns that keep the night away.
static func lantern(p, c: Vector3):
	var iron := Color("23262f")
	disc(p, c + Vector3(0, 0.030, 0), 0.115, 0.060, Color("5a6070"), "gloss", Basis.IDENTITY, 0.080)
	p.tube([c + Vector3(0, 0.04, 0), c + Vector3(0, 0.56, 0)], 0.022, iron, "metal", 1.0, false)
	for y in [0.10, 0.34, 0.54]: disc(p, c + Vector3(0, y, 0), 0.034, 0.018, Color("d9a944"), "metal")
	disc(p, c + Vector3(0, 0.585, 0), 0.095, 0.024, iron, "metal", Basis.IDENTITY, 0.088)
	p.ball(c + Vector3(0, 0.690, 0), Vector3(0.040, 0.062, 0.040), Color("ffcf70"), "glow")
	p.ball(c + Vector3(0, 0.672, 0), Vector3(0.024, 0.036, 0.043), Color("fff4d0"), "glow")
	for i in 6:
		var a := i * TAU / 6.0
		var w := Vector3(cos(a), 0, sin(a))
		p.tube([c + w * 0.082 + Vector3(0, 0.590, 0), c + w * 0.094 + Vector3(0, 0.700, 0), c + w * 0.078 + Vector3(0, 0.800, 0)], 0.0075, iron, "metal", 1.0)
	disc(p, c + Vector3(0, 0.840, 0), 0.112, 0.075, iron, "metal", Basis.IDENTITY, 0.028)
	p.ball(c + Vector3(0, 0.890, 0), Vector3(0.018, 0.026, 0.018), Color("d9a944"), "metal")
