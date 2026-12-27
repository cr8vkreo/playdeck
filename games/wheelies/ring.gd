extends Node3D
# CR8V Wheelies. Knox and seven more in a shoe, a stereo, a skateboard and a hot rod: a cup of four races, single races, the clock, and up to four people on one screen.
const Light := preload("res://light.gd")
const Signs := preload("res://signs.gd")
const Road := preload("road.gd")
const Show := preload("show.gd")
const Race := preload("race.gd")
const Kart := preload("kart.gd")
const Menu := preload("menu.gd")
const Hud := preload("hud.gd")
const Pads := preload("pads.gd")
const Sounds := preload("sounds.gd")
const Icons := preload("icons.gd")
const Doll := preload("doll.gd")
const Crew := preload("crew.gd")
const Items := preload("items.gd")
const Cups := preload("cups.gd")
const SAVE := "user://wheelies.cfg"
const GHOSTS := "user://wheelies_ghosts.cfg"
const MEDALS := {park = [84.0, 90.0, 99.0], kitchen = [93.0, 100.0, 110.0], canyon = [98.0, 105.0, 116.0], lantern = [118.0, 127.0, 140.0]}
var launcher := {}               # filled by CR8V Station: {home = Callable, ...}
var set_ := {sound = 90, music = 60, rumble = true, low = false, auto = false, help = true, beside = false, pace = 1}
var mode := "menu"               # menu, race, over, podium, pause
var job := "demo"                # demo, stand, cup, race, trial
var track := "park"
var seats: Array = [{dev = -1, look = {kind = 0, tone = 5}, kart = 0}]
var spare: Array = [{look = {kind = 1, tone = 8}, kart = 3}, {look = {kind = 5, tone = 7}, kart = 1}, {look = {kind = 7, tone = 4}, kart = 2}]
var best := {}                   # track -> {time, lap}
var cup_best := [0, 0, 0]        # 1 bronze, 2 silver, 3 gold for each speed
var ghosts := {}                 # track -> {data, look, kart}
var cups := Cups.new()
var curs := {}                   # device -> what it points at, on the pages where everybody chooses
var ready_ := {}                 # device -> has chosen
var all_set := 0.0               # everybody has: a moment to enjoy it, then on
var scene := "demo"              # what the camera shows behind the pages: demo, stand, crew
var last := -1                   # the device that was touched last
var show_ := Show.new()
var menu := Menu.new()
var hud := Hud.new()
var pads := Pads.new()
var sounds := Sounds.new()
var icons := Icons.new()
var stands: Array = []           # the karts on the page where you choose
var mate: Node3D                 # who stands on the page of the crew
var mate_joy := 0.0
var greeted := false             # the rival has had a word
var chat := 0.0                  # how long the radio stays quiet
var stand_cam := Camera3D.new()
var wipe := 0.0
var then := Callable()
var since := 0.0
var leg := 0
var field: Array = []            # who drives in this cup or race
var points := {}
var final: Array = []
var target := 0.0
var record := false
var nav := {}
var held := ""
var laggy := 0.0
var smooth_before := 0
var scale_before := 1.0
var feats := {}                  # what each person did in this race
var clock := 0.0
var look_t := 0.0
# A controller that somebody plays with is gone: flat battery, out of reach. The game waits.
func unplugged(device: int, here: bool) -> void:
	if not here and Pads.met.erase(device) and mode == "race": pause()
var presents: Variant = null         # "CR8V GAMES presents", over the menu
func _ready() -> void:
	Input.joy_connection_changed.connect(unplugged)
	smooth_before = get_viewport().msaa_3d
	scale_before = get_viewport().scaling_3d_scale
	keep_load()
	add_child(sounds)
	add_child(icons)
	var layer := CanvasLayer.new()
	add_child(layer)
	show_.stage = layer
	add_child(show_)
	show_.heard.connect(heard)
	add_child(stand_cam)
	stand_cam.far = 900.0
	stand_cam.fov = 34.0
	hud.ring = self
	layer.add_child(hud)
	menu.ring = self
	apply()
	for i in seats.size(): icons.seat(i, seats[i].look)
	menu.open("main")
	attract()
	cups.wake(self)
	stored()
	if DisplayServer.get_name() != "headless": presents = load("res://presents.gd").play(self, sounds)
func _exit_tree() -> void:
	get_viewport().msaa_3d = smooth_before
	get_viewport().scaling_3d_scale = scale_before
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and mode == "race" and DisplayServer.get_name() != "headless": pause()
# ---- what is kept
static func whole(v: Variant, most: int) -> int: return clampi(int(v), 0, most) if v is int or v is float else 0
# Who was somebody with a hat drove before the crew came: those drivers are gone, and he starts as Knox.
static func seat_ok(q: Variant) -> Dictionary:
	var l: Variant = q.get("look", {}) if q is Dictionary else {}
	if not l is Dictionary: l = {}
	return {look = {kind = 0 if l.has("hat") else whole(l.get("kind"), 7), tone = 5 if l.has("hat") else whole(l.get("tone"), 9)}, kart = whole(q.get("kart"), 3) if q is Dictionary else 0}
