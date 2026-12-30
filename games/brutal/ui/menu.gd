extends Control
# Every page: title, choosing fighters, settings, buttons, how to play, pause, results. Controller, keyboard, mouse and touch, all at any time.
#   var menu := preload("res://ui/menu.gd").new(); layer.add_child(menu)       (a CanvasLayer above the display)
#   menu.set_up(ears, hud)          both may be null. Shares the portraits of the display, sets the volumes.
#   menu.open("title")              or "pause", "training" (pause of the training room), "select"
#   menu.results(winner, wins)      after "match_end": winner 0, 1 or -1, wins [a, b]. Fighters are those of the last start.
#   menu.shut()                     no page. menu.up tells whether one is open (then the fight should stand still and not read buttons).
# What it says (signals):
#   start(choice)    begin a match: {mode = "versus" "computer" "training", left, right, level 1-4, auto = [bool, bool], stage}. A card with both names
#                    stays on the screen for CARD seconds after it, or until menu.shut(): time to load.
#   resume()         go on after a pause            again()       the same match from the beginning (also rematch)
#   home()           the match is over, the title page is open now (a demo fight may run behind it)       leave()   out of the game
#   changed(key)     a setting has changed, already saved: read it with Settings.of(key) (ui/settings.gd)
#   trial(index)     training: the combo to follow, -1 = none (the display gets it by itself)      show_me(index)   training: play it once (combo.gd)
#   record()         training: record the other one. The row is only there when menu.can_record = true.
# Who is who:  menu.seats()  -> for player 1 and 2:  {pad = device number or -1, keys = [0, 1]: which halves of the keyboard}
signal start(choice: Dictionary); signal resume; signal again; signal home; signal leave; signal changed(key: String); signal trial(index: int); signal show_me(index: int); signal record
const Kit := preload("kit.gd"); const Settings := preload("settings.gd"); const Signs := preload("../signs.gd"); const Training := preload("training.gd"); const Portraits := preload("portraits.gd")
const CARD := 2.6
const LEVELS := ["CALM", "READY", "HARD", "BRUTAL"]
const DUMMY := ["STANDS", "CROUCHES", "JUMPS", "GUARDS ALL", "GUARDS AFTER A HIT", "FIGHTS BACK"]          # Settings.of("dummy") is the place in this list
const TABS := ["CONTROLS", "THE FIGHT"]
const ACTIONS := [["L", "Light attack"], ["M", "Medium attack"], ["H", "Heavy attack"], ["S", "Special, launcher"], ["T", "Throw, push off"], ["D", "Dash"]]
const WAYS := [["up", "Jump"], ["down", "Crouch"], ["left", "Left"], ["right", "Right"]]
const RULES := [["Guard", "Hold away from the opponent. Low attacks must be guarded crouching, attacks from the air standing."],
	["Launcher", "{S} alone throws them up. Hold up when it hits to jump after them."],
	["Air combo", "In the air: {L}, {M}, {H}, then {S} slams them to the floor."],
	["Specials", "A direction and {S}. Each fighter has four."],
	["Super", "{H} and {S} together costs 1 bar. With down it costs 3."],
	["Outbreak", "{T} and {D} together, once a round. While you are being hit it blows them away. While you are free it makes you stronger for a while."],
	["Push off", "{T} while guarding pushes them away."],
	["Escape a throw", "Press {T} at once when you are grabbed. {L} and {M} together is the same as {T}."],
	["Strain", "The longer a combo, the heavier they fall. At 100 they slip out."]]
var order: Array = ["thunder", "ninja"]          # the fighters to choose from
var stage_name := ""                  # shown while choosing and on the card when somebody has named the stage
var can_record := false; var can_leave := true
var ears: Node; var hud: Control; var faces: Node
var up := false
var trail: Array = []                 # the pages, the open one last
var at := 0; var rows: Array = []; var tab := 0; var scroll := 0; var t := 0.0
var mode := "versus"; var picks := [0, 1]; var ready_ := [false, false]; var asking := 0         # asking: 0 fighters, 1 the computer's level
var card := {}; var result := {}; var combo_at := -1
var hears := []                       # [row, column] while the page of the buttons waits for a new one
var with_keys := true                 # the last press came from the keyboard: names of keys, not of buttons
var spots: Array = []                 # what the mouse can touch: [Rect2, Callable for being over it, Callable for a click]
var over := {}                        # held directions of controllers: device -> [word, when it repeats]
var sticks := {}
var base := Transform2D.IDENTITY; var K := 1.0; var W := 1280.0; var H := 800.0

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; process_mode = PROCESS_MODE_ALWAYS
	Settings.ready_(); Kit.gore = Settings.of("blood"); visible = up
func set_up(ears_: Node, hud_: Control = null) -> void:
	ears = ears_; hud = hud_; faces = hud.faces if hud else null
	if faces == null: faces = Portraits.new(); add_child(faces)
	faces.prepare(order)
	Settings.ready_(); Kit.gore = Settings.of("blood"); loudness()
func loudness() -> void: if ears: ears.volume(Settings.of("sound") / 100.0, Settings.of("music") / 100.0, Settings.of("voice") / 100.0)
func noise(what: String) -> void: if ears: ears.page(what)
func open(page: String) -> void:
	trail = []; card = {}; hears = []; go(page)
func go(page: String) -> void: trail.append(page); up = true; visible = true; at = 0; scroll = 0; t = 0.0; fill()
func shut() -> void: up = false; visible = false; trail = []; card = {}; hears = []
func page() -> String: return trail[-1] if not trail.is_empty() else ""
func results(winner: int, wins: Array) -> void: result = {winner = winner, wins = wins}; open("results")
func set_mode(m: String) -> void: mode = m; ready_ = [false, false]; asking = 0; go("select"); if ears: ears.say("choose")
func ids() -> Array: return [order[picks[0] % order.size()], order[picks[1] % order.size()]]

