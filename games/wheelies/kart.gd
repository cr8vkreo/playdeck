extends Node3D
# A kart and whoever sits in it. Things from around the house on wheels: a shoe, a matchbox, a tin, a pencil.
const Make := preload("make.gd")
const Doll := preload("doll.gd")
var doll := Doll.new()
var frame := Node3D.new()        # tips and rolls, the wheels stay down
var wheels: Array = []
var mat: ShaderMaterial
var shell: MeshInstance3D        # bubble wrap
var spokes := 0.0
var bank := 0.0
var nose := 0.0
var kind := 0
var size := 1.0
var fine := false                # one of a few, close to the eye
var extra: Array = []
var blob: MeshInstance3D         # the soft shadow right under it
static var dark: StandardMaterial3D
static var made := {}
static func at(x: float, y: float, z: float, s := Vector3.ONE, t := Vector3.ZERO) -> Transform3D: return Make.at(Vector3(x, y, z), s, t)
func part(m: Mesh, on: Node3D) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = m
	n.material_override = mat
	on.add_child(n)
	return n
func dress(look: Dictionary, kart: int) -> void:
	kind = kart
	mat = Make.stuff()
	add_child(frame)
	shade()
	var c := Color(Doll.TONES[look.tone])
	var b := Make.new()
	var dark := c.darkened(0.45)
	var cream := Color("fff1d6")
	var seat := Vector3(0, 0.28, -0.22)
	match kart:
		0:
			# A running shoe: a thick sole, a toe cap, laces, a tongue behind the seat.
			for q: Array in [[0.0, 0.56], [-0.62, 0.50], [0.62, 0.52]]: b.add(Make.ball(0.5, 20), at(0, 0.20, q[0], Vector3(q[1] * 2.15, 0.26, 1.25)), cream, 1)
			b.add(Make.ball(0.5, 22), at(0, 0.38, 0.55, Vector3(0.98, 0.62, 1.15)), c, 0)
			b.add(Make.ball(0.5, 18), at(0, 0.30, 0.86, Vector3(0.92, 0.42, 0.66)), cream, 1)
			for sx: int in [-1, 1]:
				b.add(Make.block(Vector3(0.16, 0.46, 1.25), 0.07), at(sx * 0.46, 0.46, -0.30, Vector3.ONE, Vector3(0, 0, sx * 0.10)), c, 0)
				for i in 3: b.add(Make.pill(0.035, 0.34), at(sx * 0.545, 0.44, -0.10 - i * 0.17, Vector3.ONE, Vector3(0.6, 0, sx * 0.10)), cream, 0)
			b.add(Make.block(Vector3(0.92, 0.62, 0.16), 0.08), at(0, 0.55, -0.88, Vector3.ONE, Vector3(-0.15, 0, 0)), c, 0)
			b.add(Make.block(Vector3(0.40, 0.16, 0.10), 0.05), at(0, 0.86, -0.95, Vector3.ONE, Vector3(-0.3, 0, 0)), dark, 0)
			for i in 3: b.add(Make.pill(0.035, 0.5), at(0, 0.66 - i * 0.045, 0.34 + i * 0.15, Vector3.ONE, Vector3(0, 0, PI / 2 + 0.14 * (1 if i % 2 else -1))), cream, 5)
		1:
			# A matchbox, half pushed open, matches at the back.
			b.add(Make.block(Vector3(1.06, 0.40, 1.9), 0.04), at(0, 0.34, 0.02), Color("d3a06a"), 3)
			b.add(Make.block(Vector3(1.14, 0.46, 1.05), 0.04), at(0, 0.36, 0.52), c, 3)
			b.add(Make.block(Vector3(0.62, 0.02, 0.62), 0.008, 1), at(0, 0.60, 0.56), cream, 3)
			b.add(Make.cut(star(5, 0.24, 0.11), 0.03), at(0, 0.605, 0.56, Vector3.ONE, Vector3(-PI / 2, 0, 0)), dark, 3)
			for sx: int in [-1, 1]: b.add(Make.block(Vector3(0.03, 0.30, 0.95), 0.01, 1), at(sx * 0.58, 0.36, 0.52), Color("5b3a2c"), 3)
			for i in 5: b.add(Make.block(Vector3(0.07, 0.62, 0.07), 0.015, 1), at(-0.36 + i * 0.18, 0.72, -0.80, Vector3.ONE, Vector3(-0.18, 0, 0.08 * (i - 2))), Color("ecc890"), 3); b.add(Make.ball(0.075, 10), at(-0.36 + i * 0.18 - 0.025 * (i - 2), 1.04, -0.86, Vector3(1, 1.3, 1)), Color("e5484d"), 1)
		2:
			# A sardine tin, the lid rolled back over the bonnet.
			b.add(Make.block(Vector3(1.14, 0.44, 1.86), 0.20, 4), at(0, 0.36, 0), c, 2)
			b.add(Make.block(Vector3(1.22, 0.07, 1.94), 0.03, 2), at(0, 0.56, 0), Color("e9eef4"), 2)
			b.add(Make.block(Vector3(1.22, 0.07, 1.94), 0.03, 2), at(0, 0.16, 0), Color("e9eef4"), 2)
			b.add(Make.block(Vector3(0.92, 0.03, 0.80), 0.01, 1), at(0, 0.60, 0.42), c.lightened(0.15), 2)
			b.add(Make.rod(0.13, 0.13, 0.96, 18), at(0, 0.68, 0.80, Vector3.ONE, Vector3(0, 0, PI / 2)), Color("f3f6fa"), 2)
			b.add(Make.hoop(0.07, 0.13, 16), at(0.62, 0.68, 0.80, Vector3.ONE, Vector3(0, 0, PI / 2)), Color("ffc53d"), 2)
			for sx: int in [-1, 1]: b.add(Make.rod(0.08, 0.10, 0.5, 14), at(sx * 0.42, 0.52, -0.98, Vector3.ONE, Vector3(-PI / 2 + 0.25, 0, 0)), Color("c9d2dc"), 2)
			b.add(Make.block(Vector3(0.84, 0.46, 0.10), 0.04), at(0, 0.78, -0.72, Vector3.ONE, Vector3(-0.2, 0, 0)), c.lightened(0.1), 2)
		3:
			# A thick pencil, sharp end first.
			b.add(Make.rod(0.42, 0.42, 1.45, 6), at(0, 0.44, -0.18, Vector3.ONE, Vector3(PI / 2, 0, 0)), c, 1)
			b.add(Make.rod(0.42, 0.13, 0.52, 6), at(0, 0.44, 0.80, Vector3.ONE, Vector3(PI / 2, 0, 0)), Color("ecc890"), 3)
			b.add(Make.rod(0.13, 0.015, 0.20, 12), at(0, 0.44, 1.15, Vector3.ONE, Vector3(PI / 2, 0, 0)), dark, 1)
			b.add(Make.rod(0.44, 0.44, 0.22, 20), at(0, 0.44, -0.98, Vector3.ONE, Vector3(PI / 2, 0, 0)), Color("e9eef4"), 2)
			b.add(Make.rod(0.40, 0.36, 0.20, 20), at(0, 0.44, -1.18, Vector3.ONE, Vector3(-PI / 2, 0, 0)), Color("ff8fb0"), 0)
			for sx: int in [-1, 1]: b.add(Make.rod(0.05, 0.05, 0.62, 10), at(sx * 0.42, 0.26, 0.62, Vector3.ONE, Vector3(0, 0, PI / 2)), Color("c9d2dc"), 2); b.add(Make.rod(0.05, 0.05, 0.62, 10), at(sx * 0.42, 0.26, -0.62, Vector3.ONE, Vector3(0, 0, PI / 2)), Color("c9d2dc"), 2)
			b.add(Make.block(Vector3(0.86, 0.07, 0.34), 0.03, 2), at(0, 1.02, -0.95, Vector3.ONE, Vector3(0.12, 0, 0)), dark, 1); for sx: int in [-1, 1]: b.add(Make.block(Vector3(0.05, 0.34, 0.16), 0.02, 1), at(sx * 0.26, 0.84, -0.95), dark, 1)
			seat = Vector3(0, 0.42, -0.22)
	# The wheel in front of the seat.
	b.add(Make.hoop(0.15, 0.20, 20), at(0, seat.y + 0.40, 0.20, Vector3.ONE, Vector3(1.1, 0, 0)), Color("2a2a34"), 1); b.add(Make.rod(0.03, 0.03, 0.34, 8), at(0, seat.y + 0.26, 0.30, Vector3.ONE, Vector3(-0.5, 0, 0)), Color("9aa4b0"), 2)
	part(b.done(), frame)
	wheels.clear()
	for i in 4:
		var sx := -1.0 if i % 2 == 0 else 1.0
		var front := i < 2
		var hub := Node3D.new()
		hub.position = Vector3(sx * (0.62 if kart != 3 else 0.72), 0.26 if front else 0.31, 0.62 if front else -0.62)
		add_child(hub)
		wheels.append([hub, part(wheel(kart, 0.26 if front else 0.31, c), hub), sx, front, hub.position.y])
	frame.add_child(doll)
	doll.seated = true
	doll.fine = fine
	doll.dress(look)
	doll.yaw = float(look.kind)
	doll.position = seat
	doll.scale = Vector3.ONE * 1.08
	for f: MeshInstance3D in doll.feet: f.visible = false
	var o := Make.new()
	o.add(Make.ball(1.25, 24), at(0, 0, 0, Vector3(0.85, 0.85, 1.05)), Color.WHITE, 1)
	shell = MeshInstance3D.new()
	shell.mesh = o.done()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.75, 0.95, 1.0, 0.22)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.05
	m.rim_enabled = true
	m.rim = 1.0
	shell.material_override = m
	shell.position.y = 0.65
	shell.visible = false
	shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shell)
