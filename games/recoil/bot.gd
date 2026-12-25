extends Node3D
# One of the others: sees what is in front of the eyes, hears shots, needs a moment to react, and aims with a hand that
# has to settle. Nothing here knows more than somebody standing in that place could know.
const Figure := preload("figure.gd")
const Arsenal := preload("arsenal.gd")
# react: seconds until something seen is understood. off: how far wrong the first aim is, still: what is left of it (degrees)
const LEVELS := [
	{react = 0.72, off = 9.0, still = 3.0, calm = 1.5, turn = 190.0, hurts = 0.50, brave = 0.25, hear = 0.35, head = 0.02},
	{react = 0.44, off = 6.0, still = 1.75, calm = 2.2, turn = 260.0, hurts = 0.72, brave = 0.45, hear = 0.60, head = 0.08},
	{react = 0.29, off = 4.0, still = 1.10, calm = 3.2, turn = 340.0, hurts = 0.88, brave = 0.60, hear = 0.85, head = 0.18},
	{react = 0.19, off = 2.6, still = 0.68, calm = 4.6, turn = 440.0, hurts = 1.0, brave = 0.75, hear = 1.0, head = 0.30}]
const LOAD := {rifle = 2.2, smg = 1.8, shotgun = 2.9, sniper = 2.7, pistol = 1.6}
const REACH := {rifle = 60.0, smg = 34.0, shotgun = 15.0, sniper = 90.0, pistol = 30.0}
const THINK := 0.12
var war: Node3D; var town: Node3D
var fig := Figure.new(); var body := StaticBody3D.new(); var shape := CollisionShape3D.new(); var seen := VisibleOnScreenNotifier3D.new()
var team := 0; var tag := ""; var gun := "rifle"; var level := 1; var L: Dictionary = LEVELS[1]
var kind := "soldier"; var live := false; var up := false; var a := 0.0      # what the aim help wants to know
var hp := 100.0; var healed := 9.0; var back_in := 0.0; var safe := 0.0; var fresh := 0.0
var kills := 0; var deaths := 0; var points := 0; var streak := 0
var yaw := 0.0; var pitch := 0.0; var vel := Vector3.ZERO; var low := false; var loaded := 30; var loading := -1.0; var cool := 0.0; var burst := 0; var pause := 0.0; var last_shot := -9.0; var tagged := -9.0
var foe: Object = null; var known := {}; var err := Vector2.ZERO; var wobble := Vector2.ZERO; var on_for := 0.0; var high := false; var hurt_by := {}
var path := PackedVector3Array(); var leg := 0; var post := -1; var stay := 0.0; var look := Vector3.ZERO; var plan := "roam"; var plan_t := 0.0; var strafe := 0.0; var run := false
var wait := 0.0; var clock := 0.0; var stuck := 0.0; var stuck_at := Vector3.ZERO; var step_at := 0.0; var skip := 0; var owed := 0.0; var turn_v := 0.0; var glance := 0.0
var steep := 0.0; var shove := Vector3.ZERO; var real := Vector3.ZERO
var luck := RandomNumberGenerator.new()
# in a story: puppet: does what the list of cues says and nothing else; calm: at a post and suspecting nothing; boss: whoever to stay with
var puppet := false; var cue: Array = []; var calm := false; var wary := 0.0; var idle_act := ""; var idle_t := 0.0; var boss: Object = null; var force := 1.0; var fall_v := 0.0; var face_to := INF

func build(w: Node3D, who: String, colour: Color, field: Color) -> void:
	war = w; luck.randomize(); clock = luck.randf() * 9.0; wait = luck.randf() * THINK; add_child(fig); fig.setup(who, colour, field); fig.hold(gun)
	var c := CapsuleShape3D.new(); c.radius = 0.27; c.height = 1.7; shape.shape = c; shape.position.y = 0.88; body.collision_layer = 32; body.collision_mask = 0; body.set_meta("kind", "none"); body.add_child(shape); add_child(body); seen.aabb = AABB(Vector3(-1.2, -0.3, -1.2), Vector3(2.4, 2.4, 2.4)); add_child(seen); gone()
