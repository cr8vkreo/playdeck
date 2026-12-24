extends Control
# The card that asks something: a party invite, a friend request, somebody who
# wants in, or the host taking the party into a game. Sits over every launcher
# page and takes all input while it is open.
signal picked(yes)

const Look = preload("look.gd")
const Mark = preload("mark.gd")
const HEADS := {party = "PARTY INVITE", friend = "FRIEND REQUEST", knock = "WANTS TO JOIN YOU", table = "GAME TIME", reader = "FEEDBACK BOX", quick = "QUICK PLAY   /   BETA"}
const SIGNS := {party = "party", friend = "friends", knock = "friends", table = "play", reader = "friends", quick = "wifi"}
var kind := ""
var who := ""
var line := ""
var names := []
var choice := 0
var wait := 0.0              # seconds until it closes, 0: it stays
var left := 0.0
var goes := false            # no answer means yes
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

func open(what: String, name_now: String, about: String, seconds := 30.0, labels := ["Accept", "Decline"], by_itself := false):
	kind = what
	who = name_now
	line = about
	wait = seconds
	left = seconds
	names = labels
	goes = by_itself
	choice = 0
	show_t = 0.0
	show()

func close():
	hide()
	kind = ""

func pick(i: int):
	# Ignore presses meant for whatever was on screen a moment ago.
	if show_t < 0.4: return
	picked.emit(i == 0)

func handle(e: InputEvent):
	if e.is_action_pressed("ui_left"): choice = 0
	elif e.is_action_pressed("ui_right"): choice = names.size() - 1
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
	if wait > 0.0:
		var before := left
		left = maxf(0.0, left - delta)
		if goes and before > 0.0 and left == 0.0: picked.emit(true)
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
	var head: String = HEADS.get(kind, "")
	var hw := bold.get_string_size(head, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
	Mark.paint(self, SIGNS.get(kind, "play"), Rect2(size.x/2.0 - hw/2.0 - 34, y + 36, 20, 20), Color(Look.accent, a))
	centre(head, x, y + 52, card.size.x, 17, Color(Look.accent, a), bold)
	var px := 54
	while px > 26 and display.get_string_size(who.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > card.size.x - 80: px -= 2
	centre(who.to_upper(), x, y + 116, card.size.x, px, Color(1, 1, 1, a), display)
	centre(line, x, y + 156, card.size.x, 20, Color(0.86, 0.94, 1, a), ThemeDB.fallback_font)
	if wait > 0.0:
		draw_rect(Rect2(x + 60, y + 184, 540, 5), Color(1, 1, 1, 0.16*a))
		draw_rect(Rect2(x + 60, y + 184, 540*left/wait, 5), Color(Look.accent, a))
	rects.clear()
	var w := 262.0
	var at := size.x/2.0 - (w*names.size() + 16.0*(names.size() - 1))/2.0
	for i in names.size():
		var r := Rect2(at, y + 226, w, 62)
		var pill := StyleBoxFlat.new()
		pill.set_corner_radius_all(31)
		pill.bg_color = Color(1, 1, 1, (0.97 if i == 0 else 0.17)*a)
		draw_style_box(pill, r)
		if i == choice:
			var ring := StyleBoxFlat.new()
			ring.draw_center = false
			ring.border_color = Color(1, 1, 1, (0.7 + 0.3*sin(t*5.0))*a)
			ring.set_border_width_all(3)
			ring.set_corner_radius_all(37)
			draw_style_box(ring, r.grow(6))
		var word: String = names[i] + ("   %d" % ceili(left) if goes and i == 0 else "")
		centre(word, r.position.x, r.position.y + 39, w, 22, Color(Look.ink if i == 0 else Color.WHITE, a), bold)
		rects.append(r)
		at += w + 16.0

func centre(s: String, x: float, y: float, w: float, px: int, col: Color, f: Font):
	draw_string(f, Vector2(x, y), s, HORIZONTAL_ALIGNMENT_CENTER, w, px, col)
