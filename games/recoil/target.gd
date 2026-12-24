extends Node3D
# Something to shoot at: a cut-out on a hinge, a hanging gong, a small plate that drops, or a sheet of paper.
const Kit := preload("kit.gd")
const Works := preload("works.gd")
static var shapes := {}
static var meshes := {}
var kind := ""; var how := {}; var group := -1; var mates: Array = []
var hp := 100.0; var up := true; var live := true
var hinge := Node3D.new(); var face: MeshInstance3D; var skin: ShaderMaterial; var stand := Node3D.new()
var a := 0.0; var v := 0.0; var wait := 0.0; var hot := 0.0; var outline := PackedVector2Array(); var half := Vector2(0.4, 1.0)
var holes: MultiMeshInstance3D; var made := 0; var score := []; var along := 0.0; var clock := 0.0; var speed := Vector3.ZERO
static func plate(r: float, n := 28) -> PackedVector2Array:
	var o := PackedVector2Array()
	for i in n: o.append(Vector2(cos(TAU * i / n), sin(TAU * i / n)) * r)
	return o
static func cut(shape: PackedVector2Array, thick: float, uv: Callable) -> ArrayMesh:      # face, then edge and back
	var m := ArrayMesh.new(); var tri := Geometry2D.triangulate_polygon(shape)
	for back in 2:
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var z := thick * (0.5 if back == 0 else -0.5)
		for i in range(0, tri.size(), 3):
			var t := [tri[i], tri[i + 1], tri[i + 2]]; var n := (shape[t[1]] - shape[t[0]]).cross(shape[t[2]] - shape[t[0]]); if (n < 0.0) != (back == 1): t = [t[0], t[2], t[1]]
			for k in [0, 2, 1]: var p: Vector2 = shape[t[k]]; st.set_normal(Vector3(0, 0, 1 if back == 0 else -1)); st.set_uv(uv.call(p) if back == 0 else p); st.add_vertex(Vector3(p.x, p.y, z))
		if back == 1:
			var turn := 0.0
			for i in shape.size(): turn += shape[i].cross(shape[(i + 1) % shape.size()])
			for i in shape.size():
				var p := shape[i]; var q := shape[(i + 1) % shape.size()]; var e := (q - p).normalized(); var nn := Vector3(e.y, -e.x, 0) * signf(turn); var pf := Vector3(p.x, p.y, thick * 0.5); var qf := Vector3(q.x, q.y, thick * 0.5); var pb := Vector3(p.x, p.y, -thick * 0.5); var qb := Vector3(q.x, q.y, -thick * 0.5)
				for w: Vector3 in ([pf, pb, qf, qf, pb, qb] if turn < 0 else [pf, qf, pb, qf, qb, pb]): st.set_normal(nn); st.set_uv(Vector2(w.x + w.z, w.y)); st.add_vertex(w)
		st.commit(m)
	return m
