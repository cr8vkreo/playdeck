extends SceneTree
# Plays the first night the way somebody with a controller would. BEATS="0,1,2": which ones, each from its checkpoint
# and on to the next. Nothing is given to the player but eyes, a stick and buttons.
const Pads := preload("res://pads.gd")
class Hand extends Pads:
	var wish := {}
	func read(_dt: float) -> Dictionary: var o := blank(); o.pad = true; o.merge(wish, true); wish = {}; return o
var g: Node; var hand := Hand.new(); var bad := 0; var clock := 0.0; var path := PackedVector3Array(); var path_t := 0.0; var log_ := OS.has_environment("LOG"); var step_ := 0; var downs := 0; var inside := 0; var who := ""; var leaps := 0; var press_t := 0.0; var firing := 0.0; var worst := 100.0
func _initialize() -> void: run()
func seen() -> void: pass      # for a script that wants pictures
func wrong(s: String) -> void: bad += 1; print("WRONG ", s)
func turn(to: Vector3, quick := 9.0) -> float:      # the eyes, not faster than a thumb can do it
	var m: Node3D = g.man; var d: Vector3 = to - m.cam.global_position; var y := atan2(-d.x, -d.z); var p := atan2(d.y, Vector2(d.x, d.z).length()); var a := wrapf(y - m.yaw, -PI, PI); m.yaw = wrapf(m.yaw + clampf(a * 0.22, -quick / 60.0, quick / 60.0), -PI, PI); m.pitch = lerpf(m.pitch, p, 0.2); return absf(a)
func walk(to: Vector3, fast := 1.0, straight := false) -> float:
	var m: Node3D = g.man; path_t -= 1.0 / 60.0; var far := Vector2(to.x - m.position.x, to.z - m.position.z).length()
	if path_t <= 0.0: path = PackedVector3Array([m.position, to]) if straight else g.freight.way(m.position, g.freight.near(to)); path_t = 0.4
	var next := to; for q: Vector3 in path.slice(1): if Vector2(q.x - m.position.x, q.z - m.position.z).length() > 0.45: next = q; break
	var d := next - m.position; d.y = 0.0; d = d.normalized(); hand.wish.move = Vector2(d.dot(m.aside()), d.dot(m.ahead())) * fast if far > 0.12 else Vector2.ZERO; return far
func see(to: Vector3) -> void:
	var n := to; for q: Vector3 in path.slice(1): if Vector2(q.x - g.man.position.x, q.z - g.man.position.z).length() > 1.0: n = q; break
	turn(Vector3(n.x, g.man.position.y + 1.5, n.z))
func shoot() -> bool:          # whoever can be seen
	var m: Node3D = g.man; var best: Node3D = null; var score := INF
	for b: Node3D in g.war.bots: if b.live and b.team == 1 and not g.war.wall(m.cam.global_position, b.chest()): var d: float = b.position.distance_to(m.position); if d < score: score = d; best = b
	if best == null: firing = 0.0; return false
	firing += 1.0 / 60.0; var at: Vector3 = best.chest() + Vector3(sin(clock * 3.1), sin(clock * 2.3), cos(clock * 2.7)) * 0.10 * clampf(score / 14.0, 0.3, 1.5); var off := turn(at, 5.0); hand.wish.aim = score > 5.0; if off < 0.05 and firing > 0.28: hand.wish.fire = true; hand.wish.fired = fmod(clock, 0.16) < 0.017
	return true
func close() -> void:              # nobody stands in anybody
	if g.tale.film or not g.man.hold_.is_empty(): return
	var all: Array = [[g.man.position, "you"]]; for b: Node3D in g.war.bots: if b.live and b.held.is_empty() and not b.puppet: all.append([b.position, b.name])
	for i in all.size(): for k in range(i + 1, all.size()): var a: Vector3 = all[i][0]; var c: Vector3 = all[k][0]; if absf(a.y - c.y) < 1.0 and Vector2(a.x - c.x, a.z - c.z).length() < 0.42: inside += 1; who = "%s and %s at %s" % [all[i][1], all[k][1], a.snapped(Vector3.ONE * 0.1)]
