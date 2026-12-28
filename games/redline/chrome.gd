extends Control
# Big letters like polished metal: a dark horizon through the middle, bright above and below, and a glint that runs across now and then.
const Kit := preload("kit.gd"); const LOOK := """shader_type canvas_item; uniform vec4 rows[6]; uniform int many = 0; uniform float now = 0.0; varying vec2 p;
void vertex() { p = VERTEX; }
void fragment() { float t = 0.5; for (int i = 0; i < many; i++) { float q = (rows[i].x - p.y) / (rows[i].y * 0.70); if (q > -0.35 && q < 1.35) { t = clamp(q, 0.0, 1.0); break; } }
	vec3 up = mix(vec3(0.52, 0.58, 0.68), vec3(1.0), smoothstep(0.50, 0.94, t)); vec3 low = mix(vec3(0.98), vec3(0.50, 0.55, 0.64), smoothstep(0.0, 0.40, t)); vec3 m = mix(low, up, step(0.47, t)); m *= mix(1.0, 0.42, smoothstep(0.10, 0.0, abs(t - 0.44)));
	float g = fract((p.x + (1.0 - t) * 46.0) / 2600.0 - now * 0.23); m += vec3(0.9) * smoothstep(0.022, 0.0, abs(g - 0.5)); vec3 c = COLOR.rgb; float red = step(0.35, c.r - c.g); COLOR.rgb = mix(m * c, m * c + vec3(0.22, 0.0, 0.0) * t, red); }"""
var items: Array = []; var clock := 0.0; var k := 1.0; var stuff := ShaderMaterial.new()
func _ready() -> void: mouse_filter = MOUSE_FILTER_IGNORE; var s := Shader.new(); s.code = LOOK; stuff.shader = s; material = stuff
func add(s: String, at: Vector2, sz: int, a := 1.0, c := Color.WHITE) -> void: if items.size() < 6: items.append([s, at, sz, Color(c, a)])
func logo(at: Vector2, sz: int) -> void: add("RED", at, sz, 1.0, Color("ff3a44")); add("LINE", at + Vector2(Kit.big().get_string_size("RED", 0, -1, sz).x, 0), sz)
func tick(dt: float, k_: float) -> void:
	clock += dt; k = k_; size = get_viewport_rect().size; queue_redraw()
func _draw() -> void:
	if items.is_empty(): return
	var rows: Array = []; for q: Array in items: rows.append(Vector4(q[1].y, q[2], 0, 0))
	while rows.size() < 6: rows.append(Vector4(-9999, 1, 0, 0))
	stuff.set_shader_parameter("rows", rows); stuff.set_shader_parameter("many", items.size()); stuff.set_shader_parameter("now", clock); draw_set_transform(Vector2.ZERO, 0, Vector2(k, k))
	for q: Array in items: draw_string(Kit.big(), q[1], q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, q[2], q[3])
