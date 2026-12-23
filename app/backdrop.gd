extends Control
# Background for the launcher. On the home screen: a turquoise gradient with
# slowly flowing white ribbons and the highlighted game's art glowing faintly
# behind it. On inner pages: pearl white with soft turquoise towers.
# Lives outside the library's rebuilt UI so its animation never restarts.
const TEAL := Color("13bfb2")
var t := 0.0
var still := false
var home := true
var art: Texture2D
var shown_art: Texture2D
var art_fade := 0.0
var motes := []

func _ready():
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 40:
		motes.append(Vector4(rng.randf()*1280, rng.randf()*800, rng.randf_range(1.5, 4.0), rng.randf_range(6, 18)))

func _process(delta: float):
	if not is_visible_in_tree(): return
	if art != shown_art:
		art_fade = move_toward(art_fade, 0.0, delta*4.0)
		if art_fade <= 0.0: shown_art = art
	else:
		art_fade = move_toward(art_fade, 1.0 if shown_art else 0.0, delta*2.0)
	if not still: t += delta
	queue_redraw()

func quad(a: Vector2, b: Vector2, c: Color, d: Color, vertical := true):
	if vertical:
		draw_polygon(PackedVector2Array([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)]), PackedColorArray([c, c, d, d]))
	else:
		draw_polygon(PackedVector2Array([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)]), PackedColorArray([c, d, d, c]))

func _draw():
	if home: draw_home()
	else: draw_page()

func draw_home():
	# Deep navy base with slow light ribbons; the highlighted game's art on
	# top, darkened towards the left and bottom so text stays readable.
	quad(Vector2(0, 0), Vector2(1280, 800), Color("10243a"), Color("05080f"))
	ribbons(Color(0.55, 0.8, 1.0))
	if shown_art and art_fade > 0.0:
		var ts = shown_art.get_size()
		var want = 1280.0/800.0
		var src = Rect2(0, (ts.y - ts.x/want)/2, ts.x, ts.x/want) if ts.x/ts.y < want else Rect2((ts.x - ts.y*want)/2, 0, ts.y*want, ts.y)
		var drift = Vector2(sin(t*0.05)*12.0, 0)
		draw_texture_rect_region(shown_art, Rect2(-20 + drift.x, -12, 1320, 824), src, Color(1, 1, 1, art_fade))
	quad(Vector2(0, 0), Vector2(1280, 800), Color(0.02, 0.03, 0.06, 0.85), Color(0.02, 0.03, 0.06, 0.05), false)
	quad(Vector2(0, 380), Vector2(1280, 800), Color(0.02, 0.03, 0.06, 0.0), Color(0.02, 0.03, 0.06, 0.9))
	quad(Vector2(0, 0), Vector2(1280, 120), Color(0.02, 0.03, 0.06, 0.6), Color(0.02, 0.03, 0.06, 0.0))

func ribbons(col: Color):
	for band in 2:
		var base := 520.0 + band*90.0
		for k in 14:
			var pts := PackedVector2Array()
			var off := k*0.055 + band*1.7
			for i in 65:
				var x := i*20.0
				var y := base + sin(x*0.0042 + t*0.32 + off)*(64.0 - band*16.0) + sin(x*0.011 - t*0.21 + off*2.0)*(18.0 + k*1.6)
				pts.append(Vector2(x, y))
			var a := (0.04 + 0.08*(1.0 - absf(k - 7)/7.0))*(1.0 - band*0.35)
			draw_polyline(pts, Color(col.r, col.g, col.b, a), 1.4, true)
	for m: Vector4 in motes:
		var y := fposmod(m.y - t*m.w, 860.0) - 30.0
		var x := m.x + sin(t*0.4 + m.y)*14.0
		draw_circle(Vector2(x, y), m.z*0.8, Color(col.r, col.g, col.b, 0.14*clampf(y/800.0, 0.0, 1.0)))

func draw_page():
	quad(Vector2(0, 0), Vector2(1280, 800), Color("142a40"), Color("070b14"))
	ribbons(Color(0.55, 0.8, 1.0))