static func number(v: Variant) -> float: return float(v) if v is float and is_finite(v) and v > 0.0 else 0.0
func keep_load() -> void:
	var f := ConfigFile.new()
	if f.load(SAVE) == OK:
		for k: String in set_:
			var v: Variant = f.get_value("set", k, set_[k])
			if typeof(v) == typeof(set_[k]): set_[k] = v
		set_.sound = clampi(set_.sound, 0, 100)
		set_.music = clampi(set_.music, 0, 100)
		set_.pace = clampi(set_.pace, 0, 2)
		var l: Variant = f.get_value("who", "seats", [])
		if l is Array and not l.is_empty():
			var q := seat_ok(l[0])
			seats[0].look = q.look
			seats[0].kart = q.kart
			for i in mini(3, l.size() - 1): spare[i] = seat_ok(l[i + 1])
		for id: String in Road.ORDER:
			var t := number(f.get_value("best", id, 0.0))
			var lap := number(f.get_value("laps", id, 0.0))
			if t > 0.0: best[id] = {time = t, lap = lap}
		var c: Variant = f.get_value("cups", "best", [])
		if c is Array and c.size() == 3: for i in 3: cup_best[i] = whole(c[i], 3)
	f = ConfigFile.new()
	if f.load(GHOSTS) == OK:
		for id: String in Road.ORDER:
			var q: Variant = f.get_value("ghosts", id, {})
			if q is Dictionary and q.get("data") is PackedFloat32Array and q.data.size() >= 16 and q.data.size() <= 24000 and q.data.size() % 4 == 0:
				if range(q.data.size()).any(func (i: int) -> bool: return not is_finite(q.data[i])): continue
				var s := seat_ok(q)
				ghosts[id] = {data = q.data, look = s.look, kart = s.kart}
func keep_save() -> void:
	var f := ConfigFile.new()
	for k: String in set_: f.set_value("set", k, set_[k])
	var l: Array = seats.map(func (s: Dictionary) -> Dictionary: return {look = s.look, kart = s.kart})
	l.append_array(spare)
	f.set_value("who", "seats", l.slice(0, 4))
	for id: String in best:
		f.set_value("best", id, best[id].time)
		f.set_value("laps", id, best[id].lap)
	f.set_value("cups", "best", cup_best)
	f.save(SAVE)
func keep_ghosts() -> void:
	var f := ConfigFile.new()
	for id: String in ghosts: f.set_value("ghosts", id, ghosts[id])
	f.save(GHOSTS)
func apply() -> void:
	sounds.volume(set_.sound / 100.0, set_.music / 100.0)
	var v := get_viewport()
	show_.low = set_.low
	if show_.race: for c: RefCounted in show_.race.racers: c.helped = c.seat >= 0 and set_.help and mode != "menu"
	show_.beside = set_.beside
	show_.smooth = Viewport.MSAA_DISABLED if set_.low else Viewport.MSAA_4X
	show_.scale_ = Light.scale(v, scale_before) if set_.low else scale_before
	v.msaa_3d = show_.smooth
	v.scaling_3d_scale = show_.scale_
	show_.quality()
	show_.fit()
func leave() -> void:
	keep_save()
	if launcher.has("home"): launcher.home.call()
	else: get_tree().quit()
static func exact(t: float) -> String: return "%d:%05.2f" % [int(t / 60.0), fmod(t, 60.0)]
static func medal(id: String, i: int) -> float: return MEDALS[id][i]
static func medal_of(id: String, t: float) -> int:
	for i in 3: if t <= MEDALS[id][i]: return i
	return 3
static func road_name(id: String) -> String: return Road.data()[id].name
static func key(c: RefCounted) -> String: return "s%d" % c.seat if c.seat >= 0 else "w%d" % c.who
func what() -> String: return "%s, race %d of 4" % [road_name(track), leg + 1] if job == "cup" else road_name(track)
func seat_of(d: int) -> int:
	for i in seats.size(): if seats[i].dev == d: return i
	return -1
# ---- setting it up. through: the curtain closes, then it happens.
func through(f: Callable) -> void:
	if DisplayServer.get_name() == "headless":
		f.call()
		return
	if then.is_valid(): return
	then = f
	sounds.play("puff", 2.0, 0.7)
func clear_stand() -> void:
	for k: Node in stands: k.queue_free()
	stands.clear()
	if mate: mate.queue_free()
	mate = null
func attract() -> void:
	clear_stand()
	job = "demo"
	scene = "demo"
	var who: Array = []
	var order := range(8)
	order.shuffle()
	for i in 8: who.append({who = order[i], kart = Crew.of(order[i]).kart, look = {kind = order[i], tone = Doll.tone_of(order[i])}})
	show_.open(Road.ORDER[randi() % 4], who, {level = 1, pace = 1, laps = 2}, 0)
	show_.race.time = -0.5
	sounds.hush()
	sounds.tune("menu")
func to_menu(p := "main") -> void: through(back_home.bind(p))
func back_home(p: String) -> void:
	mode = "menu"
	hud.clear()
	menu.open("main")
	hud.slide = 0.0
	var was := job
	attract()
	if p != "main":
		job = was
		menu.go(p)
