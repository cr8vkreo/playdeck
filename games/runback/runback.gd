extends Node3D
# Run It Back. A break-in that lasts sixteen bars, by a crew of one: every take you record plays beside you.
const Light := preload("res://light.gd")
const Signs := preload("res://signs.gd")
const Job := preload("job.gd")
const Tape := preload("tape.gd")
const Cass := preload("cass.gd")
const Band := preload("band.gd")
const Pads := preload("pads.gd")
const Cam := preload("cam.gd")
const Hud := preload("hud.gd")
const Menu := preload("menu.gd")
const Cups := preload("cups.gd")
const Story := preload("story.gd")
const Moves := preload("moves.gd")
const SAVE := "user://runback.cfg"
var launcher := {}                   # filled by CR8V Station: {home = Callable, ...}
var set_ := {sound = 90, music = 80, rumble = true, low = false, invert = false, stick = 5, mouse = 5, hints = true}
var best := {rank = 0, points = 0, takes = 0, golds = 0, at = 0}
var seen_open := false
var mode := "menu"                   # menu, open, count, rec, cut, reel, arm, final, result, pause
var paused_ := ""
var job := Job.new()
var cam := Cam.new()
var hud := Hud.new()
var band := Band.new()
var pads := Pads.new()
var menu := Menu.new()
var cups := Cups.new()
var clock := 0.0
var part := 0.0                      # what is left of a tick
var lines := 0                       # which line of the opening
var line_t := 0.0
var count := 0.0
var reel_t := 0.0
var reel_from := 0.0
var reel_long := 1.0
var pick := 0                        # the track that will be recorded next
var last := 0                        # the one that was
var won := false                     # the tapes as they are get the master out
var last_home := 0                  # and when the last thing got into the van
var final := {}                      # how the playback went
var spool := false
var curtain := 1.0
var then := Callable()
var nav := {}
var laggy := 0.0
var before := []
var spare := [null, null, null, null]   # what lay on each track before
var kept: Array = []                 # the tracks of a job you walked away from
var loop_ := 0.0                     # over the tracks, the job goes round and round, small
var checking := -1                   # playing the tracks through after a change
var used := 0                        # takes recorded for this job
var result := {}
# A controller that somebody plays with is gone: flat battery, out of reach. The game waits.
func unplugged(device: int, here: bool) -> void:
	if not here and Pads.met.erase(device) and mode in ["rec", "count", "final", "arm"]: pause()
var presents: Variant = null         # "CR8V GAMES presents", over the menu
func _ready() -> void:
	Input.joy_connection_changed.connect(unplugged)
	var v := get_viewport()
	before = [v.msaa_3d, v.scaling_3d_scale, v.mesh_lod_threshold]
	Moves.open("res://moves.txt")
	load_()
	add_child(band)
	job.stage.cam = cam
	add_child(job)
	job.build()
	job.told.connect(told)
	cam.job = job
	add_child(cam)
	cam.make_current()
	var l := CanvasLayer.new()
	add_child(l)
	hud.ring = self
	l.add_child(hud)
	menu.ring = self
	apply()
	cups.wake(self)
	menu.open("main")
	behind()
	if DisplayServer.get_name() != "headless": presents = load("res://presents.gd").play(self, band)
func _exit_tree() -> void:
	var v := get_viewport()
	v.msaa_3d = before[0]
	v.scaling_3d_scale = before[1]
	v.mesh_lod_threshold = before[2]
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and mode in ["rec", "count"] and DisplayServer.get_name() != "headless": pause()
# ---- what is kept
static func num(v: Variant, lo: int, hi: int) -> int: return clampi(int(v), lo, hi) if (v is float or v is int) and is_finite(float(v)) else lo
func load_() -> void:
	var f := ConfigFile.new()
	if f.load(SAVE) != OK: return
	for k: String in set_:
		var v: Variant = f.get_value("set", k, set_[k])
		if typeof(v) == typeof(set_[k]): set_[k] = v
	set_.sound = clampi(set_.sound, 0, 100)
	set_.music = clampi(set_.music, 0, 100)
	set_.stick = clampi(set_.stick, 1, 10)
	set_.mouse = clampi(set_.mouse, 1, 10)
	for k: String in best: best[k] = num(f.get_value("best", k, 0), 0, 99999)
	best.rank = mini(best.rank, 3)
	seen_open = f.get_value("best", "seen", false) is bool and f.get_value("best", "seen", false)
