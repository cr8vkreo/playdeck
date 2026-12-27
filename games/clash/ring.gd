extends Node3D
# Clash. Puts the pieces together sixty times a second: hands to rules
# (world.gd, fighter.gd), rules to pictures (body.gd, fx.gd, place.gd, hud.gd).
const Light := preload("res://light.gd")
const Signs := preload("res://signs.gd")
const World = preload("world.gd")
const Brain = preload("brain.gd")
const F = preload("fighter.gd")
const Body = preload("body.gd")
const Place = preload("place.gd")
const Fx = preload("fx.gd")
const Hud = preload("hud.gd")
const Menu = preload("menu.gd")
const Select = preload("select.gd")
const Pads = preload("pads.gd")
const Sounds = preload("sounds.gd")
const Portraits = preload("portraits.gd")
const Cups = preload("cups.gd")
const INTRO := 230           # frames before the first blow: faces, then a count
const FACES := 112           # of which the last ones are the count
const SAVE := "user://clash.cfg"
var launcher := {}           # filled by CR8V Station: {home = Callable, ...}
var set_ := {seats = [{who = "kite", type = 0}, {who = "brick", type = 1}, {who = "sable", type = 2}, {who = "juno", type = 2}], stage = "terrace", stocks = 4, minutes = 8, level = 4,
	dummy = 0, percent = -1, di = 0, techs = 0, boxes = false, tap = true, early = 8, callouts = true, shake = true, rumble = true, sound = 80, music = 40, low = false}
var mode := "menu"           # title, menu, select, fight, pause, over
var world
var bodies: Array = []
var bubbles: Array = []
var brains: Array = []
var place
var fx
var sounds := Sounds.new()
var pads := Pads.new()
var cups := Cups.new()
var menu := Menu.new()
var hud := Hud.new()
var choice := Select.new()
var cam := Camera3D.new()
var faces := Portraits.new()
var coats: Array = []
var look := Vector3(0, 20, 210)
var shake := 0.0
var count := 0
var over_for := 0
var slow := 0
var acc := 0.0
var frozen := false
var callouts := true
var tally: Array = []
var combos := {}
var study := {damage = 0.0, kb = 0.0, angle = 0, stun = 0, combo = 0, total = 0.0, edge = null}
var watch := {}              # who is free first after a hit
var last_pads: Array = []
var nav := {}                # held directions in the menus
var luck := RandomNumberGenerator.new()
var dummy_plan := 0
var smooth_before := Viewport.MSAA_DISABLED
var scale_before := 1.0

# A controller that somebody plays with is gone: flat battery, out of reach. The game waits.
func unplugged(device: int, here: bool) -> void:
	if not here and Pads.met.erase(device) and mode == "fight": pause()
func _notification(what: int) -> void: if what == NOTIFICATION_APPLICATION_FOCUS_OUT and mode == "fight" and DisplayServer.get_name() != "headless": pause()
var presents: Variant = null         # "CR8V GAMES presents", over the menu
func _ready():
	Input.joy_connection_changed.connect(unplugged)
	luck.randomize()
	smooth_before = get_viewport().msaa_3d
	scale_before = get_viewport().scaling_3d_scale
	keep_load()
	add_child(sounds)
	add_child(faces)
	cam.fov = 30
	cam.near = 5.0
	cam.far = 3000.0
	add_child(cam)
	cam.make_current()
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("141a4a")
	add_child(env)
	var layer := CanvasLayer.new()
	add_child(layer)
	hud.ring = self
	layer.add_child(hud)
	choice.ring = self
	layer.add_child(choice)
	menu.ring = self
	apply()
	cups.wake(self)
	to_title()
	if DisplayServer.get_name() != "headless": presents = load("res://presents.gd").play(self, sounds)

func _exit_tree():
	get_viewport().disable_3d = false
	get_viewport().msaa_3d = smooth_before
	get_viewport().scaling_3d_scale = scale_before

