extends CharacterBody3D
# One who walks, jumps, rolls and strikes: the player and, with a mind instead of hands, every foe. Rules only, sixty times a second; figure.gd shows it.
# Every number comes from play/data. t is the time in the present state, in seconds since the press.
const Moves := preload("moves.gd")
const Orders := preload("orders.gd")
const Figure := preload("figure.gd")
const Blade := preload("blade.gd")
const Pain := preload("pain.gd")
const Bow := preload("bow.gd")
const Flask := preload("flask.gd")
const NEAR := 0.0001
const WORLD := 1; const BODIES := 2          # collision layers

var feel: Dictionary = Moves.feel
var events: Node; var orders := Orders.new(); var figure: Figure; var mates: Array = []          # everybody who can be hit, me too
var weapon := "great"; var bag: Array = []; var swap := {}; var half := 0.35; var steady := false; var turning := 14.0          # carried weapons; steady: small and large blows do not stop his own
var tall := 1.8; var body := ""; var foes_awake := false
var state := "ground"; var t := 0.0; var yaw := 0.0; var pace := 0.0          # looks to yaw; pace: metres a second on the ground
var health := 100.0; var health_all := 100.0; var breath := 100.0; var breath_wait := 0.0; var stance := 0.0; var stance_all := 65.0; var stance_wait := 0.0
var stop := 0                                # ticks of standing still after a hit
var sprinting := false; var skid := false; var facing := false; var pivot := 0.0; var pivot_way := Vector3.ZERO
var blow := {}; var blow_id := ""; var held := 0.0; var aim := 0.0; var whoosh := false; var cutting := false; var hurt_now := {}; var walled := false
var reach := 1.0          # of the way of this blow: a leap goes as far as the foe is, decided when it begins
var fall_t := -1.0; var strike_t := -1.0          # in the air: when it touched the ground, when the falling cut began
var speed_up := 0.0; var apex := 0.0; var take_off := 0.0; var jumped := false; var landed_ago := 9.0
var roll := {}; var roll_way := Vector3.ZERO; var rolled_ago := 9.0
var push := Vector3.ZERO; var push_line := PackedFloat32Array(); var react := {}; var counter := 0.0; var guard_t := 0.0; var guard_open := 0.0
var last_blade: Array = []; var ticks := 0
var bow := Bow.new(); var flights: Node3D; var circles: Node3D; var flask := Flask.new()          # shooting; the arrows of the arena, what runs over its floor (wave.gd)
var unmoved := false; var kneels := false; var stance_mend := 0.0; var stance_rest := 0.0          # a boss: only a broken stance stops him, then he kneels and stands up again; his own mending (0: as everybody)

func build(events_: Node, at: Vector3, yaw_: float, body_ := "", weapon_ := "great", size := 1.0) -> void:
	flask.who = self; flask.left = feel.flask.sips; bow.who = self; bow.arrows = feel.bow.start; events = events_; position = at; yaw = yaw_; body = body_; weapon = weapon_; tall = 1.8 * size; half = 0.35 * size; turning = feel.walk.turn_locked; apex = at.y
	collision_layer = BODIES; collision_mask = WORLD | BODIES; floor_max_angle = deg_to_rad(feel.walk.slope); floor_snap_length = 0.35; safe_margin = 0.005
	var c := CollisionShape3D.new(); var s := CapsuleShape3D.new(); s.radius = half; s.height = tall; c.shape = s; c.position.y = tall / 2; add_child(c)
	figure = Figure.new(); add_child(figure); figure.build(self)

func forward() -> Vector3: return Vector3(sin(yaw), 0, cos(yaw))
func open_one() -> Node3D:          # somebody fallen open, near and in front: the deep blow is for him
	for m: Node3D in mates:
		if m != self and m.state == "open" and m.alive():
			var to: Vector3 = m.global_position - global_position; if to.length() < feel.stance.near + m.half and to.normalized().dot(forward()) > 0.3: return m
	return null
# As new, at a place. away: not there at all until called.
func fresh(at: Vector3, yaw_: float) -> void:
	end_cut(); position = at; yaw = yaw_; velocity = Vector3.ZERO; pace = 0.0; health = health_all; breath = feel.breath.all; breath_wait = 0.0; stance = 0.0; stop = 0; guard_t = 0.0; guard_open = 0.0; counter = 0.0; pivot = 0.0; sprinting = false
	apex = at.y; speed_up = 0.0; jumped = false; blow = {}; blow_id = ""; react = {}; swap = {}; orders.forget(); orders.way = Vector3.ZERO; go("ground"); bow.fresh(); flask.fresh(); figure.again(); visible = true; collision_layer = BODIES; set_physics_process(true); figure.set_process(true)
