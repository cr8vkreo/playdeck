extends Control
# The quick bar over a game: one thin line at the top edge. Mute, silence
# somebody, write, see friends, leave. The game goes on behind it and it goes
# away by itself.
const Look = preload("look.gd")
const Picture = preload("picture.gd")
const Mark = preload("mark.gd")
const STAY := 6.0
const SPOT := 46.0
var items_for: Callable      # -> [{icon or pic, name, word, act, on, peer, bad, wide}]
var level_for: Callable
var showing := false
var items := []
var at := 0
var idle := 0.0
var open_t := 0.0
var t := 0.0
var hits := []
var bold := FontVariation.new()

func _ready():
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	bold.base_font = ThemeDB.fallback_font
	bold.variation_embolden = 0.7

func open():
	items = items_for.call()
	at = 0
	idle = 0.0
	showing = true

func close(): showing = false

func press(i: int):
	at = i
	idle = 0.0
	items[i].act.call()
	if showing: items = items_for.call()
	at = clampi(at, 0, items.size() - 1)

# True when the event was for this. The sticks stay with the game.
func handle(e: InputEvent) -> bool:
	if not showing or not e.is_pressed() or e is InputEventJoypadMotion: return false
	if e is InputEventMouseButton or e is InputEventScreenTouch:
		if e is InputEventMouseButton and e.button_index != MOUSE_BUTTON_LEFT: return false
		var p: Vector2 = get_viewport_transform().affine_inverse() * e.position if e is InputEventScreenTouch else e.position
		for i in hits.size():
			if hits[i].has_point(p):
				press(i)
				return true
		return false
	idle = 0.0
	if e.is_action_pressed("ui_left", true): at = posmod(at - 1, items.size())
	elif e.is_action_pressed("ui_right", true): at = posmod(at + 1, items.size())
	elif e.is_action_pressed("ui_accept"): press(at)
	elif e.is_action_pressed("ui_cancel"): close()
	else: return false
	return true

func _process(delta: float):
	open_t = move_toward(open_t, 1.0 if showing else 0.0, delta*7.0)
	if open_t <= 0.0:
		if not hits.is_empty():
			hits = []
			queue_redraw()
		return
	t += delta
	idle += delta
	if idle > STAY: close()
	if showing: items = items_for.call()
	at = clampi(at, 0, maxi(0, items.size() - 1))
	queue_redraw()

func flat(c: Color, r: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(r)
	return s

func _draw():
	hits = []
	if open_t <= 0.0 or items.is_empty(): return
	var a := ease(open_t, 0.5)
	var wide := 12.0
	for it in items: wide += width(it) + 4.0
	var x := (size.x - wide)/2.0
	var y := 6.0 - (1.0 - a)*56.0
	draw_style_box(flat(Color(Look.deep.darkened(0.2), 0.86*a), 25), Rect2(x, y, wide, 50))
	x += 8.0
	for i in items.size():
		var it: Dictionary = items[i]
		var w := width(it)
		var r := Rect2(x, y + 4, w, 42)
		var on := i == at
		if on: draw_style_box(flat(Color(1, 1, 1, 0.95*a), 21), r)
		var ink := Color(Look.ink if on else Color.WHITE, a)
		if it.get("bad", false): ink = Color(Color("d8243a") if on else Color("ff7d86"), a)
		if it.has("pic"):
			var c := r.get_center()
			Picture.paint(self, c, 16, it.pic, it.name, a*(0.4 if it.get("bad", false) else 1.0))
			var v: float = level_for.call(it.peer)
			if v > 0.03: draw_arc(c, 18.0 + v*2.0, 0, TAU, 32, Color(Color("3dffa0"), a), 3.0, true)
			if it.get("bad", false): Mark.paint(self, "mic_off", Rect2(c + Vector2(3, 3), Vector2(15, 15)), ink)
		else:
			Mark.paint(self, it.icon, Rect2(r.position.x + 12, y + 14, 22, 22), ink)
			if it.get("wide", "") != "": draw_string(bold, Vector2(r.position.x + 42, y + 31), it.wide, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, ink)
		hits.append(r)
		x += w + 4.0
	# What the chosen one does.
	var word: String = items[at].name + ("   ·   " + items[at].word if items[at].get("word", "") != "" else "")
	var tw := bold.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 28.0
	draw_style_box(flat(Color(Look.deep.darkened(0.2), 0.8*a), 13), Rect2((size.x - tw)/2.0, y + 54, tw, 26))
	draw_string(bold, Vector2((size.x - tw)/2.0, y + 72), word, HORIZONTAL_ALIGNMENT_CENTER, tw, 14, Color(1, 1, 1, a))

func width(it: Dictionary) -> float:
	return SPOT + (bold.get_string_size(it.wide, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 10.0 if it.get("wide", "") != "" else 0.0)
