extends Control
# Add somebody by their friend code, from anywhere: over the launcher or over a
# game. Typed on a keyboard, pasted, or picked letter by letter on a pad.
signal closed
const Look = preload("look.gd")
const Link = preload("duel_link.gd")
var long := 8
var title := "ADD A FRIEND"
var hint := ""
var wrong := ""
const LAST := ["Paste", "Delete", "Close", "Send"]
var send: Callable           # code -> what became of it
var mine := ""
var typed := ""
var word := ""
var at := 0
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

func open(own: String):
	long = 8
	title = "ADD A FRIEND"
	hint = "Type a friend’s code. Your request reaches them anywhere."
	wrong = "A friend code has 8 letters and numbers."
	begin(own)

# The same letters for another code: 12 of them, from the player's own device.
func open_move():
	long = 12
	title = "YOUR ACCOUNT"
	hint = "Type the code that your other device shows."
	wrong = "The code has 12 letters and numbers."
	begin("")

func begin(own: String):
	mine = own
	typed = ""
	word = ""
	at = 0
	show()
	queue_redraw()

func close():
	if not visible: return
	hide()
	closed.emit()

func add(letters: String):
	for c in Link.clean(letters):
		if typed.length() < long and c in Link.ALPHABET: typed += c
	word = ""
	if typed.length() == long: at = 35

func press(i: int):
	at = i
	if i < 32: add(Link.ALPHABET[i])
	else:
		match LAST[i - 32]:
			"Paste":
				typed = ""
				add(DisplayServer.clipboard_get().left(40))
				if typed.length() < long: word = "There is no code to paste."
			"Delete": typed = typed.left(-1)
			"Close": return close()
			"Send": enter()
	queue_redraw()

func enter():
	if typed.length() < long:
		word = wrong
		return
	word = send.call(typed)
	typed = ""

func step(way: Vector2i):
	if at < 32:
		var x := at % 8
		var y := at / 8 + way.y
		x = posmod(x + way.x, 8)
		at = 32 + x / 2 if y > 3 or y < 0 else y * 8 + x
	elif way.y: at = (24 if way.y < 0 else 0) + (at - 32) * 2
	else: at = 32 + posmod(at - 32 + way.x, 4)
	queue_redraw()

# Everything but the mouse, which arrives below.
func handle(e: InputEvent) -> bool:
	if not visible or e is InputEventMouse or e is InputEventScreenTouch or e is InputEventScreenDrag: return false
	if not e.is_pressed(): return true
	if e is InputEventKey:
		if e.keycode == KEY_V and e.is_command_or_control_pressed(): press(32)
		elif e.keycode == KEY_BACKSPACE: press(33)
		elif e.keycode == KEY_ESCAPE: close()
		elif e.keycode in [KEY_ENTER, KEY_KP_ENTER]:
			if not e.echo: press(35 if typed.length() == long else at)
		elif e.keycode in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN]: step({KEY_LEFT: Vector2i.LEFT, KEY_RIGHT: Vector2i.RIGHT, KEY_UP: Vector2i.UP, KEY_DOWN: Vector2i.DOWN}[e.keycode])
		elif e.unicode > 32 and not e.echo: add(char(e.unicode))
		queue_redraw()
		return true
	if e is InputEventJoypadButton and e.button_index == JOY_BUTTON_X: press(33)
	elif e is InputEventJoypadButton and e.button_index == JOY_BUTTON_START: press(35)
	elif e.is_action_pressed("ui_left"): step(Vector2i.LEFT)
	elif e.is_action_pressed("ui_right"): step(Vector2i.RIGHT)
	elif e.is_action_pressed("ui_up"): step(Vector2i.UP)
	elif e.is_action_pressed("ui_down"): step(Vector2i.DOWN)
	elif e.is_action_pressed("ui_accept"): press(at)
	elif e.is_action_pressed("ui_cancel"): close()
	return true

func _gui_input(e):
	if e is InputEventMouseMotion:
		for i in hits.size():
			if hits[i].has_point(e.position) and at != i:
				at = i
				queue_redraw()
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		for i in hits.size():
			if hits[i].has_point(e.position):
				press(i)
				break
	accept_event()

func _process(delta: float):
	if not visible: return
	t += delta
	if fmod(t, 0.5) < delta: queue_redraw()

func round_box(c: Color, r: int, edge := Color.TRANSPARENT) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(r)
	if edge.a > 0.0:
		s.set_border_width_all(2)
		s.border_color = edge
	return s

func _draw():
	hits = []
	draw_rect(Rect2(Vector2.ZERO, size), Color(Look.dark.darkened(0.4), 0.9))
	var x := size.x / 2.0 - 340.0
	var y := size.y / 2.0 - 320.0
	draw_style_box(round_box(Look.dark.lightened(0.05), 26, Color(1, 1, 1, 0.1)), Rect2(x - 40, y - 24, 760, 672))
	draw_string(display, Vector2(x, y + 44), title, HORIZONTAL_ALIGNMENT_LEFT, 420, 40, Color.WHITE)
	if mine != "": draw_string(ThemeDB.fallback_font, Vector2(x + 420, y + 24), "Your code", HORIZONTAL_ALIGNMENT_RIGHT, 260, 15, Look.muted)
	draw_string(bold, Vector2(x + 420, y + 50), mine, HORIZONTAL_ALIGNMENT_RIGHT, 260, 24, Look.accent)
	draw_string(ThemeDB.fallback_font, Vector2(x, y + 84), word if word != "" else hint, HORIZONTAL_ALIGNMENT_LEFT, 680, 18, Look.accent if word != "" else Look.muted)
	var wide := 74.0 if long == 8 else 49.0
	for i in long:
		var r := Rect2(x + i * (wide + (8 if long == 8 else 5)) + (22 if long == 8 else 16) * int(i / 4), y + 106, wide, 88)
		var here := i == typed.length()
		draw_style_box(round_box(Color(0, 0, 0, 0.35), 12, Look.accent if here else Color(1, 1, 1, 0.16)), r)
		if i < typed.length(): draw_string(bold, Vector2(r.position.x, r.position.y + 61), typed[i], HORIZONTAL_ALIGNMENT_CENTER, wide, 48 if long == 8 else 38, Color.WHITE)
		elif here and fmod(t, 1.0) < 0.5: draw_rect(Rect2(r.position + Vector2(wide / 2.0 - 13, 66), Vector2(26, 4)), Look.accent)
	for i in 36:
		var r := Rect2(x + (i % 8) * 86, y + 218 + int(i / 8) * 80, 78, 72) if i < 32 else Rect2(x + (i - 32) * 172, y + 548, 164, 72)
		var on := i == at
		var main := i == 35 and typed.length() == long
		draw_style_box(round_box(Color(1, 1, 1, 0.95) if on else Color(Look.accent, 0.4) if main else Color(1, 1, 1, 0.08), 14), r)
		var key: String = Link.ALPHABET[i] if i < 32 else LAST[i - 32]
		var px := 32 if i < 32 else 22
		draw_string(bold, Vector2(r.position.x, r.position.y + 36 + px * 0.36), key, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, px, Look.ink if on else Color.WHITE)
		hits.append(r)
