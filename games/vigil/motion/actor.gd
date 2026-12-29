extends RefCounted
# Somebody who moves. An actor plays movements, joins any one to any other
# without a jump, keeps standing feet where they stand, and knows where every
# joint is. It draws nothing: body.gd puts it on a 3D skeleton, flat.gd on a
# flat figure, hits.gd asks it where fists, blades and bodies are.
#
#   var a := Actor.new()
#   a.play("jog")                     now, joined from whatever it was doing
#   a.go("sleep")                     the same, but gets up or lies down first
#   a.over("rifle_aim")               only the upper body; over("") ends it
#   a.step(delta)                     once a frame; then a.moved and a.turned
#                                     say how far the body itself has gone
const Moves := preload("moves.gd")
const N := 22
const UP: Array = Moves.UP
const TOP := 0b11111111111110                      # everything above the hips
const TAU3 := 2.0943951
enum {PELVIS, SPINE1, SPINE2, SPINE3, NECK, HEAD, CLAV_L, ARM_L, FORE_L, HAND_L, CLAV_R, ARM_R, FORE_R, HAND_R, THIGH_L, CALF_L, FOOT_L, BALL_L, THIGH_R, CALF_R, FOOT_R, BALL_R}
# ---- The body it has. Metres, standing in the T; body.gd fills in its own.
var off: Array[Vector3] = [Vector3(), Vector3(0, .085, -.01), Vector3(0, .125, -.005), Vector3(0, .135, 0), Vector3(0, .165, -.01), Vector3(0, .115, .015),
	Vector3(.025, .115, 0), Vector3(.155, 0, 0), Vector3(.285, 0, 0), Vector3(.26, 0, 0), Vector3(-.025, .115, 0), Vector3(-.155, 0, 0), Vector3(-.285, 0, 0), Vector3(-.26, 0, 0),
	Vector3(.095, 0, 0), Vector3(0, -.455, 0), Vector3(0, -.445, 0), Vector3(0, -.066, .12), Vector3(-.095, 0, 0), Vector3(0, -.455, 0), Vector3(0, -.445, 0), Vector3(0, -.066, .12)]
var leg := 0.90
var raise := 0.0               # soles thicker than the library's
# ---- What it does
var clip := ""
var info := {}
var time := 0.0
var rate := 1.0
var flip := false
var ended := false             # a movement that does not loop has come to its end
var line: Array = []           # what comes after it: names, or [name, options]
var top := ""                  # a second movement, for the upper body
var top_info := {}
var top_time := 0.0
var top_rate := 1.0
var top_flip := false
var top_mask := TOP
var top_ended := false
var turns_apart := true        # movements that turn the body turn the game's body
# ---- Put on top of the movement by the game
var lean := Vector2.ZERO       # forward, to the left (radians)
var twist := 0.0               # of the trunk, to the left
var aim := Vector2.ZERO        # trunk and arms: to the left, up
var look := Vector2.ZERO       # the head only: to the left, up
var sink := 0.0                # hips lower (metres)
var warp := 1.0                # length of the steps; roam() sets it
var side := 0.0                # legs turned this far to the left under a trunk that still looks ahead
var side_goal := 0.0
var tilt := 0.0                # how far a handle leans from the thumb's side to the fingers' way, as in a thrust
var firm := true               # standing feet stay where they stand
var ground := Callable()       # world place -> height of the floor there
var place := Transform3D()     # where the body is: this actor's space to the world
var reach := {}                # "l"/"r" -> [place in the world, how much, turn or null]
var foot := {}                 # "l"/"r" -> where the game wants that ankle, in the world (footwork.gd)
# ---- What came out
var q: Array[Quaternion] = []       # every bone, seen from the one above
var hip := Vector3.ZERO             # middle of the hip joints
var turn: Array[Quaternion] = []    # every bone, seen from the body
var at: Array[Vector3] = []         # every joint, seen from the body
var moved := Vector3.ZERO           # how far the movement carried the body in this step
var turned := 0.0
var fell: Array = []                # feet that came down in this step: "l", "r"
var _raw: Array[Quaternion] = []
var _aux: Array[Quaternion] = []
var _was: Array[Quaternion] = []    # the last two poses, before what the game adds
var _was2: Array[Quaternion] = []
var _hip1 := Vector3.ZERO
var _hip2 := Vector3.ZERO
var _dt := 1.0 / 60.0
var _join := 0.0                    # a join starts in the next step, and takes this long
var _axis: Array[Vector3] = []      # what is still left over from before, per bone
var _a0 := PackedFloat32Array()
var _v0 := PackedFloat32Array()
var _h0 := Vector3.ZERO
var _hv := Vector3.ZERO
var _span := 0.0
var _gone := 9.0
var _pin := [null, null]            # where a standing foot stands, in the world
var _slack := [Vector3.ZERO, Vector3.ZERO]
var _hop := [0.0, 0.0]              # how high a foot is lifted to its new place
var _down := [true, true]
var _new := true
var _past := 0.0                    # clip time before this step
func _init() -> void:
	for a: Array in [q, turn, _raw, _aux, _was, _was2]:
		a.resize(N)
		a.fill(Quaternion())
	at.resize(N)
	_axis.resize(N)
	_axis.fill(Vector3.UP)
	_a0.resize(N)
	_v0.resize(N)