func away() -> void: fresh(position, yaw); go("away"); visible = false; collision_layer = 0; set_physics_process(false); figure.set_process(false)
func in_air() -> bool: return state == "air" or state == "blow" and blow.get("air", false) and fall_t < 0.0
func table() -> Dictionary: return Moves.weapons[weapon] if weapon != "" else {}
func safe() -> bool: return state == "roll" and t < roll.safe - NEAR or state in ["down", "dead", "away"] or state == "rise" and not kneels or state == "blow" and blow.get("sure", false)
func alive() -> bool: return health > 0.0 and state != "away"
func foe() -> Node3D: return orders.foe if is_instance_valid(orders.foe) else null

func _physics_process(dt: float) -> void:
	ticks += 1; if stop == 0 and not (state == "blow" and changes()): orders.tick(dt, feel.press.kept_blow if orders.pressed in ["light", "heavy"] else feel.press.kept)          # what is pressed in a hit stop is kept until it is over, another weapon to the end of the blow
	if stop > 0: stop -= 1; figure.still(); return
	t += dt; landed_ago += dt; rolled_ago += dt; counter = maxf(0.0, counter - dt); guard_open = maxf(0.0, guard_open - dt)
	mend(dt); bow.tick(dt); flask.tick(dt); act(); if not swap.is_empty(): change(dt)
	match state:
		"ground": walk(dt)
		"air": fly(dt)
		"roll": tumble(dt)
		"blow": strike(dt)
		"land": brake(dt); if t >= feel.jump.land - NEAR: go("ground")
		"hurt", "down", "rise", "open", "dead": Pain.reel(self, dt)
	figure.tick(dt)
	if state == "blow": sweep()

func go(to: String) -> void: state = to; t = 0.0; if to != "ground": bow.drop(); flask.drop()

# ---- Breath and stance
func mend(dt: float) -> void:
	breath_wait -= dt; stance_wait -= dt; var guarding := guard_t > 0.0
	if sprinting and foes_awake: spend(feel.breath.sprint * dt, true)
	elif breath_wait <= 0.0: breath = minf(feel.breath.all, breath + (feel.breath.back_guard if guarding else feel.breath.back) * dt)
	if stance_wait <= 0.0 and state != "open": stance = maxf(0.0, stance - (stance_mend if stance_mend > 0.0 else float(feel.stance.mend)) * dt)
func spend(much: float, slowly := false) -> void:
	breath = maxf(feel.breath.lowest, breath - much); breath_wait = maxf(breath_wait, feel.breath.wait_empty if breath <= 0.0 and not slowly else feel.breath.wait)

# ---- What was pressed, and whether it may happen now
func act() -> void:
	if not alive(): return
	var p := orders.pressed
	if state == "blow" and t < feel.press.mind and p == "roll" and not blow.get("air", false): start_roll(); return          # a change of mind
	if p == "drink" and swap.is_empty() and may("out"): flask.begin(); return
	if p == "" or breath <= 0.0: return
	match p:
		"roll": if may("out"): start_roll()
		"jump":
			if state == "air" and not jumped and t < feel.jump.after_edge - NEAR: start_jump(true)
			elif may("out") and (landed_ago > dt_near() or orders.age <= feel.jump.before_land): start_jump(false)
		"light", "heavy" when bow.has(): if swap.is_empty() and may("next"): bow.press(p)
		"light", "heavy": if weapon != "" and swap.is_empty() and may("next"): start_blow(choose(p))
		"drink": pass
		_:
			if changes():
				if state == "ground" and bow.allows("out") and flask.allows("out") or may("out"): take_up(p)
			elif table().get("first", {}).has(p) and may("next"): start_blow(table().first[p])
func changes() -> bool: return orders.pressed != "" and (orders.pressed == "next" or orders.pressed in bag)
func may_rise() -> bool: return bag.size() > 0 and t >= feel.react.up_after and orders.pressed in ["roll", "jump"]
# Another weapon: over the shoulder with one, back with the other. No blow meanwhile; walking, rolling and jumping go on.
func take_up(p: String) -> void:
	orders.forget(); if p == "next": p = bag[(bag.find(weapon) + 1) % bag.size()]
	if p != weapon and swap.is_empty(): swap = {to = p, t = 0.0}; guard_t = 0.0; if state == "blow": end_cut(); go("ground"); blow = {}; blow_id = ""
