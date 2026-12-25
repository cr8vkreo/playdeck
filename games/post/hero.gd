extends Node3D
# Knox in the room. `feet` is where he stands; the figure (knox.gd) shows it. Everything he does answers in the frame you press it.
# He looks along +z turned by yaw. Where his hands and feet hold on to something, that place is told to the figure, and it stays there.
signal told(what: String, more: Variant)
const Knox := preload("res://knox.gd")
const Room := preload("res://room.gd")
const R := 0.27
const TALL := 1.42
const LOW := 0.80                    # rolled up
const STEP := 0.30
const RUN := 5.2
const UP := 22.0                     # gravity on the way up while the button is held
const CUT := 52.0                    # when it is let go
const DOWN := 31.0
const HOP := 8.4                     # 1.6 high
const HOP2 := 10.0                   # the second in a row: 2.3
const HOP3 := 12.0                   # the third: 3.3
const LONG := Vector2(9.2, 7.4)
const EARLY := 0.14                  # a press this much too early still counts
const LATE := 0.11                   # and this much past the edge
const HANG := 1.16                   # feet under the edge he hangs on
const OFF := 0.05                    # and how far he keeps from the wall there
const RAM := 9.6
const HEARTS := 4
const LOWS := [0.114, 0.084, -0.009, -0.085, -0.129, -0.141, -0.120, -0.101, -0.099, -0.073, -0.023, 0.018, 0.063, 0.107, 0.138, 0.060, -0.044, -0.115, -0.145, -0.143, -0.105, -0.031, 0.009, 0.080]      # how low the ball he makes of himself reaches, by its angle
var game: Node
var room: Node3D
var fig: Node3D
var feet := Vector3.ZERO
var v := Vector3.ZERO
var yaw := 0.0
var state := "stand"                 # stand, air, roll, slam, kneel, hang, climb, cloth, pole, grind, ram, hurt, out, got, dance
var t := 0.0
var under: Room.Shape = null         # what he stands on or hangs from
var wish := {}
var early := 9.0
var late := 9.0
var row := 0                         # jumps in a row
var row_t := 9.0
var rose := false                    # the button is still down since the jump
var flung := false                   # thrown up by something: letting go of the button changes nothing
var how := 1                         # what kind of jump this is
var wall_t := 9.0
var shoved := 0.0                  # how far things pushed him out of themselves in this step
var wall_n := Vector3.ZERO
var on_wall := false
var ledge := {}                      # {s, at (in the shape), n (in the shape), y (over its top's zero)}
var side_t := 0.0                    # going sideways along it
var climb_from := 0.0
var no_hold := 0.0
var cloth := {}
var cloth_at := Vector2.ZERO         # along it, up it
var pole := {}
var pole_a := 0.0
var wire := 0.0
var wire_v := 0.0
var sway := 0.0
var sway_v := 0.0
var dashed := false
var way_ := Vector3.FORWARD          # of a roll or a ram
var roll_v := 0.0
var sq := 0.0                        # stretch and squash, a spring
var sq_v := 0.0
var spin_ := 0.0
var land_t := 9.0
var land_hard := 0.0
var idle_t := 0.0
var skid_t := 0.0
var top_y := 0.0
var clock := 0.0
var hearts := HEARTS
var safe := 0.0                      # nothing hurts him for so long
var dust := 0.0
var slip := 0.0                      # what the figure is still behind after a step up
var lean := 0.0
var near_: Array = []
var good := Vector3.ZERO
var stuck := 0.0
var push := 0.0                      # he leans on a wall for so long
var grips: Array = []                # hands and feet on cloth: {p, from, to, u}
var grip_s := 0.0
var beat := 0.0
func build() -> void:
	fig = Knox.new()
	add_child(fig)
	fig.build()
func high() -> float: return LOW if state == "roll" else TALL
func ahead() -> Vector3: return Vector3(sin(yaw), 0, cos(yaw))
func right() -> Vector3: return Vector3(-cos(yaw), 0, sin(yaw))
func way() -> Vector3: return wish.get("way", Vector3.ZERO)
func held(k: String) -> bool: return wish.get("held", {}).get(k, false)
func can_be_hurt() -> bool: return safe <= 0.0 and not state in ["hurt", "out", "got", "dance", "climb"]
func put_(p: Vector3, y: float) -> void:
	feet = p
	yaw = y
	v = Vector3.ZERO
	under = null
	ledge = {}
	cloth = {}
	pole = {}
	row = 0
	how = 1
	spin_ = 0.0
	sq = 0.0
	sq_v = 0.0
	slip = 0.0
	lean = 0.0
	idle_t = 0.0
	stuck = 0.0
	flung = false
	on_wall = false
	land_t = 9.0
	early = 9.0
	good = p
	to("stand")
	fig.calm_()
	_show(0.0)
func to(s: String) -> void:
	if s != state and state in ["hang", "climb", "cloth", "pole", "grind", "kneel"]: _let_go()
	state = s
	t = 0.0
func _let_go() -> void:
	fig.hold = [{}, {}]
	fig.plant = [{}, {}]
# ---- one step
func tick(dt: float) -> void:
	clock += dt
	t += dt
	early += dt
	late += dt
	row_t += dt
	wall_t += dt
	shoved = 0.0
	land_t += dt
	idle_t += dt
	no_hold = maxf(0.0, no_hold - dt)
	safe = maxf(0.0, safe - dt)
	if wish.get("jump", false): early = 0.0
	near_ = room.near(feet)
	fig.solid = near_
	on_wall = false
	match state:
		"stand": _stand(dt)
		"air": _air(dt)
		"roll": _roll(dt)
		"slam": _slam(dt)
		"kneel": _kneel(dt)
		"hang": _hang(dt)
		"climb": _climb(dt)
		"cloth": _cloth(dt)
		"pole": _pole(dt)
		"grind": _grind(dt)
		"ram": _ram(dt)
		"hurt", "out", "got", "dance": _still(dt)
	_unstick(dt)
	_show(dt)
func face(d: Vector3, dt: float, quick := 16.0) -> void: if d.length() > 0.05: yaw = lerp_angle(yaw, atan2(d.x, d.z), minf(1.0, dt * quick))
# Should he ever be inside of something, he is put back to where he last stood well.
func _unstick(dt: float) -> void:
	if state in ["hang", "climb", "cloth", "pole", "grind"]:
		stuck = 0.0
		return
	if room.free_at(feet + Vector3(0, STEP + 0.02, 0), R - 0.09, high() - STEP - 0.12, near_):
		stuck = 0.0
		if state == "stand" and t > 0.2 and under == null or under != null and state == "stand" and under.move == Vector3.ZERO and t > 0.2: good = feet
		return
	stuck += dt
	if stuck > 0.6:
		stuck = 0.0
		feet = good + Vector3(0, 0.05, 0)
		v = Vector3.ZERO
		to("air")