# ---- Playing ---------------------------------------------------------------
# Options: from (seconds, or "best" for the frame that fits the feet now),
# rate, flip, join (seconds; leave it out and it fits itself), again.
func play(name: String, o := {}) -> void:
	if name == clip and not ended and info.loop and not o.get("again", false) and o.get("flip", flip) == flip:
		rate = o.get("rate", rate)
		return
	if not Moves.has(name):
		push_error("no such movement: " + name)
		return
	var next := Moves.info(name)
	var mirror: bool = o.get("flip", false)
	var start = o.get("from", "best" if next.loop else 0.0)
	time = _fits(next, mirror) if start is String else float(start)
	_past = time
	clip = name
	info = next
	flip = mirror
	rate = o.get("rate", 1.0)
	ended = false
	line = []
	_join = o.get("join", -1.0)
	if _new: _join = 0.0
# Afterwards: go on with this once the movement has ended.
func then(name: String, o := {}) -> void: line.append([name, o])
# Gets there by itself: up from the floor, off the horse, out of the chair.
func go(name: String, o := {}) -> void:
	var here: String = posture()
	var way := Moves.bridge(here, Moves.info(name).start)
	if way.is_empty(): return play(name, o)
	play(way[0])
	for k: String in way.slice(1): then(k)
	then(name, o)
# How the body is now, or will be when what it does is over.
func posture() -> String:
	if clip == "": return "stand"
	return info.end if info.loop or time * Moves.FPS > float(info.n) * 0.5 else info.start
# A movement for the upper body alone. over("") hands it back.
func over(name: String, o := {}) -> void:
	if name == top and name != "" and not o.get("again", false):
		top_rate = o.get("rate", top_rate)
		return
	if name == "" and top == "": return
	top = name
	top_info = Moves.info(name) if name != "" else {}
	top_time = o.get("from", 0.0)
	top_rate = o.get("rate", 1.0)
	top_flip = o.get("flip", false)
	top_mask = o.get("mask", TOP)
	top_ended = false
	if not _new and _join == 0.0: _join = o.get("join", -1.0)
# Frame of what is playing now, and whether this step went over a frame.
func frame() -> float: return time * Moves.FPS
func passed(f: float) -> bool: return _past * Moves.FPS <= f and time * Moves.FPS > f and not info.is_empty()
func left() -> float: return maxf(0.0, Moves.length(clip) - time) / maxf(rate, 0.01) if clip != "" and not info.loop else 0.0
# A blow counts between these frames, and only there.
func live() -> bool:
	if not info.has("live"): return false
	return time * Moves.FPS >= float(info.live[0]) and _past * Moves.FPS <= float(info.live[1])
