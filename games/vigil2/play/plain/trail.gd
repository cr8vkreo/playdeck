extends MeshInstance3D
# A thin pale streak from the real blade, only while it cuts, 0.10 seconds long.
const LONG := 0.10; const FROM := 0.78; const STEPS := 5
var who: Node3D; var on := false; var past: Array = []; var clock := 0.0; var m := ImmediateMesh.new()
func build(w: Node3D) -> void:
	who = w; mesh = m; top_level = true; process_priority = 20; var p := StandardMaterial3D.new(); p.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; p.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; p.vertex_color_use_as_albedo = true; p.cull_mode = BaseMaterial3D.CULL_DISABLED; material_override = p; cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
func _process(dt: float) -> void:
	clock += dt; m.clear_surfaces()
	if not is_instance_valid(who) or who.figure.arm == null: return
	if on: var g: Transform3D = who.figure.arm.global_transform; var tip: Vector3 = who.figure.grip[1]; past.append([clock, g * (tip * FROM), g * tip])
	while past.size() > 0 and clock - past[0][0] > LONG: past.pop_front()
	if past.size() < 2: return
	m.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in past.size() - 1:
		var a: Array = past[maxi(0, i - 1)]; var b: Array = past[i]; var c: Array = past[i + 1]; var d: Array = past[mini(past.size() - 1, i + 2)]
		for s in STEPS + (1 if i == past.size() - 2 else 0):
			var f := s / float(STEPS); var age := (clock - lerpf(b[0], c[0], f)) / LONG; var p := (b[1] as Vector3).cubic_interpolate(c[1], a[1], d[1], f); var q := (b[2] as Vector3).cubic_interpolate(c[2], a[2], d[2], f)
			m.surface_set_color(Color(0.9, 0.94, 1.0, 0.0)); m.surface_add_vertex(p); m.surface_set_color(Color(0.9, 0.94, 1.0, 0.42 * (1.0 - age))); m.surface_add_vertex(q)
	m.surface_end()
