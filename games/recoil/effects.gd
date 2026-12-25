extends Node3D
# Fire, smoke, sparks, dust, marks, cases and magazines on the ground. A fixed number of each, so a long day stays smooth.
const Kit := preload("kit.gd")
const Gun := preload("gun.gd")
const MANY := 260
const MARKS := 140
var yard: Node3D; var cam: Camera3D; var view: Node3D; var sounds: Node
var crowd := MultiMesh.new(); var bits: Array = []; var next := 0
var marks := MultiMesh.new(); var marked := 0
var cases: Array = []; var case_at := 0; var mags: Array = []; var mag_at := 0
var flash := Node3D.new(); var fire: ShaderMaterial; var fire2: ShaderMaterial; var lamp := OmniLight3D.new(); var lit := 1.0; var smoke := 0.0; var wisp := 0.0; var luck := RandomNumberGenerator.new(); var low := false; var drift := 0.0
class Bit:
	var p := Vector3.ZERO; var v := Vector3.ZERO; var age := 9.0; var life := 1.0; var a := 0.1; var b := 0.1; var kind := 0.0; var fall := 0.0; var drag := 0.0; var long := 1.0; var seed := 0.0; var turn := 0.0; var c := Color.WHITE; var spin := 0.0
class Loose:
	var node: MeshInstance3D; var v := Vector3.ZERO; var w := Vector3.ZERO; var life := 0.0; var grow := 1.0; var from := 1.0; var still := false; var kind := ""; var hits := 0; var flat := 0.01
func build(y: Node3D, c: Camera3D, v: Node3D, s: Node) -> void:
	yard = y; cam = c; view = v; sounds = s; luck.randomize(); var q := QuadMesh.new(); q.size = Vector2(2, 2)
	crowd.transform_format = MultiMesh.TRANSFORM_3D; crowd.use_colors = true; crowd.use_custom_data = true; crowd.mesh = q; crowd.instance_count = MANY; crowd.visible_instance_count = 0; var m := MultiMeshInstance3D.new(); m.multimesh = crowd; var k := ShaderMaterial.new(); k.shader = preload("shaders/puff.gdshader"); k.set_shader_parameter("grain", Kit.picture("grain")); m.material_override = k; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.custom_aabb = AABB(Vector3(-200, -10, -300), Vector3(400, 100, 400)); add_child(m)
	for i in MANY: bits.append(Bit.new())
	var q2 := QuadMesh.new(); q2.size = Vector2.ONE; marks.transform_format = MultiMesh.TRANSFORM_3D; marks.use_colors = true; marks.mesh = q2; marks.instance_count = MARKS; marks.visible_instance_count = 0; var d := MultiMeshInstance3D.new(); d.multimesh = marks; var dk := ShaderMaterial.new(); dk.shader = preload("shaders/mark.gdshader"); dk.set_shader_parameter("grain", Kit.picture("grain")); d.material_override = dk; d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; d.custom_aabb = m.custom_aabb; add_child(d)
	var all: Dictionary = Gun.read("res://guns/bits.txt").parts; var brass := ShaderMaterial.new(); brass.shader = preload("shaders/gun.gdshader"); brass.set_shader_parameter("grain", Kit.picture("grain"))
	for i in 22: var o := Loose.new(); o.node = MeshInstance3D.new(); o.node.material_override = brass; o.node.visible = false; o.node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(o.node); o.node.set_meta("all", all); cases.append(o)
	for i in 5: var o := Loose.new(); o.node = MeshInstance3D.new(); o.node.material_override = brass; o.node.visible = false; add_child(o.node); mags.append(o)
	cam.add_child(flash); flash.visible = false; fire = ShaderMaterial.new(); fire.shader = preload("shaders/flash.gdshader"); fire.set_shader_parameter("grain", Kit.picture("grain")); fire.set_shader_parameter("lens", view.fov); fire2 = fire.duplicate(); fire2.set_shader_parameter("side", 1.0)
	var f := MeshInstance3D.new(); var fq := QuadMesh.new(); fq.size = Vector2(0.30, 0.30); f.mesh = fq; f.material_override = fire; f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; flash.add_child(f)
	for i in 2: var g := MeshInstance3D.new(); var gq := QuadMesh.new(); gq.size = Vector2(0.34, 0.16); g.mesh = gq; g.material_override = fire2; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.transform = Transform3D(Basis(Vector3(0, 0, -1), Vector3(1, 0, 0) if i == 0 else Vector3(0, 1, 0), Vector3(0, 1, 0) if i == 0 else Vector3(-1, 0, 0)), Vector3(0, 0, -0.17)); flash.add_child(g)
	for c2: Node in flash.get_children(): (c2 as MeshInstance3D).extra_cull_margin = 4.0
	lamp.omni_range = 7.0; lamp.light_color = Color("ffb566"); lamp.light_energy = 0.0; lamp.omni_attenuation = 1.4; lamp.visible = false; cam.add_child(lamp)