# After the blow a movement may be left for the next one.
func may_leave() -> bool:
	if clip == "" or info.loop or ended: return true
	var f: float = info.get("let", info.live[1] + 5.0 if info.has("live") else float(info.n) * 0.75)
	return time * Moves.FPS >= f
# Walks, runs and sidesteps as fast as the game moves the body: `go_` is the
# speed seen from the body (x to the left, z ahead), `steps` the movements to
# choose from. Steps get longer before they get quicker.
func roam(go_: Vector3, idle: String, steps: Array) -> void:
	var fast := Vector2(go_.x, go_.z).length()
	if fast < 0.12:
		warp = 1.0
		side_goal = 0.0
		play(idle)
		return
	var best := ""
	var least := INF
	var way := Vector2(go_.x, go_.z) / fast
	for k: String in steps:
		var e := Moves.info(k)
		var g := Vector2(e.go[0], e.go[1])
		if e.speed < 0.1: continue
		var off_way := absf(g.angle_to(way))      # what the legs have to be turned by
		if off_way > 1.6: continue
		var off_speed := absf(log(fast / (e.speed * leg / 0.9)))
		var bad := off_way * 0.75 + off_speed - (0.18 if k == clip else 0.0)
		if bad < least:
			least = bad
			best = k
	if best == "": return
	play(best)
	side_goal = clampf(-Vector2(info.go[0], info.go[1]).angle_to(way), -1.3, 1.3)
	var much: float = fast / (float(Moves.info(best).speed) * leg / 0.9)
	warp = clampf(sqrt(much), 0.72, 1.28)
	rate = clampf(much / warp, 0.6, 1.6)
func _fits(e: Dictionary, mirror: bool) -> float:
	if _new or clip == "": return 0.0
	var least := INF
	var best := 0
	var scale := 0.9 / leg
	var l := at[FOOT_L] * scale
	var r := at[FOOT_R] * scale
	var many := int(e.n) - 1
	for i in range(0, many, maxi(1, many / 60)):
		var f := Moves.feet(e.name, i, mirror)
		var g := Moves.feet(e.name, (i + 2) % many, mirror)
		var c: float = l.distance_squared_to(f[0]) + r.distance_squared_to(f[1])
		# and the foot that moves goes on the way it went
		c += (_foot_v[0] * scale / 15.0 - (g[0] - f[0])).length_squared() + (_foot_v[1] * scale / 15.0 - (g[1] - f[1])).length_squared()
		if c < least:
			least = c
			best = i
	return best / Moves.FPS
var _foot_v := [Vector3.ZERO, Vector3.ZERO]
# Seen from another frame from now on, without moving in the world.
func reframe(to: Transform3D) -> void:
	var d := to.affine_inverse() * place
	var r := d.basis.get_rotation_quaternion()
	for a: Array in [_was, _was2, q]: a[PELVIS] = (r * a[PELVIS]).normalized()
	for i in N:
		turn[i] = (r * turn[i]).normalized()
		at[i] = d * at[i]
	hip = d * hip
	_hip1 = d * _hip1
	_hip2 = d * _hip2
	_foot_at = [d * (_foot_at[0] as Vector3), d * (_foot_at[1] as Vector3)]
	_foot_v = [r * (_foot_v[0] as Vector3), r * (_foot_v[1] as Vector3)]
	place = to
# Where in the frame of a mount, a ledge or a partner the movement has the body
# now. High up, the hips go where a body of 1.80 m would have them: the saddle
# does not come lower for a shorter leg.
func clip_place() -> Vector3:
	if clip == "" or not info.has("place"): return Vector3.ZERO
	var p := Moves.path_at(clip, time, flip) * 0.9
	var h := Moves.hip_at(clip, time)
	return Vector3((-info.place[0] if flip else info.place[0]) + p.x, (0.9 - leg) * h * smoothstep(1.05, 1.5, h), info.place[1] + p.y)
