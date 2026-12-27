extends Node3D
# CR8V Recoil. A town to fight in, a yard to practise in, and a clock for those who want one.
const Light := preload("res://light.gd")
const Signs := preload("res://signs.gd")
const Yard := preload("yard.gd")
const Town := preload("town.gd")
const War := preload("war.gd")
const Man := preload("soldier.gd")
const Effects := preload("effects.gd")
const Hud := preload("hud.gd")
const Menu := preload("menu.gd")
const Pads := preload("pads.gd")
const Sounds := preload("sounds.gd")
const Arsenal := preload("arsenal.gd")
const Cups := preload("cups.gd")
const Roles := preload("roles.gd")
const Raid := preload("raid.gd")
const Mission := preload("mission.gd")
const Pier := preload("pier.gd")
const Night := preload("night.gd")
const SAVE := "user://recoil.cfg"
const MISS := 2.0
const WRONG := 5.0
const RANKS := [[25.0, "GHOST"], [31.0, "ELITE"], [38.0, "SHARP"], [48.0, "STEADY"], [9999.0, "ROOKIE"]]
var launcher := {}           # filled by CR8V Station: {home = Callable, ...}
var set_ := {fov = 80, stick = 6, mouse = 6, ads = 85, scope = 85, invert = false, assist = true, bob = 10, auto_run = true, stand_up = true, hold_low = false, toggle_aim = false, rumble = true, sound = 90, music = 50, low = false, cross = 0, words = true, one = "rifle", two = "pistol", own_one = "smg", own_two = "shotgun", role = "assault", best = 0.0, plates = 0.0, seen = false, teams = true, many = 4, level = 1, goal = 1, minutes = 6, tale = 0, tale_done = false, tale_best = 0.0, night_best = 0, night_kills = 0, night_sailed = false}
const GOALS := {true: [20, 35, 60], false: [10, 20, 30]}
var mode := "menu"
var yard: Node3D                 # where you are: the town, or the yard with the range
var lane := Town.new()
var plot: Node3D                 # built when somebody asks for it
var freight: Node3D              # Halcyon Yard, for the story, built the same way
var tale := Mission.new(); var wait_ := 0; var from_ := 0
var pier: Node3D                 # Halcyon Pier, for the night, built when somebody goes there
var night: Node3D; var bound_ := "tale"      # what the wait is for
func nightly() -> bool: return night != null and night.on
var war := War.new()
var fight := false
var man := Man.new()
var fx := Effects.new()
var sounds := Sounds.new()
var pads := Pads.new()
var cups := Cups.new()
var hud := Hud.new()
var menu := Menu.new()
var eye := Camera3D.new()        # the one behind the menus
var clock := 0.0
var wipe := 1.0
var nav := {}
var run := {state = "off", time = 0.0, up = 0, wrong = 0, heads = 0, hits = 0, shots = 0, down = 0}
var rack := {on = false, time = 0.0}
var near := ""                   # the weapon on the wall in front of you
var smooth_before := 0
var scale_before := 1.0
var foes := 0
# A controller that somebody plays with is gone: flat battery, out of reach. The game waits.
func unplugged(device: int, here: bool) -> void:
	if not here and Pads.met.erase(device) and mode == "game": pause()
var presents: Variant = null         # "CR8V GAMES presents", over the menu
func _ready() -> void:
	Input.joy_connection_changed.connect(unplugged)
	smooth_before = get_viewport().msaa_3d; scale_before = get_viewport().scaling_3d_scale; keep_load(); add_child(sounds); add_child(lane); lane.build(); yard = lane; man.yard = yard; man.fx = fx; man.sounds = sounds; add_child(man); man.role = set_.role; man.slots = [set_.one, set_.two]; man.build(); add_child(fx); fx.build(yard, man.cam, man.view, sounds); man.did.connect(note)
	add_child(eye); eye.near = 0.05; eye.far = 1500.0; eye.fov = 46.0; var layer := CanvasLayer.new(); add_child(layer); hud.ring = self; layer.add_child(hud); menu.ring = self; add_child(war); war.build(self, lane); add_child(tale); apply(); cups.wake(self); to_menu()
	if DisplayServer.get_name() != "headless": presents = load("res://presents.gd").play(self, sounds)