# ---- who holds what: the first controller is player 1, the second player 2. With fewer, the keyboard takes the empty place, one half each.
func seats() -> Array:
	var pads := Input.get_connected_joypads(); var two := mode == "versus"
	if not two: return [{pad = pads[0] if not pads.is_empty() else -1, keys = [0, 1]}, {pad = -1, keys = []}]
	if pads.is_empty(): return [{pad = -1, keys = [0]}, {pad = -1, keys = [1]}]
	return [{pad = pads[0], keys = []}, {pad = pads[1] if pads.size() > 1 else -1, keys = [] if pads.size() > 1 else [0, 1]}]
func seat_of(e: InputEvent) -> int:
	var s := seats()
	if e is InputEventKey:
		var half := 1 if e.physical_keycode in [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_ENTER, KEY_BACKSPACE] or e.physical_keycode >= KEY_KP_ENTER and e.physical_keycode <= KEY_KP_9 else 0
		return 0 if half in s[0].keys else 1 if half in s[1].keys else 0
	return 1 if e.device == s[1].pad and s[1].pad >= 0 else 0

# ---- hands -----------------------------------------------------------------
func _input(e: InputEvent) -> void:
	if not up: return
	Signs.meet(e)
	if e is InputEventKey and e.pressed: with_keys = true
	elif e is InputEventJoypadButton and e.pressed: with_keys = false
	if not hears.is_empty(): listen(e); return
	if e is InputEventMouse:
		var p: Vector2 = get_global_transform_with_canvas().affine_inverse() * e.position / K
		if e is InputEventMouseMotion and e.relative == Vector2.ZERO: return
		for s: Array in spots.duplicate():
			if not s[0].has_point(p): continue
			if e is InputEventMouseMotion: s[1].call()
			elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: s[1].call(); s[2].call(); done(); return
			break
		if e is InputEventMouseButton and e.pressed:
			if e.button_index == MOUSE_BUTTON_RIGHT: act("no", 0); done()
			elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN: act("down", 0); done()
			elif e.button_index == MOUSE_BUTTON_WHEEL_UP: act("up", 0); done()
		return
	var word := ""
	if e is InputEventKey and e.pressed:
		match e.physical_keycode:
			KEY_UP, KEY_W: word = "up"
			KEY_DOWN, KEY_S: word = "down"
			KEY_LEFT, KEY_A: word = "left"
			KEY_RIGHT, KEY_D: word = "right"
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_F, KEY_KP_4: word = "yes" if not e.echo else ""
			KEY_ESCAPE, KEY_BACKSPACE, KEY_G, KEY_KP_5: word = "no" if not e.echo else ""
			KEY_Q: word = "before" if not e.echo else ""
			KEY_E: word = "after" if not e.echo else ""
	elif e is InputEventJoypadButton:
		var ways := {JOY_BUTTON_DPAD_UP: "up", JOY_BUTTON_DPAD_DOWN: "down", JOY_BUTTON_DPAD_LEFT: "left", JOY_BUTTON_DPAD_RIGHT: "right"}
		if ways.has(e.button_index):
			if e.pressed: word = ways[e.button_index]; over[e.device] = [word, t + 0.42, seat_of(e)]
			else: over.erase(e.device)
		elif e.pressed: word = {JOY_BUTTON_A: "yes", JOY_BUTTON_START: "start", JOY_BUTTON_B: "no", JOY_BUTTON_LEFT_SHOULDER: "before", JOY_BUTTON_RIGHT_SHOULDER: "after"}.get(e.button_index, "")
	elif e is InputEventJoypadMotion and e.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
		var v: Vector2 = sticks.get(e.device, Vector2.ZERO); v[0 if e.axis == JOY_AXIS_LEFT_X else 1] = e.axis_value; sticks[e.device] = v
		var way := "" if v.length() < 0.55 else ("right" if v.x > 0 else "left") if absf(v.x) > absf(v.y) else ("down" if v.y > 0 else "up")
		if way == "" and v.length() < 0.4: over.erase(e.device)
		elif way != "" and (not over.has(e.device) or over[e.device][0] != way): word = way; with_keys = false; over[e.device] = [way, t + 0.42, seat_of(e)]
	if word != "": act(word, seat_of(e)); done()
func done() -> void: queue_redraw(); if is_inside_tree(): get_viewport().set_input_as_handled()
func _process(dt: float) -> void:
	if not up: return
	t += dt
	for d: int in over.keys(): if t > over[d][1]: over[d][1] = t + 0.11; act(over[d][0], over[d][2])
	if not card.is_empty(): card.left -= dt; if card.left <= 0.0: shut()
	queue_redraw()

func act(word: String, seat: int) -> void:
	if not card.is_empty() or t < 0.12: return
	match page():
		"select": choose(word, seat); return
		"buttons": buttons(word); return
		"how":
			var most := tabs().size()
			if word in ["before", "left"]: tab = posmod(tab - 1, most); scroll = 0; noise("page"); return
			if word in ["after", "right"]: tab = posmod(tab + 1, most); scroll = 0; noise("page"); return
			if word in ["up", "down"]: scroll = clampi(scroll + (1 if word == "down" else -1), 0, reach); return
	match word:
		"up", "down": if rows.size() > 1: at = posmod(at + (1 if word == "down" else -1), rows.size()); noise("move")
		"left", "right": if at < rows.size() and rows[at].has("turn"): turn(1 if word == "right" else -1)
		"yes": if at < rows.size(): press(rows[at].key)
		"start":
			if page() in ["pause", "training"]: press("resume")
			elif at < rows.size(): press(rows[at].key)
		"no": back()
func back() -> void:
	if page() in ["pause", "training"]: press("resume"); return
	if page() == "results": press("home"); return
	if trail.size() > 1:
		noise("no"); var from: String = trail.pop_back(); at = 0; scroll = 0; fill(); t = 0.2
		for i in rows.size(): if rows[i].key == {"how": "how", "settings": "settings", "buttons": "buttons"}.get(from, mode if page() == "title" else from): at = i
	elif page() == "title":
		for i in rows.size(): if rows[i].key == "leave" and at != i: at = i; noise("move")