# ---- One step --------------------------------------------------------------
func step(dt: float) -> void:
	if clip == "" or dt <= 0.0: return
	_past = time
	moved = Vector3.ZERO
	turned = 0.0
	var ahead := dt * rate
	var end := Moves.length(clip)
	if not info.loop and time + ahead >= end and not ended:
		_carry(time, end)
		ahead = time + ahead - end
		time = end
		if line.is_empty(): ended = true
		else:
			var rest := line.slice(1)
			var n: Array = line[0]
			var o: Dictionary = n[1].duplicate()
			o.again = true
			play(n[0], o)
			line = rest
			_carry(time, time + ahead)
			time += ahead
	elif not ended:
		_carry(time, time + ahead)
		time += ahead
	if top != "":
		top_time += dt * top_rate
		if not top_info.loop and top_time >= Moves.length(top): top_ended = true
	tilt = lerpf(tilt, _tilt(), 1.0 - exp(-40.0 * dt))
	side = lerp_angle(side, side_goal, 1.0 - exp(-10.0 * dt))
	if absf(side) > 0.001: moved = moved.rotated(Vector3.UP, side)
	hip = _pose(time, top_time, q)
	if _join != 0.0: _begin(dt)
	_new = false
	_gone += dt
	if _gone < _span:
		for i in N:
			var x := _left_over(_a0[i], _v0[i], _gone, _span)
			if x > 0.00005: q[i] = (Quaternion(_axis[i], x) * q[i]).normalized()
		var h := _h0.length()
		if h > 0.0001: hip += _h0 / h * _left_over(h, _hv.dot(_h0) / h, _gone, _span)
	for i in N:
		_was2[i] = _was[i]
		_was[i] = q[i]
	_hip2 = _hip1
	_hip1 = hip
	_dt = dt
	_add()
	_solve()
	var before_l := at[FOOT_L]
	var before_r := at[FOOT_R]
	_feet(dt)
	for s: String in reach: _hand(s, reach[s])
	if _seen: _foot_v = [(at[FOOT_L] - _foot_at[0]) / dt, (at[FOOT_R] - _foot_at[1]) / dt]
	_foot_at = [at[FOOT_L], at[FOOT_R]]
	_seen = true
var _seen := false
var _foot_at := [Vector3.ZERO, Vector3.ZERO]
func _carry(a: float, b: float) -> void:
	var p := Moves.path_at(clip, a, flip)
	var n := Moves.path_at(clip, b, flip)
	var d := (Vector3(n.x - p.x, 0, n.y - p.y) * leg).rotated(Vector3.UP, -p.z)
	if info.has("rise"): d.y = float(info.rise) * leg / 0.9 * (b - a) / Moves.length(clip)
	moved += d.rotated(Vector3.UP, turned) * Vector3(warp, 1, warp)
	turned += n.z - p.z
func _pose(t: float, tt: float, out: Array[Quaternion]) -> Vector3:
	var h := Moves.sample(clip, t, flip, out)
	if top != "":
		Moves.sample(top, tt, top_flip, _aux)
		# The trunk is set by how it stood in the world, not on hips that do
		# something else: a cut stays level while the legs run.
		out[SPINE1] = (out[PELVIS].inverse() * _aux[PELVIS] * _aux[SPINE1]).normalized() if top_mask & 2 else out[SPINE1]
		for i in range(2, N): if top_mask & (1 << i): out[i] = _aux[i]
	h *= leg
	h.y += raise
	return h