func _exit_tree() -> void: let_go(); get_viewport().msaa_3d = smooth_before; get_viewport().scaling_3d_scale = scale_before; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
func _notification(what: int) -> void: if what == NOTIFICATION_APPLICATION_FOCUS_OUT and mode == "game" and DisplayServer.get_name() != "headless": pause()
func let_go() -> void: for y: Node3D in [lane, plot, freight, pier]: if y and not y.is_inside_tree(): y.free()
func place(where: String) -> void:       # one of the two at a time; the other one waits outside
	if where != "freight" and tale.on: tale.stop()
	if where != "pier" and nightly(): night.stop()
	if where == "pier" and pier == null: pier = Pier.new(); add_child(pier); pier.build()
	if where == "freight" and freight == null: freight = Raid.new(); add_child(freight); freight.build()
	var to: Node3D = lane if where == "town" else freight if where == "freight" else pier if where == "pier" else plot
	if to == null: plot = Yard.new(); add_child(plot); plot.build(); to = plot; foes = plot.cast.filter(func (t: Node3D) -> bool: return t.kind == "foe").size()
	if where != "town" and war.on: war.close()
	fight = where == "town"; if where != "range": war.town = to
	if to == yard: return
	remove_child(yard); if not to.is_inside_tree(): add_child(to)
	yard = to; man.yard = to; fx.yard = to; fx.wipe(); near = ""; apply()
func keep_load() -> void:
	var f := ConfigFile.new(); if f.load(SAVE) != OK: return
	for k: String in set_: var v: Variant = f.get_value("set", k, set_[k]); if typeof(v) == typeof(set_[k]): set_[k] = v
	if not f.has_section_key("set", "scope"): set_.scope = set_.ads         # as it was before the scope had its own
	for q: Array in [["stick", 1, 20], ["mouse", 1, 20], ["ads", 30, 150], ["scope", 20, 200], ["fov", 64, 110], ["bob", 0, 10], ["sound", 0, 100], ["music", 0, 100], ["cross", 0, 3], ["many", 2, 6], ["level", 0, 3], ["goal", 0, 2], ["minutes", 3, 15], ["tale", 0, 6], ["night_best", 0, 9999], ["night_kills", 0, 999999]]: set_[q[0]] = clampi(set_[q[0]], q[1], q[2])
	if not set_.one in Arsenal.ORDER: set_.one = "rifle"
	if not set_.two in Arsenal.ORDER or set_.two == set_.one: set_.two = "pistol" if set_.one != "pistol" else "rifle"
	if not f.has_section_key("set", "role"): set_.role = "own"; set_.own_one = set_.one; set_.own_two = set_.two      # as they were before there were classes
	if not Roles.ALL.has(set_.role): set_.role = "assault"
	if not set_.own_one in Arsenal.ORDER: set_.own_one = "rifle"
	if not set_.own_two in Arsenal.ORDER or set_.own_two == set_.own_one: set_.own_two = "pistol" if set_.own_one != "pistol" else "rifle"
	if set_.role != "own": set_.one = Roles.ALL[set_.role].one; set_.two = Roles.ALL[set_.role].two
	for k: String in ["best", "plates", "tale_best"]: if is_nan(set_[k]) or set_[k] < 0.0: set_[k] = 0.0
func keep_save() -> void:
	if not nightly(): set_.one = man.slots[0]; set_.two = man.slots[1]
	var f := ConfigFile.new()
	for k: String in set_: f.set_value("set", k, set_[k])
	f.save(SAVE)
func apply() -> void:
	for k: String in man.set_: man.set_[k] = set_[k]
	sounds.volume(set_.sound / 100.0, set_.music / 100.0); var v := get_viewport(); Light.picture(v, set_.low, scale_before); fx.low = set_.low; if yard: yard.sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if set_.low else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; yard.sun.directional_shadow_max_distance = 22.0 if set_.low else 46.0
func leave() -> void:
	keep_save(); Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if launcher.has("home"): launcher.home.call()
	else: get_tree().quit()