# ---- somebody has him from behind
var held := {}
func unaware(of: Object) -> bool: return foe != of and float(known.get(of, {}).get("see", 0.0)) < 0.9
func grab(by: Object) -> void: held = {t = 0.0, by = by, done = false}; foe = null; vel = Vector3.ZERO; real = Vector3.ZERO; loading = -1.0; low = false; fig.carry_ = "hand"; fig.act("stab_back_b"); path.clear(); war.sounds.at("gasp", eyes(), war.lens(), -4.0)
func _held(dt: float) -> void:
	held.t += dt; fig.acts(dt); var to := position + Vector3(fig.gone.x, 0, fig.gone.z); if not war.wall(position + Vector3(0, 0.5, 0), to + fig.gone.normalized() * 0.35 + Vector3(0, 0.5, 0)): position = to
	if held.t >= 0.46 and not held.done: held.done = true; hp = 0.0; live = false; up = false; shape.set_deferred("disabled", true); back_in = 6.0; war.downed(self, held.by, "knife", false, 0.6)
	if held.t >= 1.55: held = {}; fig.acting = ""; fig.fade = 0.0; fig.drop(Vector3.ZERO, Vector3.ZERO, "body", 0.0)
func let_go() -> void: if not held.is_empty() and not held.done: held = {}; fig.act("")
func gone() -> void: held = {}; visible = false; live = false; up = false; shape.disabled = true
func put(where: Vector3, turn: float) -> void:
	puppet = false; cue.clear(); calm = false; wary = 0.0; idle_act = ""; idle_t = 0.0; boss = null; force = 1.0; fall_v = 0.0; face_to = INF; if has_meta("aboard"): remove_meta("aboard")
	held = {}; fig.carry_ = "hand"; fig.acting = ""; fig.fade = 0.0; fig.stand(); fig.hold(gun); position = where; yaw = turn; pitch = 0.0; rotation = Vector3(0, yaw, 0); visible = true; live = true; up = true; shape.disabled = false; hp = 100.0; healed = 9.0; safe = 1.2; fresh = 0.0; vel = Vector3.ZERO; real = Vector3.ZERO; shove = Vector3.ZERO; strafe = 0.0; low = false; loaded = int(Arsenal.ALL[gun].mag); loading = -1.0; cool = 0.0; burst = 0; foe = null; known.clear(); hurt_by.clear(); path = PackedVector3Array(); leg = 0; stay = 0.0; plan = "roam"; plan_t = 0.0; streak = 0; stuck = 0.0; stuck_at = where; fig.raised = 0.0; fig.rush = 0.0; fig.duck = 0.0; fig.pace = 0.0; fig.pose(0.016, Vector3.ZERO)
# ---- what the rest wants to know about a body
func feet() -> Vector3: return global_position
func chest() -> Vector3: return fig.global_transform * fig.P[Figure.CHEST]
func eyes() -> Vector3: return global_position + Vector3(0, lerpf(1.62, 1.02, fig.duck), 0)
func motion() -> Vector3: return vel
func middle() -> Vector3: return chest()
func size_() -> float: return 0.30
func aim() -> Vector3: return Basis.from_euler(Vector3(pitch, yaw, 0)) * Vector3.FORWARD
func ray(from: Vector3, dir: Vector3, far: float) -> Dictionary:
	if not live or war.friends(war.me, self): return {}
	var r := fig.find(from, dir, far); if r.is_empty(): return r
	r.kind = "flesh"; r.head = r.spot == "head"; r.front = true; return r
func hit(much: float, h: Dictionary, dir: Vector3) -> Dictionary:      # by the one behind the screen
	if h.get("spot", "body") == "limb": much *= 0.85
	return take(much, war.me, dir, h.get("spot", "body"), h.get("with", war.man.id()), h.get("d", 1.0))
