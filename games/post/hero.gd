extends "res://body.gd"
# The little postman. `feet` is where he stands for the room; the figure hangs on it. Everything he does answers in the frame you press it.
const Figure := preload("res://figure.gd")
const Moves := preload("res://moves.gd")
const R := 0.27
const TALL := 1.28
const FLAT := 0.16
const STEP := 0.30
const RUN := 5.0
const RUN_LOADED := 3.7
const UP := 22.0                     # gravity on the way up while the button is held
const CUT := 52.0                    # when it is let go
const DOWN := 31.0
const HOP := 8.3                     # 1.55 m high
const HOP2 := 9.9                    # the second in a row: 2.2 m
const HOP_LOADED := 7.0
const EARLY := 0.14                  # a press this much too early still counts
const LATE := 0.11                   # and this much past the edge
const HANG := 1.06                   # feet under the edge he hangs on
const LEG := 0.365
const NEAR := 0.62
const STEPS := ["walk", "walk_brisk", "jog", "run", "sprint"]
signal told(what: String, more: Variant)
var game: Node
var room: Node3D
var fig: Node3D
var feet := Vector3.ZERO
var v := Vector3.ZERO
var yaw := 0.0
var state := "stand"                 # stand, air, roll, slam, flat, hang, climb, ladder, push, hook, wait
var t := 0.0
var under := {}                      # the box he stands on or hangs from
var load_ := {}                      # what he carries
var lift := 1.0                      # 0 still where it lay, 1 in his arms
var lift_from := Vector3.ZERO
var wind := -1.0                     # how long he has been drawing back to throw
var wish := {}
var early := 9.0
var late := 9.0
var row := 0                         # jumps in a row
var row_t := 9.0
var rose := false                    # the button is still down since the jump
var wall_t := 9.0
var wall_n := Vector3.ZERO
var wall_was := Vector3.ZERO
var ledge := {}                       # hanging: {box, n, at (from the box)}
var no_hold := 0.0
var from := Vector3.ZERO
var hook := {}
var side := -1.0
var rung := 0.0
var sq := 0.0                        # stretch and squash, a spring
var sq_v := 0.0
var spin_ := 0.0                     # the ball he makes of himself
var curl := 0.0
var roll_way := Vector3.FORWARD
var slid := 0.0
var land_t := 9.0
var idle_t := 0.0
var fidget := 0
var hand_t := 9.0                    # a hand on the lever or the bell
var hand_at := Vector3.ZERO
var glance := Vector3.ZERO
var top_y := 0.0                     # where this fall began
var grit := 0.0
var clock := 0.0
var stamps := 0
var fresh := true
func build() -> void:
	Moves.open("res://moves.txt")
	fig = Figure.new()
	add_child(fig)
	fig.rotation.y = PI
	setup(fig.skel, {}, {}, Vector3.BACK)
	actor.ground = floor_for_foot
	actor.play("idle")
func high() -> float: return FLAT if state == "flat" else TALL
func ahead() -> Vector3: return Vector3(-sin(yaw), 0, -cos(yaw))
func box() -> Dictionary: return {lo = feet - Vector3(R * 0.8, 0, R * 0.8), hi = feet + Vector3(R * 0.8, high() + 0.12, R * 0.8), tag = "hero", move = Vector3.ZERO, slip = Vector3.ZERO}
func put_(p: Vector3, y: float) -> void:
	feet = p
	yaw = y
	v = Vector3.ZERO
	load_ = {}
	hook = {}
	ledge = {}
	under = {}
	wind = -1.0
	row = 0
	curl = 0.0
	spin_ = 0.0
	sq = 0.0
	sq_v = 0.0
	stamps = 0
	idle_t = 0.0
	actor.reach = {}
	actor.foot = {}
	actor.over("")
	actor.play("idle", {join = 0.01})
	to("stand")
	fresh = true
func to(s: String) -> void:
	if state in ["hang", "ladder", "hook", "climb"] and s in ["air", "stand"]: actor.foot = {}
	state = s
	t = 0.0
func floor_for_foot(w: Vector3) -> float:
	if not state in ["stand", "push"]: return position.y
	var f: Array = room.floor_at(Vector3(w.x, 0, w.z), 0.03, feet.y + 0.24, near_)
	return f[0] if absf(f[0] - feet.y) < 0.24 else position.y
var near_: Array = []
# ---- one step
func tick(dt: float) -> void:
	clock += dt
	t += dt
	early += dt
	late += dt
	row_t += dt
	wall_t += dt
	land_t += dt
	hand_t += dt
	no_hold = maxf(0.0, no_hold - dt)
	if wish.get("jump", false): early = 0.0
	var all: Array = room.solid(load_)
	near_ = all.filter(func (b: Dictionary) -> bool: return b.lo.x < feet.x + 1.2 and b.hi.x > feet.x - 1.2 and b.lo.z < feet.z + 1.2 and b.hi.z > feet.z - 1.2)
	if state in ["stand", "air", "roll", "slam", "wait"]: _crushed()
	match state:
		"stand": _stand(dt)
		"air": _air(dt)
		"roll": _roll(dt)
		"slam": _slam(dt)
		"flat": _flat(dt)
		"hang": _hang_(dt)
		"climb": _climb(dt)
		"ladder": _ladder(dt)
		"push": _push(dt)
		"hook": _hook(dt)
		"wait": _wait(dt)
	_arms(dt)
	_show(dt)
func way() -> Vector3: return wish.get("way", Vector3.ZERO)
func face(d: Vector3, dt: float, quick := 16.0) -> void: if d.length() > 0.05: yaw = lerp_angle(yaw, atan2(-d.x, -d.z), minf(1.0, dt * quick))
# Through the room in small steps, so that nothing is ever jumped over. The parcel in his arms is as solid as he is.
func _go(dt: float, step_up: float) -> void:
	var n := clampi(ceili(v.length() * dt / 0.10), 1, 8)
	for i in n:
		var d := dt / n
		var hits: Array = []
		feet = _free(feet + Vector3(v.x, 0, v.z) * d, step_up, hits)
		for h: Array in hits:
			var into := v.dot(h[0])
			if into < 0.0:
				if absf((h[0] as Vector3).y) < 0.1 and not (h[1] as Dictionary).has("thing"):
					wall_t = 0.0
					wall_n = h[0]
				v -= (h[0] as Vector3) * into
		var was := feet.y
		feet.y += v.y * d
		if v.y > 0.0:
			var roof: float = room.roof_at(feet, R * 0.85, was + high() - 0.06, near_)
			if not load_.is_empty(): roof = minf(roof, room.roof_at(arms_at(), load_.r * 0.85, was + 0.5 + load_.h - 0.06, near_) + high() - 0.5 - load_.h)
			if feet.y + high() > roof:
				feet.y = roof - high()
				if v.y > 3.0: told.emit("bonk", v.y)
				v.y = 0.0
		else:
			var f: Array = room.floor_at(feet, R * 0.86, was + step_up + 0.001, near_)
			if feet.y <= f[0]:
				feet.y = f[0]
				_land(-v.y, f[1])
				return
