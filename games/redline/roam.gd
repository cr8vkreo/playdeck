extends "world.gd"
# The free roam: an island. The land is a handful of grids that take their height from a picture; near ones are fine, far ones coarse.
const AX := 120.0; const AZ := 128.0
var tiles: Array = []; var grids: Array = []; var next_ := 0.0; var lines_: ShaderMaterial; var land_: ShaderMaterial; var blades: Array = []; var wheel: Node3D; var cabins_: Array = []; var set__: Dictionary; var cone_mm: MultiMesh; var drum_mm: MultiMesh; var birds_ := 0
func fill() -> void:
	set__ = Car.read("../world/roamset"); set__.merge(props); for k: String in ["fir", "fir2", "fir3"]: set__[k] = thaw(Car.read("../world/winter")[k])
	line = shade.mat(Shade.LINE, ", blend_mix, depth_draw_never", {len = road.len}); road_mat = shade.mat(Shade.ROAD)
	ground_(); painted(); rails_(); stand_(); sea(); turning(); loose_(); gulls()
# The firs come from the snow; here it has melted.
func thaw(m: ArrayMesh) -> ArrayMesh:
	var a := m.surface_get_arrays(0); var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
	for i in c.size():
		var q := c[i]
		if q.v > 0.45 and q.s < 0.35: c[i] = Color(0.30, 0.44, 0.24, q.a)
		elif q.g >= q.r: c[i] = Color(q.r * 2.1 + 0.05, q.g * 2.1 + 0.08, q.b * 1.6 + 0.02, q.a)
	a[Mesh.ARRAY_COLOR] = c; var o := ArrayMesh.new(); o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return o
func ground_() -> void:
	var im := Image.create_from_data(road.w, road.h, false, Image.FORMAT_RF, road.lie.to_byte_array()); var tall := ImageTexture.create_from_image(im); land_ = shade.mat(Shade.FIELD, "", {tall = tall, dims = Vector2(road.w, road.h), fine = road.fine, wide = road.wide_, map = Shade.pic("world/%s_map" % road.id), light = Shade.pic("world/%s_light" % road.id), ground = Shade.pic("art/ground"), rock = Shade.pic("art/rock"), grain = Shade.pic("art/asphalt"), tone = look.tone})
	for step: int in [1, 2, 4, 8]: grids.append(grid_(step))
	for j in int(road.len / AZ): for i in int(road.wide_ * 2.0 / AX):
		var x := -road.wide_ + i * AX as float; var z := j * AZ; var lo := 1e9; var hi := -1e9
		for b in range(0, int(AZ / road.fine) + 1, 2): for a in range(0, int(AX / road.fine) + 1, 2): var y: float = road.lie[mini(int(z / road.fine) + b, road.h - 1) * road.w + clampi(int((road.wide_ - x) / road.fine) - a, 0, road.w - 1)]; lo = minf(lo, y); hi = maxf(hi, y)
		if hi < -3.0: continue
		var m := show_mesh(grids[3], land_); m.position = Vector3(x, 0, z); m.custom_aabb = AABB(Vector3(0, lo - 6.0, 0), Vector3(AX, hi - lo + 7.0, AZ)); tiles.append(m)
func grid_(step: int) -> ArrayMesh:          # a square of the land without height; its rim hangs down so that a fine one and a coarse one leave no gap
	var c: float = road.fine * step; var nx := int(AX / c); var nz := int(AZ / c); var p := PackedVector3Array(); var idx := PackedInt32Array(); var a := []; a.resize(Mesh.ARRAY_MAX)
	for j in range(-1, nz + 2): for i in range(-1, nx + 2): var rim := i < 0 or j < 0 or i > nx or j > nz; p.append(Vector3(clampi(i, 0, nx) * c, (-0.8 * step) if rim else 0.0, clampi(j, 0, nz) * c))
	var r := nx + 3; for j in nz + 2: for i in nx + 2: var o := j * r + i; idx.append_array([o, o + 1, o + r, o + 1, o + r + 1, o + r])
	a[Mesh.ARRAY_VERTEX] = p; a[Mesh.ARRAY_INDEX] = idx; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return m
