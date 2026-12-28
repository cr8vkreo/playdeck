extends Node3D
# The garage: a room whose light has been painted onto it (tools/redline/den.py), the car in the middle, and the floor you see it in.
const Car := preload("car.gd"); const Shade := preload("shade.gd")
const ROOM := "shader_type spatial; render_mode unshaded, shadows_disabled; uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic, repeat_disable; uniform float dim = 1.0; void fragment() { ALBEDO = texture(paint, UV).rgb * dim; }"
const LAMPS := "shader_type spatial; render_mode unshaded, shadows_disabled, cull_disabled; uniform float dim = 1.0; void fragment() { vec3 c = COLOR.rgb; ALBEDO = (c * 1.5 + vec3(0.25) * step(0.4, max(c.r, max(c.g, c.b)))) * dim; }"
const FLOOR := "shader_type spatial; render_mode unshaded, shadows_disabled, blend_mix, depth_draw_never; uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic, repeat_disable; uniform float shine = 1.0; varying vec3 wp; void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; } void fragment() { vec3 V = normalize(CAMERA_POSITION_WORLD - wp); float f = pow(1.0 - clamp(V.y, 0.0, 1.0), 2.2); vec3 c = texture(paint, UV).rgb; float worn = smoothstep(0.02, 0.22, c.g); ALBEDO = c; ALPHA = 1.0 - shine * (0.10 + 0.62 * f) * (0.55 + 0.45 * worn); }"
# where you stand to look at something: along x, up, along z, what you look at, how wide
const VIEWS := {
	far = [Vector3(2.9, 1.35, 6.7), Vector3(0, 0.75, 0), 40.0], cars = [Vector3(2.6, 1.15, 6.3), Vector3(0, 0.70, 0), 42.0], paint = [Vector3(-4.9, 1.35, 5.0), Vector3(0, 0.50, 0), 42.0],
	engine = [Vector3(1.5, 1.75, 4.6), Vector3(0, 0.55, 1.2), 34.0], gears = [Vector3(5.4, 0.75, -0.6), Vector3(0, 0.50, -0.3), 38.0], tyres = [Vector3(3.5, 0.55, 3.2), Vector3(0.7, 0.36, 1.3), 28.0], brakes = [Vector3(3.3, 0.45, 1.6), Vector3(0.85, 0.36, 1.35), 22.0],
	weight = [Vector3(-5.6, 1.9, -1.0), Vector3(0, 0.55, 0), 38.0], nitro = [Vector3(-3.0, 1.0, -5.2), Vector3(0, 0.55, -1.0), 34.0], body = [Vector3(-4.2, 0.9, 4.9), Vector3(0, 0.6, 0), 38.0]}
var car: Node3D; var twin: Node3D; var shade: RefCounted; var under: Node3D; var floor_: ShaderMaterial; var at := Vector3(4.9, 1.45, 5.6); var to := Vector3(0, 0.55, 0); var fov := 40.0; var clock := 0.0; var low := false; var mats: Array = []; var lit := 0.0
static func read() -> Dictionary:
	var f := FileAccess.open("res://world/den.txt", FileAccess.READ); if f == null: push_error("Missing in the game: the garage"); return {}
	var h: Dictionary = JSON.parse_string(f.get_line()); var n := int(f.get_line()); var b := Marshalls.base64_to_raw(f.get_line()).decompress(n, FileAccess.COMPRESSION_DEFLATE); var out := {}
	for k: String in h:
		var o := int(h[k][0]); var c := int(h[k][1]); var i := int(h[k][2]); var a := []; a.resize(Mesh.ARRAY_MAX); var p := PackedVector3Array(); var v := b.slice(o, o + c * 12).to_float32_array(); p.resize(c); for q in c: p[q] = Vector3(v[q * 3], v[q * 3 + 1], v[q * 3 + 2])
		a[Mesh.ARRAY_VERTEX] = p; o += c * 12
		if k == "glow": var w := b.slice(o, o + c * 12).to_float32_array(); var l := PackedColorArray(); l.resize(c); for q in c: l[q] = Color(w[q * 3], w[q * 3 + 1], w[q * 3 + 2]); a[Mesh.ARRAY_COLOR] = l
		else:
			var w := b.slice(o, o + c * 8).to_float32_array(); var u := PackedVector2Array(); u.resize(c); for q in c: u[q] = Vector2(w[q * 2], w[q * 2 + 1])
			a[Mesh.ARRAY_TEX_UV] = u; var ix := b.slice(o + c * 8, o + c * 8 + i * 12).to_int32_array(); for q in range(0, ix.size(), 3): var t := ix[q + 1]; ix[q + 1] = ix[q + 2]; ix[q + 2] = t
			a[Mesh.ARRAY_INDEX] = ix
		var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); out[k] = m
	return out
