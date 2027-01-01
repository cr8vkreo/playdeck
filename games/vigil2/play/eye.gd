extends Camera3D
# The camera behind the player, and the lock on a foe. Runs with the pictures, not with the rules: it only tells them where "forward" is.
const Moves := preload("moves.gd")
var who: Node3D; var foes: Array = []; var events: Node; var hands: Node
var turn := 0.0; var pitch := -12.0; var at := Vector3.ZERO; var dist := 4.2; var foe: Node3D; var blind := 0.0; var push := Vector3.ZERO; var push_left := 0.0; var ball := SphereShape3D.new(); var faded := false; var near_t := 0.0; var aim_t := 0.0          # how far the camera is over his shoulder, 0 to 1; since when he aims
var e: Dictionary = Moves.feel.eye; var tilt := 0.0; var beside := 0.0; var away := 0.0          # tilt: degrees it looks higher than it stands, at a tall one; locked and near: degrees past his left shoulder, where the weapon hand of the foe is; metres farther back for a tall one

func begin(who_: Node3D, foes_: Array, hands_: Node, events_: Node) -> void:
	who = who_; foes = foes_; hands = hands_; events = events_; fov = e.fov; near = 0.08; process_physics_priority = -5; ball.radius = e.ball; at = who.position; dist = e.back; turn = rad_to_deg(who.yaw) + 180.0; process_priority = 10; make_current()
	hands.look.connect(look_by); hands.lock.connect(lock); hands.flick.connect(flick)
func look_by(d: Vector2) -> void:
	if foe == null or who.bow.up and aim_t > 0.22: turn += d.x
	pitch = clampf(pitch + d.y, e.pitch_low, e.pitch_high)
func chest(f: Node3D) -> Vector3: return f.figure.global_position + Vector3.UP * f.tall * 0.72
func seen(f: Node3D) -> bool: return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(who.global_position + Vector3.UP * 1.6, chest(f), 1)).is_empty()
func lock() -> void:
	if foe: loose(); return
	var best: Node3D = null; var score := 0.6
	for f: Node3D in foes:
		var to := chest(f) - global_position
		if not f.alive() or f.global_position.distance_to(who.global_position) > e.lock_far or not seen(f): continue
		var off := (-global_basis.z).angle_to(to); if off < score: score = off; best = f
	if best: take(best)
	else: turn = rad_to_deg(who.yaw) + 180.0; pitch = -12.0          # nobody there: look where he looks
func take(f: Node3D) -> void: foe = f; who.orders.foe = f; blind = 0.0; events.locked.emit(f)
func loose() -> void: foe = null; if who: who.orders.foe = null; events.locked.emit(null)
func flick(side: float) -> void:
	if foe == null: return
	var best: Node3D = null; var least := INF; var own := unproject_position(chest(foe)).x
	for f: Node3D in foes:
		if f == foe or not f.alive() or is_position_behind(chest(f)) or f.global_position.distance_to(who.global_position) > e.lock_far or not seen(f): continue
		var off := (unproject_position(chest(f)).x - own) * side; if off > 0.0 and off < least: least = off; best = f
	if best: take(best)
func other() -> Node3D:
	var best: Node3D = null
	for f: Node3D in foes: if f.alive() and f.mind != null and f.global_position.distance_to(who.global_position) < e.lock_far and seen(f) and (best == null or f.global_position.distance_to(who.global_position) < best.global_position.distance_to(who.global_position)): best = f
	return best
func free_way(from: Vector3, way: Vector3) -> float:
	var q := PhysicsShapeQueryParameters3D.new(); q.shape = ball; q.transform = Transform3D(Basis(), from); q.motion = way; q.collision_mask = 1; return get_world_3d().direct_space_state.cast_motion(q)[0]
func by_somebody() -> bool:          # a foe is almost under the cross: the stick turns slower there. The arrow is never bent
	for f: Node3D in foes:
		if not f.alive(): continue
		var foot: Vector3 = f.figure.global_position; var far := foot.distance_to(global_position); var p := Geometry3D.get_closest_points_between_segments(global_position, global_position - basis.z * (far + 2.0), foot + Vector3.UP * 0.3, foot + Vector3.UP * f.tall * 0.95)
		if far < 60.0 and rad_to_deg(atan2(maxf(0.0, p[0].distance_to(p[1]) - f.half * 0.7), far)) < e.aim_near: return true
	return false