func change(dt: float) -> void:
	swap.t += dt
	if swap.has("to") and swap.t >= feel.change.at - NEAR: weapon = swap.to; swap.erase("to"); swap.done = true; events.armed.emit(self, weapon)
	if swap.t >= feel.change.all - NEAR: swap = {}
func dt_near() -> float: return 0.02
func since() -> float: return t - held          # of the blow, without the time it was held at the top
func may(what: String) -> bool:
	match state:
		"ground": return guard_open <= 0.0 and bow.allows(what) and flask.allows(what)
		"air": return what == "next" and t > feel.jump.squat + NEAR
		"land": return what == "out" and t >= feel.jump.land_roll - NEAR and orders.pressed == "roll"
		"roll": return t >= roll.out - NEAR
		"blow":
			if blow.get("air", false): return fall_t >= 0.0 and t >= fall_t + blow[what] - NEAR and not cutting
			return since() >= blow[what] - NEAR
	return false
func choose(p: String) -> String:
	var first: Dictionary = table().first
	if state == "air": return first["air_" + p]
	if p == "light" and first.has("deep") and open_one() != null: return first.deep
	if state == "blow": return blow.then[p]
	if p == "heavy" and counter > 0.0: return first.counter
	if sprinting or state == "ground" and pace > lerpf(feel.walk.run, feel.walk.sprint, 0.6): return first.sprint
	if p == "light" and (state == "roll" or rolled_ago < roll.get("chain", 0.0)): return first.roll
	return first[p]

# ---- Walking
func brake(dt: float) -> void: pace = move_toward(pace, 0.0, feel.walk.run / feel.walk.stop * dt); step(velocity.normalized() * pace if pace > 0.0 else Vector3.ZERO, dt)
func toward(angle: float, rate: float, dt: float) -> void: yaw = rotate_toward(yaw, angle, rate * dt)
func walk(dt: float) -> void:
	var w: Dictionary = feel.walk; var much := minf(1.0, orders.way.length()); var way := orders.way.normalized() if much > 0.05 else Vector3.ZERO; var eyes := foe()
	var guarding := orders.guard and weapon != "" and not bow.has() and swap.is_empty() and guard_open <= 0.0 and not orders.sprint and not flask.on; guard_t = guard_t + dt if guarding else 0.0
	sprinting = orders.sprint and not bow.raised() and not flask.on and way != Vector3.ZERO and (breath > 0.0 and (sprinting or breath > 10.0) or not foes_awake)
	var want: float = 0.0 if way == Vector3.ZERO else w.sprint if sprinting else w.guard if guarding else w.walk if much < w.walk_stick else w.run
	if guard_open > 0.0: want = 0.0
	if flask.on: want = minf(want, feel.flask.walk)
	if bow.raised():          # the body looks along the arrow, the legs go anywhere
		toward(atan2(bow.dir.x, bow.dir.z), feel.bow.turn, dt); want = minf(want, feel.bow.walk); var over := (velocity * Vector3(1, 0, 1)).move_toward(way * want, (w.run / w.start if want > pace else w.run / w.stop) * dt); pace = over.length(); step(over, dt); return
	if eyes and not sprinting:          # eyes on the foe, the legs go anywhere
		var to := eyes.global_position - global_position; toward(atan2(to.x, to.z), turning, dt)
		if want > 0.0:
			var l := way.rotated(Vector3.UP, -yaw); var most := Vector2(w.side, w.back if l.z < 0 else w.run); want = minf(want, 1.0 / sqrt(pow(l.x / most.x, 2) + pow(l.z / most.y, 2)))
		var flat := velocity * Vector3(1, 0, 1); flat = flat.move_toward(way * want, (w.run / w.start if want > 0.0 else w.run / w.stop) * dt); pace = flat.length(); step(flat, dt); return
	if pivot > 0.0:          # turning round at a run: brake, turn, off again
		pivot -= dt; toward(atan2(pivot_way.x, pivot_way.z), PI / w.pivot, dt); var half: float = w.pivot / 2
		if pivot > half: pace = move_toward(pace, 0.0, w.sprint / half * dt); step(velocity.normalized() * pace, dt)
		else: pace = move_toward(pace, want, w.run / half * dt); step(pivot_way * pace, dt)
		return
	if way != Vector3.ZERO:
		var angle := atan2(way.x, way.z); var off := absf(angle_difference(yaw, angle))
		if pace > w.pivot_from and off > w.pivot_angle: pivot = w.pivot; pivot_way = way; walk(dt); return
		facing = pace < w.standing or facing and off > 0.1          # begun standing: turned round at once, before he is on his way
		toward(angle, w.turn_standing if facing else w.turn_sprint if sprinting else w.turn, dt)
	var rate: float = w.run / w.start
	if want > w.run and pace >= w.run: rate = (w.sprint - w.run) / w.sprint_start
	elif want < pace: skid = skid or pace > w.run + 0.2; rate = w.sprint / w.sprint_stop if skid else w.run / w.stop
	if want >= pace: skid = false
	pace = move_toward(pace, want, rate * dt); step(forward() * pace, dt)