func save() -> void:
	var f := ConfigFile.new()
	for k: String in set_: f.set_value("set", k, set_[k])
	for k: String in best: f.set_value("best", k, best[k])
	f.set_value("best", "seen", seen_open)
	f.save(SAVE)
	cups.keep()
func apply() -> void:
	band.loud = set_.sound / 100.0
	band.song = set_.music / 100.0
	var v := get_viewport()
	Light.picture(v, set_.low, before[1], 1.5)
	job.stage.lighter(set_.low)
func ease_off(dt: float) -> void:
	if DisplayServer.get_name() == "headless" or dt > 0.4: return
	laggy = clampf(laggy + (minf(dt, 0.1) if dt > 0.0215 else -dt * 0.6), 0.0, 4.0)
	if laggy < 3.0: return
	laggy = 0.0
	var v := get_viewport()
	if v.msaa_3d == Viewport.MSAA_4X: v.msaa_3d = Viewport.MSAA_2X
	elif job.stage.see: job.stage.lighter(true)
	elif v.scaling_3d_scale > 0.8: v.scaling_3d_scale = 0.75
func buzz(a: float, b: float, t: float) -> void:
	if set_.rumble and pads.by_pad: for d: int in Pads.all(): Input.start_joy_vibration(d, a, b, t)
func catch_mouse(on: bool) -> void: if DisplayServer.get_name() != "headless": Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if on else Input.MOUSE_MODE_VISIBLE
func through(f: Callable) -> void:
	if DisplayServer.get_name() == "headless": f.call()
	elif not then.is_valid(): then = f
# ---- the way through a job
func behind() -> void:               # what lies behind the title
	job.takes = [null, null, null, null]
	job.reset(0)
	job.guard.visible = false
	job.you.actor.play("idle", {join = 0.01})
	job.you.yaw = 0.35
	for i in 40: job.you.show_(1.0 / 60.0)
	band.want_title = true
func to_menu() -> void: through(func () -> void:
	save()
	if job.guard.visible and mode != "menu":
		kept = job.takes.duplicate()
		if mode in ["rec", "count"] or mode == "pause" and paused_ in ["rec", "count"]: kept[pick] = spare[pick]     # half a take is not worth keeping: what lay there before is
	checking = -1
	mode = "menu"
	band.silence()
	catch_mouse(false)
	behind()
	menu.open("main"))
func leave() -> void:
	save()
	if launcher.has("home"): launcher.home.call()
	else: get_tree().quit()
func new_job(scenes := true) -> void: through(func () -> void:
	job.takes = [null, null, null, null]
	spare = [null, null, null, null]
	kept = []
	checking = -1
	job.guard.visible = true
	won = false
	used = 0
	last = 0
	pick = 0
	hud.clear()
	if scenes: opening()
	else: arm(0))
func opening() -> void:
	job.reset(0)
	mode = "open"
	lines = 0
	line_t = 0.0
	catch_mouse(true)
	band.want_title = true
	_line()
func _line() -> void:
	var l: Array = Story.OPEN[lines]
	job.you.actor.play(l[8], {join = 0.3})
	job.you.yaw = PI + 0.5 if lines in [0, 1] else 0.0
	if lines == 5: job.you.yaw = 0.0
	hud.say(l[0], l[1])
func skip() -> void:
	seen_open = true
	hud.say("", "")
	arm(0)
func has_kept() -> bool: return kept.any(func (t: Variant) -> bool: return t != null and t.n > 0)
func go_on() -> void: through(func () -> void:
	job.takes = kept
	kept = []
	job.guard.visible = true
	last = 0
	hud.clear()
	check())
func back_to_tracks() -> void: through(func () -> void:
	job.reel(0.0)
	won = true
	hud.clear()
	to_arm())
# The tracks have changed: everything once through, quickly and without a sound, to see where it ends now.
func check() -> void:
	job.reset(-1)
	won = false
	checking = 0
	mode = "arm"
	catch_mouse(false)
	band.want_title = true
	job.stage.roof_on(false)
	if menu.name() != "arm": menu.open("arm")
	menu.fill()
func swap(i: int) -> void:
	if not job.takes[i] and not spare[i]:
		band.play("no", -4.0)
		return
	var t: Variant = job.takes[i]
	job.takes[i] = spare[i]
	spare[i] = t
	band.play("skip", -4.0)
	check()
