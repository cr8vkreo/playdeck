extends Control
# Room code entry: six big boxes. Type or paste with a keyboard; on a pad,
# up and down change a letter and left and right move along; on a touch
# screen, tap the top or bottom of a box. Confirm joins.
signal submitted

const Look = preload("look.gd")
const LETTERS := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
const COUNT := 6
var text := ""             # one character per box, space when empty
var at := 0
var font := FontVariation.new()
var held := 0
var repeat := 0.0

func _init(value := ""):
	text = value.left(COUNT).rpad(COUNT)
	font.base_font = preload("Display.ttf")
	focus_mode = FOCUS_ALL
	mouse_default_cursor_shape = CURSOR_IBEAM
	focus_entered.connect(queue_redraw)
	focus_exited.connect(func ():
		held = 0
		queue_redraw())

func put(s: String):
	for c in s.to_upper():
		if not c in LETTERS or at >= COUNT: continue
		text[at] = c
		at += 1
	at = mini(at, COUNT - 1) if text.strip_edges().length() < COUNT else COUNT - 1
	queue_redraw()

func spin(step: int):
	var i := LETTERS.find(text[at])
	text[at] = LETTERS[(0 if step > 0 else LETTERS.length() - 1) if i < 0 else posmod(i + step, LETTERS.length())]
	queue_redraw()

func complete() -> bool:
	return not " " in text

func _gui_input(e):
	var used := true
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		grab_focus()
		at = clampi(int(e.position.x/(size.x/COUNT)), 0, COUNT - 1)
		if e.position.y < size.y*0.28: spin(1)
		elif e.position.y > size.y*0.72: spin(-1)
	elif e is InputEventKey and e.pressed and e.is_command_or_control_pressed():
		if e.keycode == KEY_V:
			at = 0
			text = "".rpad(COUNT)
			put(DisplayServer.clipboard_get())
		else: used = false
	elif e is InputEventKey and e.pressed and e.keycode == KEY_BACKSPACE:
		if text[at] == " " and at > 0: at -= 1
		text[at] = " "
	elif e is InputEventKey and e.pressed and e.unicode > 32: put(char(e.unicode))
	elif e.is_action_pressed("ui_up", true) or e.is_action_pressed("ui_down", true):
		var step := 1 if e.is_action_pressed("ui_up", true) else -1
		if not (e is InputEventJoypadMotion and held == step): spin(step)
		if not e is InputEventKey:
			held = step
			repeat = 0.4
	elif e.is_action_pressed("ui_left") and at > 0: at -= 1
	elif e.is_action_pressed("ui_right") and at < COUNT - 1: at += 1
	elif e.is_action_pressed("ui_accept"):
		if complete(): submitted.emit()
		elif at < COUNT - 1: at += 1
	else: used = false
	if used: accept_event()
	queue_redraw()

func _process(delta: float):
	if held == 0: return
	if not Input.is_action_pressed("ui_up" if held > 0 else "ui_down"):
		held = 0
		return
	repeat -= delta
	if repeat <= 0.0:
		spin(held)
		repeat = 0.09

func _draw():
	var step := size.x/COUNT
	for i in COUNT:
		var r := Rect2(i*step + 3, 0, step - 6, size.y)
		var here := has_focus() and i == at
		var box := StyleBoxFlat.new()
		box.bg_color = Color(Look.dark, 0.6 if here else 0.4)
		box.border_color = Color.WHITE if here else Look.line
		box.set_border_width_all(3 if here else 2)
		box.set_corner_radius_all(12)
		draw_style_box(box, r)
		draw_string(font, Vector2(r.position.x, size.y*0.5 + 14), text[i] if text[i] != " " else "–", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 38, Color.WHITE if text[i] != " " else Color(1, 1, 1, 0.3))
		var mid := r.get_center().x
		var tone := Color(Look.accent, 1.0 if here else 0.45)
		draw_colored_polygon(PackedVector2Array([Vector2(mid - 7, 16), Vector2(mid + 7, 16), Vector2(mid, 8)]), tone)
		draw_colored_polygon(PackedVector2Array([Vector2(mid - 7, size.y - 16), Vector2(mid + 7, size.y - 16), Vector2(mid, size.y - 8)]), tone)
