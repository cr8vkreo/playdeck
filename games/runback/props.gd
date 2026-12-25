extends Node3D
# What moves in the place: the lever, the wheels, the beams, the eye over the door, the tape and the gold records.
const P := preload("res://performer.gd")
var job: Node
var lever := 0.0
var wheel := [0.0, 0.0]
var arm: Node3D = null
var rims: Array[Node3D] = []
var lights: Array = []            # a small lamp over each wheel: [material, since]
var beams: ShaderMaterial = null
var rays: Array[MeshInstance3D] = []
var eye: Node3D = null
var fans: Array = []              # [mesh instance, material] for the guard and the eye
var goods: Array[Node3D] = []
var reels: Array[Node3D] = []
var clock := 0.0
var glow := 1.0
var count := 0
func build() -> void:
	var t: Dictionary = job.told_
	var steel := P.paint(Color("c3c6cf"), 0.25, 0.85)
	var dark := P.paint(Color("202228"), 0.4, 0.3)
	var red := P.paint(Color("d8232f"), 0.35)
	arm = Node3D.new()
	add_child(arm)
	arm.position = job._v(t.lever) + Vector3(-0.06, -0.10, 0)
	P.part(arm, P.rod(0.022, 0.022, 0.34), Vector3(0.07, 0.17, 0), steel, Vector3(0, 0, -0.35))
	P.part(arm, P.rod(0.028, 0.028, 0.30), Vector3(0.13, 0.33, 0), red, Vector3(PI / 2, 0, 0))
	P.part(self, P.cube(0.10, 0.42, 0.24), job._v(t.lever) + Vector3(-0.06, -0.10, 0), dark)
	for i in 2:
		var r := Node3D.new()
		add_child(r)
		r.position = job._v(t.wheels[i]) + Vector3(0, 0, 0.04)
		P.part(r, P.ring(0.225, 0.265), Vector3.ZERO, red, Vector3(PI / 2, 0, 0))
		for a in 3: P.part(r, P.rod(0.016, 0.016, 0.48), Vector3.ZERO, steel, Vector3(0, 0, a * PI / 3.0))
		P.part(r, P.rod(0.055, 0.07, 0.09), Vector3(0, 0, 0.0), steel, Vector3(PI / 2, 0, 0))
		P.part(self, P.rod(0.03, 0.03, 0.10), job._v(t.wheels[i]) - Vector3(0, 0, 0.04), steel, Vector3(PI / 2, 0, 0))
		rims.append(r)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		P.part(self, P.rod(0.035, 0.035, 0.03), job._v(t.wheels[i]) + Vector3(0.42, 0.42, -0.02), m, Vector3(PI / 2, 0, 0))
		lights.append(m)
	beams = ShaderMaterial.new()
	beams.shader = preload("res://shaders/beam.gdshader")
	var z: Array = t.laser_z
	for x: float in t.lasers:
		for y: float in [0.3, 0.75, 1.2, 1.65, 2.1]:
			for turn: float in [0.0, PI / 2]:
				var q := QuadMesh.new()
				q.size = Vector2(z[0] - z[1], 0.07)
				var b := P.part(self, q, Vector3(x, y, (z[0] + z[1]) * 0.5), beams)
				b.basis = Basis(Vector3.UP, PI / 2) * Basis(Vector3.RIGHT, turn)
				b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				rays.append(b)
	eye = Node3D.new()
	add_child(eye)
	eye.position = job._v(t.eye) + Vector3(0, 0.30, 0.02)
	P.part(eye, P.cube(0.11, 0.11, 0.26), Vector3(0, 0, -0.10), P.paint(Color("e6e2d8"), 0.4))
	P.part(eye, P.rod(0.035, 0.035, 0.05), Vector3(0, 0, -0.245), dark, Vector3(PI / 2, 0, 0))
	P.part(eye, P.rod(0.012, 0.012, 0.01), Vector3(0.035, 0.035, -0.235), P.paint(Color("ff2030"), 0.4, 0.0, 3.0), Vector3(PI / 2, 0, 0))
	P.part(self, P.rod(0.02, 0.02, 0.2), eye.position + Vector3(0, 0.12, 0), dark)
	for tone: Color in [Color("ffc14a"), Color("ff3040")]:
		var m := MeshInstance3D.new()
		m.mesh = ImmediateMesh.new()
		var s := ShaderMaterial.new()
		s.shader = preload("res://shaders/fan.gdshader")
		s.set_shader_parameter("tone", tone)
		m.material_override = s
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		fans.append([m, s])
	for i in 4:
		var n := Node3D.new()
		add_child(n)
		if i == 0: _tape(n)
		else: _gold(n)
		goods.append(n)
# The master: a big metal reel in its can, with the name on a strip.
func _tape(n: Node3D) -> void:
	var gold := P.paint(Color("f1b63a"), 0.25, 0.85)
	var brown := P.paint(Color("4a2a18"), 0.35, 0.1)
	P.part(n, P.rod(0.155, 0.155, 0.008, 40), Vector3(0, 0.025, 0), gold)
	P.part(n, P.rod(0.155, 0.155, 0.008, 40), Vector3(0, -0.025, 0), gold)
	P.part(n, P.rod(0.125, 0.125, 0.044, 32), Vector3.ZERO, brown)
	P.part(n, P.rod(0.045, 0.045, 0.060, 24), Vector3.ZERO, P.paint(Color("f4efe4"), 0.5))
	for a in 3: P.part(n, P.rod(0.030, 0.030, 0.062, 18), Vector3(cos(a * TAU / 3) * 0.095, 0, sin(a * TAU / 3) * 0.095), P.paint(Color("2a1a10"), 0.5))
