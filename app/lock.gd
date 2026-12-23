extends Control
# A PIN in front of the launcher, for a computer several people use. It lives
# on this device only. It keeps people out of the launcher, not out of the
# files behind it, and the page where it is set says so.
signal opened
signal chosen(word)           # the PIN was set, taken off or left as it was
const Look = preload("look.gd")
const Picture = preload("picture.gd")
const FILE := "user://lock.cfg"
const ROUNDS := 20000
const KEYS := ["1", "2", "3", "4", "5", "6", "7", "8", "9", "del", "0", "ok"]
var mode := "open"            # "open", "new", "again", "off"
var typed := ""
var first := ""
var at := 4
var word := ""
var who := ""
var pic := ""
var shake := 0.0
var t := 0.0
var hits := []
var bold := FontVariation.new()
var display := FontVariation.new()

func _ready():
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	bold.base_font = ThemeDB.fallback_font
	bold.variation_embolden = 0.8
	display.base_font = preload("Display.ttf")
	hide()

# ---- The PIN itself --------------------------------------------------------

static func there() -> bool:
	return FileAccess.file_exists(FILE)

static func stretch(pin_text: String, salt: String, rounds: int) -> String:
	var hmac := Crypto.new()
	var key := pin_text.to_utf8_buffer()
	var block := salt.to_utf8_buffer()
	for i in rounds: block = hmac.hmac_digest(HashingContext.HASH_SHA256, key, block)
	return block.hex_encode()

static func write(cfg: ConfigFile):
	cfg.save(FILE)
	if OS.get_name() in ["Linux", "macOS"]: FileAccess.set_unix_permissions(FILE, 384)

static func store(pin_text: String):
	var cfg := ConfigFile.new()
	var salt := Crypto.new().generate_random_bytes(16).hex_encode()
	cfg.set_value("lock", "salt", salt)
	cfg.set_value("lock", "rounds", ROUNDS)
	cfg.set_value("lock", "hash", stretch(pin_text, salt, ROUNDS))
	write(cfg)

# Seconds until the next try may be made.
static func pause() -> int:
	var cfg := ConfigFile.new()
	if cfg.load(FILE) != OK: return 0
	var now := int(Time.get_unix_time_from_system())
	return clampi(int(cfg.get_value("lock", "until", 0)) - now, 0, 900)

static func right(pin_text: String) -> bool:
	var cfg := ConfigFile.new()
	# A file that cannot be read must not shut its owner out.
	if cfg.load(FILE) != OK or not cfg.get_value("lock", "hash") is String: return true
	if pause() > 0: return false
	var good: bool = stretch(pin_text, cfg.get_value("lock", "salt", ""), clampi(cfg.get_value("lock", "rounds", ROUNDS), 1, 200000)) == cfg.get_value("lock", "hash")
	var fails: int = 0 if good else int(cfg.get_value("lock", "fails", 0)) + 1
	cfg.set_value("lock", "fails", fails)
	cfg.set_value("lock", "until", int(Time.get_unix_time_from_system()) + mini(30 << mini(fails - 5, 5), 900) if fails >= 5 else 0)
	write(cfg)
	return good

# ---- The page --------------------------------------------------------------

func ask(what: String, name_now: String, picture: String):
	mode = what
	who = name_now
	pic = picture
	typed = ""
	first = ""
	word = ""
	at = 4
	show()
	queue_redraw()

func press(key: String):
	shake = 0.0
	match key:
		"del":
			if typed == "" and mode != "open": return finish("")
			typed = typed.left(-1)
		"ok": enter()
		_:
			if typed.length() < 8: typed += key
	queue_redraw()

func enter():
	if mode != "again" and typed.length() < 4: return no("At least four digits.")
	match mode:
		"new":
			first = typed
			typed = ""
			mode = "again"
			word = ""
		"again":
			if typed != first:
				mode = "new"
				return no("Those were not the same. Start again.")
			store(typed)
			finish("The PIN is on. CR8V Station asks for it when it starts.")
		_:
			if pause() > 0: return no("")
			if not right(typed): return no("That is not it.")
			if mode == "off":
				DirAccess.remove_absolute(FILE)
				finish("The PIN is off.")
			else:
				hide()
				typed = ""
				opened.emit()

func no(why: String):
	typed = ""
	word = why
	shake = 1.0
	queue_redraw()

func finish(result: String):
	typed = ""
	first = ""
	hide()
	chosen.emit(result)

