extends "res://body.gd"
# Somebody you see: the person, what hangs on them, and the movement they are in. What they do is decided in job.gd.
const Person := preload("res://person.gd")
const Clips := preload("res://moves.gd")
const TONES := [Color("ff8a1e"), Color("19d3c5"), Color("ff3d8b"), Color("ffe14a")]
var fig := Person.new()
var who := "cass"
var size := 1.0
var yaw := 0.0
var box: Node3D = null            # the sampler on her back
var face_: ShaderMaterial = null
var bits: Array = []              # [node, bone, where it sits]
var tone := Color.WHITE
var fade := 0.0
static var stuff := {}
static func paint(c: Color, rough := 0.5, metal := 0.0, glow := 0.0) -> StandardMaterial3D:
	var k := [c, rough, metal, glow]
	if not stuff.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_color = c; m.roughness = rough; m.metallic = metal; m.metallic_specular = 0.4
		if glow > 0.0: m.emission_enabled = true; m.emission = c; m.emission_energy_multiplier = glow
		stuff[k] = m
	return stuff[k]
static func part(up: Node3D, mesh: Mesh, at: Vector3, mat: Material, turn := Vector3.ZERO, scale_ := Vector3.ONE) -> MeshInstance3D:
	var o := MeshInstance3D.new()
	o.mesh = mesh; o.material_override = mat; o.position = at; o.rotation = turn; o.scale = scale_
	up.add_child(o)
	return o
static func cube(x: float, y: float, z: float) -> BoxMesh: var m := BoxMesh.new(); m.size = Vector3(x, y, z); return m
static func rod(a: float, b: float, h: float, n := 18) -> CylinderMesh: var m := CylinderMesh.new(); m.top_radius = a; m.bottom_radius = b; m.height = h; m.radial_segments = n; m.rings = 1; return m
static func ring(a: float, b: float) -> TorusMesh: var m := TorusMesh.new(); m.inner_radius = a; m.outer_radius = b; m.rings = 28; m.ring_segments = 10; return m
func make(name_: String, paint_ := {}) -> void:
	who = name_
	add_child(fig)
	fig.build(name_, paint_)
	fig.rotation.y = PI
	setup(fig.skel, {}, {}, Vector3.BACK)
	size = float(fig.info.tall) / 1.80
	actor.play("idle")
	if who == "cass": wear()
	else: badge()
	step(1.0 / 60.0)
# Headphones round the neck, the sampler on the back with a strap across.
func wear() -> void:
	var h := Node3D.new()
	var dark := paint(Color("1b1b20"), 0.35); var steel := paint(Color("b9bcc4"), 0.3, 0.8); var warm := paint(Color("ef6a1f"), 0.45)
	part(h, ring(0.098, 0.116), Vector3.ZERO, dark, Vector3.ZERO, Vector3(1.0, 1.3, 1.05))
	for s: float in [-1.0, 1.0]:
		part(h, rod(0.046, 0.046, 0.030, 22), Vector3(s * 0.072, -0.006, 0.108), dark, Vector3(1.25, 0, s * -0.42))
		part(h, rod(0.036, 0.036, 0.034, 22), Vector3(s * 0.073, -0.004, 0.110), warm, Vector3(1.25, 0, s * -0.42))
		part(h, rod(0.016, 0.016, 0.037, 14), Vector3(s * 0.074, -0.003, 0.111), steel, Vector3(1.25, 0, s * -0.42))
	hang(h, "neck_01", Vector3(0, -0.012, 0.022), Vector3(0.42, 0, 0))
	box = Node3D.new()
	part(box, cube(0.30, 0.34, 0.055), Vector3.ZERO, paint(Color("d9d2c2"), 0.5))
	part(box, cube(0.312, 0.05, 0.062), Vector3(0, -0.155, 0), paint(Color("5b4a3a"), 0.6)); part(box, cube(0.312, 0.05, 0.062), Vector3(0, 0.155, 0), paint(Color("5b4a3a"), 0.6))
	var q := QuadMesh.new(); q.size = Vector2(0.272, 0.27); face_ = ShaderMaterial.new(); face_.shader = preload("res://shaders/pads.gdshader")
	part(box, q, Vector3(0, 0, -0.0285), face_, Vector3(0, PI, 0))
	hang(box, "spine_03", Vector3(0, -0.015, -0.118), Vector3(-0.02, 0, 0))
func badge() -> void:
	var b := Node3D.new()
	part(b, cube(0.05, 0.07, 0.006), Vector3.ZERO, paint(Color("e8b53a"), 0.3, 0.8))
	hang(b, "spine_03", Vector3(0.115, 0.150, 0.204), Vector3(-0.10, 0.30, 0))
	var t := Node3D.new()
	part(t, rod(0.022, 0.018, 0.20), Vector3.ZERO, paint(Color("17171b"), 0.4), Vector3(PI / 2, 0, 0)); part(t, rod(0.030, 0.024, 0.05), Vector3(0, 0, 0.12), paint(Color("17171b"), 0.4), Vector3(PI / 2, 0, 0))
	hang(t, "pelvis", Vector3(-0.222, 0.0, 0.03), Vector3(PI / 2 - 0.12, 0, 0))        # a torch on the belt
func hang(n: Node3D, bone: String, at: Vector3, turn := Vector3.ZERO) -> void:
	fig.skel.add_child(n)
	bits.append([n, fig.index[bone], Transform3D(Basis.from_euler(turn), at)])
func pads(bar: float, beat: float, on := 1.0) -> void:
	if face_: face_.set_shader_parameter("bar", bar); face_.set_shader_parameter("beat", beat); face_.set_shader_parameter("on", on)
func track(n: int, live: bool) -> void:
	tone = TONES[clampi(n, 0, 3)]
	if face_: face_.set_shader_parameter("tone", tone)
	fig.echo(tone, 0.0 if live else 0.85)
func ahead() -> Vector3: return Vector3(-sin(yaw), 0, -cos(yaw))
static func turned(d: Vector3) -> float: return atan2(-d.x, -d.z)
func show_(dt: float) -> void:
	rotation.y = yaw
	step(dt)
	fig.finish()
	for b: Array in bits: b[0].transform = fig.skel.get_bone_global_pose(b[1]) * (b[2] as Transform3D)
func head() -> Vector3: return actor.spot(5, Vector3(0, 0.08, 0))