# Through the room in small steps, so that nothing is ever jumped over.
func _go(dt: float, step_up: float) -> void:
	var n := clampi(ceili(v.length() * dt / 0.10), 1, 8)
	for i in n:
		var d := dt / n
		var hits: Array = []
		feet = _free(feet + Vector3(v.x, 0, v.z) * d, step_up, hits)
		for h: Array in hits:
			var into := v.dot(h[0])
			if into < 0.0:
				var s: Room.Shape = h[1]
				if s == null or not s.tag in ["pin", "bowl", "train", "ball", "sacks"]:
					wall_t = 0.0
					wall_n = h[0]
					fig.wall = feet - wall_n * R
				v -= (h[0] as Vector3) * into
		var was := feet.y
		feet.y += v.y * d
		if v.y > 0.0:
			var roof: float = room.roof_at(feet, R * 0.85, was + high() - 0.06, near_)
			if feet.y + high() > roof:
				feet.y = maxf(roof - high(), was - 0.2)
				if v.y > 3.0: told.emit("bonk", v.y)
				v.y = 0.0
				flung = false
		else:
			var f: Array = room.floor_at(feet, R * 0.86, was + step_up + 0.001, near_)
			if feet.y <= f[0]:
				if f[1] != null and (f[1] as Room.Shape).normal(feet.x, feet.z).y < 0.60:     # too steep to stand on: off it
					var down: Vector3 = (f[1] as Room.Shape).normal(feet.x, feet.z) * Vector3(1, 0, 1)
					feet.y = f[0]
					v += down.normalized() * 9.0 * d * 4.0
					continue
				feet.y = f[0]
				_land(-v.y, f[1])
				return
func _free(p: Vector3, step_up: float, hits: Array) -> Vector3:
	if v.y > 0.0 and t < 0.15: step_up = maxf(step_up, 0.12)     # just off something that rises with him
	var asked := p
	p = room.out_of(p, R, high(), step_up, near_, hits)
	shoved += Vector2(p.x - asked.x, p.z - asked.z).length()
	if shoved > 0.36 and room.free_at(feet + Vector3(0, step_up, 0), R - 0.09, high() - step_up - 0.06, near_): p = Vector3(feet.x, p.y, feet.z)      # wedged in: not through it to the other side
	# a gap too narrow for him: he does not get in
	var up_ := Vector3(0, step_up, 0)
	if hits.size() > 1 and not room.free_at(p + up_, R - 0.03, high() - step_up - 0.06, near_) and room.free_at(feet + up_, R - 0.03, high() - step_up - 0.06, near_): p = Vector3(feet.x, p.y, feet.z)
	for h: Array in hits:
		var s: Room.Shape = h[1]
		if s != null and s.tag == "train" and s.move.dot(h[0]) > s.move.length() * 0.6 and s.move.length() > 0.001 and state in ["stand", "roll", "ram", "air", "kneel"]: _tossed.call_deferred(s.move)
	return p
func _tossed(m: Vector3) -> void:                              # the train does not brake for him
	if not state in ["stand", "roll", "ram", "air", "kneel"] or v.y > 4.0: return
	v = m.normalized() * 6.0 + Vector3(0, 8.0, 0)
	flung = true
	how = 2
	under = null
	row = 0
	to("air")
	told.emit("toot", feet)
func _land(hard: float, on: Room.Shape) -> void:
	under = on
	v.y = 0.0
	var tag: String = on.tag if on != null else "floor"
	if tag == "bass" and (hard > 3.0 or state == "slam"):         # the speaker throws him, a slam gives all it has
		_fling(22.6 if state == "slam" else 11.5)
		told.emit("bass", state == "slam")
		return
	if tag == "sacks" and (hard > 3.0 or state == "slam"):        # so do pillows
		_fling(15.0 if state == "slam" else clampf(hard * 0.80 + (3.4 if early < EARLY + 0.08 or held("jump") else 0.0), 5.0, 12.8))
		told.emit("bounce", v.y)
		return
	if state == "slam":
		sq = -0.34
		told.emit("slam", on)
		land_t = 0.0
		flung = false
		to("kneel")
		var f := Basis(Vector3.UP, yaw) * Vector3(-0.17, 0, 0.42)
		fig.hold[1] = {p = feet + f + Vector3(0, 0.07, 0), f = Vector3.DOWN, t = Basis(Vector3.UP, yaw) * Vector3(1, 0, 0.3)}
		return
	if hard > 1.0:
		sq = -clampf(hard * 0.018, 0.04, 0.24)
		told.emit("land", [hard, tag])
	land_t = 0.0
	land_hard = clampf(hard / 15.0, 0.0, 1.0)
	row_t = 0.0
	flung = false
	dashed = false
	spin_ = 0.0
	if state != "roll": to("stand")
func _fling(much: float) -> void:
	v.y = much
	rose = true
	flung = true
	early = 9.0
	sq = -0.26
	row = 0
	how = 3
	spin_ = 0.0
	dashed = false
	under = null
	to("air")
	top_y = feet.y
func _ride(dt: float) -> void:                                  # what he stands on takes him along
	if under == null: return
	var go := under.move
	if under.spin != 0.0:
		var a := feet - Vector3(under.x, feet.y, under.z)
		go += Basis(Vector3.UP, under.spin) * a - a
		yaw += under.spin
	if go == Vector3.ZERO: return
	feet = _free(feet + go * Vector3(1, 0, 1), STEP, [])
	feet.y += go.y
# ---- on his feet
func _stand(dt: float) -> void:
	_ride(dt)
	var w := way()
	var flat := Vector3(v.x, 0, v.z)
	var goal := w * RUN
	if under != null and under.hi0 != under.hi1:                   # uphill takes strength, downhill gives some
		var n := under.normal(feet.x, feet.z)
		goal *= clampf(1.0 + n.dot(w) * 0.55, 0.65, 1.35)
	var sharp := 44.0 if flat.dot(goal) < 0.0 else 34.0 if goal.length() > 0.1 else 30.0
	if flat.length() > RUN + 0.5 and goal.length() > 0.1 and flat.dot(goal) > 0.0: sharp = 12.0       # speed he brought along lasts a moment
	if skid_t > 0.0: sharp *= 0.62
	if flat.length() > 3.8 and goal.length() > 1.0 and flat.normalized().dot(goal.normalized()) < -0.4 and skid_t <= 0.0:
		skid_t = 0.22
		told.emit("skid", flat)
	skid_t = maxf(0.0, skid_t - dt)
	flat = flat.move_toward(goal, sharp * dt)
	v = Vector3(flat.x, 0, flat.z)
	if skid_t <= 0.0: face(w, dt, 18.0)
	var f: Array = room.floor_at(feet, R * 0.86, feet.y + STEP, near_)
	if feet.y - f[0] > 0.14 + flat.length() * dt:
		_off()
		return _air(dt)
	feet.y = f[0]
	under = f[1]
	v.y = -0.01
	var hits: Array = []
	feet = _free(feet + flat * dt, STEP, hits)
	for h: Array in hits:
		var into: float = v.dot(h[0])
		if into < 0.0:
			v -= (h[0] as Vector3) * into
			if h[1] != null and (h[1] as Room.Shape).tag == "bowl" and w.length() > 0.3: room.ball.v = -(h[0] as Vector3) * 1.6
	f = room.floor_at(feet, R * 0.86, feet.y + STEP, near_)
	if absf(f[0] - feet.y) <= STEP and f[0] > feet.y - 0.14 - flat.length() * dt:
		if f[0] - feet.y > 0.10: slip = feet.y - f[0] + slip
		feet.y = f[0]
		under = f[1]
		if under != null and under.normal(feet.x, feet.z).y < 0.60:
			var down := under.normal(feet.x, feet.z) * Vector3(1, 0, 1)
			v = down.normalized() * 3.0
			_off()
			return
	if w.length() > 0.1 or flat.length() > 0.3: idle_t = 0.0
	var firm := hits.any(func (h: Array) -> bool: return h[0].dot(w) < -0.75 and (h[1] == null or h[1].hi > feet.y + 1.0 and not h[1].tag in ["pin", "ball", "sacks"]))
	push = push + dt if firm and w.length() > 0.5 else 0.0
	if firm: for h: Array in hits: if h[0].dot(w) < -0.75: wall_n = h[0]
	if t > 0.05 and w.length() > 0.5 and _on_cloth(hits): return
	_acts()
