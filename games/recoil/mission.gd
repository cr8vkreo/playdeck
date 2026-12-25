extends Node
# Night Freight. Two people under a tarpaulin, a yard that was shut forty years ago, and a wagon with a clock in it.
# Every beat can be started cold, which is what the checkpoints do.
const Raid := preload("raid.gd")
const Roles := preload("roles.gd")
const BEATS := ["THE RIDE IN", "BETWEEN THE WAGONS", "THE SIGNAL HOUSE", "THE YARD", "THE MAST", "THE TRAIN LEAVES", "CAR NINE"]
const M := "MARLOW"; const T := "TALLY"; const G := "GUARD"
enum {RIDE, LANE, HOUSE, YARD, MAST, CHASE, LAST}
# from where they come on: [where, weapon]; one list after the other
const WAVES := [[[Vector3(9.4, 0, -13.5), "rifle"], [Vector3(16.6, 0, -7.4), "smg"], [Vector3(27.6, 1.12, -8.4), "rifle"], [Vector3(3.4, 0, -16.5), "smg"], [Vector3(23.6, 0, -20.6), "rifle"]],
	[[Vector3(30.0, 1.12, -17.4), "sniper"], [Vector3(9.6, 0, -34.0), "rifle"], [Vector3(16.0, 0, -37.6), "shotgun"], [Vector3(27.0, 1.12, -12.6), "rifle"]],
	[[Vector3(12.0, 0, -37.4), "rifle"], [Vector3(20.4, 0, -37.8), "smg"], [Vector3(3.6, 0, -36.8), "smg"], [Vector3(28.4, 0, -31.0), "rifle"]]]
const LATE := [[[Vector3(26.6, 0, -24.8), "smg"], [Vector3(9.4, 0, -14.0), "rifle"]], [[Vector3(27.4, 1.12, -16.8), "rifle"], [Vector3(3.6, 0, -20.0), "smg"], [Vector3(16.6, 0, -6.0), "shotgun"]]]
var ring: Node; var place: Node3D; var war: Node3D; var man: Node3D; var fx: Node3D; var sounds: Node; var hud: Control
var on := false; var beat := 0; var t := 0.0; var told := {}; var mate: Node3D; var guards: Array = []; var foes: Array = []; var made := 0
var slow := 1.0; var bars := 0.0; var want_bars := 0.0; var black := 0.0; var want_black := 0.0; var white := 0.0; var lines: Array = []; var typed := 0.0; var cap := {who = "", text = "", age = 99.0, long = 0.0}; var next_caps: Array = []
var goal := ""; var goal_t := 0.0; var spot := Vector3.INF; var ask := ""; var shake := 0.0; var locked := false; var notice := 0.0; var film := false; var card := ""; var card_t := 0.0
var whole := {time = 0.0, falls = 0, quiet = 0, loud = false, level = 1}; var wave := 0; var planted := [false, false]; var charge: Array = []; var planting := -1; var blown := -1.0; var left_at := 0.0; var walked := 0.0; var actors: Array = []; var clock_text: Label3D; var clock_box: Node3D; var dead_wait := 0.0; var pushed := Vector3.ZERO
func build(r: Node) -> void: ring = r; place = r.freight; war = r.war; man = r.man; fx = r.fx; sounds = r.sounds; hud = r.hud
func due(s: float) -> bool:          # true once, when the beat has lasted that long
	if t < s or told.has(s): return false
	told[s] = true; return true
func once(k: String) -> bool:
	if told.has(k): return false
	told[k] = true; return true
func say(who: String, text: String, wait := 0.0) -> void: next_caps.append([wait, who, text])
func aim_at(text: String, where := Vector3.INF) -> void:
	if goal != text: goal = text; goal_t = 0.0; sounds.play("radio", -16.0, 1.3)
	spot = where
func hush() -> void: next_caps.clear(); cap.age = 99.0
func difficulty() -> int: return whole.level

# ---- starting anywhere
func begin(from := 0) -> void: whole = {time = 0.0, falls = 0, quiet = 0, loud = false, level = int(ring.set_.level)}; man.shots = 0; man.hits = 0; man.heads = 0; man.downs = 0; on = true; start(from)
func stop() -> void:
	on = false; film = false; hush(); slow = 1.0; clear_people(); for n: Node3D in charge + actors: n.queue_free()
	charge.clear(); actors.clear(); for k: String in ["rain", "train", "siren", "quiet", "loud"]: sounds.keep(k, -80.0)
	man.jolt = Vector3.ZERO; man.collision_mask = 48; if clock_box: clock_box.queue_free(); clock_box = null