func run() -> void:
	seed(7); g = load("res://Ring.tscn").instantiate(); root.add_child(g); await process_frame; g.pads = hand; g.set_.level = OS.get_environment("LEVEL").to_int() if OS.has_environment("LEVEL") else 1
	var beats: Array = Array((OS.get_environment("BEATS") if OS.has_environment("BEATS") else "0").split(",")).map(func (s: String) -> int: return s.to_int()); g.set_.role = OS.get_environment("ROLE") if OS.has_environment("ROLE") else "assault"
	for b: int in beats:
		if not g.tale.on: g.to_tale(b); for i in 6: await process_frame
		elif g.tale.beat != b: g.tale.start(b)
		var t := 0.0; step_ = 0; var falls: int = g.tale.whole.falls; var most: float = [45.0, 60.0, 70.0, 150.0, 90.0, 60.0, 40.0][b]; path_t = 0.0; var was: Vector3 = g.man.position; var leap := 0; var shown := ""
		while g.tale.on and g.tale.beat == b and g.mode == "game" and t < most:
			if g.tale.dead_wait > 0.0: step_ = 0
			play(b, t); await process_frame; seen(); t += 1.0 / 60.0; clock += 1.0 / 60.0; close(); worst = minf(worst, g.war.me.hp); var m: Vector3 = g.man.position; if b > 0 and b < 6 and m.distance_to(was) > 0.6 and g.war.me.live and g.tale.t > 0.2: leap += 1
			was = m; if m.y < -0.5: wrong("fell through the ground at %s" % m); break
			if g.tale.cap.text != shown and log_: shown = g.tale.cap.text; print("  %.1f %s: %s" % [t, g.tale.cap.who, shown])
			if log_ and fmod(t, 3.0) < 0.0167: print("  %.1f  you %s  mate %s %d  tail %.0f  hp %.0f  against %d  %s  [%s] %d" % [t, g.man.position.snapped(Vector3.ONE * 0.1), g.tale.mate.position.snapped(Vector3.ONE * 0.1), g.tale.mate.cue.size(), g.freight.tail, g.war.me.hp, g.tale.standing(), g.tale.goal, g.tale.ask, step_])
		print("%-22s %5.1f s   went down %d   lowest %d   alarm %s" % [g.tale.BEATS[b], t, g.tale.whole.falls - falls, int(worst), g.tale.whole.loud]); if t >= most: wrong("never got to the end of " + g.tale.BEATS[b] + " at %s, step %d, goal %s" % [g.man.position, step_, g.tale.goal])
		if leap > 0: wrong("jumped from one place to another, %d times" % leap)
		if inside > 12: wrong("%d times somebody stood in somebody, last %s" % [inside, who])
		inside = 0; downs += g.tale.whole.falls - falls; worst = 100.0
	if 6 in beats and g.mode != "over": wrong("the last page never came")
	var p := OS.get_environment("PART"); print("RECOIL %s ALL GOOD" % p if bad == 0 else "RECOIL %s %d WRONG" % [p, bad]); quit()
func knife() -> void: if clock > press_t: hand.wish.hit = true; press_t = clock + 0.4
func jump() -> void: if clock > press_t: hand.wish.jumped = true; hand.wish.jump = true; press_t = clock + 0.35
func use() -> void: if clock > press_t: hand.wish.reloaded = true; hand.wish.reload = true; press_t = clock + 0.5
func play(b: int, t: float) -> void:
	var m: Node3D = g.man; var s: Node = g.tale; if not g.war.me.live: return
	match b:
		1:
			var a: Node3D = s.guards[0]
			if OS.has_environment("LOUD") and t > 7.0 and not s.told.has("heard"): shoot(); return
			if s.told.has("heard"):
				if not shoot(): walk(Vector3(3.6, 0, 33.0)); see(Vector3(3.6, 0, 33.0))
			elif a.live:
				if t < 6.0: walk(Vector3(1.9, 0, 56.0), 0.6, true); see(Vector3(1.9, 0, 50.0)); return
				if m.from_behind() == a: knife()
				else: walk(a.position + Vector3(0.2, 0, 1.2), 0.42); turn(a.chest())
			elif m.hold_.is_empty() and (s.told.has("clean") or not shoot()): walk(Vector3(3.6, 0, 33.0)); see(Vector3(3.6, 0, 30.0))
		2:
			var a: Node3D = s.guards[-1]
			if s.told.has("read"): turn(Vector3(6.8, 1.5, 14.0)); return
			if m.position.z > 23.4:
				if step_ == 0: if walk(Vector3(5.0, 0, 25.6)) < 0.3: step_ = 1
				see(Vector3(5.0, 0, 20.0))
				if step_ == 1: turn(Vector3(5.0, 1.4, 16.0)); hand.wish.move = Vector2(0, 0.8); jump()
			elif a.live and a.calm:
				if m.from_behind() == a: knife()
				else: walk(a.position + Vector3(0.0, 0, 1.3), 0.4, true); turn(a.chest())
			elif a.live: shoot()
			elif m.hold_.is_empty(): walk(Vector3(4.8, 0, 16.7), 0.6); turn(Vector3(4.8, 0.8, 15.6)); if s.ask != "": use()
		3:
			var to := Vector3(14.6, 0, -25.6)
			if shoot(): hand.wish.move = Vector2(sin(t * 1.7) * 0.9, 0.25 if g.war.me.hp > 45.0 else -0.8)
			else: walk(to, 1.0 if g.war.me.hp > 60.0 else 0.0); see(to)
		4:
			if s.blown >= 0.0 or s.planting >= 0: return
			var sees := shoot()
			if s.planted[0] and s.planted[1]:
				walk(Vector3(12.0, 0, -20.5))
				if not sees: see(Vector3(12.0, 0, -20.5))
			else:
				var leg: Vector3 = g.freight.LEGS[0 if not s.planted[0] else 1]
				if not sees or g.war.me.hp > 60.0: walk(leg + Vector3(0, 0, 1.3))
				if not sees: see(leg)
			if s.ask != "": use()
		5:
			var way := [[13.0, -46.0], [6.4, -52.4, 1], [5.4, -65.2, 1], [5.3, -82.6, 1], [5.5, -96.6, 1], [5.4, -108.6, 1], [5.6, -118.9, 1], [3.3, -125.5], [2.6, -138.0], [2.5, -151.0]]; var q: Array = way[mini(step_, way.size() - 1)]
			while step_ < way.size() - 1 and m.position.z < float(q[1]) + (0.0 if q.size() > 2 else 0.6): step_ += 1; q = way[step_]
			var to := Vector3(q[0], 0, q[1] - 0.6); walk(to, 1.0, true); turn(Vector3(q[0], m.position.y + 1.5, q[1] - 4.0)); hand.wish.run = true
			if q.size() > 2 and m.position.z < q[1] + 1.0: hand.wish.move = Vector2(0, 1); jump()
			if s.ask == "JUMP": jump()