func _off() -> void:                                             # there is nothing under him any more
	late = 0.0
	top_y = feet.y
	v.y = 0.0
	if under != null and under.move != Vector3.ZERO: v += under.move * Vector3(60, 0, 60) * 0.8
	under = null
	how = 6
	flung = false
	spin_ = 0.0
	to("air")
func _acts() -> void:
	if early < EARLY: return jump()
	if wish.get("roll", false): return roll()
	if wish.get("hand", false): return ram()
func jump() -> void:
	early = 9.0
	late = 9.0
	var flat := Vector3(v.x, 0, v.z)
	row = row + 1 if row_t < 0.22 and flat.length() > 2.0 and row < 3 else 1
	v.y = [HOP, HOP2, HOP3][row - 1]
	how = row
	if under != null and under.move != Vector3.ZERO: v += under.move * 60.0 * Vector3(1, 0.4, 1)
	rose = true
	flung = false
	dashed = false
	under = null
	sq = 0.15
	spin_ = 0.0
	top_y = feet.y
	to("air")
	told.emit("jump", row)
func roll() -> void:
	way_ = way().normalized() if way().length() > 0.2 else ahead()
	yaw = atan2(way_.x, way_.z)
	roll_v = maxf(7.8, Vector2(v.x, v.z).length())
	spin_ = 0.0
	to("roll")
	told.emit("roll", null)
func _roll(dt: float) -> void:
	_ride(dt)
	var w := way()
	if w.length() > 0.3 and way_.dot(w.normalized()) > -0.9: way_ = way_.slerp(w.normalized(), minf(1.0, dt * 2.8)).normalized()
	face(way_, dt)
	var hill := 0.0
	if under != null and under.hi0 != under.hi1: hill = under.normal(feet.x, feet.z).dot(way_)
	if hill > 0.2: roll_v = minf(12.0, roll_v + hill * 16.0 * dt)
	else: roll_v = maxf(5.2, roll_v - (5.0 + maxf(0.0, -hill) * 14.0) * dt)
	v = Vector3(way_.x * roll_v, -0.5, way_.z * roll_v)
	spin_ += dt * roll_v / 0.42 * 0.70
	var tight: bool = room.roof_at(feet, R, feet.y + 0.3, near_) < feet.y + TALL + 0.05         # under something: he stays a ball
	if early < EARLY and t > 0.05 and not tight:                  # out of the roll: long and low, horns first
		early = 9.0
		var fast := maxf(LONG.x, roll_v + 1.0)
		v = way_ * fast + Vector3(0, LONG.y, 0)
		rose = true
		row = 0
		how = 4
		top_y = feet.y
		sq = 0.14
		spin_ = 0.0
		under = null
		dashed = false
		to("air")
		told.emit("jump", 4)
		return
	if wish.get("hand", false) and not tight: return ram()
	var hits: Array = []
	feet = _free(feet + v * Vector3(1, 0, 1) * dt, STEP, hits)
	if state != "roll": return
	for h: Array in hits:
		if way_.dot(h[0]) < -0.75:
			if h[1] != null and (h[1] as Room.Shape).tag == "bowl": room.bowl(way_, 7.0)
			else: told.emit("bonk", 5.0)
			if tight:                                                 # no room to be thrown off his feet: the ball rolls back
				way_ = (way_ - (h[0] as Vector3) * way_.dot(h[0]) * 2.0) * Vector3(1, 0, 1)
				way_ = way_.normalized()
				roll_v = 5.2
				return
			_back(h[0], 2.4, 3.6)
			return
	var f: Array = room.floor_at(feet, R * 0.86, feet.y + STEP, near_)
	if feet.y - f[0] > 0.16 + roll_v * dt:
		_off()
		return
	feet.y = f[0]
	under = f[1]
	if (t > 0.50 and hill < 0.2 or t > 0.5 and wish.get("roll", false)) and room.roof_at(feet, R, feet.y + 0.3, near_) > feet.y + TALL:
		spin_ = 0.0
		to("stand")
		row_t = 0.0
func _back(n: Vector3, fast: float, up_: float) -> void:         # bounces off
	v = n * fast + Vector3(0, up_, 0)
	rose = false
	flung = true
	how = 6
	spin_ = 0.0
	under = null
	top_y = feet.y
	to("air")
# ---- his horns
func ram() -> void:
	if state == "air" and dashed: return
	way_ = way().normalized() if way().length() > 0.2 else ahead()
	yaw = atan2(way_.x, way_.z)
	dashed = state == "air"
	flung = false
	spin_ = 0.0
	sq = 0.08
	to("ram")
	told.emit("ram", dashed)
func _ram(dt: float) -> void:
	if not dashed: _ride(dt)
	var w := way()
	if w.length() > 0.3 and way_.dot(w.normalized()) > -0.5: way_ = way_.slerp(w.normalized(), minf(1.0, dt * 1.6)).normalized()
	face(way_, dt)
	var fast := RAM * smoothstep(-0.05, 0.07, t)
	v = Vector3(way_.x * fast, minf(0.0, v.y) if dashed else -0.01, way_.z * fast)
	dust += dt
	if dust > 0.045 and not dashed:
		dust = 0.0
		told.emit("dust", feet - way_ * 0.2)
	if early < EARLY and not dashed:
		early = 9.0
		v = way_ * 7.4
		row = 1
		v.y = HOP
		how = 1
		rose = true
		under = null
		sq = 0.14
		top_y = feet.y
		to("air")
		told.emit("jump", 1)
		return
	var hits: Array = []
	var n := clampi(ceili(fast * dt / 0.10), 1, 4)
	for i in n:
		feet = _free(feet + way_ * fast * dt / n, 0.12 if dashed else STEP, hits)
		if state != "ram": return
		for h: Array in hits:
			if way_.dot(h[0]) > -0.70: continue
			wall_t = 0.0
			wall_n = h[0]
			fig.wall = feet - wall_n * R
			var s: Room.Shape = h[1]
			if s != null and s.tag == "bowl":
				room.bowl(way_, 12.5)
				told.emit("butt", [feet, true])
				_back(h[0], 1.6, 3.0)
				return
			if s != null and s.tag == "pin":
				room.ram_pin(s, way_)
				continue
			told.emit("butt", [feet, false])
			_back(h[0], 3.2, 4.4)
			return
	var soon: Array = []                                              # what his horns get to before he does
	var there: Vector3 = room.out_of(feet + way_ * 0.28, R, high(), STEP, near_, soon)
	for h: Array in soon:
		if way_.dot(h[0]) < -0.70:
			wall_t = 0.0
			wall_n = h[0]
			fig.wall = there - wall_n * R
	if dashed:
		var g: Array = room.floor_at(feet, R * 0.86, feet.y + 0.12, near_)
		feet.y += v.y * dt * 0.25
		if feet.y <= g[0]:                                            # the floor came up to him
			feet.y = g[0]
			under = g[1]
			v.y = 0.0
			dashed = false
	else:
		var f: Array = room.floor_at(feet, R * 0.86, feet.y + STEP, near_)
		if feet.y - f[0] > 0.16 + fast * dt: dashed = true
		else:
			feet.y = f[0]
			under = f[1]
	if t > (0.30 if dashed else 0.40):
		if dashed:
			v = way_ * 6.0
			how = 6
			rose = false
			under = null
			to("air")
			dashed = true
		else:
			v = way_ * 6.4
			to("stand")
