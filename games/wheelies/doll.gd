extends Node3D
# A driver: one of the crew in the colour somebody chose. In a kart or on his feet; ride() moves him.
const Crew := preload("crew.gd")
const Body := preload("body.gd")
const KNOX := 0
const TONES := ["ff6a1a", "2f7bff", "ff2f7e", "35c94a", "ffbf1f", "7b3dff", "e8252f", "17c3b2", "eef1f6", "2b2a36"]
var look := {kind = 0, tone = 0}
var body: Node3D
var seated := false
var fine := true                 # close to the eye
static func tone_of(i: int) -> int: return Crew.of(i).tone
func dress(l: Dictionary) -> void:
	look = l.duplicate()
	if body: body.queue_free()
	body = Body.new()
	body.seated = seated
	body.build(Crew.of(look.kind).id, fine, Color(TONES[look.tone]))
	add_child(body)
	body.scale = Vector3.ONE * (0.86 if seated else 0.80) * body.tall
# Where the steering wheel is, seen from the seat.
func hold(at: Vector3, wide: float) -> void:
	body.rail = at / body.scale.x
	body.wide = wide / body.scale.x
func flash(c: Color) -> void: body.skin.set_shader_parameter("flash", c)
func ghostly(a: float) -> void: body.skin.set_shader_parameter("thin", a)
# c: a racer, or nothing for standing about. joy: 0 calm, 1 cheering, -1 sorry.
func ride(c: Variant, dt: float, joy := 0.0) -> void: body.ride(c, dt, joy)