# ---- choosing: everybody stands on the left, the grid lies on the right.
func choose() -> void:
	if menu.name() == "drivers":
		if job == "trial": while seats.size() > 1: part(seats.size() - 1)
		if seats.size() == 1 and (seats[0].dev == -1 or last >= 0): seats[0].dev = last
	curs.clear()
	ready_.clear()
	all_set = 0.0
	for s: Dictionary in seats: curs[s.dev] = home_of(s)
	if scene != "stand":
		scene = "stand"
		show_.open("park", [{who = 0, kart = 0, look = seats[0].look}], {laps = 1}, 0)
		show_.karts[0].visible = false
		sounds.hush()
		sounds.tune("menu")
	pose()
# Where a pointer starts: on what that person has.
func home_of(s: Dictionary) -> int: return menu.GRID.find(s.look.kind) if menu.name() == "drivers" else int(s.kart)
func model(i: int) -> Node3D:
	var s: Dictionary = seats[i]
	if menu.name() == "drivers":
		var d := Doll.new()
		add_child(d)
		d.dress(s.look)
		return d
	var k := Kart.new()
	k.fine = true
	add_child(k)
	k.dress(s.look, s.kart)
	k.shell.visible = false
	return k
func pose() -> void:
	clear_stand()
	for i in seats.size():
		icons.seat(i, seats[i].look)
		stands.append(model(i))
	choose_step(0.01)
# Only one of them changed.
func again(i: int) -> void:
	if i >= stands.size(): return
	stands[i].queue_free()
	stands[i] = model(i)
	icons.seat(i, seats[i].look)
	choose_step(0.001)
var wheel_round := 0.0
func choose_step(dt: float) -> void:
	if all_set > 0.0:
		all_set -= dt
		if all_set <= 0.0:
			if menu.name() == "drivers": menu.go("karts")
			else:
				keep_save()
				menu.onward()
			return
	var r: RefCounted = show_.race.road
	var f: Vector3 = r.vec(r.T, 14.0)
	f = Vector3(f.x, 0, f.z).normalized()
	var right := f.cross(Vector3.UP)
	var mid: Vector3 = r.at(14.0, 0.0)
	var n := stands.size()
	if n == 0: return
	var on_foot: bool = not "wheels" in stands[0]          # they stay in the picture behind the pages after this one
	# How far away the camera stands follows from how much room each of them has.
	var room: float = 700.0 if n == 1 else 800.0 / n                 # in the measure of the page
	var tall: float = (1.62 if on_foot else 2.05) if n == 1 else 0.0
	var lens := tan(deg_to_rad(stand_cam.fov * 0.5))
	var high: float = hud.size.y / hud.k if hud.size.y > 10.0 else 1080.0
	var metre: float = 640.0 / tall if n == 1 else room / (0.98 if on_foot else 2.35)       # how big a metre is on the page
	if not on_foot and n == 1: metre = room / 2.75
	var away := high * 0.5 / lens / metre
	var ground := high * 0.5 - 800.0                                    # their feet are this far above the middle of the picture
	var h := (0.30 if on_foot else 0.44) if n == 1 else 0.34
	var x := 0.0
	stand_cam.fov = 34.0
	# Seen a little from above; shifted, so that they stand on the left without leaning.
	var eye := mid + f * away * cos(h * 0.5) + Vector3.UP * (away * sin(h * 0.5) + 0.5)
	stand_cam.position = eye
	stand_cam.look_at(mid + Vector3.UP * 0.5)
	var b := stand_cam.global_transform.basis
	stand_cam.position += b.x * 420.0 / metre - b.y * (ground / metre + 0.5 * cos(h * 0.5))
	stand_cam.make_current()
	wheel_round += dt
	for i in n:
		var s: Dictionary = seats[i]
		var it: Node3D = stands[i]
		var set_go: bool = ready_.get(s.dev, false)
		x = (i - (n - 1) * 0.5) * room / metre
		var spot: Vector3 = mid + b.x * x
		spot.y = r.ground(14.0, 0.0)
		it.position = spot
		var front := atan2(f.x, f.z)
		if on_foot:
			it.rotation.y = lerp_angle(it.rotation.y, front - 0.12 + (0.16 * sin(clock * 0.6 + i) if not set_go else 0.0), 1.0 - exp(-8.0 * dt)) if dt > 0.005 else front - 0.12
			it.ride(null, dt, 1.0 if set_go else 0.0)
		else:
			it.rotation.y = front - 0.65 + (wheel_round * 0.75 if n == 1 else 0.5 * sin(clock * 0.7 + i))
			it.doll.ride(null, dt, 1.0 if set_go else 0.0)
			it.blob.global_transform = Transform3D(it.global_transform.basis, spot + Vector3.UP * 0.05)
func line_up(list: Array, _where: String) -> void:
	clear_stand()
	var r: RefCounted = show_.race.road
	var f: Vector3 = r.vec(r.T, 14.0)
	var right: Vector3 = r.vec(r.R, 14.0)
	for i in list.size():
		var k := Kart.new()
		k.fine = true
		add_child(k)
		k.dress(list[i].look, list[i].kart)
		stands.append(k)
	var mid: Vector3 = r.at(14.0, 0.0)
	# The faces have to stay clear of what is written above and below them.
	stand_cam.position = mid + f * 9.5 + Vector3.UP * 1.7
	stand_cam.look_at(mid + Vector3.UP * 0.62)
	stand_cam.make_current()
	stand_step(0.01, right, f)