static func row(key: String, name_: String, hint := "", more := {}) -> Dictionary: var r := {key = key, name = name_, hint = hint}; r.merge(more); return r
func fill() -> void:
	match page():
		"title":
			rows = [row("versus", "VERSUS", "Two people, one screen."), row("computer", "AGAINST COMPUTER", "Four levels, from calm to brutal."), row("train", "TRAINING", "An opponent who does what you ask, and combos to learn."),
				row("how", "HOW TO PLAY", "Buttons, rules and every move."), row("settings", "SETTINGS", "Sound, rumble, blood, buttons.")]
			if can_leave: rows.append(row("leave", "LEAVE", "Out of the game."))
		"pause": rows = [row("resume", "GO ON"), row("how", "HOW TO PLAY"), row("settings", "SETTINGS"), row("again", "START OVER"), row("select", "OTHER FIGHTERS"), row("home", "LEAVE THE FIGHT")]
		"training":
			var list: Array = combos(); combo_at = mini(combo_at, list.size() - 1)
			rows = [row("resume", "GO ON"), row("trial", "COMBO TO FOLLOW", "" if combo_at < 0 else "%d hits, %d damage." % [list[combo_at].hits, list[combo_at].damage], {turn = true, value = "NONE" if combo_at < 0 else "%d  %s" % [combo_number(combo_at), str(list[combo_at].name).to_upper()]})]
			if combo_at >= 0: rows.append(row("show", "SHOW ME", "The computer plays it once."))
			rows.append(row("dummy", "THE OPPONENT", "", {turn = true, value = DUMMY[clampi(Settings.of("dummy"), 0, DUMMY.size() - 1)]}))
			if Settings.of("dummy") == 5: rows.append(level_row())
			if can_record: rows.append(row("record", "RECORD THE OPPONENT", "You play them, then they repeat it."))
			rows.append_array([row("meter", "SUPER METER", "", {turn = true, value = ["NORMAL", "ALWAYS FULL"][Settings.of("meter")]}), row("boxes", "SHOW BOXES", "Green can be hit, red hits, blue is the body.", {turn = true, value = onoff("boxes")}),
				row("again", "BACK TO THE MIDDLE"), row("how", "HOW TO PLAY"), row("settings", "SETTINGS"), row("select", "OTHER FIGHTERS"), row("home", "LEAVE TRAINING")])
		"settings":
			rows = [volume_row("sound", "SOUND")]
			if ears and ears.music.stream: rows.append(volume_row("music", "MUSIC"))
			rows.append_array([volume_row("voice", "ANNOUNCER"), row("rumble", "RUMBLE", "The controller shakes when you are hit.", {turn = true, value = onoff("rumble")}), row("blood", "BLOOD", "Off: no blood anywhere, other finishers.", {turn = true, value = onoff("blood")}),
				row("shake", "SCREEN SHAKE", "", {turn = true, value = ["OFF", "HALF", "FULL"][clampi(Settings.of("shake"), 0, 2)]}),
				row("auto_1", "ONE-BUTTON COMBO, PLAYER 1", "Pressing light again and again plays a whole combo. It does less damage.", {turn = true, value = onoff("auto_1")}), row("auto_2", "ONE-BUTTON COMBO, PLAYER 2", "Pressing light again and again plays a whole combo. It does less damage.", {turn = true, value = onoff("auto_2")}),
				row("buttons", "CHANGE THE BUTTONS", "For the controller and both halves of the keyboard.")])
		"results": rows = [row("again", "REMATCH"), row("select", "OTHER FIGHTERS"), row("home", "TITLE PAGE")]
		_: rows = []
	at = clampi(at, 0, maxi(0, rows.size() - 1))
func onoff(key: String) -> String: return "ON" if Settings.of(key) else "OFF"
func volume_row(key: String, name_: String) -> Dictionary: return row(key, name_, "", {turn = true, value = "%d" % Settings.of(key), part = Settings.of(key) / 100.0})
func level_row() -> Dictionary: return row("level", "COMPUTER LEVEL", "", {turn = true, value = LEVELS[clampi(Settings.of("level") - 1, 0, 3)]})
func combos() -> Array: return Kit.file(ids()[0]).get("combos", [])
func combo_fits(i: int) -> bool: return combos()[i].against == ids()[1]
func combo_number(i: int) -> int:
	var n := 0
	for k in i + 1: if combo_fits(k): n += 1
	return n

func turn(d: int) -> void:
	var key: String = rows[at].key; var was: Variant = Settings.of(key)
	match key:
		"sound", "music", "voice":
			var now := clampi(was + d * 10, 0, 100)
			if now == was: return
			Settings.put(key, now); loudness(); if key == "voice" and ears: ears.say("fight")
		"rumble", "blood", "auto_1", "auto_2", "boxes": Settings.put(key, not was)
		"shake": Settings.put(key, posmod(was + d, 3))
		"meter": Settings.put(key, 1 - was)
		"level": Settings.put(key, posmod(was - 1 + d, 4) + 1)
		"dummy": Settings.put(key, posmod(was + d, DUMMY.size()))
		"trial":
			var n := combos().size(); var now := combo_at          # only those made for this opponent, and "none"
			for k in n + 1:
				now = posmod(now + 1 + d, n + 1) - 1
				if now < 0 or combo_fits(now): break
			combo_at = now; if hud and hud.training: hud.training.trial(combo_at)
			trial.emit(combo_at)
	if key == "blood": Kit.gore = Settings.of("blood")
	if key != "trial": changed.emit(key)
	noise("move"); var here := key; fill()
	for i in rows.size(): if rows[i].key == here: at = i
func press(key: String) -> void:
	if at < rows.size() and rows[at].key == key and rows[at].has("turn"): turn(1); return
	noise("yes")
	match key:
		"versus", "computer": set_mode(key)
		"train": set_mode("training")
		"select": var m := mode; trail = ["title"]; home.emit(); set_mode(m)
		"how", "settings", "buttons": go(key)
		"leave": leave.emit()
		"resume": shut(); resume.emit()
		"again": shut(); again.emit()
		"home": open("title"); home.emit()
		"show": var i := combo_at; shut(); resume.emit(); show_me.emit(i)
		"record": shut(); resume.emit(); record.emit()