func _free(p: Vector3, step_up: float, hits: Array) -> Vector3:
	if v.y > 0.0 and t < 0.15: step_up = maxf(step_up, 0.12)     # just off something that rises with him
	p = room.out_of(p, R, high(), step_up, near_, hits)
	# a gap too narrow for him: he does not get in
	var up_ := Vector3(0, step_up, 0)
	if hits.size() > 1 and not room.free_at(p + up_, R - 0.03, high() - step_up - 0.06, near_) and room.free_at(feet + up_, R - 0.03, high() - step_up - 0.06, near_): p = Vector3(feet.x, p.y, feet.z)
	if not load_.is_empty() and lift > 0.6:
		var a := p + arms_at() - feet
		var b: Vector3 = room.out_of(a, load_.r * 0.92, load_.h, 0.0, near_, hits)
		if a.distance_squared_to(b) > 0.0000001: p = room.out_of(p + (b - a) * Vector3(1, 0, 1), R, high(), step_up, near_, hits)
	return p
func arms_at() -> Vector3: return feet + ahead() * (R + load_.get("r", 0.2) - 0.03) + Vector3(0, 0.40, 0)
func _land(hard: float, on: Dictionary) -> void:
	under = on
	v.y = 0.0
	var soft: bool = on.get("tag", "") == "sacks"
	if soft and (hard > 3.0 or state == "slam"):          # the sacks throw him up again, higher if you want it
		var much := 12.6 if state == "slam" else clampf(hard * 0.80 + (3.4 if early < EARLY + 0.08 or wish.get("held", {}).get("jump", false) else 0.0), 5.0, 12.2)
		v.y = much
		rose = true
		early = 9.0
		sq = -0.30
		row = 0
		curl = 0.0
		to("air")
		top_y = feet.y
		told.emit("bounce", much)
		return
	if state == "slam":
		sq = -0.42
		told.emit("slam", on)
		for o: Dictionary in room.things:                      # everything about him jumps
			if not o.held and o.hook.is_empty() and o.gone < 0.0 and o.p.distance_to(feet) < 1.7 and absf(o.p.y - feet.y) < 0.7:
				o.v = Vector3(o.p.x - feet.x, 0, o.p.z - feet.z).limit_length(0.6) + Vector3(0, 4.6, 0)
				o.calm = false
	elif hard > 1.0:
		sq = -clampf(hard * 0.022, 0.05, 0.30)
		told.emit("land", [hard, on.get("tag", "floor")])
	land_t = 0.0 if hard > 5.0 else 0.3
	row_t = 0.0
	if state != "roll": to("stand")
	curl = 0.0
	if on.has("thing"): on.thing.calm = true
func _ride(dt: float) -> void:                                  # what he stands on takes him along
	if under.is_empty(): return
	var go: Vector3 = (under.move as Vector3) * Vector3(1, 0, 1) + (under.slip as Vector3) * dt
	if go != Vector3.ZERO: feet = _free(feet + go, STEP, [])
	feet.y += under.move.y
# Caught between something that comes down and what he stands on.
func _crushed() -> bool:
	for b: Dictionary in near_:
		if b.has("thing"): continue                              # a box on the head flattens nobody
		var down: float = (b.move as Vector3).y
		if down < -0.001 or not under.is_empty() and (under.get("move", Vector3.ZERO) as Vector3).y > 0.001:
			if b.lo.y < feet.y + TALL - 0.02 and b.hi.y > feet.y + TALL * 0.5 and b.lo.y > feet.y - 0.02 and room.over(b, feet, R * 0.8):
				var f: Array = room.floor_at(feet, R * 0.8, feet.y + 0.05, near_.filter(func (o: Dictionary) -> bool: return o != b))
				if b.lo.y - float(f[0]) > TALL + 0.02:                # still room below: down with him
					feet.y = minf(feet.y, b.lo.y - TALL - 0.01)
					v.y = minf(v.y, -4.0)
					continue
				drop(true)
				feet.y = f[0]
				under = f[1]
				v = Vector3.ZERO
				curl = 0.0
				to("flat")
				told.emit("flat", b)
				return true
	return false
# ---- on his feet
func _stand(dt: float) -> void:
	_ride(dt)
	var w := way()
	var most := RUN if load_.is_empty() else RUN_LOADED
	if wind >= 0.0: most = 1.2
	if lift < 1.0: most = 1.0
	var flat := Vector3(v.x, 0, v.z)
	var goal := w * most
	var sharp := 42.0 if flat.dot(goal) < 0.0 else 34.0 if goal.length() > 0.1 else 30.0
	if land_t < 0.10: sharp *= 0.7
	if flat.length() > 3.6 and goal.length() > 1.0 and flat.normalized().dot(goal.normalized()) < -0.4 and grit <= 0.0:
		grit = 0.25
		told.emit("skid", flat)
	grit = maxf(0.0, grit - dt)
	flat = flat.move_toward(goal, sharp * dt)
	v = Vector3(flat.x, 0, flat.z)
	if wind >= 0.0 and w.length() < 0.1: pass
	else: face(w, dt, 18.0 if load_.is_empty() else 12.0)
	# the ground
	var f: Array = room.floor_at(feet, R * 0.86, feet.y + STEP, near_)
	if feet.y - f[0] > 0.14:
		late = 0.0
		top_y = feet.y
		v.y = 0.0
		if not under.is_empty(): v += (under.slip as Vector3) + (under.move as Vector3) * Vector3(1, 0, 1) / dt * 0.8
		under = {}
		to("air")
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
			_against(h[1], h[0], w, dt)
			if state != "stand": return
	f = room.floor_at(feet, R * 0.86, feet.y + STEP, near_)
	if absf(f[0] - feet.y) <= STEP and f[0] > feet.y - 0.14:
		feet.y = f[0]
		under = f[1]
	if state == "stand": _acts()
func _against(b: Dictionary, n: Vector3, w: Vector3, dt: float) -> void:
	if b.get("tag", "") == "trolley" and load_.is_empty() and absf(n.x) > 0.8 and w.dot(-n) > 0.5:
		slid += dt
		if slid > 0.10: grip(-signf(n.x))
	elif b.has("thing") and w.dot(-n) > 0.4:            # a box in the way is shoved along
		var o: Dictionary = b.thing
		if o.weight <= 2.0 and o.calm:
			o.v = -n * (1.9 if o.weight < 1.9 else 1.5) + Vector3(0, 0.0, 0)
			o.calm = false
	else: slid = 0.0
