extends MeshInstance3D
# Sparks, dust, rings, trails, shots and boxes: one mesh drawn afresh each frame.
const F = preload("fighter.gd")
const WAY := {hit = ["ffffff", "ffe27a", "ff8a3a"], heavy = ["ffffff", "ffb03a", "ff4a2a"], slash = ["ffffff", "bff0ff", "6a8cff"], zap = ["ffffff", "fff27a", "4ad8ff"], fire = ["fff6c0", "ff9a2a", "ff3a1a"], soft = ["ffffff", "bff0ff", "8fd0ff"]}
var im := ImmediateMesh.new()
var bits: Array = []
var trails := {}
var luck := RandomNumberGenerator.new()
var low := false

func _ready():
	mesh = im
	var m := ShaderMaterial.new()
	m.shader = preload("glow.gdshader")
	m.render_priority = 5
	material_override = m
	custom_aabb = AABB(Vector3(-400, -300, -60), Vector3(800, 700, 120))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func add(kind: String, at: Vector2, more := {}):
	if bits.size() > (90 if low else 220): return
	var b := {kind = kind, p = at, v = Vector2.ZERO, life = 20, age = 0, size = 3.0, c = Color.WHITE, grow = 0.0, drag = 0.90, fall = 0.0, turn = 0.0, z = 7.0}
	for k in more: b[String(k)] = more[k]
	b.seed = luck.randi_range(1, 60)
	bits.append(b)

func dust(at: Vector2, n: int, way := 0.0, big := 1.0):
	for i in n: add("puff", at + Vector2(luck.randf_range(-2, 2), 0.6), {v = Vector2(way * luck.randf_range(0.2, 0.9) + luck.randf_range(-0.6, 0.6), luck.randf_range(0.05, 0.35)), life = luck.randi_range(16, 28), size = big * luck.randf_range(1.6, 2.9), grow = 0.05, c = Color(0.96, 0.93, 0.98, 0.95), z = luck.randf_range(-3.0, 6.0)})

func hit(e: Dictionary):
	var set_: Array = WAY.get(e.fx, WAY.hit)
	var k := clampf(e.power / 14.0, 0.35, 1.7)
	var ang := deg_to_rad(e.ang if e.ang <= 360.0 else 40.0)
	var way := Vector2(cos(ang) * e.way, sin(ang))
	add("light", e.at, {life = int(10 + 8 * k), size = 17.0 * k + 4.0, c = Color(set_[2], 0.85), z = 7.5})
	add("burst", e.at, {life = int(9 + 7 * k), size = 8.5 * k + 3.0, c = Color(set_[2]), turn = luck.randf() * TAU, z = 9.0})
	if k > 0.6: add("ring", e.at, {life = int(11 + 8 * k), size = 3.0, grow = 1.3 * k, c = Color(set_[1])})
	if e.fx == "zap": for i in 2: add("bolt", e.at, {life = 12 + i * 5, size = 11.0 * k + 5.0, c = Color(set_[2]), z = 10.0})
	if e.fx in ["fire", "heavy"] or k > 1.0:
		for i in int(3 + 4 * k): add("puff", e.at, {v = way.rotated(luck.randf_range(-1.1, 1.1)) * luck.randf_range(0.5, 1.8), life = luck.randi_range(18, 30), size = luck.randf_range(1.8, 3.4) * k, grow = 0.07, c = Color("ff8a3a") if e.fx == "fire" and i % 2 else Color(1, 0.97, 0.94, 0.9), z = 6.0})
	for i in int(6 + 12 * k):
		var a := way.rotated(luck.randf_range(-0.9, 0.9)) if i % 3 else Vector2.RIGHT.rotated(luck.randf() * TAU)
		add("streak", e.at, {v = a * luck.randf_range(1.2, 4.2) * (0.6 + 0.6 * k), life = luck.randi_range(9, 20), size = luck.randf_range(0.3, 0.8) * (0.7 + k * 0.5), c = Color(set_[1 + i % 2])})
	if e.fx == "slash": add("cut", e.at, {life = 9, size = 13.0 * k + 4.0, c = Color.WHITE, turn = way.angle() + PI / 2.0 + luck.randf_range(-0.4, 0.4)})
	if e.get("sweet", false): add("ring", e.at, {life = 16, size = 3.0, grow = 1.6, c = Color("fff2a0")})