# One step on the ground: over small steps, down with stairs and slopes, off an edge into the air.
func step(flat: Vector3, dt: float) -> void:
	velocity = Vector3(flat.x, 0, flat.z); var was := position
	if flat.length() > 0.1 and is_on_floor(): climb(flat * dt)
	velocity.y = -1.0; move_and_slide()
	velocity = Vector3(flat.x, 0, flat.z)
	if is_on_floor(): apex = position.y; return
	if state == "ground" or state == "roll" and t > roll.out or state == "blow" and t > all_of():
		go("air"); take_off = flat.length(); speed_up = 0.0; apex = was.y; jumped = false; guard_t = 0.0
	else: speed_up = 0.0; velocity.y = -4.0; move_and_slide(); velocity.y = 0.0
func climb(way: Vector3) -> void:
	var ahead := way + way.normalized() * 0.05; var up := Vector3.UP * float(feel.walk.step)
	if not test_move(transform, ahead): return
	if test_move(transform, up) or test_move(transform.translated(up), ahead): return
	var down := KinematicCollision3D.new()
	if test_move(transform.translated(up + ahead), -up, down) and down.get_normal().angle_to(Vector3.UP) < floor_max_angle: position.y += up.y + down.get_travel().y

# ---- In the air
func start_jump(late: bool) -> void:
	orders.forget(); spend(feel.breath.jump); go("air"); jumped = true; take_off = Vector2(velocity.x, velocity.z).length(); sprinting = false; pivot = 0.0; guard_t = 0.0
	if orders.way.length() > 0.05 and take_off > 0.5 and not foe(): var w := orders.way.normalized(); yaw = rotate_toward(yaw, atan2(w.x, w.z), 0.6); velocity = forward() * take_off
	speed_up = feel.jump.speed; apex = position.y
	if late: t = feel.jump.squat
	events.jumped.emit(self)
func fly(dt: float) -> void:
	if state == "air" and jumped and t < feel.jump.squat - NEAR: step(velocity, dt); return          # t of a blow counts from its own press
	var j: Dictionary = feel.jump; var flat := velocity * Vector3(1, 0, 1)
	flat += orders.way * float(j.control) * dt; flat = flat.limit_length(maxf(take_off, j.least))
	if foe() and state == "air": var to := foe().global_position - global_position; toward(atan2(to.x, to.z), feel.walk.turn_locked, dt)
	var was := speed_up; speed_up -= (j.up if speed_up > 0.0 else j.down) * dt
	velocity = Vector3(flat.x, (was + speed_up) / 2, flat.z); var before := position.y; move_and_slide(); apex = maxf(apex, position.y)
	if is_on_ceiling(): speed_up = minf(speed_up, 0.0)
	var real := get_real_velocity(); velocity = Vector3(real.x, 0, real.z).limit_length(flat.length()) if flat.length() > 0.01 else Vector3.ZERO
	if speed_up <= 0.0 and (is_on_floor() or test_move(transform, Vector3.DOWN * 0.01)) or speed_up < -3.0 and absf(position.y - before) < 0.0005: touch()
	elif position.y < -30.0: health = 0.0; events.fell.emit(self)
func touch() -> void:
	var fell := apex - position.y; var j: Dictionary = feel.jump; pace = Vector2(velocity.x, velocity.z).length(); landed_ago = 0.0; speed_up = 0.0; apex = position.y; jumped = false
	events.landed.emit(fell); figure.dip(fell)
	if fell >= j.hard: suffer(health_all * remap(minf(fell, j.death), j.hard, j.death, j.hard_part, 1.0))
	if state == "blow":          # the falling blow drives him into the ground: no way left
		fall_t = t; if blow.get("falls", false): pace = 0.0; velocity = Vector3.ZERO
		return
	if fell >= j.soft: go("land")
	else:
		go("ground"); if pace > 0.3 and not foe(): yaw = rotate_toward(yaw, atan2(velocity.x, velocity.z), 0.5)