func ratio() -> float: return tan(deg_to_rad(cam.fov) * 0.5) / tan(deg_to_rad(view.fov) * 0.5)
func out(p: Vector3) -> Vector3: var r := ratio(); return cam.global_transform * Vector3(p.x * r, p.y * r, p.z)      # from the weapon's lens to the world's
func puff(p: Vector3, v: Vector3, life: float, a: float, b: float, kind: float, c: Color, fall := 0.0, drag := 2.0, long := 1.0) -> void:
	next = (next + 1) % MANY; var q: Bit = bits[next]; q.p = p; q.v = v; q.age = 0.0; q.life = life; q.a = a; q.b = b; q.kind = kind; q.c = c; q.fall = fall; q.drag = drag; q.long = long; q.seed = luck.randf(); q.turn = luck.randf() * TAU; q.spin = luck.randf_range(-0.8, 0.8)
func r3(s: float) -> Vector3: return Vector3(luck.randf_range(-s, s), luck.randf_range(-s, s), luck.randf_range(-s, s))
func fired(size: float, scoped: bool) -> void:
	if scoped: return
	for m: ShaderMaterial in [fire, fire2]: m.set_shader_parameter("lens", view.fov)      # the eye moves closer to a pistol's sights
	flash.position = view.muzzle_at; flash.rotation.z = luck.randf() * TAU; flash.scale = Vector3.ONE * size * luck.randf_range(0.8, 1.25); fire.set_shader_parameter("seed", luck.randf() * 9.0); fire2.set_shader_parameter("seed", luck.randf() * 9.0); lit = 0.0; flash.visible = true; lamp.position = view.muzzle_at * Vector3(1, 1, 1.0) + Vector3(0, 0.05, -0.1); lamp.visible = not low
	smoke = minf(1.0, smoke + 0.12 * size); var p := out(view.muzzle_at); var f := -cam.global_basis.z
	if luck.randf() < 0.75: puff(p + f * 0.15, f * luck.randf_range(1.2, 2.6) + r3(0.3), 0.45, 0.03, 0.16 * size, 0.0, Color(0.72, 0.70, 0.66, 0.16), -0.4, 4.0)
func tracer(to: Vector3) -> void:
	var p := out(view.muzzle_at); var d := to - p; var n := d.length(); if n < 7.0: return
	d /= n; puff(p + d * 2.0, d * 330.0, (n - 2.0) / 330.0, 0.010, 0.013, 1.0, Color(1.0, 0.78, 0.42, 0.55), 0.0, 0.0, 190.0)
func streak(from: Vector3, to: Vector3) -> void:      # somebody else's bullet
	var d := to - from; var n := d.length(); if n < 6.0: return
	d /= n; puff(from + d * 1.5, d * 260.0, (n - 1.5) / 260.0, 0.012, 0.015, 1.0, Color(1.0, 0.74, 0.40, 0.70), 0.0, 0.0, 150.0)
func flare(at: Vector3, dir: Vector3, size: float) -> void:
	var big := clampf(cam.global_position.distance_to(at) / 14.0, 1.0, 2.2); puff(at + dir * 0.08, Vector3.ZERO, 0.045, 0.13 * size * big, 0.19 * size * big, 3.0, Color(1.0, 0.76, 0.42, 1.0), 0.0, 0.0)
	if not low: puff(at + dir * 0.15, dir * 1.4 + r3(0.2), 0.4, 0.03, 0.15 * size, 0.0, Color(0.72, 0.70, 0.66, 0.14), -0.4, 4.0)
