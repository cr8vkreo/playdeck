extends Control
# The pop-up for friend fights: "X wants to fight" with Accept and Decline,
# or "Waiting for X" with Cancel. Sits over every launcher page and takes
# all input while it is open.
signal picked(yes)

const Look = preload("look.gd")
const WAIT := 30.0
var asking := false
var friending := false        # a friend request rather than a fight
var kind := ""               # "party" for a party invite
var friend := ""
var game := ""
var choice := 0
var left := 0.0
var t := 0.0
var show_t := 0.0
var rects := []
var bold := FontVariation.new()
var display := FontVariation.new()

func _ready():
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	bold.base_font = ThemeDB.fallback_font
	bold.variation_embolden = 0.8
	display.base_font = preload("Display.ttf")
	display.spacing_glyph = 1
	hide()

func open(ask: bool, who: String, title: String, friendly := false):
	friending = friendly
	asking = ask
	friend = who
	game = title
	choice = 0
	left = WAIT
	show_t = 0.0
	show()

func labels() -> Array:
	return ["Accept", "Decline"] if asking else ["Cancel"]

func pick(i: int):
	# Ignore presses meant for whatever was on screen a moment ago.
	if show_t < 0.4: return
	picked.emit(asking and i == 0)

func handle(e: InputEvent):
	if e.is_action_pressed("ui_left"): choice = 0
	elif e.is_action_pressed("ui_right"): choice = labels().size() - 1
	elif e.is_action_pressed("ui_accept"): pick(choice)
	elif e.is_action_pressed("ui_cancel"): pick(1)

func _gui_input(e):
	if e is InputEventMouseMotion:
		for i in rects.size():
			if rects[i].has_point(e.position): choice = i
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		for i in rects.size():
			if rects[i].has_point(e.position): pick(i)
	accept_event()

func _process(delta: float):
	if not visible: return
	t += delta
	show_t += delta
	if not friending: left = maxf(0.0, left - delta)
	queue_redraw()

func _draw():
	var a := clampf(show_t/0.2, 0.0, 1.0)
	var rise := 1.0 - ease(clampf(show_t/0.35, 0.0, 1.0), 0.25)
	draw_rect(Rect2(Vector2.ZERO, size), Color(Look.dark, 0.72*a))
	var card := Rect2(size/2.0 - Vector2(330, 165) + Vector2(0, 90.0*rise), Vector2(660, 330))
	var box := StyleBoxFlat.new()
	box.bg_color = Color(Look.deep, 0.98*a)
	box.border_color = Color(Look.accent, (0.65 + 0.35*sin(t*4.0))*a)
	box.set_border_width_all(3)
	box.set_corner_radius_all(26)
	box.shadow_color = Color(Look.dark, 0.5*a)
	box.shadow_size = 36
	draw_style_box(box, card)
	var x := card.position.x
	var y := card.position.y
	centre("PARTY INVITE" if kind == "party" else "FRIEND REQUEST" if friending else "FIGHT INVITE" if asking else "CHALLENGE SENT", x, y + 52, card.size.x, 17, Color(Look.accent, a), bold)
	var px := 54
	while px > 26 and display.get_string_size(friend.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > card.size.x - 80: px -= 2
	centre(friend.to_upper(), x, y + 116, card.size.x, px, Color(1, 1, 1, a), display)
	centre("wants you in   ·   " + game if kind == "party" else "wants to be friends" if friending else ("wants to fight you in " if asking else "Waiting for an answer   ·   ") + game, x, y + 156, card.size.x, 20, Color(0.86, 0.94, 1, a), ThemeDB.fallback_font)
	# Time left.
	if not friending: draw_rect(Rect2(x + 60, y + 184, 540, 5), Color(1, 1, 1, 0.16*a))
	if not friending: draw_rect(Rect2(x + 60, y + 184, 540*left/WAIT, 5), Color(Look.accent, a))
	rects.clear()
	var names := labels()
	var w := 262.0
	var at := size.x/2.0 - (w*names.size() + 16.0*(names.size() - 1))/2.0
	for i in names.size():
		var r := Rect2(at, y + 226, w, 62)
		var pill := StyleBoxFlat.new()
		pill.set_corner_radius_all(31)
		var main: bool = asking and i == 0
		pill.bg_color = Color(1, 1, 1, (0.97 if main else 0.17)*a)
		draw_style_box(pill, r)
		if i == choice:
			var ring := StyleBoxFlat.new()
			ring.draw_center = false
			ring.border_color = Color(1, 1, 1, (0.7 + 0.3*sin(t*5.0))*a)
			ring.set_border_width_all(3)
			ring.set_corner_radius_all(37)
			draw_style_box(ring, r.grow(6))
		centre(names[i], r.position.x, r.position.y + 39, w, 22, Color(Look.ink if main else Color.WHITE, a), bold)
		rects.append(r)
		at += w + 16.0

func centre(s: String, x: float, y: float, w: float, px: int, col: Color, f: Font):
	draw_string(f, Vector2(x, y), s, HORIZONTAL_ALIGNMENT_CENTER, w, px, col)