func clear_best() -> void: set_.best = 0.0; set_.plates = 0.0; keep_save()
static func clocked(t: float) -> String: return "%d:%05.2f" % [int(t / 60.0), fmod(t, 60.0)] if t >= 60.0 else "%.2f" % t
func best_text() -> String: return "Best %s, %s" % [clocked(set_.best), rank(set_.best)] if set_.best > 0.0 else "No time yet"
static func rank(t: float) -> String:
	for q: Array in RANKS: if t < q[0]: return q[1]
	return "ROOKIE"
func tally() -> String: return "%d of %d shots hit  ·  %d%%  ·  %d down  ·  %d to the head" % [man.hits, man.shots, roundi(100.0 * man.hits / maxf(1.0, man.shots)), man.downs, man.heads] if man.shots > 0 else "Nothing fired yet"

# ---- where you are
func to_menu() -> void: mode = "menu"; stop_run(); place("town"); scene(); eye.make_current(); man.view.visible = false; menu.open("main"); hud.slide = 0.0; wipe = 1.0; loose()
func into() -> void:
	mode = "game"
	if tale.on and tale.film: eye.make_current(); man.view.visible = false
	elif not (fight or tale.on or nightly()) or war.me.live: man.cam.make_current(); man.view.visible = true
	else: eye.make_current(); man.view.visible = false
	hud.fresh(); pads.forget(); man.punch = Vector2.ZERO; man.bank = Vector2.ZERO; keep_save()
	if DisplayServer.get_name() != "headless": Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if not set_.seen: set_.seen = true; hud.legend = 14.0
func loose() -> void: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
func sides() -> String: return "%d against %d" % [set_.many, set_.many] if set_.teams else "%d, everybody alone" % (set_.many * 2)
func scene() -> void: man.position = Vector3(0, -50, 0); war.open({teams = true, bots = 2 if set_.low else 3, level = 2, limit = 9999, minutes = 99.0}, true)      # others at it, behind the menu
func to_fight() -> void:
	stop_run(); place("town"); fx.wipe(); man.shots = 0; man.hits = 0; man.heads = 0; man.downs = 0; war.open({teams = set_.teams, bots = set_.many - 1 if set_.teams else set_.many * 2 - 1, level = set_.level, limit = GOALS[set_.teams][set_.goal], minutes = float(set_.minutes)}); wipe = 1.0; into(); hud.shout("%d AGAINST %d" % [set_.many, set_.many] if set_.teams else "EVERYBODY FOR THEMSELVES", "You are with the blue ones" if set_.teams else "Nobody here is your friend")
func to_tale(b := 0) -> void: mode = "wait"; bound_ = "tale"; wait_ = 0; from_ = b; wipe = 0.0; menu.after = -1      # first a word on the screen, then the work behind it
func _tale() -> void:
	stop_run(); place("freight"); fx.wipe(); if tale.place == null: tale.build(self)
	man.role = set_.role; tale.begin(from_); wipe = 0.0; into(); hud.legend = 0.0
func to_night() -> void: mode = "wait"; bound_ = "night"; wait_ = 0; wipe = 0.0; menu.after = -1
func _night() -> void:
	stop_run(); place("pier"); fx.wipe()
	if night == null: night = Night.new(); add_child(night); night.build(self, pier)
	night.begin(); wipe = 1.0; into(); hud.legend = 0.0; hud.shout("LAST FERRY", "Halcyon Pier, the last night of the season")
func night_over() -> void: keep_save(); cups.keep(); mode = "over"; menu.open("over"); hud.slide = 0.0; loose()
func nights(dt: float, wish: Dictionary) -> void:
	man.o = wish; near = ""; night.step(dt, wish); if mode != "game": return
	war.me.gun = man.id()
	if war.me.live: man.step(dt, wish)
	else: war.watch(eye, dt)
	war.step(dt); pier.step(dt); fx.step(dt)