# What is left of the difference at a join. It starts with the speed the body
# had and is gone, at rest, after `span`: nothing jumps and nothing stops dead.
static func _left_over(x: float, v: float, t: float, span: float) -> float:
	if x < 0.00001: return 0.0
	v = clampf(v, -20.0 * x / span * 0.5, 0.0)
	if v < 0.0: span = minf(span, -5.0 * x / v)
	if t >= span: return 0.0
	var a := maxf(0.0, (-8.0 * v * span - 20.0 * x) / (span * span))
	var s2 := span * span
	var s3 := s2 * span
	var A := -(a * s2 + 6.0 * v * span + 12.0 * x) / (2.0 * s3 * s2)
	var B := (3.0 * a * s2 + 16.0 * v * span + 30.0 * x) / (2.0 * s2 * s2)
	var C := -(3.0 * a * s2 + 12.0 * v * span + 20.0 * x) / (2.0 * s3)
	return maxf(0.0, ((((A * t + B) * t + C) * t + a * 0.5) * t + v) * t + x)
func _begin(dt: float) -> void:
	var old := maxf(0.0, time - dt * rate)
	if info.loop: old = time - dt * rate
	var old_hip := _pose(old, maxf(0.0, top_time - dt * top_rate), _raw)
	var most := 0.0
	for i in N:
		var d := _was[i] * q[i].inverse()
		if d.w < 0.0: d = -d
		var x := 2.0 * acos(clampf(d.w, -1.0, 1.0))
		_axis[i] = Vector3(d.x, d.y, d.z).normalized() if x > 0.002 else Vector3.UP
		var e := _was2[i] * _raw[i].inverse()
		if e.w < 0.0: e = -e
		var y := 2.0 * atan2(Vector3(e.x, e.y, e.z).dot(_axis[i]), e.w)
		_a0[i] = x if x > 0.002 else 0.0
		_v0[i] = clampf(wrapf(x - y, -PI, PI) / _dt, -30.0, 30.0)
		if i < HAND_L or i > FORE_R and i < BALL_L or i == THIGH_R or i == CALF_R: most = maxf(most, x)
	_h0 = _hip1 - hip
	_hv = ((_hip1 - hip) - (_hip2 - old_hip)) / _dt
	_span = _join if _join > 0.0 else clampf(0.10 + most * 0.13 + _h0.length() * 0.35, 0.12, 0.42)
	_gone = 0.0
	_join = 0.0
	# Feet that have to stand somewhere else step there.
	var f := [at[FOOT_L], at[FOOT_R]]
	var g := Moves.feet(clip, int(minf(time + _span * rate, Moves.length(clip)) * Moves.FPS) % int(info.n), flip)
	for s in 2:
		var far: float = (f[s] - g[s] * leg / 0.9).length()
		_hop[s] = clampf(far * 0.3, 0.0, 0.07) if far > 0.05 and _down[s] and absf(f[s].y - g[s].y * leg / 0.9) < 0.12 else 0.0
func _add() -> void:
	hip.y -= sink
	if absf(side) > 0.001:
		hip = hip.rotated(Vector3.UP, side)
		var g := q[PELVIS]
		q[PELVIS] = (Quaternion(Vector3.UP, side) * g).normalized()
		var h := q[PELVIS]
		for i in 3:
			g = (g * q[SPINE1 + i]).normalized()
			var n := (Quaternion(Vector3.UP, side * [0.62, 0.28, 0.0][i]) * g).normalized()
			q[SPINE1 + i] = (h.inverse() * n).normalized()
			h = n
	if lean != Vector2.ZERO or twist != 0.0 or aim != Vector2.ZERO:
		var t := Quaternion(Vector3.UP, (twist + aim.x) / 3.0) * Quaternion(Vector3.RIGHT, (lean.x - aim.y) / 3.0) * Quaternion(Vector3.BACK, -lean.y / 3.0)
		var g := q[PELVIS]
		for i in [SPINE1, SPINE2, SPINE3]:
			var n := (t * g * q[i]).normalized()
			q[i] = (g.inverse() * n).normalized()
			g = n
	if look != Vector2.ZERO:
		var g := q[PELVIS] * q[SPINE1] * q[SPINE2] * q[SPINE3]
		var t := Quaternion(Vector3.UP, look.x * 0.5) * Quaternion(Vector3.RIGHT, -look.y * 0.5)
		for i in [NECK, HEAD]:
			var n := (t * g * q[i]).normalized()
			q[i] = (g.inverse() * n).normalized()
			g = n