# Everything but the mouse, which arrives below.
func handle(e: InputEvent) -> bool:
	if not visible or e is InputEventMouse or e is InputEventScreenTouch or e is InputEventScreenDrag: return false
	if not e.is_pressed(): return true
	if e is InputEventKey:
		var digit: String = char(e.unicode) if e.unicode >= 48 and e.unicode <= 57 else ""
		if digit != "" and not e.echo:
			press(digit)
			return true
		if e.keycode == KEY_BACKSPACE:
			press("del")
			return true
		if e.keycode in [KEY_ENTER, KEY_KP_ENTER] and not e.echo:
			press("ok")
			return true
	if e.is_action_pressed("ui_left"): at = at - 1 if at % 3 else at + 2
	elif e.is_action_pressed("ui_right"): at = at + 1 if at % 3 < 2 else at - 2
	elif e.is_action_pressed("ui_up"): at = posmod(at - 3, 12)
	elif e.is_action_pressed("ui_down"): at = posmod(at + 3, 12)
	elif e.is_action_pressed("ui_accept") and not e is InputEventKey: press(KEYS[at])
	elif e.is_action_pressed("ui_cancel"): press("del")
	queue_redraw()
	return true

func _gui_input(e):
	if e is InputEventMouseMotion:
		for i in hits.size():
			if hits[i].has_point(e.position) and at != i:
				at = i
				queue_redraw()
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		for i in hits.size():
			if hits[i].has_point(e.position): press(KEYS[i])
	accept_event()

func _process(delta: float):
	if not visible: return
	t += delta
	if shake > 0.0:
		shake = move_toward(shake, 0.0, delta * 2.5)
		queue_redraw()
	elif fmod(t, 0.5) < delta: queue_redraw()

func round_box(c: Color, r: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(r)
	return s

func _draw():
	hits = []
	draw_rect(Rect2(Vector2.ZERO, size), Look.dark.darkened(0.25))
	var lit := Color(Look.accent, 0.1)
	var end := Color(Look.accent, 0.0)
	draw_polygon([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)], [lit, lit, end, end])
	var mid := size.x / 2.0
	var y := size.y / 2.0 - 330.0
	Picture.paint(self, Vector2(mid, y + 52), 44, pic, who)
	centre(who, y + 128, 26, Color.WHITE, bold)
	var line: String = {"open": "Enter your PIN", "new": "Pick a PIN, 4 to 8 digits", "again": "The same again", "off": "Enter your PIN to take it off"}[mode]
	var left := pause() if mode in ["open", "off"] else 0
	if left > 0: line = "Too many tries. Wait %d seconds." % left
	elif word != "": line = word
	centre(line, y + 162, 19, Color("ff9aa2") if left > 0 or word != "" else Look.muted, ThemeDB.fallback_font)
	var many := maxi(4, typed.length())
	for i in many:
		var p := Vector2(mid + (i - (many - 1) / 2.0) * 30.0 + sin(shake * 40.0) * 10.0 * shake, y + 196)
		if i < typed.length(): draw_circle(p, 8, Look.accent)
		else: draw_arc(p, 8, 0, TAU, 24, Color(1, 1, 1, 0.4), 2.0, true)
	for i in 12:
		var r := Rect2(mid - 165 + (i % 3) * 112, y + 232 + int(i / 3) * 82, 106, 74)
		var on := i == at
		draw_style_box(round_box(Color(1, 1, 1, 0.95) if on else Color(1, 1, 1, 0.09), 18), r)
		var key: String = {"del": "Delete" if typed != "" or mode == "open" else "Cancel", "ok": "OK"}.get(KEYS[i], KEYS[i])
		var px := 34 if key.length() == 1 else 20
		draw_string(bold, Vector2(r.position.x, r.position.y + 37 + px * 0.36), key, HORIZONTAL_ALIGNMENT_CENTER, 106, px, Look.ink if on else Color.WHITE)
		hits.append(r)
	if mode == "open":
		centre("Forgot it? Close CR8V Station and delete lock.cfg in its data folder:", y + 604, 15, Look.muted, ThemeDB.fallback_font)
		centre(OS.get_user_data_dir(), y + 626, 14, Look.muted, ThemeDB.fallback_font)

func centre(s: String, y: float, px: int, col: Color, f: Font):
	draw_string(f, Vector2(0, y), s, HORIZONTAL_ALIGNMENT_CENTER, size.x, px, col)