func _acts() -> void:
	if early < EARLY: return jump()
	if wish.get("roll", false):
		if not load_.is_empty(): return drop()
		return roll()
	_hands()
func jump(k := 1.0) -> void:
	early = 9.0
	late = 9.0
	var flat := Vector3(v.x, 0, v.z)
	row = 2 if load_.is_empty() and row == 1 and row_t < 0.20 and flat.length() > 2.0 else 1
	v.y = (HOP2 if row == 2 else HOP if load_.is_empty() else HOP_LOADED) * k
	if not under.is_empty():
		v += (under.slip as Vector3)
		v.y += maxf(0.0, (under.move as Vector3).y * 60.0) * 0.6
	rose = true
	under = {}
	sq = 0.16
	spin_ = 0.0
	curl = 1.0 if row == 2 else 0.0
	top_y = feet.y
	to("air")
	told.emit("jump", row)
func roll() -> void:
	roll_way = way().normalized() if way().length() > 0.2 else ahead()
	yaw = atan2(-roll_way.x, -roll_way.z)
	v = roll_way * 7.6
	spin_ = 0.0
	to("roll")
	told.emit("roll", null)
func _roll(dt: float) -> void:
	_ride(dt)
	var w := way()
	if w.length() > 0.3: roll_way = roll_way.slerp(w.normalized(), minf(1.0, dt * 2.5)).normalized() if roll_way.dot(w.normalized()) > -0.9 else roll_way
	face(roll_way, dt)
	var fast := lerpf(7.6, 5.0, smoothstep(0.25, 0.5, t))
	v = Vector3(roll_way.x * fast, -0.5, roll_way.z * fast)
	spin_ += dt * fast / 0.36 * 0.62
	curl = 1.0
	if early < EARLY and t > 0.06:                               # out of the roll: long and low
		early = 9.0
		v = roll_way * 8.4 + Vector3(0, 7.2, 0)
		rose = true
		curl = 0.0
		row = 0
		top_y = feet.y
		sq = 0.14
		to("air")
		told.emit("jump", 3)
		return
	var hits: Array = []
	feet = _free(feet + v * Vector3(1, 0, 1) * dt, STEP, hits)
	for h: Array in hits:
		if roll_way.dot(h[0]) < -0.75:                            # head first into it
			if (h[1] as Dictionary).has("thing"):
				var o: Dictionary = h[1].thing
				o.v = roll_way * 5.2 + Vector3(0, 2.8, 0)
				o.calm = false
				told.emit("knock", o)
			else: told.emit("bonk", 5.0)
			v = (h[0] as Vector3) * 2.4 + Vector3(0, 3.4, 0)
			curl = 0.0
			rose = false
			to("air")
			top_y = feet.y
			return
	var f: Array = room.floor_at(feet, R * 0.86, feet.y + STEP, near_)
	if feet.y - f[0] > 0.14:
		late = 0.0
		v.y = 0.0
		under = {}
		top_y = feet.y
		curl = 0.0
		return to("air")
	feet.y = f[0]
	under = f[1]
	if t > 0.50 and room.roof_at(feet, R, feet.y + 0.3, near_) > feet.y + TALL:
		curl = 0.0
		to("stand")
# ---- off the ground
func _air(dt: float) -> void:
	var w := way()
	var most := RUN if load_.is_empty() else RUN_LOADED
	var flat := Vector3(v.x, 0, v.z)
	var fast := maxf(most, flat.length())
	if w.length() > 0.05: flat = (flat + w * 22.0 * dt).limit_length(maxf(most, fast - 3.0 * dt))
	else: flat = flat.move_toward(Vector3.ZERO, 4.0 * dt)
	# steering at a hook that is nearly in reach: the last bit is done for him
	if load_.is_empty() and no_hold <= 0.0 and w.length() > 0.25:
		for h: Dictionary in room.hooks:
			var to_: Vector3 = room.bar(h) - feet - Vector3(0, 1.17, 0)
			var side_ := Vector3(to_.x, 0, to_.z)
			if h.load == null and h.rest <= 0.0 and absf(to_.y) < 1.5 and side_.length() < 1.35 and (side_.length() < 0.4 or side_.normalized().dot(w.normalized()) > 0.2):
				flat = flat.move_toward(((h.go as Vector3) * Vector3(1, 0, 1) + side_ * 7.0).limit_length(6.0), 45.0 * dt)
				break
	v.x = flat.x
	v.z = flat.z
	face(w, dt, 9.0)
	if not wish.get("held", {}).get("jump", false): rose = false
	v.y -= (UP if rose else CUT if v.y > 2.5 and t < 0.6 and row > 0 else UP if v.y > 0.0 else DOWN) * dt
	v.y = maxf(v.y, -17.0)
	var on_wall := wall_t < 0.05 and load_.is_empty() and w.dot(-wall_n) > 0.3 and v.y < 0.0
	if on_wall:
		v.y = maxf(v.y, -2.6)
		slid += dt
		if slid > 0.07:
			slid = 0.0
			told.emit("scrape", feet - wall_n * R)
	if row == 2: spin_ += dt * TAU / 0.52 if spin_ < TAU else 0.0
	if spin_ >= TAU:
		curl = 0.0
		spin_ = TAU
	if early < EARLY and late < LATE: return jump()
	if early < EARLY and wall_t < 0.16 and load_.is_empty() and feet.y > 0.25:     # off the wall
		early = 9.0
		if room.floor_at(feet, R, feet.y, near_)[0] < feet.y - 0.3:
			v = wall_n * 5.4 + Vector3(0, 8.6, 0)
			yaw = atan2(-wall_n.x, -wall_n.z)
			wall_was = wall_n
			wall_t = 9.0
			rose = true
			row = 1
			curl = 0.0
			no_hold = 0.12
			sq = 0.14
			top_y = feet.y
			told.emit("kick", feet - wall_n * R)
			t = 0.0
			return
	if wish.get("roll", false):
		if not load_.is_empty(): drop()
		elif t > 0.05:
			v = Vector3.ZERO
			spin_ = 0.0
			to("slam")
			told.emit("wind", null)
			return
	if _catch(): return
	_hands()
	if state != "air": return
	_go(dt, 0.12 if v.y <= 0.0 else 0.0)