func arm(i: int, new_ := true) -> void:             # from the top, with this track open
	pick = i
	checking = -1
	kept = []
	if new_ and job.takes[i] and job.takes[i].n > 0: spare[i] = job.takes[i]
	job.reset(i)
	job.stage.roof_on(true)
	job.guard.visible = true
	cam.snap(job.you)
	pads.forget()
	hud.fresh()
	catch_mouse(true)
	band.want_title = false
	mode = "count"
	count = 0.0
	part = 0.0
	spool = false
	band.play("tape_on", -4.0)
func roll() -> void:
	mode = "rec"
	last = job.armed
	used += 1
	band.start()
	cups.win("first")
	cups.count("takes", 1, "takes", 50)
	if job.crew.filter(func (c: Cass) -> bool: return c.there()).size() > 1: cups.win("duet")
func run_back(why := "") -> void:       # stop, and backwards to the first beat
	if not mode in ["rec", "cut"]: return
	won = job.score.home and why != "drop"
	final = job.score.duplicate()
	var t: Tape = job.takes[last]
	if t and t.cut < 0 and t.n > 0: t.cut = -1
	mode = "reel"
	reel_from = maxf(1.0, job.tick - 1.0)
	reel_t = reel_from
	reel_long = clampf(reel_from / 60.0 / 13.0, 0.7, 2.1)
	line_t = 0.0
	band.stop()
	band.play("rewind", -3.0, 1.9 / reel_long)
	hud.rewind(true)
	pads.forget()
func to_arm() -> void:
	mode = "arm"
	job.reel(0.0)
	reel_t = 0.0
	loop_ = 0.0
	hud.rewind(false)
	catch_mouse(false)
	var t: Tape = job.takes[last]
	var free_: int = job.takes.find(null)
	pick = last if t and t.cut >= 0 else (4 if won else (free_ if free_ >= 0 else last))
	menu.open("arm")
	menu.at = pick
	band.want_title = true
	if job.takes.any(func (q: Variant) -> bool: return q != null and q.n > reel_from + 2): check()     # the others had not come to their end yet
func master() -> void: through(func () -> void:         # all of it, once more, for the record
	menu.trail = []
	last_home = job.score.last
	job.reset(-1)
	job.stage.roof_on(true)
	mode = "final"
	checking = -1
	band.want_title = false
	hud.fresh()
	hud.clear()
	line_t = 0.0
	part = 0.0
	shot_ = -1
	catch_mouse(true)
	band.start())
func finish() -> void:
	mode = "result"
	band.stop()
	catch_mouse(false)
	var s: Dictionary = job.score
	var takes: int = job.played()
	var on := int(round(100.0 * s.beats / maxf(1.0, s.acts)))
	var acts := 0
	var beats := 0
	for t: Variant in job.takes:
		if t == null: continue
		for k: int in t.acts:
			for a: Array in t.acts[k]:
				if a[0] in ["let", "dance"]: continue
				acts += 1
				if Job.off_beat(k) <= Job.NEAR_BEAT: beats += 1
	on = int(round(100.0 * beats / maxf(1.0, acts)))
	var good := [s.golds == 3, takes <= 3, on >= 60]
	var rank := 1
	var n: int = good.count(true)
	if s.golds >= 1 and n >= 1 or n >= 2: rank = 2
	if n == 3: rank = 3
	result = {rank = rank, takes = takes, golds = s.golds, on = on, skips = s.skips, at = s.home_at, good = good, new = rank > best.rank}
	cups.win("master")
	if beats >= 8: cups.win("one")
	if s.golds == 3: cups.win("golds")
	if not s.thrown: cups.win("ghost")
	if s.home_at >= 0 and s.home_at < Tape.BAR * 9: cups.win("early")
	if rank >= 2: cups.win("platinum")
	if rank == 3: cups.win("diamond")
	if takes <= 3: cups.win("three")
	best.rank = maxi(best.rank, rank)
	best.golds = maxi(best.golds, s.golds)
	best.takes = takes if best.takes == 0 else mini(best.takes, takes)
	best.at = s.home_at if best.at == 0 else mini(best.at, s.home_at)
	save()
	menu.open("result")
	band.play("home", 0.0)
func pause() -> void:
	if not mode in ["rec", "count", "final", "arm"]: return
	paused_ = mode
	mode = "pause"
	band.hold(true)
	menu.open("pause")
	band.play("page", -6.0)
	catch_mouse(false)