func take(e: Dictionary, w):
	match e.kind:
		"hit": hit(e)
		"clank": add("burst", e.at, {life = 13, size = 9.0, c = Color("5ab8ff"), turn = 0.4}); add("bolt", e.at, {life = 12, size = 11.0, c = Color("8fd8ff"), z = 10.0}); add("ring", e.at, {life = 14, size = 1.0, grow = 1.0, c = Color("8fd8ff")})
		"guarded": add("ring", e.at, {life = 10, size = 2.0, grow = 0.7, c = Color("bfe8ff")}); add("star", e.at, {life = 7, size = 4.0, c = Color("ffffff")})
		"power": add("ring", e.at + Vector2(0, 6), {life = 18, size = 3.0, grow = 1.5, c = Color("ffffff")}); add("burst", e.at + Vector2(0, 7), {life = 14, size = 12.0, c = Color("4ad8ff")}); add("light", e.at + Vector2(0, 7), {life = 18, size = 24.0, c = Color("7ae8ff")})
		"reflect": add("ring", e.at, {life = 14, size = 2.0, grow = 1.2, c = Color("fff27a")})
		"armor": add("ring", e.at, {life = 12, size = 4.0, grow = 0.5, c = Color("ff9a4a")})
		"dash": dust(e.at, 4, -w.fighters[e.seat].face)
		"skid": dust(e.at, 6, w.fighters[e.seat].v.x * 0.5)
		"jump", "hop": dust(e.at, 5)
		"jump2": add("ring", e.at, {life = 13, size = 2.0, grow = 0.55, c = Color(1, 1, 1, 0.7), z = -3.0})
		"land": dust(e.at, 4)
		"slam": dust(e.at, 9, 0.0, 1.4); add("ring", e.at, {life = 12, size = 2.0, grow = 0.9, c = Color(1, 1, 1, 0.6)})
		"quake":
			for side in [-1, 1]: dust(e.at + Vector2(side * 6, 0), 9, side * 2.2, 1.7)
			add("ring", e.at, {life = 18, size = 4.0, grow = 2.0, c = Color("ffcf7a")})
		"break": 
			for i in 22: add("streak", e.at + Vector2(0, 7), {v = Vector2.RIGHT.rotated(TAU * i / 22.0) * luck.randf_range(2, 4), life = 24, size = 0.9, c = Color("9fe0ff")})
		"launch":
			if e.power > 110.0: add("ring", e.at + Vector2(0, 6), {life = 20, size = 4.0, grow = 2.4, c = Color(1, 1, 1, 0.8)})
		"tech_hit": add("ring", e.at + Vector2(0, 2), {life = 14, size = 2.0, grow = 1.0, c = Color("9fffc0")})
		"streak": add("ring", e.at + Vector2(0, 6), {life = 14, size = 2.0, grow = 1.3, c = Color("ffe27a")})
		"burst": add("ring", e.at + Vector2(0, 6), {life = 9, size = 7.4, grow = 0.2, c = Color("4ad8ff")}); add("bolt", e.at + Vector2(0, 6), {life = 10, size = 12.0, c = Color("4ad8ff"), z = 10.0}); add("light", e.at + Vector2(0, 6), {life = 10, size = 16.0, c = Color("4ad8ff")})
		"boom_small": add("burst", e.at, {life = 14, size = 11.0, c = Color("ff8a3a"), z = 9.0}); dust(e.at, 6, 0.0, 1.3)
		"absorb": add("ring", e.at, {life = 14, size = 9.0, grow = -0.55, c = Color("7dfff0")}); add("light", e.at, {life = 12, size = 14.0, c = Color("7dfff0")})
		"snap": add("ring", e.at, {life = 14, size = 2.0, grow = 1.1, c = Color("ffd24a")}); add("cut", e.at + Vector2(0, 3), {life = 12, size = 10.0, c = Color.WHITE, turn = 0.9}); add("cut", e.at + Vector2(0, 3), {life = 12, size = 10.0, c = Color.WHITE, turn = -0.9})
		"charge": add("ring", e.at + Vector2(0, 7), {life = 14, size = 14.0, grow = -0.9, c = Color("ffcf5a")})
		"vanish", "appear":
			for i in 10: add("streak", e.at + Vector2(0, 7), {v = Vector2.RIGHT.rotated(TAU * i / 10.0) * 2.0, life = 14, size = 0.8, c = Color("ffb0e0")})
		"boom":
			add("burst", e.at, {life = 18, size = 17.0, c = Color("ff7a3a"), z = 9.0}); add("light", e.at, {life = 22, size = 26.0, c = Color("ff9a3a")}); add("ring", e.at, {life = 18, size = 4.0, grow = 1.6, c = Color("ffcf5a")})
			for i in 9: add("puff", e.at, {v = Vector2.RIGHT.rotated(TAU * i / 9.0) * luck.randf_range(0.5, 1.5), life = luck.randi_range(22, 36), size = luck.randf_range(2.5, 4.5), grow = 0.06, c = Color("ffb27a") if i % 2 else Color("8a7a9a")})
		"grab": add("ring", e.at + Vector2(0, 8), {life = 9, size = 3.0, grow = 0.4, c = Color(1, 1, 1, 0.8)})
		"ledge": add("ring", e.at + Vector2(0, 13), {life = 9, size = 1.0, grow = 0.5, c = Color(1, 1, 1, 0.8)})
		"ko":
			var to: Vector2 = Vector2(0, 30) - e.at
			for i in 34: add("beam", e.at, {v = to.normalized().rotated(luck.randf_range(-0.34, 0.34)) * luck.randf_range(3.0, 11.0), life = luck.randi_range(24, 46), size = luck.randf_range(1.4, 4.4), drag = 0.95, c = [Color("ffffff"), Color("ffe27a"), Color("ff7a3a"), Color("6ad0ff")][i % 4]})
			add("light", e.at, {life = 34, size = 90.0, c = Color("ff9a5a")})
			add("burst", e.at, {life = 26, size = 40.0, c = Color("ff5a3a"), turn = luck.randf() * TAU, z = 9.0})
			for i in 2: add("ring", e.at, {life = 32 + i * 10, size = 8.0, grow = 3.4 - i, c = [Color.WHITE, Color("ffe27a")][i]})
			for i in 3: add("bolt", e.at, {life = 16 + i * 8, size = 46.0, c = Color("6ad0ff"), z = 10.0})

