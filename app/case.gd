extends Control
# Front of one game case, drawn once into a texture that the home screen
# bends and moves in 3D. Laid out for 360 x 500.
const SIZE := Vector2(360, 500)
var tile := {}
var display := FontVariation.new()

func _init(info: Dictionary):
	tile = info
	size = SIZE
	display.base_font = preload("Display.ttf")
	display.spacing_glyph = 1
	if not tile.get("cover"):
		var icon = preload("mark.gd").new(tile.get("icon", "games"), Color.WHITE)
		icon.position = Vector2(105, 165)
		icon.size = Vector2(150, 150)
		add_child(icon)

func shade(r: Rect2, top: Color, low: Color):
	draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray([top, top, low, low]))

func _draw():
	var shell := StyleBoxFlat.new()
	shell.bg_color = Color("0a1020")
	shell.set_corner_radius_all(10)
	draw_style_box(shell, Rect2(Vector2.ZERO, SIZE))
	var face := Rect2(8, 58, 344, 434)
	var tex: Texture2D = tile.get("cover")
	if tex:
		var ts := tex.get_size()
		var want := face.size.x/face.size.y
		var src := Rect2((ts.x - ts.y*want)/2, 0, ts.y*want, ts.y) if ts.x/ts.y > want else Rect2(0, (ts.y - ts.x/want)/2, ts.x, ts.x/want)
		draw_texture_rect_region(tex, face, src)
		shade(Rect2(8, 330, 344, 162), Color(0, 0.02, 0.1, 0), Color(0, 0.02, 0.1, 0.92))
	else:
		shade(face, Color("1f8fe6"), Color("06318f"))
		draw_circle(face.get_center() - Vector2(0, 35), 128, Color(1, 1, 1, 0.09), true, -1.0, true)
		draw_circle(face.get_center() - Vector2(0, 35), 128, Color(1, 1, 1, 0.4), false, 2.0, true)
	# Brand band across the top, as on early-2000s console cases.
	var logo: Texture2D = preload("logo_white.png")
	draw_texture_rect(logo, Rect2(18, 13, 54, 54.0*logo.get_height()/logo.get_width()), false)
	draw_string(display, Vector2(160, 42), "CR8V GAMES", HORIZONTAL_ALIGNMENT_RIGHT, 182, 25, Color.WHITE)
	draw_rect(Rect2(8, 54, 344, 4), Color("35b6ff"))
	var title := str(tile.title).to_upper()
	var px := 52
	while px > 20 and display.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > 312: px -= 2
	draw_string(display, Vector2(24, 470), title, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color.WHITE)
	if tile.get("badge", "") != "":
		var tag := StyleBoxFlat.new()
		tag.bg_color = Color.WHITE
		tag.set_corner_radius_all(15)
		draw_style_box(tag, Rect2(264, 74, 74, 30))
		draw_string(display, Vector2(264, 96), "NEW", HORIZONTAL_ALIGNMENT_CENTER, 74, 20, Color("0047b3"))