func take(much: float, by: Object, dir: Vector3, spot: String, with: String, far: float) -> Dictionary:
	if by == war.me and war.man.better("tag", 0.0) > 0.0: tagged = war.clock + war.man.better("tag", 0.0)
	if not live or safe > 0.0: return {killed = false, points = 0, live = false}
	if calm and war.tale: war.tale.woken(self)
	hp -= much; healed = 0.0; fig.hurt(dir, much / 60.0); hurt_by[by] = hurt_by.get(by, 0.0) + much
	if hp <= 0.0:
		live = false; up = false; shape.set_deferred("disabled", true); back_in = 4.2; fig.drop(vel, dir, spot, clampf(much / 45.0, 0.7, 2.6)); war.downed(self, by, with, spot == "head", far); return {killed = true, points = 100, live = true}
	if by.live: var k := know(by); k.see = maxf(k.see, 0.75); k.t = clock; k.at = by.feet(); if foe == null: look = by.chest(); glance = 1.2; stay = 0.0
	if hp < 38.0 and luck.randf() < 0.55 and plan != "away": hide_from(by)
	return {killed = false, points = 0, live = true}
func know(e: Object) -> Dictionary:
	if not known.has(e): known[e] = {see = 0.0, t = -99.0, at = Vector3.ZERO, on = false, heard = -99.0}
	return known[e]
func hear(e: Object, where: Vector3, loud: float) -> void:
	if not live or foe != null or calm or puppet or global_position.distance_to(where) > loud: return
	var k := know(e); k.heard = clock; k.at = where + Vector3(luck.randf_range(-2, 2), 0, luck.randf_range(-2, 2)); if luck.randf() < 0.5 * float(L.hear): look = where + Vector3(0, 1.2, 0); glance = 0.9
	if plan == "roam" and luck.randf() < 0.22 * float(L.hear): plan = "seek"; plan_t = 7.0; go(k.at)

# ---- deciding
func think() -> void:
	var from := eyes(); var fwd := aim(); var best: Object = null; var score := INF; var last: Object = null; var fresh_t := -99.0
	for e: Object in war.against(self):
		if not e.live: known.erase(e); if foe == e: drop_foe()
		if not e.live: continue
		var k := know(e); var c: Vector3 = e.chest(); var to := c - from; var far := to.length(); var ang := fwd.angle_to(to); var sees := false
		if far < 80.0 and (ang < 1.05 or far < 2.2 or e == foe or clock - k.t < 0.5): sees = not war.wall(from, c) or not war.wall(from, e.eyes())
		k.on = sees
		if sees: k.t = clock; k.at = e.feet(); k.see = minf(1.0, k.see + THINK / (float(L.react) * (0.55 + far / 38.0) * (1.0 + 0.7 * ang)))
		else: k.see = maxf(0.0, k.see - THINK * 0.22)
		if sees and k.see >= 1.0: var s := far * (0.55 if e == foe else 1.0) * (0.6 if hurt_by.has(e) else 1.0); if s < score: score = s; best = e
		if k.t > fresh_t and clock - k.t < 6.0: fresh_t = k.t; last = e
	if best and best != foe:
		foe = best; on_for = 0.0; var w := luck.randf() * TAU; err = Vector2(cos(w), sin(w) * 0.6) * float(L.off) * luck.randf_range(0.7, 1.2); high = luck.randf() < float(L.head); burst = 0; pause = 0.0; plan = "fight"; plan_t = 0.0
	elif best == null and foe != null:
		if not known.has(foe) or clock - known[foe].t > 1.1: drop_foe(); if last and plan != "away": plan = "seek"; plan_t = 5.0; go(known[last].at)
	if foe: moves()
	elif plan == "away":
		if plan_t <= 0.0 or arrived(): plan = "wait"; plan_t = 2.6 + luck.randf() * 1.4; low = luck.randf() < 0.6
	elif plan == "wait":
		if plan_t <= 0.0: plan = "roam"; path.clear(); low = false
	elif plan == "seek":
		if plan_t <= 0.0 or arrived(): plan = "roam"; stay = 0.4; path.clear()
	elif arrived():
		if stay <= 0.0: roam()
	if loaded < int(Arsenal.ALL[gun].mag) * 0.55 and foe == null and loading < 0.0 and clock - fresh_t > 1.0: loading = 0.0