# ---- Roll and step back
func start_roll() -> void:
	orders.forget(); sprinting = false; pivot = 0.0; guard_t = 0.0; end_cut(); var back := orders.way.length() < 0.05; roll = feel.backstep if back else feel.roll
	roll_way = forward() if back else orders.way.normalized(); if not back: yaw = atan2(roll_way.x, roll_way.z)
	spend(roll.breath); go("roll"); pace = 0.0; figure.begin(roll.clip, 0.06); events.rolled.emit(self, back)
func tumble(dt: float) -> void:
	var line: PackedFloat32Array = figure.line(roll.clip); var at := func(x: float) -> float: return Moves.along(line, roll.clip_from, roll.clip_to, lerpf(roll.clip_from, roll.clip_to, minf(1.0, x / roll.all)))
	step(roll_way * float(roll.way) * (at.call(t) - at.call(t - dt)) / dt, dt)
	if state == "roll" and t >= roll.all - NEAR:
		rolled_ago = 0.0; go("ground"); pace = minf(feel.walk.run, orders.way.length() * feel.walk.run) * 0.7 if roll.way > 0 else 0.0; velocity = roll_way * pace

# ---- Blows
func all_of() -> float: return (fall_t if fall_t >= 0.0 else t + 9.0) + blow.recovery if blow.get("air", false) else Moves.all(blow)
func start_blow(id: String) -> void:
	var was := state; var moving := velocity * Vector3(1, 0, 1); end_cut(); orders.forget(); blow_id = id; blow = Moves.blow(weapon, id); spend(blow.breath); sprinting = false; pivot = 0.0; guard_t = 0.0; counter = 0.0
	var pushing := jumped; go("blow"); held = 0.0; whoosh = false; hurt_now = {}; walled = false; strike_t = -1.0; fall_t = -1.0; last_blade = []; aim = yaw
	if was != "air": velocity = moving
	jumped = pushing
	if orders.way.length() > 0.05: aim = atan2(orders.way.x, orders.way.z)
	if foe(): var to := foe().global_position - global_position; aim = atan2(to.x, to.z)
	if blow.get("sure", false) and open_one(): var to := open_one().global_position - global_position; aim = atan2(to.x, to.z); yaw = aim
	reach = 1.0; measure(open_one() if blow.get("sure", false) else foe())
	if blow.has("poise"): events.readied.emit(self, weapon, id, blow.strength)
	figure.begin(blow.anim, 0.08 if was == "air" else 0.12, blow.get("upper", false))
func measure(whom: Node3D) -> void: if blow.has("near") and whom: reach = clampf((whom.global_position.distance_to(global_position) - float(blow.near)) / float(blow.way), blow.get("least", 0.1), 1.0)
func clip_time() -> float:
	if not blow.get("falls", false): return Moves.clip_at(blow, since())
	var c: Array = blow.clip          # the falling blow: held above the head until the ground is near
	if strike_t < 0.0: return lerpf(c[0], c[1], clampf(t / blow.windup, 0.0, 1.0))
	return Moves.clip_at(blow, blow.windup + t - strike_t) if t < strike_t + blow.active else Moves.clip_at(blow, blow.windup + blow.active + maxf(0.0, t - maxf(fall_t, strike_t + blow.active)))
func strike(dt: float) -> void:
	var air: bool = blow.get("air", false); var falls: bool = blow.get("falls", false)
	var waits := false
	if blow.has("hold") and held < blow.hold.most and since() >= blow.hold.at - NEAR and orders.heavy:          # held at the top
		held += dt; waits = true
		if held >= blow.hold.most - NEAR: blow_id = blow.hold.full; blow = Moves.blow(weapon, blow_id); held = 0.0
	var x := since()
	if not air or fall_t < 0.0: turn(dt, x)
	if air and fall_t < 0.0: fly(dt)
	else:
		var line := figure.line(blow.anim); var part := Moves.way_at(blow, x, line) - Moves.way_at(blow, x - dt, line) if not air and not waits else 0.0
		pace = move_toward(pace, 0.0, feel.walk.run / feel.blow.carry * dt); var flat := velocity.normalized() * pace + forward() * room(float(blow.way) * part * reach) / dt; var kept := velocity.normalized() * pace; step(flat, dt); velocity = kept
	if state != "blow": return
	if falls and strike_t < 0.0 and t >= blow.windup - NEAR and (fall_t >= 0.0 or reaches_ground(0.10)): strike_t = t
	var on: bool = strike_t >= 0.0 and t < strike_t + blow.active - NEAR if falls else Moves.active(blow, x)
	if not whoosh and (strike_t >= 0.0 if falls else x >= blow.windup - feel.blow.whoosh - NEAR): whoosh = true; events.swung.emit(self, weapon, blow_id, blow.strength)
	if on != cutting:
		cutting = on; events.cut.emit(self, blow_id, on)
		if on and blow.has("wave"): circles.send(self, blow.wave, hurt_now)
	if t >= all_of() + held - NEAR: go("ground"); blow = {}; blow_id = ""