# ---- Drawing ---------------------------------------------------------------
func v3(p: Vector2, z: float) -> Vector3: return Vector3(p.x, p.y, z)
func tri(a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color, cc: Color):
	im.surface_set_color(ca); im.surface_add_vertex(a)
	im.surface_set_color(cb); im.surface_add_vertex(b)
	im.surface_set_color(cc); im.surface_add_vertex(c)
func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, near: Color, far: Color):
	tri(a, b, c, near, near, far)
	tri(a, c, d, near, far, far)
# A square that the shader paints on: see glow.gdshader for the kinds.
func stamp(p: Vector2, r: float, turn: float, z: float, c: Color, kind: int, age: float, seed_: int):
	var x := Vector2.RIGHT.rotated(turn) * r
	var y := x.orthogonal()
	im.surface_set_uv2(Vector2(kind, seed_ + clampf(age, 0.0, 0.995)))
	im.surface_set_color(c)
	for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		im.surface_set_uv(q)
		im.surface_add_vertex(v3(p + x * q.x + y * q.y, z))
	im.surface_set_uv2(Vector2.ZERO)

func disc(p: Vector2, r: float, z: float, mid: Color, rim: Color, n := 12):
	for i in n: tri(v3(p, z), v3(p + Vector2.RIGHT.rotated(TAU * i / n) * r, z), v3(p + Vector2.RIGHT.rotated(TAU * (i + 1) / n) * r, z), mid, rim, rim)
func hoop(p: Vector2, r: float, w: float, z: float, c: Color, n := 22):
	for i in n:
		var a := Vector2.RIGHT.rotated(TAU * i / n)
		var b := Vector2.RIGHT.rotated(TAU * (i + 1) / n)
		quad(v3(p + a * (r - w), z), v3(p + b * (r - w), z), v3(p + b * r, z), v3(p + a * r, z), c, c)
func line(a: Vector2, b: Vector2, w: float, z: float, ca: Color, cb: Color):
	var n := (b - a).orthogonal().normalized() * w
	quad(v3(a + n, z), v3(a - n, z), v3(b - n, z), v3(b + n, z), ca, cb)

