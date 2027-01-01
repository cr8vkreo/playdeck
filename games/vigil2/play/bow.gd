extends RefCounted
# Shooting, for whoever holds a weapon with "shots" (data/moves.json). Rules only. Walking, turning and being hit stay with fighter.gd.
# up: the bow is raised (guard held). shot: a quick one runs by itself, an aimed or heavy one is drawn as long as its button is held.
const NEAR := 0.0001
const Moves := preload("moves.gd")
var who: Node3D; var b: Dictionary = Moves.feel.bow
var up := false; var up_t := 0.0; var shot := {}; var id := ""; var t := 0.0; var loosed := -1.0; var power := 0.0; var told := false; var dir := Vector3.FORWARD; var arrows := 0

func fresh() -> void: drop(); up = false; up_t = 0.0; arrows = maxi(arrows, int(b.start))
func drop() -> void: shot = {}; id = ""; loosed = -1.0; power = 0.0; up_t = 0.0; up = false          # the arrow stays his
func has() -> bool: return who.table().has("shots")
func raised() -> bool: return up or not shot.is_empty()
func drawing() -> bool: return not shot.is_empty() and loosed < 0.0
func at(what: String) -> float: return shot[what] if shot.has("loose") else loosed + float(shot[what])          # next and out count from the press, for held shots from the loosing
func allows(what: String) -> bool: return shot.is_empty() or what == "out" and (loosed < 0.0 or t >= at("out") - NEAR)
func held() -> bool: return who.orders.light if shot.get("hold", "") == "light" else who.orders.heavy

func press(p: String) -> void:
	if who.state == "air" or not allows("next") or up and up_t < b.raise - NEAR: return          # remembered until he can; the shot in a jump is step 3
	if up: begin("heavy" if p == "heavy" else "aimed")
	else: begin("roll" if who.state == "roll" or who.rolled_ago < who.roll.get("chain", 0.0) else "quick")
func begin(what: String) -> void:
	who.orders.forget()
	if arrows <= 0: who.events.dry.emit(who); return
	if who.state != "ground": who.go("ground")
	id = what; shot = who.table().shots[what]; t = 0.0; loosed = -1.0; told = false; power = 0.0; who.sprinting = false; who.pivot = 0.0; aim(); who.events.drew.emit(who, 0.0)
func tick(dt: float) -> void:
	if not has() or who.state != "ground" or not who.swap.is_empty() or who.flask.on:
		if raised(): drop()
	else:
		up = who.orders.guard and who.guard_open <= 0.0; up_t = up_t + dt if up else 0.0
		if raised(): aim()
		if shot.is_empty():
			if up and up_t >= b.raise - NEAR and who.breath > 0.0 and arrows > 0 and (who.orders.heavy or who.orders.light): begin("heavy" if who.orders.heavy else "aimed")
			return
		t += dt
		if loosed >= 0.0:
			if t >= at("next") - NEAR: shot = {}; id = ""; loosed = -1.0
		elif shot.has("loose"):
			power = 1.0; if t >= shot.loose - NEAR: loose()
		elif not up: shot = {}; id = ""; power = 0.0          # lowered: the arrow is kept
		else:
			power = lerpf(shot.power, 1.0, clampf((t - shot.least) / (shot.full - shot.least), 0.0, 1.0))
			if power >= 1.0 - NEAR and not told: told = true; who.events.drew.emit(who, 1.0)
			if not held() and t >= shot.least - NEAR: loose()

# From where and where to. Aimed: at the cross (orders.at, from the camera). Otherwise at the locked foe, or one who stands in the way he looks.
func base() -> Vector3: return who.global_position + Vector3(-b.side, b.high, 0).rotated(Vector3.UP, who.yaw) * (who.tall / 1.8)
func speed() -> float: return shot.speed if shot.has("loose") else lerpf(b.slow, shot.speed, clampf((power - shot.power) / (1.0 - shot.power), 0.0, 1.0))
func aim() -> void:
	var from := base(); var to: Vector3
	if up and not shot.has("loose"): to = who.orders.at - from
	else:
		var way: Vector3 = who.orders.way.normalized() if who.orders.way.length() > 0.05 else who.forward(); var f: Node3D = who.foe(); if f == null: f = ahead(way)
		to = lead(f, from, shot.speed) - from if f else way
	if to.length() > 0.3: dir = to.normalized()
func ahead(way: Vector3) -> Node3D:
	var best: Node3D = null; var least: float = deg_to_rad(b.cone)
	for m: Node3D in who.mates:
		if m == who or not m.alive(): continue
		var to: Vector3 = m.global_position - who.global_position; var off := (to * Vector3(1, 0, 1)).angle_to(way)
		if to.length() < b.far and off < least and clear(m): least = off; best = m
	return best
func clear(m: Node3D) -> bool: return who.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(base(), chest(m), who.WORLD)).is_empty()
static func chest(m: Node3D) -> Vector3: var c: Array = m.figure.capsules()[1]; return (c[0] as Vector3).lerp(c[1], 0.65)
# Where he will be when the arrow is there, and as much higher as it falls on the way.
func lead(f: Node3D, from: Vector3, fast: float) -> Vector3:
	var c := chest(f); var way: Vector3 = f.velocity * Vector3(1, 0, 1) if f.state in ["ground", "air"] and f.stop == 0 else Vector3.ZERO; var to := c; var s := 0.0
	for i in 4: s = maxf(0.0, from.distance_to(to) - float(b.ahead)) / fast; to = c + way * s + Vector3.UP * 0.5 * float(b.fall) * s * s
	return to

func loose() -> void:
	aim(); loosed = t; arrows -= 1; who.spend(shot.breath)
	var from := base(); var tip: Vector3 = from + dir * float(b.ahead) * (who.tall / 1.8)
	who.flights.launch(who, from, tip, dir * speed(), {by = who, damage = who.table().damage * float(shot.damage) * power, stance = float(shot.stance) * power, strength = shot.strength if power > 0.9 else "small", arrow = true, seconds = b.stop})
	who.events.loosed.emit(who, power, tip, dir)
