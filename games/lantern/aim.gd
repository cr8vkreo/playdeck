extends Node3D
# Stick fighting. The right stick says which way you strike: a flick is a quick hit that way,
# held out a hard one follows, and rolled round it hits one after the other.
# Two marks on the ground show it: a stroke where the stick points, a ring under whoever gets it.
const HOLD := 0.24                 # held out this long: the hard one
const INK := "shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform float arc = 1.0;
uniform float much = 0.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float r = length(p); float a = abs(atan(p.x, -p.y)) / 3.14159;
	float line = smoothstep(0.10, 0.03, abs(r - 0.84)) + 0.22 * smoothstep(0.5, 0.84, r) * step(r, 0.84);
	ALBEDO = vec3(1.0, 0.50, 0.14); ALPHA = line * smoothstep(arc, arc * 0.55, a + (arc >= 1.0 ? -1.0 : 0.0)) * much;
}"
var game: Node
var armed := false                 # the stick has been let go since the last one
var push := 0.0
var held := -1.0
var last := Vector2.ZERO
var under: MeshInstance3D
var side: MeshInstance3D
var who: Node3D = null
var who_t := 0.0
var side_t := 0.0
func _ready() -> void:
	under = mark(1.0, 1.05)
	side = mark(0.17, 1.7)
func mark(arc: float, wide: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2(wide, wide)
	var s := ShaderMaterial.new()
	s.shader = Shader.new()
	s.shader.code = INK
	s.set_shader_parameter("arc", arc)
	q.material = s
	m.mesh = q
	m.visible = false
	add_child(m)
	return m
func rest() -> void:
	armed = false
	held = -1.0
# What the stick asks for in this picture: nothing, or {way, hard}.
func read(v: Vector2, dt: float) -> Dictionary:
	var n := v.length()
	if n < 0.3:
		armed = true
		push = 0.0
		held = -1.0
		return {}
	if armed:
		push += dt
		if n < 0.55 or push < 0.028: return {}      # one more picture, so that a slanted flick is read as slanted
		armed = false
		held = 0.0
		last = v.normalized()
		return {way = last, hard = false}
	if held >= 0.0: held += dt
	if n > 0.7 and v.normalized().dot(last) < 0.5:  # rolled on to somebody else
		last = v.normalized()
		held = 0.0
		return {way = last, hard = false}
	if held > HOLD:
		held = -1.0
		return {way = last, hard = true}
	return {}
func show_(foe: Node3D, way: Vector3) -> void:
	who = foe
	who_t = 1.0
	side_t = 1.0
	side.rotation.y = atan2(-way.x, -way.z)
func step(dt: float) -> void:
	who_t = maxf(0.0, who_t - dt * 1.5)
	side_t = maxf(0.0, side_t - dt * 2.6)
	if who and (not is_instance_valid(who) or not who.alive()): who_t = minf(who_t, 0.35)
	under.visible = who_t > 0.0 and who != null and is_instance_valid(who)
	side.visible = side_t > 0.0
	if under.visible: put(under, who.position, who_t)
	if side.visible: put(side, game.you.position, side_t)
func put(m: MeshInstance3D, p: Vector3, k: float) -> void:
	m.position = Vector3(p.x, game.floor_at(p) + 0.025, p.z)
	(m.mesh.material as ShaderMaterial).set_shader_parameter("much", smoothstep(0.0, 0.6, k))
