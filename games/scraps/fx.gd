extends Node3D
# Fluff, sparks, scraps of paper. One pool, drawn at once.
const Make := preload("make.gd")
const MOST := 260
var mm := MultiMesh.new(); var bits: Array = []; var luck := RandomNumberGenerator.new(); var rings: Array = []
func _ready() -> void:
	mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; var b := Make.new(); b.add(Make.ball(0.5, 8), Transform3D.IDENTITY, Color.WHITE, 0); mm.mesh = b.done(); mm.instance_count = MOST; mm.visible_instance_count = 0; var n := MultiMeshInstance3D.new(); n.multimesh = mm; var s := Make.stuff(); n.material_override = s; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n); n.custom_aabb = AABB(Vector3(-50, -50, -50), Vector3(400, 200, 100))
func puff(at: Vector2, many: int, tone: Color, size := 0.2, speed := 3.0, life := 0.5, up := 1.0, fall := 0.0, flat := false) -> void:
	for i in many:
		if bits.size() >= MOST: bits.pop_front()
		var a := luck.randf() * TAU; bits.append({p = Vector3(at.x, at.y, luck.randf_range(0.0, 0.5)), v = Vector3(cos(a) * speed * luck.randf_range(0.4, 1.0), sin(a) * speed * luck.randf_range(0.3, 1.0) * (0.35 if flat else 1.0) + up, luck.randf_range(-0.5, 1.0) * speed * 0.4), s = size * luck.randf_range(0.6, 1.3), t = 0.0, l = life * luck.randf_range(0.7, 1.3), c = tone, g = fall, r = luck.randf() * TAU, w = luck.randf_range(-9, 9), f = fall > 0.0})
func ring(at: Vector2, tone: Color, many := 14, speed := 6.0) -> void:
	for i in many: var a := TAU * i / many; if bits.size() < MOST: bits.append({p = Vector3(at.x, at.y, 0.4), v = Vector3(cos(a), sin(a), 0) * speed, s = 0.16, t = 0.0, l = 0.38, c = tone, g = 0.0, r = a, w = 0.0, f = false})
func step(dt: float) -> void:
	for b: Dictionary in bits: b.t += dt; b.v.y -= b.g * dt; b.v *= exp(-(1.2 if b.g > 0.0 else 4.0) * dt); b.p += b.v * dt; b.r += b.w * dt
	bits = bits.filter(func (b: Dictionary) -> bool: return b.t < b.l); mm.visible_instance_count = bits.size()
	for i in bits.size():
		var b: Dictionary = bits[i]; var u: float = b.t / b.l; var s: float = b.s * (1.0 - u * u); mm.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(b.r, b.r * 0.7, 0)) * Basis.from_scale(Vector3(s, s * (0.25 if b.f else 1.0), s)), b.p)); mm.set_instance_color(i, b.c)