func drop_foe() -> void: foe = null; low = false; plan = "roam"; path.clear(); stay = 0.35
func arrived() -> bool: return leg >= path.size()
func roam() -> void:
	if boss:                              # stays close, a little to the side and never in the line of fire
		var side := Basis(Vector3.UP, war.man.yaw) * Vector3(2.4 if luck.randf() < 0.5 else -2.4, 0, luck.randf_range(-0.5, 2.6)); post = -1
		if boss.feet().distance_to(global_position) > 5.0: go(boss.feet() + side); run = true; stay = 0.5
		else: stay = 0.6
		return
	var best := -1; var score := -INF; var spots: Array = town.posts; var pull: Vector3 = war.heat(self)
	for t in 9:
		var i := luck.randi() % spots.size(); var p: Vector3 = spots[i][0]; var d := p.distance_to(global_position); if i == post or d < 5.0 or war.taken(self, i): continue
		var s := luck.randf() * 14.0 - absf(d - 17.0) * 0.5 - p.distance_to(pull) * (0.25 + 0.55 * float(L.brave)); if s > score: score = s; best = i
	if best < 0: var other: Array = town.spare(); go(other[luck.randi() % other.size()]); post = -1; run = true; return
	post = best; go(spots[best][0]); run = luck.randf() < 0.75; stay = luck.randf_range(0.8, 3.6) if luck.randf() < 0.6 else 0.05
func go(to: Vector3) -> void: path = town.way(global_position, town.near(to)); leg = 1; run = true; stuck = 0.0
func hide_from(e: Object) -> void:
	var best := Vector3.INF; var score := INF; var from: Vector3 = e.eyes()
	for q: Array in town.posts:
		var p: Vector3 = q[0]; var d := p.distance_to(global_position); if d > 16.0 or d < 2.0 or d >= score: continue
		if war.wall(from, p + Vector3(0, 1.1, 0)): score = d; best = p
	if best != Vector3.INF: plan = "away"; plan_t = 3.4; go(best); low = false
func moves() -> void:                 # what the feet do while the hands shoot
	if plan == "away": if plan_t <= 0.0 or arrived(): plan = "fight"; plan_t = 0.0
	if plan == "away" or plan_t > 0.0: return
	if boss and boss.feet().distance_to(global_position) > 7.0: go(boss.feet() + Basis(Vector3.UP, war.man.yaw) * Vector3(2.0 if luck.randf() < 0.5 else -2.0, 0, 1.5)); run = true; plan = "fight"; plan_t = 0.8; strafe = 0.0; low = false; return
	var far: float = foe.feet().distance_to(global_position); var r := luck.randf(); plan = "fight"; plan_t = luck.randf_range(0.5, 1.3); strafe = 0.0; low = false; path.clear()
	if far > float(REACH[gun]) * 0.8 or (gun in ["smg", "shotgun"] and far > 9.0 and r < 0.35 + 0.5 * float(L.brave)) or r < 0.12 * float(L.brave): go(foe.feet()); run = false; plan_t = 0.9
	elif far > 13.0 and r < 0.38 or gun == "sniper" and r < 0.7: low = true; plan_t *= 1.5
	else:
		var l := clear(-1.0); var c := clear(1.0); if maxf(l, c) < 0.8: plan_t = maxf(plan_t, 0.9); low = luck.randf() < 0.35      # no room either way: stand and shoot
		else: strafe = -1.0 if l > c + 0.6 else 1.0 if c > l + 0.6 else (1.0 if luck.randf() < 0.5 else -1.0); plan_t = clampf((l if strafe < 0.0 else c) / 3.0 + 0.15, 0.45, 1.5)
func clear(side: float) -> float:      # how far one could step that way
	var d := Basis(Vector3.UP, yaw) * Vector3(side, 0, 0.15); var got := 0.0
	for i in 5:
		var p := position + d * (0.6 * (i + 1)); var ok: Vector3 = town.near(p); if absf(ok.y - p.y) > 0.7 or Vector2(ok.x - p.x, ok.z - p.z).length() > 0.05: break
		got = 0.6 * (i + 1)
	return got