func keep_load():
	var c := ConfigFile.new()
	if c.load(SAVE) != OK: return
	for k in set_:
		var v = c.get_value("set", k, set_[k])
		if typeof(v) == typeof(set_[k]): set_[k] = v
	# A file somebody edited must not stop the game.
	if set_.seats.size() != 4 or set_.seats.any(func (q): return not q is Dictionary or not q.get("who") in Body.COATS or not q.get("type") in [0, 1, 2] or not q.get("coat", 0) is int or not q.get("level", 1) is int): set_.seats = [{who = "kite", type = 0}, {who = "brick", type = 1}, {who = "sable", type = 2}, {who = "juno", type = 2}]
	for q in set_.seats: q.level = clampi(q.get("level", set_.level), 1, 9)
	if not World.STAGES.has(set_.stage): set_.stage = "terrace"
	for r in [["stocks", 1, 10], ["minutes", 0, 10], ["level", 1, 9], ["dummy", 0, 5], ["di", 0, 3], ["techs", 0, 3], ["early", 0, 12], ["sound", 0, 100], ["music", 0, 100]]: set_[r[0]] = clampi(set_[r[0]], r[1], r[2])

func keep_save():
	var c := ConfigFile.new()
	for k in set_: c.set_value("set", k, set_[k])
	c.save(SAVE)

func apply():
	sounds.volume(set_.sound / 100.0, set_.music / 100.0)
	callouts = set_.callouts
	Light.picture(get_viewport(), set_.low, scale_before)
	if fx: fx.low = set_.low
	if world and mode != "menu":
		for f in world.fighters:
			f.buffer = set_.early
			f.tap_jump = set_.tap

func changed(key: String):
	apply()
	keep_save()

func leave():
	keep_save()
	if launcher.has("home"): launcher.home.call()
	else: get_tree().quit()

# ---- Starting --------------------------------------------------------------
func build(who: Array, stage: String, training: bool, stocks: int, minutes: int):
	var same: bool = place != null and place.id == stage
	for b in bodies + bubbles: b.queue_free()
	bodies = []
	bubbles = []
	brains = []
	coats = []
	world = World.new()
	world.setup(stage, who.map(func (q): return q.who), stocks, minutes)
	world.training = training
	if fx: fx.queue_free()
	fx = Fx.new()
	fx.low = set_.low
	add_child(fx)
	if same: place.world = world
	else:
		if place: place.queue_free()
		place = Place.new()
		add_child(place)
		place.setup(world)
	coats = coats_of(who, func (_i): return 0)
	for i in who.size():
		var b := Body.new()
		add_child(b)
		b.setup(world.fighters[i], coats[i])
		place.light(b)
		bodies.append(b)
		var ball := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radial_segments = 24
		mesh.rings = 12
		ball.mesh = mesh
		var mat := ShaderMaterial.new()
		mat.shader = preload("bubble.gdshader")
		var c: Color = Hud.SEATS[i]
		mat.set_shader_parameter("colour", Vector3(c.r, c.g, c.b))
		ball.material_override = mat
		ball.visible = false
		add_child(ball)
		bubbles.append(ball)
		var q := Brain.new()
		q.setup(int(who[i].get("level", set_.level)), luck.randi())
		brains.append(q)
		world.fighters[i].buffer = set_.early
		world.fighters[i].tap_jump = set_.tap

func seats() -> Array:
	var out: Array = []
	for i in 4:
		if set_.seats[i].type != 2: out.append({who = set_.seats[i].who, type = set_.seats[i].type, seat = i, coat = set_.seats[i].get("coat", 0), level = set_.seats[i].get("level", set_.level)})
	return out

# Which colours everybody wears. Two of the same never look the same.
func coats_of(who: Array, kind: Callable) -> Array:
	var out: Array = []
	for i in who.size():
		var c := posmod(int(who[i].get("coat", 0)), 4)
		for _k in 4:
			var taken := false
			for j in i:
				if who[j].who == who[i].who and kind.call(j) != 2 and out[j] == c: taken = true
			if not taken: break
			c = (c + 1) % 4
		out.append(c)
	return out

# Somebody to ask while no fight is on.
func show_room():
	var who := seats()
	while who.size() < 2: who.append({who = "brick", type = 1, seat = 1})
	build(who, set_.stage, false, 99, 0)