# ---- choosing fighters. Versus: both at once. Otherwise one person picks for both sides, one after the other.
func choose(word: String, seat: int) -> void:
	if asking == 1:
		match word:
			"left", "right", "up", "down": Settings.put("level", posmod(Settings.of("level") - 1 + (1 if word in ["right", "down"] else -1), 4) + 1); noise("move")
			"yes", "start": begin()
			"no": asking = 0; ready_[1] = false; noise("no")
		return
	var i := seat if mode == "versus" else 1 if ready_[0] else 0
	match word:
		"left", "right", "up", "down":
			if ready_[i]: return
			picks[i] = posmod(picks[i] + (1 if word in ["right", "down"] else -1), order.size()); noise("move")
		"yes", "start":
			if ready_[i]: return
			ready_[i] = true; noise("stamp")
			if ready_[0] and ready_[1]:
				if mode == "computer": asking = 1
				else: begin()
		"no":
			if ready_[i]: ready_[i] = false; noise("no")
			elif mode != "versus" and i == 1: ready_[0] = false; noise("no")
			else: back()
func begin() -> void:
	noise("yes"); combo_at = -1; var who := ids(); card = {left = CARD}; t = 0.0
	start.emit({mode = mode, left = who[0], right = who[1], level = Settings.of("level"), auto = [Settings.of("auto_1"), Settings.of("auto_2")], stage = stage_name})

# ---- the page of the buttons: rows are actions, columns the controller and the two halves of the keyboard
var cell := Vector2i.ZERO
func buttons(word: String) -> void:
	var most := ACTIONS.size() + WAYS.size()
	match word:
		"up", "down":
			cell.y = posmod(cell.y + (1 if word == "down" else -1), most + 1); noise("move")
			if cell.y >= ACTIONS.size() and cell.y < most and cell.x == 0: cell.x = 1          # moving on a controller is always the stick
		"left", "right":
			cell.x = posmod(cell.x + (1 if word == "right" else -1), 3); noise("move")
			if cell.y >= ACTIONS.size() and cell.y < most and cell.x == 0: cell.x = 1 if word == "right" else 2
		"yes", "start":
			if cell.y == most:
				for k: Array in [["pad", Settings.PAD], ["keys1", Settings.KEYS[0]], ["keys2", Settings.KEYS[1]]]: Settings.put(k[0], k[1].duplicate()); changed.emit(k[0])
			else: hears = [cell.y, cell.x]
			noise("yes")
		"no": back()
func action_at(y: int) -> String: return ACTIONS[y][0] if y < ACTIONS.size() else WAYS[y - ACTIONS.size()][0]
func listen(e: InputEvent) -> void:
	var col: int = hears[1]; var key := "pad" if col == 0 else "keys%d" % col; var got: Variant = null
	if e is InputEventKey and e.pressed and not e.echo:
		if e.physical_keycode == KEY_ESCAPE: hears = []; noise("no"); done(); return
		if col > 0: got = int(e.physical_keycode)
	elif col == 0 and e is InputEventJoypadButton and e.pressed:
		for n: String in Settings.JOY: if Settings.JOY[n] == e.button_index: got = n
	elif col == 0 and e is InputEventJoypadMotion and e.axis_value > 0.6: got = {JOY_AXIS_TRIGGER_LEFT: "L2", JOY_AXIS_TRIGGER_RIGHT: "R2"}.get(e.axis)
	elif e is InputEventMouseButton and e.pressed: hears = []; noise("no"); done(); return
	if got == null: return
	var all: Dictionary = Settings.of(key).duplicate(); var mine := action_at(hears[0])
	for k: String in all: if typeof(all[k]) == typeof(got) and all[k] == got: all[k] = all[mine]          # they swap, so nothing is ever left without one
	all[mine] = got; Settings.put(key, all); changed.emit(key); hears = []; noise("stamp"); t = 0.0; done()

# ---- the pictures ------------------------------------------------------------
func _draw() -> void:
	if not up: return
	var g := Kit.page(self); K = g[0]; W = g[1]; H = g[2]; base = Transform2D(0.0, Vector2(K, K), 0.0, Vector2.ZERO); draw_set_transform_matrix(base); spots = []
	if not card.is_empty(): versus_card(); return
	var root_page: String = trail[0]
	if root_page in ["pause", "training"]: draw_rect(Rect2(0, 0, W, H), Color(Kit.INK, 0.86 if page() in ["how", "buttons"] else 0.72))
	else: paper(page() in ["how", "buttons", "settings"], 0.5 if page() == "select" else 0.60)
	match page():
		"title": title()
		"select": select()
		"pause", "training": heading("PAUSE" if page() == "pause" else "TRAINING"); list(90, 176 if rows.size() < 9 else 144, 620, 60 if rows.size() < 9 else 47)
		"settings": heading("SETTINGS"); list(90, 160, 800, 58)
		"buttons": heading("BUTTONS"); table()
		"how": how()
		"results": outcome()
func paper(dark: bool, split := 0.60) -> void:
	draw_rect(Rect2(0, 0, W, H), Kit.INK if dark else Kit.SIDE[0])
	if dark: Kit.dots(self, Rect2(W * 0.45, 0, W * 0.55, H), Color("332825")); return
	var x := W * split + (H * Kit.LEAN * 0.5 if split == 0.5 else 0.0); Kit.dots(self, Rect2(0, 0, W * split, H), Color("e88a10"), false)
	draw_colored_polygon(PackedVector2Array([Vector2(x, 0), Vector2(W, 0), Vector2(W, H), Vector2(x - H * Kit.LEAN, H)]), Kit.SIDE[1]); Kit.dots(self, Rect2(x, 0, W - x, H), Color("1a99a5"))
	draw_colored_polygon(PackedVector2Array([Vector2(x - 7, 0), Vector2(x + 7, 0), Vector2(x + 7 - H * Kit.LEAN, H), Vector2(x - 7 - H * Kit.LEAN, H)]), Kit.INK)