func clear_people() -> void: war.close(); mate = null; guards.clear(); foes.clear(); made = 0
func start(b: int) -> void:
	beat = b; t = 0.0; told = {}; slow = 1.0; bars = 0.0; want_bars = 0.0; black = 1.0; want_black = 0.0; white = 0.0; lines = []; typed = 0.0; goal = ""; spot = Vector3.INF; ask = ""; shake = 0.0; locked = false; notice = 0.0; film = false; card = ""; dead_wait = 0.0; walked = 0.0; planting = -1; blown = -1.0; hush(); fx.wipe()
	for n: Node3D in charge + actors: n.queue_free()
	charge.clear(); actors.clear(); if clock_box: clock_box.queue_free(); clock_box = null
	clear_people(); war.raid(self); war.mild = 1.0; place.alarm = b >= YARD and b < CHASE; place.power("flood", place.alarm); place.set_door(b >= YARD); place.set_mast(b >= CHASE); place.set_train(60.0); place.set_slab(b == RIDE); place.speed = 0.0; ring.set_.tale = maxi(int(ring.set_.tale), b); ring.keep_save()
	match b:
		RIDE: place.set_train(480.0); seat(Vector3(0.55, place.DECK, 481.4), 0.0); mate = friend(Vector3(-0.55, place.DECK, 478.4), PI * 0.92); lines = ["HALCYON & WESTERN, NIGHT FREIGHT 47", "KITE AND MARLOW, NOT ON THE MANIFEST", "02:41"]; black = 1.0; want_black = 1.0; locked = true
		LANE: seat(Vector3(0.75, place.DECK, 58.2), -0.25); mate = friend(Vector3(-0.5, place.DECK, 56.6), 0.0); sentries()
		HOUSE: seat(Vector3(4.0, 0, 33.0), 0.0); mate = friend(Vector3(2.6, 0, 31.0), 0.0); inside()
		YARD: seat(Vector3(7.0, 0, 18.1), -0.1); mate = friend(Vector3(8.2, 0, 16.6), PI * 0.5); wave = 0
		MAST: seat(Vector3(12.0, 0, -25.4), 0.0); mate = friend(Vector3(14.6, 0, -24.4), 0.0); planted = [false, false]; let(mate)
		CHASE: seat(Vector3(17.0, 0, -36.8), 0.0); mate = friend(Vector3(15.2, 0, -38.4), 0.0); left_at = 0.0
		LAST: seat(Vector3(4.0, place.DOCK, -152.0), 0.0); mate = friend(Vector3(0.4, place.DECK, -152.0), 0.0); place.set_train(-154.0); place.speed = 11.0
func seat(at: Vector3, yaw: float) -> void:
	war.enter(war.me, at); man.put(at, yaw); war.me.safe = 1.0
func friend(at: Vector3, yaw: float) -> Node3D:
	var b := person(at, yaw, "rifle" if man.slots[0] != "rifle" else "smg", 0, 1); b.tag = M; b.puppet = true; b.safe = INF; b.force = 0.45; b.boss = war.me; return b
func person(at: Vector3, yaw: float, gun: String, team: int, level: int) -> Node3D:
	var i := 0; var far := -INF
	for k in war.pool.size():             # somebody who is not here yet, or whoever lies farthest away
		var o: Node3D = war.pool[k]; if o.live or not o.held.is_empty(): continue
		var d: float = 999.0 if not o.visible else o.position.distance_to(man.position); if d > far: far = d; i = k
	made += 1; var b: Node3D = war.join(i, team, level, gun); b.put(at, yaw); if team == 1: b.fig.dress(war.ORANGE, [Color(0.17, 0.18, 0.20), Color(0.22, 0.20, 0.17), Color(0.15, 0.18, 0.16)][made % 3])
	else: b.fig.dress(war.BLUE, Color(0.33, 0.37, 0.40))
	return b
func guard(at: Vector3, yaw: float, act := "", gun := "rifle") -> Node3D:
	var b := person(at, yaw, gun, 1, maxi(0, difficulty() - 1)); b.calm = true; b.wary = 0.0; b.idle_act = act; guards.append(b); if not foes.has(b): foes.append(b)
	return b
func enemy(at: Vector3, gun: String, easier := 0) -> Node3D:
	var to: Vector3 = man.position - at; var b := person(at, atan2(-to.x, -to.z), gun, 1, clampi(difficulty() - easier, 0, 3)); b.safe = 0.3; if not foes.has(b): foes.append(b)
	guards.erase(b); var k: Dictionary = b.know(war.me); k.at = man.position; k.heard = b.clock; b.plan = "seek"; b.plan_t = 9.0; b.go(place.near(man.position + Vector3(randf_range(-6, 6), 0, randf_range(-7, 2)))); return b
func let(b: Node3D) -> void: b.puppet = false; b.low = false; b.leg = 0; b.path = PackedVector3Array(); b.cue.clear(); b.plan_t = 0.0      # from here on by their own head
func standing() -> int: return foes.filter(func (b: Node3D) -> bool: return b.live).size()

# ---- what the rest of the game tells us
func fell() -> void: whole.falls += 1; dead_wait = 0.001; hush()
func woken(b: Node3D) -> void:
	if not b.calm: return
	b.calm = false; b.cue.clear(); b.fig.act(""); var k: Dictionary = b.know(war.me); k.see = 1.0; k.t = b.clock; k.at = man.position; whole.loud = true
	for o: Node3D in guards: if o.live and o.calm: o.calm = false; o.cue.clear(); o.fig.act(""); var q: Dictionary = o.know(war.me); q.see = 0.8; q.t = o.clock; q.at = man.position
	if beat in [LANE, HOUSE] and once("heard"): say(M, "So much for quiet. Put them down!"); let(mate)
func heard(where: Vector3, loud: float) -> void: for b: Node3D in guards: if b.live and b.calm and b.position.distance_to(where) < loud: woken(b); return
func pressed_use() -> bool: return man.o.reloaded or man.o.jumped and film