func begin(training: bool):
	var who := seats()
	if training: who = [0, 1].map(func (i): return {who = set_.seats[i].who, type = i, seat = i, coat = set_.seats[i].get("coat", 0), level = set_.level})
	if who.size() < 2:
		sounds.play("tap")
		return
	build(who, set_.stage, training, set_.stocks, set_.minutes)
	playing = who
	pads.people = who.filter(func (q): return q.type == 0).size() if not training else 2 if set_.dummy == 5 else 1
	mode = "fight"
	count = 0 if training else INTRO
	over_for = 0
	slow = 0
	frozen = false
	tally = who.map(func (_q): return {kos = 0, falls = 0, own = 0, given = 0.0, taken = 0.0, tech = 0, best = 0})
	combos = {}
	watch = {}
	study = {damage = 0.0, kb = 0.0, angle = 0, stun = 0, combo = 0, total = 0.0, edge = null}
	hud.words.clear()
	hud.banner = ""
	apply()
	if training: hud.shout("TRAINING")

var playing: Array = []

# Four of them in a row, before anything is pressed. Each time another four.
const CASTS := [["mako", "kite", "pip", "wren"], ["brick", "pepper", "juno", "sable"]]
var cast_ := -1
func to_title():
	cast_ = (cast_ + 1) % CASTS.size()
	mode = "title"
	hud.t = 0.0
	hud.banner = ""
	build(CASTS[cast_].map(func (id): return {who = id, type = 1, seat = 0}), "apex", false, 99, 0)
	for i in 4:
		var f = world.fighters[i]
		f.pos = Vector2([-31.0, -11.0, 11.0, 29.0][i], 0)
		f.was = f.pos
		f.face = 1 if i < 2 else -1
		bodies[i].turned = f.face
	look = Vector3(0, 16, 150)

func to_menu(page: String):
	mode = "menu"
	hud.banner = ""
	show_room()
	menu.open("main")
	if page != "main": menu.go(page)

# The wall of portraits. placed: everybody keeps the fighter they had.
func to_select(training: bool, placed := false):
	mode = "select"
	hud.banner = ""
	if not world: show_room()
	choice.has_met = placed
	choice.open(training, placed)

func pause():
	if mode != "fight" or count > 0: return
	mode = "pause"
	menu.open("lab" if world.training else "pause")
	sounds.pick()

func resume():
	mode = "fight"
	pads.people = 2 if world.training and set_.dummy == 5 else pads.people if not world.training else 1
	apply()
	if world.training:
		for b in brains: b.level = set_.level

func tag(seat: int) -> String:
	if mode == "menu" or seat >= playing.size(): return ""
	if world.training: return "YOU" if seat == 0 else "P2" if set_.dummy == 5 else "DUMMY"
	return "P%d" % (seat + 1) if playing[seat].type == 0 else "CPU %d" % int(playing[seat].get("level", set_.level))

# ---- Input -----------------------------------------------------------------
func _input(e):
	Pads.meet(e)
	Signs.meet(e)
	if mode == "select": return choice.handle(e)
	if not e.is_pressed() or e.is_echo(): 
		if not e is InputEventMouseMotion: return
	if e is InputEventMouseMotion or e is InputEventMouseButton or e is InputEventScreenTouch:
		mouse(e)
		return
	var key: int = e.keycode if e is InputEventKey else -1
	var button: int = e.button_index if e is InputEventJoypadButton else -1
	if e is InputEventJoypadMotion: return
	if mode == "fight":
		if count > FACES and (key in [KEY_ENTER, KEY_SPACE, KEY_J] or button in [JOY_BUTTON_A, JOY_BUTTON_START]): count = FACES; return
		if key == KEY_ESCAPE or button == JOY_BUTTON_START: pause()
		elif world.training:
			if key == KEY_F or button == JOY_BUTTON_DPAD_LEFT: frozen = not frozen
			elif frozen and (key == KEY_G or button == JOY_BUTTON_DPAD_RIGHT): tick_fight()
			elif key == KEY_R or button == JOY_BUTTON_DPAD_RIGHT: begin(true)
		return
	var yes: bool = key in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_J] or button == JOY_BUTTON_A
	var no: bool = key in [KEY_ESCAPE, KEY_BACKSPACE, KEY_K] or button == JOY_BUTTON_B
	if mode == "title":
		if yes or no or button == JOY_BUTTON_START: sounds.pick(true); to_menu("main")
		return
	if mode == "over":
		if over_for > 130:
			if yes or button == JOY_BUTTON_START: begin(false)
			elif no: to_select(false, true)
		return
	if yes: menu.choose()
	elif no: sounds.pick(); menu.back()
	elif key in [KEY_Q, KEY_PAGEUP] or button == JOY_BUTTON_LEFT_SHOULDER: menu.leaf(-1)
	elif key in [KEY_E, KEY_PAGEDOWN] or button == JOY_BUTTON_RIGHT_SHOULDER: menu.leaf(1)
	elif button == JOY_BUTTON_START:
		if mode == "pause": resume()

