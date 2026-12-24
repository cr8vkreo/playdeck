extends Node3D
# What the keeper and everybody against them have in common: a body that walks,
# swings, gets hit and falls.
const Figure := preload("res://figure.gd")
const Moves := preload("res://moves.gd")
var game: Node                       # the world they fight in (play.gd)
var fig := Figure.new()
var team := 1
var size := 1.0
var wide := 0.36
var yaw := 0.0
var vel := Vector3.ZERO
var hp := 100.0
var hp_max := 100.0
var state := "stand"                 # stand, act, roll, hurt, open, down, dead
var st := 0.0                        # how long in it
var move := {}
var move_name := ""
var mt := 0.0
var done := {}                       # who this blow has already touched, and what it already did
var gone := 0.0                      # how much of the way forward is made
var was: Array[Vector3] = []         # the blade a moment ago
var wet := false
var foot := 0.0
var legs := 0.0                      # how far the legs are turned from the chest
var flash := 0.0
var stop := 0.0                      # a held breath when a blow lands
var fall := 0.0
var off_ground := false
var weight := 1.0
func body(who: String, s: float) -> void:
	size = s
	wide = (0.36 if s < 1.3 else 0.46) * s
	fig.setup(who, s)
	add_child(fig)
func ahead() -> Vector3: return Vector3(-sin(yaw), 0, -cos(yaw))
func chest() -> Vector3: return position + Vector3(0, 1.25 * size, 0)
# A big one takes up more room while it swings: arms, knees and the turning hip, not only the trunk.
func girth() -> float: return (0.30 if state == "act" else 0.12) if size > 1.3 else 0.0
func tall() -> float: return 1.78 * size
func alive() -> bool: return state != "dead"
static func turned(d: Vector3) -> float: return atan2(-d.x, -d.z)
func face(d: Vector3, rate: float, dt: float) -> void: if d.length_squared() > 0.0001: yaw = rotate_toward(yaw, turned(d), rate * dt)
func to(s: String) -> void:
	state = s
	st = 0.0
func act(name: String, m: Dictionary, fade := 0.09) -> void:
	move = m
	move_name = name
	mt = 0.0
	gone = 0.0
	done = {}
	was = []
	to("act")
	var c := Moves.at(m, 0.0)
	fig.play(c[0], c[1], fade, 0.0)
	fig.layer("", false)
# Follows a move through its clips. Gives false when it is over.
func follow(dt: float) -> bool:
	var before := mt
	mt += dt
	var c := Moves.at(move, mt)
	if c[0] != fig.clip: fig.play(c[0], c[1], 0.07, 0.0)
	fig.time = c[1]
	var want := 0.0
	for g: Array in move.get("go", []): want += smoothstep(0.0, 1.0, clampf((mt - g[0]) / (g[1] - g[0]), 0.0, 1.0)) * g[2]
	var step := (want - gone) * (1.0 if team == 0 else size * 0.9)
	gone = want
	if step > 0.0 and crowds(): step = 0.0
	if step != 0.0: slide(ahead() * step)
	var a: Variant = move.get("aim")
	fig.aim = clampf(minf((mt - a[0]) / 0.10, (a[1] - mt) / 0.12), 0.0, 1.0) if a != null else 0.0
	for d: Array in move.get("does", []): if before < d[0] and mt >= d[0]: does(d)
	return mt < Moves.length(move)
func does(_d: Array) -> void: pass
func crowds() -> bool: return false
# The blade between the last picture and this one, against everybody else.
func cut(low: float, high: float, thick: float) -> void:
	var on := -1
	var i := 0
	for h: Array in move.get("hits", []):
		if mt >= h[0] and mt <= h[1]: on = i
		i += 1
	if on < 0:
		was = []
		return
	var now: Array[Vector3]
	if move.has("bash"):
		var p := chest() - Vector3(0, 0.1, 0)
		now = [p, p + ahead() * float(move.bash)]
	else: now = fig.blade("r", low - (0.0), high + move.get("reach", 0.0) * 0.0)
	if was.is_empty(): was = now
	for f: Node3D in game.folk:
		if f.team == team or not f.alive() or done.has([on, f]): continue
		var lo: Vector3 = f.position + Vector3(0, 0.25, 0)
		var hi: Vector3 = f.position + Vector3(0, f.tall() - 0.2, 0)
		for k in 4:
			var g := k / 3.0
			var q := Geometry3D.get_closest_points_between_segments(was[0].lerp(now[0], g), was[1].lerp(now[1], g), lo, hi)
			if q[0].distance_to(q[1]) < f.wide + thick:
				done[[on, f]] = true
				touch(f, q[0], on)
				break
	was = now