func figure(id: String, coat: int, r: Rect2, mirror := false, col := Color.WHITE) -> void:
	var tx: Texture2D = faces.of(id, coat, "full") if faces else null
	if tx: draw_texture_rect(tx, Rect2(r.position + Vector2(9, 9), Vector2(-r.size.x if mirror else r.size.x, r.size.y)), false, Color(Kit.INK, 0.45 * col.a)); draw_texture_rect(tx, Rect2(r.position, Vector2(-r.size.x if mirror else r.size.x, r.size.y)), false, col)
func heading(s: String) -> void: Kit.shout(self, base, s, Vector2(84, 86), 72, Kit.PAPER, Kit.hot(), 1.0, -0.02, -1)
# A line at the bottom: what the buttons do here. [[button name in PAD terms or "", key name, what], ...]
func help(list_: Array, col := Kit.PAPER) -> void:
	var x := 84.0; draw_rect(Rect2(0, H - 54, W, 54), Kit.INK)
	for q: Array in list_:
		var n: String = q[1] if with_keys else Signs.b(q[0]) if q[0] != "" else ""; var x0 := x
		if n != "": x += Kit.coin(self, x, H - 27, 32, n, Training.hue(n, with_keys)) + 10
		Kit.write(self, q[2], x, H - 27, 21, col, Kit.bold()); x += Kit.wide(q[2], 21, Kit.bold()) + 34 if q[2] != "" else 0.0
		var word: String = {A = "yes", B = "no", L1 = "before", R1 = "after"}.get(q[0], "")          # a finger has no other way back
		if word != "": spots.append([Rect2(x0 - 8, H - 54, x - x0, 54), func() -> void: pass, func() -> void: act(word, 1 if mode != "versus" and page() == "select" and ready_[0] else 0)])
func list(x: float, y: float, w: float, h: float) -> void:
	for i in rows.size():
		var q: Dictionary = rows[i]; var r := Rect2(x, y + i * h, w, h - 9); var on := i == at; var f := Kit.big(); var px := int(h * 0.52)
		if on: r.position.x += 16; Kit.panel(self, r, Kit.PAPER, 1.0, 4.0, 7.0); Kit.arrow(self, Vector2(x - 12, r.get_center().y), 6, 15, Kit.PAPER)
		else: Kit.fill(self, r, Color(Kit.INK, 0.82))
		var ink := Kit.INK if on else Kit.PAPER; var room := w - 60 - (300 if q.has("value") else 0)
		Kit.write(self, q.name, r.position.x + 30, r.get_center().y + 1, Kit.fit(q.name, px, f, room, 17), ink, f)
		if q.has("value"):
			var vx := r.end.x - 160; Kit.write(self, q.value, vx, r.get_center().y + 1, Kit.fit(q.value, 25, Kit.bold(), 232, 15), ink, Kit.bold(), 0)
			for d in [-1, 1]:
				var p := Vector2(vx + d * 133, r.get_center().y); Kit.arrow(self, p, 5 + d, 12, Kit.INK if on else Kit.GREY)
				spots.append([Rect2(p - Vector2(24, h * 0.5), Vector2(48, h)), point.bind(i), turn.bind(d)])
			if q.has("part"): draw_rect(Rect2(vx - 90, r.end.y - 9, 180, 4), Color(ink, 0.25)); draw_rect(Rect2(vx - 90, r.end.y - 9, 180 * q.part, 4), ink)
		spots.append([Rect2(x, y + i * h, w + 16, h), point.bind(i), func() -> void: press(rows[i].key) if i < rows.size() else null])
	if at < rows.size() and rows[at].hint != "" and page() != "title": Kit.write(self, rows[at].hint, x + 10, minf(y + rows.size() * h + 20, H - 84), 23, Kit.PAPER, Kit.plain())
	if page() != "title": help([["A", "ENTER", "Choose"], ["B", "ESC", "Go on" if page() in ["pause", "training"] else "Title page" if page() == "results" else "Back"]])
func point(i: int) -> void: if at != i and i < rows.size(): at = i; noise("move")

func title() -> void:
	var tall := H * 1.02; figure("thunder", 0, Rect2(W - tall * 0.98, H * 0.02, tall * 0.9, tall)); figure("ninja", 0, Rect2(W - tall * 0.60, H * 0.20, tall * 0.76, tall * 0.845))
	var slide := 1.0 - minf(1.0, t / 0.18)
	Kit.shout(self, base, "MULTIVERSE", Vector2(66 - 200 * slide, 104), 84, Kit.PAPER, Kit.hot(), 1.0, -0.05, -1)
	Kit.shout(self, base, "BRUTAL", Vector2(74 - 300 * slide, 212), 158, Kit.PAPER, Kit.hot(), 1.0, -0.05, -1)
	list(84, 332, 480, 62)
	help([["A", "ENTER", "Choose"], ["", "", rows[at].hint if at < rows.size() else ""]])