# ---- off the ground
func _air(dt: float) -> void:
	var w := way()
	var flat := Vector3(v.x, 0, v.z)
	var fast := maxf(RUN, flat.length())
	if w.length() > 0.05: flat = (flat + w * (23.0 if how != 4 else 14.0) * dt).limit_length(maxf(RUN, fast - (3.0 if how != 4 else 1.0) * dt))
	else: flat = flat.move_toward(Vector3.ZERO, 4.0 * dt)
	v.x = flat.x
	v.z = flat.z
	if how != 4: face(w, dt, 9.0)
	if not held("jump"): rose = false
	v.y -= (UP if rose or flung and v.y > 0.0 else CUT if v.y > 2.5 and t < 0.6 and row > 0 else UP if v.y > 0.0 else DOWN) * dt
	if v.y < 0.0: flung = false
	v.y = maxf(v.y, -17.0)
	on_wall = wall_t < 0.05 and w.dot(-wall_n) > 0.3 and v.y < 0.0 and room.floor_at(feet, R, feet.y, near_)[0] < feet.y - 0.35
	if on_wall:
		v.y = maxf(v.y, -2.6)
		yaw = lerp_angle(yaw, atan2(-wall_n.x, -wall_n.z), minf(1.0, dt * 22.0))
		dust += dt
		if dust > 0.07:
			dust = 0.0
			told.emit("scrape", feet - wall_n * R + Vector3(0, 0.2, 0))
	if how == 3: spin_ = minf(TAU, spin_ + dt * TAU / 0.55) if v.y < 14.0 or spin_ > 0.0 else 0.0
	if early < EARLY and late < LATE: return jump()
	if early < EARLY and wall_t < 0.16 and feet.y > 0.25 and room.floor_at(feet, R, feet.y, near_)[0] < feet.y - 0.3:     # off the wall
		early = 9.0
		v = wall_n * 5.6 + Vector3(0, 8.8, 0)
		yaw = atan2(wall_n.x, wall_n.z)
		wall_t = 9.0
		rose = true
		flung = false
		row = 1
		how = 5
		spin_ = 0.0
		no_hold = 0.10
		sq = 0.14
		top_y = feet.y
		dashed = false
		on_wall = false
		told.emit("kick", feet - wall_n * R + Vector3(0, 0.3, 0))
		t = 0.0
		return
	if wish.get("roll", false) and t > 0.05:
		v = Vector3.ZERO
		spin_ = 0.0
		flung = false
		to("slam")
		told.emit("wind", null)
		return
	if wish.get("hand", false) and not dashed: return ram()
	if no_hold <= 0.0 and (_catch() or _on_pole() or _on_wire() or _on_cloth([])): return
	_go(dt, 0.12 if v.y <= 0.0 else 0.0)
func _slam(dt: float) -> void:
	if t < 0.20:
		v = Vector3.ZERO
		spin_ = minf(TAU, spin_ + dt * TAU / 0.20)
		if room.roof_at(feet, R, feet.y + 0.8, near_) > feet.y + TALL + 0.1: feet.y += 0.6 * dt
		return
	spin_ = 0.0
	v.y = -17.0
	_go(dt, 0.0)
func _kneel(dt: float) -> void:
	_ride(dt)
	v = Vector3.ZERO
	if early < EARLY and t > 0.05:
		row = 1                                                       # straight up again, higher
		row_t = 0.0
		v = Vector3(0, 0, 0)
		early = 9.0
		to("stand")
		jump()
		v.y = HOP3
		how = 3
		return
	if t > 0.30 or t > 0.16 and way().length() > 0.4: to("stand")
# ---- edges
# The edge of something in front of him: {s, at, n, y, e}, or nothing. from, to: how high over his feet it may lie.
func _edge_near(d: Vector3, from: float, to_: float, reach_: float) -> Dictionary:
	for s: Room.Shape in near_:
		if s.kind > Room.Shape.DRUM or s.tag in ["pin", "bowl", "curtain", "pole"] or minf(s.hx, s.hz) < 0.10: continue
		if s.hi < feet.y + from or s.hi0 != s.hi1 and absf(s.hi1 - s.hi0) / s.hx > 0.5 or absf(feet.x - s.x) > s.far + reach_ or absf(feet.z - s.z) > s.far + reach_: continue
		var q := s.loc(feet.x, feet.z)
		var at := Vector2.ZERO
		var n := Vector2.ZERO
		if s.kind == Room.Shape.DRUM:
			if q.length() < s.hx or q.length() > s.hx + reach_: continue
			n = q.normalized()
			at = n * s.hx
		else:
			var a := absf(q.x) - s.hx
			var b := absf(q.y) - s.hz
			if a > b:
				if a < 0.0 or a > reach_ or b > 0.20: continue
				n = Vector2(signf(q.x), 0)
				at = Vector2(s.hx * n.x, clampf(q.y, -maxf(0.0, s.hz - 0.24), maxf(0.0, s.hz - 0.24)))
			else:
				if b < 0.0 or b > reach_ or a > 0.20: continue
				n = Vector2(0, signf(q.y))
				at = Vector2(clampf(q.x, -maxf(0.0, s.hx - 0.24), maxf(0.0, s.hx - 0.24)), s.hz * n.y)
		var nw := s.world(n)
		if d.normalized().dot(-nw) < 0.45: continue
		var e := s.world(at) + Vector3(s.x, 0, s.z)
		e.y = s.top_at(e.x - nw.x * 0.05, e.z - nw.z * 0.05)
		if e.y < feet.y + from or e.y > feet.y + to_: continue
		if not _room_on(e, nw): continue
		return {s = s, at = at, n = n, e = e, nw = nw}
	return {}
func _room_on(e: Vector3, n: Vector3) -> bool: return room.free_at(e - n * (R + 0.06) + Vector3(0, 0.06, 0), R * 0.85, TALL - 0.08, room.near(e))
func _catch() -> bool:
	if v.y > 2.4: return false
	var w := way() if way().length() > 0.3 else ahead()
	var l := _edge_near(w, 0.34, HANG + 0.22, R + 0.18)
	if l.is_empty(): return false
	var h: float = l.e.y - feet.y
	var low: bool = l.e.y - HANG < float(room.floor_at(feet, R * 0.8, feet.y + 0.1, near_)[0]) + 0.05      # no room to hang there: straight over it
	if (h < 0.80 or low) and way().length() < 0.3: return false
	if h >= 0.80 and not low and not room.free_at(l.e + l.nw * (R + OFF) - Vector3(0, HANG - 0.02, 0), R - 0.04, TALL - 0.4, near_.filter(func (o: Room.Shape) -> bool: return o != l.s)):
		if way().length() < 0.3: return false
	ledge = l
	under = l.s
	v = Vector3.ZERO
	row = 0
	spin_ = 0.0
	flung = false
	dashed = false
	how = 6
	side_t = 0.0
	sway = 0.0
	sway_v = -2.0
	yaw = atan2(-l.nw.x, -l.nw.z)
	grips = []
	told.emit("catch", l.e)
	if h < 0.80 or low:                                               # nearly on it already: hands down and over
		_up(1.0 - h / HANG)
	else:
		to("hang")
		sq = 0.05
		_hands(0.0)
	return true
func _edge() -> Array:                                            # [where, which way out] now
	var s: Room.Shape = ledge.s
	var n := s.world(ledge.n)
	var e := s.world(ledge.at) + Vector3(s.x, 0, s.z)
	e.y = s.top_at(e.x - n.x * 0.05, e.z - n.z * 0.05)
	return [e, n]
