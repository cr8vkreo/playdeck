extends SceneTree
# How it answers the thumbs, in numbers. PART = press move roll feet eye blows (all by itself: about a minute)   BOSS = whose blows
const Hands := preload("check_human.gd")
const WAYS := {ahead = Vector2(0, 1), "ahead-right" = Vector2(1, 1), right = Vector2(1, 0), "back-right" = Vector2(1, -1), back = Vector2(0, -1), "back-left" = Vector2(-1, -1), left = Vector2(-1, 0), "ahead-left" = Vector2(-1, 1)}
var ring: Node
var play: Node
var y: Node3D
var foe: Node3D
var o := Hands.none()
var hold := Vector3.INF              # the foe stands there and does nothing
func _initialize() -> void: go.call_deferred()
func go() -> void:
	seed(3)
	ring = load("res://Ring.tscn").instantiate()
	ring.launcher = {}
	root.add_child(ring)
	ring.set_.shake = false
	ring.pads.hands = func(_dt: float) -> Dictionary:
		var q := o.duplicate()
		for k: String in ["light", "heavy", "roll", "heal", "swap", "use", "lock"]: o[k] = false
		return q
	play = ring.play
	y = play.you
	await process_frame
	var part := Hands.env("PART", "press move roll feet eye blows")
	for p: String in part.split(" "):
		print("FEEL ", p)
		await call(p)
	quit()
func start(id := "bellward", apart := 4.0) -> void:
	ring.set_.ease = 1
	ring.fight(id)
	play.luck.seed = 9
	for k: String in y.level: y.level[k] = 0
	y.shards = 0
	y.figures()
	y.wind = y.wind_max
	play.hush = 0.0
	foe = play.boss
	foe.awake = true
	var m: Vector3 = play.v(play.arena.mid)
	y.position = m
	y.yaw = 0.0
	hold = m + Vector3(0, 0, -apart)
	o = Hands.none()
	play.cam.snap()
	await steps(20)
func step() -> void:
	if hold != Vector3.INF:
		foe.position = hold
		foe.vel = Vector3.ZERO
		foe.wait = 99.0
	y.hp = y.hp_max
	await process_frame
	if hold != Vector3.INF: foe.position = hold
func steps(n: int) -> void: for i in n: await step()
func pose() -> Array:
	var a := []
	for b: String in ["pelvis", "spine_03", "Head", "hand_l", "hand_r", "foot_l", "foot_r", "lowerarm_l", "lowerarm_r", "calf_l", "calf_r"]: a.append(y.fig.spot(b))
	return a
static func apart(a: Array, b: Array) -> float:
	var m := 0.0
	for i in a.size(): m = maxf(m, a[i].distance_to(b[i]))
	return m
# ---- pictures from a press until something is seen: a joint 2 cm, then 10 cm away from where breathing alone would have it
func press() -> void:
	print("  action          pressed while   answers   2 cm   10 cm  (pictures at 60 a second)")
	for from: String in ["standing", "running", "locked on"]:
		for k: String in ["light", "heavy", "roll", "guard", "heal", "walk"]:
			if from == "running" and k == "walk": continue
			await start()
			y.hp = y.hp_max
			if from == "locked on": y.lock = foe
			if from == "running": o.move = Vector2(1, 0)
			await steps(40)
			# what it would have done without the press: the same way on, at the same speed
			var b := pose()
			var mean: Vector3 = y.vel / 60.0 if from == "running" else Vector3.ZERO
			var rel := b.map(func(v: Vector3) -> Vector3: return v - y.position)
			var state: String = y.state
			match k:
				"walk": o.move = Vector2(0, 1) if from == "standing" else Vector2(1, 0)
				"guard": o.guard = true
				_: o[k] = true
			if k == "heavy": o.heavy_down = true
			var said := -1; var two := -1; var ten := -1
			var place := y.position
			for n in range(1, 60):
				if k == "heal": y.hp = 20.0
				hold_only()
				await process_frame
				if said < 0 and (y.state != state or k == "guard" and y.guard or k == "walk" and y.vel.length() > 0.01): said = n
				var now := pose()
				var d := 0.0
				if from == "running":                      # legs run anyway: look at the arms, the trunk and the way it goes
					for i in [1, 2, 3, 4, 7, 8]: d = maxf(d, (now[i] - y.position).distance_to(rel[i]) - 0.05)
					d = maxf(d, y.position.distance_to(place + mean * n))
				else: d = apart(now, b)
				if two < 0 and d > 0.02: two = n
				if ten < 0 and d > 0.10: ten = n
				if ten > 0: break
			print("  %-15s %-13s %7s %6s %7s" % [k, from, said if said > 0 else "never", two if two > 0 else "never", ten if ten > 0 else "never"])
func hold_only() -> void:
	foe.position = hold
	foe.wait = 99.0