func end_cut() -> void: if cutting: cutting = false; events.cut.emit(self, blow_id, false)
func reaches_ground(within: float) -> bool:
	var way := maxf(0.0, -speed_up * within + 0.5 * feel.jump.down * within * within); return speed_up <= 0.0 and test_move(transform, Vector3.DOWN * way)
func turn(dt: float, x: float) -> void:
	if cutting or x >= blow.windup - blow.get("fixed", 0.0) - NEAR: return          # fixed: so long before the cut he no longer turns (foes: time to step aside)
	if foe():
		var to := foe().global_position - global_position; aim = atan2(to.x, to.z) + deg_to_rad(blow.get("aside", 0.0)); if blow.has("track") and x < (blow.step[0] if blow.has("step") else blow.windup * 0.4): measure(foe())          # how far he goes is decided when he sets out
	elif orders.way.length() > 0.05: aim = atan2(orders.way.x, orders.way.z)
	if blow.has("track"): toward(aim, deg_to_rad(blow.track), dt); return
	toward(aim, deg_to_rad(feel.blow.turn if x < blow.windup * feel.blow.turn_part else feel.blow.turn_after), dt)
# As far as it may go without pushing through somebody.
func room(way: float) -> float:
	if way <= 0.0: return way
	for m: Node3D in mates:
		if m == self or not m.alive(): continue
		var to: Vector3 = m.global_position - global_position; to.y = 0; var ahead := to.dot(forward()); var beside := (to - forward() * ahead).length()
		if ahead > 0.0 and beside < half + m.half and absf(m.global_position.y - global_position.y) < 1.5: way = clampf(ahead - m.half - float(blow.get("close", feel.blow.distance)), 0.0, way)
	return way

# ---- The blade that is seen is the blade that hits
func sweep() -> void:
	var now := figure.blade()
	if cutting and last_blade.size() > 0 and not blow.get("bare", false):          # bare: no blade in it, only what runs out from him
		var found := []
		for m: Node3D in mates:
			if m == self or hurt_now.has(m) or not m.alive(): continue
			var h := Blade.sweep(last_blade, now, m.figure.capsules())
			if not h.is_empty() and not (blow.get("low", false) and m.feet_up() > 0.35): h.whom = m; found.append(h)
		found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.part < b.part)
		for h: Dictionary in found:
			var ray := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * tall * 0.67, h.place, WORLD)
			if get_world_3d().direct_space_state.intersect_ray(ray).is_empty(): land_on(h)
		if not walled:
			var ray := PhysicsRayQueryParameters3D.create(now[0], now[2], WORLD); var r := get_world_3d().direct_space_state.intersect_ray(ray)
			if not r.is_empty(): walled = true; events.hit.emit("stone", blow.strength, r.position, (now[2] - last_blade[2]).normalized())
	last_blade = now
func feet_up() -> float: return position.y - ground_below() if in_air() else 0.0
func ground_below() -> float:
	var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.3, global_position + Vector3.DOWN * 40, WORLD)); return r.position.y if not r.is_empty() else -40.0
func land_on(h: Dictionary) -> void:
	var first := hurt_now.is_empty(); hurt_now[h.whom] = true
	var info := {by = self, damage = table().damage * float(blow.damage), stance = float(blow.stance), strength = blow.strength, place = h.place, direction = h.direction, unguardable = blow.get("unguardable", false), sure = blow.get("sure", false), seconds = blow.stop if first else feel.stop.more}
	var seconds: float = h.whom.receive(info)
	if seconds < 0.0: hurt_now.erase(h.whom); return
	if first: stop = roundi(seconds * 60.0)
	events.struck.emit(self, h.whom, info.damage, seconds)
func receive(h: Dictionary) -> float: return Pain.receive(self, h)
func kind() -> String: return "steel"
func suffer(much: float) -> void: health = maxf(0.0, health - much)