func resume() -> void:
	mode = paused_
	pads.forget()
	band.hold(false)
	if mode == "arm":
		menu.open("arm")
		menu.at = pick
	else: catch_mouse(true)
# ---- what happens in the building
func told(what: String, more: Variant) -> void:
	if checking >= 0:
		if what == "left" or what == "skip": (more[0] if what == "skip" else more).visible = false
		return
	match what:
		"step": band.at("step", more.position, (-20.0 if more.low else (-9.0 if more.live else -13.0)))
		"act":
			var c: Cass = more[0]
			match more[1]:
				"hold": band.at("lever", c.position + Vector3.UP, 0.0)
				"let": band.at("lever", c.position + Vector3.UP, -4.0, 0.85)
				"wheel": band.at("wheel", c.position + Vector3.UP, 2.0)
				"play": band.at("play", c.position + Vector3.UP, 0.0)
				"tap": band.at("cloth", c.position + Vector3.UP, 0.0)
				"dance": if c.position.z < 10.0: cups.win("dance")
			if c.live:
				if more[1] != "dance": buzz(0.2, 0.35, 0.08)
				if more[2]:
					hud.one()
					band.play("one", -8.0)
		"lasers":
			band.at("hum_on" if more else "hum_off", Vector3(0, 1.5, -2), 2.0)
			if not more and mode == "rec": hud.toast("LASERS OFF", 1)
		"vault_open":
			band.at("vault", Vector3(0, 1.2, -4), 6.0)
			cam.shake = maxf(cam.shake, 0.35)
			hud.toast("THE VAULT IS OPEN", 2)
			cups.win("vault")
		"vault_shut": band.at("vault_shut", Vector3(0, 1.2, -4), 5.0)
		"lure":
			hud.toast("HE HEARS MUSIC IN THE STUDIO", 0)
			cups.win("lure")
		"got":
			band.at("got", more.at, 0.0)
			if job.you and more.by == job.you.take and more.kind == "tape": hud.toast("YOU HAVE THE MASTER. GET IT TO THE VAN", 0)
		"home":
			band.play("home", -2.0)
			if more.kind == "tape":
				hud.toast("THE TAPE IS IN THE VAN", 2)
				buzz(0.5, 0.7, 0.3)
			else:
				hud.toast("GOLD RECORD IN THE VAN  %d/3" % job.score.golds, 0)
				cups.win("gold")
		"tap":
			band.at("grunt", more.position + Vector3.UP, -2.0)
			cups.win("tap")
		"thud":
			band.at("slam", more, 1.0)
			cam.shake = maxf(cam.shake, 0.6)
			buzz(0.7, 0.9, 0.2)
			if mode == "rec": hud.toast("HE IS OUT FOR SIX BARS", 0)
		"woke":
			band.at("woke", job.guard.position + Vector3.UP, 0.0)
			hud.toast("THE GUARD WAKES UP", 3)
		"skip":
			band.play("skip", -2.0)
			var why: String = {guard = "WAS SEEN", eye = "WAS SEEN BY THE CAMERA", laser = "RAN INTO A LASER", empty = "REACHED FOR SOMETHING THAT IS GONE", nobody = "TAPPED A GUARD WHO WAS NOT THERE"}.get(more[1], "")
			if why != "":
				hud.toast("TAKE %d %s" % [more[0].take + 1, why], 3)
				cups.win("skip")
			hud.glitch(more[0])
			more[0].visible = false
		"left": more.visible = false
		"cut":
			mode = "cut"
			line_t = 0.0
			band.stop()
			band.play("cut", 0.0)
			hud.cut_(more)
			cam.shake = 0.5
			buzz(0.8, 0.6, 0.25)
			cups.win("cut")
		"over": if mode == "rec": run_back()
