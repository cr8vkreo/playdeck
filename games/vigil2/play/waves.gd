extends Node
# Foes without end: when a group has fallen the next one comes, a little stronger each time (data/waves.json). The bodies are made once, when the arena opens, and used again.
# They come from empties Come_* of the arena when it has any, otherwise from any floor that leads to the player: far from him, and where the camera does not see it.
const Moves := preload("moves.gd")
const TRIES := 40; const TALL := 1.5
var ring: Node; var w: Dictionary = Moves.waves; var on := false; var step := 0; var to_come: Array = []; var wait := 0.0; var beaten := 0; var gates: Array = []
func begin(r: Node) -> void: ring = r; gates = r.arena.find_children("Come_*", "Node3D", true, false); r.events.died.connect(fell)
func start() -> void: on = true; step = 0; beaten = 0; to_come = (w.steps[0] as Array).duplicate(); wait = w.first; ring.events.beaten.emit(0)
func stop() -> void: on = false; to_come = []
func alive() -> int: return ring.foes.filter(func(f: Node3D) -> bool: return f.mind != null and f.alive()).size()
func fell(who: Node3D) -> void:
	if not on or who == ring.player or not who in ring.foes: return
	beaten += 1; ring.events.beaten.emit(beaten)
	if beaten % int(w.gift_every) == 0 and ring.player.alive(): give()
	if to_come.is_empty() and alive() == 0:
		step += 1; if step >= w.steps.size(): step = int(w.again)
		to_come = (w.steps[step] as Array).duplicate(); wait = w.next
func give() -> void:
	var p: Node3D = ring.player; var had: float = p.health; p.health = minf(p.health_all, p.health + float(w.gift.health)); p.bow.arrows = maxi(p.bow.arrows, mini(int(p.feel.bow.most), p.bow.arrows + int(w.gift.arrows))); ring.events.healed.emit(p, p.health - had)
func _physics_process(dt: float) -> void:
	if not on or to_come.is_empty() or not ring.player.alive(): return
	wait -= dt; if wait > 0.0 or alive() >= int(w.most): return
	var free: Array = ring.foes.filter(func(f: Node3D) -> bool: return f.sort == to_come[0] and f.state == "away")
	if free.is_empty(): return          # his body still lies there
	var at := place(); if at == Vector3.INF: wait = 0.3; return
	var f: Node3D = free[0]; var to: Vector3 = ring.player.global_position - at; to_come.pop_front(); wait = w.apart
	f.fresh(at, atan2(to.x, to.z)); f.mind.begin(f, f.who_he_is.mind); f.mind.target = ring.player; f.mind.awake = true; ring.events.came.emit(f)
# Where the next one appears. INF: nowhere just now.
func place() -> Vector3:
	var map: RID = ring.get_world_3d().navigation_map
	if NavigationServer3D.map_get_iteration_id(map) == 0: return Vector3.INF
	var best := Vector3.INF; var score := -INF; var here: Vector3 = ring.player.global_position; var list: Array = gates.map(func(g: Node3D) -> Vector3: return g.global_position)
	if not list.any(func(g: Vector3) -> bool: return good(g, here)): for i in TRIES: list.append(NavigationServer3D.map_get_random_point(map, 1, true))
	for at: Vector3 in list:
		if not good(at, here): continue
		var s := -at.distance_to(here) - (0.0 if hidden(at) else 100.0)          # hidden and near before far; in sight only when there is nothing else
		if s > score and leads(map, at): score = s; best = at
	return best
func good(at: Vector3, here: Vector3) -> bool:
	if absf(at.y - ring.start.y) > 0.5 or at.distance_to(here) < float(w.far if hidden(at) else w.seen_far): return false
	return ring.foes.all(func(f: Node3D) -> bool: return f.state == "away" or f.global_position.distance_to(at) > 2.5)
func hidden(at: Vector3) -> bool:
	var eye: Camera3D = ring.eye; var up := at + Vector3.UP * TALL
	if not eye.is_position_in_frustum(at) and not eye.is_position_in_frustum(up): return true
	return not ring.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye.global_position, up, 1)).is_empty()
func leads(map: RID, at: Vector3) -> bool:          # from here he can walk to where the player began, so he can walk everywhere the player can
	var path := NavigationServer3D.map_get_path(map, at, ring.start, true); return path.size() > 0 and path[-1].distance_to(ring.start) < 1.0