func _slam(dt: float) -> void:
	if t < 0.20:
		curl = 1.0
		spin_ += dt * TAU / 0.20
		feet.y += 0.6 * dt
		if room.roof_at(feet, R, feet.y + 0.8, near_) < feet.y + TALL: feet.y -= 0.6 * dt
		return
	curl = 0.0
	spin_ = 0.0
	v = Vector3(0, -17.0, 0)
	_go(dt, 0.0)
func _flat(dt: float) -> void:
	_ride(dt)
	var f: Array = room.floor_at(feet, R * 0.8, feet.y + 0.1, near_)
	feet.y = f[0] if feet.y - f[0] < 0.15 else feet.y - 4.0 * dt
	under = f[1]
	if t > 0.85 and room.roof_at(feet, R, feet.y + 0.02, near_) > feet.y + TALL + 0.05:
		sq = 0.45
		v = Vector3(0, 5.2, 0)
		rose = true
		row = 0
		early = 9.0
		under = {}
		top_y = feet.y
		to("air")
		told.emit("pop", null)
# ---- edges
func _catch() -> bool:
	if not load_.is_empty() or no_hold > 0.0 or v.y > 2.0: return false
	var w := way() if way().length() > 0.3 else ahead()
	for b: Dictionary in near_:
		if b.tag == "press" or b.tag == "hero" or b.has("thing") or b.hi.x - b.lo.x < 0.3 and b.hi.z - b.lo.z < 0.3: continue
		var y: float = b.hi.y
		if y < feet.y + 0.80 or y > feet.y + HANG + 0.22 or y < 1.0: continue
		var x := clampf(feet.x, b.lo.x, b.hi.x)
		var z := clampf(feet.z, b.lo.z, b.hi.z)
		var d := Vector3(feet.x - x, 0, feet.z - z)
		if d.length() > R + 0.16 or d.length() < 0.02: continue
		var n := Vector3(signf(d.x), 0, 0) if absf(d.x) > absf(d.z) else Vector3(0, 0, signf(d.z))
		if w.normalized().dot(-n) < 0.45: continue
		var e := Vector3(x, y, z)
		if not _stand_free(e, n): continue
		if not room.free_at(e + n * (R + 0.02) - Vector3(0, HANG - 0.02, 0), R - 0.04, TALL - 0.2, near_.filter(func (o: Dictionary) -> bool: return o != b)): continue
		ledge = {box = b, n = n}
		under = b
		v = Vector3.ZERO
		row = 0
		curl = 0.0
		ledge.at = e - b.lo
		ledge.y = feet.y
		to("hang")
		sq = 0.06
		told.emit("catch", e)
		return true
	return false
func _stand_free(e: Vector3, n: Vector3) -> bool: return room.free_at(e - n * (R + 0.06) + Vector3(0, 0.03, 0), R * 0.9, TALL - 0.05, near_)
func _edge() -> Vector3: return (ledge.box.lo as Vector3) + ledge.at
func _hang_(dt: float) -> void:
	var n: Vector3 = ledge.n
	var e := _edge()
	yaw = lerp_angle(yaw, atan2(n.x, n.z), minf(1.0, dt * 20.0))
	var goal := e + n * (R + 0.02) - Vector3(0, HANG, 0)
	feet = feet.lerp(goal, minf(1.0, dt * 22.0)) if t < 0.25 else goal
	var w := way()
	if t < 0.10: return
	if early < EARLY and t > 0.10:
		early = 9.0
		if w.dot(n) > 0.5:                                         # away from it
			v = n * 5.0 + Vector3(0, 8.0, 0)
			yaw = atan2(-n.x, -n.z)
			rose = true
			no_hold = 0.25
			under = {}
			to("air")
			top_y = feet.y
			told.emit("kick", e)
		elif _stand_free(e, n): _up()
		return
	if wish.get("roll", false) or wish.get("hand", false) or w.dot(n) > 0.75 and t > 0.45:
		no_hold = 0.35
		v = n * 0.8
		under = {}
		rose = false
		to("air")
		top_y = feet.y
		return
	if w.dot(-n) > 0.6 and t > 0.22 and _stand_free(e, n): return _up()
	# along the edge
	var a := Vector3(-n.z, 0, n.x)
	var go := w.dot(a)
	slid = 0.0
	if absf(go) > 0.35:
		var p: Vector3 = ledge.at + a * signf(go) * 0.95 * dt
		var b: Dictionary = ledge.box
		var q: Vector3 = b.lo + p
		var ok: bool = q.x >= b.lo.x + 0.13 * absf(a.x) - 0.01 and q.x <= b.hi.x - 0.13 * absf(a.x) + 0.01 and q.z >= b.lo.z + 0.13 * absf(a.z) - 0.01 and q.z <= b.hi.z - 0.13 * absf(a.z) + 0.01
		if ok and room.free_at(q + n * (R + 0.02) - Vector3(0, HANG - 0.02, 0), R - 0.02, TALL - 0.2, near_.filter(func (o: Dictionary) -> bool: return o != b)):
			ledge.at = p
			slid = signf(go)
func _up() -> void:
	from = feet - _edge()
	to("climb")
	told.emit("climb", null)
const CLIMB := 0.46
func _climb(_dt: float) -> void:
	var e := _edge()
	var n: Vector3 = ledge.n
	var g := clampf(t / CLIMB, 0.0, 1.0)
	var y := lerpf(from.y, 0.0, smoothstep(0.0, 0.72, g))
	var d := lerpf(R + 0.02, -(R + 0.08), smoothstep(0.50, 1.0, g))
	feet = e + n * d + Vector3(0, y, 0)
	if g >= 1.0 or g > 0.8 and (early < EARLY or way().length() > 0.5):
		feet = e - n * (R + 0.08)
		v = way() * 2.5
		ledge = {}
		under = room.floor_at(feet, R, feet.y + 0.05, near_)[1]
		to("stand")
# ---- the ladder
func _on_ladder(from_top: bool) -> void:
	var l: Array = room.spots.ladder
	drop()
	v = Vector3.ZERO
	curl = 0.0
	var first := feet
	feet = Vector3(float(l[0]) - 0.36, clampf(feet.y, 0.0, float(l[3]) - 0.55), float(l[1]))
	if from_top: feet.y = float(l[3]) - 0.55
	off_ = first - feet
	feet = first
	under = {}
	to("ladder")
	told.emit("ladder", null)
