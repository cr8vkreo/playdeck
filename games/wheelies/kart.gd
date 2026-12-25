extends Node3D
# A kart and whoever sits in it. What lies about on the Block, on wheels: a high-top, a skateboard, a boombox, and one real hot rod.
const Make := preload("make.gd")
const Doll := preload("doll.gd")
const Body := preload("body.gd")
var doll := Doll.new()
var frame := Node3D.new()        # tips and rolls, the wheels stay down
var wheels: Array = []
var mat: ShaderMaterial
var shell: MeshInstance3D        # bubble wrap
var helm: Node3D                 # the steering wheel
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
# Its name, where one sits, the middle of the steering wheel, and the wheels: x, y, z, size, front and back.
const SORTS := [["kicks", Vector3(0, 0.44, -0.40), Vector3(0, 0.68, 0.20), [0.62, 0.27, 0.62, 0.90], [0.62, 0.30, -0.62, 1.0]],
	["deck", Vector3(0, 0.50, -0.34), Vector3(0, 0.70, 0.22), [0.60, 0.26, 0.62, 0.95], [0.60, 0.26, -0.62, 0.95]],
	["boom", Vector3(0, 0.38, -0.32), Vector3(0, 0.68, 0.20), [0.64, 0.29, 0.60, 0.86], [0.66, 0.32, -0.62, 0.96]],
	["rod", Vector3(0, 0.36, -0.34), Vector3(0, 0.68, 0.20), [0.60, 0.26, 0.74, 0.76], [0.62, 0.34, -0.60, 1.0]]]
const ROUND := {kicks = 0.30, deck = 0.275, boom = 0.335, rod = 0.34}
const TILT := 0.9273             # how far the steering wheel leans
func part(what: String, on: Node3D) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = Body.pack("karts/" + what, fine).mesh
	n.material_override = mat
	on.add_child(n)
	return n
func dress(look: Dictionary, kart: int) -> void:
	kind = kart
	mat = Body.coat(Color(Doll.TONES[look.tone]))
	add_child(frame)
	shade()
	var q: Array = SORTS[kart]
	part(q[0], frame)
	helm = Node3D.new()
	helm.position = q[2]
	helm.rotation.x = -TILT
	frame.add_child(helm)
	part("wheel", helm)
	wheels.clear()
	for i in 4:
		var sx := -1.0 if i % 2 == 0 else 1.0
		var front := i < 2
		var w: Array = q[3] if front else q[4]
		var hub := Node3D.new()
		hub.position = Vector3(sx * w[0], w[1], w[2])
		add_child(hub)
		var turn := Node3D.new()
		hub.add_child(turn)
		var m := part(q[0] + "wheel", turn)
		m.scale = Vector3.ONE * w[3]
		if sx < 0.0: m.rotation.y = PI
		wheels.append([hub, turn, sx, front, w[1], ROUND[q[0]] * w[3]])
	frame.add_child(doll)
	doll.seated = true
	doll.fine = fine
	doll.dress(look)
	doll.position = q[1]
	doll.scale = Vector3.ONE * 1.08
	doll.hold((q[2] - q[1]) / 1.08, 0.17 / 1.08)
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
var hazy := false
func ghostly(a: float) -> void:
	mat.set_shader_parameter("thin", a)
	doll.ghostly(a)
	blob.visible = a <= 0.0
func follow(c: RefCounted, dt: float, t: float) -> void:
	var away: bool = c.safe > 0.0 and c.spin <= 0.0 and c.rescue <= 0.0 and fmod(t, 0.28) < 0.14      # just been hit, and safe for a moment: you see through it now and then, but it never goes
	if away != hazy:
		hazy = away
		ghostly(0.5 if away else 0.0)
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
	spokes += c.v * dt
	helm.rotation = (Basis(Vector3.RIGHT, -TILT) * Basis(Vector3.UP, -doll.body.turn * 1.1)).get_euler()
	for w: Array in wheels:
		w[1].rotation.x = fposmod(spokes / w[5], TAU)
		w[0].rotation.y = -c.steer * 0.42 if w[3] else 0.0
		w[0].position.y = w[4] - (0.08 if c.air else 0.0)
	shell.visible = c.wrap > 0.0 and (c.wrap > 2.5 or fmod(t, 0.3) < 0.18)
	doll.ride(c, dt, 1.0 if c.done > 0.0 and c.place <= 3 else -1.0 if c.done > 0.0 else 0.0)
	var glow := Color.from_hsv(fmod(t * 1.4, 1.0), 0.45, 1.0, 0.45) if c.gold > 0.0 and (c.gold > 1.5 or fmod(t, 0.2) < 0.1) else Color(1, 1, 1, 0)
	mat.set_shader_parameter("flash", glow)
	doll.flash(glow)