static func star(n: int, a: float, b: float) -> PackedVector2Array:
	var o := PackedVector2Array()
	for i in n * 2: var r := a if i % 2 == 0 else b; o.append(Vector2(sin(i * PI / n), cos(i * PI / n)) * r)
	return o
static func wheel(kart: int, r: float, c: Color) -> ArrayMesh:
	var b := Make.new()
	var on := Vector3(0, 0, PI / 2)
	match kart:
		0: # buttons
			b.add(Make.rod(r, r, 0.20, 22), at(0, 0, 0, Vector3.ONE, on), Color("2a2a34"), 1); b.add(Make.hoop(r * 0.72, r * 1.0, 22), at(0, 0, 0, Vector3(1, 2.4, 1), on), c.lerp(Color.WHITE, 0.25), 1)
			for i in 4: b.add(Make.rod(0.035, 0.035, 0.23, 8), at(0, cos(i * PI / 2 + 0.78) * r * 0.32, sin(i * PI / 2 + 0.78) * r * 0.32, Vector3.ONE, on), Color("fff1d6"), 1)
		1: # biscuits
			b.add(Make.rod(r, r, 0.17, 24), at(0, 0, 0, Vector3.ONE, on), Color("c98d4b"), 0); b.add(Make.rod(r * 0.85, r * 0.85, 0.20, 24), at(0, 0, 0, Vector3.ONE, on), Color("fff1d6"), 0); for i in 6: for sx: int in [-1, 1]: b.add(Make.ball(0.036, 8), at(sx * 0.10, cos(i * TAU / 6) * r * 0.55, sin(i * TAU / 6) * r * 0.55), Color("5b3322"), 1)
		2: # bottle caps
			b.add(Make.rod(r * 0.92, r * 0.92, 0.20, 20), at(0, 0, 0, Vector3.ONE, on), Color("e9eef4"), 2); b.add(Make.rod(r * 0.62, r * 0.62, 0.22, 20), at(0, 0, 0, Vector3.ONE, on), c, 2)
			for i in 14: b.add(Make.block(Vector3(0.21, 0.08, 0.055), 0.02, 1), at(0, cos(i * TAU / 14) * r * 0.95, sin(i * TAU / 14) * r * 0.95, Vector3.ONE, Vector3(i * TAU / 14, 0, 0)), Color("cfd8e2"), 2)
		3: # cotton reels
			for sx: int in [-1, 1]: b.add(Make.rod(r, r, 0.06, 22), at(sx * 0.10, 0, 0, Vector3.ONE, on), Color("d9a566"), 3)
			b.add(Make.rod(r * 0.82, r * 0.82, 0.16, 20), at(0, 0, 0, Vector3.ONE, on), c.lightened(0.15), 5); b.add(Make.rod(0.06, 0.06, 0.28, 10), at(0, 0, 0, Vector3.ONE, on), Color("5b3a2c"), 1)
	return b.done()