# One of the crew on their feet, their own kart behind them.
func meet(i: int) -> void:
	if scene != "crew":
		scene = "crew"
		show_.open("park", [{who = 0, kart = 0, look = seats[0].look}], {laps = 1}, 0)
		show_.karts[0].visible = false
	clear_stand()
	mate_joy = 0.0
	hud.slide = 0.0
	var look := {kind = i, tone = Doll.tone_of(i)}
	mate = Doll.new()
	add_child(mate)
	mate.dress(look)
	var k := Kart.new()
	k.fine = true
	add_child(k)
	k.dress(look, Crew.of(i).kart)
	k.doll.visible = false
	k.shell.visible = false
	stands.append(k)
	var r: RefCounted = show_.race.road
	var f: Vector3 = r.vec(r.T, 14.0)
	var right: Vector3 = r.vec(r.R, 14.0)
	var mid: Vector3 = r.at(14.0, 0.0)
	mate.position = mid
	k.position = r.at(12.1, 0.55)
	k.rotation.y = atan2(f.x, f.z) - 0.75
	k.blob.global_transform = Transform3D(k.global_transform.basis, k.position + Vector3.UP * 0.05)
	stand_cam.position = mid + f * 3.7 + Vector3.UP * 0.86 - right * 0.36
	stand_cam.look_at(mid + Vector3.UP * 0.66 - right * 0.36)
	stand_cam.make_current()
	meet_step(0.01)
func meet_step(dt: float) -> void:
	if mate == null: return
	var f: Vector3 = show_.race.road.vec(show_.race.road.T, 14.0)
	mate_joy = maxf(0.0, mate_joy - dt)
	mate.rotation.y = atan2(f.x, f.z) + 0.10 + 0.10 * sin(clock * 0.6)
	mate.ride(null, dt, 1.0 if mate_joy > 0.0 else 0.0)
func cheer(i: int) -> void:
	mate_joy = 1.6
	sounds.play("got", -4.0)
	hud.talk(i, Crew.line(i, "win"))
func stand_step(dt: float, right := Vector3.ZERO, f := Vector3.ZERO) -> void:
	var r: RefCounted = show_.race.road
	if f == Vector3.ZERO:
		f = r.vec(r.T, 14.0)
		right = r.vec(r.R, 14.0)
	var n := stands.size()
	for i in n:
		var k: Node3D = stands[i]
		var side: float = -(i - 1.5) * 2.52
		var ahead := 0.0
		var up := 0.0
		if mode == "podium":
			side = [0.0, -2.3, 2.3][i]
			ahead = [0.9, 0.0, -0.4][i]
		k.position = r.at(14.0 + ahead, side) + Vector3.UP * up
		k.rotation.y = atan2(f.x, f.z) + 0.42 * sin(clock * 0.7 + i)
		k.doll.ride(null, dt, 1.0 if mode == "podium" and i < 3 else 0.0)
		k.shell.visible = false
		k.blob.global_transform = Transform3D(k.global_transform.basis, k.position + Vector3.UP * 0.05)
# Eight for the grid: the people, and drivers nobody took.
func gather() -> void:
	field.clear()
	points.clear()
	leg = 0
	var free := range(8).filter(func (i: int) -> bool: return not seats.any(func (s: Dictionary) -> bool: return s.look.kind == i))
	free.shuffle()
	for i in 8 - seats.size():
		var q: int = free[i % free.size()]
		field.append({who = q, kart = Crew.of(q).kart if randf() < 0.7 else randi() % 4, seat = -1, look = {kind = q, tone = Doll.tone_of(q)}})
	for i in seats.size(): field.append({who = seats[i].look.kind, kart = seats[i].kart, seat = i, look = seats[i].look})
	for q: Dictionary in field: points[mark(q)] = 0
static func mark(q: Dictionary) -> String: return "s%d" % q.seat if q.seat >= 0 else "w%d" % q.who
func start_cup() -> void:
	keep_save()
	through(func () -> void:
		gather()
		begin(Road.ORDER[0]))
func start_race() -> void:
	keep_save()
	through(func () -> void:
		gather()
		begin(track))
func start_trial() -> void: through(solo)
func solo() -> void:
	job = "trial"
	open_race([{who = seats[0].look.kind, kart = seats[0].kart, seat = 0, look = seats[0].look}], {pace = 1, level = 1, items = false, help = set_.help}, 1)
	show_.race.racers[0].item = "fizz3"
	show_.race.racers[0].left = 3
	target = best.get(track, {}).get("time", 0.0)
	if ghosts.has(track): show_.ghost_from(ghosts[track].data, ghosts[track].look, ghosts[track].kart)
func begin(id: String) -> void:
	track = id
	# After the first race whoever leads the cup starts in front.
	if leg > 0: field.sort_custom(func (a: Dictionary, b: Dictionary) -> bool: return points[mark(a)] > points[mark(b)])
	open_race(field, {pace = set_.pace, level = set_.pace, help = set_.help}, seats.size())
func open_race(who: Array, how: Dictionary, watch: int) -> void:
	clear_stand()
	hud.clear()
	show_.open(track, who, how, watch)
	pads.forget()
	feats.clear()
	for i in seats.size(): feats[i] = {hits = 0, worst = 0, tricks = 0, falls = 0}
	mode = "race"
	since = 0.0
	record = false
	greeted = job == "trial"
	chat = 5.0
	sounds.tune(track)
	sounds.hush()
