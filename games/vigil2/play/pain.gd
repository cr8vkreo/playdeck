extends RefCounted
# A blow arrives at who (a fighter): guarded, rolled through or taken, and how the body gives way. Strength by direction: it goes the way the blade went.
const NEAR := 0.0001

# Returns how long both stand still, or -1 when it went through.
static func receive(who: Node3D, h: Dictionary) -> float:
	if who.safe(): return -1.0
	var f: Dictionary = who.feel; var from: Vector3 = h.by.global_position - who.global_position; from.y = 0
	if who.guard_t >= f.guard.up and who.state == "ground" and from.normalized().dot(who.forward()) > 0.2 and not h.get("unguardable", false): return guarded(who, h, from)
	var open: bool = who.state == "open"; who.suffer(h.damage); var seconds: float = h.seconds; var broke := false
	if not open: who.stance += h.stance; who.stance_wait = who.stance_rest if who.stance_rest > 0.0 else h.stance / f.stance.mend
	if who.stance >= who.stance_all and who.alive(): who.stance = 0.0; broke = true; seconds = f.stance.stop; who.events.broken.emit(who, "stance")
	who.events.hit.emit(who.kind(), h.strength, h.place, h.direction); who.stop = roundi(seconds * 60.0); who.figure.hit(h)
	if not who.alive(): fall(who, h); return seconds
	if h.get("sure", false) and who.kneels: stand_up(who)
	elif h.get("sure", false): give_way(who, h, "down")
	elif open: pass          # he cannot fall more open than that
	elif broke: give_way(who, h, "down" if who.bag.size() > 0 else "open")          # the player is thrown down, a foe lies open for the deep blow
	elif not bears(who, h.strength): give_way(who, h, "large" if h.strength == "down" and who.steady else h.strength)
	return seconds
static func guarded(who: Node3D, h: Dictionary, from: Vector3) -> float:
	var g: Dictionary = who.feel.guard; who.suffer(h.damage * (1.0 - g.takes)); who.spend(h.damage * g.breath); who.events.blocked.emit(who, h.place, h.direction); who.push = -from.normalized() * 1.2
	if not who.alive(): fall(who, h); return g.stop
	if who.breath <= 0.0: who.guard_open = g.open; who.guard_t = 0.0; who.events.broken.emit(who, "guard")
	else: who.counter = g.counter
	who.stop = roundi(g.stop * 60.0); return g.stop
# Too heavy to be stopped by that: a great sword or an axe heavy on its way takes small blows; who is steady takes large ones too, and small ones always.
static func bears(who: Node3D, strength: String) -> bool:
	if who.unmoved or who.steady and strength == "small": return true
	if who.state != "blow" or strength == "down" and not who.steady or strength == "large" and not who.steady: return false
	if not (who.steady or who.table().get("firm", false) or who.blow.get("firm", false)): return false
	return who.since() > who.blow.windup / 2 and who.since() < who.blow.windup + who.blow.active

static func give_way(who: Node3D, h: Dictionary, strength: String) -> void:
	var way := turn_to(who, h, strength); var side: String = who.react.side; var r: Dictionary = who.feel.react; who.react.merge({strength = strength, clip = strength if strength in ["down", "open"] else strength + "_" + side, time = who.feel.stance.open if strength == "open" else r[strength]}, true)
	who.push = way * float(0.0 if who.unmoved else h.push if h.has("push") else r.push_small if strength == "small" else r.push_open if strength == "open" else r.push); begin(who, strength if strength in ["down", "open"] else "hurt", 0.25 if strength == "open" else 0.05)
static func fall(who: Node3D, h: Dictionary) -> void:
	var way := turn_to(who, h, "open" if who.kneels else "dead"); who.react.merge({strength = "open" if who.kneels else "dead", clip = "open" if who.kneels else "death_" + who.react.side, time = 99.0}, true); who.push = way * float(0.0 if who.unmoved else who.feel.react.push); who.collision_layer = 0; begin(who, "dead", 0.08); who.events.died.emit(who)
static func stand_up(who: Node3D) -> void: who.react = {clip = "", strength = "rise", side = "front", time = who.feel.react.stand_up}; who.push = Vector3.ZERO; who.go("rise"); who.orders.forget()          # from his knee; he can be hit meanwhile
static func begin(who: Node3D, state: String, blend: float) -> void:
	who.go(state); who.pace = 0.0; who.velocity = Vector3.ZERO; who.sprinting = false; who.guard_t = 0.0; who.orders.forget(); who.blow = {}; who.blow_id = ""; who.figure.begin(who.react.clip, blend)
# Turns him so that the clip falls exactly along the blow; returns that way.
static func turn_to(who: Node3D, h: Dictionary, strength: String) -> Vector3:
	who.end_cut(); var ahead: Vector3 = who.global_position - h.by.global_position; ahead.y = 0; var way: Vector3 = h.direction * Vector3(1, 0, 1) + ahead.normalized() * 0.45; way -= ahead.normalized() * minf(0.0, way.dot(ahead.normalized())); way = way.normalized() if way.length() > 0.01 else ahead.normalized()          # nobody falls towards the one who struck
	var l := way.rotated(Vector3.UP, -who.yaw); var side := ("back" if l.z > 0 else "front") if absf(l.z) > absf(l.x) else ("right" if l.x > 0 else "left")
	if strength in ["down", "open"]: side = "front"
	var own: Vector3 = {back = Vector3(0, 0, 1), front = Vector3(0, 0, -1), right = Vector3(1, 0, 0), left = Vector3(-1, 0, 0)}[side]
	if strength != "open": who.yaw += own.signed_angle_to(l, Vector3.UP)
	who.react = {side = side}; return way
static func reel(who: Node3D, dt: float) -> void:
	var span: float = minf(who.react.time, 0.45); var at := func(x: float) -> float: var p := clampf(x / span, 0.0, 1.0); return 1.0 - (1.0 - p) * (1.0 - p)
	who.step(who.push * (at.call(who.t) - at.call(who.t - dt)) / dt, dt)
	if who.state == "dead" or who.t < who.react.time - NEAR and not (who.state == "down" and who.may_rise()): return
	if who.state == "down": who.react = {clip = "rise", time = who.feel.react.rise, strength = "rise"}; who.push = Vector3.ZERO; who.go("rise"); who.figure.begin("rise", 0.15); who.orders.forget()
	elif who.state == "open" and who.kneels: stand_up(who)
	else: who.go("ground"); who.velocity = Vector3.ZERO