func select() -> void:
	var who := ids(); var same: bool = who[0] == who[1]; var turn_ := 0 if not ready_[0] else 1
	for i in 2:
		var d := 1.0 if i == 0 else -1.0; var tall := H * 0.80; var wide := tall * 0.9; var x := W * 0.235 if i == 0 else W * 0.765; var active: bool = mode == "versus" or i == turn_ or ready_[i]
		figure(who[i], 1 if i == 1 and same else 0, Rect2(x - wide * 0.5, 40, wide, tall), i == 1, Color(1, 1, 1, 1.0 if active else 0.45))
		var r := Rect2(24 if i == 0 else W - 24 - 420, H - 214, 420, 142); Kit.panel(self, r, Kit.INK, d, 0.0, 6.0); Kit.line(self, r, Kit.SIDE[i] if not ready_[i] else Kit.PAPER, 4.0, d)
		var tx := r.position.x + (44 if i == 0 else 30); var n := Kit.name_of(who[i]); Kit.write(self, n, tx, r.position.y + 32, Kit.fit(n, 44, Kit.big(), 330), Kit.PAPER, Kit.big()); Kit.write(self, Kit.title_of(who[i]), tx, r.position.y + 64, 21, Kit.SIDE[i], Kit.bold())
		var about: Array = Kit.ABOUT.get(who[i], ["", ""]); Kit.write(self, about[0], tx, r.position.y + 92, 20, Kit.PAPER, Kit.plain()); Kit.write(self, about[1], tx, r.position.y + 118, 20, Kit.GREY, Kit.plain())
		if ready_[i] and asking == 0: Kit.shout(self, base, "READY!", Vector2(x, H * 0.50), 78, Kit.PAPER, Kit.hot(), 1.0, -0.08)
	# the cards in the middle
	var cw := 128.0; var x0 := W * 0.5 - (order.size() * (cw + 14) - 14) * 0.5
	Kit.shout(self, base, "CHOOSE", Vector2(W * 0.5, 70), 58, Kit.PAPER, Kit.hot(), 1.0, -0.03)
	for k in order.size():
		var r := Rect2(x0 + k * (cw + 14), 170, cw, 132); Kit.panel(self, r, Kit.DEEP, 1.0, 5.0); var tx: Texture2D = faces.of(order[k], 0, "face") if faces else null
		if tx:
			var p := Kit.slab(r.grow(-3), 1.0); var uv := PackedVector2Array()
			for q in p: uv.append((q - r.position) / r.size)
			draw_colored_polygon(p, Color.WHITE, uv, tx)
		for i in 2:
			if picks[i] % order.size() != k or mode != "versus" and i == 1 and turn_ == 0 and not ready_[1]: continue
			Kit.line(self, r.grow(6 + 9 * i), Kit.INK, 13.0); Kit.line(self, r.grow(6 + 9 * i), Kit.SIDE[i], 6.0); var tag := "P%d" % (i + 1) if mode == "versus" or i == 0 else "CPU" if mode == "computer" else "DUMMY"
			var b := Rect2(r.position.x + (-8 if i == 0 else cw - 60), r.end.y - 4 if i == 1 else r.position.y - 28, 76, 34); Kit.fill(self, b, Kit.INK); Kit.write(self, tag, b.get_center().x, b.get_center().y, Kit.fit(tag, 23, Kit.bold(), 56), Kit.SIDE[i], Kit.bold(), 0)
		spots.append([r, func() -> void: pass, func() -> void: tap(k)])
	if asking == 1:
		Kit.write(self, "HOW GOOD IS THE COMPUTER?", W * 0.5, 388, 25, Kit.PAPER, Kit.bold(), 0, 9)
		for k in 4:
			var r := Rect2(W * 0.5 - 120, 414 + k * 50, 240, 42); var on: bool = Settings.of("level") == k + 1; Kit.panel(self, r, Kit.PAPER if on else Kit.INK, 1.0, 3.0, 4.0 if on else 0.0)
			Kit.write(self, LEVELS[k], r.get_center().x, r.get_center().y + 1, 26, Kit.INK if on else Kit.PAPER, Kit.big(), 0); if on: Kit.arrow(self, Vector2(r.position.x - 16, r.get_center().y), 6, 13, Kit.PAPER)
			spots.append([r, func() -> void: if Settings.of("level") != k + 1: Settings.put("level", k + 1); noise("move"), begin])
	else:
		var say := "" if mode == "versus" else "YOUR FIGHTER" if turn_ == 0 else "YOUR OPPONENT"
		if say != "": Kit.write(self, say, W * 0.5, 366, 28, Kit.PAPER, Kit.big(), 0, 10)
		elif mode == "versus": for i in 2: Kit.write(self, "P%d: %s" % [i + 1, holds(i)], W * 0.5, 366 + i * 34, 22, Kit.PAPER, Kit.bold(), 0, 9)
	if stage_name != "": Kit.write(self, stage_name.to_upper(), W * 0.5, H - 84, 24, Kit.PAPER, Kit.big(), 0, 9)
	help([["A", "ENTER", "Fight" if asking == 1 else "Take this one"], ["B", "ESC", "Back"]])
func holds(i: int) -> String:
	var s: Dictionary = seats()[i]
	if s.pad >= 0: return "controller %d" % (i + 1)
	return "keyboard" if s.keys.size() == 2 else "keyboard, left half" if s.keys == [0] else "keyboard, arrows"
func tap(k: int) -> void:          # mouse or finger: first tap looks, second takes
	if asking == 1: return
	var i := 1 if ready_[0] else 0
	if picks[i] % order.size() == k: choose("yes", i)
	else: picks[i] = k; noise("move")
func versus_card() -> void:
	paper(false, 0.5); var who := ids(); var in_ := 1.0 - pow(1.0 - minf(1.0, t / 0.25), 3.0); var tall := H * 1.0
	for i in 2:
		var out := (1.0 - in_) * W * 0.5 * (-1.0 if i == 0 else 1.0); figure(who[i], 1 if i == 1 and who[0] == who[1] else 0, Rect2((W * 0.23 if i == 0 else W * 0.77) - tall * 0.45 + out, 20, tall * 0.9, tall), i == 1)
		var n := Kit.name_of(who[i]); var f := Kit.big(); var px := Kit.fit(n, 84, f, W * 0.40); var r := Rect2((0.0 if i == 0 else W * 0.52) + out, H * (0.70 if i == 0 else 0.80), W * 0.48, 92)
		Kit.fill(self, Rect2(r.position + Vector2(-40 if i == 0 else 0, 0), r.size + Vector2(40, 0)), Kit.INK); Kit.write(self, n, r.get_center().x, r.get_center().y + 2, px, Kit.SIDE[i], f, 0)
	Kit.shout(self, base, "VS", Vector2(W * 0.5, H * 0.42), 170, Kit.PAPER, Kit.hot(), 1.0 + 1.2 * exp(-t * 14.0), -0.08)
	if stage_name != "": Kit.write(self, stage_name.to_upper(), W * 0.5, 54, 34, Kit.PAPER, Kit.big(), 0, 12)