func tale_over() -> void: mode = "over"; menu.open("over"); hud.slide = 0.0; loose()
func alive(yes: bool) -> void:
	man.view.visible = yes; near = ""
	if yes: man.cam.make_current(); pads.forget()
	else: eye.global_transform = man.cam.global_transform; eye.fov = man.cam.fov; eye.make_current(); buzz(0.8, 1.0, 0.35)
func fresh_range() -> void:
	for t: Node3D in yard.range_: t.raise(); t.score.clear()
	fx.wipe(); man.shots = 0; man.hits = 0; man.heads = 0; man.downs = 0; rack = {on = false, time = 0.0}
func to_line() -> void: place("range"); stop_run(); fresh_range(); man.put(yard.SPOTS.line[0], yard.SPOTS.line[1]); man.arm(man.slots[0], man.slots[1]); wipe = 1.0; into(); hud.shout("THE RANGE", "Weapons are on the wall behind you, the course is to your right")
func to_gate() -> void: place("range"); stop_run(); fresh_range(); man.put(yard.SPOTS.gate[0], yard.SPOTS.gate[1]); man.arm(man.slots[0], man.slots[1]); wipe = 1.0; into(); hud.shout("THE COURSE", "The clock starts when you walk through the gate")
func pause() -> void: mode = "pause"; menu.open("pause"); hud.slide = 0.0; sounds.pick(); loose()
func resume() -> void: into(); sounds.pick(true)
func take_role(id_: String) -> void:       # a class: two weapons and one thing it is better at
	var q: Dictionary = Roles.ALL[id_]; set_.role = id_; man.role = id_; if id_ == "own": man.arm(set_.own_one, set_.own_two)
	else: man.arm(q.one, q.two)
	if (fight or tale.on) and war.me.live: war.me.full = man.better("hp", 100.0); war.me.hp = minf(war.me.hp, war.me.full)
	keep_save()
func choose(g: String) -> void:
	if set_.role != "own": take_role("own")
	man.give(g); set_.own_one = man.slots[0]; set_.own_two = man.slots[1]; keep_save()
	if mode == "menu" and menu.after >= 0: to_tale(menu.after); return
	if mode == "menu": menu.back(); return
	if mode == "over": if fight: menu.back()
	if mode == "over": if not fight: to_gate()
	if mode == "over" or mode == "game": return
	into()

# ---- the course
func stop_run() -> void: run = {state = "off", time = 0.0, up = 0, wrong = 0, heads = 0, hits = 0, shots = 0, down = 0}; if plot: for t: Node3D in plot.cast: t.hide_()
func raise_group(n: int) -> void:
	var some := false
	for t: Node3D in yard.cast: if t.group == n and not t.live and not t.get_meta("done", false): t.raise(); t.set_meta("done", true); some = true
	if some: sounds.play("motor", -9.0, 1.0)
func start_run() -> void: stop_run(); for t: Node3D in yard.cast: t.set_meta("done", false)
func begin_run() -> void: start_run(); run.state = "on"; man.shots = 0; man.hits = 0; man.heads = 0; man.downs = 0; man.fill(); raise_group(0); sounds.play("go", -3.0, 1.0, 0.0); hud.shout("GO", "")
func end_run() -> void:
	run.state = "done"; var left: int = foes - run.down; run.raw = run.time; run.left = left; run.total = run.time + left * MISS + run.wrong * WRONG; run.shots = man.shots; run.hits = man.hits; run.heads = man.heads; run.rank = rank(run.total); run.new = set_.best <= 0.0 or run.total < set_.best; run.old = set_.best
	if run.new: set_.best = run.total
	run.wait = 0.9; sounds.play("done", -2.0, 1.0, 0.0); keep_save()
	cups.win("course")
	if left == 0 and run.wrong == 0: cups.win("clean")
	if run.shots >= 15 and run.hits >= run.shots * 0.9: cups.win("no_waste")
	if run.heads >= 10: cups.win("heads")
	if run.total < 31.0: cups.win("elite")
	if run.total < 25.0: cups.win("ghost")
	cups.keep()