func show_frame(w, bodies: Array, boxes: bool):
	im.clear_surfaces()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	im.surface_set_uv(Vector2.ZERO)
	im.surface_set_uv2(Vector2.ZERO)
	tri(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0))   # never empty
	for f in w.fighters: under(w, f)
	for b in bodies: trail(b)
	for f in w.fighters: aura(f)
	for s in w.shots: shot(s, w.frame)
	var left: Array = []
	for b in bits:
		b.age += 1
		b.p += b.v
		b.v = b.v * b.drag - Vector2(0, b.fall)
		b.size = maxf(0.0, b.size + b.grow)
		if b.age < b.life: left.append(b)
		draw_bit(b)
	bits = left
	if boxes: draw_boxes(w)
	im.surface_end()

# A soft shadow says where somebody in the air will come down.
func under(w, f):
	if f.state in [F.DEAD, F.LEDGE]: return
	var y := -INF
	for s in w.stage.solid:
		if f.pos.x >= s[0] and f.pos.x <= s[1] and f.pos.y >= s[2] - 0.1: y = s[2]
	for p in w.thin:
		if f.pos.x >= p[0] and f.pos.x <= p[1] and f.pos.y >= p[2] - 0.1: y = maxf(y, p[2])
	if y == -INF: return
	var k := clampf(1.0 - (f.pos.y - y) / 90.0, 0.25, 1.0)
	var c := Color(0.02, 0.01, 0.08, 0.5 * k)
	for i in 14:
		var a := TAU * i / 14.0
		var b := TAU * (i + 1) / 14.0
		var r: float = f.kit.w * 1.5 * (0.6 + 0.4 * k)
		tri(Vector3(f.pos.x, y + 0.15, 0), Vector3(f.pos.x + cos(a) * r, y + 0.15, sin(a) * r), Vector3(f.pos.x + cos(b) * r, y + 0.15, sin(b) * r), c, Color(c, 0), Color(c, 0))

func trail(b):
	var f = b.f
	var limb: String = b.striking()
	var list: Array = trails.get(f.seat, [])
	if limb != "" and b.joints.has(limb) and f.hitlag == 0:
		var at: Vector3 = b.joints[limb]
		list.push_front([Vector2(at.x, at.y), Vector2(b.hilt.x, b.hilt.y) if limb == "sword" else Vector2(at.x, at.y), limb])
	elif f.hitlag == 0 and not list.is_empty(): list.pop_back()
	while list.size() > 7: list.pop_back()
	if f.state == F.ATTACK and f.t <= 1: list.clear()
	trails[f.seat] = list
	for i in list.size() - 1:
		var k := 1.0 - float(i) / list.size()
		if list[i][2] != list[i + 1][2]: continue
		var c := Color(1, 1, 1, 0.55 * k)
		if limb == "sword" or list[i][2] == "sword":
			quad(v3(list[i][1], 5), v3(list[i][0], 5), v3(list[i + 1][0], 5), v3(list[i + 1][1], 5), Color(0.80, 0.94, 1.0, 0.6 * k), Color(0.55, 0.70, 1.0, 0.4 * k))
		else: line(list[i][0], list[i + 1][0], 2.3 * k, 5.0, c, Color(c, c.a * 0.7))
	# Speed lines behind somebody flying off.
	if f.state in [F.HURT, F.TUMBLE] and f.kv.length() > 2.0 and f.hitlag == 0 and f.t % 2 == 0:
		add("puff", f.middle(), {life = 22, size = 2.4, grow = 0.05, c = Color(0.95, 0.95, 1.0, 0.5), z = -4.0})