func touch(_f: Node3D, _p: Vector3, _n: int) -> void: pass
# Goes, bumps, and stands on what is under it.
# `sole` is the step really stood on: on stairs a quick body rises later than its feet.
var sole := -99.0
func stood() -> float: return sole if fall <= 0.0 and sole > position.y and sole < position.y + 1.6 else position.y
func slide(d: Vector3) -> void:
	var land: RefCounted = game.land
	var n := ceili(d.length() / 0.25)
	sole = stood()
	for i in n:
		var p := position + d / n
		p.y = sole
		p = land.push(p, wide * 0.9, tall() * 0.8)
		var g: float = land.ground(p.x, p.z, sole)
		if team != 0 and g < sole - 1.2: return         # they know where the edge is
		position = Vector3(p.x, position.y, p.z)
		if g > sole - 0.5 and fall <= 0.0: sole = g
func settle(dt: float) -> void:
	var g: float = game.land.ground(position.x, position.z, stood())
	if g > position.y - 0.02 or (fall <= 0.0 and g > position.y - 0.5 and not off_ground):
		if g > position.y: position.y = move_toward(position.y, g, maxf(maxf(2.6, vel.length() * 1.3), (g - position.y) * 14.0) * dt)
		else: position.y = move_toward(position.y, g, maxf(5.0, vel.length() * 1.5) * dt)
		fall = 0.0
	else:
		fall += 18.0 * dt
		position.y = maxf(position.y - fall * dt, g)
	wet = game.wet(position)
# Legs go where the body goes; the chest looks where it wants to.
func gait(speed: Vector3, dt: float, guard := "") -> void:
	var v := speed.length()
	var side := 0.0
	var back := false
	if v > 0.15:
		var a := wrapf(turned(speed) - yaw, -PI, PI)
		if absf(a) > 1.75:
			back = true
			a = wrapf(a + PI, -PI, PI)
		side = clampf(a, -1.25, 1.25)
	legs = lerp_angle(legs, side, minf(1.0, dt * 9.0))
	fig.rotation.y = legs
	fig.twist = -legs
	var k: Dictionary = stance()
	var c: String = k.idle
	var rate := 1.0
	if v > 0.15:
		if v < k.walk * 1.45:
			c = k.go
			rate = v / (1.35 * size) if c == "Walk_Loop" else v / (0.95 * size)
		elif v < 5.4 * size:
			c = "Jog_Fwd_Loop"
			rate = v / (3.7 * size)
		else:
			c = "Sprint_Loop"
			rate = v / (6.0 * size)
		if back: rate = -rate
	if fig.clip != c:
		var keep := fposmod(fig.time / fig.Rig.length(fig.clip), 1.0) if fig.Rig.loops(fig.clip) and v > 0.15 else 0.0
		fig.play(c, keep * fig.Rig.length(c), 0.16, rate)
	fig.rate = rate
	fig.layer(guard, guard != "")
	if v > 0.4:
		foot += dt * absf(rate) / fig.Rig.length(c) * 2.0
		if foot >= 1.0:
			foot -= 1.0
			step_sound(v)
func step_sound(v: float) -> void: game.footstep(self, v)
func stance() -> Dictionary: return {idle = "Idle_Loop", go = "Walk_Loop", walk = 1.5}
func still() -> void:
	legs = 0.0
	fig.twist = 0.0
	fig.rotation.y = lerp_angle(fig.rotation.y, 0.0, 0.3)
func show_(dt: float) -> void:
	rotation.y = yaw
	if flash > 0.0:
		flash = maxf(0.0, flash - dt * 6.0)
		fig.mat.set_shader_parameter("flash", flash)