# ---- every picture
func _process(dt: float) -> void:
	ease_off(dt)
	dt = minf(dt, 0.12)
	clock += dt
	steer_menu()
	if then.is_valid():
		curtain = move_toward(curtain, 1.0, dt * 4.0)
		if curtain >= 1.0:
			var f := then
			then = Callable()
			f.call()
	else: curtain = move_toward(curtain, 0.0, dt * 2.4)
	var w := {}
	if mode in ["rec", "count"] and not then.is_valid(): w = pads.read(dt)
	match mode:
		"menu": _title(dt)
		"open": _open(dt)
		"count":
			count += dt * 1.5 * 1.0                     # four beats in
			_look(w, dt)
			job.draw(0.0)
			if count >= 4.0: roll()
		"rec": _rec(w, dt)
		"cut":
			line_t += dt
			cam.behind(job.crew[last], Vector2.ZERO, dt)
			if line_t > 0.95: run_back("cut")
		"reel":
			line_t += dt
			var k := clampf(line_t / reel_long, 0.0, 1.0)
			reel_t = reel_from * (1.0 - smoothstep(0.0, 1.0, k))
			job.stage.roof_on(false)
			job.reel(reel_t)
			cam.over(dt)
			if k >= 1.0: to_arm()
		"arm":
			job.stage.roof_on(false)
			cam.over(dt, -4.2)
			if checking >= 0: _check()
			elif not then.is_valid():
				loop_ = clampf(loop_ + dt, 0.0, 1.0)
				reel_t += dt * 60.0 * 3.0
				if reel_t >= reel_from: reel_t = 0.0
				job.reel(reel_t)
		"final": _final(dt)
		"result":
			job.draw(0.0)
			var a := clock * 0.16
			cam.shot(Vector3(-1.9 + sin(a) * 3.6, 1.5, 13.2 + absf(cos(a)) * 2.4), Vector3(-1.6, 1.1, 13.0), 46.0)
	lit()
	job.stage.step(dt)
	job.props.tick(0.0 if mode == "pause" else dt)
	var much := [0.0, 0.0, 0.0, 0.0]
	for i in 4: much[i] = job.crew[i].busy_ if job.crew[i].there() and job.takes[i] else 0.0
	if mode == "final": for i in 4: much[i] = 1.0 if job.takes[i] and job.crew[i].there() else 0.0
	if mode != "pause": band.step(dt, much, job.tick, job.armed if mode == "rec" else -1)
	hud.tick(dt)
func _check() -> void:
	for i in 90: if job.tick < Tape.LONG: job.step({})
	checking = job.tick
	job.draw(0.0)
	if job.tick >= Tape.LONG:
		won = job.score.home
		final = job.score.duplicate()
		checking = -1
		if won and menu.name() == "arm" and menu.at == pick:
			pick = 4
			menu.at = 4
		reel_from = float(Tape.LONG)
		reel_t = 0.0
		job.reel(0.0)
		menu.fill()
func _look(w: Dictionary, dt: float) -> void:
	var turn := Vector2.ZERO
	if not w.is_empty():
		var l: Vector2 = w.look
		l = l * (0.35 + 0.65 * l.length())
		var k: float = 0.55 + set_.stick * 0.42
		turn = Vector2(l.x * k * dt, l.y * k * 0.62 * dt) + Vector2(w.mouse.x, -w.mouse.y) * 0.00055 * set_.mouse
		if set_.invert: turn.y = -turn.y
	cam.behind(job.you, turn, dt)
func _rec(w: Dictionary, dt: float) -> void:
	if w.get("back", false):
		run_back()
		return
	var m: Vector2 = w.get("move", Vector2.ZERO)
	if not w.has("way"): w.way = Basis(Vector3.UP, cam.yaw) * Vector3(m.x, 0, -m.y)
	spool = w.get("spool", false) and job.you.vel.length() < 0.2 and m.length() < 0.1
	band.goal = 3.0 if spool else 1.0
	part += dt * 60.0 * (3.0 if spool else 1.0)
	var many := mini(int(part), 14)
	part = minf(part - many, 1.0)
	for i in many:
		job.step(w)
		w.use = false
		w.sneak = false
		w.dance = false
		if mode != "rec": break
	job.draw(part)
	if job.you: _look(w, dt)
func _final(dt: float) -> void:
	part += dt * 60.0
	var many := mini(int(part), 14)
	part = minf(part - many, 1.0)
	for i in many: if job.tick < Tape.LONG: job.step({})
	job.draw(part)
	_cuts(dt)
	if job.tick >= _end(): finish()
func _end() -> int: return mini(maxi(job.score.home_at, last_home) + Tape.BAR * 2 if job.score.home else Tape.LONG, Tape.LONG)
func lit() -> void:                     # everybody stands in the light of the place
	_light(job.guard)
	for c in job.crew: if c.visible: _light(c)
	for c in job.crew:
		var t: float = job.tick + part
		if c.visible: c.pads(t / Tape.BAR, fmod(t / Tape.BEAT, 1.0))