# ---- one picture. gives back how fast time goes
func step(dt: float, wish: Dictionary) -> void:
	t += dt; whole.time += dt; cap.age += dt; goal_t += dt; card_t += dt; typed += dt; white = maxf(0.0, white - dt * 1.6); bars = move_toward(bars, want_bars, dt * 2.4); black = move_toward(black, want_black, dt * 1.3); shake = maxf(0.0, shake - dt * 1.6); ask = ""
	if not next_caps.is_empty() and cap.age > cap.long:
		var q: Array = next_caps[0]; q[0] -= dt; if q[0] <= 0.0: next_caps.pop_front(); cap = {who = q[1], text = q[2], age = 0.0, long = 1.0 + q[2].length() * 0.052}; if q[1] == T: sounds.play("radio", -13.0)
	var roofed: bool = man.position.x > 1.9 and man.position.x < 9.1 and man.position.z > 15.0 and man.position.z < 24.0 or man.position.z < -84.0 and man.position.z > -98.0 and man.position.x > 3.0
	sounds.keep("rain", -17.0 if roofed else -9.0); sounds.keep("train", linear_to_db(clampf(absf(place.speed) / 16.0, 0.0001, 1.0)) - 4.0 - 0.10 * maxf(0.0, near_train() - 6.0)); sounds.keep("siren", (-21.0 if roofed else -17.0) if place.alarm else -80.0); sounds.tune("loud" if beat in [YARD, MAST, CHASE] and blown < 0.0 else "quiet")
	if place.bolts != told.get("bolts", 0): told.bolts = place.bolts; sounds.soon(place.bolt_far, "thunder", -5.0 - place.bolt_far * 2.0)
	var before: float = place.tail; place.tail -= place.speed * dt; pushed = Vector3(0, 0, place.tail - before)
	if dead_wait > 0.0:
		dead_wait += dt; if dead_wait > 2.1: want_black = 1.0
		if dead_wait > 3.0: start(beat); wish.clear(); wish.merge(ring.Pads.blank())
		return
	match beat:
		RIDE: ride(dt, wish)
		LANE: lane(dt)
		HOUSE: house(dt)
		YARD: yard(dt)
		MAST: charges(dt, wish)
		CHASE: chase(dt)
		LAST: ending(dt, wish)
	notice = 0.0
	for b: Node3D in guards: if b.live and b.calm: watchful(b, dt); notice = maxf(notice, b.wary)
	if locked: for k: String in ["move", "fire", "fired", "aim", "jumped", "jump", "hit", "crouched", "crouch", "dashed", "run", "show", "swapped"]: wish[k] = ring.Pads.blank()[k]
	man.collision_mask = 32 if beat == RIDE and place.tail > 60.3 else 48
	man.jolt = Vector3(sin(t * 47.0) * shake, sin(t * 39.0 + 1.0) * shake, sin(t * 31.0) * shake * 0.7)
func near_train() -> float: return absf(man.position.x) + maxf(0.0, maxf(man.position.z - place.tail - 7.0, place.tail - 82.0 - man.position.z))
# Somebody at their post: sees what is in front, near things sooner, and hears anybody who runs.
func watchful(b: Node3D, dt: float) -> void:
	var to: Vector3 = man.position - b.position; var far := to.length(); var ang: float = b.aim().slide(Vector3.UP).normalized().angle_to(to.slide(Vector3.UP).normalized()); var more := 0.0
	if far < 17.0 and ang < 1.0 and not war.wall(b.eyes(), war.me.eyes()): more = (2.4 if far < 4.0 else 1.1 if far < 9.0 else 0.45) * (0.55 if man.low else 1.0)
	var fast: float = man.flat().length(); if far < 7.5 and fast > 5.4 and man.better("hush", 0.0) <= 0.0 and man.is_on_floor(): more = maxf(more, 1.5 * (1.0 - far / 9.0))
	b.wary = clampf(b.wary + (more if more > 0.0 else -0.35) * dt, 0.0, 1.0); if b.wary >= 1.0: woken(b)

# ---- the ride in
func ride(_dt: float, wish: Dictionary) -> void:
	place.speed = clampf(sqrt(2.0 * 1.6 * maxf(0.0, place.tail - 60.0)), 0.5, 17.5) if place.tail > 60.1 else 0.0; man.position += pushed; mate.position += pushed; mate.low = true; shake = 0.10 * clampf(place.speed / 17.0, 0.15, 1.0)
	if due(0.3): sounds.play("horn", -12.0, 0.9)
	if due(5.0): want_black = 0.0; lines = []; place.strike(1.0); want_bars = 1.0
	if due(5.8): say(M, "Four miles out. Keep your head under the edge."); say(T, "Kite, Marlow, this is Tally. That line was closed forty years ago.", 0.3); say(T, "Last week somebody paid its electric bill.", 0.1); say(M, "And switched Halcyon Lane back on. The countdown is running again.", 0.4); say(T, "Whatever it runs on is in car nine. It must not leave that yard.", 0.4)
	if place.tail < 330.0 and once("bell"): sounds.play("beep", -20.0, 0.6); place.strike(0.8)
	if place.tail < 250.0 and once("lane"): place.strike(0.9)
	if place.tail < 150.0 and once("brake"): sounds.play("hiss", -6.0); say(M, "Brakes. We drop off the right side. Knives, until somebody makes us stop.")
	if place.tail < 66.0 and once("stop"): sounds.play("hiss", -4.0, 0.8); sounds.play("steel", -8.0, 0.5)
	if t > 1.5 and place.tail > 80.0: ask = "SKIP"; if wish.jumped or wish.reloaded: start(LANE); return
	if place.tail <= 60.2: place.set_train(60.0); place.speed = 0.0; place.set_slab(false); locked = false; beat = LANE; t = 0.0; told = {}; want_bars = 0.0; want_black = 0.0; ring.set_.tale = maxi(int(ring.set_.tale), LANE); sentries()

# ---- between the wagons: two at a fire. One for each.
func sentries() -> void:
	guard(Vector3(3.3, 0, 40.0), 0.0, "look_round_corner"); guard(Vector3(6.7, 0, 42.4), -PI / 2, "lean_rail", "smg"); mate.cue = [{to = Vector3(2.4, 0, 55.2), straight = true, sneak = true}, {to = Vector3(4.0, 0, 48.6), sneak = true}]; aim_at("FOLLOW MARLOW", Vector3.INF)