func aura(f):
	var m: Vector2 = f.middle()
	var name: String = f.move.get("script", "")
	if f.state == F.ATTACK:
		match name:
			"comet":
				var hot: float = clampf(f.t / 42.0, 0, 1)
				stamp(m, 15.0 * hot + luck.randf(), 0.0, 6.0, Color(1.0, 0.45, 0.10, 0.9 * hot), 4, 0.0, 1)
				if f.t % 5 == 0: add("puff", m + Vector2(luck.randf_range(-5, 5), -5), {v = Vector2(0, luck.randf_range(0.5, 1.1)), life = 16, size = 2.4, grow = -0.05, c = Color(1.0, 0.55, 0.15)})
				if f.t > 42: add("puff", m, {v = -f.v * 0.2, life = 14, size = 4.0, grow = -0.2, c = Color(1.0, 0.55, 0.15, 0.7)})
			"streak":
				if f.t >= 18 and f.t < 24: line(m, m - f.v * 3.0, 3.0, 5.0, Color(1, 0.95, 0.5, 0.8), Color(0.3, 0.8, 1, 0))
			"cyclone":
				for i in 3: stamp(m + Vector2(0, i * 4 - 4), 15.0 + sin(f.t * 0.7 + i) * 1.5, f.t * 0.5 + i * 2.0, 6.0, Color(0.85, 0.93, 1.0, 0.75), 3, 0.35, 7 + i)
				if f.t % 6 == 0: dust(f.pos, 2, f.face * 1.6)
			"orb":
				if f.step_no == 0 and f.t > 4: stamp(f.pos + Vector2(9 * f.face, f.kit.h * 0.6), 6.0 + f.stored / 60.0 * 8.0, 0.0, 7.0, Color(1.0, 0.35, 0.75, 0.9), 4, 0.0, 1); stamp(f.pos + Vector2(9 * f.face, f.kit.h * 0.6), 4.0 + f.stored / 60.0 * 6.0, 0.0, 9.0, Color("ff9ae0"), 5, fmod(f.t * 0.05, 0.8), f.t / 5 % 50); disc(f.pos + Vector2(9 * f.face, f.kit.h * 0.6), 1.4 + f.stored / 60.0 * 3.0 + luck.randf() * 0.4, 8.0, Color(1, 1, 1, 0.95), Color(1.0, 0.4, 0.8, 0.3))
			"answer":
				if f.answering(): hoop(m, 10.0, 0.7, 7.0, Color(0.7, 0.95, 1.0, 0.8))
			"sizzle":
				if f.t >= 9 and f.t < 33:
					stamp(m, 12.0 + sin(f.t * 0.8) * 1.2, f.t * 0.5, 6.0, Color(1.0, 0.55, 0.15, 0.75), 3, 0.35, 7)
					if f.t % 2 == 0: add("puff", m + Vector2(luck.randf_range(-6, 6), luck.randf_range(-3, 3)), {v = Vector2(-f.face * 0.4, 0.3), life = 16, size = 2.6, grow = -0.05, c = Color(1.0, 0.55, 0.15)})
			"geyser":
				if f.t >= 6 and f.t < 28:
					for i in 2: add("puff", f.pos + Vector2(luck.randf_range(-2.5, 2.5), luck.randf_range(-3, 2)), {v = Vector2(luck.randf_range(-0.3, 0.3), -luck.randf_range(0.6, 1.6)), life = 24, size = luck.randf_range(2.6, 4.2), grow = 0.06, c = Color(1, 1, 1, 0.75), z = -2.0})
			"undertow":
				if f.t >= 6 and f.t < 35:
					for i in 2:
						var r: float = 46.0 * (1.0 - fmod(f.t * 0.045 + i * 0.5, 1.0))
						for side in [-1, 1]: line(f.pos + Vector2(side * r, 0.7), f.pos + Vector2(side * (r - 9.0), 1.6), 0.9, 6.0, Color(0.5, 0.85, 1.0, 0.0), Color(0.75, 0.95, 1.0, 0.8))
					if f.t % 3 == 0: for side in [-1, 1]: add("streak", f.pos + Vector2(side * luck.randf_range(18, 42), luck.randf_range(1, 12)), {v = Vector2(-side * 2.4, 0), life = 12, size = 0.7, c = Color("9fe0ff")})
			"breach":
				if f.t >= 9 and f.t < 26 or f.step_no == 1: add("streak", m + Vector2(luck.randf_range(-4, 4), -4), {v = Vector2(luck.randf_range(-0.6, 0.6), -signf(f.v.y) * 1.8), life = 16, size = 0.9, c = Color("9fe0ff"), fall = 0.08})
			"longshot":
				if f.charging:
					var at2: Vector2 = f.pos + Vector2(0, f.kit.h * 0.62) + Vector2(f.face * 7.0, 0)
					stamp(at2, 3.0 + f.charge * 0.09, 0.0, 7.0, Color(0.62, 1.0, 0.75, 0.9), 4, 0.0, 1)
			"swoop":
				if f.t >= 9 and f.t < 29:
					for i in [-1, 1]: line(m + Vector2(0, i * 3.5), m + Vector2(0, i * 3.5) - f.v * 3.5, 0.7, 5.0, Color(1, 1, 1, 0.7), Color(1, 1, 1, 0))
			"updraft":
				if f.t in [9, 10, 27, 28]: for i in 4: add("streak", f.pos + Vector2(luck.randf_range(-8, 8), 2), {v = Vector2(0, -2.2), life = 14, size = 0.6, c = Color(1, 1, 1, 0.8)})
			"spark":
				if f.t < 12: stamp(f.pos + Vector2(2 * f.face, f.kit.h * 1.25), 3.0 + f.t * 0.4, f.t * 0.6, 7.0, Color("fff04a"), 5, fmod(f.t * 0.13, 0.8), int(f.t) / 2 % 50)
			"booster":
				if f.t >= 8 and f.t < 40:
					var d2: Vector2 = f.v.normalized()
					stamp(m - d2 * 6.0, 6.0 + luck.randf() * 2.0, 0.0, 5.0, Color(1.0, 0.65, 0.2, 0.9), 4, 0.0, 1)
					add("puff", m - d2 * 6.0, {v = -d2 * 0.8, life = 18, size = 2.6, grow = 0.04, c = Color("ff9a3a") if f.t % 2 else Color(1, 1, 1, 0.8), z = -1.0})
			"magnet":
				if f.magnetic(): hoop(m, 8.6 + sin(f.t * 0.8) * 0.5, 0.6, 7.0, Color(0.45, 0.95, 1.0, 0.85)); stamp(m, 9.5, f.t * 0.4, 6.5, Color(0.6, 0.95, 1.0, 0.8), 5, fmod(f.t * 0.13, 0.8), int(f.t) / 2 % 50)
			"blink":
				if f.t >= 14 and f.t < 30: disc(m, 2.6, 6.0, Color(1, 1, 1, 0.9), Color(1, 0.5, 0.9, 0.1))
	if f.hot > 0 and f.state != F.DEAD and (f.hot > 90 or f.hot % 10 < 5) and int(f.hot) % 3 == 0:
		add("puff", f.pos + Vector2(luck.randf_range(-4, 4), luck.randf_range(1, f.kit.h * 0.9)), {v = Vector2(0, luck.randf_range(0.4, 0.9)), life = 16, size = 2.0, grow = -0.05, c = [Color("ff7a1a"), Color("ffc93a")][luck.randi() % 2], z = -2.0})
	if f.state == F.DIZZY:
		for i in 4:
			var a: float = f.t * 0.10 + TAU * i / 4.0
			star(f.pos + Vector2(cos(a) * 5.0, f.kit.h + 2.0 + sin(a) * 1.2), 1.3, a, 7.0, Color("fff27a"))
	if f.state == F.REBIRTH:
		stamp(f.pos + Vector2(0, 6), 22.0, 0.0, -6.0, Color(0.5, 0.8, 1.0, 0.9), 4, 0.0, 1)
		line(f.pos + Vector2(-8, -0.6), f.pos + Vector2(8, -0.6), 0.7, 3.0, Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.9))

