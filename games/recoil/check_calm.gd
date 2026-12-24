extends SceneTree
# Do the others move like people? Counts what an eye would call twitching: feet that run while the body stands, side
# steps that turn round at once, a body or a weapon that shakes. LEVEL, SECS, SEEDS.
var DT := 1.0 / 60.0
const Fig := preload("figure.gd")
var bad := 0
func ok(b: bool, what: String) -> void: if not b: bad += 1; print("WRONG  ", what)
func env(k: String, d: String) -> String: return OS.get_environment(k) if OS.get_environment(k) != "" else d
func _initialize() -> void: go()
func go() -> void:
	DT = 1.0 / env("FPS", "60").to_float(); await process_frame
	# a hit on somebody who is only worked out now and then, on a slow machine: the body must come to rest
	for dt: float in [0.016, 0.04, 0.1, 0.15, 0.3]:
		var f: Node3D = Fig.new(); root.add_child(f); f.setup("trooper", Color.RED); f.hold("rifle"); f.pose(0.016, Vector3.ZERO); var most := 0.0; var t := 0.0
		for i in 4: f.hurt(Vector3(0.3, 0, -1), 0.6); f.pose(dt, Vector3.ZERO); most = maxf(most, f.flinch.length())
		while t < 2.0: f.pose(dt, Vector3.ZERO); t += dt; most = maxf(most, f.flinch.length())
		ok(most < 0.55 and f.flinch.length() < 0.01, "a hit at %.2f s a picture throws the body about: %.2f, still %.2f" % [dt, most, f.flinch.length()]); f.free()
	var g: Node3D = load("res://Ring.tscn").instantiate(); root.add_child(g); await process_frame; g.set_process(false); g.sounds.loud = 0.0; var war: Node3D = g.war
	seed(env("SEED", "1").to_int()); war.open({teams = env("SOLO", "") == "", bots = env("MANY", "5").to_int(), level = env("LEVEL", "1").to_int(), limit = 9999, minutes = 99.0}, true)
	for b: Node3D in war.bots: b.luck.seed = hash(b.tag)
	var m := {}; var live := 0.0; var n := {slide = 0.0, treadmill = 0.0, turnback = 0, legflip = 0, yawshake = 0, headshake = 0, gunshake = 0, plans = 0, hop = 0}; var where := {}
	for i in int(env("SECS", "60").to_float() / DT):
		war.step(DT); g.fx.step(DT); await process_frame
		for b: Node3D in war.bots:
			if not b.live: m.erase(b); continue
			var f: Node3D = b.fig; var head: Vector3 = f.global_transform * f.P[5]; var tip: Vector3 = f.arm.global_position
			if not m.has(b): m[b] = {p = b.position, y = b.yaw, v = Vector3.ZERO, w = 0.0, h = head, hv = Vector3.ZERO, ha = Vector3.ZERO, t = tip, tv = Vector3.ZERO, ta = Vector3.ZERO, way = f.way, plan = b.plan, age = 0.0, side = 0.0, side_t = 9.0, wt = 9.0, lt = 9.0}; continue
			var k: Dictionary = m[b]; live += DT; k.age += DT; var v: Vector3 = (b.position - k.p) / DT; var flat := Vector2(v.x, v.z).length(); var asked: float = Vector2(b.vel.x, b.vel.z).length()
			if k.age > 0.5:
				if f.pace > 0.8 and flat < f.pace * 0.4: n.treadmill += DT; tally(where, "treadmill " + b.plan + (" strafe" if b.strafe != 0.0 else "") + (" path" if b.leg < b.path.size() else ""))
				if flat > 0.6 and f.pace < flat * 0.4: n.slide += DT; tally(where, "slide " + b.plan)
				if flat > 13.0: n.hop += 1
				var s: float = (b.global_basis.inverse() * v).x; k.side_t += DT
				if absf(s) > 0.5 and signf(s) != k.side: if k.side != 0.0 and k.side_t < 0.30: n.turnback += 1; tally(where, "turnback " + b.plan + (" strafe" if b.strafe != 0.0 else "") + (" path" if b.leg < b.path.size() else ""))
				if absf(s) > 0.5 and signf(s) != k.side: k.side = signf(s); k.side_t = 0.0
				k.lt += DT; if f.pace > 0.6 and absf(wrapf(f.way - k.way, -PI, PI)) > 0.7: n.legflip += 1; tally(where, "legflip " + b.plan)
				var w := wrapf(b.yaw - k.y, -PI, PI) / DT; k.wt += DT; if absf(w) > 1.2 and signf(w) != signf(k.w) and k.w != 0.0: if k.wt < 0.22: n.yawshake += 1; tally(where, "yawshake " + b.plan + (" foe" if b.foe else "") + (" glance" if b.glance > 0.0 else ""))
				if absf(w) > 1.2 and signf(w) != signf(k.w): k.wt = 0.0; k.w = w
				var hv: Vector3 = (head - k.h) / DT; var ha: Vector3 = (hv - k.hv) / DT; if ha.length() > 45.0 and ha.dot(k.ha) < 0.0: n.headshake += 1; if env("TELL", "") != "" and n.headshake % 9 == 0: print("%s hv %s was %s  root %s pace %.2f rush %.2f raised %.2f duck %.2f flinch %s phase %.2f turn %.1f" % [b.tag, hv, k.hv, v, f.pace, f.rush, f.raised, f.duck, f.flinch, f.phase, b.turn_v])
				if ha.length() > 45.0 and ha.dot(k.ha) < 0.0: tally(where, "headshake " + b.plan + (" foe" if b.foe else "") + (" hurt" if b.healed < 0.4 else ""))
				k.hv = hv; k.ha = ha
				var tv: Vector3 = (tip - k.t) / DT; var ta: Vector3 = (tv - k.tv) / DT; if ta.length() > 90.0 and ta.dot(k.ta) < 0.0 and b.clock - b.last_shot > 0.0 and war.clock - b.last_shot > 0.25: n.gunshake += 1; tally(where, "gunshake " + b.plan + (" foe" if b.foe else ""))
				k.tv = tv; k.ta = ta
				if b.plan != k.plan: n.plans += 1
			k.p = b.position; k.y = b.yaw; k.h = head; k.t = tip; k.way = f.way; k.plan = b.plan
	# those who fell: do they lie still?
	var shaky := 0; var lying: Array = []
	for i in 6: var f: Node3D = Fig.new(); war.town.add_child(f); f.setup("trooper", Color.RED); f.hold("rifle"); f.position = war.town.START[i % 2][i % 6]; f.pose(0.016, Vector3.ZERO); f.drop(Vector3(2, 0, 1) * (i % 3), Vector3(1, 0, i - 2.5).normalized(), ["head", "body", "limb"][i % 3], 1.5); lying.append(f)
	for i in int(4.0 / DT):
		var old: Array = lying.map(func (f: Node3D) -> Array: return f.down.duplicate()); for f: Node3D in lying: f.fall(DT)
		if i * DT > 2.2: for k in 6: for j in 15: if (old[k][j] as Vector3).distance_to(lying[k].down[j]) > 0.35 * DT: shaky += 1
		await process_frame
	print("shaking points of the fallen: ", shaky); ok(shaky < 40 * 60.0 * DT, "the fallen shake: %d" % shaky)
	var mins := live / 60.0; print("minutes lived %.1f; a minute each:" % mins); for k: String in n: print("   %-10s %.2f" % [k, n[k] / mins])
	var l := where.keys(); l.sort_custom(func (a: String, b: String) -> bool: return where[a] > where[b]); for k: String in l.slice(0, 16): print("      ", where[k], "  ", k)
	ok(n.turnback / mins < 9.0 and n.legflip / mins < 2.5 and n.hop == 0 and n.headshake / mins < 32.0 and n.yawshake / mins < 4.0 and n.treadmill / mins < 3.0 and n.slide / mins < 3.0, "they twitch")
	print("CALM ", "ALL GOOD" if bad == 0 else "%d WRONG" % bad); quit(1 if bad else 0)
func tally(d: Dictionary, k: String) -> void: d[k] = d.get(k, 0) + 1