func once_more() -> void:
	through(func () -> void:
		if job == "trial": solo()
		else: begin(track))
func next_leg() -> void:
	if leg >= 3: through(end_cup)
	else: through(func () -> void:
		leg += 1
		begin(Road.ORDER[leg]))
func end_cup() -> void:
	final.clear()
	for q: Dictionary in field: final.append([points[mark(q)], Race.NAMES[q.who], q.who, q.seat, q])
	final.sort_custom(func (a: Array, b: Array) -> bool: return a[0] > b[0] if a[0] != b[0] else a[3] > b[3])
	mode = "podium"
	since = 0.0
	hud.slide = 0.0
	menu.open("podium")
	var top: Array = final.slice(0, 3)
	sounds.hush()
	show_.open("park", [{who = 0, kart = 0, look = seats[0].look}], {laps = 1}, 0)
	show_.karts[0].visible = false
	line_up(top.map(func (a: Array) -> Dictionary: return {look = a[4].look, kart = a[4].kart}), "park")
	var mine := -1
	for i in final.size(): if final[i][3] >= 0 and mine < 0: mine = i
	if mine < 3: cup_best[set_.pace] = maxi(cup_best[set_.pace], 3 - mine)
	sounds.duck = 3.4
	sounds.play("win" if mine < 3 else "lose", 0.0, 1.0, 0.0)
	cups.win("cup_done")
	if mine == 0:
		cups.win("cup_won")
		if set_.pace == 2: cups.win("cup_wild")
	cups.keep()
	keep_save()
func pause() -> void:
	mode = "pause"
	menu.open("pause")
	hud.slide = 0.0
	sounds.hush()
	sounds.pick()
func resume() -> void:
	mode = "race"
	pads.forget()
	sounds.pick(true)
# ---- one picture
func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	clock += dt
	since += dt
	ease_off(dt)
	curtain(dt)
	steer()
	sounds.step(dt, mode == "pause")
	show_.fit()
	match mode:
		"menu":
			if scene == "stand": choose_step(dt)
			elif scene == "crew": meet_step(dt)
			else: demo(dt)
		"podium":
			stand_step(dt)
			if randf() < dt * 9.0: show_.fx.puff(stands[0].position + Vector3(randf_range(-4, 4), 3.4, randf_range(-1, 1)), 5, Color(Doll.TONES[[0, 1, 4, 5, 7][randi() % 5]]), 0.18, 1.6, 1.8, 0.5, 2.2)
			show_.fx.step(dt, null)
		"race": play(dt)
		"over":
			show_.step(dt, {})
			show_.draw(dt)
	hud.tick(dt)
func curtain(dt: float) -> void:
	if then.is_valid():
		wipe = minf(1.0, wipe + dt * 3.6)
		if wipe >= 1.0:
			var f := then
			then = Callable()
			f.call()
	else: wipe = maxf(0.0, wipe - dt * 2.8)
func demo(dt: float) -> void:
	show_.step(dt, {})
	look_t += dt
	show_.draw(dt, [fmod(look_t, 16.0) > 11.0])
	if show_.race.time > 65.0 and scene == "demo" and not then.is_valid() and menu.name() == "main": through(attract_again)
func attract_again() -> void: if mode == "menu" and job == "demo" or job in ["cup", "race", "trial"] and mode == "menu": attract()
func play(dt: float) -> void:
	var wish := {}
	var looks: Array = []
	for i in show_.seen.size():
		var r: Dictionary = pads.read_seat(i, seats, set_.auto)
		wish[i] = r
		looks.append(r.look)
	# The gas by itself does not spoil the start, but it earns no perfect one either.
	if set_.auto and show_.race.time < -0.5: for i: int in wish: wish[i].gas = 0.0
	show_.step(dt, wish)
	show_.draw(dt, looks)
	for i in show_.seen.size():
		sounds.drive(i, show_.seen[i], dt, show_.seen.size())
		buzz(show_.seen[i], dt)
	chat = maxf(0.0, chat - dt)
	if not greeted and show_.race.time > -2.9:
		greeted = true
		if seats.size() == 1: greet()
	if job == "trial": show_.record(show_.seen[0])
	if show_.race.ended and since > 2.8 and not then.is_valid(): finish()
# You feel the tyres slide, more as the boost grows, and the rough beside the road.
var buzzed := 0.0
func pad_of(c: RefCounted) -> int:
	var d: int = seats[c.seat].dev if c.seat >= 0 and c.seat < seats.size() else -1
	return last if c.seat == 0 and d < 0 and last >= 0 and seat_of(last) < 0 else d
func buzz(c: RefCounted, dt: float) -> void:
	if c == show_.seen[0]: buzzed = fmod(buzzed + dt, 0.12)
	if buzzed >= dt or not set_.rumble or c.done > 0.0 or show_.race.time < 0.0: return
	var d := pad_of(c)
	if d < 0: return
	if c.off and not c.air and c.v > 5.0: pads.rumble(d, 0.22, 0.10, 0.14)
	elif c.drift != 0 and not c.air: pads.rumble(d, 0.10 + 0.05 * c.tier(), 0.04 * c.tier(), 0.14)
