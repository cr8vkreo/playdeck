extends "../foe.gd"
# Ithrane, Who Could Not Look Away (BOSS.md). What the common foe does not have: it comes down out of the sky, kneels until the player is there again, flies, and folds two wings before itself as a shield.
# The numbers are in data/foes.json. How it looks beyond the body, wings and rings: ithrane_look.gd; what it wants: ithrane_mind.gd.
const SIDES := [0.0, 0.8, -0.8, 1.6, -1.6, PI]          # where it lands, seen from him: where it comes from, or round him when there is a stone
const IthraneMind := preload("ithrane_mind.gd")
const Look := preload("ithrane_look.gd")
const ENTRANCE := {falls = 0.8, lands = 1.7, rises = 2.2, high = 14.0}          # seconds since it was called; 3.4 stands, 3.5 begins
const WAKE := {called = 0.1, again = 0.2}          # seconds of standing before the first thought
const VEIL := 0.3          # of the damage of an arrow while the wings are before it
var look: Look; var start_at := Vector3.ZERO; var goal := Vector3.ZERO; var flying := false; var told := false; var n_phase := 1
func setup(events_: Node, at: Vector3, yaw_: float, sort_: String) -> void:
	super(events_, at, yaw_, sort_); look = Look.new(); figure.add_child(look); look.build(self)
func new_mind() -> Mind: return IthraneMind.new()
func call_back(once_more := false) -> void:
	n_phase = 1; flying = false; told = false; super(once_more); go("kneel" if once_more else "come"); react = {clip = "open", strength = "open", side = "front", time = 99.0}; figure.begin("open", 0.0); look.again()
	if not once_more: visible = false; figure.visible = false; collision_layer = 0; position = home + Vector3.UP * ENTRANCE.high; events.marked.emit(home, 1.6, ENTRANCE.lands)
func away() -> void: super(); figure.visible = false; flying = false; look.again()
func fresh(at: Vector3, yaw_: float) -> void: super(at, yaw_); flying = false; figure.visible = true
func safe() -> bool: return state == "come" or super()
func in_air() -> bool: return flying or super()
func veiled() -> bool: return n_phase == 1 and (state == "kneel" or state == "ground" and mind.rest <= 0.0)          # open while it strikes and in the long rests

func _physics_process(dt: float) -> void:
	if state == "come": enter(dt); return
	if state == "kneel" and stop == 0 and mind.target and mind.target.alive() and (flat_to(mind.target.position).length() < float(who_he_is.mind.wakes_at) or health < health_all): stand(WAKE.again)
	super(dt)
func flat_to(to: Vector3) -> Vector3: return (to - position) * Vector3(1, 0, 1)
func stand(wait: float) -> void: Pain.stand_up(self); mind.awake = true; mind.wait = wait + feel.react.stand_up; mind.rest = 0.0; events.entered.emit(self)
func enter(dt: float) -> void:
	ticks += 1; t += dt; var e := ENTRANCE
	if t >= e.falls and not figure.visible: visible = true; figure.visible = true; figure.fresh = true
	if t < e.lands: var x: float = clampf((t - e.falls) / (e.lands - e.falls), 0.0, 1.0); position = home + Vector3.UP * e.high * (1.0 - x * x)
	elif not told: told = true; position = home; apex = home.y; collision_layer = BODIES; events.waved.emit("land", home, 0.0, 3.0, 0.0); look.shake()
	figure.tick(dt); if t >= e.rises: stand(WAKE.called)

# ---- Blows
func start_blow(id: String) -> void:
	super(id); told = false; if blow.has("sign"): events.sign.emit(self, false)          # all eyes of the rings shut
func strike(dt: float) -> void:
	if blow.has("sign") and not told and since() >= blow.windup - blow.sign - NEAR: told = true; events.sign.emit(self, true)          # they spring open
	if not blow.has("flight") or t < blow.flight[0] - NEAR or t > blow.flight[1] + NEAR: flying = false; super(dt); return
	var a: Array = blow.flight; if not flying: flying = true; start_at = position; goal = position
	var fixed: bool = t >= blow.windup - blow.fixed - NEAR
	if not fixed and foe():
		goal = place_by(foe()); var to := flat_to(foe().position)
		if to.length() > 0.3: toward(atan2(to.x, to.z), deg_to_rad(blow.track) * 2.0, dt)
	elif not told: told = true; events.marked.emit(goal, 1.6, blow.windup - t)
	var x: float = clampf((t - a[0]) / (a[1] - a[0]), 0.0, 1.0); var arch: float = blow.high + absf(goal.y - start_at.y) / 2; var was := position
	position = start_at.lerp(goal, lerpf(x, smoothstep(0.0, 1.0, x), 0.5)) + Vector3.UP * 4.0 * arch * x * (1.0 - x); velocity = Vector3.ZERO; pace = 0.0
	if not whoosh and t >= blow.windup - feel.blow.whoosh - NEAR: whoosh = true; events.swung.emit(self, weapon, blow_id, blow.strength)
	if x >= 1.0: flying = false; position = goal; apex = goal.y; super(dt)
	elif was.y > 0.0 and not alive(): flying = false
# Where it comes down: a little before him, where there is floor as high as his; otherwise as near to him as the floor allows.
func place_by(f: Node3D) -> Vector3:
	var map := get_world_3d().navigation_map; var his: Vector3 = f.position; his.y = f.ground_below() if f.in_air() else his.y; if NavigationServer3D.map_get_iteration_id(map) == 0: return his
	var back := (start_at - his) * Vector3(1, 0, 1); back = back.normalized() if back.length() > 0.1 else -f.forward() as Vector3; var near_ := Vector3.INF
	for side: float in SIDES: for part: float in [1.0, 0.7, 0.4]:
		var want: Vector3 = his + back.rotated(Vector3.UP, side) * float(blow.short) * part; var at := NavigationServer3D.map_get_closest_point(map, want)
		if absf(at.y - his.y) < 0.6 and flat_between(at, want) < 0.8 and clear(at, his): return at
		if near_ == Vector3.INF or at.distance_to(his) < near_.distance_to(his): near_ = at
	return near_
func clear(a: Vector3, b: Vector3) -> bool: return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a + Vector3.UP * 1.3, b + Vector3.UP * 1.3, WORLD)).is_empty()          # no stone between the blade and him
static func flat_between(a: Vector3, b: Vector3) -> float: return ((a - b) * Vector3(1, 0, 1)).length()
func receive(h: Dictionary) -> float:
	if h.get("arrow", false) and veiled(): h = h.merged({damage = h.damage * VEIL, stance = 0.0}, true)
	return super(h)
func kind() -> String: return "steel"