# ---- one picture
func step(dt: float) -> void:
	clock += dt; fresh += dt
	if not held.is_empty(): _held(dt); return
	if not live:
		if visible: fig.fall(dt); fig.mat.set_shader_parameter("fade", smoothstep(0.7, 0.1, back_in))
		return
	if puppet or calm: _told(dt); return
	safe = maxf(0.0, safe - dt); healed += dt; plan_t -= dt; stay = stay - dt if arrived() else stay; glance -= dt; if healed > 5.0: hp = minf(100.0, hp + dt * 30.0)
	wait -= dt; if wait <= 0.0: wait += THINK; think()
	walk(dt); off_walls(dt); turn(dt); trigger(dt)
	# out of sight nobody needs the fingers, and not every picture
	owed += dt; skip += 1; var shown := seen.is_on_screen() or DisplayServer.get_name() == "headless"; if not shown and skip % 3 != 0: return
	fig.raised = move_toward(fig.raised, 0.0 if run and foe == null and vel.length() > 3.2 else 1.0 if foe or plan in ["seek", "wait"] or glance > 0.0 else 0.35, owed * 5.0); fig.rush = move_toward(fig.rush, 1.0 if run and foe == null and vel.length() > 3.2 and loading < 0.0 else 0.0, owed * 5.0); fig.duck = move_toward(fig.duck, 1.0 if low else 0.0, owed * 4.5); fig.pitch = pitch; fig.reload = loading / float(LOAD[gun]) if loading >= 0.0 else -1.0; room_for_gun(owed); fig.pose(owed, real, shown); owed = 0.0