var off_ := Vector3.ZERO             # how far he still is from the rungs
func _ladder(dt: float) -> void:
	if off_ != Vector3.ZERO:
		var o := off_
		off_ = off_.move_toward(Vector3.ZERO, dt * 4.5)
		feet += off_ - o
		yaw = lerp_angle(yaw, -PI / 2.0, minf(1.0, dt * 15.0))
		return
	var l: Array = room.spots.ladder
	var w := way()
	var cam: float = wish.get("up", 0.0)
	var up := cam if absf(cam) > 0.3 else 0.0
	if absf(up) < 0.3 and absf(w.x) > 0.5: up = w.x
	feet.y += up * 2.3 * dt
	rung += up * 2.3 * dt
	yaw = lerp_angle(yaw, -PI / 2.0, minf(1.0, dt * 15.0))
	if early < EARLY:
		early = 9.0
		v = Vector3(-4.6, 7.0, 0)
		yaw = PI / 2.0
		rose = true
		no_hold = 0.2
		top_y = feet.y
		to("air")
		told.emit("kick", feet)
	elif wish.get("roll", false) or wish.get("hand", false) and t > 0.2:
		v = Vector3(-0.6, 0, 0)
		top_y = feet.y
		to("air")
	elif feet.y <= 0.0:
		feet.y = 0.0
		to("stand")
	elif feet.y >= float(l[3]) - 0.50 and up > 0.0:
		ledge = {box = room.floor_at(Vector3(float(l[0]) + 0.6, 0, float(l[1])), R, float(l[3]) + 0.1, room.solid())[1], n = Vector3.LEFT}
		ledge.at = Vector3(ledge.box.lo.x, float(l[3]), float(l[1])) - ledge.box.lo
		_up()
# ---- the heavy trolley
func grip(s: float) -> void:
	side = s                                                    # +1: he stands west of it and faces east
	slid = 0.0
	to("push")
	told.emit("grip", null)
func _push(dt: float) -> void:
	var b: Dictionary = room.trolley
	var d := Vector3(side, 0, 0)
	var w := way()
	var go := w.dot(d)
	yaw = lerp_angle(yaw, atan2(-d.x, -d.z), minf(1.0, dt * 14.0))
	var held: bool = wish.get("held", {}).get("hand", false)
	var x: float = (b.lo.x if side > 0.0 else b.hi.x) - side * (R + 0.18)
	var from_ := feet
	feet.x = move_toward(feet.x, x, dt * 6.0) if absf(feet.x - x) > 0.1 else x
	feet.z = lerpf(feet.z, clampf(feet.z, b.lo.z + 0.28, b.hi.z - 0.28), minf(1.0, dt * 8.0))
	feet = room.out_of(feet, R, TALL, 0.12, near_.filter(func (o: Dictionary) -> bool: return o != b), [])
	feet.y = room.floor_at(feet, R * 0.8, feet.y + 0.1, near_)[0]
	v = (feet - from_) / maxf(dt, 0.001)
	v = v.limit_length(2.5)
	if absf(feet.x - x) > 0.25 and t > 0.15: return to("stand")              # something is behind him
	var fast := 0.0
	if go > 0.3: fast = 1.9 * go
	elif go < -0.3 and held and room.free_at(feet - d * 0.07 + Vector3(0, 0.13, 0), R, TALL - 0.2, near_.filter(func (o: Dictionary) -> bool: return o != b)): fast = 1.4 * go
	b.v = move_toward(b.v, fast * side, dt * 9.0)
	if early < EARLY: return jump()
	if wish.get("roll", false) or go < -0.3 and not held or absf(w.dot(Vector3(0, 0, 1))) > 0.75 and not held or go < 0.2 and not held and t > 0.3: to("stand")
# ---- the hooks under the roof
func _hook(dt: float) -> void:
	var b: Vector3 = room.bar(hook)
	hook.v += Vector2(way().x, way().z) * 3.4 * dt
	feet = feet.lerp(b - Vector3(0, 1.17, 0), minf(1.0, dt * 24.0)) if t < 0.2 else b - Vector3(0, 1.17, 0)
	v = (hook.go as Vector3) + Vector3(hook.v.x, 0, hook.v.y) * 1.32
	face(way() if way().length() > 0.3 else hook.go, dt, 5.0)
	if t < 0.12: return
	if early < EARLY or wish.get("roll", false) or wish.get("hand", false):
		var hop := early < EARLY
		early = 9.0
		hook.load = null
		hook.rest = 0.7
		v = v * 1.0 + way() * 1.6 + Vector3(0, 7.8 if hop else 0.0, 0)
		rose = hop
		row = 0
		hook = {}
		no_hold = 0.1
		top_y = feet.y
		to("air")
		if hop: told.emit("jump", 1)
func _wait(dt: float) -> void:
	_ride(dt)
	v = v.move_toward(Vector3.ZERO, 30.0 * dt)
	var f: Array = room.floor_at(feet, R * 0.86, feet.y + STEP, near_)
	feet.y = maxf(f[0], feet.y - 5.0 * dt)
	under = f[1]
# ---- hands: pick up, throw, pull, ring
func reach_for() -> Array:                                        # [what, thing]: what the button would do now
	if not load_.is_empty(): return ["throw", load_]
	if state == "air":
		for h: Dictionary in room.hooks:
			if h.load == null and h.rest <= 0.0 and (room.bar(h) as Vector3).distance_to(feet + Vector3(0, 1.12, 0)) < 0.95: return ["hook", h]
	var best := {}
	var least := 9.0
	for o: Dictionary in room.things:
		if o.held or o.gone >= 0.0 or not o.hook.is_empty(): continue
		var d: Vector3 = o.p - feet
		if d.y > 1.0 or d.y < -0.75: continue
		d.y = 0.0
		var far: float = maxf(0.0, d.length() - o.r)
		if far > NEAR or d.normalized().dot(ahead()) < 0.15 and far > 0.12: continue
		far -= d.normalized().dot(ahead()) * 0.2 + (0.15 if o.kind == "parcel" else 0.0)
		if _covered(o): far += 1.0
		if far < least:
			least = far
			best = o
	if not best.is_empty() and least < 0.9: return ["take", best]
	if state != "stand": return []
	for q: Array in [["lever", room.spots.lever], ["bell", room.spots.bell]]:
		var p := Vector3(q[1][0], q[1][1], q[1][2])
		if absf(p.y - feet.y) < 1.3 and Vector2(p.x - feet.x, p.z - feet.z).length() < 1.05: return [q[0], p]
	var l: Array = room.spots.ladder
	if Vector2(float(l[0]) - feet.x, float(l[1]) - feet.z).length() < 0.85 and (feet.y < 0.3 and feet.x < float(l[0]) or absf(feet.y - float(l[3])) < 0.3): return ["ladder", l]
	var b: Dictionary = room.trolley
	if feet.y < 0.3 and absf(feet.z - (b.lo.z + b.hi.z) * 0.5) < 0.6:
		if absf(feet.x - b.lo.x) < 0.6 and feet.x < b.lo.x: return ["trolley", 1.0]
		if absf(feet.x - b.hi.x) < 0.6 and feet.x > b.hi.x: return ["trolley", -1.0]
	return []