func lane(_dt: float) -> void:
	var a: Node3D = guards[0]; var b: Node3D = guards[1]; mate.low = mate.puppet and not mate.does("stab_back_a")
	if due(1.0): card = "HALCYON YARD"; card_t = 0.0; say(M, "Two of them, by the fire. The near one is yours. Come up slowly from behind.")
	if told.has("heard"): spot = Vector3.INF
	elif man.position.z < 56.5 and once("near"): aim_at("TAKE THE ONE AT THE FIRE", Vector3.INF); mate.cue = [{to = Vector3(4.4, 0, 45.4), sneak = true}, {to = b.position - b.aim().slide(Vector3.UP).normalized() * 1.15, sneak = true, yaw = b.yaw}]
	if goal == "TAKE THE ONE AT THE FIRE" and a.live: spot = a.position + Vector3(0, 1.9, 0)
	if not a.held.is_empty() and b.live and b.calm and once("both"):      # at the same moment
		b.calm = false; b.grab(mate); mate.cue = [{act = "stab_back_a", long = 1.95, yaw = b.yaw, at = b.position - b.aim().slide(Vector3.UP).normalized() * 0.60}, {wait = 0.4}]
	if a.live or b.live: return
	if once("clean"): place.set_slab(false); mate.puppet = true; mate.foe = null; say(M, "Clean." if not told.has("heard") else "Clear. If anybody heard that, we will know soon."); say(M, "Signal house, dead ahead. The door is locked. The window is not.", 0.2); mate.cue = [{wait = 1.0}, {to = Vector3(3.4, 0, 30.4)}, {to = Vector3(7.4, 0, 25.0), yaw = 0.0}]; aim_at("THROUGH THE WINDOW", Vector3(5.7, 1.7, 24.0)); inside()
	if man.position.z < 34.0: go_on(HOUSE)
func go_on(b: int) -> void:
	beat = b; t = 0.0; var keep_ := {}; for k: String in ["heard", "bolts"]: if told.has(k): keep_[k] = told[k]
	told = keep_; ring.set_.tale = maxi(int(ring.set_.tale), b); ring.keep_save()
# ---- the signal house
func inside() -> void: guard(Vector3(4.3, 0, 16.45), 0.0, "phone", "pistol").level = 0
func house(_dt: float) -> void:
	var a: Node3D = guards[-1]; if goal != "THROUGH THE WINDOW" and a.live and once("way"): aim_at("THROUGH THE WINDOW", Vector3(5.7, 1.7, 24.0)); mate.cue = [{to = Vector3(7.4, 0, 25.0), yaw = 0.0}]
	mate.low = man.position.z > 24.0 and mate.cue.is_empty()
	var in_ := man.position.z < 23.6 and man.position.x > 1.9 and man.position.x < 9.1
	if a.live and a.calm and man.position.distance_to(a.position) < 11.0 and once("phone"): say(G, "...No, sir. It came in early. Nobody has been down there yet."); say(G, "Car nine? Nobody goes near car nine.", 0.3)
	if in_ and a.live: aim_at("QUIETLY", a.position + Vector3(0, 1.9, 0)) if a.calm else aim_at("DEAL WITH HIM", Vector3.INF)
	if a.live or not a.held.is_empty() and a.held.t < 0.5: return
	if once("down"): hush(); mate.puppet = true; mate.foe = null; mate.low = false; aim_at("READ THE LOG", Vector3(4.8, 1.05, 15.8)); mate.cue = [{wait = 1.6}, {to = Vector3(5.0, 0, 25.45), straight = true, yaw = 0.0}, {act = "vault_hand", long = 1.13, yaw = 0.0, over = 1.02}, {to = Vector3(7.9, 0, 18.4)}, {to = Vector3(8.35, 0, 16.6), yaw = PI * 0.6}]
	if not told.has("read"):
		if man.position.distance_to(Vector3(4.8, 0, 16.6)) < 1.7 and man.hold_.is_empty(): ask = "READ THE LOG"; if man.o.reloaded: told.read = true; t = 0.0; told.erase(0.2); sounds.play("cloth", -4.0); card = ""; aim_at("", Vector3.INF); lines = []
		return
	if due(0.2): say("THE LOG", "Car 9. One clock, set at the factory. Do not open. Do not stop it."); say(M, "It is not cargo. It is the clock.", 0.1); say(T, "Then the mast in that yard is how it talks to the street. Bring it down, and it goes deaf.", 0.2)
	if t > 3.0 and next_caps.is_empty() and cap.age > cap.long * 0.8 and once("siren"): place.alarm = true; place.power("flood", true); sounds.play("switch", -2.0, 0.5); sounds.play("riser", -8.0); place.strike(1.0); say(M, "They found the two by the fire." if not whole.loud else "Here they come."); told.gone = t
	if told.has("gone") and t > told.gone + 2.4: sounds.play("butt", -1.0, 0.8); place.set_door(true); shake = 0.5; go_on(YARD); wave = 0
# ---- the yard
func yard(_dt: float) -> void:
	if due(0.1): place.alarm = true; place.power("flood", true); send(WAVES[0]); wave = 1; aim_at("GET TO THE MAST", place.MAST + Vector3(0, 6.0, 0)); say(M, "Go! Use the wagons. I am right behind you."); let(mate)
	if due(7.0): sounds.keep("siren", -80.0)
	var up := standing()
	if wave == 1 and (up <= 1 or man.position.z < -9.0): wave = 2; send(WAVES[1]); say(M, "More of them, from the gate! Watch the platform.")
	elif wave == 2 and (up <= 1 or man.position.z < -20.0): wave = 3; send(WAVES[2])
	elif wave == 3 and (up == 0 or man.position.z < -24.0 and up <= 2): go_on(MAST); planted = [false, false]