# What somebody else decided: go there, do this, wait. One after the other.
func does(what: String) -> bool: return not cue.is_empty() and cue[0].get("act", "") == what and cue[0].has("t")
func _told(dt: float) -> void:
	clock += 0.0; var floor_: bool = not has_meta("aboard"); var posed := false
	if calm:
		if idle_act != "":
			idle_t -= dt; if idle_t <= 0.0: fig.carry_ = "back"; fig.act(idle_act); idle_t = float(fig.Moves.length(idle_act))
			fig.acts(dt); return
	elif not cue.is_empty():
		var q: Dictionary = cue[0]; var new := not q.has("t"); if new: q.t = 0.0; q.from = position
		q.t += dt
		if q.has("to"):
			if new: path = PackedVector3Array([position, q.to]) if q.get("straight", false) else town.way(position, town.near(q.to)); leg = 1; if path.is_empty(): q.erase("t"); return      # the map of the ways is not awake yet
			var to := Vector3.ZERO; while leg < path.size(): to = path[leg] - position; to.y = 0.0; if to.length() > (0.10 if leg == path.size() - 1 else 0.35): break
			else: leg += 1
			if leg >= path.size() or q.t > 25.0: path.clear(); leg = 0; if q.has("yaw"): face_to = q.yaw
			if path.is_empty(): cue.pop_front(); if not cue.is_empty() and not cue[0].has("wait") or q.get("fast", false): posed = false
			if not path.is_empty():
				var fast: float = 6.5 if q.get("fast", false) else 2.1 if q.get("sneak", false) else 4.4; low = q.get("sneak", false); if cue.size() < 2 or not cue[1].has("act"): fast = minf(fast, 1.2 + to.length() * 4.0) if leg == path.size() - 1 else fast
				vel = vel.move_toward(to.normalized() * fast, dt * 18.0); face_to = atan2(-to.x, -to.z); run = fast > 4.0
		elif q.has("act"):
			if new: fig.carry_ = "hand" if q.act.begins_with("stab") else "back"; fig.act(q.act); vel = Vector3.ZERO; q.yaw0 = yaw
			var u := clampf(q.t / float(q.long), 0.0, 1.0); var on := smoothstep(0.0, 1.0, minf(1.0, q.t / 0.18)); yaw = lerp_angle(q.yaw0, q.get("yaw", yaw), on); rotation.y = yaw; fig.acts(dt); position += Vector3(fig.gone.x, 0, fig.gone.z)
			if q.has("at"): position = position.lerp(q.at, 1.0 - exp(-dt * 14.0)) if q.t < 0.35 else position
			if q.has("ahead"): var f := Vector3(-sin(yaw), 0, -cos(yaw)); var g := smoothstep(0.35, 1.0, u); position = (q.from as Vector3) + f * float(q.ahead) * g + Vector3(0, float(q.rise) * smoothstep(0.0, 0.62, u), 0)
			if q.has("over"): fig.position.y = (float(q.over) - 1.0) * sin(u * PI)
			posed = true; floor_ = false; face_to = yaw
			if u >= 1.0: fig.position.y = 0.0; cue.pop_front(); var f := Vector3(-sin(yaw), 0, -cos(yaw)); vel = f * 3.4 if q.has("over") else Vector3.ZERO; fall_v = 0.0
		elif q.has("hop"):              # onto something that moves
			if new and absf(position.z - town.tail) > 5.2: q.erase("t"); vel = vel.move_toward(Vector3.ZERO, dt * 16.0)
			else:
				var u := clampf(q.t / float(q.long), 0.0, 1.0); var end := Vector3(q.hop.x, q.hop.y, clampf(q.from.z - 2.0, town.tail - 3.0, town.tail + 3.5)); position = (q.from as Vector3).lerp(end, u) + Vector3(0, 0.75 * sin(u * PI), 0); vel = (end - q.from) / float(q.long); face_to = atan2(-vel.x, -vel.z); floor_ = false; if u >= 1.0: cue.pop_front(); vel = Vector3.ZERO; low = true; set_meta("aboard", true)
		else: vel = vel.move_toward(Vector3.ZERO, dt * 16.0); if q.t >= float(q.wait): cue.pop_front()
	else: vel = vel.move_toward(Vector3.ZERO, dt * 16.0)
	if floor_:
		position += Vector3(vel.x, 0, vel.z) * dt; var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(position + Vector3(0, 0.7, 0), position + Vector3(0, -6.0, 0), 16)); var y: float = h.position.y if h else 0.0
		if position.y - y > 0.28 or fall_v < 0.0: fall_v -= 17.0 * dt; position.y = maxf(y, position.y + fall_v * dt); if position.y <= y: fall_v = 0.0; war.steps(self, 5.0)
		else: position.y = lerpf(position.y, y, 1.0 - exp(-dt * 18.0))
	step_at += Vector2(vel.x, vel.z).length() * dt; if step_at > (1.35 if vel.length() < 4.0 else 1.95): step_at = 0.0; if not low: war.steps(self, vel.length())
	if posed: return
	if face_to != INF: yaw = wrapf(yaw + clampf(wrapf(face_to - yaw, -PI, PI) * 9.0, -7.0, 7.0) * dt, -PI, PI); rotation.y = yaw
	pitch = lerpf(pitch, 0.0, 1.0 - exp(-dt * 6.0)); real = real.lerp(vel, 1.0 - exp(-dt * 16.0)); var quick := vel.length() > 3.2; fig.raised = move_toward(fig.raised, 0.0 if quick else 0.30, dt * 4.0); fig.rush = move_toward(fig.rush, 1.0 if quick else 0.0, dt * 5.0); fig.duck = move_toward(fig.duck, 1.0 if low else 0.0, dt * 4.5); fig.pitch = pitch; fig.reload = -1.0; fig.tight = move_toward(fig.tight, 0.0, dt * 4.0); fig.pose(dt, real)
# Nobody holds a barrel into a wall: with something right in front of it, it comes up and in to the chest, and there is no shot from there.
func room_for_gun(dt: float) -> void:
	var c := chest(); var to: Vector3 = fig.global_transform * fig.tip; var d := to - c; var blocked := false
	if d.length() > 0.05: blocked = not get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(c, to + d.normalized() * 0.22, 16)).is_empty()
	fig.tight = move_toward(fig.tight, 1.0 if blocked else 0.0, dt * (16.0 if blocked else 4.0))
	fig.steps_ = steep > 0.0; steep = maxf(0.0, steep - dt)