func made(code: String, more := {}) -> ShaderMaterial: var s := Shader.new(); s.code = code; var m := ShaderMaterial.new(); m.shader = s; mats.append(m); return dressed(m, more)
func dressed(m: ShaderMaterial, more: Dictionary) -> ShaderMaterial:
	for k: String in more: m.set_shader_parameter(k, more[k])
	return m
func thing(m: Mesh, mat: Material, where: Node3D) -> MeshInstance3D: var i := MeshInstance3D.new(); i.mesh = m; i.material_override = mat; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; where.add_child(i); return i
func build(look: Dictionary, low_ := false) -> void:
	low = low_; shade = Shade.new(); shade.share({sky = Shade.pic("world/den_round"), sun_dir = Vector3(0.25, 0.95, 0.2).normalized(), sun = Vector3(0.42, 0.41, 0.39), amb = Vector3(0.16, 0.16, 0.17), haze = 0.0, night = 0.0, hazecol = Vector3.ZERO})
	var d := read(); var a := made(ROOM, {paint = Shade.pic("world/den")}); var g := made(LAMPS); floor_ = made(FLOOR, {paint = Shade.pic("world/den_floor"), shine = 0.0 if low else 1.0}); under = Node3D.new(); under.scale = Vector3(1, -1, 1); add_child(under); under.visible = not low
	thing(d.room, a, self); thing(d.glow, g, self); thing(d.room, a, under); thing(d.glow, g, under); thing(d.floor, floor_, self).sorting_offset = 2
	var p := PlaneMesh.new(); var sh := thing(p, shade.mat(Shade.SHADOW, ", blend_mix, depth_draw_never", {dark = 0.85}), self); sh.position.y = 0.012; sh.scale = Vector3(1.2, 1, 2.5); sh.sorting_offset = 6; wear(look)
func wear(look: Dictionary) -> void:
	if car and car.id == look.car: car.paint(look); twin.paint(look); return
	for c: Node3D in [car, twin]: if c: c.queue_free()
	car = one(look, self); twin = one(look, under); lit = 0.0
func one(look: Dictionary, where: Node3D) -> Node3D: var c := Car.new(); where.add_child(c); c.dress(look, not low, shade); c.light("solid", 1.0); c.light("gain", 1.45); c.light("floor_", Vector3(0.07, 0.07, 0.075)); c.light("lamps", 1.0); c.steer = 0.30; c.pose(); return c
# Walks over to what you are looking at, and never stands quite still.
func look_from(cam: Camera3D, what: String, dt: float) -> void:
	clock += dt; lit = minf(1.0, lit + dt * 2.2); var v: Array = VIEWS.get(what, VIEWS.far); var k := 1.0 - exp(-dt * 3.4); var a := sin(clock * 0.16) * (0.34 if what in ["far", "cars", "paint"] else 0.10); var q: Vector3 = (v[0] as Vector3).rotated(Vector3.UP, a); q.y += sin(clock * 0.23) * 0.10
	var r := lerpf(Vector2(at.x, at.z).length(), Vector2(q.x, q.z).length(), k); var e := lerp_angle(atan2(at.x, at.z), atan2(q.x, q.z), k); at = Vector3(sin(e) * r, lerpf(at.y, q.y, k), cos(e) * r); to = to.lerp(v[1], k); fov = lerpf(fov, v[2], k); cam.global_position = global_position + at; cam.look_at(global_position + to); cam.fov = fov; cam.near = 0.08
	for c: Node3D in [car, twin]: if c: c.light("flash", pow(1.0 - lit, 3.0) * 0.5); c.steer = lerpf(c.steer, 0.34 if what in ["tyres", "brakes", "far", "body"] else -0.30 if what == "paint" else 0.0, k); c.pose()