func _hands(side: float) -> void:                                 # each palm on the edge; going along it they take turns
	var l := _edge()
	var n: Vector3 = l[1]
	var x := right()
	if grips.is_empty(): for i in 2: grips.append({o = (1.0 - i * 2.0) * 0.20, u = 1.0, a = 0.0, b = 0.0})
	for i in 2:
		var g: Dictionary = grips[i]
		var home := (1.0 - i * 2.0) * 0.20
		if g.u >= 1.0:
			g.o -= side                                                 # stays where it holds while he goes on
			var other: Dictionary = grips[1 - i]
			if absf(g.o - home) > 0.13 and other.u >= 1.0 and absf(g.o - home) >= absf(float(other.o) - (1.0 - (1 - i) * 2.0) * 0.20) - 0.01:
				g.u = 0.0
				g.a = g.o
				g.b = home + signf(home - g.o) * 0.12
				told.emit("grip", l[0])
		else:
			g.u = minf(1.0, float(g.u) + get_step() / 0.13)
			g.a -= side
			g.b -= side
			g.o = lerpf(g.a, g.b, smoothstep(0.0, 1.0, g.u))
		var up_ := sin(PI * float(g.u)) * 0.06 if g.u < 1.0 else 0.0
		var p: Vector3 = l[0] - x * float(g.o) - n * 0.07 + Vector3(0, up_, 0)
		fig.hold[i] = {p = p, f = -n + Vector3(0, -0.10, 0), t = x * (1.0 - i * 2.0)}
var step_ := 1.0 / 60.0
func get_step() -> float: return step_
func _hang(dt: float) -> void:
	step_ = dt
	var s: Room.Shape = ledge.s
	if s.spin != 0.0: yaw += s.spin
	var l := _edge()
	var n: Vector3 = l[1]
	yaw = lerp_angle(yaw, atan2(-n.x, -n.z), minf(1.0, dt * 20.0))
	var w := way()
	var side := 0.0
	if t > 0.12 and s.kind == Room.Shape.BOX:                         # along the edge, hand over hand
		var along := w.dot(right())
		if absf(along) > 0.35:
			var tang := Vector2(ledge.n.y, -ledge.n.x) if false else Vector2(-ledge.n.y, ledge.n.x)
			var go := s.world(tang).dot(right())
			var much := along * 1.45 * dt
			var most := (s.hz if ledge.n.x != 0.0 else s.hx) - 0.24
			var was: Vector2 = ledge.at
			var next: Vector2 = was + tang * much * go
			if absf(next.dot(tang)) <= maxf(most, absf(was.dot(tang))):
				ledge.at = next
				var e2 := _edge()
				if _room_on(e2[0], n) and room.free_at(e2[0] + n * (R + OFF) - Vector3(0, HANG - 0.02, 0), R - 0.06, TALL - 0.4, near_.filter(func (o: Room.Shape) -> bool: return o != s)): side = much
				else: ledge.at = was
		side_t = lerpf(side_t, along if side != 0.0 else 0.0, minf(1.0, dt * 10.0))
	l = _edge()
	var goal: Vector3 = l[0] + n * (R + OFF) - Vector3(0, HANG, 0)
	feet = feet.lerp(goal, minf(1.0, dt * 24.0)) if t < 0.22 else goal
	_hands(-side)
	sway_v += (-90.0 * sway - 7.0 * sway_v) * dt
	sway += sway_v * dt
	if t < 0.08: return
	if early < EARLY:
		early = 9.0
		if w.dot(n) > 0.5:                                          # away from it
			v = n * 5.2 + Vector3(0, 8.4, 0)
			yaw = atan2(n.x, n.z)
			rose = true
			no_hold = 0.25
			under = null
			how = 5
			row = 1
			to("air")
			top_y = feet.y
			told.emit("kick", l[0])
		elif _room_on(l[0], n): _up(0.0)
		return
	if w.length() > 0.5 and w.normalized().dot(-n) > 0.7 and t > 0.26 and _room_on(l[0], n): return _up(0.0)
	if wish.get("roll", false) or w.dot(n) > 0.75 and t > 0.45:
		no_hold = 0.35
		v = n * 0.8
		under = null
		rose = false
		how = 6
		to("air")
		top_y = feet.y
func _up(from: float) -> void:
	# how far on he is already, out of how high he is already
	climb_from = 0.0
	if from > 0.0:
		var lo := 0.0
		var hi := 1.0
		for i in 12:
			var m := (lo + hi) * 0.5
			if m * m * (3.0 - 2.0 * m) < from: lo = m
			else: hi = m
		climb_from = lo * 0.78
	to("climb")
	if grips.is_empty(): _hands(0.0)
	told.emit("climb", feet)
const CLIMB := 0.50
func climb_u() -> float: return clampf(climb_from + t / CLIMB, 0.0, 1.0)
func _climb(dt: float) -> void:                                   # up along the wall first, then over; the hands stay where they are
	step_ = dt
	var s: Room.Shape = ledge.s
	if s.spin != 0.0: yaw += s.spin
	var u := climb_u()
	var l := _edge()
	var n: Vector3 = l[1]
	yaw = lerp_angle(yaw, atan2(-n.x, -n.z), minf(1.0, dt * 26.0))
	var up_ := smoothstep(0.0, 0.78, u)
	var over := smoothstep(0.55, 0.95, u)
	var goal: Vector3 = l[0] + n * lerpf(R + OFF, -(R + 0.06), over) - Vector3(0, HANG * (1.0 - up_), 0)
	feet = feet.lerp(goal, minf(1.0, dt * 26.0)) if t < 0.12 else goal
	if u < 0.80: _hands(0.0)
	else: fig.hold = [{}, {}]
	if u >= 1.0:
		under = s
		v = way() * 3.0
		row = 0
		land_t = 9.0
		to("stand")
	elif u > 0.72 and early < EARLY:
		under = s
		feet = l[0] - n * (R + 0.06)
		v = way() * 3.0
		row = 0
		to("stand")
		jump()
# ---- cloth: hand over hand, every hand and foot holds where it holds
func _on_cloth(hits: Array) -> bool:
	if hits.is_empty() and state == "stand" or no_hold > 0.0: return false
	var w := way()
	for c: Dictionary in room.climbs:
		var n: Vector3 = c.n
		if w.dot(-n) < 0.45: continue
		var a := Vector3(c.a.x, 0, c.a.y)
		var b := Vector3(c.b.x, 0, c.b.y)
		var d := (feet - a) * Vector3(1, 0, 1)
		var l := (b - a).length()
		var x := d.dot((b - a) / l)
		if x < 0.1 or x > l - 0.1 or absf(d.dot(n) - R) > 0.16 or feet.y + 1.0 < c.y0 or feet.y > c.y1 - 0.9: continue
		cloth = c
		cloth_at = Vector2(clampf(x, 0.3, l - 0.3), maxf(feet.y, float(c.y0) - 0.35))
		v = Vector3.ZERO
		yaw = atan2(-n.x, -n.z)
		row = 0
		how = 6
		spin_ = 0.0
		flung = false
		dashed = false
		under = null
		grips = []
		grip_s = 0.0
		to("cloth")
		_limbs(Vector2.ZERO, 0.0)
		told.emit("cloth", feet)
		return true
	return false
func _cloth_p(o: Vector2) -> Vector3:
	var a := Vector3(cloth.a.x, 0, cloth.a.y)
	var x := (Vector3(cloth.b.x, 0, cloth.b.y) - a).normalized()
	return a + x * (cloth_at.x + o.x) + Vector3(0, cloth_at.y + o.y, 0)