func outcome() -> void:
	var w: int = result.winner; var who := ids(); var tall := H * 0.98
	if w >= 0: figure(who[w], 1 if w == 1 and who[0] == who[1] else 0, Rect2(W * 0.72 - tall * 0.45, 26, tall * 0.9, tall), w == 1)
	else: for i in 2: figure(who[i], 1 if i == 1 and who[0] == who[1] else 0, Rect2(W * (0.62 + 0.2 * i) - tall * 0.36, 130, tall * 0.72, tall * 0.8), i == 1)
	var n := "DRAW" if w < 0 else Kit.name_of(who[w]) if not hud or hud.names[w] == "" else str(hud.names[w]).to_upper()
	Kit.shout(self, base, n, Vector2(76, 104), Kit.fit(n, 118, Kit.big(), W * 0.5, 44), Kit.PAPER, Kit.hot(), 1.0, -0.04, -1)
	if w >= 0: Kit.shout(self, base, "WINS", Vector2(84, 206), 78, Kit.PAPER, Kit.hot(), 1.0, -0.04, -1)
	var y := 296.0; var r := Rect2(70, y - 26, 520, 152); Kit.panel(self, r, Kit.INK, 1.0, 0.0, 6.0); var best: Array = hud.best if hud else [[0, 0], [0, 0]]
	for i in 2: var tag := Kit.name_of(who[i]) if who[0] != who[1] else "P%d" % (i + 1); Kit.write(self, tag, 370 + i * 130, y, Kit.fit(tag, 24, Kit.big(), 120, 14), Kit.SIDE[i], Kit.big(), 0)
	for q: Array in [["Rounds", result.wins[0], result.wins[1]], ["Longest combo", "%d hits" % best[0][0], "%d hits" % best[1][0]], ["Hardest combo", best[0][1], best[1][1]]]:
		y += 33; Kit.write(self, q[0], 112, y, 22, Kit.GREY, Kit.bold()); for i in 2: Kit.write(self, str(q[1 + i]), 370 + i * 130, y, 24, Kit.PAPER, Kit.bold(), 0)
	list(84, 460, 440, 66)

func table() -> void:
	var y := 158.0; var x := [430.0, 620.0, 840.0]; var h := 46.0; var most := ACTIONS.size() + WAYS.size()
	for q: Array in [[x[0], "CONTROLLER"], [x[1], "KEYS, PLAYER 1"], [x[2], "KEYS, PLAYER 2"]]: Kit.write(self, q[1], q[0] + 80, y, 21, Kit.GREY, Kit.bold(), 0)
	for i in most:
		var yy := y + 38 + i * h; Kit.write(self, (ACTIONS + WAYS)[i][1], 100, yy, 25, Kit.PAPER, Kit.bold())
		for c in 3:
			if c == 0 and i >= ACTIONS.size(): Kit.write(self, "stick", x[0] + 80, yy, 21, Kit.GREY, Kit.plain(), 0); continue
			var r := Rect2(x[c], yy - 20, 170, 40); var on := cell == Vector2i(c, i); var name_ := Signs.b(Settings.of("pad")[action_at(i)]) if c == 0 else Settings.key_name(Settings.of("keys%d" % c)[action_at(i)])
			var wait: bool = hears == [i, c]; Kit.fill(self, r, Kit.hot() if wait else Kit.PAPER if on else Color("3b332f")); if on: Kit.line(self, r.grow(4), Kit.PAPER, 3.0)
			Kit.write(self, "PRESS..." if wait else name_, r.get_center().x, yy, Kit.fit(name_, 24, Kit.bold(), 140), Kit.PAPER if wait or not on else Kit.INK, Kit.bold(), 0)
			spots.append([r, func() -> void: cell = Vector2i(c, i), func() -> void: buttons("yes")])
	var r := Rect2(100, y + 28 + most * h, 420, 40); var on := cell.y == most; Kit.fill(self, r, Kit.PAPER if on else Color("3b332f")); if on: Kit.line(self, r.grow(4), Kit.PAPER, 3.0)
	Kit.write(self, "BACK TO THE FIRST BUTTONS", r.get_center().x, r.get_center().y, 23, Kit.INK if on else Kit.PAPER, Kit.bold(), 0); spots.append([r, func() -> void: cell = Vector2i(0, most), func() -> void: buttons("yes")])
	if not hears.is_empty(): help([["", "", "Press the new %s." % ("button on the controller" if hears[1] == 0 else "key")], ["", "ESC", "Leave it as it is"]])
	else: help([["A", "ENTER", "Change"], ["B", "ESC", "Back"], ["", "", "Two actions never share a button: they swap."]])

# ---- how to play. Everything about moves is read from moves/*.json.
var reach := 0          # how many rows can still be scrolled
func tabs() -> Array:
	var l := TABS.duplicate()
	for id: String in order: l.append(Kit.name_of(id)); l.append(Kit.name_of(id) + " COMBOS")
	return l
func how() -> void:
	var l := tabs(); var x := 70.0; var room := (W - 140.0) / l.size()
	for i in l.size():
		var r := Rect2(x + i * room, 28, room - 6, 48); var on := i == tab; Kit.fill(self, r, Kit.PAPER if on else Color("3b332f")); Kit.write(self, l[i], r.get_center().x, 53, Kit.fit(l[i], 25, Kit.big(), room - 40, 13), Kit.INK if on else Kit.PAPER, Kit.big(), 0)
		spots.append([r, func() -> void: pass, func() -> void: tab = i; scroll = 0; noise("page")])
	reach = 0
	if tab == 0: controls()
	elif tab == 1: rules()
	elif (tab - 2) % 2 == 0: moves(order[(tab - 2) / 2])
	else: combo_page(order[(tab - 2) / 2])
	scroll = mini(scroll, reach)
	help([["L1", "Q", ""], ["R1", "E", "Turn the page"], ["B", "ESC", "Back"]] + ([["", "UP / DOWN", "More"]] if reach > 0 else []))