# Where every joint is.
func _solve(first := 0) -> void:
	for i in range(first, N):
		var p: int = UP[i]
		if p < 0:
			turn[i] = q[i]
			at[i] = hip - q[i] * ((off[THIGH_L] + off[THIGH_R]) * 0.5)
		else:
			turn[i] = (turn[p] * q[i]).normalized()
			at[i] = at[p] + turn[p] * off[i]
func _stands(s: int, f: float) -> bool:
	if not info.has("on"): return false
	for a: Array in info.on["lr"[1 - s if flip else s]]:
		if f >= a[0] and f <= a[1]: return true
	return false
func _feet(dt: float) -> void:
	fell = []
	var f := fposmod(time * Moves.FPS, float(info.n) - 1.0) if info.loop else minf(time * Moves.FPS, info.n - 1.0)
	var joining := _gone < _span
	var x := _gone / maxf(_span, 0.01)
	var to_world := place
	var drop := 0.0
	var goal := [Vector3.ZERO, Vector3.ZERO]
	var work := [false, false]
	for s in 2:
		var ankle := FOOT_L if s == 0 else FOOT_R
		var p := at[ankle]
		if warp != 1.0:                       # shorter or longer steps, in a run inside a blow too
			var way := Vector3(info.go[0], 0, info.go[1])
			if flip: way.x = -way.x
			if way.length() > 0.01:
				way = way.normalized().rotated(Vector3.UP, side)
				var mid := way.dot(Vector3(at[PELVIS].x, 0, at[PELVIS].z))
				p += way * (way.dot(p) - mid) * (warp - 1.0)
				work[s] = true
		var want = foot.get("lr"[s])
		if want != null:                      # the game puts this foot somewhere
			goal[s] = to_world.affine_inverse() * (want as Vector3)
			work[s] = true
			_pin[s] = null
			_slack[s] = Vector3.ZERO
			_hop[s] = 0.0
			_down[s] = true
			continue
		var on := _stands(s, f)
		if on and not _down[s]: fell.append("lr"[s])
		_down[s] = on
		if joining and _hop[s] > 0.0:
			p.y += _hop[s] * sin(PI * clampf(x * 1.15, 0.0, 1.0))
			work[s] = true
		if firm and on and (not joining or _hop[s] == 0.0 and x > 0.5):
			var w := to_world * p
			if _pin[s] == null: _pin[s] = w - _slack[s]
			var d: Vector3 = _pin[s] - w
			d.y = 0.0
			if d.length() > 0.20 * leg:       # too far: let go and stand anew
				_slack[s] = d
				_pin[s] = null
			else: _slack[s] = d
		else:
			_pin[s] = null
		if _pin[s] == null: _slack[s] *= exp(-14.0 * dt)
		if (_slack[s] as Vector3).length_squared() > 0.000004:
			p += to_world.basis.inverse() * (_slack[s] as Vector3)
			work[s] = true
		if ground.is_valid():
			var w := to_world * p
			var up: float = float(ground.call(w)) - to_world.origin.y
			_floor[s] = lerpf(_floor[s], up, 1.0 - exp(-18.0 * dt))
			if absf(_floor[s]) > 0.003:
				p.y += _floor[s]
				work[s] = true
			drop = minf(drop, _floor[s]) if s == 1 else _floor[s]
		goal[s] = p
	if ground.is_valid() and absf(drop) > 0.002:
		hip.y += drop
		_solve()
	for s in 2: if work[s]: _leg(s, goal[s])