func _gold(n: Node3D) -> void:
	P.part(n, P.rod(0.150, 0.150, 0.010, 44), Vector3.ZERO, P.paint(Color("f1b63a"), 0.16, 0.9))
	for r: float in [0.07, 0.09, 0.11, 0.13]: P.part(n, P.ring(r - 0.002, r + 0.002), Vector3(0, 0.005, 0), P.paint(Color("a87414"), 0.4, 0.7))
	P.part(n, P.rod(0.048, 0.048, 0.013, 28), Vector3.ZERO, P.paint(Color("8a1420"), 0.5))
	P.part(n, P.rod(0.006, 0.006, 0.016, 10), Vector3.ZERO, P.paint(Color("101010"), 0.5))
func reset() -> void:
	lever = 0.0
	wheel = [0.0, 0.0]
	glow = 1.0
func show_(t: int) -> void:
	arm.rotation.z = lerpf(0.0, -1.25, smoothstep(0.0, 1.0, lever))
	for i in 2:
		rims[i].rotation.z = -wheel[i]
		var since: int = t - job.wheels[i]
		lights[i].albedo_color = Color("3dff7a") if job.vault_open() else (Color("ffd24a") if since >= 0 and since < job.TOGETHER else Color("ff2030") * 0.7)
	eye.rotation.y = job.eye_yaw
	eye.rotation.x = -0.45
	for i in goods.size():
		var q: Dictionary = job.things[i]
		var n := goods[i]
		var c: Node3D = null
		if q.by >= 0: c = job.crew[q.by]
		if c and c.visible:                                   # in her right hand, hanging down
			var h: Transform3D = c.fig.skel.global_transform * c.fig.skel.get_bone_global_pose(c.fig.index["hand_r"])
			var side: Vector3 = c.global_basis.x
			n.transform = Transform3D(Basis(Vector3(0, 0, 1).rotated(Vector3.UP, c.rotation.y), side, Vector3.UP).orthonormalized(), h * Vector3(0.0, 0.0, 0.0) + (h.basis * (c.fig.skel.get_bone_rest(c.fig.skel.find_bone("hand_r")).basis.inverse() * Vector3.ZERO)) + Vector3(0, -0.17, 0) + side * 0.03)
		else:
			var spin := clock * 0.9 if q.at == q.start else 0.0
			var tilt := 0.0 if i == 0 and q.at != q.start else 1.15
			if q.safe or q.at != q.start: tilt = 0.0
			n.transform = Transform3D(Basis(Vector3.UP, spin) * Basis(Vector3.RIGHT, tilt), q.at + (Vector3(0, 0.22 + 0.02 * sin(clock * 2.0), 0) if q.at == q.start else Vector3.ZERO))
			if i == 3 and q.at == q.start: n.transform = Transform3D(Basis(Vector3.FORWARD, PI / 2), Vector3(-3.905, 1.56, -7.5))
func tick(dt: float) -> void:
	clock += dt
	glow = move_toward(glow, 1.0 if job.lasers else 0.0, dt * 9.0)
	beams.set_shader_parameter("on", glow)
	beams.set_shader_parameter("clock", fmod(clock, 600.0))
	for r in rays: r.visible = glow > 0.02
	count += 1
	for f: Array in fans: f[1].set_shader_parameter("clock", fmod(clock, 600.0))
	if DisplayServer.get_name() == "headless": return
	var g: Node3D = job.guard
	fans[0][0].visible = g.up() and g.state != "turned"
	fans[0][1].set_shader_parameter("tone", Color("ffc14a").lerp(Color("ff2030"), g.worry))
	if count % 2 == 0 and g.up(): _fan(fans[0][0], g.position, g.rotation.y + g.actor.look.x, 0.70, 8.0, 26)
	elif count % 2 == 1:
		var e: Vector3 = job._v(job.told_.eye)
		_fan(fans[1][0], Vector3(e.x, 0, e.z), job.eye_yaw, 0.40, 6.4, 14)
func _fan(m: MeshInstance3D, p: Vector3, yaw: float, wide: float, far_: float, many: int) -> void:
	var q: ImmediateMesh = m.mesh
	q.clear_surfaces()
	q.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var boxes: Array = job.stage.boxes().filter(func (b: Array) -> bool: return b[4] > 1.25 and b[0] < p.x + far_ and b[2] > p.x - far_ and b[1] < p.z + far_ and b[3] > p.z - far_)
	var last := Vector3.ZERO
	for i in many + 1:
		var a := yaw + lerpf(-wide, wide, i / float(many))
		var d := Vector3(-sin(a), 0, -cos(a))
		var best := far_
		for b: Array in boxes:
			var lo := 0.0
			var hi := best
			for x: Array in [[p.x, d.x, b[0], b[2]], [p.z, d.z, b[1], b[3]]]:
				if absf(x[1]) < 0.0001:
					if x[0] < x[2] or x[0] > x[3]: hi = -1.0
					continue
				var t0: float = (x[2] - x[0]) / x[1]
				var t1: float = (x[3] - x[0]) / x[1]
				lo = maxf(lo, minf(t0, t1))
				hi = minf(hi, maxf(t0, t1))
			if lo < hi: best = lo
		var e := p + d * best + Vector3(0, 0.03, 0)
		if i > 0:
			for v: Array in [[p + Vector3(0, 0.03, 0), 0.0, i - 0.5], [last, (last - p).length() / far_, i - 1.0], [e, best / far_, float(i)]]:
				q.surface_set_uv(Vector2(v[1], v[2] / many))
				q.surface_add_vertex(v[0])
		last = e
	q.surface_end()
