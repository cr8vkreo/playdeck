extends MeshInstance3D
# What the fight really reckons with: where somebody can be hit (green), where a blow hits (red), the body that pushes (blue), and numbers. Only to look at.
const Sim := preload("sim.gd")
const HURT := Color("35e06a"); const HIT := Color("ff3a2e"); const PUSH := Color("4a90ff"); const SAFE := Color("e8e8f0")          # SAFE: nothing can hit it now
const NEAR := 0.9            # metres in front of the fighters
const EDGE := 0.012
var draw := ImmediateMesh.new(); var paint := StandardMaterial3D.new(); var words: Array[Label3D] = []

func _init() -> void:
	mesh = draw; paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; paint.vertex_color_use_as_albedo = true; paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; paint.no_depth_test = true; paint.cull_mode = BaseMaterial3D.CULL_DISABLED; paint.render_priority = 20; custom_aabb = AABB(Vector3(-50, -50, -50), Vector3(100, 100, 100)); cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 2:
		var w := Label3D.new(); w.no_depth_test = true; w.pixel_size = 0.0035; w.font_size = 32; w.outline_size = 10; w.render_priority = 22; w.outline_render_priority = 21; w.vertical_alignment = VERTICAL_ALIGNMENT_TOP; add_child(w); words.append(w)
func flat(l: float, u: float, r: float, o: float, c: Color) -> void:
	draw.surface_set_color(c)
	for v: Vector3 in [Vector3(l, u, NEAR), Vector3(r, u, NEAR), Vector3(r, o, NEAR), Vector3(l, u, NEAR), Vector3(r, o, NEAR), Vector3(l, o, NEAR)]: draw.surface_add_vertex(v)
func box(x: int, y: int, face: int, b: Array, c: Color) -> void:
	var l: float = (x + b[0] if face > 0 else x - b[0] - b[2]) / 1000.0; var r: float = l + b[2] / 1000.0; var u: float = (y + b[1]) / 1000.0; var o: float = u + b[3] / 1000.0
	flat(l, u, r, o, Color(c, 0.22))
	for q: Array in [[l, u, r, u + EDGE], [l, o - EDGE, r, o], [l, u, l + EDGE, o], [r - EDGE, u, r, o]]: flat(q[0], q[1], q[2], q[3], c)
func tick(sim: Sim) -> void:
	draw.clear_surfaces(); draw.surface_begin(Mesh.PRIMITIVE_TRIANGLES, paint)
	for f in sim.p:
		box(f.x, f.y, f.face, f.body(), PUSH)
		for b: Array in f.boxes(): box(f.x, f.y, f.face, b, SAFE if f.safe_from("mid", false) else HURT)
		var text := "%s %s  %d" % [f.state, f.move, f.frame]
		if f.state == "move":
			var m := f.m(); text += "\n%d / %d / %d  %s" % [m.startup, m.active, m.recovery, "startup" if f.frame < m.startup else "ACTIVE" if f.frame < m.startup + m.active else "recovery"]
			for h: Dictionary in m.hits: if h.from <= f.frame and f.frame <= h.to: for b: Array in h.boxes: box(f.x, f.y, f.face, b, HIT)
		words[f.who].text = text + "\nstop %d  stun %d  strain %d" % [f.stop, f.stun, f.strain]; words[f.who].position = Vector3(f.x / 1000.0, f.y / 1000.0 - 0.1, NEAR)
	for s: Dictionary in sim.shots: for b: Array in sim.p[s.who].moves[s.move].projectiles[s.n].hit.boxes: box(s.x, s.y, s.face, b, HIT)
	draw.surface_end()