func shine(s: float, d: float) -> float: return road.light(s, d).r
# Lines, numbers, circles: laid on the ground in patches.
func painted() -> void:
	lines_ = shade.mat(Shade.STRIPE, ", blend_mix, depth_draw_never, cull_disabled", {grain = Shade.pic("art/asphalt")}); var bins := {}
	for q: Array in road.paint: var k := Vector2i(int(q[0] / 200.0), int(floorf(q[1] / 200.0))); if not bins.has(k): bins[k] = []
	for q: Array in road.paint: bins[Vector2i(int(q[0] / 200.0), int(floorf(q[1] / 200.0)))].append(q)
	for k: Vector2i in bins:
		var p := PackedVector3Array(); var n := PackedVector3Array(); var c := PackedColorArray(); var idx := PackedInt32Array()
		for q: Array in bins[k]:
			var t := Vector2(cos(q[2]), sin(q[2])); var r := Vector2(-t.y, t.x); var cuts := maxi(1, int(q[3] / 8.0)); var col: Color = [Color(0.86, 0.85, 0.80), Color(0.95, 0.68, 0.10), Color(0.92, 0.20, 0.14)][int(q[5])]; var o := p.size()
			for i in cuts + 1: for e: float in [-0.5, 0.5]: var m: Vector2 = Vector2(q[0], q[1]) + t * (i / float(cuts) - 0.5) * q[3] + r * e * q[4]; p.append(road.at(m.x, m.y, 0.012)); n.append(Vector3.UP); c.append(Color(col.r, col.g, col.b, shine(m.x, m.y)))
			for i in cuts: var b := o + i * 2; idx.append_array([b, b + 1, b + 2, b + 1, b + 3, b + 2])
		show_mesh(pack(p, n, idx, {Mesh.ARRAY_COLOR: c}), lines_, 2)
func rails_() -> void:
	var steel := [[0.0, 0.40, "a9adb0"], [-0.08, 0.48, "c4c8cb"], [0.0, 0.58, "9ca1a5"], [-0.08, 0.70, "c4c8cb"], [0.0, 0.80, "b4b8bb"], [0.07, 0.80, "80868c"], [0.07, 0.40, "80868c"]]; var stone := [[-0.16, -1.2, "c4b295"], [-0.14, 0.80, "d3c2a8"], [-0.22, 0.81, "ddcfb8"], [-0.22, 0.95, "e6dac6"], [0.22, 0.95, "e6dac6"], [0.22, 0.80, "d3c2a8"], [0.16, -1.2, "b9a78c"]]; var mat: ShaderMaterial = shade.mat(Shade.PROP, ", cull_disabled", {}); var posts := []; var tints := []
	for r: Array in road.rails:
		var prof: Array = steel if r[0] == "rail" else stone; var m := prof.size(); var p := PackedVector3Array(); var n := PackedVector3Array(); var c := PackedColorArray(); var idx := PackedInt32Array(); var pts: Array = r[1]
		for i in pts.size():
			var a := Vector2(pts[maxi(i - 1, 0)][1], pts[maxi(i - 1, 0)][0]); var b := Vector2(pts[mini(i + 1, pts.size() - 1)][1], pts[mini(i + 1, pts.size() - 1)][0]); var t := (b - a).normalized(); var side := Vector3(t.y, 0, -t.x) * -1.0; var s: float = pts[i][1]; var d: float = pts[i][0]; side = Vector3(-t.x, 0, -t.y); var o: Vector3 = road.at(s, d); var l := 0.62 + 0.38 * shine(s, d)
			side = Vector3(t.x, 0, t.y).normalized(); var ahead := Vector3(-t.y, 0, t.x); side = Vector3(ahead.z, 0, -ahead.x)
			for j in m: var q: Array = prof[j]; var e: Array = prof[mini(j + 1, m - 1)]; var f: Array = prof[maxi(j - 1, 0)]; var g := Vector2(e[0] - f[0], e[1] - f[1]).normalized(); p.append(o + side * q[0] + Vector3.UP * q[1]); n.append((side * -g.y + Vector3.UP * g.x).normalized()); var col := Color(q[2]); c.append(Color(col.r * l, col.g * l, col.b * l))
			if r[0] == "rail": posts.append(Transform3D(Basis(Vector3.UP, atan2(ahead.x, ahead.z)), o + side * 0.12 + Vector3.UP * 0.3)); tints.append(Color(0.55 * l, 0.57 * l, 0.59 * l))
		for i in pts.size() - 1: for j in m - 1: var o := i * m + j; idx.append_array([o, o + 1, o + m, o + 1, o + m + 1, o + m])
		show_mesh(pack(p, n, idx, {Mesh.ARRAY_COLOR: c}), mat)
	var bm := BoxMesh.new(); bm.size = Vector3(0.1, 1.0, 0.14); crowd(bm, posts, tints, shade.mat(Shade.PROP), Color.WHITE, [], 170.0)