# Before the start: whoever cannot stand you says so, or you say it to them.
func greet() -> void:
	var me: int = seats[0].look.kind
	var them: int = Crew.of(me).rival
	if not field.any(func (q: Dictionary) -> bool: return q.who == them): return
	hud.talk(them if Crew.of(them).rival == me and randf() < 0.6 else me, "")
# A word over the radio, now and then.
func shout(who: int, what_: String) -> void:
	if chat > 0.0 or seats.size() > 1 or not job in ["cup", "race"] or show_.race.ended: return
	chat = 7.0
	hud.talk(who, Crew.line(who, what_))
func near(c: Variant) -> float:
	# How loud something is for the people who play.
	if not c is RefCounted: return -6.0
	if c.seat >= 0: return 0.0
	var far := 1e9
	for q: RefCounted in show_.seen: far = minf(far, q.p.distance_to(c.p))
	return -4.0 - far * 0.55
func heard(c: Variant, what_: String, more: Variant) -> void:
	if mode == "menu" or job == "demo": return
	var mine: bool = c is RefCounted and c.seat >= 0
	var db := near(c)
	match what_:
		"beep":
			hud.count = [more, 0.0]
			sounds.play("beep", 0.0, 1.0, 0.0)
		"go":
			hud.count = [0, 0.0]
			sounds.play("go", 0.0, 1.0, 0.0)
		"hop", "jump", "wall", "trick": sounds.play(what_, db)
		"land": if more > 3.0: sounds.play("land", db)
		"knock": sounds.play("knock", db + clampf(more.hard - 6.0, -6.0, 4.0))
		"box", "burnt", "fell", "back", "popped": sounds.play(what_, db)
		"coin": if mine: sounds.play("coin", 0.0, 1.0 + 0.02 * c.coins, 0.0)
		"got": if mine: sounds.play("got", 0.0, 1.0, 0.0)
		"used": sounds.play({fizz3 = "fizz", buttons = "buttons", yarn = "yarn", plane = "plane"}.get(more, more), db + (6.0 if more in ["wash", "needle"] and not mine else 0.0))
		"started", "drift1", "drift2", "drift3", "pad", "tricked": sounds.play("boost", db, {started = 0.95, drift1 = 1.15, drift2 = 1.0, drift3 = 0.88}.get(what_, 1.0))
		"slipped": sounds.play("slipped", db)
		"hurt": sounds.play("hit", db)
		"burst": sounds.play("burst", 0.0)
		"broke": sounds.play("broke", -4.0)
		"bounce": sounds.play("bounce", -8.0)
		"lap":
			if mine:
				var last: bool = more == show_.race.laps
				sounds.play("last" if last else "lap", 0.0, 1.0, 0.0)
				hud.say(c, "LAST LAP!" if last else "LAP %d" % more, Hud.GOLD)
				if last: sounds.quick = 1.09
	if what_ == "struck" and not mine and more.who.seat >= 0: shout(c.who, "hit")
	if not mine: return
	match what_:
		"started": hud.say(c, "PERFECT START!" if more >= 1.0 else "GOOD START", Hud.GOLD)
		"burnt": hud.say(c, "TOO EARLY!", Hud.HOT)
		"tricked": hud.say(c, "TRICK!", Hud.PLUM.lightened(0.45))
		"slipped": hud.say(c, "SLIPSTREAM!", Color("8fd3ff"))
		"struck":
			hud.say(c, "GOT %s!" % more.who.name.to_upper(), Hud.HOT)
			if randf() < 0.5: shout(more.who.who, "ouch")
			else: shout(c.who, "hit")
		"got": hud.say(c, str(Items.ALL[more][0]).to_upper(), Hud.PAPER)
		"finish":
			sounds.duck = 2.6
			sounds.play("finish" if c.place <= 3 or job == "trial" else "lose", 0.0, 1.0, 0.0)
	var d := pad_of(c)
	if set_.rumble and d >= 0:
		match what_:
			"hurt": pads.rumble(d, 0.6, 1.0, 0.35)
			"land": if more > 5.0: pads.rumble(d, 0.35, 0.15, 0.10)
			"wall", "knock": pads.rumble(d, 0.3, 0.3, 0.10)
			"drift1", "drift2", "drift3", "fizz", "pad", "started", "tricked": pads.rumble(d, 0.5, 0.2, 0.18)
	if job in ["cup", "race", "trial"]: trophies(c, what_, more)
# ---- trophies
func trophies(c: RefCounted, what_: String, more: Variant) -> void:
	var f: Dictionary = feats.get(c.seat, {})
	if f.is_empty(): return
	match what_:
		"started": if more >= 1.0: cups.win("start")
		"drift3": cups.count("pinks", 1, "pink", 40)
		"tricked": cups.count("tricks", 1, "tricks", 50)
		"coin": if c.coins >= 10: cups.win("ten")
		"hurt": f.hits += 1
		"fell": f.falls += 1
		"struck":
			if more.how == "needle" and more.who.place == 1: cups.win("needle")
			if more.how == "yarn": cups.win("yarn")
		"lap": if more == show_.race.laps and job != "trial": f.worst = c.place
		"finish":
			if job == "trial": return
			cups.win("first_race")
			if cups.one_of("drivers", str(c.who)) >= 8: cups.win("everybody")
			if seats.size() > 1: cups.win("together")
			if c.place == 1:
				cups.win("first_win")
				if f.hits == 0 and f.falls == 0: cups.win("clean")
				if f.worst >= 6: cups.win("comeback")
				if cups.one_of("won", track) >= Road.ORDER.size(): cups.win("all_won")
			cups.keep()