func shot(s: Dictionary, frame: int):
	var c: Color = {dart = Color("4ad8ff"), potato = Color("ff8a2a"), arrow = Color("9fffc0"), snare = Color("ffd24a"), spark = Color("fff04a"), fist = Color("ff7a2a"), orb = Color("ff6ac0"), ring = Color("b07aff"), mine = Color("ffb03a")}.get(s.kind, Color("ffffff"))
	match s.kind:
		"dart": stamp(s.at, 5.0, 0.0, 5.0, c, 4, 0.0, 1); line(s.at, s.at - s.v * 2.4, 0.8, 6.0, Color.WHITE, Color(c, 0.1))
		"ring":
			hoop(s.at, s.r + 1.0, 1.1, 6.0, c)
			hoop(s.at, s.r + 0.6, 0.4, 6.5, Color.WHITE)
		"potato":
			stamp(s.at, 6.0, 0.0, 5.0, Color(c, 0.8), 4, 0.0, 1)
			disc(s.at, s.r, 6.0, Color("ffcf7a"), Color("b8501e"), 12); hoop(s.at, s.r, 0.35, 6.5, Color("4a1a10"), 14)
			for i in 3: disc(s.at + Vector2.RIGHT.rotated(-frame * 0.25 * signf(s.v.x) + i * 2.1) * s.r * 0.55, 0.32, 6.6, Color("7a3214"), Color("7a3214"), 6)
			if frame % 3 == 0: add("puff", s.at + Vector2(0, 1), {v = Vector2(0, 0.3), life = 18, size = 1.7, grow = 0.05, c = Color(1, 1, 1, 0.5), z = 4.0})
		"arrow":
			var d: Vector2 = s.v.normalized()
			var hot: float = clampf((s.d - 4.0) / 12.0, 0.0, 1.0)
			line(s.at, s.at - s.v * (1.5 + 2.0 * hot), 0.5 + 0.8 * hot, 5.0, Color(c, 0.7), Color(c, 0.0))
			line(s.at + d * 1.5, s.at - d * 4.5, 0.28, 6.0, Color("6a4326"), Color("6a4326"))
			tri(v3(s.at + d * 3.4, 6.5), v3(s.at + d * 1.2 + d.orthogonal() * 0.9, 6.5), v3(s.at + d * 1.2 - d.orthogonal() * 0.9, 6.5), Color.WHITE, Color("cfe0ee"), Color("8fa6bd"))
			for i in [-1, 1]: line(s.at - d * 3.2, s.at - d * 5.0 + d.orthogonal() * 1.1 * i, 0.35, 6.4, Color("2f8f6a"), Color("2f8f6a"))
			if hot > 0.7: stamp(s.at + d * 2.0, 5.0, 0.0, 5.5, Color(c, 0.8), 4, 0.0, 1)
		"snare":
			var ready: bool = s.age >= 24
			for i in 8:
				var a := PI * (i + 0.5) / 8.0
				var q: Vector2 = Vector2(cos(a), 0.0) * s.r
				line(s.at + q, s.at + q + Vector2(cos(a) * 0.5, 1.3 if ready else 0.5), 0.32, 6.0, Color("8a93a5"), Color("f2f6ff"))
			line(s.at + Vector2(-s.r - 0.4, 0.2), s.at + Vector2(s.r + 0.4, 0.2), 0.42, 6.5, Color("5b3d28"), Color("5b3d28"))
			if ready and frame % 40 < 8: stamp(s.at + Vector2(0, 0.6), 4.0, 0.0, 5.0, Color(c, 0.7), 4, 0.0, 1)
		"spark":
			stamp(s.at, 6.5, 0.0, 5.0, Color(c, 0.8), 4, 0.0, 1); disc(s.at, s.r * 0.6, 6.0, Color.WHITE, c, 10)
			stamp(s.at, s.r * 2.3, frame * 0.7, 7.0, c, 5, fmod(frame * 0.13, 0.8), frame / 2 % 50)
		"fist":
			var d: Vector2 = s.v.normalized()
			var n: Vector2 = d.orthogonal()
			line(s.at - d * 2.0, s.at - d * (5.0 + s.v.length()), 1.3, 5.0, Color("fff0a0"), Color(c, 0.0))
			disc(s.at, s.r, 6.0, Color("ffa85a"), Color("e8601e"), 16); hoop(s.at, s.r + 0.2, 0.4, 6.4, Color("3a1a14"), 18)
			for i in 3: disc(s.at + d * 1.5 + n * (i - 1) * 1.15, 0.85, 6.6, Color("ffc07a"), Color("f07a2a"), 9)
			line(s.at - d * 1.7 - n * 1.5, s.at - d * 1.7 + n * 1.5, 0.7, 6.7, Color("2d3350"), Color("2d3350"))
			if frame % 2 == 0: add("puff", s.at - d * 4.0, {life = 14, size = 1.8, grow = 0.04, c = Color(1, 1, 1, 0.6), z = 3.0})
		"mine":
			disc(s.at, s.r, 6.0, Color("5a3a8a"), Color("2b1a4a"))
			hoop(s.at, s.r, 0.5, 6.5, Color("ffffff") if frame % 16 < 5 else c)
		_:
			stamp(s.at, s.r * 3.0, 0.0, 5.5, Color(c, 0.95), 4, 0.0, 1)
			disc(s.at, s.r, 6.0, Color.WHITE, c, 16)
			stamp(s.at, s.r * 2.0, 0.0, 7.0, c, 5, fmod(frame * 0.05, 0.8), frame / 4 % 50)
			if frame % 3 == 0: add("puff", s.at, {life = 14, size = s.r * 0.7, grow = -0.05, c = c, z = 3.0})

