extends Control
# Who is talking: with names in the top left corner of the launcher, and as
# small faces on the outermost left edge over a game, where nothing else is.
const Look = preload("look.gd")
const Picture = preload("picture.gd")
var party
var covered := false           # the messages panel or a notice has the corner
var small := false
var shown := {}               # name -> {pic, level, a, me}
var bold := FontVariation.new()

func _ready():
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	bold.base_font = ThemeDB.fallback_font
	bold.variation_embolden = 0.7

func _process(delta: float):
	if not party or (not party.live() and shown.is_empty()): return
	var now := {}
	for t in party.talkers(): now[t[0]] = t
	for who in now:
		if not shown.has(who): shown[who] = {pic = now[who][1], level = 0.0, a = 0.0, me = now[who][3]}
		shown[who].level = now[who][2]
	for who in shown.keys():
		var s = shown[who]
		s.a = move_toward(s.a, 1.0 if now.has(who) else 0.0, delta * (9.0 if now.has(who) else 3.0))
		if s.a <= 0.0: shown.erase(who)
	queue_redraw()

func _draw():
	if covered: return
	if small:
		var at := size.y / 2.0 - (shown.size() - 1) * 15.0
		for who in shown:
			var a: float = shown[who].a * 0.9
			Picture.paint(self, Vector2(15, at), 10, shown[who].pic, who, a)
			draw_arc(Vector2(15, at), 11.0 + 2.0 * shown[who].level, 0, TAU, 28, Color(Color("3dffa0"), a), 2.5, true)
			at += 30.0
		return
	var y := 92.0
	for who in shown:
		var s = shown[who]
		var a: float = s.a
		var w := minf(bold.get_string_size(who, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x, 180.0)
		var box := StyleBoxFlat.new()
		box.bg_color = Color(Look.deep, 0.82 * a)
		box.set_corner_radius_all(17)
		box.border_color = Color(Color("3dffa0"), a * (0.35 + 0.65 * s.level))
		box.set_border_width_all(2)
		draw_style_box(box, Rect2(16, y, w + 78, 34))
		Picture.paint(self, Vector2(34, y + 17), 13, s.pic, who, a)
		draw_string(bold, Vector2(54, y + 23), who, HORIZONTAL_ALIGNMENT_LEFT, 180, 16, Color(1, 1, 1, a))
		for i in 3:
			var h := 4.0 + 14.0 * clampf(s.level * (1.5 - 0.35 * i), 0.0, 1.0)
			draw_rect(Rect2(64 + w + i * 7, y + 17 - h / 2, 4, h), Color(Color("3dffa0"), a))
		y += 40