func stored() -> void:
	for id: String in best: if medal_of(id, best[id].time) == 0: cups.win("gold_time")
	if Road.ORDER.all(func (id: String) -> bool: return best.has(id) and medal_of(id, best[id].time) <= 1): cups.win("four_times")
func finish() -> void:
	mode = "over"
	since = 0.0
	hud.slide = 0.0
	sounds.hush()
	sounds.quick = 1.0
	if job == "trial":
		var c: RefCounted = show_.seen[0]
		record = target <= 0.0 or c.done < target
		var lap: float = c.laps.min()
		var was: Dictionary = best.get(track, {})
		best[track] = {time = c.done if record else was.time, lap = minf(lap, was.get("lap", lap)) if was.get("lap", 0.0) > 0.0 else lap}
		if record:
			ghosts[track] = {data = show_.tape, look = seats[0].look.duplicate(), kart = seats[0].kart}
			keep_ghosts()
			if target > 0.0: cups.win("ghost")
		stored()
		cups.keep()
		keep_save()
	else:
		var all: Array = show_.race.standing()
		for i in all.size(): points[key(all[i])] = points.get(key(all[i]), 0) + Race.POINTS[i]
	menu.open("over")
# ---- Pressing things outside a race
func _input(e: InputEvent) -> void:
	Pads.meet(e)
	Signs.meet(e)
	if e is InputEventKey or e is InputEventMouseButton: last = -1
	elif e is InputEventJoypadButton or e is InputEventJoypadMotion and absf(e.axis_value) > 0.5: last = e.device
	if then.is_valid() or e is InputEventJoypadMotion or (e.is_pressed() and e.is_echo()): return
	var code: int = e.physical_keycode if e is InputEventKey and e.pressed else -1
	var btn: int = e.button_index if e is InputEventJoypadButton and e.pressed else -1
	if mode == "race":
		if code == KEY_ESCAPE or btn == JOY_BUTTON_START: pause()
		return
	if e is InputEventMouse:
		mouse(e)
		return
	if menu.picks():
		who_key(e, code, btn)
		return
	if mode in ["over", "podium"] and since < 0.7: return
	if code in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE] or btn == JOY_BUTTON_A: menu.press()
	elif code in [KEY_ESCAPE, KEY_BACKSPACE] or btn == JOY_BUTTON_B or (btn == JOY_BUTTON_START and mode == "pause"): menu.back()
# Everybody has a pointer of their own on the pages where you choose.
func who_key(_e: InputEvent, code: int, btn: int) -> void:
	if btn < 0 and code < 0: return
	var d := _e.device if btn >= 0 else -1
	var half := -2 if code in [KEY_SPACE, KEY_F, KEY_J] else -3 if code in [KEY_ENTER, KEY_KP_ENTER] else -1
	if seat_of(-2) >= 0 and btn < 0: d = half if half != -1 else -2
	if btn in [JOY_BUTTON_A, JOY_BUTTON_START] or code in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
		# A second pair of hands on the same keyboard: the arrows' own key, with shift held.
		if d == -1 and code in [KEY_ENTER, KEY_KP_ENTER] and may_join() and seat_of(-1) >= 0 and Pads.k(KEY_SHIFT):
			seats[seat_of(-1)].dev = -2
			curs[-2] = curs.get(-1, 0)
			curs.erase(-1)
			ready_.erase(-1)
			d = -3
		if seat_of(d) < 0: join(d)
		else: chosen(d)
	elif btn == JOY_BUTTON_B or code in [KEY_ESCAPE, KEY_BACKSPACE]: no(d)
# Not yet, not me, or one page back.
func no(d: int) -> void:
	if not menu.picks():
		menu.back()
		return
	var j := seat_of(d)
	if ready_.get(d, false):
		ready_.erase(d)
		all_set = 0.0
		sounds.pick()
	elif j > 0 and menu.name() == "drivers": part(j)
	else:
		keep_save()
		menu.back()
func may_join() -> bool: return menu.name() == "drivers" and job != "trial" and seats.size() < 4
func join(d: int) -> void:
	# A controller takes over from a keyboard nobody has touched.
	if seats.size() == 1 and d >= 0 and seats[0].dev == -1 and last == d and (not may_join() or not ready_.get(-1, false)):
		curs[d] = curs.get(-1, 0)
		curs.erase(-1)
		seats[0].dev = d
		chosen(d)
		return
	if not may_join():
		sounds.play("no")
		return
	var q: Dictionary = spare.pop_front() if not spare.is_empty() else {look = {kind = seats.size(), tone = seats.size()}, kart = 0}
	seats.append({dev = d, look = q.look, kart = q.kart})
	own_tone(seats.size() - 1, q.look.tone)
	curs[d] = home_of(q)
	all_set = 0.0
	sounds.play("got")
	pose()