func send(l: Array) -> void: for q: Array in l: var at: Vector3 = q[0]; if at.distance_to(man.position) > 7.0: enemy(at, q[1])
# ---- the mast
func charges(dt: float, wish: Dictionary) -> void:
	if due(0.2): aim_at("CHARGES ON THE MAST  0 / 2", place.LEGS[0] + Vector3(0, 1.2, 0)); say(M, "I will keep them off you. Two legs, two charges.")
	if blown < 0.0 and planting < 0:
		var left := -1; for i in 2: if not planted[i] and (left < 0 or man.position.distance_to(place.LEGS[i]) < man.position.distance_to(place.LEGS[left])): left = i
		if left >= 0:
			spot = place.LEGS[left] + Vector3(0, 1.2, 0); var to: Vector3 = place.LEGS[left] - man.position; to.y = 0.0
			if to.length() < 1.9 and man.is_on_floor() and man.climb.is_empty() and man.view.clip in ["", "inspect", "reload", "empty"]: ask = "PLANT THE CHARGE"; if man.o.reloaded: planting = left; walked = 0.0; man.view.stop(); man.view.play("plant"); sounds.play("cloth", -5.0)
		else:
			aim_at("GET CLEAR", Vector3(12.0, 1.0, -21.0)); var far: float = Vector2(man.position.x - place.MAST.x, man.position.z - place.MAST.z).length()
			if far > 9.5 and man.position.z > -30.0: spot = Vector3.INF; ask = "BLOW IT"; if man.o.reloaded or wish.fired and man.ads < 0.1: blow()
	if planting >= 0:              # kneeling at the leg, both hands busy
		walked += dt; var at: Vector3 = place.LEGS[planting]; var from: Vector3 = man.position - at; from.y = 0.0; from = from.normalized() if from.length() > 0.1 else Vector3(0, 0, 1); var goal_ := at + from * 0.92; man.position.x = lerpf(man.position.x, goal_.x, 1.0 - exp(-dt * 8.0)); man.position.z = lerpf(man.position.z, goal_.z, 1.0 - exp(-dt * 8.0)); man.yaw = lerp_angle(man.yaw, atan2(from.x, from.z), 1.0 - exp(-dt * 9.0)); man.pitch = lerpf(man.pitch, deg_to_rad(-16.0), 1.0 - exp(-dt * 7.0))
		for k: String in ["move", "fire", "fired", "aim", "jumped", "jump", "look", "mouse", "crouched", "reloaded", "swapped", "hit"]: wish[k] = ring.Pads.blank()[k]
		wish.slot = -1; man.o.reloaded = false; war.me.hp = maxf(war.me.hp, 45.0)
		if walked > 1.75 and charge.size() < 1 + int(planted[1 - planting]): put_charge(planting, from); sounds.play("beep", -9.0, 1.4); sounds.play("steel", -14.0, 1.4)
		if walked > 2.6: planted[planting] = true; planting = -1; var n := int(planted[0]) + int(planted[1]); goal = "CHARGES ON THE MAST  %d / 2" % n; send(LATE[n - 1]); say(M, "One more!" if n == 1 else "That is both. Get away from it!")
	for c: Node3D in charge: c.get_child(1).visible = fmod(t, 0.7) < 0.35
	if blown >= 0.0: falling(dt)
func put_charge(i: int, from: Vector3) -> void:
	var n := Node3D.new(); place.add_child(n); n.position = place.LEGS[i] + from * 0.15 + Vector3(0, 0.95, 0); n.rotation.y = atan2(from.x, from.z); var b := MeshInstance3D.new(); var m := BoxMesh.new(); m.size = Vector3(0.20, 0.28, 0.10); b.mesh = m; var k := StandardMaterial3D.new(); k.albedo_color = Color(0.30, 0.33, 0.22); k.roughness = 0.6; b.material_override = k; n.add_child(b); var g: MeshInstance3D = Raid.glow(Color(1.0, 0.12, 0.05), 1.2, 0.22); g.position = Vector3(0.05, 0.08, 0.07); n.add_child(g); charge.append(n)
func blow() -> void:
	blown = 0.0; film = true; ring.eye.make_current(); man.view.visible = false; ask = ""; aim_at("", Vector3.INF); hush(); want_bars = 1.0; sounds.play("beep", -4.0, 1.8); sounds.play("switch", 0.0, 1.2); for b: Node3D in foes: if b.live: b.safe = 0.0; b.take(400.0, war.me, (b.position - place.MAST).normalized(), "body", "charge", 5.0)
	war.me.safe = 12.0; mate.puppet = true; mate.foe = null; mate.cue = []