var _floor := [0.0, 0.0]
# Bends one leg so that the ankle comes to a place; the foot stays as it was.
func _leg(s: int, goal: Vector3) -> void:
	var a := THIGH_L if s == 0 else THIGH_R
	_limb(a, a + 1, a + 2, goal, a + 3)
func _limb(a: int, b: int, c: int, goal: Vector3, last: int) -> void:
	var A := at[a]
	var l1 := off[b].length()
	var l2 := off[c].length()
	var way := goal - A
	# The last bit of reach comes gently, or the knee would snap straight.
	var far := (l1 + l2) * 0.9985
	var soft := far * 0.022
	var d := maxf(way.length(), absf(l1 - l2) + 0.02)
	if d > far - soft: d = far - soft * exp(-(d - far + soft) / soft)
	if way.length() < 0.001: return
	way = way.normalized()
	var bend := at[b] - A
	bend -= way * bend.dot(way)
	if bend.length() < 0.002:                 # quite straight: bend the way the joint does
		bend = turn[a] * (Vector3.BACK if a >= THIGH_L else Vector3.FORWARD)
		bend -= way * bend.dot(way)
	bend = bend.normalized()
	var along := (l1 * l1 + d * d - l2 * l2) / (2.0 * d)
	var B := A + way * along + bend * sqrt(maxf(0.0, l1 * l1 - along * along))
	var C := A + way * d
	var keep := turn[c]
	var t1 := (Quaternion((at[b] - A).normalized(), (B - A).normalized()) * turn[a]).normalized()
	var t2 := (Quaternion((at[c] - at[b]).normalized(), (C - B).normalized()) * turn[b]).normalized()
	q[a] = (turn[UP[a]].inverse() * t1).normalized()
	q[b] = (t1.inverse() * t2).normalized()
	q[c] = (t2.inverse() * keep).normalized()
	for i in range(a, last + 1):
		turn[i] = (turn[UP[i]] * q[i]).normalized()
		at[i] = at[UP[i]] + turn[UP[i]] * off[i]
func _hand(s: String, r: Array) -> void:
	var a := ARM_L if s == "l" else ARM_R
	var goal := place.affine_inverse() * (r[0] as Vector3)
	_limb(a, a + 1, a + 2, at[a + 2].lerp(goal, r[1]), a + 2)
	if r.size() > 2 and r[2] != null:
		var t := place.basis.get_rotation_quaternion().inverse() * (r[2] as Quaternion)
		q[a + 2] = (turn[a + 1].inverse() * turn[a + 2].slerp(t, r[1])).normalized()
		turn[a + 2] = turn[a + 1] * q[a + 2]
# Where the ankles are now, in the world: [left, right].
func ankles() -> Array[Vector3]: return [place * at[FOOT_L], place * at[FOOT_R]]
func _tilt() -> float:
	if not info.has("tilt"): return 0.0
	var f := time * Moves.FPS
	var keys: Array = info.tilt
	for i in range(1, keys.size()):
		if f <= keys[i][0]:
			return deg_to_rad(lerpf(keys[i - 1][1], keys[i][1], clampf(inverse_lerp(keys[i - 1][0], keys[i][0], f), 0.0, 1.0)))
	return deg_to_rad(keys[-1][1])
# ---- Places, in the world --------------------------------------------------
func spot(bone: int, ahead := Vector3.ZERO) -> Vector3: return place * (at[bone] + turn[bone] * ahead)
# The line of something held: `low` to `high` metres from the fist, on the side
# of the thumb. A fist's own line is hand(s) with low = high = 0.
func held(s: String, low: float, high: float) -> Array[Vector3]:
	var b := HAND_L if s == "l" else HAND_R
	var grip := Vector3(0.085 if s == "l" else -0.085, -0.022, 0.0)
	var way := Vector3(sin(tilt) * (1.0 if s == "l" else -1.0), 0, cos(tilt))
	return [spot(b, grip + way * low), spot(b, grip + way * high)]