func walk(dt: float) -> void:
	var want := Vector3.ZERO; var p := position
	if leg < path.size():
		var to := path[leg] - p; to.y = 0.0
		if to.length() < 0.22 or (leg + 1 < path.size() and (path[leg + 1] - path[leg]).dot(p - path[leg]) > 0.0 and to.length() < 0.6): leg += 1
		if leg < path.size(): to = path[leg] - p; to.y = 0.0; want = to.normalized()
	var pace := 0.0
	if want != Vector3.ZERO: pace = 4.6 if boss and foe else 3.1 if foe and plan != "away" else 5.9 if run and plan in ["away"] else 5.2 if run and glance <= 0.0 else 2.6 if plan != "seek" else 3.4
	elif foe and strafe != 0.0: want = Basis(Vector3.UP, yaw) * Vector3(strafe, 0, 0.15); pace = 2.9 if level > 0 else 2.0
	if low: pace = minf(pace, 1.5)
	if loading >= 0.0 and foe: pace = maxf(pace, 2.4)
	pace *= float(Arsenal.ALL[gun].walk); shove = shove.lerp(war.room(self), 1.0 - exp(-dt * 7.0)); var apart := shove; vel = vel.move_toward(want * pace, dt * (20.0 if want != Vector3.ZERO else 15.0)); var go_ := vel + apart; if go_.length() < 0.03: vel = Vector3.ZERO; real = real.lerp(Vector3.ZERO, 1.0 - exp(-dt * 14.0)); return
	var next := p + go_ * dt
	if strafe != 0.0 and leg >= path.size() or apart.length() > 0.05:      # off the known way: only where there is floor
		var ok: Vector3 = town.near(next); if absf(ok.y - next.y) > 0.7 or Vector2(ok.x - next.x, ok.z - next.z).length() > 0.05: var gap := Vector3(ok.x - next.x, 0, ok.z - next.z); var in_ := gap.normalized(); go_ -= in_ * minf(0.0, go_.dot(in_)); next = p + go_ * dt + (in_ * minf(gap.length(), 0.9 * dt) if absf(ok.y - next.y) < 0.7 else Vector3.ZERO); if strafe != 0.0 and leg >= path.size(): strafe = 0.0; plan_t = clampf(plan_t, 0.35, 0.8)
	var down := PhysicsRayQueryParameters3D.create(next + Vector3(0, 0.75, 0), next + Vector3(0, -0.9, 0), 16); var h := get_world_3d().direct_space_state.intersect_ray(down); if h: next.y = lerpf(p.y, h.position.y, 1.0 - exp(-dt * 18.0))
	var over := Vector2(next.x - p.x, next.z - p.z).limit_length(6.6 * dt); next.x = p.x + over.x; next.z = p.z + over.y      # never a leap
	var did := (next - p) / maxf(dt, 0.001); did.y = 0.0; real = real.lerp(did, 1.0 - exp(-dt * 16.0)); if did.length() < vel.length() * 0.5: vel = vel.lerp(did, 1.0 - exp(-dt * 10.0))
	if absf(next.y - p.y) > 0.12 * Vector2(next.x - p.x, next.z - p.z).length() + 0.0005: steep = 0.6
	position = next; stuck += dt
	if stuck > 1.0:
		if want != Vector3.ZERO and leg < path.size() and stuck_at.distance_to(position) < 0.35: path.clear(); stay = 0.0; plan = "roam" if foe == null else plan
		stuck = 0.0; stuck_at = position
	step_at += Vector2(next.x - p.x, next.z - p.z).length(); if step_at > (1.35 if vel.length() < 4.0 else 1.95): step_at = 0.0; if not low: war.steps(self, vel.length())
# Room for the feet and the elbows: one look a picture, all the way round in eight. Too near to a wall, he moves off it.
var probe := 0
func off_walls(dt: float) -> void:
	probe = (probe + 3) % 8; var d := Vector3(sin(probe * PI / 4), 0, cos(probe * PI / 4)); var from := position + Vector3(0, 0.42, 0)
	var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + d * 0.42, 16)); if h.is_empty() or absf(h.normal.y) > 0.4: return
	var n := Vector3(h.normal.x, 0, h.normal.z).normalized(); var gap: float = 0.38 - (from - h.position).dot(n); if gap <= 0.0: return
	var to := position + n * minf(gap, 2.4 * dt); var ok: Vector3 = town.near(to); if absf(ok.y - to.y) < 0.7 and Vector2(ok.x - to.x, ok.z - to.z).length() < 0.05: position = to