# How far the cloth really stands out there: the folds of the quilt, the pleats of the curtain.
func _fold(p: Vector3) -> float:
	if (cloth.n as Vector3).x > 0.5: return -7.41 + 0.20 * sin(p.z * 2.6 + 0.6 * sin(p.y * 0.7)) * (0.35 + clampf((6.6 - p.y) / 5.0, 0.0, 1.0)) - p.x
	var j := (23.35 - p.y) / 22.85 * 12.0
	var u := (p.x - 7.0 - 0.10 * sin(j * 0.7 + 1.7) * j / 12.0) / 3.9
	return -15.28 + 0.20 * sin(u * TAU * 5.0 + 1.7 + 0.5 * sin(j * 0.5)) * (0.6 + 0.4 * j / 12.0) - p.z
# The hand goes where a fold comes towards him, not to the bottom of it.
func _crest(o: Vector2) -> Vector2:
	var best := o
	var most := -9.0
	for i in 9:
		var q := o + Vector2((i - 4) * 0.03, 0)
		var much := _fold(_cloth_p(q - cloth_at)) * (cloth.n as Vector3).dot(Vector3(absf(cloth.n.x), 0, absf(cloth.n.z))) - absf(i - 4) * 0.012
		if much > most:
			most = much
			best = q
	return best
const LIMBS := [Vector2(0.22, 1.10), Vector2(-0.22, 1.10), Vector2(0.16, 0.24), Vector2(-0.16, 0.24)]
func _limbs(go: Vector2, dt: float) -> void:                       # left hand, right hand, left foot, right foot; two that lie across go together
	var n: Vector3 = cloth.n
	var x3 := (Vector3(cloth.b.x, 0, cloth.b.y) - Vector3(cloth.a.x, 0, cloth.a.y)).normalized()
	var flip := x3.dot(-right())                                     # his left is +1 along his own x
	if grips.is_empty(): for i in 4: grips.append({p = _crest(cloth_at + (LIMBS[i] + Vector2(0, 0.14 if i in [0, 3] else 0.0)) * Vector2(flip, 1)), a = Vector2.ZERO, b = Vector2.ZERO, u = 1.0})
	var was := int(floorf(grip_s * 2.0))
	grip_s += go.length() / 0.44
	var now := int(floorf(grip_s * 2.0))
	if now != was:
		for i in ([0, 3] if now % 2 == 0 else [1, 2]):
			var g: Dictionary = grips[i]
			g.a = g.p
			g.b = _crest(cloth_at + LIMBS[i] * Vector2(flip, 1) + go.normalized() * 0.17)
			g.b.y = minf(g.b.y, float(cloth.y1) - 0.04)
			g.u = 0.0
		told.emit("cloth", feet)
	for i in 4:
		var g: Dictionary = grips[i]
		if g.u < 1.0:
			g.u = minf(1.0, float(g.u) + maxf(go.length() / 0.19, dt / 0.16))
			g.p = (g.a as Vector2).lerp(g.b, smoothstep(0.0, 1.0, g.u))
		var off := sin(PI * float(g.u)) * 0.09 if g.u < 1.0 else 0.0
		var p := _cloth_p((g.p as Vector2) - cloth_at)
		p += n * (_fold(p) + 0.02 + off)
		if i < 2: fig.hold[i] = {p = p, f = Vector3(0, 1, 0) - n * 0.1, t = right() * (1.0 - i * 2.0)}
		else: fig.plant[i - 2] = {p = p + n * 0.0, q = (n + Vector3(0, -0.5, 0)).normalized(), z = Vector3(0, 1, 0) + right() * (-1.0 + (i - 2) * 2.0) * 0.5}
func _cloth(dt: float) -> void:
	var n: Vector3 = cloth.n
	var a := Vector3(cloth.a.x, 0, cloth.a.y)
	var b := Vector3(cloth.b.x, 0, cloth.b.y)
	var x3 := (b - a).normalized()
	var w := way()
	var go := Vector2(w.dot(x3), clampf(w.dot(-n) * 1.3, -1.0, 1.0))
	if go.length() < 0.25: go = Vector2.ZERO
	go = go.limit_length(1.0) * 2.5 * dt
	if t < 0.10: go = Vector2.ZERO
	var next := cloth_at + go
	next.x = clampf(next.x, 0.3, (b - a).length() - 0.3)
	next.y = minf(next.y, float(cloth.y1) - 1.02)
	go = next - cloth_at
	cloth_at = next
	yaw = lerp_angle(yaw, atan2(-n.x, -n.z), minf(1.0, dt * 20.0))
	var goal := _cloth_p(Vector2.ZERO) + n * R
	feet = feet.lerp(goal, minf(1.0, dt * 24.0)) if t < 0.2 else goal
	_limbs(go, dt)
	if cloth_at.y >= float(cloth.y1) - 1.03 and w.dot(-n) > 0.4:      # the top: over the edge
		var l := _edge_near(-n, 0.7, HANG + 0.5, R + 0.35)
		if not l.is_empty():
			ledge = l
			under = l.s
			grips = []
			_up(clampf(1.0 - (float(l.e.y) - feet.y) / HANG, 0.0, 0.9))
			return
	var f: Array = room.floor_at(feet, R * 0.8, feet.y + 0.2, near_)
	if go.y < 0.0 and feet.y <= float(f[0]) + 0.02:
		feet.y = f[0]
		no_hold = 0.3
		return to("stand")
	if go.y < 0.0 and cloth_at.y < float(cloth.y0) - 0.45: return _drop(n)
	if early < EARLY:
		early = 9.0
		v = n * 5.4 + Vector3(0, 8.6, 0)
		yaw = atan2(n.x, n.z)
		rose = true
		no_hold = 0.3
		how = 5
		row = 1
		to("air")
		told.emit("kick", feet)
	elif wish.get("roll", false): _drop(n)
func _drop(n: Vector3) -> void:
	no_hold = 0.4
	v = n * 1.0
	rose = false
	how = 6
	under = null
	top_y = feet.y
	to("air")
# ---- a post
func _on_pole() -> bool:
	for q: Dictionary in room.poles:
		var d := Vector3(feet.x - q.x, 0, feet.z - q.z)
		if d.length() > float(q.r) + R + 0.14 or feet.y + 0.9 < q.y0 or feet.y > q.y1 - 0.8 or d.length() < 0.05: continue
		if way().dot(-d.normalized()) < 0.3 and v.dot(-d.normalized()) < 0.5: continue
		pole = q
		pole_a = atan2(d.x, d.z)
		v = Vector3.ZERO
		feet.y = maxf(feet.y, float(q.y0))
		row = 0
		how = 6
		spin_ = 0.0
		flung = false
		dashed = false
		under = null
		grip_s = 0.0
		to("pole")
		told.emit("catch", feet)
		return true
	return false