func controls() -> void:
	Kit.write(self, "CONTROLLER", 520, 116, 21, Kit.GREY, Kit.bold(), 0); Kit.write(self, "KEYS, PLAYER 1", 740, 116, 21, Kit.GREY, Kit.bold(), 0); Kit.write(self, "KEYS, PLAYER 2", 1000, 116, 21, Kit.GREY, Kit.bold(), 0)
	var y := 158.0; var k1: Dictionary = Settings.of("keys1"); var k2: Dictionary = Settings.of("keys2")
	Kit.write(self, "Move, jump, crouch", 100, y, 25, Kit.PAPER, Kit.bold()); Kit.write(self, "stick or D-pad", 520, y, 23, Kit.PAPER, Kit.plain(), 0)
	for q: Array in [[k1, 740.0], [k2, 1000.0]]: var s := " ".join(["up", "left", "down", "right"].map(func(d: String) -> String: return Settings.key_name(q[0][d]))); Kit.write(self, s, q[1], y, Kit.fit(s, 23, Kit.bold(), 235, 14), Kit.PAPER, Kit.bold(), 0)
	var pairs := ACTIONS.map(func(a: Array) -> Array: return [a[1], [a[0]]]) + [["Super", ["H", "S"]], ["Outbreak", ["T", "D"]]]
	for q: Array in pairs:
		y += 54; draw_rect(Rect2(90, y - 27, 1040, 1), Color(Kit.GREY, 0.25)); Kit.write(self, q[0], 100, y, 25, Kit.PAPER, Kit.bold())
		for c in 3:
			var names_: Array = q[1].map(func(a: String) -> String: return Training.button(a, c > 0, maxi(0, c - 1))); var h := 36.0; var w := Training.coins(self, [0, names_, false], 0, 0, h, c > 0, false, true); Training.coins(self, [0, names_, false], [520.0, 740.0, 1000.0][c] - w * 0.5, y, h, c > 0)
	Kit.write(self, "Two people: a controller each is best. Many keyboards lose keys when two press at once.", 100, y + 62, 22, Kit.GREY, Kit.plain())
func rules() -> void:
	var y := 122.0
	for q: Array in RULES:
		Kit.write(self, q[0], 100, y, 27, Kit.SIDE[0], Kit.big()); var s: String = q[1]
		for a: Array in ACTIONS: s = s.replace("{%s}" % a[0], Training.button(a[0], with_keys))
		for l in Kit.lines(s, 24, Kit.plain(), W - 480): Kit.write(self, l, 370, y, 24, Kit.PAPER, Kit.plain()); y += 32
		y += 28
func moves(id: String) -> void:
	var d := Kit.file(id); var list_: Array = []; var own: Dictionary = d.get("moves", {})
	for k: String in own: if own[k].kind != "follow" and not own[k].input.press.is_empty(): list_.append(k)
	var half := ceili(list_.size() / 2.0); var cw := (W - 180.0) / 2.0; var h := minf(56.0, (H - 220.0) / half)
	Kit.write(self, "%s, %s   %d health" % [d.get("name", id), d.get("title", ""), d.get("health", 0)], 100, 112, 24, Kit.GREY, Kit.bold())
	for i in list_.size():
		var m: Dictionary = own[list_[i]]; var x := 100.0 + (cw + 10) * floorf(i / float(half)); var y := 156.0 + (i % half) * h; draw_rect(Rect2(x - 8, y + h * 0.5 - 1, cw - 20, 1), Color(Kit.GREY, 0.25))
		Training.coins(self, Training.press_of(own, list_[i], with_keys), x, y, 32, with_keys); Kit.write(self, str(m.name).trim_suffix(", grab"), x + 178, y, Kit.fit(str(m.name).trim_suffix(", grab"), 25, Kit.bold(), cw - 390), Kit.PAPER, Kit.bold())
		Kit.write(self, facts(own, list_[i]), x + cw - 34, y, 20, Kit.GREY, Kit.plain(), 1)
func facts(own: Dictionary, id: String) -> String:
	var m: Dictionary = own[id]; var n := 0; var out := []
	if m.state == ["air"]: out.append("in the air")
	for k: String in [id, id + "_hit"]: if own.has(k): for h: Dictionary in own[k].hits: n += int(h.damage)
	for p: Dictionary in m.projectiles: n += int(p.hit.damage)
	if not m.hits.is_empty() and m.hits[0].level == "low": out.append("low")
	if m.meter_cost > 0: out.append("%d bar%s" % [m.meter_cost / 1000, "" if m.meter_cost == 1000 else "s"])
	if n > 0: out.append(str(n))
	return ", ".join(out)
func combo_page(id: String) -> void:
	var d := Kit.file(id); var list_: Array = []; var last_ := ""
	for c: Dictionary in d.get("combos", []): if c.against != id and not c.name in last_: list_.append(c); last_ += c.name
	if list_.is_empty(): Kit.write(self, "No combos yet.", 100, 130, 25, Kit.GREY, Kit.plain()); return
	Kit.write(self, "Learn them one by one in the training room.", 100, 108, 22, Kit.GREY, Kit.plain()); var y := 146.0; var n := 0; reach = 0
	for i in range(scroll, list_.size()):
		var c: Dictionary = list_[i]; var h := 30.0; var x := 100.0; var need := 1
		for s: Array in c.steps:
			var w := Training.coins(self, Training.press_of(d.moves, s[0], with_keys), 0, 0, h, with_keys, false, true) + 13
			if x + w > W - 90: x = 100.0; need += 1
			x += w
		if y + 34 + need * 38 > H - 62: reach = scroll + 1; break
		Kit.write(self, "%d  %s" % [i + 1, c.name], 100, y, 26, Kit.SIDE[0], Kit.big()); Kit.write(self, "%d hits, %d damage" % [c.hits, c.damage] + ("   just press %s again and again" % Training.button("L", with_keys) if c.auto else ""), 340, y, 21, Kit.GREY, Kit.bold()); y += 37; x = 100.0
		for s: Array in c.steps:
			var q := Training.press_of(d.moves, s[0], with_keys); var w := Training.coins(self, q, 0, 0, h, with_keys, false, true) + 13
			if x + w > W - 90: x = 100.0; y += 38
			Training.coins(self, q, x, y, h, with_keys); x += w
		y += 48; n += 1
	reach = maxi(reach, scroll if n < list_.size() else 0)