func course(dt: float) -> void:
	var g: Vector3 = man.position - Yard.GATE; var u := g.x; var v := -g.z
	match run.state:
		"off": if v > 0.15 and v < 3.0 and u > 0.0 and u < 6.0: begin_run()
		"on":
			run.time += dt
			for t: Array in Yard.TRIPS: if u > t[0] and u < t[2] and v > t[1] and v < t[3]: raise_group(t[4])
			if v < -0.6: stop_run(); hud.shout("CALLED OFF", "Go through the gate to start again")
			elif u > Yard.END[0] and v > Yard.END[1]: end_run()
		"done": run.wait -= dt; if run.wait <= 0.0: run.state = "shown"; mode = "over"; menu.open("over"); hud.slide = 0.0; loose()

func note(what: String, more: Variant) -> void:
	match what:
		"shot": var k: float = {rifle = 0.45, smg = 0.35, pistol = 0.45, shotgun = 1.0, sniper = 1.0}[more]; buzz(k * 0.7, k, 0.07 + 0.09 * k); hud.fired(); if fight or tale.on or nightly(): war.me.last_shot = war.clock; war.me.safe = 0.0; war.noise(war.me, man.position, 34.0)
		"land": if more > 0.8: buzz(0.2, 0.5, 0.12)
		"use": if near != "": man.give(near); sounds.pick(true); keep_save(); hud.tell(Arsenal.ALL[near].name, hud.HOT)
		"hit":
			struck(more); if nightly(): night.shot_at(more)
func struck(e: Dictionary) -> void:
	var k: String = e.kind; if not k in ["paper", "friend"] and (e.live or k == "gong"): hud.mark(e.killed, e.head)
	if k == "friend":
		if e.live and run.state == "on": run.wrong += 1; hud.tell("CIVILIAN  +%d s" % int(WRONG), hud.BAD, 40)
		if e.live: sounds.play("bad", -5.0, 1.0, 0.0); e.target.up = false; e.target.live = false; e.target.v = -5.0; e.target.wait = 0.0
		return
	if e.live or k == "gong": sounds.play("head" if e.head else "hit", -9.0 if not e.head else -8.0)
	if e.killed:
		if k in ["foe", "plate", "soldier"]:
			if cups.add("downs") >= 250: cups.win("regular")
			if e.get("bash", false): cups.win("up_close")
			elif cups.one_of("guns", man.id()) >= 5: cups.win("whole_wall")
			cups.keep()
		if k == "soldier" and not nightly() and cups.add("people") >= 100: cups.win("hundred")
		sounds.play("down", -7.0); buzz(0.0, 0.35, 0.08); if k == "foe" and run.state == "on": run.down += 1
		if k == "foe" and set_.words: hud.tell("%s   %d m" % ["HEADSHOT" if e.head else "UP CLOSE" if e.get("bash", false) else "DOWN", roundi(e.far)], hud.HOT if e.head else hud.PAPER, 34 if e.head else 28)
		if k == "plate":
			if not rack.on: rack = {on = true, time = 0.0}
			if e.target.mates.all(func (m: Node3D) -> bool: return not m.up):
				rack.on = false; cups.win("rack"); if rack.time < 6.0: cups.win("fast_rack")
				if set_.plates <= 0.0 or rack.time < set_.plates: set_.plates = rack.time; keep_save()
			if not rack.on: hud.shout("PLATES %.2f" % rack.time, "New best" if rack.time <= set_.plates else "Best %.2f" % set_.plates); sounds.play("done", -6.0, 1.0, 0.0)
	elif k == "paper":
		if e.points == 10: cups.win("bullseye")
		var all := 0
		for s: int in e.get("sheet", []): all += s
		hud.tell("%s   %d of 10, %d points" % ["10" if e.points == 10 else str(e.points), e.sheet.size(), all], hud.HOT if e.points >= 9 else hud.PAPER, 30)
	elif k == "gong":
		if e.far >= 100.0: cups.win("long_steel")
		if set_.words: hud.tell("STEEL   %d m" % roundi(e.far), hud.PAPER, 28)
func buzz(a: float, b: float, t: float) -> void: if set_.rumble: pads.rumble(a, b, t)