func stand_() -> void:
	var by := {}; var tint := {}; var rng := RandomNumberGenerator.new(); rng.seed = 5
	for o: Array in road.objects:
		if not by.has(o[0]): by[o[0]] = []; tint[o[0]] = []
		by[o[0]].append(Transform3D(Basis(Vector3.UP, o[4]) * Basis.from_scale(Vector3(o[5], o[6], o[7])), Vector3(o[1], o[2], o[3]))); var l := 0.50 + 0.50 * shine(o[3], -o[1]) if o[0] in ["pine", "cypress", "tree", "bush", "scrub", "bloom", "dry", "tuft", "palm", "fir", "fir2", "fir3", "rock", "rock2"] else 1.0; var c := Color(o[8]) if o.size() > 8 else Color(rng.randf_range(0.82, 1.1), rng.randf_range(0.86, 1.06), rng.randf_range(0.76, 1.0)) if l < 1.0 or green.has(o[0]) else Color.WHITE; tint[o[0]].append(Color(c.r * l, c.g * l, c.b * l))
	leaf = shade.mat(Shade.LEAF, ", cull_disabled", {leaves = Shade.pic("world/leaves")}); clocked.append(leaf); var solid: ShaderMaterial = shade.mat(Shade.PROP, ", cull_disabled", {lift = 0.2}); var plain := Color(1, 1, 1)
	for k: String in by:
		var far: float = {tuft = 85.0, dry = 85.0, scrub = 170.0, bloom = 170.0, bush = 220.0, stackt = 260.0, chevron = 380.0, lamp = 420.0, camera = 300.0, flood = 900.0, fir = 620.0, fir2 = 520.0, fir3 = 760.0, pine = 640.0, palm = 640.0, cypress = 620.0, rock = 420.0, rock2 = 420.0, lorry = 420.0, container = 1100.0}.get(k, 0.0) * Shade.reach
		if green.has(k): crowd(green[k], by[k], [], leaf, plain, tint[k], far)
		elif set__.has(k): crowd(set__[k], by[k], tint[k], solid, plain, [], far)
	var gm := QuadMesh.new(); gm.size = Vector2(16.5, 4.2); for q: Transform3D in by.get("gantry", []): var m := show_mesh(gm, shade.mat(Shade.SIGN, ", cull_disabled", {words = Shade.pic("art/boards"), cells = Vector2(2, 3), neon = 0.0})); m.transform = Transform3D(Basis(Vector3.UP, PI), q.origin + Vector3(0, 9.4, -1.0))
func turning() -> void:
	var m: ShaderMaterial = shade.mat(Shade.PROP, ", cull_disabled", {lift = 0.3, bright = 2.6}); for q: Array in road.info.turbines: var b := Node3D.new(); add_child(b); b.transform = Transform3D(Basis(Vector3.UP, q[3]), Vector3(q[0], q[1], q[2])); var i := show_mesh(set__.blades, m); remove_child(i); b.add_child(i); i.position.x = -2.2; blades.append(i)
	var w: Array = road.info.wheel; wheel = show_mesh(set__.rim, m); wheel.transform = Transform3D(Basis(Vector3.UP, w[3]), Vector3(w[0], w[1], w[2])); for i in 12: cabins_.append(show_mesh(set__.cabin, shade.mat(Shade.PROP, "", {tint = Color(["d8402c", "f2ede2", "2f6f8f", "e8a83a"][i % 4])})))