func turn(dt: float) -> void:
	var to := Vector3.ZERO; var most := deg_to_rad(float(L.turn)); wobble = Vector2(sin(clock * 1.9 + tag.length()) + 0.6 * sin(clock * 4.3), cos(clock * 1.6) + 0.5 * sin(clock * 3.7)) * 0.62
	if foe:
		var k: Dictionary = known.get(foe, {}); var v: Vector3 = foe.motion(); var e: Vector3 = foe.eyes() + Vector3(0, 0.02, 0) if high else foe.chest() + Vector3(0, -0.06, 0); var far := e.distance_to(eyes()); on_for = on_for + dt if k.get("on", false) else 0.0
		if not k.get("on", false): e = k.at + Vector3(0, 1.25, 0)
		var side := (v - vel).slide((e - eyes()).normalized()).length() / maxf(far, 2.0); var still: float = float(L.still) * (0.40 if gun == "sniper" else 1.0) * (1.0 + 9.0 * side) * (1.25 if vel.length() > 1.0 else 1.0) * (0.8 if low else 1.0); err = err.lerp(wobble * still, 1.0 - exp(-dt * float(L.calm))); to = e - eyes()
	elif glance > 0.0: to = look - eyes()
	elif leg < path.size():
		var i := mini(leg + (1 if path[leg].distance_to(position) < 2.0 else 0), path.size() - 1); to = path[i] - position; to.y = 0.0; to = to.normalized() + Vector3(0, clampf((path[i].y - position.y) * 0.12, -0.2, 0.2), 0); err = Vector2(sin(clock * 0.9) * 11.0, 0) if not run else Vector2.ZERO
	elif post >= 0: to = town.posts[post][1] - position; to.y = 0.0; err = Vector2(sin(clock * 0.7) * 24.0, 0)
	if to.length() < 0.05: return
	var wy := atan2(-to.x, -to.z) + deg_to_rad(err.x); var wp := asin(clampf(to.normalized().y, -1.0, 1.0)) + deg_to_rad(err.y); var dy := wrapf(wy - yaw, -PI, PI); var fast := clampf(dy * (13.0 if foe else 6.0), -most, most); turn_v = lerpf(turn_v, fast, 1.0 - exp(-dt * 22.0)); if absf(turn_v * dt) > absf(dy): turn_v = dy / maxf(dt, 0.001)
	yaw = wrapf(yaw + turn_v * dt, -PI, PI); pitch = lerpf(pitch, clampf(wp, -1.1, 1.1), 1.0 - exp(-dt * 12.0)); rotation.y = yaw
func trigger(dt: float) -> void:
	cool -= dt; pause -= dt; var it: Dictionary = Arsenal.ALL[gun]
	if loading >= 0.0: loading += dt; if loading >= float(LOAD[gun]): loading = -1.0; loaded = int(it.mag)
	if loading >= 0.0 or foe == null or plan == "away" and run: return
	if loaded <= 0: loading = 0.0; war.click(self); return
	var k: Dictionary = known.get(foe, {}); if not k.get("on", false) or fig.raised < 0.85 or fig.tight > 0.35 or cool > 0.0 or pause > 0.0: return
	var to: Vector3 = foe.chest() - eyes(); var far := to.length(); var off := aim().angle_to(to); if not war.may(self): pause = 0.15; return
	var wide := atan(0.42 / far) + deg_to_rad(float(L.still)) * (0.5 if gun == "sniper" else 1.3); if off > wide or far > float(REACH[gun]) * 1.25 or on_for < (0.42 if gun == "sniper" else 0.0): return
	war.shoot(self, eyes(), aim(), gun, 0.35 + 0.5 * float(vel.length() > 1.0)); fig.shot(); last_shot = clock; loaded -= 1; cool = 60.0 / float(it.rate) * (1.0 if it.auto else 1.45 if level < 2 else 1.15); burst += 1; err += Vector2(luck.randf_range(-0.35, 0.35), 0.30) * float(it.view) * 1.4
	if it.auto and burst >= (3 if far > 26.0 else 5 if far > 11.0 else 11): burst = 0; pause = luck.randf_range(0.16, 0.42) * (1.5 - 0.3 * level)