func _light(c: Node3D) -> void:             # a little of every colour on skin, never quite dark; in the opening somebody holds a lamp for her
	var s: PackedVector3Array = job.stage.around(c.global_position)
	for i in 6:
		var m := (s[i].x + s[i].y + s[i].z) / 3.0
		s[i] = s[i].lerp(Vector3(m, m, m), 0.22) + Vector3(0.05, 0.05, 0.06)
	if mode in ["open", "menu"]:
		var d: Vector3 = (cam.position - c.global_position).normalized()
		var warm := Vector3(0.62, 0.50, 0.42) * (0.9 if mode == "open" else 0.5)
		s[0 if d.x > 0 else 1] += warm * absf(d.x)
		s[4 if d.z > 0 else 5] += warm * absf(d.z)
		s[2] += warm * 0.25
	c.fig.light(s)
# The last playback is cut on the bars: who does something in this bar is in the picture.
var shot_ := -1
var eye_ := {}
func _cuts(dt: float) -> void:
	line_t += dt
	var b: int = job.tick / Tape.BAR
	if b != shot_:
		shot_ = b
		var who: Cass = null
		var least := 9999
		for c in job.crew:
			if not c.there(): continue
			for k: int in c.tape.acts:
				var d: int = k - job.tick
				if d > -30 and d < least:
					least = d
					who = c
		if not who or least > Tape.BAR * 1.5:                    # nobody at work: whoever covers the most ground
			var most := -1.0
			for c in job.crew:
				if not c.there(): continue
				var far: float = c.tape.at(mini(job.tick + Tape.BAR, c.tape.n - 1)).distance_to(c.position)
				if far > most:
					most = far
					who = c
		var wide: bool = b % 5 == 3 or who == null
		eye_ = {who = who, wide = wide, side = [0.9, -2.2, 2.3, -0.8][b % 4], t = 0.0, high = [0.5, 1.7, 1.2, 0.9][(b * 3) % 4]}
	eye_.t += dt
	if eye_.wide or not eye_.who or not eye_.who.there():
		job.stage.roof_on(false)
		cam.over(dt)
		cam.fov = 46.0 - eye_.t * 2.0
		return
	job.stage.roof_on(true)
	var y: Cass = eye_.who
	var a: float = y.yaw + eye_.side + eye_.t * 0.07
	var p: Vector3 = y.position + Vector3(0, 1.36, 0)
	var d := Vector3(sin(a), 0, cos(a)) * 2.7 + Vector3(0, eye_.high - 1.0, 0)
	var k: float = maxf(0.28, job.stage.ray(p, p + d, 0.17))
	var q := p + d * k
	q.y = clampf(q.y, 0.3, 2.9)
	if eye_.t < dt * 1.5: cam.at = q
	cam.at = cam.at.lerp(q, 1.0 - exp(-dt * 6.0))
	cam.shot(cam.at, p, 52.0)
	for c in job.crew: if c.visible: c.fig.thin(0.0)
func _title(dt: float) -> void:
	var t := fmod(clock, 40.0) / 20.0
	var g := smoothstep(0.0, 1.0, fmod(t, 1.0))
	if t < 1.0: cam.shot(Vector3(2.9, 1.25, 14.9).lerp(Vector3(2.3, 1.35, 15.4), g), Vector3(-0.75, 1.35, 12.0), 42.0)
	else: cam.shot(Vector3(-1.6, 1.0, 15.7).lerp(Vector3(-0.9, 1.15, 15.5), g), Vector3(-1.5, 1.6, 11.0), 50.0)
	job.you.show_(dt)
	job.draw(0.0)
func _open(dt: float) -> void:
	line_t += dt
	var l: Array = Story.OPEN[lines]
	var g := smoothstep(-0.2, 1.2, line_t / l[2])
	job.stage.roof_on(lines != 3)
	cam.shot((l[3] as Vector3).lerp(l[4], g), (l[5] as Vector3).lerp(l[6], g), l[7])
	job.you.show_(dt)
	job.draw(0.0)
	job.guard.show_(dt)
	if line_t > l[2]:
		line_t = 0.0
		lines += 1
		if lines >= Story.OPEN.size(): skip()
		else: _line()