# ---- getting up to speed and stopping
func move() -> void:
	for how: String in ["run", "sprint", "guard walk", "locked run"]:
		await start("bellward", 14.0)
		if how == "locked run": y.lock = foe
		o.guard = how == "guard walk"
		await steps(15)
		o.move = Vector2(0, 1) if how != "locked run" else Vector2(1, 0)
		o.run = how == "sprint"
		var v: Array = []
		var was: Vector3 = y.position
		for i in 70:
			await step()
			v.append(y.position.distance_to(was) * 60.0)
			was = y.position
		var top: float = v.slice(40).reduce(func(a: float, b: float) -> float: return a + b, 0.0) / 30.0
		var up := 0
		while up < 69 and v[up] < top * 0.95: up += 1
		o.move = Vector2.ZERO
		o.run = false
		var from := y.position
		var n := 0
		var still := 0
		var last := pose()
		for i in 90:
			await step()
			if y.position.distance_to(was) * 60.0 > 0.10: n = i + 1
			was = y.position
			var p := pose()
			if apart(p, last) * 60.0 > 0.25: still = i + 1
			last = p
		print("  %-11s %.2f m/s, reached after %.2f s; let go: stands after %.2f s and %.2f m, the body is quiet after %.2f s" % [how, top, (up + 1) / 60.0, n / 60.0, from.distance_to(y.position), still / 60.0])
	# turning round at full run
	await start("bellward", 14.0)
	o.move = Vector2(1, 0)
	await steps(50)
	o.move = Vector2(-1, 0)
	var a: float = y.yaw
	var n := 0
	for i in 90:
		await step()
		n = i + 1
		if absf(wrapf(y.yaw - a, -PI, PI)) > PI * 0.95 or y.vel.length() > 3.5 and y.vel.dot(play.cam.basis.x) < 0.0: break
	print("  about face at a run: %.2f s until it runs the other way" % (n / 60.0))
# ---- rolls
func roll() -> void:
	for how: String in ["roll", "roll left, locked on", "roll back, locked on", "step back"]:
		await start("bellward", 12.0)
		if "locked" in how: y.lock = foe
		o.move = Vector2(-1, 0) if "left" in how else Vector2(0, -1) if "back," in how else Vector2(0, 1) if how == "roll" else Vector2.ZERO
		await steps(1)
		var w: float = y.wind
		var paid := 0.0
		var from := y.position
		o.roll = true
		var first := -1; var last := -1; var began := -1; var over := -1
		for i in range(1, 120):
			await step()
			if y.state == "roll" and began < 0: began = i; paid = w - y.wind; o.move = Vector2.ZERO
			if began > 0 and y.state == "roll" and y.safe:
				if first < 0: first = i
				last = i
			if began > 0 and y.state != "roll": over = i; break
		var far := from.distance_to(y.position)
		# the first blow that may follow
		await steps(90)
		o.roll = true
		var again := -1
		if how != "step back": o.move = Vector2(0, 1)
		for i in range(1, 120):
			if i > 4: o.light = true
			await step()
			if y.state == "act": again = i; break
		print("  %-22s %.2f s long, %.2f m, cannot be hit from %.2f to %.2f s after the press, a blow can follow after %.2f s, costs %.0f stamina" % [how, (over - began) / 60.0, far, (first - 1) / 60.0, last / 60.0, again / 60.0, paid])
		o = Hands.none()
	var t := 0.0
	await start("bellward", 12.0)
	y.wind = y.wind_max
	o.light = true
	await steps(2)
	var low: float = y.wind
	var empty := 0
	for i in 600:
		await step()
		t += 1.0 / 60.0
		if y.wind <= low + 0.01: empty = i
		if y.wind >= y.wind_max: break
	print("  after one quick cut: stamina %.0f of %.0f, full again after %.2f s (starts to return after %.2f s)" % [low, y.wind_max, t, empty / 60.0])
# ---- do standing feet stand
func feet() -> void:
	# A foot counts as standing while its ball is within 3 cm of its lowest and it does not swing ahead of the body.
	print("  how far a foot slides while it stands on the ground: cm for each metre walked; how fast it slides (m/s); share of the time a foot stands")
	print("  way             run            run locked on   guard          guard locked    sprint")
	for w: String in WAYS:
		var row := "  %-14s" % w
		for how: String in ["run", "run+lock", "guard", "guard+lock", "sprint"]:
			await start("bellward", 14.0)
			y.lock = foe if "lock" in how else null
			o.move = (WAYS[w] as Vector2).normalized()
			o.guard = "guard" in how
			o.run = how == "sprint"
			await steps(25)
			var log_: Array = []
			var way := 0.0
			for i in 72:
				if o.run: y.wind = y.wind_max
				var p := y.position
				await step()
				way += p.distance_to(y.position)
				log_.append([(y.position - p), y.fig.spot("ball_l") - Vector3(0, y.position.y, 0), y.fig.spot("ball_r") - Vector3(0, y.position.y, 0)])
			var slid := 0.0; var n := 0
			for s in 2:
				var low := INF
				for q: Array in log_: low = minf(low, q[s + 1].y)
				for i in range(1, log_.size()):
					var a: Vector3 = log_[i - 1][s + 1]
					var b: Vector3 = log_[i][s + 1]
					var go_: Vector3 = log_[i][0]
					var by := Vector3(b.x - a.x, 0, b.z - a.z)
					if a.y < low + 0.03 and b.y < low + 0.03 and (by - go_).dot(go_) < 0.2 * go_.length_squared():
						slid += by.length()
						n += 1
			row += "%4.0f %5.2f %3d%%  " % [slid * 100.0 / maxf(way, 0.1), slid * 60.0 / maxi(1, n), 100 * n / 142]
			if way < 1.2: row += "(hardly moved)"
		print(row)