func _pole(dt: float) -> void:
	var w := way()
	var n := Vector3(sin(pole_a), 0, cos(pole_a))
	var up_ := clampf(w.dot(-n) * 1.3, -1.0, 1.0)
	if absf(up_) < 0.3: up_ = 0.0
	var round_ := w.dot(Vector3(n.z, 0, -n.x))
	if absf(round_) > 0.4: pole_a += round_ * 2.2 * dt
	var most := float(pole.y1) - 1.15
	feet.y = clampf(feet.y + up_ * (2.4 if up_ > 0.0 else 4.0) * dt, float(pole.y0), most)
	grip_s += absf(up_) * 2.4 * dt / 0.5
	n = Vector3(sin(pole_a), 0, cos(pole_a))
	yaw = lerp_angle(yaw, atan2(-n.x, -n.z), minf(1.0, dt * 22.0))
	var goal := Vector3(pole.x, feet.y, pole.z) + n * (float(pole.r) + R - 0.03)
	feet = feet.lerp(goal, minf(1.0, dt * 24.0)) if t < 0.2 else goal
	var x := right()
	for i in 2:                                                      # one hand over the other round it, the feet against it
		var g := 1.0 - i * 2.0
		var ph := fposmod(grip_s + i * 0.5, 1.0)
		var reach_ := 0.16 * (1.0 - 4.0 * absf(ph - 0.5)) * signf(up_) if up_ != 0.0 else 0.0
		var c := Vector3(pole.x, feet.y, pole.z)
		var out := (n * 0.75 - x * g * 0.66).normalized()
		fig.hold[i] = {p = c + out * float(pole.r) + Vector3(0, 1.02 + 0.07 * g + reach_, 0), f = (-n - x * g * -0.6 + Vector3(0, 0.3, 0)).normalized(), t = Vector3(0, 1, 0)}
		fig.plant[i] = {p = c + (n * 0.55 - x * g * 0.83).normalized() * (float(pole.r) + 0.02) + Vector3(0, 0.24 - reach_ * 0.6, 0), q = (n * 0.4 - x * g).normalized(), z = (-n * 0.8 + Vector3(0, 0.6, 0)).normalized()}
	if feet.y <= float(pole.y0) + 0.01 and up_ < 0.0:
		no_hold = 0.3
		how = 6
		return to("air")
	if early < EARLY:
		early = 9.0
		var d := w.normalized() if w.length() > 0.4 and w.dot(n) > -0.2 else n
		v = d * 5.4 + Vector3(0, 9.4 if feet.y > most - 0.1 else 8.6, 0)
		yaw = atan2(d.x, d.z)
		rose = true
		no_hold = 0.3
		how = 5
		row = 1
		to("air")
		told.emit("kick", feet)
	elif wish.get("roll", false): _drop(n)
# ---- the string of lamps: down it on his soles
func _wire_at(s: float) -> Array:
	var l: PackedFloat32Array = room.cable_l
	var i := clampi(l.bsearch(s, false) - 1, 0, l.size() - 2)
	var u := clampf((s - l[i]) / (l[i + 1] - l[i]), 0.0, 1.0)
	return [room.cable[i].lerp(room.cable[i + 1], u), (room.cable[i + 1] - room.cable[i]).normalized()]
func _on_wire() -> bool:
	if v.y > 1.0: return false
	var c: PackedVector3Array = room.cable
	for i in c.size() - 1:
		if absf(c[i].x - feet.x) > 1.4 or absf(c[i].z - feet.z) > 1.4 or absf(c[i].y - feet.y) > 1.2: continue
		var p := Geometry3D.get_closest_point_to_segment(feet, c[i], c[i + 1])
		var d := feet - p
		if Vector2(d.x, d.z).length() > 0.62 or d.y > 0.16 or d.y < -0.45: continue
		wire = room.cable_l[i] + c[i].distance_to(p)
		var way3: Vector3 = _wire_at(wire)[1]
		wire_v = v.dot(way3)
		if absf(wire_v) < 1.5: wire_v = -signf(way3.y) * 1.5 if absf(way3.y) > 0.05 else signf(ahead().dot(way3)) * 1.5
		sway = 0.0
		sway_v = (d.x * way3.z - d.z * way3.x) * 6.0
		v = Vector3.ZERO
		row = 0
		how = 6
		spin_ = 0.0
		flung = false
		dashed = false
		under = null
		sq = -0.12
		to("grind")
		told.emit("wire", feet)
		return true
	return false
func _grind(dt: float) -> void:
	var a := _wire_at(wire)
	var d: Vector3 = a[1]
	wire_v += -d.y * 15.0 * dt - wire_v * 0.16 * dt
	if absf(wire_v) < 3.6: wire_v = move_toward(wire_v, 3.6 * (signf(wire_v) if wire_v != 0.0 else 1.0), dt * 14.0)
	wire_v = clampf(wire_v, -12.0, 12.0)
	wire += wire_v * dt
	var last: float = room.cable_l[-1]
	a = _wire_at(wire)
	d = a[1] * signf(wire_v)
	var goal: Vector3 = a[0] + Vector3(0, 0.06, 0)
	feet = feet.lerp(goal, minf(1.0, dt * 30.0)) if t < 0.12 else goal
	yaw = lerp_angle(yaw, atan2(d.x, d.z), minf(1.0, dt * 14.0))
	var w := way()
	sway_v += (-40.0 * sway - 5.0 * sway_v + w.dot(right()) * 9.0) * dt
	sway += sway_v * dt
	for i in 2:
		var o := 0.24 * (-1.0 + i * 2.0) * signf(wire_v)
		var q := _wire_at(clampf(wire + o, 0.0, last))
		fig.plant[i] = {p = q[0] + Vector3(0, 0.06, 0), q = Vector3.UP, z = (-right() * 1.0 + d * 0.35) if i == 0 else (-right() * 0.75 + d * 0.65)}
	dust += dt
	if dust > 0.05:
		dust = 0.0
		told.emit("sparks", [feet, d])
	if early < EARLY or wire <= 0.05 or wire >= last - 0.05:
		var own := early < EARLY
		early = 9.0
		v = d * maxf(5.0, absf(wire_v) * 0.8)
		v.y = maxf(v.y, 0.0) + (9.0 if own else 5.5)
		rose = true
		flung = not own
		row = 1
		how = 1 if own else 2
		no_hold = 0.35
		top_y = feet.y
		to("air")
		told.emit("jump", 1)
	elif wish.get("roll", false): _drop(Vector3.ZERO)
# ---- being hurt, and other moments that are not his own
func met(b: Dictionary) -> void:                                   # a beetle
	if b.state in ["hit", "gone"]: return
	var d: Vector3 = (feet - b.p) * Vector3(1, 0, 1)
	if d.length() > 0.50 + R or feet.y > b.p.y + 0.62 or feet.y + high() < b.p.y: return
	if state in ["roll", "ram", "slam"]:
		room.swat(b, way_ if state != "slam" else (-d.normalized() if d.length() > 0.05 else ahead()))
		if state == "roll": roll_v = maxf(roll_v, 7.0)
		return
	if state == "air" and v.y < 0.5 and feet.y > b.p.y + 0.14:
		room.swat(b, ahead() * 0.3)
		v.y = 11.0 if held("jump") else 8.2
		rose = true
		flung = false
		row = 1
		how = 2
		dashed = false
		sq = -0.2
		t = 0.0
		return
	if can_be_hurt(): hurt(d)
func hurt(away: Vector3) -> void:
	hearts -= 1
	safe = 1.9
	away = away.normalized() if away.length() > 0.05 else -ahead()
	yaw = atan2(-away.x, -away.z)
	v = away * 5.0 + Vector3(0, 5.6, 0)
	under = null
	spin_ = 0.0
	to("hurt")
	told.emit("hurt", hearts)
