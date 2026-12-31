extends RefCounted
# What a foe wants. It sees where the player is and whether he stands or lies, never what he presses. It writes the same orders the hands of the player write.
# Asleep until somebody is in sight > comes > a blow that suits the distance > rests while circling. At most two strike at once, and never two in the same moment.
const PATH_EVERY := 0.25; const THINK := 0.2; const MOST := 2; const APART := 0.7; const HIGH := 0.9; const WALK := 0.5
var who: Node3D; var d: Dictionary; var target: Node3D; var dice := RandomNumberGenerator.new()
var awake := false; var seen_t := 0.0; var wait := 0.0; var clock := 0.0; var think_t := 0.0; var behind_t := 0.0; var side := 1.0; var side_t := 0.0; var follow: Array = []; var last := ""; var again := 0; var struck_at := -9.0; var fighting := false
var path_t := 0.0; var path_way := Vector3.ZERO

func begin(who_: Node3D, d_: Dictionary) -> void:
	who = who_; d = d_; awake = false; seen_t = 0.0; wait = 0.0; behind_t = 0.0; follow = []; last = ""; again = 0; struck_at = -9.0; fighting = false; clock = 0.0; side = 1.0 if dice.randf() < 0.5 else -1.0
func think(dt: float) -> void:
	clock += dt; var o: RefCounted = who.orders; o.way = Vector3.ZERO
	if not who.alive() or target == null: return
	if not target.alive(): o.foe = null; awake = false; seen_t = -1.0; return
	var to := target.global_position - who.global_position; var high := to.y; to.y = 0; var far := to.length()
	if not awake: wake(far, dt); return
	o.foe = target; var off := rad_to_deg(who.forward().angle_to(to)) if far > 0.05 else 0.0
	behind_t = behind_t + dt if off > 105.0 and far < 3.2 else 0.0
	if who.state != "ground":
		if who.state == "blow":
			fighting = true; if not follow.is_empty() and who.since() > who.blow.next - 0.2: o.press(follow.pop_front())
		elif who.state != "land": follow = []
		return
	if fighting: fighting = false; wait = dice.randf_range(d.wait[0], d.wait[1])
	wait -= dt; think_t -= dt
	if wait <= 0.0 and think_t <= 0.0 and absf(high) < HIGH and not target.state in ["down", "rise"]:
		think_t = THINK
		if my_turn(): choose(far, off)
	if o.pressed != "": return
	move(to, far, high, dt)
func wake(far: float, dt: float) -> void:
	if far < d.sight and sees(): seen_t += dt
	if seen_t > d.wake or who.health < who.health_all: awake = true; wait = 0.3
func alarm() -> void: seen_t = d.wake + 1.0          # an arrow went by: he knows from where
func sees() -> bool: return who.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(who.global_position + Vector3.UP * 1.6, target.global_position + Vector3.UP * 1.3, who.WORLD)).is_empty()
func my_turn() -> bool:
	var busy := 0
	for m: Node3D in who.mates:
		if m == who or not m.get("mind") or not m.alive(): continue
		busy += int(m.state == "blow"); if m.mind.clock - m.mind.struck_at < APART: return false
	return busy < MOST

func choose(far: float, off: float) -> void:
	var may := []; var sum := 0.0
	for c: Dictionary in d.choose:
		if far < c.near or far > c.far or off > c.angle or c.has("behind") and behind_t < c.behind or c.blow == last and c.blow != "" and again >= 2: continue
		may.append(c); sum += c.much
	var x := dice.randf() * sum
	for c: Dictionary in may:
		x -= c.much
		if x > 0.0: continue
		if c.blow == "": think_t = 0.5; return
		who.orders.press(c.blow); struck_at = clock; again = again + 1 if c.blow == last else 1; last = c.blow; follow = (c.then as Array).duplicate() if c.has("then") and dice.randf() < c.chance else []; return

# Near enough to strike when it is time, a little farther while he rests, always a little to one side.
func move(to: Vector3, far: float, high: float, dt: float) -> void:
	var o: RefCounted = who.orders; var ahead := to.normalized(); var resting := wait > 0.0 or not my_turn(); side_t -= dt
	if side_t <= 0.0: side_t = dice.randf_range(1.2, 2.6); side = -side if dice.randf() < 0.6 else side
	var keep: Array = d.keep; var across := ahead.cross(Vector3.UP) * side
	if resting and absf(high) < HIGH:
		if far < keep[0]: go((-ahead + across * 0.5).normalized() * WALK)
		elif far > keep[1] + 0.6: go(way_to(dt) * (1.0 if far > d.run_from else WALK))
		else: go(across * WALK)
	else: o.way = way_to(dt) * (1.0 if far > d.run_from else WALK) if far > 1.5 or absf(high) >= HIGH else Vector3.ZERO
# Sideways or back only where there is floor; otherwise round the other way.
func go(way: Vector3) -> void:
	var map := who.get_world_3d().navigation_map; var at := who.global_position + way.normalized() * 0.9
	if NavigationServer3D.map_get_iteration_id(map) > 0 and (NavigationServer3D.map_get_closest_point(map, at) - at).slide(Vector3.UP).length() > 0.25: side = -side; side_t = 1.5; return
	who.orders.way = way
func way_to(dt: float) -> Vector3:          # Godot's own navigation finds the way round pillars and up the stairs
	path_t -= dt
	if path_t <= 0.0 or path_way == Vector3.ZERO:
		path_t = PATH_EVERY; var from := who.global_position; path_way = target.global_position - from; var path := NavigationServer3D.map_get_path(who.get_world_3d().navigation_map, from, target.global_position, true)
		for p: Vector3 in path:
			if flat(p - from).length() > 0.4: path_way = p - from; break
		path_way = flat(path_way).normalized()
	return path_way
static func flat(v: Vector3) -> Vector3: return v * Vector3(1, 0, 1)