static func flat(c: Color, rough := 0.6, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = rough; m.metallic = metal; return m
func rod(at: Vector3, size: Vector3, c := Color(0.16, 0.17, 0.18), on: Node3D = null) -> void:
	var m := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = size; m.mesh = b; m.position = at; m.material_override = flat(c, 0.5, 0.4); (on if on else stand).add_child(m)
func build(what: String, more: Dictionary) -> void:
	kind = what; how = more; add_child(stand); add_child(hinge); skin = ShaderMaterial.new(); skin.shader = preload("shaders/print.gdshader"); var key := kind + str(how.get("r", 0)); face = MeshInstance3D.new(); hinge.add_child(face); var thick := 0.022; var rear := Color(0.55, 0.42, 0.27)
	match kind:
		"foe", "friend":
			if shapes.is_empty(): var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/figures.json")); for k: String in d: var o := PackedVector2Array(); for p: Array in d[k]: o.append(Vector2(p[0], p[1])); shapes[k] = o
			outline = shapes[kind]; half = Vector2(0.46, 1.9); hinge.position.y = 0.10; skin.set_shader_parameter("pic", Kit.picture(kind)); if not meshes.has(key): meshes[key] = cut(outline, thick, func (p: Vector2) -> Vector2: return Vector2(p.x + 0.5, 1.0 - p.y * 0.5))
			rod(Vector3(0, 0.05, 0), Vector3(0.62, 0.10, 0.34), Color(0.70, 0.52, 0.10)); rod(Vector3(0, 0.10, 0), Vector3(0.56, 0.035, 0.05))
			if how.has("rail"): rod(Vector3(0, 0.03, 0), Vector3(0.9, 0.05, 0.5), Color(0.16, 0.17, 0.18)); var r := Node3D.new(); r.top_level = true; add_child(r); r.global_position = global_position; for z: float in [-0.16, 0.16]: rod(Vector3(0, 0.02, z), Vector3(how.rail * 2.0 + 1.4, 0.05, 0.05), Color(0.30, 0.29, 0.28), r)
		"gong":
			var r: float = how.r; thick = 0.018; outline = plate(r); for i in outline.size(): outline[i].y -= 0.34 + r
			half = Vector2(r, r); hinge.position.y = 1.86; skin.set_shader_parameter("pic", Kit.picture("paint")); rear = Color(0.75, 0.74, 0.70); if not meshes.has(key): meshes[key] = cut(outline, thick, func (p: Vector2) -> Vector2: return p * 0.9 + Vector2(r, r))
			for x: float in [-0.55, 0.55]: rod(Vector3(x, 0.95, 0), Vector3(0.06, 1.90, 0.06)); rod(Vector3(x, 0.03, 0), Vector3(0.08, 0.06, 0.8))
			rod(Vector3(0, 1.90, 0), Vector3(1.22, 0.07, 0.07)); for x: float in [-0.6, 0.6]: rod(Vector3(x * r, -0.21, 0), Vector3(0.018, 0.42, 0.018), Color(0.4, 0.4, 0.4), hinge)
		"plate":
			var r: float = how.r; thick = 0.014; outline = plate(r, 22)
			for i in outline.size(): outline[i].y += r + 0.02
			half = Vector2(r, r); skin.set_shader_parameter("pic", Kit.picture("paint")); rear = Color(0.75, 0.74, 0.70); hp = 1.0; rod(Vector3(0, 0.012, 0), Vector3(0.07, 0.03, 0.06)); if not meshes.has(key): meshes[key] = cut(outline, thick, func (p: Vector2) -> Vector2: return p * 1.1 + Vector2(0.4, 0.2))
		"paper":
			outline = PackedVector2Array([Vector2(-0.3, 1.2), Vector2(0.3, 1.2), Vector2(0.3, 1.8), Vector2(-0.3, 1.8)]); thick = 0.006; skin.set_shader_parameter("pic", Kit.picture("paper")); if not meshes.has(key): meshes[key] = cut(outline, thick, func (p: Vector2) -> Vector2: return Vector2(p.x / 0.6 + 0.5, 1.0 - (p.y - 1.2) / 0.6))
			rear = Color(0.82, 0.80, 0.74); for x: float in [-0.35, 0.35]: rod(Vector3(x, 0.95, -0.02), Vector3(0.05, 1.9, 0.04), Color(0.55, 0.43, 0.29)); rod(Vector3(x, 0.03, 0), Vector3(0.06, 0.05, 0.7), Color(0.50, 0.39, 0.26))
			for y: float in [1.17, 1.83]: rod(Vector3(0, y, -0.02), Vector3(0.75, 0.05, 0.04), Color(0.55, 0.43, 0.29))
	face.mesh = meshes[key]; face.set_surface_override_material(0, skin); face.set_surface_override_material(1, flat(rear, 0.8)); clock = randf() * 6.0
	if how.get("hidden", false): hide_()
func hide_() -> void: up = false; live = false; a = -1.52; v = 0.0; wait = 0.0; hinge.rotation.x = a
func raise() -> void: up = true; live = true; hp = 100.0 if kind != "plate" else 1.0; wait = 0.0; clean()
func clean() -> void:
	made = 0; if holes: holes.multimesh.visible_instance_count = 0
func solid_kind() -> String: return "steel" if kind in ["gong", "plate"] else "paper" if kind == "paper" else "wood"
func middle() -> Vector3:                 # what the aim leans to
	match kind:
		"foe", "friend": return hinge.global_transform * Vector3(0, 1.22, 0)
		"paper": return global_position + Vector3(0, 1.5, 0)
	return face.global_transform * Vector3(0, -0.34 - how.r if kind == "gong" else how.r, 0)
func size_() -> float: return 0.34 if kind in ["foe", "friend"] else 0.24 if kind == "paper" else float(how.r)
func ray(from: Vector3, dir: Vector3, far: float) -> Dictionary:
	if a < -1.2: return {}
	var inv := hinge.global_transform.affine_inverse(); var p := inv * from; var d := inv.basis * dir; if absf(d.z) < 0.0001: return {}
	var t := -p.z / d.z; if t < 0.0 or t >= far: return {}
	var h := p + d * t; var q := Vector2(h.x, h.y); if not Geometry2D.is_point_in_polygon(q, outline): return {}
	return {at = from + dir * t, normal = (hinge.global_transform.basis.z * signf(p.z)).normalized(), d = t, kind = solid_kind(), spot = q, head = kind in ["foe", "friend"] and q.y > 1.52 and absf(q.x) < 0.15, front = p.z > 0}
func hit(damage: float, r: Dictionary, dir: Vector3) -> Dictionary:        # what became of it
	var push := (hinge.global_transform.basis.inverse() * dir).z; hot = 1.0; var out := {killed = false, points = 0, live = live and up}; mark(r.spot, r.front)
	match kind:
		"gong": v += push * damage * 0.05 * (0.3 / float(how.r)); hot = 0.5
		"plate":
			if up: up = false; live = false; out.killed = true; v = push * 5.0
			hot = 0.0
		"paper":
			hot = 0.0; var s := clampi(int(ceil(11.0 - (r.spot - Vector2(0, 1.5)).length() / (0.6 * 0.046) - 0.0001)), 0, 10); if (r.spot - Vector2(0, 1.5)).length() < 0.6 * 0.046: s = 10
			score.append(s); out.points = s; out.sheet = score.duplicate(); if score.size() >= 10: wait = 3.0
		_:
			v += push * minf(damage, 90.0) * 0.050
			if out.live:
				hp -= damage
				if hp <= 0.0: up = false; live = false; out.killed = true; v = minf(v, push * 7.0) if push < 0 else maxf(v, push * 7.0); wait = how.get("again", 0.0)
	return out
func mark(p: Vector2, front: bool) -> void:
	if DisplayServer.get_name() == "headless": return
	if not holes:
		holes = MultiMeshInstance3D.new(); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; var q := QuadMesh.new(); q.size = Vector2.ONE; mm.mesh = q; mm.instance_count = 40; mm.visible_instance_count = 0; holes.multimesh = mm; var m := ShaderMaterial.new(); m.shader = preload("shaders/mark.gdshader"); m.set_shader_parameter("grain", Kit.picture("grain")); holes.material_override = m; holes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; hinge.add_child(holes)
	var k := solid_kind(); var s := 0.030 if k == "paper" else 0.055 if k == "wood" else 0.060; var b := Basis(Vector3(0, 0, 1), randf() * TAU) if front else Basis(Vector3(0, 0, 1), randf() * TAU) * Basis(Vector3.UP, PI); var i := made % 40; made += 1; var mm := holes.multimesh; mm.visible_instance_count = mini(made, 40); mm.set_instance_transform(i, Transform3D(b.scaled(Vector3(s, s, 1)), Vector3(p.x, p.y, (0.0135 if k != "paper" else 0.005) * (1 if front else -1)))); mm.set_instance_color(i, Color({wood = 0.34, steel = 0.67, paper = 1.0}[k], randf(), 0, 1))
func step(dt: float) -> void:
	clock += dt
	if hot > 0.0: hot = maxf(0.0, hot - dt * 7.0); skin.set_shader_parameter("hot", hot * hot * 0.55)
	if how.has("rail"): var was := position.x; along = sin(clock * 0.62) * float(how.rail); position.x = along; speed = Vector3((position.x - was) / maxf(dt, 0.0001), 0, 0)
	if kind == "paper":
		if wait > 0.0: wait -= dt; if wait <= 0.0: score.clear(); clean()
		return
	if kind == "gong":
		if absf(a) > 0.0005 or absf(v) > 0.002: v += (-a * 38.0 - v * 1.1) * dt; a = clampf(a + v * dt, -1.1, 1.1); hinge.rotation.x = -a
		return
	if up:
		if a < -0.35: v = move_toward(v, 9.5, dt * 90.0)
		else: v += (-a * 260.0 - v * 13.0) * dt
		if absf(a) < 0.0004 and absf(v) < 0.004: a = 0.0; v = 0.0
	else:
		if v > 0.0: v = lerpf(v, 0.0, 1.0 - exp(-14.0 * dt))
		v -= 26.0 * dt * (0.25 + absf(sin(a))) if a > -1.52 else 0.0
	a += v * dt
	if a < -1.52: a = -1.52; v = -v * 0.28 if absf(v) > 1.2 else 0.0
	a = minf(a, 0.5); if v != 0.0 or hinge.rotation.x != a: hinge.rotation.x = a
	if not up and wait > 0.0: wait -= dt; if wait <= 0.0: raise()
	if kind == "plate" and not mates.is_empty() and mates[0] == self and mates.all(func (m: Node3D) -> bool: return not m.up):
		if how.get("rest", 0.0) <= 0.0: how.rest = 2.5
		how.rest -= dt; if how.rest <= 0.0: how.rest = 0.0; for m: Node3D in mates: m.raise()