func falling(dt: float) -> void:
	blown += dt; slow = 1.0 if blown < 0.35 else 0.42 if blown < 2.6 else move_toward(slow, 1.0, dt * 0.8)
	if blown > 0.32 and once("boom"):
		place.fell = 0.0; sounds.play("boom", 3.0, 1.0, 0.0); shake = 2.2; ring.buzz(1.0, 1.0, 0.7); white = 0.5; for n: Node3D in charge: n.queue_free()
		charge.clear(); for l: Vector3 in place.LEGS: burst(l + Vector3(0, 0.9, 0), 1.0)
		place.alarm = false; for b: StaticBody3D in place.mast.bodies.values(): b.collision_layer = 0
	if blown > 0.9 and once("groan"): sounds.play("groan", 0.0, 1.0, 0.0)
	if film:                      # from beside the gate: it comes down past us
		var u := clampf(place.fell / 3.1, 0.0, 1.0); var j := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * shake * 0.03; var c: Camera3D = ring.eye; c.fov = 58.0; if blown < 1.15: c.fov = 52.0; c.look_at_from_position(Vector3(12.6, 1.55, -26.4) + j * 2.0, Vector3(17.0, 2.5, -32.6) + j, Vector3.UP); return
		c.look_at_from_position(Vector3(10.2 - 0.5 * u, 2.1, -56.5) + j, Vector3(17.0, lerpf(10.5, 2.6, u * u), lerpf(-34.0, -46.0, u * u)) + j, Vector3.UP)
		if u > 0.0 and u < 1.0 and randf() < dt * 26.0:
			var q: Vector3 = place.mast.global_transform * Vector3(randf_range(-0.8, 0.8), randf_range(2.0, 20.0), 1.25 + randf_range(-0.8, 0.8))
			for i in 5: fx.puff(q, Vector3(randf_range(-3, 3), randf_range(-1, 3), randf_range(-3, 3)), randf_range(0.5, 1.0), 0.03, 0.02, 1.0, Color(1.0, 0.8, 0.45, 1.0), 9.0, 0.3, 4.0)
	if place.fell > 2.95 and once("down"):
		sounds.play("crash", 3.0, 1.0, 0.0); shake = 2.6; ring.buzz(1.0, 1.0, 0.9); place.set_gate(true); place.power("flood", false); place.strike(1.0); place.beacon.visible = false
		for i in 34: var z := randf_range(-36.0, -60.0); fx.puff(Vector3(17.0 + randf_range(-3, 3), randf_range(0.2, 1.2), z), Vector3(randf_range(-4, 4), randf_range(0.6, 3.2), randf_range(-1, 4)), randf_range(1.8, 3.4), 0.7, 3.4, 0.0, Color(0.20, 0.21, 0.24, 0.62), -0.2, 1.4)
		for i in 40: fx.puff(Vector3(17.0 + randf_range(-3.4, 3.4), randf_range(0.4, 3.0), -39.8), Vector3(randf_range(-6, 6), randf_range(1, 8), randf_range(-3, 7)), randf_range(0.8, 1.7), 0.03, 0.02, 1.0, Color(1.0, 0.70, 0.32, 1.0), 9.0, 0.3, 4.0)
	if told.has("down") and not told.has("after"): told.after = blown
	if told.has("after"):
		var u: float = blown - float(told.after); if u > 1.6 and once("say"): film = false; man.view.visible = true; man.view.stop(); man.view.play("draw"); man.cam.make_current(); man.yaw = atan2(-(17.0 - man.position.x), 40.0 + man.position.z); man.pitch = 0.06; white = 0.25; say(T, "The street just went quiet. That did it!"); say(T, "Wait. The train. It is moving.", 0.4); want_bars = 0.0
		if u > 5.2 and once("horn"): sounds.play("horn", -2.0); place.speed = 0.6
		if u > 6.6: slow = 1.0; go_on(CHASE); left_at = 0.0
func burst(at: Vector3, big: float) -> void:
	fx.puff(at, Vector3.ZERO, 0.16, 3.2 * big, 6.5 * big, 3.0, Color(1.0, 0.82, 0.5, 1.0)); for i in 15: fx.puff(at + fx.r3(0.4), fx.r3(4.2) + Vector3(0, 3.4, 0), randf_range(0.55, 1.15), 0.5 * big, randf_range(1.7, 2.9) * big, 4.0, Color.WHITE, -1.4, 2.4)
	var l := OmniLight3D.new(); place.add_child(l); l.position = at + Vector3(0, 1.0, 0.8); l.omni_range = 22.0; l.light_energy = 14.0 * big; l.light_color = Color(1.0, 0.62, 0.28); var w := l.create_tween(); w.tween_property(l, "light_energy", 0.0, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT); w.tween_callback(l.queue_free)
	for i in 14: fx.puff(at + fx.r3(0.6), fx.r3(3.4) + Vector3(0, 2.6, 0), randf_range(1.6, 3.2), 0.6 * big, 3.0 * big, 0.0, Color(0.10, 0.10, 0.11, 0.75), -0.7, 1.6)
	for i in 26: fx.puff(at, fx.r3(11.0) + Vector3(0, 5.0, 0), randf_range(0.6, 1.4), 0.03, 0.015, 1.0, Color(1.0, 0.76, 0.40, 1.0), 9.0, 0.5, 4.0)