func star(p: Vector2, r: float, turn: float, z: float, c: Color):
	for i in 5:
		var a := turn + TAU * i / 5.0
		tri(v3(p + Vector2.RIGHT.rotated(a - 0.63) * r * 0.42, z), v3(p + Vector2.RIGHT.rotated(a) * r, z), v3(p + Vector2.RIGHT.rotated(a + 0.63) * r * 0.42, z), c, c, c)
		tri(v3(p, z), v3(p + Vector2.RIGHT.rotated(a - 0.63) * r * 0.42, z), v3(p + Vector2.RIGHT.rotated(a + 0.63) * r * 0.42, z), c, c, c)

func draw_bit(b: Dictionary):
	var k: float = 1.0 - float(b.age) / b.life
	var c: Color = b.c
	match b.kind:
		"puff": stamp(b.p, b.size * 1.15, 0.0, b.z, c, 2, 1.0 - k, b.seed)
		"ring": stamp(b.p, b.size, b.seed, b.z, Color(c, c.a * minf(1.0, k * 2.5)), 3, 1.0 - k, b.seed)
		"burst": stamp(b.p, b.size * (1.0 + 0.25 * (1.0 - k)), b.turn, b.z, c, 1, 1.0 - k, b.seed)
		"light": stamp(b.p, b.size, 0.0, b.z, c, 4, 1.0 - k, b.seed)
		"bolt": stamp(b.p, b.size, b.turn, b.z, c, 5, 1.0 - k, b.seed)
		"streak": line(b.p, b.p - b.v * 2.6, b.size * k, b.z, Color(c, minf(1.0, k * 2.0)), Color(c, 0))
		"beam": line(b.p, b.p - b.v * 7.0, b.size * k, b.z, Color(c, minf(1.0, k * 2.0)), Color(c, 0))
		"cut":
			var a: Vector2 = Vector2.RIGHT.rotated(b.turn) * b.size
			line(b.p, b.p + a, 1.3 * k, b.z + 3, c, Color(c, 0)); line(b.p, b.p - a, 1.3 * k, b.z + 3, c, Color(c, 0))
		"star":
			var r: float = b.size * (0.6 + 0.4 * sin(minf(1.0, k * 1.6) * PI * 0.5))
			for i in 8:
				var a: float = b.turn + TAU * i / 8.0
				var far: float = r * (1.0 if i % 2 == 0 else 0.55)
				var side: Vector2 = Vector2.RIGHT.rotated(a + PI / 2.0) * r * 0.16 * k
				tri(v3(b.p + side, b.z), v3(b.p - side, b.z), v3(b.p + Vector2.RIGHT.rotated(a) * far, b.z), c, c, Color(c, 0.2))
			disc(b.p, r * 0.35 * k, b.z + 0.5, Color.WHITE, Color(c, 0.6), 10)

# Training: what can be hit, what hits, and where the ledges are.
func draw_boxes(w):
	for f in w.fighters:
		if f.state == F.DEAD: continue
		var c := Color(1, 0.9, 0.1, 0.35) if f.safe == 0 else Color(0.3, 0.6, 1.0, 0.35)
		for q in f.body(): disc(q[0], q[1], 11.0, c, c, 14)
		for q in f.circles():
			disc(q[0], q[2], 12.0, Color(1, 0.1, 0.1, 0.55), Color(1, 0.1, 0.1, 0.55), 14)
			var a: float = q[3].ang if q[3].ang <= 360.0 else 40.0
			line(q[0], q[0] + Vector2(cos(deg_to_rad(a)) * f.face, sin(deg_to_rad(a))) * 7.0, 0.35, 12.5, Color.WHITE, Color.WHITE)
	for s in w.shots: disc(s.at, s.r, 12.0, Color(1, 0.1, 0.1, 0.5), Color(1, 0.1, 0.1, 0.5), 12)
	for e in w.ledges(): hoop(e.at, 1.6, 0.4, 11.0, Color(0.4, 1.0, 0.5, 0.9), 12)