# ---- one picture
func _process(dt: float) -> void:
	dt = minf(dt, 0.05); clock += dt; steer_menu(); wipe = maxf(0.0, wipe - dt * 2.4); ease_off(dt); sounds.mood(mode == "menu"); sounds.held = mode == "pause"; sounds.step(dt)
	if mode == "wait":
		wait_ += 1
		if wait_ == 4: call("_" + bound_); return
	if mode == "game": play(dt, pads.read(dt))
	elif mode == "menu" or mode == "over" and fight: yard.step(dt); war.step(dt if mode == "menu" else dt * 0.0); fx.step(dt)
	if mode == "menu":
		if menu.name() == "guns": eye.fov = 60; pass
		eye.fov = 52; var v: Array = VIEWS[int(clock / 11.0) % VIEWS.size()]; var u := fmod(clock, 11.0) / 11.0; eye.look_at_from_position((v[0] as Vector3).lerp(v[1], u), (v[2] as Vector3).lerp(v[3], u)); if u < 0.03 and clock > 1.0: wipe = maxf(wipe, 0.5 - u * 12.0)
	hud.tick(dt)
const VIEWS := [[Vector3(-13, 2.6, 7.5), Vector3(-7, 2.4, 7.0), Vector3(6, 1.4, -2), Vector3(12, 1.4, -3)], [Vector3(7, 4.6, 12), Vector3(1, 4.2, 12.5), Vector3(-4, 0.6, -4), Vector3(-9, 0.6, -3)], [Vector3(24, 1.7, -3.4), Vector3(18, 1.9, -4.2), Vector3(0, 1.3, 2), Vector3(-6, 1.3, 3)], [Vector3(-26, 5.5, -9), Vector3(-22, 5.0, -4), Vector3(0, 0.5, 0), Vector3(2, 0.5, 2)]]
func battle(dt: float, wish: Dictionary) -> void:
	near = ""; if war.over > 0.0: dt *= 0.35
	if war.count_in > 0.0: for k: String in wish: if k not in ["look", "mouse", "pad", "table", "slot", "swapped", "show"]: wish[k] = Pads.blank()[k]
	if war.me.live:
		if war.over <= 0.0:
			lying()
		man.alone = near != ""; war.me.gun = man.id(); man.step(dt, wish)
	else: war.watch(eye, dt); if wish.fired or wish.jumped or wish.reloaded: war.hurry()
	war.step(dt); fx.step(dt); if war.over > 0.95 and mode == "game": mode = "over"; menu.open("over"); hud.slide = 0.0; keep_save(); loose()
func story(dt: float, wish: Dictionary) -> void:
	dt *= tale.slow; man.o = wish; near = ""; tale.step(dt, wish); if mode != "game": return
	if war.me.live and tale.ask == "" and not tale.film and not tale.locked: lying()
	man.alone = near != "" or tale.ask != ""; war.me.gun = man.id()
	if tale.film: pass
	elif war.me.live: man.step(dt, wish)
	else: war.watch(eye, dt)
	war.step(dt); freight.step(dt); fx.step(dt)
func lying() -> void:                    # a weapon on the ground, in front of the feet
	var f := -man.cam.global_basis.z
	for b: Node3D in war.bots:
		if b.live or not b.visible or b.fig.gun in man.slots or not b.held.is_empty(): continue
		var to: Vector3 = b.fig.arm.global_position - man.cam.global_position; if to.length() < 2.5 and f.angle_to(to) < 0.42: near = b.fig.gun
func play(dt: float, wish: Dictionary) -> void:
	hud.table = wish.table and fight; if fight: battle(dt, wish); return
	if tale.on: story(dt, wish); return
	if nightly(): nights(dt, wish); return
	near = ""; var f := -man.cam.global_basis.z
	for g: String in yard.shelf: var to: Vector3 = yard.shelf[g] - man.cam.global_position; if to.length() < 2.6 and f.angle_to(to) < 0.30 and not g in man.slots: near = g
	man.alone = near != ""; yard.step(dt); man.step(dt, wish); fx.step(dt); course(dt)
	if rack.on: rack.time += dt; if rack.time > 30.0: rack.on = false