# ---- the eye while locked on
func eye() -> void:
	print("  turning of the view: fastest (degrees a second), hardest jerk (degrees a second, changed within one picture), and the foe's furthest place from the middle of the picture (degrees)")
	for how: String in ["round him, 3 m", "round him, 1.2 m", "roll past him", "he leaps over you", "his attacks, standing still"]:
		await start("bellward", 3.0 if "3 m" in how else 1.2 if "1.2" in how else 2.0)
		y.lock = foe
		await steps(60)
		if "leap" in how or "attacks" in how: hold = Vector3.INF
		if "leap" in how: foe.position = y.position + Vector3(0, 0, -8.0)
		var was: Basis = play.cam.basis
		var v0 := Vector2.ZERO; var fast := 0.0; var jerk := 0.0; var off := 0.0
		for i in 240:
			if "round" in how: o.move = Vector2(1, 0)
			if "past" in how and i % 80 == 10: o.roll = true
			if "past" in how: o.move = Vector2(0.15, 1) if i % 80 < 40 else Vector2.ZERO
			if hold == Vector3.INF:
				foe.wait = 99.0
				if foe.state == "stand" and i % 30 == 0: foe.attack(("bw_leap" if foe.Moves.FOE.has("bw_leap") else "bell_leap") if "leap" in how else foe.k.moves[(i / 30) % 3][0])
				y.hp = y.hp_max
				await process_frame
			else: await step()
			var b: Basis = play.cam.basis
			var f: Vector3 = was.inverse() * -b.z
			var v := Vector2(rad_to_deg(atan2(f.x, -f.z)), rad_to_deg(asin(clampf(f.y, -1, 1)))) * 60.0
			if i > 1:
				fast = maxf(fast, v.length())
				jerk = maxf(jerk, (v - v0).length())
			v0 = v
			was = b
			var to: Vector3 = b.inverse() * (foe.chest() - play.cam.position)
			off = maxf(off, rad_to_deg(atan2(Vector2(to.x, to.y).length(), -to.z)))
		print("  %-28s %5.0f  %5.0f  %5.0f" % [how, fast, jerk, off])
# ---- movements stretched and squeezed inside one blow: natural speed is 1.0
func blows() -> void:
	print("  every speed a movement is played at inside one blow, for how long (seconds); worst: the biggest change within one movement")
	var stretched := 0; var many := 0
	var mine: Array = y.Moves.YOU.keys().filter(func(n: String) -> bool: return n.begins_with("sword") or n.begins_with("ds_"))
	var id := Hands.env("BOSS", "bellward")
	await start(id, 6.0)
	var his: Array = foe.k.moves.map(func(m: Array) -> String: return m[0])
	for m: Array in foe.k.get("more", []): if not m[0] in his: his.append(m[0])
	for n: String in mine + his:
		await start(id, 6.0)
		hold = Vector3.INF
		foe.wait = 99.0
		var f: Node3D = y if n in mine else foe
		if n in mine: y.begin(n)
		else: f.attack(n)
		var runs: Array = []                               # [clip, rate, seconds]
		for i in 400:
			foe.wait = 99.0
			y.hp = y.hp_max
			if f == foe: y.state = "kneel"
			await process_frame
			if f.state != "act" or f.move_name != n: break
			if f.stop > 0.0: continue
			var r := snappedf(f.fig.rate, 0.01)
			if runs.size() and runs[-1][0] == f.fig.clip and absf(runs[-1][1] - r) < 0.02: runs[-1][2] += 1.0 / 60.0
			else: runs.append([f.fig.clip, r, 1.0 / 60.0])
		var worst := 1.0
		for i in range(1, runs.size()):
			if runs[i][0] == runs[i - 1][0] and minf(absf(runs[i][1]), absf(runs[i - 1][1])) > 0.001: worst = maxf(worst, maxf(absf(runs[i][1] / runs[i - 1][1]), absf(runs[i - 1][1] / runs[i][1])))
		many += 1
		if worst > 1.25: stretched += 1
		print("  %-12s worst x%.1f  %s" % [n, worst, ", ".join(runs.map(func(r: Array) -> String: return "%s %.2f (%.2f)" % r))])
	print("  %d of %d blows change speed by more than a quarter in the middle of a movement" % [stretched, many])
