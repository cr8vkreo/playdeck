extends Control
# Letters for a controller: opens over a text field when it is pressed with a
# pad, and types into it. With a keyboard or on a phone nobody needs it.
signal closed
const Signs := preload("signs.gd")
const Look = preload("look.gd")
const PAGES := ["1234567890qwertyuiopasdfghjkl@zxcvbnm._-", "1234567890QWERTYUIOPASDFGHJKL@ZXCVBNM._-", "!?#$%&*+=/\\|()[]{}<>;:'\",~^`€£§°´¨¤¿¡±_-"]
const LAST := ["Shift", "?!#", "Space", "Delete", "Done"]
var edit: Control             # a LineEdit, or a TextEdit with its longest length as meta "most"
var page := 0
var at := 10
var hits := []
var bold := FontVariation.new()

func _ready():
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	bold.base_font = ThemeDB.fallback_font
	bold.variation_embolden = 0.8
	hide()

func open(field: Control):
	edit = field
	page = 0
	at = 10
	show()
	queue_redraw()

func close(finished := false):
	if not visible: return
	hide()
	var field := edit
	edit = null
	closed.emit()
	if finished and is_instance_valid(field) and field is LineEdit: field.text_submitted.emit(field.text)

func put(text: String):
	var most: int = edit.max_length if edit is LineEdit else edit.get_meta("most", 0)
	if most == 0 or edit.text.length() + text.length() <= most: becomes(edit.text + text)

func becomes(text: String):
	edit.text = text
	if edit is LineEdit:
		edit.caret_column = text.length()
		edit.text_changed.emit(text)
	else: edit.text_changed.emit()

func press(i: int):
	if not is_instance_valid(edit): return close()
	at = i
	if i < 40:
		put(PAGES[page][i])
		if page == 1 and i >= 10: page = 0
	else:
		match LAST[i - 40]:
			"Shift": page = 0 if page == 1 else 1
			"?!#": page = 0 if page == 2 else 2
			"Space": put(" ")
			"Delete": becomes(edit.text.left(-1))
			"Done": return close(true)
	queue_redraw()

func step(way: Vector2i):
	if at < 40:
		var x := posmod(at % 10 + way.x, 10)
		var y := at / 10 + way.y
		at = 40 + x / 2 if y > 3 or y < 0 else y * 10 + x
	elif way.y: at = (30 if way.y < 0 else 0) + (at - 40) * 2
	else: at = 40 + posmod(at - 40 + way.x, 5)
	queue_redraw()

# Everything but the mouse, which arrives below.
func handle(e: InputEvent) -> bool:
	if not visible or e is InputEventMouse or e is InputEventScreenTouch or e is InputEventScreenDrag: return false
	if not is_instance_valid(edit):
		close()
		return false
	# Somebody has a keyboard after all.
	if e is InputEventKey:
		if e.pressed: close()
		return false
	if not e.is_pressed(): return true
	if e is InputEventJoypadButton and e.button_index in [JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_START]:
		# A short cut leaves the marked letter where it is.
		var was := at
		press({JOY_BUTTON_X: 43, JOY_BUTTON_Y: 42, JOY_BUTTON_LEFT_SHOULDER: 40, JOY_BUTTON_START: 44}[e.button_index])
		at = was
	elif e.is_action_pressed("ui_left", true): step(Vector2i.LEFT)
	elif e.is_action_pressed("ui_right", true): step(Vector2i.RIGHT)
	elif e.is_action_pressed("ui_up", true): step(Vector2i.UP)
	elif e.is_action_pressed("ui_down", true): step(Vector2i.DOWN)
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
		var hit := false
		for i in hits.size():
			if hits[i].has_point(e.position):
				hit = true
				press(i)
				break
		if not hit: close()
	accept_event()

func round_box(c: Color, r: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(r)
	return s

func _draw():
	hits = []
	if not is_instance_valid(edit): return
	draw_rect(Rect2(Vector2.ZERO, size), Color(Look.dark.darkened(0.4), 0.55))
	var x := size.x / 2.0 - 450.0
	var y := size.y - 470.0
	draw_style_box(round_box(Color(Look.dark.lightened(0.05), 0.98), 26), Rect2(x - 30, y - 24, 960, 474))
	draw_style_box(round_box(Color(0, 0, 0, 0.4), 12), Rect2(x, y, 900, 58))
	var shown: String = "•".repeat(edit.text.length()) if edit is LineEdit and edit.secret else edit.text
	while shown.length() > 1 and bold.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x > 850: shown = shown.right(-1)
	draw_string(bold, Vector2(x + 20, y + 38), shown if shown != "" else edit.placeholder_text, HORIZONTAL_ALIGNMENT_LEFT, 860, 25, Color.WHITE if shown != "" else Look.muted)
	for i in 45:
		var r := Rect2(x + (i % 10) * 90, y + 74 + int(i / 10) * 66, 84, 60) if i < 40 else Rect2(x + (i - 40) * 180, y + 338, 174, 60)
		var on := i == at
		var lit := i == 40 and page == 1 or i == 41 and page == 2 or i == 44
		draw_style_box(round_box(Color(1, 1, 1, 0.95) if on else Color(Look.accent, 0.35) if lit else Color(1, 1, 1, 0.09), 12), r)
		var key: String = PAGES[page][i] if i < 40 else LAST[i - 40]
		var px := 27 if i < 40 else 20
		draw_string(bold, Vector2(r.position.x, r.position.y + 30 + px * 0.36), key, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, px, Look.ink if on else Color.WHITE)
		hits.append(r)
	draw_string(ThemeDB.fallback_font, Vector2(x, y + 428), Signs.word("Square  delete      Triangle  space      L1  shift      Options  done      Circle  close", true), HORIZONTAL_ALIGNMENT_CENTER, 900, 15, Look.muted)