func _covered(o: Dictionary) -> bool:
	for q: Dictionary in room.things: if q != o and not q.held and absf(q.p.y - o.p.y - o.h) < 0.08 and room.over(o.box, q.p, q.r * 0.7): return true
	return false
func _hands() -> void:
	var held: bool = wish.get("held", {}).get("hand", false)
	if wind >= 0.0:
		if load_.is_empty(): wind = -1.0
		elif not held: hurl()
		return
	# a hook in reach is caught by itself when he jumps at it
	if state == "air" and load_.is_empty() and no_hold <= 0.0:
		for h: Dictionary in room.hooks:
			if h.load == null and h.rest <= 0.0 and (room.bar(h) as Vector3).distance_to(feet + Vector3(0, 1.17, 0)) < 0.70:
				hook = h
				h.load = "hero"
				h.v += Vector2(v.x - h.go.x, v.z - h.go.z) * 0.55
				curl = 0.0
				under = {}
				to("hook")
				told.emit("grabbed", null)
				return
	if not wish.get("hand", false): return
	var q := reach_for()
	if q.is_empty(): return
	match q[0]:
		"throw": wind = 0.0
		"take": take(q[1])
		"lever":
			room.running = not room.running
			hand_t = 0.0
			hand_at = (q[1] as Vector3) + Vector3(0, 0.80, 0)
			face(hand_at - feet, 1.0)
			told.emit("lever", room.running)
		"bell":
			hand_t = 0.0
			hand_at = (q[1] as Vector3) + Vector3(0, 0.18, 0)
			face(hand_at - feet, 1.0)
			told.emit("ding", hand_at)
		"ladder": _on_ladder(feet.y > 1.0)
		"trolley": grip(q[1])
func take(o: Dictionary) -> void:
	load_ = o
	o.held = true
	o.calm = false
	o.v = Vector3.ZERO
	lift = 0.0
	lift_from = o.p
	face(o.p - feet, 1.0) if Vector2(o.p.x - feet.x, o.p.z - feet.z).length() > 0.2 else null
	told.emit("take", o)
# How it would fly if he let go now. A hook in front of him is aimed at.
func aim() -> Dictionary:
	var much := clampf((wind - 0.10) / 0.55, 0.0, 1.0)
	var p := arms_at() + Vector3(0, 0.42, 0)
	var go := ahead() * lerpf(3.4, 6.6, much) + Vector3(v.x, 0, v.z) * 0.5 + Vector3(0, lerpf(5.2, 9.3, much), 0)
	var best := 0.86
	if load_.get("kind", "") == "parcel" and much > 0.15:
		var m: Vector3 = room.mouth() - Vector3(0.15, load_.h * 0.5, 0)
		if feet.y > 3.0 and m.distance_to(p) < 5.5:                # near the chute it goes into the chute
			for tt: float in [0.45, 0.6, 0.75]:
				var need: Vector3 = (m - p) / tt + Vector3(0, room.FALL * 0.5 * tt, 0)
				var f := Vector3(need.x, 0, need.z)
				if f.normalized().dot(ahead()) > best:
					best = f.normalized().dot(ahead())
					go = need
		for h: Dictionary in room.hooks:
			if h.load != null: continue
			for tt: float in [0.50, 0.65, 0.80]:
				var w: Vector3 = room.on_path(h.s + room.LINE_SPEED * tt) - Vector3(0, room.LONG + load_.h - 0.05, 0)
				var need: Vector3 = (w - p) / tt + Vector3(0, room.FALL * 0.5 * tt, 0)
				var f := Vector3(need.x, 0, need.z)
				if need.length() > 13.0 or f.length() < 0.3: continue
				var same: float = f.normalized().dot(ahead())
				if same > best:
					best = same
					go = need
	if much > 0.15:                                              # a pan of the scale in front of him: onto it
		best = maxf(best, 0.93)
		for b: Dictionary in room.pans:
			var w := Vector3((b.lo.x + b.hi.x) * 0.5, b.hi.y + 0.04, (b.lo.z + b.hi.z) * 0.5)
			var tt := clampf(0.55 + (w.y - p.y) * 0.13 + Vector2(w.x - p.x, w.z - p.z).length() * 0.02, 0.45, 0.85)
			if w.y > p.y and Vector2(w.x - p.x, w.z - p.z).length() < 2.2: tt = 0.88          # close under it: steep
			var need: Vector3 = (w - p) / tt + Vector3(0, room.FALL * 0.5 * tt, 0)
			var f := Vector3(need.x, 0, need.z)
			if need.length() > 12.0 or f.length() * tt < 1.3 or need.y < 5.0: continue
			if f.normalized().dot(ahead()) > best:
				best = f.normalized().dot(ahead())
				go = need
	return {p = p, v = go}
func hurl() -> void:
	var a := aim()
	var o := load_
	load_ = {}
	wind = -1.0
	room.throw_(o, a.p, a.v)
	hand_t = -0.12
	actor.over("throw_ball", {from = 0.42, rate = 1.7, join = 0.06})
	sq = 0.08
	told.emit("throw", o)
func drop(loose := false) -> void:
	if load_.is_empty(): return
	var o := load_
	load_ = {}
	wind = -1.0
	room.throw_(o, arms_at() if lift > 0.6 else lift_from, ahead() * (0.9 if not loose else 0.2) + Vector3(v.x, 0, v.z) * 0.6 + Vector3(0, 0.3, 0))
	told.emit("drop", o)
func _arms(dt: float) -> void:
	if wind >= 0.0: wind += dt
	if load_.is_empty(): return
	lift = minf(1.0, lift + dt / 0.16)
	var o := load_
	var goal := arms_at()
	if wind >= 0.0: goal += Vector3(0, 0.16, 0) * smoothstep(0.0, 0.3, wind) - ahead() * 0.05 * smoothstep(0.0, 0.5, wind)
	o.p = lift_from.lerp(goal, smoothstep(0.0, 1.0, lift))
	if lift < 1.0: o.p.y += sin(lift * PI) * 0.12
	o.yaw = lerp_angle(o.yaw, yaw + PI, minf(1.0, dt * 16.0))
	o.spin = 0.0
	room._fit(o)
	o.box.move = Vector3.ZERO
	o.node.transform = Transform3D(Basis(Vector3.UP, o.yaw), o.p + Vector3(0, 0.012 * sin(clock * 22.0) * clampf(Vector2(v.x, v.z).length() / 3.0, 0.0, 1.0), 0))
