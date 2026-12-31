extends MeshInstance3D
# The air a blade cuts: a thin pale film that follows the outer part of the real blade and is gone after LONG seconds. No glow, no colour.
const LONG := 0.12; const FROM := 0.58; const STEPS := 6
const LOOK := preload("trail.gdshader")
static var look: ShaderMaterial
var who: Node3D; var on := false; var past: Array = []; var clock := 0.0; var film := ImmediateMesh.new()
func build(w: Node3D) -> void:
	who = w; mesh = film; top_level = true; process_priority = 20; cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; gi_mode = GeometryInstance3D.GI_MODE_DISABLED; extra_cull_margin = 4.0
	if look == null: look = ShaderMaterial.new(); look.shader = LOOK
	material_override = look
func draw(yes: bool) -> void: on = yes; if yes and past.is_empty(): clock = 0.0
func _process(dt: float) -> void:
	film.clear_surfaces()
	if not on and past.is_empty(): return
	clock += dt
	if not is_instance_valid(who) or who.figure == null or who.figure.arm == null: past.clear(); return
	if on: var b: Array = who.figure.blade(); past.append([clock, (b[1] as Vector3).lerp(b[2], FROM), b[2]])
	while past.size() > 0 and clock - past[0][0] > LONG: past.pop_front()
	if past.size() > 1: strip()
	elif not on: past.clear()
func strip() -> void:
	film.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP); var n := past.size()
	for i in n - 1:
		var a: Array = past[maxi(0, i - 1)]; var b: Array = past[i]; var c: Array = past[i + 1]; var d: Array = past[mini(n - 1, i + 2)]
		for s in STEPS + (1 if i == n - 2 else 0):
			var f := s / float(STEPS); var fresh := 1.0 - (clock - lerpf(b[0], c[0], f)) / LONG
			film.surface_set_uv(Vector2(fresh, 0.0)); film.surface_add_vertex((b[1] as Vector3).cubic_interpolate(c[1], a[1], d[1], f)); film.surface_set_uv(Vector2(fresh, 1.0)); film.surface_add_vertex((b[2] as Vector3).cubic_interpolate(c[2], a[2], d[2], f))
	film.surface_end()