# ---- Pressing things outside play
func _input(e: InputEvent) -> void:
	Pads.meet(e)
	Signs.meet(e)
	if e is InputEventMouseMotion and mode == "game": if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: pads.mouse += e.relative
	if e is InputEventJoypadMotion or (e.is_pressed() and e.is_echo()): return
	var key: int = e.physical_keycode if e is InputEventKey and e.pressed else -1; var btn: int = e.button_index if e is InputEventJoypadButton and e.pressed else -1
	if mode == "game":
		if key == KEY_ESCAPE or btn == JOY_BUTTON_START: pause()
		elif e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]: man.swap(1 - man.hand)
		return
	if e is InputEventMouse: mouse(e); return
	if key in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE] or btn == JOY_BUTTON_A: menu.press()
	elif key in [KEY_ESCAPE, KEY_BACKSPACE] or btn == JOY_BUTTON_B or (btn == JOY_BUTTON_START and mode == "pause"): menu.back()
func mouse(e: InputEvent) -> void:
	var p: Vector2 = hud.get_local_mouse_position() / hud.k
	if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]: menu.move(Vector2i(0, -1 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1)); return
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT: menu.back(); return
	for n in range(hud.hits.size() - 1, -1, -1):
		var h: Array = hud.hits[n]; if not h[0].has_point(p): continue
		if menu.at != h[1]: menu.at = h[1]; sounds.pick()
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			if h.size() > 2: menu.touch(h[1], clampf((p.x - h[0].position.x) / h[0].size.x, 0.0, 0.999))
			elif menu.rows[menu.at].get("turns", false): pass
			else: menu.press()
		return
func steer_menu() -> void:
	if mode == "game": nav = {}; return
	var d := Vector2i.ZERO
	for j: int in Pads.all():
		var s := Vector2(Input.get_joy_axis(j, JOY_AXIS_LEFT_X), Input.get_joy_axis(j, JOY_AXIS_LEFT_Y))
		if absf(s.y) > 0.6 and absf(s.y) > absf(s.x): d.y = int(signf(s.y))
		elif absf(s.x) > 0.6: d.x = int(signf(s.x))
		for q: Array in [[JOY_BUTTON_DPAD_UP, Vector2i(0, -1)], [JOY_BUTTON_DPAD_DOWN, Vector2i(0, 1)], [JOY_BUTTON_DPAD_LEFT, Vector2i(-1, 0)], [JOY_BUTTON_DPAD_RIGHT, Vector2i(1, 0)]]: if Input.is_joy_button_pressed(j, q[0]): d = q[1]
	for q: Array in [[KEY_UP, Vector2i(0, -1)], [KEY_W, Vector2i(0, -1)], [KEY_DOWN, Vector2i(0, 1)], [KEY_S, Vector2i(0, 1)], [KEY_LEFT, Vector2i(-1, 0)], [KEY_A, Vector2i(-1, 0)], [KEY_RIGHT, Vector2i(1, 0)], [KEY_D, Vector2i(1, 0)]]: if Input.is_physical_key_pressed(q[0]): d = q[1]
	if d == Vector2i.ZERO: nav = {}; return
	var now := Time.get_ticks_msec()
	if nav.get("d") != d: nav = {d = d, next = now + 330}
	elif now < nav.next: return
	else: nav.next = now + 85
	menu.move(d)
# A computer that cannot keep up gets a softer picture, not a slower game.
var laggy := 0.0
func ease_off(dt: float) -> void:
	if DisplayServer.get_name() == "headless" or dt > 0.049: return
	laggy = clampf(laggy + (dt if dt > 0.0215 else -dt * 0.6), 0.0, 4.0)
	if laggy < 3.0: return
	laggy = 0.0; var v := get_viewport()
	if v.msaa_3d == Viewport.MSAA_4X: v.msaa_3d = Viewport.MSAA_2X
	elif v.scaling_3d_scale > 0.8: v.scaling_3d_scale = 0.75
	elif v.msaa_3d != Viewport.MSAA_DISABLED: v.msaa_3d = Viewport.MSAA_DISABLED
	elif v.scaling_3d_scale > 0.6: v.scaling_3d_scale = 0.6