# ---- the train leaves
const TAIL_0 := 60.0; const TAIL_1 := -156.0
func chase(dt: float) -> void:
	if due(0.1):
		if place.speed < 0.5: sounds.play("horn", -2.0); place.speed = 0.6
		aim_at("CATCH THE TRAIN", Vector3.INF); want_bars = 0.0; say(M, "The last car. Run!"); mate.puppet = true; mate.position = mate.position if mate.position.distance_to(Vector3(15.2, 0, -40.0)) < 7.0 else Vector3(14.6, 0, -37.6)
		var F := func (x: float, y: float, z: float) -> Dictionary: return {to = Vector3(x, y, z), fast = true, straight = y > 0.0}
		var V := func (h: float) -> Dictionary: return {act = "vault_hand", long = 1.13, yaw = 0.0, over = h}
		mate.cue = [F.call(13.0, 0.0, -46.0), F.call(6.4, 0.0, -52.45), V.call(1.02), F.call(5.4, 0.0, -65.6), V.call(1.02), F.call(5.3, 0.0, -82.5), V.call(0.92), F.call(5.5, 0.0, -96.5), V.call(0.92), F.call(5.4, 0.0, -108.5), V.call(1.08), F.call(5.6, 0.0, -119.3), {act = "climb_up_1m", long = 0.66, yaw = 0.0, rise = place.DOCK, ahead = 1.2}, F.call(3.3, place.DOCK, -125.5), F.call(3.1, place.DOCK, -139.0), {hop = Vector3(0.2, place.DECK, 0), long = 0.72}]
		enemy(Vector3(9.6, 0, -63.0), "smg", 1); enemy(Vector3(9.8, 0, -78.6), "rifle", 1)
	if man.position.z < -70.0 and once("two"): enemy(Vector3(7.4, 0, -93.0), "shotgun", 1); enemy(Vector3(9.6, 0, -106.0), "rifle", 1)
	war.mild = 0.42; for b: Node3D in foes: if b.live and b.position.z > man.position.z + 7.0: b.foe = null; b.pause = 1.0      # behind them, and out of breath
	if man.position.z < -56.0 and once("ob"): say(T, "It picks up speed after the shed. You have one try at this.")
	if man.position.z < -112.0 and once("dock"): say(M, "Up on the dock! Jump from there!"); aim_at("ONTO THE LAST CAR", Vector3.INF)
	if goal == "ONTO THE LAST CAR": spot = Vector3(0, 1.6, place.tail)
	# it is always just about to get away
	var p := clampf((-36.0 - man.position.z) / 112.0, 0.0, 1.0); var want := lerpf(TAIL_0, TAIL_1 + 3.0, pow(p, 0.86)); var v := clampf(6.2 + (place.tail - want) * 0.55, 5.4, 13.5) * smoothstep(0.0, 4.5, t); if place.tail < man.position.z - 3.0 and man.position.z < -118.0: v = clampf(v, 4.0, 6.6)
	place.speed = move_toward(place.speed, maxf(v, 0.6), dt * 4.5); shake = maxf(shake, 0.10 * clampf(1.0 - (near_train() - 2.0) / 7.0, 0.0, 1.0)); if fmod(t, 9.0) < dt: sounds.play("horn", -9.0)
	if mate.has_meta("aboard"): mate.position += pushed
	var gap: float = man.position.z - place.tail; if gap > 17.0 and place.tail < -60.0 or place.tail < -186.0: if once("lost"): hud.shout("THE TRAIN IS GONE", ""); sounds.play("bad", -3.0); dead_wait = 0.8; whole.falls += 1
	var close_: bool = man.position.y > 0.9 and man.position.z < -119.0 and man.position.x < 3.6 and absf(gap) < 7.5; if close_ and man.position.z < -124.0: ask = "JUMP"
	if man.position.x < 2.05 and man.position.z < -119.0 and absf(gap) < 8.0 or close_ and man.position.z < -124.0 and man.o.jumped or man.position.z < -151.5 and absf(gap) < 11.0: jump_on()
func jump_on() -> void: whole.time -= 0.0; go_on(LAST); want_bars = 1.0
# ---- car nine. Pictures from outside now.
func actor(blue: bool) -> Node3D: var f: Node3D = war.Figure.new(); place.train.add_child(f); f.setup("trooper" if blue else "scout", war.BLUE); f.dress(war.BLUE, Color(0.33, 0.37, 0.40) if not blue else war.field_of(0)); f.hold(man.id() if blue else mate.gun); actors.append(f); return f
func ending(dt: float, wish: Dictionary) -> void:
	if due(0.0):
		aim_at("", Vector3.INF); hush(); film = true; locked = true; want_bars = 1.0; bars = 1.0; white = 1.0; place.strike(1.0); sounds.play("whip", -4.0, 0.5); sounds.play("land", -2.0); sounds.play("gasp", -4.0); man.view.visible = false; war.me.safe = 99.0; ring.eye.make_current(); mate.gone(); for b: Node3D in foes: b.gone()
		var m := actor(false); var k := actor(true); m.position = Vector3(-0.45, place.DECK, 0.9); k.position = m.position + Vector3(0.861, 0, -1.632); k.rotation.y = 1.766; var seat_ := Raid.Rolling.new(); place.train.add_child(seat_); seat_.wet = true; seat_.crate(Vector3(0.68, place.DECK, -0.72), Vector3(0.62, 0.44, 0.62), 0.2, Color(0.46, 0.42, 0.36)); seat_.finish(); m.carry_ = "back"; k.carry_ = "back"; m.act("help_up_a"); k.act("help_up_b", {}); make_clock()
	place.speed = move_toward(place.speed, 15.0, dt * 1.5); if place.tail < -395.0: place.tail += 150.0
	if actors.size() < 2: return
	var o: Vector3 = Vector3(0, 0, place.tail); var c: Camera3D = ring.eye; var j := Vector3(sin(t * 23.0), sin(t * 31.0), 0) * 0.012
	if t < 6.1:                  # pulled up over the edge
		for f: Node3D in actors: f.acts(dt); f.position += Vector3(f.gone.x, 0, f.gone.z)
		var u := smoothstep(0.0, 6.1, t); c.fov = 46.0; c.look_at_from_position(o + Vector3(-3.3 + 0.5 * u, 1.75 + 0.35 * u, 0.9 - 0.5 * u) + j, o + Vector3(0.15, 1.95 + 0.1 * u, -0.75 - 0.35 * u), Vector3.UP)
		if due(0.9): say(M, "Got you. I have got you.")
		if due(3.6): say(M, "Next time, you jump first.")
	elif t < 17.6:               # in front of the thing itself
		if once("nine"): white = 0.6; place.strike(0.9); hush(); for i in 2: var f: Node3D = actors[i]; f.act(""); f.position = Vector3([0.86, -0.72][i], place.DECK + 0.02, -13.1 + [0.0, 0.25][i]); f.rotation.y = [0.50, -0.36][i]; f.raised = 0.0; f.duck = 0.0; f.stand(); f.hold(man.id() if i == 1 else mate.gun)
		for f: Node3D in actors: f.pose(dt, Vector3.ZERO)
		var u := smoothstep(6.1, 17.6, t); c.fov = 52.0 - 14.0 * u; c.look_at_from_position(o + Vector3(0.1 + 0.25 * u, 2.35 - 0.1 * u, -10.7 - 0.55 * u) + j * 0.5, o + Vector3(0.0, 2.2, -16.2), Vector3.UP)
		if due(7.0): say(M, "That is not a clock for one street.")
		if due(9.8): say(T, "Seventy-two hours. Kite... there are eleven more of these trains."); 
		if due(14.6): say(M, "Then we had better learn the timetable.")
		if fmod(t, 1.0) < dt: sounds.play("tick", -7.0, 1.0, 0.0)
	else:                        # and away
		if once("far"): white = 0.4; place.strike(1.0); sounds.play("horn", -8.0); want_black = 0.0
		var u := (t - 17.6) / 8.0; c.fov = 50.0; c.look_at_from_position(Vector3(7.5, 2.2 + 3.0 * u, o.z + 13.0 + 14.0 * u), Vector3(0, 3.6 + 1.6 * u, o.z - 40.0), Vector3.UP)
		if due(19.0): card = "NIGHT FREIGHT"; card_t = 0.0; sounds.play("boom", -8.0, 0.7)
		if t > 24.4: want_black = 1.0
		if t > 25.4: finish()
	if clock_text: var s := 71.0 * 3600 + 59 * 60 + 58 - t; clock_text.text = "%02d:%02d:%02d" % [int(s / 3600), int(fmod(s, 3600) / 60), int(fmod(s, 60))]
	if t > 1.2 and t < 24.0: ask = "SKIP"; if wish.jumped or wish.reloaded: t = 6.1 if t < 6.1 else 17.6 if t < 17.6 else 24.4; hush()