func _physics_process(_dt: float) -> void:          # what is under the cross, for the arrow; nothing nearer than he is
	if who == null or not who.bow.up: return
	var ahead := -global_basis.z; var from := global_position + ahead * (dist + 0.5); var q := PhysicsRayQueryParameters3D.create(from, from + ahead * 90.0, 3); q.exclude = [who.get_rid()]; var r := get_world_3d().direct_space_state.intersect_ray(q)
	who.orders.at = r.position if not r.is_empty() else from + ahead * 90.0
func kick(way: Vector3, much: float) -> void: push = way.normalized() * much; push_left = Moves.feel.kick.time
func _process(dt: float) -> void:
	if who == null: return
	var goal: Vector3 = who.figure.position; if at.distance_to(goal) > 6.0: at = goal
	var soft := 1.0 - exp(-dt / e.follow); at.x = lerpf(at.x, goal.x, soft); at.z = lerpf(at.z, goal.z, soft); at.y = lerpf(at.y, goal.y, 1.0 - exp(-dt / e.follow_up))
	if foe:
		blind = 0.0 if seen(foe) else blind + dt
		if not foe.alive() and other(): take(other())          # he is down: eyes on the next one
		elif not foe.alive() or blind > e.lock_blind or foe.global_position.distance_to(who.global_position) > e.lock_loose: loose()
		elif who.bow.up:          # over the shoulder: first the cross comes to the foe, then his hands decide
			if aim_t <= 0.22: var to := (chest(foe) - global_position).normalized(); var s := 1.0 - exp(-dt / 0.035); turn = rad_to_deg(lerp_angle(deg_to_rad(turn), atan2(-to.x, -to.z), s)); pitch = lerpf(pitch, rad_to_deg(asin(to.y)), s)
		else:
			var to := chest(foe) - at; var far := Vector2(to.x, to.z).length(); var s := 1.0 - exp(-dt / e.lock_turn); var n_ := smoothstep(e.lock_near[0], e.lock_near[1], far); var was := beside; beside = lerpf(beside, e.lock_side * n_, s)
			turn = rad_to_deg(lerp_angle(deg_to_rad(turn + was), atan2(-to.x, -to.z), s)) - beside; var lowest := rad_to_deg(asin(minf(1.0, (e.high - e.knees) / (e.back + away))))
			var want: float = e.lock_pitch - e.lock_down * n_ + rad_to_deg(atan2(to.y - 1.4, maxf(2.0, far))) * (0.9 if foe.in_air() else 0.6)
			pitch = lerpf(pitch, clampf(want, -45.0, minf(20.0, lowest)), s); tilt = lerpf(tilt, clampf(want - pitch, 0.0, e.tilt) if foe.tall > e.tall else 0.0, s)
	if foe == null or who.bow.up: var s := 1.0 - exp(-dt / e.lock_turn); beside = lerpf(beside, 0.0, s); tilt = lerpf(tilt, 0.0, s)
	away = move_toward(away, e.tall_back - e.back if foe and foe.tall > e.tall else 0.0, dt * 2.5)
	aim_t = aim_t + dt if who.bow.up else 0.0; near_t = move_toward(near_t, 1.0 if who.bow.up else 0.0, dt / e.aim_time); var n := smoothstep(0.0, 1.0, near_t); fov = lerpf(e.fov, e.aim_fov, n); var back: float = lerpf(e.back + away, e.aim_back, n)
	hands.fine = fov / e.fov; hands.slow = hands.fine * (e.aim_slow if who.bow.up and by_somebody() else 1.0)
	hands.yaw = deg_to_rad(turn + beside); basis = Basis.from_euler(Vector3(deg_to_rad(pitch), deg_to_rad(turn), 0)); var pivot: Vector3 = at + Vector3.UP * e.high
	if n > 0.0: pivot += basis.x * float(e.aim_side) * n * free_way(pivot, basis.x * float(e.aim_side))
	var way := basis.z * back
	var room: float = free_way(pivot, way) * back
	dist = room if room < dist else minf(room, dist + e.out * dt); position = pivot + basis.z * dist; if tilt > 0.01: basis = Basis.from_euler(Vector3(deg_to_rad(pitch + tilt), deg_to_rad(turn), 0))
	if push_left > 0.0: push_left -= dt; position += push * maxf(0.0, push_left / Moves.feel.kick.time)
	var close: bool = dist < e.fade + 0.35
	if close != faded: faded = close; for m: Node in who.figure.body.find_children("*", "GeometryInstance3D", true, false): (m as GeometryInstance3D).transparency = 0.75 if close else 0.0