# No two people in the same colour.
func own_tone(j: int, want: int) -> void:
	var t := want
	while seats.any(func (s: Dictionary) -> bool: return s != seats[j] and s.look.tone == t): t = (t + 1) % 10
	seats[j].look.tone = t
func part(i: int) -> void:
	if seats.size() < 2: return
	curs.erase(seats[i].dev)
	ready_.erase(seats[i].dev)
	spare.push_front({look = seats[i].look, kart = seats[i].kart})
	seats.remove_at(i)
	sounds.play("popped", -4.0)
	if seat_of(-3) < 0 and seat_of(-2) >= 0:
		curs[-1] = curs.get(-2, 0)
		curs.erase(-2)
		ready_.erase(-2)
		seats[seat_of(-2)].dev = -1
	if scene == "stand" and menu.picks(): pose()
	settle()
# Pointing at somebody is enough to see them: they step into the picture at once.
func point(d: int, i: int) -> void:
	var j := seat_of(d)
	if j < 0 or ready_.get(d, false) or curs.get(d, -1) == i or i >= menu.rows.size(): return
	curs[d] = i
	sounds.pick()
	wear(j, menu.rows[i])
func wear(j: int, q: Dictionary) -> void:
	var s: Dictionary = seats[j]
	match q.key:
		"kind":
			if q.n < 0 or s.look.kind == q.n: return
			s.look.kind = q.n
			own_tone(j, Doll.tone_of(q.n))
		"kart":
			if s.kart == q.n: return
			s.kart = q.n
		_: return
	again(j)
func chosen(d: int) -> void:
	var j := seat_of(d)
	if j < 0 or ready_.get(d, false) or not curs.has(d): return
	var q: Dictionary = menu.rows[curs[d]]
	if q.key == "tone":
		# Somebody else has it: they change places.
		for s: Dictionary in seats: if s != seats[j] and s.look.tone == q.n: s.look.tone = seats[j].look.tone
		seats[j].look.tone = q.n
		sounds.play("got", -4.0)
		pose()
		return
	if q.key == "kind" and q.n < 0:
		var free := range(8).filter(func (n: int) -> bool: return not seats.any(func (s: Dictionary) -> bool: return s.look.kind == n))
		curs[d] = menu.GRID.find(free.pick_random())
		q = menu.rows[curs[d]]
	wear(j, q)
	ready_[d] = true
	sounds.play("got", -2.0, 1.12)
	settle()
func settle() -> void:
	if menu.picks() and seats.all(func (s: Dictionary) -> bool: return ready_.get(s.dev, false)): all_set = 0.55
func mouse(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT:
		no(seats[0].dev)
		return
	var p: Vector2 = hud.make_input_local(e).position / hud.k
	var all: Array = menu.rects(hud.w)
	for i in all.size():
		if not all[i].has_point(p): continue
		var tap: bool = e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT
		if menu.picks():
			point(seats[0].dev, i)
			if tap: chosen(seats[0].dev)
			return
		if menu.at != i:
			menu.at = i
			sounds.pick()
			if menu.name() == "crew": meet(i)
		if tap and (since > 0.7 or not mode in ["over", "podium"]):
			if menu.rows[i].get("turns", false):
				var n: int = hud.answer(all[i], menu.rows[i], p)
				if n >= 0: menu.pick(n)
			else: menu.press()
		return
func steer() -> void:
	if mode == "race" or then.is_valid():
		nav.clear()
		return
	var all: Array = [-1] + Pads.all()
	if menu.picks() and seat_of(-2) >= 0: all = [-2, -3] + Pads.all()
	for d: int in all:
		var q := pads.raw(d)
		var v := Vector2i.ZERO
		if absf(q.up) > 0.55 and absf(q.up) >= absf(q.steer): v.y = -int(signf(q.up))
		elif absf(q.steer) > 0.55: v.x = int(signf(q.steer))
		if v == Vector2i.ZERO:
			nav.erase(d)
			continue
		var now := Time.get_ticks_msec()
		var o: Dictionary = nav.get(d, {})
		if o.get("v") != v: nav[d] = {v = v, next = now + 330}
		elif now < o.next: continue
		else: o.next = now + 95
		if not menu.picks(): menu.move(v)
		elif seat_of(d) >= 0 and curs.has(d): point(d, menu.near(curs[d], v, hud.w))
# A computer that cannot keep up gets a softer picture, not a slower game.
func ease_off(dt: float) -> void:
	if DisplayServer.get_name() == "headless" or dt > 0.049: return
	laggy = clampf(laggy + (dt if dt > 0.0215 else -dt * 0.6), 0.0, 4.0)
	if laggy < 3.0: return
	laggy = 0.0
	if show_.smooth == Viewport.MSAA_4X: show_.smooth = Viewport.MSAA_2X
	elif show_.scale_ > 0.8: show_.scale_ = 0.75
	elif show_.smooth != Viewport.MSAA_DISABLED: show_.smooth = Viewport.MSAA_DISABLED
	elif show_.scale_ > 0.6: show_.scale_ = 0.6
	else: return
	get_viewport().msaa_3d = show_.smooth
	get_viewport().scaling_3d_scale = show_.scale_
	show_.quality()