func struck(r: Dictionary, dir: Vector3) -> void:      # what jumps out of what was hit
	var n: Vector3 = r.normal; var p: Vector3 = r.at + n * 0.02; var back := (dir - 2.0 * dir.dot(n) * n).normalized(); var near := cam.global_position.distance_to(p); var big := clampf(near / 22.0, 1.0, 2.6)
	match r.kind:
		"dirt", "bag":
			var c := Color(0.62, 0.53, 0.42, 0.62); for i in 4: puff(p, n * luck.randf_range(0.8, 3.4) + r3(0.7), luck.randf_range(0.5, 1.0), 0.05 * big, luck.randf_range(0.20, 0.42) * big, 0.0, c, 1.6, 3.2)
			for i in 5: puff(p, n * luck.randf_range(1.5, 4.5) + r3(1.4), 0.6, 0.010 * big, 0.008 * big, 2.0, Color(0.36, 0.28, 0.20), 9.8, 0.4)
		"stone":
			for i in 3: puff(p, n * luck.randf_range(0.6, 2.4) + r3(0.4), luck.randf_range(0.45, 0.8), 0.04 * big, luck.randf_range(0.14, 0.30) * big, 0.0, Color(0.70, 0.68, 0.64, 0.55), 0.5, 3.4)
			for i in 6: puff(p, back * luck.randf_range(1, 5) + n * 1.5 + r3(1.5), 0.55, 0.009 * big, 0.006 * big, 2.0, Color(0.55, 0.53, 0.50), 9.8, 0.4)
			for i in 2: puff(p, back * luck.randf_range(4, 9) + r3(2.0), 0.16, 0.006, 0.003, 1.0, Color(1.0, 0.70, 0.35), 6.0, 1.0, 9.0)
		"wood":
			for i in 2: puff(p, n * luck.randf_range(0.5, 1.6) + r3(0.3), 0.5, 0.03 * big, 0.17 * big, 0.0, Color(0.70, 0.58, 0.42, 0.45), 0.6, 3.4)
			for i in 7: puff(p, n * luck.randf_range(1.0, 4.0) + r3(1.3), 0.6, 0.012 * big, 0.008 * big, 2.0, Color(0.72, 0.56, 0.34) * luck.randf_range(0.7, 1.2), 9.8, 0.8)
		"steel":
			puff(p, Vector3.ZERO, 0.09, 0.10 * big, 0.16 * big, 3.0, Color(1.0, 0.72, 0.36, 0.9), 0.0, 0.0)
			for i in 9: puff(p, back * luck.randf_range(2, 8) + n * luck.randf_range(0, 3) + r3(3.0), luck.randf_range(0.12, 0.34), 0.006 * big, 0.003 * big, 1.0, Color(1.0, luck.randf_range(0.55, 0.85), 0.30), 9.0, 1.4, 8.0)
			puff(p, n * 0.6, 0.6, 0.03 * big, 0.14 * big, 0.0, Color(0.6, 0.6, 0.6, 0.30), -0.4, 3.0)
		"flesh":
			for i in 3: puff(p, n * luck.randf_range(0.3, 1.5) + dir * 0.8 + r3(0.5), luck.randf_range(0.28, 0.45), 0.03 * big, luck.randf_range(0.10, 0.20) * big, 0.0, Color(0.34, 0.09, 0.07, 0.50), 2.5, 4.0)
			for i in 3: puff(p, n * luck.randf_range(0.6, 2.2) + r3(0.8), 0.35, 0.007 * big, 0.005 * big, 2.0, Color(0.30, 0.05, 0.04), 9.8, 0.6)
		"paper": for i in 3: puff(p, n * luck.randf_range(0.3, 1.2) + r3(0.4), 0.7, 0.008, 0.006, 2.0, Color(0.93, 0.91, 0.85), 3.0, 3.0)
	if r.target == null and r.kind in ["stone", "wood", "steel"]:
		var up := Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT; var b := Basis.looking_at(-n, up) * Basis(Vector3(0, 0, 1), luck.randf() * TAU); var s := 0.075 if r.kind == "stone" else 0.055; var i := marked % MARKS; marked += 1; marks.visible_instance_count = mini(marked, MARKS); marks.set_instance_transform(i, Transform3D(b.scaled(Vector3.ONE * s), r.at + n * 0.004)); marks.set_instance_color(i, Color({stone = 0.0, wood = 0.34, steel = 0.67}[r.kind], luck.randf(), 0, 1))
func case_out(kind: String, push: Vector3) -> void:
	case_at = (case_at + 1) % cases.size(); var o: Loose = cases[case_at]; var all: Dictionary = o.node.get_meta("all"); o.kind = kind; o.node.mesh = all[kind].mesh; o.from = ratio(); o.grow = 0.0; o.still = false; o.life = 7.0; o.hits = 0; o.flat = 0.005 if kind != "shell" else 0.010; var b := cam.global_basis
	o.node.global_transform = Transform3D(b.scaled(Vector3.ONE * o.from), out(view.eject_at)); o.v = push + b * Vector3(luck.randf_range(1.6, 2.6), luck.randf_range(1.2, 2.0), luck.randf_range(0.1, 0.9)); o.w = Vector3(luck.randf_range(-9, 9), luck.randf_range(-26, -8), luck.randf_range(-9, 9)); o.node.visible = view.gun.visible
func mag_out(mesh: Mesh, at: Transform3D, look: Material, push: Vector3) -> void:
	mag_at = (mag_at + 1) % mags.size(); var o: Loose = mags[mag_at]; o.node.mesh = mesh; var paint: ShaderMaterial = look.duplicate(); paint.set_shader_parameter("lens", 0.0); o.node.material_override = paint; o.kind = "mag"; o.from = ratio(); o.grow = 0.0; o.still = false; o.life = 24.0; o.hits = 0; o.flat = 0.014; o.node.global_transform = Transform3D((cam.global_basis * at.basis).scaled(Vector3.ONE * o.from), out(at.origin)); var b := cam.global_basis; o.v = push + b * Vector3(-0.35, -1.6, 0.0); o.w = Vector3(luck.randf_range(-3, 3), luck.randf_range(-2, 2), luck.randf_range(-5, 5)); o.node.visible = true
