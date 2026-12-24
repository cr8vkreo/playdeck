extends Node2D
# An actor seen from the side, drawn flat: the same movements for 2D games.
# Far arm and leg first and darker, one outline round everything.
#
#   var b := Flat.new(); add_child(b); b.actor.play("run")
#   b.step(delta)                    b.motion.x: pixels it went, for the game's own mover
#   b.left = true                    looks the other way
#   b.wear({skin = .., top = .., legs = .., shoes = .., hair = ..})
#   b.at("hand_r")                   where a joint is on the screen, for props and hits
const Actor := preload("actor.gd")
const FAR := 0.68
var actor := Actor.new()
var size := 90.0               # pixels a metre
var left := false
var view := 0.45               # turned this much towards us (radians), so that both shoulders show
var line := 3.0
var ink := Color("14121c")
var motion := Vector2.ZERO
var kit := {skin = Color("b9825c"), top = Color("d8443a"), legs = Color("2b3350"), shoes = Color("e9e3d6"), hair = Color("1c1512"), sleeves = Color("d8443a")}
var thing := []                # [[from, to, width, colour], ..] metres along the right hand's grip, drawn in the hand
func wear(what: Dictionary) -> void: kit.merge(what, true); queue_redraw()
func step(dt: float) -> void:
	actor.step(dt)
	motion = Vector2(actor.moved.z * size * (-1.0 if left else 1.0), 0)
	queue_redraw()
func flat(p: Vector3) -> Vector2:
	var x := p.z * cos(view) + p.x * sin(view)
	return Vector2(-x if left else x, -p.y) * size
func at(joint: String) -> Vector2: return flat(actor.at[Actor.Moves.NAMES.find(joint)])
func _draw() -> void:
	if actor.at.is_empty(): return
	var a := actor
	var parts := []            # [from, to, width there, width here, colour] in metres, back to front
	var near_r := cos(view) >= 0.0 and not left      # looking right, its right side is the one nearer to us
	for turn_ in 2:
		var right := (turn_ == 1) == near_r
		var dim := 1.0 if turn_ == 1 else FAR
		var arm: int = Actor.ARM_R if right else Actor.ARM_L
		var leg: int = Actor.THIGH_R if right else Actor.THIGH_L
		var limb := []
		var c := func(name: String) -> Color: var k: Color = kit[name]; return Color(k.r * dim, k.g * dim, k.b * dim)
		limb.append([a.at[leg], a.at[leg + 1], .085, .062, c.call("legs")])
		limb.append([a.at[leg + 1], a.at[leg + 2], .062, .042, c.call("legs")])
		limb.append([a.at[leg + 2] + a.turn[leg + 2] * Vector3(0, -.03, -.03), a.at[leg + 3] + a.turn[leg + 3] * Vector3(0, 0, .06), .048, .036, c.call("shoes")])
		var up := [[a.at[arm], a.at[arm + 1], .058, .044, c.call("sleeves")], [a.at[arm + 1], a.at[arm + 2], .042, .032, c.call("skin")],
			[a.at[arm + 2], a.at[arm + 2] + a.turn[arm + 2] * Vector3(-.07 if right else .07, 0, 0), .044, .038, c.call("skin")]]
		if right:
			for t: Array in thing:
				var l := a.held("r", t[0], t[1]); var to := a.place.affine_inverse()
				up.push_front([to * l[0], to * l[1], t[2], t[2] * .7, t[3]])
		if turn_ == 0: parts = up + limb
		else:
			var trunk := [[a.at[Actor.PELVIS], a.at[Actor.SPINE2], .125, .125, kit.legs], [a.at[Actor.SPINE1], a.at[Actor.SPINE3] + a.turn[Actor.SPINE3] * Vector3(0, .06, 0), .125, .15, kit.top],
				[a.at[Actor.NECK], a.at[Actor.HEAD], .05, .05, kit.skin], [a.at[Actor.HEAD] + a.turn[Actor.HEAD] * Vector3(0, .05, .015), a.at[Actor.HEAD] + a.turn[Actor.HEAD] * Vector3(0, .10, .01), .092, .10, kit.skin]]
			parts += limb + trunk
			parts.append([a.at[Actor.HEAD] + a.turn[Actor.HEAD] * Vector3(0, .15, -.02), a.at[Actor.HEAD] + a.turn[Actor.HEAD] * Vector3(0, .08, -.055), .085, .07, kit.hair])
			parts += up
	for p: Array in parts: _limb(flat(p[0]), flat(p[1]), p[2] * size + line, p[3] * size + line, ink)
	for p: Array in parts: _limb(flat(p[0]), flat(p[1]), p[2] * size, p[3] * size, p[4])
func _limb(a: Vector2, b: Vector2, ra: float, rb: float, c: Color) -> void:
	draw_circle(a, ra, c); draw_circle(b, rb, c)
	var d := b - a
	if d.length() < 0.5: return
	var s := d.normalized().orthogonal()
	draw_colored_polygon(PackedVector2Array([a + s * ra, b + s * rb, b - s * rb, a - s * ra]), c)