# ---- how it looks
func _seat(hip_at: Vector3) -> Vector3: return hip_at - Vector3(0, Moves.hip_at(actor.clip, actor.time) * LEG, 0)
func _still(n: String, from_: float, join_: float) -> void: if actor.clip != n: actor.play(n, {from = from_, join = join_})
func _pace(go: Vector3) -> void:                                 # short legs, quick steps
	actor.roam(go, "idle", STEPS)
	var fast := Vector2(go.x, go.z).length()
	if fast < 0.12 or not actor.clip in STEPS: return
	var much: float = fast / (float(actor.info.speed) * LEG / 0.9)
	actor.warp = clampf(sqrt(much), 0.72, 1.36)
	actor.rate = clampf(much / actor.warp, 0.6, 2.7)
func _show(dt: float) -> void:
	var flat := Vector3(v.x, 0, v.z)
	var b := Basis(Vector3.UP, yaw)
	var at_ := feet
	var hands_full := not load_.is_empty()
	var a := actor
	a.reach = {}
	a.lean = a.lean.lerp(Vector2.ZERO, minf(1.0, dt * 10.0))
	a.sink = lerpf(a.sink, 0.0, minf(1.0, dt * 14.0))
	a.twist = lerpf(a.twist, 0.0, minf(1.0, dt * 12.0))
	a.rate = 1.0
	a.warp = 1.0
	fig.fist.l = 0.35
	fig.fist.r = 0.35
	var tilt_ := Basis()
	match state:
		"stand", "wait":
			var ride: Vector3 = flat
			var seen := b.inverse() * ride
			if state == "wait" and a.clip in ["very_happy", "wave_big", "flex"]: pass
			elif flat.length() > 0.12:
				idle_t = 0.0
				_pace(Vector3(-seen.x, 0, -seen.z))
				if hands_full and a.clip == "sprint": pass
			else:
				idle_t += dt
				if idle_t > 9.0 and not hands_full and wind < 0.0:
					if a.clip == "idle":
						fidget = (fidget + 1) % 3
						a.play(["yawn", "shrug", "wave_big"][fidget])
						a.then("idle")
						idle_t = -3.0
				elif not a.clip in ["yawn", "shrug", "wave_big"] or hands_full or idle_t < 0.5 and idle_t > 0.0: a.play("idle", {join = 0.12} if land_t < 0.2 else {})
			a.lean.x = lerpf(a.lean.x, clampf(flat.length() * 0.03, 0.0, 0.16) - (0.12 if hands_full else 0.0), minf(1.0, dt * 12.0))
			if grit > 0.0: a.lean.x = lerpf(a.lean.x, -0.35, minf(1.0, dt * 25.0))
			if land_t < 0.14: a.sink = lerpf(a.sink, 0.09, minf(1.0, dt * 40.0))
			if lift < 1.0 and hands_full: a.sink = 0.12 * sin(lift * PI)
		"air", "slam":
			if curl > 0.0 or state == "slam":
				_still("dive_roll", 0.70, 0.05)
				a.rate = 0.001
				if state == "slam" and t >= 0.20:
					a.play("slide", {join = 0.05})
					at_.y -= 0.02
			elif wall_t < 0.05 and v.y < 0.0 and way().dot(-wall_n) > 0.3 and not hands_full:
				_still("ladder_up", 0.3, 0.08)
				a.rate = 0.001
				yaw = lerp_angle(yaw, atan2(wall_n.x, wall_n.z), minf(1.0, dt * 16.0))
				at_ = _seat(feet + Vector3(0, 0.40, 0))
				var s := b.x
				for q: String in ["l", "r"]: a.reach[q] = [feet - wall_n * (R + 0.0) + Vector3(0, 1.02, 0) + s * (0.22 if q == "r" else -0.22), 1.0, null]
			elif v.y > 0.5 or t < 0.12:
				if a.clip != "leap": a.play("leap", {from = 0.52, join = 0.07, flip = row_t > 1.0 and luck()})
				a.rate = 0.35 if a.time < 0.72 else 0.001
				at_ -= Vector3(0, (Moves.hip_at("leap", a.time) - 0.95) * LEG, 0)
			else:
				a.play("jump_ninja_air", {join = 0.16})
				a.lean.x = lerpf(a.lean.x, -0.25, minf(1.0, dt * 8.0))
		"roll":
			_still("dive_roll", 0.70, 0.05)
			a.rate = 0.001
		"flat": a.play("idle", {join = 0.05})
		"hang", "climb":
			var n: Vector3 = ledge.n
			var e := _edge()
			var s := Vector3(-n.z, 0, n.x)
			fig.fist.l = 0.75
			fig.fist.r = 0.75
			var g := clampf(t / CLIMB, 0.0, 1.0)
			if state == "hang":
				a.play("ledge_hang" if slid == 0.0 else "ledge_right" if slid > 0.0 else "ledge_left")
				if slid != 0.0: a.rate = 1.9
				at_ = _seat(feet + Vector3(0, 0.40, 0) + n * 0.02)
			else:
				if a.clip != "ledge_up": a.play("ledge_up", {from = 0.35, join = 0.08})
				a.rate = 0.001
				a.time = lerpf(0.35, 1.95, g)
				at_ = _seat(feet + Vector3(0, lerpf(0.40, 0.335, g), 0))
			var on := 1.0 if state == "hang" else 1.0 - smoothstep(0.62, 0.85, g)
			var k := clampf(t / 0.08, 0.0, 1.0) if state == "hang" else on
			var w := 0.0
			if slid != 0.0 and state == "hang": w = sin(clock * 11.0)
			for q: String in ["l", "r"]:
				var x := 0.20 if q == "r" else -0.20
				a.reach[q] = [e + n * 0.045 - s * (x + w * 0.05 * signf(x)) + Vector3(0, 0.02 + maxf(0.0, w * signf(x)) * 0.05, 0), k, null]
		"ladder":
			_still("ladder_up", 0.3, 0.12)
			a.rate = 0.001
			var l: Array = room.spots.ladder
			at_ = _seat(feet + Vector3(0, 0.42, 0))
			fig.fist.l = 0.95
			fig.fist.r = 0.95
			for q: String in ["l", "r"]:
				var o := 0.0 if q == "l" else 0.5
				var x := -0.14 if q == "l" else 0.14
				a.reach[q] = [Vector3(float(l[0]) - 0.035, _rung(feet.y + 0.92, o), float(l[1]) + x), 1.0, null]
				a.foot[q] = Vector3(float(l[0]) - 0.13, _rung(feet.y + 0.02, o + 0.5) + 0.12, float(l[1]) + x * 0.75)
		"push":
			var go := v.dot(ahead())
			a.play("walk")                                       # upright: bent over, his head would be in the tabletop
			a.rate = clampf(go * 1.9, -2.6, 2.6)
			var b_: Dictionary = room.trolley
			var x: float = (b_.lo.x if side > 0.0 else b_.hi.x) - side * 0.10
			fig.fist.l = 0.8
			fig.fist.r = 0.8
			for q: String in ["l", "r"]: a.reach[q] = [Vector3(x, 0.79, feet.z + side * (0.20 if q == "r" else -0.20)), minf(1.0, t * 8.0), null]
		"hook":
			a.play("ledge_hang")
			var h_: Basis = hook.node.basis
			tilt_ = Basis(Quaternion(Vector3.UP, h_.y.normalized()))
			at_ = _seat(feet + Vector3(0, 0.50, 0)) - ahead() * 0.31
			var s := b.x
			fig.fist.l = 1.0
			fig.fist.r = 1.0
			for q: String in ["l", "r"]: a.reach[q] = [room.bar(hook) + h_.x * (0.17 if (q == "r") == (h_.x.dot(s) > 0.0) else -0.17), minf(1.0, t * 10.0), null]
	# arms round what he carries
	if hands_full and not state in ["hang", "climb", "ladder", "hook"]:
		var o := load_
		var s := b.x
		fig.fist.l = 0.25
		fig.fist.r = 0.25
		for q: String in ["l", "r"]:
			var g := 1.0 if q == "r" else -1.0
			a.reach[q] = [o.p + s * g * (o.r + 0.035) + Vector3(0, o.h * 0.36, 0) - ahead() * o.r * 0.25, 1.0, Quaternion(b * Basis(Vector3.UP, PI)) * Quaternion(Vector3.UP, -g * 1.35 if q == "l" else -g * 1.35)]
	elif hand_t < 0.34 and hand_t >= 0.0:
		a.reach.r = [hand_at, sin(clampf(hand_t / 0.34, 0.0, 1.0) * PI), null]
	if a.top == "throw_ball" and (a.top_time > 1.05 or hands_full or not state in ["stand", "air"]): a.over("", {join = 0.18})
	# stretch and squash, only with empty hands: they would slip off what they hold
	sq_v += (-sq * 420.0 - sq_v * 22.0) * dt
	sq = clampf(sq + sq_v * dt, -0.45, 0.5)
	var much := sq
	if state == "air" and not hands_full and curl == 0.0: much += clampf(absf(v.y) * 0.008, 0.0, 0.09)
	if state == "flat": much = lerpf(-0.86, -0.80, 0.5 + 0.5 * sin(clock * 9.0)) if t > 0.03 else -0.5
	if hands_full or state in ["hang", "climb", "ladder", "hook", "push"]: much *= 0.15
	var sy := 1.0 + much
	var sx := 1.0 / sqrt(maxf(sy, 0.35))
	var c := 0.50
	var body_ := Basis(Vector3.UP, PI)
	if curl > 0.0: fig.transform = Transform3D(Basis(Vector3.RIGHT, -spin_) * body_, Vector3(0, 0.36, 0) - Basis(Vector3.RIGHT, -spin_) * Vector3(0, 0.30, -0.05))
	else: fig.transform = Transform3D(Basis.from_scale(Vector3(sx, sy, sx)) * body_, Vector3.ZERO)
	global_transform = Transform3D(tilt_ * Basis(Vector3.UP, yaw), at_ if tilt_ == Basis() else (feet + Vector3(0, 1.17, 0)) + tilt_ * (at_ - feet - Vector3(0, 1.17, 0)))
	if fresh:
		fresh = false
		actor._pin = [null, null]
	_eyes(dt)
	step(dt)
	fig.finish(dt)
	for s: String in actor.fell: if state == "stand" and flat.length() > 0.8: told.emit("foot", actor.spot(actor.BALL_L if s == "l" else actor.BALL_R))
	if state == "stand" and actor.clip == "sprint":              # no foot is marked down in a sprint: count the half steps
		var h := int(actor.time / Moves.length("sprint") * 2.0)
		if h != half: told.emit("foot", feet)
		half = h
	if DisplayServer.get_name() != "headless" and Engine.get_process_frames() % 3 == 0: fig.light(room.around(feet + Vector3(0, 0.7, 0)))
