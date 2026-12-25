extends "res://fighter.gd"
# You.
const EARLY := 0.28                # a press this much too early still counts
var wish := {}
var want := ""                     # what was pressed and has not happened yet
var want_t := 0.0
var aim := Vector3.ZERO            # where the right stick said to strike; zero: a button did it
var other := false
var chain := ""
var chain_t := 9.0
var guard_t := 9.0                 # since the guard went up
var guard_up := false
var parry_for := 0.20
var focus := 0.0                   # up to 3
var burning := 0.0
var might := 1.0
var lock: Node3D = null
var run_t := 0.0
var toss := {}
var gifts := {}                    # what the shrines gave
var streak := 0
func _init() -> void: stance = "brawl_idle"
func can_act() -> bool:
	match state:
		"stand", "guard": return true
		"blow": return actor.frame() >= float(actor.info.live[1]) + (1.0 if landed else 5.0)
		"dodge": return clock > long * 0.72
		"hurt": return clock > long * 0.8
		"rise": return clock > 0.95
	return false
func press(k: String) -> void:
	want = k
	want_t = EARLY
# Whom a blow goes to: where the stick points first, then who is near.
func pick(way: Vector3) -> Node3D:
	var best: Node3D = null
	var least := INF
	for f: Node3D in game.foes:
		if not f.alive() or f.state in ["down", "pair"] and f.state != "open" or not f.here: continue
		var d := to(f)
		var far := d.length()
		if far > 4.2: continue
		var bad := far
		if way.length() > 0.3: bad += (1.0 - d.normalized().dot(way.normalized())) * 3.2
		else: bad += (1.0 - d.normalized().dot(ahead())) * 0.9
		if f == lock and way.length() < 0.3: bad -= 1.6
		if bad < least:
			least = bad
			best = f
	return best
# Whom the right stick means: only somebody who really is that way.
func pick_way(way: Vector3) -> Node3D:
	var best: Node3D = null
	var least := INF
	for f: Node3D in game.foes:
		if not f.alive() or f.state in ["down", "pair"] or not f.here: continue
		var d := to(f)
		var far := d.length()
		if far > 4.4: continue
		var s := d.normalized().dot(way)
		if s < (0.25 if far < 1.6 else 0.6): continue
		var bad := far + (1.0 - s) * 4.0
		if bad < least:
			least = bad
			best = f
	return best
# The first blow at somebody new: made for where they stand, so nobody has to be faced first.
func first(foe: Node3D, way: Vector3) -> String:
	var far: float = to(foe).length() if foe else 1.2
	if foe and far > 2.7: return "leap"
	if foe and far > 1.9: return "reach"
	var a := absf(wrapf(turned(to(foe) if foe else way) - yaw, -PI, PI))
	if a > 2.1: return "whirl" if far < 1.15 else "heel"
	if a > 0.95:
		other = not other
		return "swat" if other or far < 0.95 else "snap"
	return ""
func think(dt: float) -> void:
	guard_t += dt
	chain_t += dt
	burning = maxf(0.0, burning - dt)
	want_t -= dt
	if want_t <= 0.0: want = ""
	for k: String in ["light", "heavy", "dodge", "take", "focus", "use"]: if wish.get(k, false):
		press(k)
		aim = Vector3.ZERO
	if wish.has("hit"):
		press("heavy" if wish.hard else "light")
		aim = wish.hit
	var way: Vector3 = wish.get("way", Vector3.ZERO)
	var hold_guard: bool = wish.get("guard", false)
	if hold_guard and not guard_up: if state in ["stand", "guard", "dodge", "hurt"] or can_act(): guard_t = 0.0
	guard_up = hold_guard
	if chain_t > 0.75 and state != "blow": chain = ""
	if want != "" and can_act(): act(way)
	if state == "guard" and not hold_guard: stand()
	elif hold_guard and state != "guard" and can_act() and want == "" and (state != "blow" or clock > 0.1):
		loose()
		enter("guard")
	if state in ["stand", "guard"]: walk(way, dt)
	elif state == "blow":
		vel = vel.move_toward(Vector3.ZERO, dt * 14.0)
		if face and is_instance_valid(face) and not landed: turn_to(face.position, 26.0 if aim != Vector3.ZERO else 13.0, dt)
		if actor.may_leave() and want == "" and way.length() > 0.4 and not hold_guard: stand()
	else: vel = vel.move_toward(Vector3.ZERO, dt * 12.0)
	if state == "dodge" and face and is_instance_valid(face): turn_to(face.position, 9.0, dt)