# What is still missing, seen from what is on tape.
func advice() -> Array:
	if won: return Story.NEEDS.won
	var have := {}
	for t: Variant in job.takes: if t: for k: int in t.acts: for a: Array in t.acts[k]: have[a[0] + (str(a[1]) if a[0] == "wheel" else "")] = true
	if not have.has("hold"): return Story.NEEDS.power
	if have.has("wheel0") and have.has("wheel1"): return Story.NEEDS.tape
	if have.has("wheel0") or have.has("wheel1"): return Story.NEEDS.other
	return Story.NEEDS.wheels
# ---- pressing things
func _input(e: InputEvent) -> void:
	Pads.meet(e)
	Signs.meet(e)
	if e is InputEventMouseMotion and mode in ["rec", "count"] and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: pads.mouse += e.relative
	if e is InputEventJoypadMotion or (e.is_pressed() and e.is_echo()): return
	var key: int = e.physical_keycode if e is InputEventKey and e.pressed else -1
	var btn: int = e.button_index if e is InputEventJoypadButton and e.pressed else -1
	if btn >= 0: pads.by_pad = true
	elif key >= 0: pads.by_pad = false
	var go: bool = key in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E] or btn == JOY_BUTTON_A
	var stop: bool = key == KEY_ESCAPE or btn == JOY_BUTTON_START
	if then.is_valid(): return
	match mode:
		"rec", "count":
			if stop: pause()
			elif e is InputEventMouseButton and e.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED: catch_mouse(true)
			return
		"cut", "reel": return
		"open":
			if go or stop or e is InputEventMouseButton and e.pressed:
				if line_t > 0.35: through(skip) if stop else _hurry()
			return
		"final":
			if stop: pause()
			elif go and line_t > 1.0:
				while job.tick < _end(): job.step({})
				finish()
			return
	if e is InputEventMouse:
		mouse(e)
		return
	if go: menu.press()
	elif mode == "arm" and (key in [KEY_X, KEY_DELETE] or btn == JOY_BUTTON_X): menu.other()
	elif key in [KEY_ESCAPE, KEY_BACKSPACE] or btn == JOY_BUTTON_B or btn == JOY_BUTTON_START: menu.back()
func _hurry() -> void: line_t = 99.0
func mouse(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT:
		menu.back()
		return
	var p: Vector2 = hud.point()
	for h: Array in hud.hits:
		if not h[0].has_point(p): continue
		if menu.at != h[1]:
			menu.at = h[1]
			band.play("pick", -12.0)
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			if h.size() > 2 and h[2] is String:
				if h[2] == "other": menu.other()
				else: hud.leaf = int((h[2] as String).right(1))
			elif menu.rows[menu.at].get("turns", false): menu.turn(-1 if h.size() > 2 and p.x < h[2] else 1)
			else: menu.press()
		return
func steer_menu() -> void:
	if not mode in ["menu", "arm", "result", "pause"]:
		nav = {}
		return
	var d := Vector2i.ZERO
	for j: int in Pads.all():
		var s := Vector2(Input.get_joy_axis(j, JOY_AXIS_LEFT_X), Input.get_joy_axis(j, JOY_AXIS_LEFT_Y))
		if absf(s.y) > 0.6 and absf(s.y) > absf(s.x): d.y = int(signf(s.y))
		elif absf(s.x) > 0.6: d.x = int(signf(s.x))
		for q: Array in [[JOY_BUTTON_DPAD_UP, Vector2i(0, -1)], [JOY_BUTTON_DPAD_DOWN, Vector2i(0, 1)], [JOY_BUTTON_DPAD_LEFT, Vector2i(-1, 0)], [JOY_BUTTON_DPAD_RIGHT, Vector2i(1, 0)]]: if Input.is_joy_button_pressed(j, q[0]): d = q[1]
	for q: Array in [[KEY_UP, Vector2i(0, -1)], [KEY_W, Vector2i(0, -1)], [KEY_DOWN, Vector2i(0, 1)], [KEY_S, Vector2i(0, 1)], [KEY_LEFT, Vector2i(-1, 0)], [KEY_A, Vector2i(-1, 0)], [KEY_RIGHT, Vector2i(1, 0)], [KEY_D, Vector2i(1, 0)]]: if Input.is_physical_key_pressed(q[0]): d = q[1]
	if d == Vector2i.ZERO:
		nav = {}
		return
	var now := Time.get_ticks_msec()
	if nav.get("d") != d: nav = {d = d, next = now + 330}
	elif now < nav.next: return
	else: nav.next = now + 85
	menu.move(d)
