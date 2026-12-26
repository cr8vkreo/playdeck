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
var back := false                    # goes backwards
var frame := 1.0 / 60.0              # how long this step is
var loose := false                   # a roll, a leap, a rush: the feet are where the movement has them
var step_to := []                    # how a step of a blow ends: [movement, time]
var taken := 0.0                     # a blow just met the shield: the arms still show it
var taken_as := ""
var flash := 0.0
var stop := 0.0                      # a held breath when a blow lands
var fall := 0.0
var off_ground := false
var weight := 1.0
func body(who: String, s: float) -> void:
	size = s
	wide = (0.36 if s < 1.3 else 0.46) * s
	fig.setup(who, s)
	fig.floor_ = under
	add_child(fig)
# The ground under a foot, for the feet: near the height the body stands on.
func under(x: float, z: float, y: float) -> float: return game.land.ground(x, z, y + 0.05) if game else y
func ahead() -> Vector3: return Vector3(-sin(yaw), 0, -cos(yaw))
# Where a blow meets the body: a blade reaches past it, but what flies off comes from the body itself.
func on_body(p: Vector3) -> Vector3:
	var o := p - position
	var flat := Vector2(o.x, o.z).limit_length(0.24 * size)
	return position + Vector3(flat.x, clampf(o.y, 0.45 * size, 1.45 * size), flat.y)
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
	step_to = []
	loose = false
	taken = 0.0
	to("act")
	var c := Moves.at(m, 0.0)
	fig.play(c[0], c[1] - c[2] * frame, fade, c[2])
	fig.layer("", false)
# Follows a move through its clips. Gives false when it is over.
func follow(dt: float) -> bool:
	var before := mt
	mt += dt
	var c := Moves.at(move, mt)
	var fast: float = c[2] if dt > 0.0 else 0.0
	if c[0] != fig.clip: fig.play(c[0], c[1] - fast * frame, 0.07, fast)
	else: fig.seek(c[1], fast, frame)
	var want := 0.0
	var much := 1.0 if team == 0 else size * 0.9
	fig.stuck_ = crowds()
	for g: Array in move.get("go", []):
		want += smoothstep(0.0, 1.0, clampf((mt - g[0]) / (g[1] - g[0]), 0.0, 1.0)) * g[2]
		if before <= g[0] and mt > g[0]:
			loose = absf(g[2]) * much > 2.1 * size and g.size() < 4
			if not loose:
				var e := Moves.at(move, g[1])
				step_to = [e[0], e[1]]
				if g.size() > 3: fig.tread.leap(fig, ahead() * g[2] * much, g[1] - g[0])
				else: fig.tread.go(fig, ahead() * (g[2] * much if not fig.stuck_ else 0.0), g[1] - g[0])
		elif loose and before <= g[1] and mt > g[1]: loose = false
	var step := (want - gone) * much
	gone = want
	if step > 0.0 and fig.stuck_: step = 0.0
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
		if g < sole - 1.2 and (team != 0 or state in ["act", "hurt", "open", "down"] or guard_up()): return         # they know where the edge is; and no blow, given or taken, carries you over it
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
func guard_up() -> bool: return false
# Legs go where the body goes; the chest looks where it wants to. `goal`: how fast it means to be.
const WALKS := ["walk_slow", "walk", "walk_brisk", "jog", "jog_soft", "sprint"]
func gait(speed: Vector3, _dt: float, guard := "", still := -1.0, goal := 0.0) -> void:
	var v := speed.length() / size
	var k: Dictionary = stance()
	loose = false
	if v > 0.15:
		var l := speed.rotated(Vector3.UP, -yaw)
		var a := atan2(-l.x, -l.z)                  # to the left of straight ahead
		back = absf(a) > (1.45 if back else 1.8)
		if back: a = wrapf(a + PI, -PI, PI)
		a = clampf(a, -1.3, 1.3)
		var meant := maxf(v, goal / size)
		fig.tread.stop(fig)
		fig.actor.roam(Vector3(sin(a), 0, cos(a)) * meant, k.idle, k.get("walks", WALKS))
		fig.actor.rate = maxf(0.45, fig.actor.rate * v / meant) * (-1.0 if back else 1.0)
	else:
		back = false
		fig.actor.roam(Vector3.ZERO, k.idle, WALKS)
		fig.tread.stand(fig, frame)
	if taken > 0.0 and taken_as != "": fig.layer(taken_as, true)
	elif guard != "": fig.layer(guard, true, still)
	elif v > 0.15 and k.get("carry", "") != "" and v < 5.0: fig.layer(k.carry, true)
	else: fig.layer("", false)
	for f: String in fig.actor.fell: if v > 0.4: step_sound(speed.length())
func step_sound(v: float) -> void: game.footstep(self, v)
func stance() -> Dictionary: return {idle = "idle", walk = 1.5}
func still() -> void:
	fig.actor.side_goal = 0.0
	loose = false
# A shove: the body goes back and the feet catch it. `v`: how fast it starts, `slow`: how quickly that is over.
func shoved(v: Vector3, slow: float) -> void:
	vel = v
	var t := v.length() / slow
	step_to = []
	if t > 0.02: fig.tread.go(fig, v * t * 0.5, t, true)
func jolted(from: Vector3, much: float) -> void:       # `from`: where it came from, in the world
	if from.length_squared() > 0.0001: fig.jolt(from.normalized().rotated(Vector3.UP, -yaw), much)
# The eyes stay on whom it is about.
var carried := false                 # the movement itself takes the body along
func gaze() -> Node3D: return null
func look_(_dt: float) -> void:
	var o := gaze() if state in ["stand", "drink"] else null
	fig.look = Vector2.ZERO
	if o == null: return
	var d := o.position - position
	var a := wrapf(turned(d) - yaw, -PI, PI)
	if absf(a) < 2.0: fig.look = Vector2(clampf(a, -0.85, 0.85), clampf(atan2(o.position.y + 1.5 * o.size - position.y - 1.6 * size, maxf(0.8, Vector2(d.x, d.z).length())), -0.4, 0.5))
# Moves the skeleton on and turns the body.
func draw_(dt: float) -> void:
	rotation.y = yaw
	taken -= dt
	if dt > 0.0:
		fig.actor.firm = not loose
		if loose or off_ground or fall > 0.0: fig.tread.stop(fig)
		elif fig.tread.on: fig.tread.step(fig, dt, step_to[0] if step_to else fig.clip, step_to[1] if step_to else fig.time)
		elif state == "act": fig.tread.stand(fig, dt)
		elif state != "stand" and state != "drink": fig.tread.stop(fig)
		look_(dt)
		fig.step(dt)
		if carried: slide(Basis(Vector3.UP, yaw) * (fig.Body.ROUND * fig.actor.moved) * size)
		if fig.trod:
			fig.trod = false
			if state != "dead": game.footstep(self, 0.8)
	if flash > 0.0:
		flash = maxf(0.0, flash - dt * 6.0)
		fig.mat.set_shader_parameter("flash", flash)