func make_clock() -> void:
	clock_box = Raid.Rolling.new(); place.train.add_child(clock_box); clock_box.wet = false; clock_box.position = Vector3(0, place.DECK, -16.4); var dark := Color(0.10, 0.11, 0.12); var g: Dictionary = clock_box.g()
	clock_box.box("paint", Vector3(0, 0.75, 0), Vector3(1.9, 1.5, 0.9), Color(0.20, 0.25, 0.24), g); clock_box.box("paint", Vector3(0, 1.62, 0.1), Vector3(2.0, 0.30, 0.8), dark, g); clock_box.box("paint", Vector3(0, 1.18, 0.47), Vector3(1.36, 0.46, 0.05), dark * 0.5, g); for x: float in [-0.72, 0.72]: clock_box.lathe("paint", Transform3D(Basis(), Vector3(x, 1.76, 0.05)), [[0.16, 0.0, 0.7], [0.16, 0.30, 1.0], [0.05, 0.38, 1.0], [0.05, 0.62, 1.0], [0.0, 0.63, 1.0]], 16, Color(0.75, 0.60, 0.30), false)
	for i in 9: clock_box.box("paint", Vector3(-0.6 + i * 0.15, 0.55, 0.47), Vector3(0.05, 0.05, 0.05), Color(1.4, 0.4, 0.2) if i % 3 == 0 else Color(0.8, 0.8, 0.76), g)
	for i in 5: clock_box.box("paint", Vector3(-1.15 + i * 0.03, 0.5 + i * 0.3, -0.1), Vector3(0.05, 0.05, 0.9), Color(0.5, 0.12, 0.10), g)
	for z: float in [1.5, 3.2]: clock_box.crate(Vector3(-0.95, 0, z), Vector3(0.7, 0.7, 0.9), 0.0, Color(0.5, 0.45, 0.38))
	clock_box.finish(); clock_text = Label3D.new(); clock_text.font = hud.Kit.big(); clock_text.font_size = 128; clock_text.pixel_size = 0.0027; clock_text.modulate = Color(1.0, 0.42, 0.14); clock_text.outline_size = 0; clock_text.position = Vector3(0, 1.17, 0.505); clock_box.add_child(clock_text); clock_text.text = "71:59:58"; var l := OmniLight3D.new(); l.position = Vector3(0, 1.3, 1.1); l.omni_range = 5.5; l.light_energy = 2.6; l.light_color = Color(1.0, 0.46, 0.18); clock_box.add_child(l)
	var l2 := OmniLight3D.new(); l2.position = Vector3(0.3, 2.3, 4.6); l2.omni_range = 5.0; l2.light_energy = 0.9; l2.light_color = Color(0.6, 0.75, 1.0); clock_box.add_child(l2)
func finish() -> void:
	if not once("finished"): return
	whole.shots = man.shots; whole.hits = man.hits; whole.heads = man.heads; whole.downs = man.downs; whole.new = ring.set_.tale_best <= 0.0 or whole.time < ring.set_.tale_best; if whole.falls == 0 and whole.new or ring.set_.tale_best <= 0.0: ring.set_.tale_best = whole.time
	ring.set_.tale = 0; ring.set_.tale_done = true; ring.cups.win("night_freight"); if not whole.loud: ring.cups.win("no_sound")
	if whole.falls == 0: ring.cups.win("one_ticket")
	ring.cups.keep(); ring.tale_over()