func walk(way: Vector3, dt: float) -> void:
	var near := game.nearest(self, 5.5) as Node3D
	ready_ = near != null
	face = lock if lock and is_instance_valid(lock) and lock.alive() else near
	var fast := 4.7
	if state == "guard": fast = 1.5
	elif lock: fast = 3.0
	elif wish.get("run", false): fast = 5.8
	elif ready_: fast = 3.9
	var goal := way * fast
	vel = vel.move_toward(goal, dt * (26.0 if goal.length() > vel.length() else 30.0))
	run_t = run_t + dt if vel.length() > 3.6 and way.length() > 0.8 else 0.0
	var watch := face != null and (lock != null or state == "guard" or vel.length() < 1.0 or way.dot(to(face).normalized()) < -0.35 and vel.length() < 3.2)
	if watch: turn_to(face.position, 12.0, dt)
	elif vel.length() > 0.4: yaw = rotate_toward(yaw, turned(vel), dt * 14.0)
func act(way: Vector3) -> void:
	var k := want
	want = ""
	match k:
		"light", "heavy":
			var by_stick := aim != Vector3.ZERO
			if by_stick: way = aim
			var foe := pick_way(aim) if by_stick else pick(way)
			var c := "l" if k == "light" else "h"
			var n := ""
			if held != "" and held_left <= 0: drop_broken()
			var table: Dictionary = Blows.CHAIN if held == "" else Blows.ARMED[way_held()]
			if chain_t > 0.75: chain = ""
			if by_stick:
				game.aim.show_(foe, aim)
				if held == "" and k == "light":
					n = first(foe, aim)
					if n != "": chain = ""
			if held == "" and chain == "" and k == "heavy":
				var t := to(foe) if foe else ahead()
				var s := way.dot(t.normalized())
				if run_t > 0.35 and s > 0.5 and (foe == null or t.length() > 1.5): n = "fly"
				elif s > 0.7 and (foe == null or t.length() > 1.3): n = "lunge"
				elif s < -0.6 and foe: n = "front"
			if n == "":
				if not table.has(chain + c): chain = ""
				n = table[chain + c]
			chain += c
			run_t = 0.0
			chain_t = 0.0
			if foe: turn_to(foe.position, 60.0, 0.03)
			elif way.length() > 0.3: yaw = turned(way)
			strike(n, 1.0, foe)
			chosen = by_stick
			if foe == null: face = null
			game.swung(self)
		"dodge":
			var d := way if way.length() > 0.3 else -ahead()
			chain = ""
			slip(d.normalized(), 1.75 if gifts.has("feather") else 1.45)
		"take": game.throw_or_push(self, way)
		"focus":
			if focus >= 1.0:
				focus -= 1.0
				var foe := pick(way)
				if foe: turn_to(foe.position, 60.0, 0.05)
				strike("palm", 1.0, foe)
				safe = 0.45
				game.palm(self)
			else: game.sounds.play("no", -10.0)
		"use": game.use(self, way)
func slip(d: Vector3, far: float) -> void:
	loose()
	vel = Vector3.ZERO
	enter("dodge", 0.36)
	safe = maxf(safe, 0.26)
	actor.play(stance if ready_ else "idle", {join = 0.12})
	steps.go(actor, d * far, 0.33, 0.09)
	var l := d.rotated(Vector3.UP, -yaw)
	bend_v += Vector3(-l.z * 4.0, -l.x * 4.0, -l.x * 2.0)
	game.sounds.at("slip", position, -8.0)
func drop_broken() -> void:
	game.shatter(self)
	lose()
func tick(dt: float) -> void:
	if state == "dodge": actor.sink = 0.13 * sin(PI * clampf(clock / maxf(long, 0.01), 0.0, 1.0))
	else: actor.sink = move_toward(actor.sink, 0.04 if state == "guard" else 0.0, dt * 0.8)
	super(dt)