var half := 0
var luck_ := RandomNumberGenerator.new()
func luck() -> bool: return luck_.randf() < 0.5
static func _rung(y: float, o: float) -> float:
	var u := y / 0.56 - o
	var k := floorf(u)
	return 0.28 + (k + smoothstep(0.35, 1.0, u - k) + o) * 0.56 - 0.28
func _eyes(dt: float) -> void:
	var a := actor
	var goal := Vector2.ZERO
	var see := Vector3.ZERO
	if glance != Vector3.ZERO: see = glance
	elif load_.is_empty() and state in ["stand", "air"]:
		var o: Dictionary = room.parcel()
		if o.gone < 0.0 and o.p.distance_to(feet) < 5.0: see = o.p + Vector3(0, 0.2, 0)
	if see != Vector3.ZERO:
		var d := Basis(Vector3.UP, yaw).inverse() * (see - feet - Vector3(0, 1.1, 0))
		var h := atan2(-d.x, -d.z)
		if absf(h) < 1.5: goal = Vector2(clampf(h, -0.8, 0.8), clampf(atan2(d.y, Vector2(d.x, d.z).length()), -0.5, 0.6))
	if state == "air" and v.y < -3.0: goal.y = -0.35
	a.look = a.look.lerp(goal, minf(1.0, dt * 8.0))
	fig.look = fig.look.lerp(Vector2(-goal.x, goal.y) * 0.35, minf(1.0, dt * 14.0))
	var br := 0.0
	var li := 0.0
	match state:
		"air": br = 0.7 if v.y > 0.0 else 0.35
		"push", "climb": br = -0.8
		"hang": br = -0.3 if slid != 0.0 else 0.3
		"slam": br = -1.0
		"flat": li = 0.0
		"wait": br = 0.8
	if wind >= 0.0: br = -0.7
	if not load_.is_empty() and load_.weight > 1.9: br = -0.6
	if a.clip == "yawn": li = 0.8
	if land_t < 0.15 and top_y - feet.y > 1.5: li = 0.8
	fig.brow = lerpf(fig.brow, br, minf(1.0, dt * 14.0))
	fig.tilt = lerpf(fig.tilt, 0.6 if state == "stand" and idle_t > 3.0 else 0.0, minf(1.0, dt * 5.0))
	fig.lid = lerpf(fig.lid, li, minf(1.0, dt * 18.0))