func _loose(o: Loose, dt: float) -> void:
	if not o.node.visible: return
	o.life -= dt; if o.life <= 0.0: o.node.visible = false; return
	if o.still: return
	o.v.y -= 9.8 * dt; var p := o.node.global_position; var to := p + o.v * dt; var q := PhysicsRayQueryParameters3D.create(p, to + o.v.normalized() * o.flat, 16); var h := yard.get_world_3d().direct_space_state.intersect_ray(q); o.grow = minf(1.0, o.grow + dt * 3.5); var size := lerpf(o.from, 1.0, o.grow); var turn := Basis.from_euler(o.w * dt) * o.node.global_basis.orthonormalized()
	if not h.is_empty():
		var n: Vector3 = h.normal; to = h.position + n * o.flat; o.v = o.v.bounce(n) * Vector3(0.45, 0.34, 0.45); o.w *= 0.55; o.hits += 1
		if o.hits <= 2: sounds.at("magfall" if o.kind == "mag" else "hull" if o.kind == "shell" else "case", to, cam.global_position, -14.0 - o.hits * 5.0 if o.kind != "mag" else -7.0 - o.hits * 6.0)
		if n.y > 0.6 and absf(o.v.y) < 0.5: o.still = true; var z := turn.z; z.y = 0.0; z = z.normalized() if z.length() > 0.1 else Vector3.RIGHT; turn = Basis(z.cross(Vector3.UP) * -1.0, Vector3.UP, z).orthonormalized() if o.kind != "mag" else Basis(Vector3.UP, -Vector3.UP.cross(z) * -1.0, z).orthonormalized()
	o.node.global_transform = Transform3D(turn.scaled(Vector3.ONE * size), to)
func step(dt: float) -> void:
	lit += dt / 0.050
	if flash.visible: fire.set_shader_parameter("age", clampf(lit, 0, 1)); fire2.set_shader_parameter("age", clampf(lit, 0, 1)); if lit >= 1.0: flash.visible = false
	if lamp.visible: lamp.light_energy = 3.2 * maxf(0.0, 1.0 - lit * 0.8); if lit > 1.25: lamp.visible = false
	smoke = maxf(0.0, smoke - dt * 0.45); wisp -= dt
	if smoke > 0.35 and wisp <= 0.0 and lit > 2.0 and view.gun and view.gun.visible: wisp = 0.045; puff(out(view.muzzle_at), Vector3(luck.randf_range(-0.05, 0.05), 0.35, 0) , 0.8, 0.010, 0.05, 0.0, Color(0.75, 0.75, 0.75, 0.10 * smoke), -0.3, 1.0)
	drift -= dt; if drift <= 0.0 and not low: drift = luck.randf_range(0.5, 1.6); puff(Vector3(luck.randf_range(-13, 13), 0.15, -luck.randf_range(8, 60)), Vector3(1.6, 0.12, 0.3), 4.5, 0.5, 2.4, 0.0, Color(0.80, 0.72, 0.60, 0.10), 0.0, 0.1)
	for o: Loose in cases: _loose(o, dt)
	for o: Loose in mags: _loose(o, dt)
	var n := 0; var face := cam.global_basis; var eye := cam.global_position; var show := DisplayServer.get_name() != "headless"
	for q: Bit in bits:
		if q.age >= q.life: continue
		q.age += dt; q.v.y -= q.fall * dt; q.v *= exp(-q.drag * dt); q.p += q.v * dt; if q.p.y < 0.01 and q.kind > 0.5: q.p.y = 0.01; q.v *= 0.3
		if not show: continue
		var t := clampf(q.age / q.life, 0, 1); var s := lerpf(q.a, q.b, sqrt(t) if q.kind < 0.5 or q.kind > 3.5 else t); var b := face.scaled_local(Vector3.ONE * s)
		if q.kind > 0.5 and q.kind < 1.5: var d := q.v.normalized(); var w := d.cross(eye - q.p).normalized(); b = Basis(w * s, d * s * q.long, (eye - q.p).normalized() * s)
		crowd.set_instance_transform(n, Transform3D(b, q.p)); crowd.set_instance_color(n, q.c); crowd.set_instance_custom_data(n, Color(t, q.kind, q.seed, q.turn + q.spin * q.age)); n += 1
	crowd.visible_instance_count = n
func wipe() -> void: marked = 0; marks.visible_instance_count = 0; for o: Loose in cases + mags: o.node.visible = false