func mouse(e):
	if mode == "title":
		if not e is InputEventMouseMotion: sounds.pick(true); to_menu("main")
		return
	if mode == "fight" and count > FACES and not e is InputEventMouseMotion: count = FACES
	if mode == "over":
		if over_for > 130 and not e is InputEventMouseMotion:
			if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_RIGHT: to_select(false, true)
			else: begin(false)
		return
	if not mode in ["menu", "pause"]: return
	var p: Vector2 = hud.get_global_transform_with_canvas().affine_inverse() * e.position if e is InputEventScreenTouch else hud.get_local_mouse_position()
	if e is InputEventMouseButton and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]: return menu.move(-1 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_RIGHT: return menu.back()
	for h in hud.hits:
		if not hud.inside(h, p): continue
		var press: bool = not e is InputEventMouseMotion and not (e is InputEventMouseButton and e.button_index != MOUSE_BUTTON_LEFT)
		if h[1] < 0:                                            # a leaf of the guide
			if press: menu.show_tab(h[2])
			return
		if menu.at != h[1]: menu.at = h[1]; sounds.pick()
		if press:
			if h.size() < 3: menu.choose()
			elif menu.rows[menu.at].get("key", "") == "faces": menu.study(h[2])
			else: menu.pick(h[2])
		return

# Sticks and arrows in the menus, with repeats.
func steer_menu():
	var d := Vector2i.ZERO
	for j in Pads.all():
		var s := Vector2(Input.get_joy_axis(j, JOY_AXIS_LEFT_X), Input.get_joy_axis(j, JOY_AXIS_LEFT_Y))
		if absf(s.y) > 0.6 and absf(s.y) > absf(s.x): d.y = int(signf(s.y))
		elif absf(s.x) > 0.6: d.x = int(signf(s.x))
		if Input.is_joy_button_pressed(j, JOY_BUTTON_DPAD_UP): d.y = -1
		if Input.is_joy_button_pressed(j, JOY_BUTTON_DPAD_DOWN): d.y = 1
		if Input.is_joy_button_pressed(j, JOY_BUTTON_DPAD_LEFT): d.x = -1
		if Input.is_joy_button_pressed(j, JOY_BUTTON_DPAD_RIGHT): d.x = 1
	for q in [[KEY_UP, Vector2i(0, -1)], [KEY_W, Vector2i(0, -1)], [KEY_DOWN, Vector2i(0, 1)], [KEY_S, Vector2i(0, 1)], [KEY_LEFT, Vector2i(-1, 0)], [KEY_A, Vector2i(-1, 0)], [KEY_RIGHT, Vector2i(1, 0)], [KEY_D, Vector2i(1, 0)]]:
		if Input.is_physical_key_pressed(q[0]): d = q[1]
	if d == Vector2i.ZERO:
		nav = {}
		return
	if nav.get("d") != d: nav = {d = d, n = 0}
	else: nav.n += 1
	if nav.n == 0 or nav.n > 20 and nav.n % 5 == 0:
		if d.y: menu.move(d.y)
		else: menu.turn(d.x)

# ---- A frame ---------------------------------------------------------------
# An older computer that cannot keep up gets a softer picture, not a slower fight.
var laggy := 0.0
func ease_off(dt: float):
	laggy = maxf(0.0, laggy + (dt if dt > 0.021 else -dt * 1.5)) if dt < 0.5 else laggy
	if laggy < 2.5: return
	laggy = 0.0
	var v := get_viewport()
	if v.msaa_3d == Viewport.MSAA_4X: v.msaa_3d = Viewport.MSAA_2X
	elif v.scaling_3d_scale > 0.8: v.scaling_3d_scale = 0.75
	elif v.msaa_3d != Viewport.MSAA_DISABLED: v.msaa_3d = Viewport.MSAA_DISABLED
	elif v.scaling_3d_scale > 0.6: v.scaling_3d_scale = 0.55

func _process(dt: float):
	ease_off(dt)
	acc = minf(acc + dt, 0.07)
	while acc >= 1.0 / 60.0:
		acc -= 1.0 / 60.0
		tick()

func tick():
	# Nothing behind the portraits needs drawing, and the computer stays cool.
	if get_viewport().disable_3d != still(): get_viewport().disable_3d = still()
	choice.visible = mode == "select"
	hud.visible = not choice.visible
	if mode == "select": return choice.tick()
	if mode in ["menu", "pause"]: steer_menu()
	match mode:
		"title":
			step(world.fighters.map(func (_f): return Brain.none()), true)
			dress()
		"fight":
			if count > 0:
				count -= 1
				if count in [108, 80, 52]: hud.shout(str({108: 3, 80: 2, 52: 1}[count])); sounds.play("pick", -2.0)
				if count == 24: hud.shout("CLASH!"); sounds.play("tap", 2.0, 0.8); count = 0
				var who := face_of()
				for i in bodies.size(): bodies[i].out_mode = "win" if i == who else ""
				if who >= 0 and (INTRO - count) % span() == 1: sounds.play("swish", -3.0)
				dress()
			elif not frozen: tick_fight()
		"over":
			over_for += 1
			slow = maxi(0, slow - 1)
			if over_for == 110: podium()
			if over_for < 110 and over_for % 3 == 0: step(playing.map(func (_q): return Brain.none()))
			dress()
	hud.tick()
	camera()

func still() -> bool: return mode in ["select", "menu"]

func span() -> int: return (INTRO - FACES) / maxi(1, world.fighters.size())

# Whose turn it is to be looked at before the fight, or -1.
func face_of() -> int:
	return mini(world.fighters.size() - 1, (INTRO - count) / span()) if mode == "fight" and count > FACES else -1

# The winner, close by, once the dust is down.
func podium():
	var first: int = placing()[0]
	for i in world.fighters.size():
		var f = world.fighters[i]
		if i != first: f.state = F.DEAD; continue
		f.enter(F.IDLE)
		f.pos = Vector2.ZERO
		f.was = f.pos
		f.v = Vector2.ZERO
		f.kv = Vector2.ZERO
		f.launch = {}
		f.hitlag = 0
		f.safe = 0
		f.stored = 0
		f.ground = true
		f.plat = -1
		f.face = 1
		bodies[i].turned = 1.0
		bodies[i].out_mode = "win"
		fx.dust(f.pos, 10, 0.0, 1.4)
	look = Vector3(16, 16, 118)
	fx.bits.clear()

func tick_fight():
	if world.done: return
	var all: Array = []
	for i in world.fighters.size():
		var by_hand: bool = playing[i].type == 0 or world.training and i == 1 and set_.dummy == 5
		if by_hand: all.append(pads.read(playing[i].seat if world.training else hand(i)))
		elif world.training: all.append(dummy(world.fighters[i]))
		else: all.append(brains[i].think(world, world.fighters[i]))
	last_pads = all
	step(all)
	dress()
	if world.training: learn()
	if world.done:
		mode = "over"
		over_for = 0
		hud.shout("GAME!")
		sounds.play("ko", 3.0, 0.6)
		menu.open("main")
		if not world.training: honours()

# What this match was worth.
func honours():
	var first: int = placing()[0]
	var people: int = playing.filter(func (q): return q.type == 0).size()
	if people > 1: cups.win("couch")
	if by_hand(first):
		cups.win("first_win")
		if cups.add("wins") >= 10: cups.win("ten_wins")
		if world.fighters[first].stocks == 1 and set_.stocks > 1: cups.win("one_left")
		if tally[first].falls == 0: cups.win("untouched")
		if playing.size() == 4: cups.win("last_one_up")
		if playing.any(func (q): return q.type == 1 and int(q.get("level", set_.level)) == 9): cups.win("top_level")
		if cups.one_of("cast", playing[first].who) >= 8: cups.win("whole_cast")
	cups.keep()

# Players by hand get the controllers in order, whatever seat they sit in.
func hand(i: int) -> int:
	var n := 0
	for k in i:
		if playing[k].type == 0: n += 1
	return n

func step(all: Array, silent := false):
	world.step(all)
	for e in world.events:
		fx.take(e, world)
		if not silent: sounds.take_event(e, world); note(e)
	if silent: hud.words.clear()

func note(e: Dictionary):
	match e.kind:
		"tech":
			hud.say(e.words, e.seat)
			if e.seat < tally.size(): tally[e.seat].tech += 1
			if by_hand(e.seat) and not world.training and cups.add("techs") >= 50: cups.win("by_the_book")
		"hit":
			if not e.has("on"): return
			hud.shaken[e.on] = 1.0
			if e.kb > 70.0 and set_.shake: shake = maxf(shake, minf(4.5, e.kb * 0.025))
			if e.seat >= 0 and e.seat < tally.size() and e.seat != e.on:
				tally[e.seat].given += e.power
				tally[e.on].taken += e.power
				var o = world.fighters[e.on]
				var c: Dictionary = combos.get(e.on, {n = 0, d = 0.0, last = 0, by = -1})
				if c.by != e.seat or world.frame > c.last: c = {n = 0, d = 0.0, last = 0, by = e.seat}
				c.n += 1
				c.d += e.power
				c.last = world.frame + int(e.kb * 0.4) + o.hitlag + 2
				combos[e.on] = c
				tally[e.seat].best = maxi(tally[e.seat].best, c.n)
				if by_hand(e.seat) and not world.training:
					if c.n >= 5: cups.win("strung")
					if c.n >= 9: cups.win("long_string")
					if cups.add("damage", int(e.power)) >= 3000: cups.win("heavy")
				study.merge({damage = e.power, kb = e.kb, angle = int(e.ang if e.ang <= 360 else 40), stun = int(e.kb * 0.4), combo = c.n, total = c.d, edge = null}, true)
				watch = {a = e.seat, b = e.on, fa = -1, fb = -1}
			if set_.rumble:
				if by_hand(e.on): pads.rumble(hand(e.on), 0.4, clampf(e.kb / 120.0, 0.1, 1.0), 0.12 + clampf(e.kb / 600.0, 0.0, 0.3))
				if by_hand(e.seat): pads.rumble(hand(e.seat), clampf(e.power / 20.0, 0.1, 0.7), 0.0, 0.09)
		"guarded":
			var o = world.fighters.filter(func (f): return f.state == F.BLOCKED)
			if not o.is_empty(): watch = {a = e.seat, b = o[0].seat, fa = -1, fb = -1}; study.edge = null
		"ko":
			if set_.shake: shake = 7.0
			if e.seat < tally.size():
				tally[e.seat].falls += 1
				if e.by >= 0 and e.by != e.seat: tally[e.by].kos += 1
				else: tally[e.seat].own += 1
			if not world.training and world.fighters[e.seat].stocks == 1: hud.say("LAST STOCK", e.seat)
			if set_.rumble and by_hand(e.seat): pads.rumble(hand(e.seat), 1.0, 1.0, 0.5)

func by_hand(i: int) -> bool: return i >= 0 and i < playing.size() and playing[i].type == 0

func placing() -> Array:
	var order := range(world.fighters.size())
	var fs: Array = world.fighters
	order.sort_custom(func (a, b): return fs[a].percent < fs[b].percent if fs[a].stocks == fs[b].stocks else fs[a].stocks > fs[b].stocks)
	return order

# ---- Training --------------------------------------------------------------
func dummy(f) -> Dictionary:
	var p := Brain.none()
	var way := -signf(f.pos.x) if f.pos.x else 1.0
	if f.state in [F.HURT, F.TUMBLE]:
		if f.hitlag == 1 or f.t == 0: dummy_plan = luck.randi_range(1, 2)
		var how: int = dummy_plan if set_.di == 3 else set_.di
		if how: p.stick = Vector2(way if how == 1 else -way, 0.0)
		if set_.techs and f.pos.y < 9.0 and f.v.y + f.kv.y < 0.0 and world.frame % 2 == 0 and f.tech_lock <= 0:
			var t: int = luck.randi_range(0, 2) if set_.techs == 3 else set_.techs
			if t: p.held = F.GUARD; p.stick = Vector2(way, 0) if t == 2 else Vector2.ZERO
		return p
	if f.state == F.DOWN and f.t > 30: p.stick = Vector2(0, 1); return p
	if f.state == F.LEDGE and f.t > 20: p.stick = Vector2(f.face, 0); return p
	if not f.ground and absf(f.pos.x) > world.stage.solid[0][1] - 4.0: return brains[f.seat].think(world, f)
	if set_.dummy != 4 and f.state == F.IDLE and absf(f.pos.x - 14.0) > 60.0: p.stick = Vector2(way * 0.6, 0); return p
	match set_.dummy:
		1: p.stick = Vector2(0, -0.9)
		2: p.held = F.GUARD; f.hp = maxf(f.hp, 45.0)
		3: if world.frame % 50 < 4: p.held = F.JUMP
		4: return brains[f.seat].think(world, f)
	return p

func ready_again(f) -> bool: return f.hitlag == 0 and (f.state in [F.IDLE, F.WALK, F.CROUCH, F.DASH, F.RUN, F.SHIELD, F.TURN, F.AIR, F.TUMBLE, F.DOWN, F.SQUAT] or f.state == F.LAND and f.t >= f.lag)

func learn():
	var o = world.fighters[1]
	if not watch.is_empty():
		if watch.fa < 0 and ready_again(world.fighters[watch.a]): watch.fa = world.frame
		if watch.fb < 0 and ready_again(world.fighters[watch.b]): watch.fb = world.frame
		if watch.fa >= 0 and watch.fb >= 0:
			study.edge = watch.fb - watch.fa
			watch = {}
	if set_.percent >= 0 and combos.get(1, {last = 0}).last + 40 < world.frame and o.ground and ready_again(o): o.percent = float(set_.percent)

# ---- Pictures --------------------------------------------------------------
func dress():
	for b in bodies: b.show_frame()
	for i in bubbles.size():
		var f = world.fighters[i]
		var on: bool = f.state in [F.SHIELD, F.BLOCKED]
		bubbles[i].visible = on
		if on:
			var q: Array = f.bubble()
			bubbles[i].position = Vector3(q[0].x, q[0].y, 0)
			bubbles[i].scale = Vector3.ONE * q[1] * 2.0
			bubbles[i].material_override.set_shader_parameter("force", 0.5 if f.state == F.BLOCKED and f.hitlag > 0 else 0.0)
	place.show_frame()
	fx.show_frame(world, bodies, world.training and set_.boxes)

func on_screen(p: Vector3) -> Vector2:
	return cam.unproject_position(p) if not cam.is_position_behind(p) else Vector2(-500, -500)

func camera():
	var box := Rect2()
	var some := false
	var b: Array = world.stage.blast
	for f in world.fighters:
		if f.state == F.DEAD: continue
		var p := Vector2(clampf(f.pos.x, b[0] * 0.72, b[1] * 0.72), clampf(f.pos.y + f.kit.h * 0.5, -46.0, b[3] * 0.66))
		var r := Rect2(p - Vector2(21, 17), Vector2(42, 38))
		if f.state == F.REBIRTH: r = Rect2(-20, 20, 40, 40)
		box = r if not some else box.merge(r)
		some = true
	if not some: box = Rect2(-60, -10, 120, 70)
	box = box.merge(Rect2(box.get_center().x * 0.6 - 12, 4, 24, 14))
	var shape := hud.size.x / maxf(1.0, hud.size.y)
	var tall := maxf(box.size.y * 1.14, box.size.x / shape * 0.98)
	var far := clampf(tall / (2.0 * tan(deg_to_rad(cam.fov / 2.0))), 108.0, 560.0)
	var mid := box.get_center() + Vector2(0, -tall * 0.055)
	if mode == "title":
		far = 128.0 + 4.0 * sin(hud.t * 0.3)
		mid = Vector2(1.5 * sin(hud.t * 0.23), 19.5)
	elif mode == "over" and over_for >= 110:
		var win = world.fighters[placing()[0]]
		far = win.kit.h * 3.9
		mid = Vector2(win.kit.h * 0.78, win.kit.h * 0.55)
	elif face_of() >= 0:
		var f = world.fighters[face_of()]
		far = f.kit.h * 3.6
		mid = Vector2(f.pos.x + f.kit.h * 0.45 * f.face, f.kit.h * 0.62)
		look = look.lerp(Vector3(mid.x, mid.y, far), 0.16)
	look = look.lerp(Vector3(mid.x, mid.y, far), 0.075)
	shake = maxf(0.0, shake * 0.86 - 0.02)
	var j := Vector3(sin(world.frame * 2.1 + over_for), cos(world.frame * 2.7 + over_for), 0) * shake
	cam.position = Vector3(look.x, look.y + look.z * 0.10, look.z) + j
	cam.look_at(Vector3(look.x, look.y, 0) + j)