func _still(dt: float) -> void:
	_ride(dt)
	if state != "hurt": v = Vector3(0, v.y, 0)
	v.y -= 24.0 * dt
	var f: Array = room.floor_at(feet, R * 0.86, feet.y + STEP, near_)
	var next := feet + v * Vector3(1, 0, 1) * dt
	var hits: Array = []
	feet = _free(next, STEP, hits)
	for h: Array in hits: if v.dot(h[0]) < 0.0: v -= (h[0] as Vector3) * v.dot(h[0])
	feet.y += v.y * dt
	f = room.floor_at(feet, R * 0.86, feet.y - v.y * dt + 0.1, near_)
	var down: bool = feet.y <= f[0]
	if down:
		feet.y = f[0]
		under = f[1]
		v = Vector3(0, -0.01, 0)
	else: under = null
	if state == "hurt" and down and t > 0.12:
		if hearts <= 0:
			to("out")
			told.emit("out", null)
		else: to("stand")
	elif state == "got" and t > 1.55: to("stand")
func got() -> void:
	v = Vector3(0, minf(v.y, 0.0), 0)
	spin_ = 0.0
	flung = false
	rose = false
	row = 0
	to("got")
# ---- what you see of it
func _show(dt: float) -> void:
	sq_v += (-260.0 * sq - 17.0 * sq_v) * dt
	sq += sq_v * dt
	fig.squash = clampf(sq, -0.36, 0.30)
	slip = lerpf(slip, 0.0, 1.0 - exp(-18.0 * dt)) if dt > 0.0 else 0.0
	beat = game.beat() if game and game.has_method("beat") else clock * 1.4
	var p: PackedVector3Array
	var name_ := state
	var quick := 0.09
	var fast := Vector2(v.x, v.z).length()
	var turn := 0.0
	fig.spin = Vector3.ZERO
	fig.wall_n = wall_n if wall_t < 0.25 and state in ["stand", "air", "ram", "hurt"] else Vector3.ZERO
	var rise := 0.0
	match state:
		"stand":
			if skid_t > 0.0:
				p = fig.skid()
				name_ = "skid"
				quick = 0.05
			elif push > 0.18:                                          # both palms flat on it, and it does not move
				fig.stride += dt * 1.1
				p = fig.shove()
				name_ = "shove"
				quick = 0.14
			elif fast > 0.35:
				var q: Array = Knox.step_len(fast)
				var was: float = fig.stride
				fig.stride += fast * dt * float(q[0]) / (2.0 * float(q[1]))
				if floorf(was * 2.0) != floorf(fig.stride * 2.0): told.emit("foot", feet)
				p = fig.run(fast, 0.0)
				name_ = "run"
				quick = 0.10
				turn = wrapf(atan2(way().x, way().z) - yaw, -PI, PI) if way().length() > 0.2 else 0.0
			elif land_t < 0.10 + 0.22 * land_hard:
				p = fig.crouch(0.35 + 0.65 * land_hard)
				name_ = "crouch"
				quick = 0.05
			elif not near_.is_empty() and feet.y > 0.6 and float(room.floor_at(feet, 0.03, feet.y + 0.1, near_)[0]) < feet.y - 0.5:
				p = fig.teeter()
				name_ = "teeter"
				quick = 0.14
			else:
				p = fig.idle(idle_t, beat)
				name_ = "idle"
				quick = 0.16 if land_t > 0.5 else 0.12
		"air":
			if on_wall:
				p = fig.on_wall()
				name_ = "wall"
				quick = 0.07
			elif how == 6:
				p = fig.jump(1, clampf(v.y / 6.0, -1.0, 0.0))
				name_ = "fall"
				quick = 0.16
			else:
				p = fig.jump(how, clampf(v.y / 6.5, -1.0, 1.0))
				name_ = "jump%d" % how
				quick = 0.06
				if how == 3 and spin_ > 0.0 and spin_ < TAU:
					p = Knox.between(p, fig.ball(), sin(PI * clampf(spin_ / TAU, 0.0, 1.0)))
					fig.spin.x = Knox.ease_(spin_ / TAU) * TAU
		"roll":
			p = fig.ball()
			quick = 0.06
			fig.spin.x = spin_
			var a := fposmod(spin_ / TAU, 1.0) * 24.0
			rise = -lerpf(LOWS[int(a) % 24], LOWS[(int(a) + 1) % 24], a - floorf(a)) * minf(1.0, t * 14.0)
		"slam":
			if t < 0.20:
				p = fig.ball()
				name_ = "wind"
				fig.spin.x = Knox.ease_(spin_ / TAU) * TAU
			else: p = fig.slam(false)
			quick = 0.05
		"kneel":
			p = fig.slam(true)
			quick = 0.03
		"hang": p = fig.hanging(sway * 0.5, side_t)
		"climb":
			p = fig.mantle(climb_u())
			quick = 0.04
		"cloth": p = fig.climbing(sin(TAU * grip_s) if grip_s > 0.0 else 0.0)
		"pole": p = fig.climbing(sin(TAU * grip_s) if grip_s > 0.0 else 0.0)
		"grind": p = fig.grind(clampf(sway, -0.3, 0.3), absf(wire_v))
		"ram":
			fig.stride += dt * 4.2
			p = fig.run(6.0, 1.0)
			quick = 0.05
		"hurt": p = fig.ouch(t)
		"out":
			p = fig.out_cold(t)
			quick = 0.18
		"got": p = fig.got_it(t)
		"dance": p = fig.dance(beat)
	lean = lerpf(lean, clampf(turn * 0.35, -0.28, 0.28) * minf(1.0, fast / 4.0), 1.0 - exp(-9.0 * dt)) if dt > 0.0 else 0.0
	fig.position = feet + Vector3(0, slip + rise, 0)
	fig.rotation = Vector3(0, yaw, -lean)
	_palms()
	_soles()
	_glance(dt)
	fig.show_(name_, p, dt, quick)
	fig.visible = safe <= 0.0 or state in ["hurt", "out"] or fmod(clock, 0.14) < 0.09
	fig.lit(room.around(feet + Vector3(0, 0.6, 0)))
func _palms() -> void:
	if state != "stand": return
	if push <= 0.18:
		if land_t > 0.35: fig.hold = [{}, {}]
		return
	for i in 2:
		var g := 1.0 - i * 2.0
		fig.hold[i] = {p = feet - wall_n * R - right() * g * 0.17 + Vector3(0, 0.80, 0), f = Vector3.UP + right() * -0.12 * g, t = right() * g}
func _soles() -> void:                                             # each foot finds the ground under itself
	for i in 2:
		fig.lift[i] = 0.0
		if not state in ["stand", "kneel"]: continue
		var g := 1.0 - i * 2.0
		var at: Vector3 = fig.now[Knox.LA + i * 3]
		var p: Vector3 = feet + Basis(Vector3.UP, yaw) * Vector3(at.x, 0, at.z + 0.03 * g * 0.0)
		var f: Array = room.floor_at(p, 0.04, feet.y + 0.30, near_)
		var d: float = f[0] - feet.y
		if absf(d) < 0.30: fig.lift[i] = d
func _glance(dt: float) -> void:                                   # his eyes go where something is
	var goal := Vector2.ZERO
	if state in ["stand", "air"]:
		var best := 7.0
		for r: Dictionary in room.records:
			if r.got or not r.there: continue
			var d: Vector3 = r.p - (feet + Vector3(0, 1.1, 0))
			if d.length() < best:
				var a := wrapf(atan2(d.x, d.z) - yaw, -PI, PI)
				if absf(a) < 1.7:
					best = d.length()
					goal = Vector2(clampf(a, -0.9, 0.9), clampf(atan2(d.y, Vector2(d.x, d.z).length()), -0.4, 0.6))
	fig.look = fig.look.lerp(goal, 1.0 - exp(-7.0 * dt))