# From the driving to the picture.
# A round soft shadow: also there when the real ones are switched off, and it shows where a jump comes down.
func shade() -> void:
	if dark == null:
		var g := Gradient.new()
		g.set_color(0, Color(0.10, 0.06, 0.14, 0.55))
		g.set_color(1, Color(0.10, 0.06, 0.14, 0.0))
		g.set_offset(0, 0.25)
		var x := GradientTexture2D.new()
		x.gradient = g
		x.fill = GradientTexture2D.FILL_RADIAL
		x.fill_from = Vector2(0.5, 0.5)
		x.fill_to = Vector2(0.5, 0.0)
		dark = StandardMaterial3D.new()
		dark.albedo_texture = x
		dark.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var q := PlaneMesh.new()
	q.size = Vector2(1.9, 2.7)
	blob = MeshInstance3D.new()
	blob.mesh = q
	blob.material_override = dark
	blob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	blob.top_level = true
	add_child(blob)
func ghostly(a: float) -> void:
	for m: ShaderMaterial in [mat] + doll.skin + doll.fur: m.set_shader_parameter("thin", a)
	blob.visible = a <= 0.0
func follow(c: RefCounted, dt: float, t: float) -> void:
	var away: bool = c.safe > 0.0 and c.spin <= 0.0 and c.rescue <= 0.0 and fmod(t, 0.14) < 0.05
	visible = not away
	size = c.size
	var f: Vector3 = c.road.vec(c.road.T, c.s)
	var climb := atan2(f.y, Vector2(f.x, f.z).length()) if not c.air else clampf(c.vy * 0.045, -0.4, 0.5)
	nose = lerpf(nose, climb, 1.0 - exp(-12.0 * dt))
	var way: float = c.yaw + c.lean
	if c.spin > 0.0: way += (1.0 - c.spin / c.spin_all) * TAU * 2.0
	if c.trick: way += clampf(c.air_t * 2.4, 0.0, 1.0) * TAU
	var fwd := Vector3(cos(way), 0, sin(way))
	var side := Vector3.UP.cross(fwd)
	bank = lerpf(bank, atan(c.road.slant(c.s, 1.0)) if not c.air else 0.0, 1.0 - exp(-12.0 * dt))
	var b := Basis(side, Vector3.UP, fwd).rotated(side, -nose * cos(c.lean)).rotated(c.road.vec(c.road.T, c.s).normalized(), bank)
	global_transform = Transform3D(b.orthonormalized().scaled(Vector3.ONE * size), c.p + Vector3(0, sin(t * 40.0) * 0.012 if not c.air and c.v > 3.0 else 0.0, 0))
	var g: float = c.road.ground(c.s, c.d)
	blob.visible = g > -900.0 and c.rescue <= 0.0
	if blob.visible:
		var up: Vector3 = (Vector3.UP - c.road.vec(c.road.R, c.s) * c.road.slant(c.s, 1.0)).normalized()
		var bb := Basis(up.cross(fwd).normalized(), up, fwd).orthonormalized()
		blob.global_transform = Transform3D(bb.scaled(Vector3.ONE * size * clampf(1.0 - (c.p.y - g) * 0.12, 0.4, 1.0)), c.p + Vector3.UP * (g - c.p.y + 0.05))
	frame.rotation.z = lerpf(frame.rotation.z, clampf(c.steer * 0.05 + c.drift * 0.10, -0.2, 0.2), 1.0 - exp(-10.0 * dt))
	frame.rotation.x = lerpf(frame.rotation.x, -0.12 if c.boost > 0.0 else 0.0, 1.0 - exp(-8.0 * dt))
	spokes += c.v * dt / 0.28
	for w: Array in wheels:
		w[1].rotation.x = spokes
		w[0].rotation.y = -c.steer * 0.42 if w[3] else 0.0
		w[0].position.y = w[4] - (0.08 if c.air else 0.0)
	shell.visible = c.wrap > 0.0 and (c.wrap > 2.5 or fmod(t, 0.3) < 0.18)
	doll.ride(c, dt, 1.0 if c.done > 0.0 and c.place <= 3 else -1.0 if c.done > 0.0 else 0.0)
	var glow := Color.from_hsv(fmod(t * 1.4, 1.0), 0.45, 1.0, 0.45) if c.gold > 0.0 and (c.gold > 1.5 or fmod(t, 0.2) < 0.1) else Color(1, 1, 1, 0)
	mat.set_shader_parameter("flash", glow)
	for m: ShaderMaterial in doll.skin: m.set_shader_parameter("flash", glow)