# Cones and drums that you can knock over: play.gd moves them.
func loose_() -> void:
	for e: Array in [["cone", 0], ["barrel", 1]]:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = set__[e[0]]; mm.instance_count = road.cones.filter(func(q: Array) -> bool: return (int(q[2]) == -2) == (e[1] == 1)).size(); for i in mm.instance_count: mm.set_instance_color(i, Color.WHITE if e[1] == 0 else Color("d1452c"))
		var i := MultiMeshInstance3D.new(); i.multimesh = mm; i.material_override = shade.mat(Shade.PROP, "", {lift = 0.35}); i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mm.custom_aabb = AABB(Vector3(-480, -10, 0), Vector3(960, 140, 2560)); add_child(i)
		if e[1] == 0: cone_mm = mm
		else: drum_mm = mm
func gulls() -> void:
	var p := PackedVector3Array([Vector3(0, 0, 0.32), Vector3(0, 0, -0.30), Vector3(0.5, 0, 0.16), Vector3(0.5, 0, -0.12), Vector3(1.15, 0, -0.14), Vector3(-0.5, 0, 0.16), Vector3(-0.5, 0, -0.12), Vector3(-1.15, 0, -0.14)]); var n := PackedVector3Array(); n.resize(8); n.fill(Vector3.UP); var mesh := pack(p, n, PackedInt32Array([0, 1, 2, 2, 1, 3, 2, 3, 4, 0, 5, 1, 5, 6, 1, 5, 7, 6])); var at := []; var cu := []; var r := RandomNumberGenerator.new(); r.seed = 9
	for i in 110:
		var s := r.randf_range(60.0, 2480.0); var d: float = [-430.0, 440.0][r.randi() % 2] + r.randf_range(-40.0, 40.0)
		if i % 3 == 0: d = r.randf_range(-400.0, 400.0); s = [60.0, 2480.0, 1500.0][r.randi() % 3]
		at.append(Transform3D(Basis(), road.at(s, d, 0.0) * Vector3(1, 0, 1) + Vector3.UP * r.randf_range(12.0, 34.0))); cu.append(Color(r.randf() * 6.28, r.randf_range(8.0, 24.0), r.randf_range(0.7, 1.2), 1.0))
	var m: ShaderMaterial = shade.mat(Shade.BIRD, ", cull_disabled", {}); clocked.append(m); crowd(mesh, at, [], m, Color.WHITE, cu, 420.0)
func tick(dt: float) -> void:
	super(dt); next_ -= dt; var c := get_viewport().get_camera_3d(); if next_ <= 0.0 and c: next_ = 0.12; near_(c.global_position)
	for b: Node3D in blades: b.rotation.x = time * 0.9
	var w: Array = road.info.wheel; var b := Basis(Vector3.UP, w[3]); wheel.transform = Transform3D(b * Basis(Vector3.RIGHT, time * 0.05), Vector3(w[0], w[1], w[2])); for i in 12: var a := time * 0.05 + i * TAU / 12.0; cabins_[i].position = Vector3(w[0], w[1], w[2]) + b * Vector3(0, cos(a), sin(a)) * 18.5
func near_(p: Vector3) -> void:
	var k := 0.6 if thinned else 1.0
	for m: MeshInstance3D in tiles: var q := m.position; var far := Vector2(maxf(maxf(q.x - p.x, p.x - q.x - AX), 0.0), maxf(maxf(q.z - p.z, p.z - q.z - AZ), 0.0)).length(); var g: ArrayMesh = grids[0 if far < 45.0 * k else 1 if far < 190.0 * k else 2 if far < 520.0 * k else 3]; if m.mesh != g: m.mesh = g
