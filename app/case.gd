extends Control
# Front of one game case, drawn once into a texture that the home screen
# bends and moves in 3D: a dark plastic shell with its hinge on the left, the
# printed sleeve behind the clear front and the band of the station on top,
# the way games stood on a shelf around 2002. Laid out for 360 x 500.
const Look = preload("look.gd")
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
		icon.position = Vector2(112, 165)
		icon.size = Vector2(150, 150)
		add_child(icon)

func shade(r: Rect2, top: Color, low: Color):
	draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray([top, top, low, low]))

func _draw():
	var shell := StyleBoxFlat.new()
	shell.bg_color = Color("0b0d13")
	shell.set_corner_radius_all(9)
	draw_style_box(shell, Rect2(Vector2.ZERO, SIZE))
	# The hinge: rounded plastic, brighter along its ridge.
	for k in 14:
		var u := k/13.0
		draw_rect(Rect2(3 + k, 4, 1.2, 492), Color(1, 1, 1, 0.03 + 0.22*exp(-pow((u - 0.36)*4.4, 2.0))))
	draw_rect(Rect2(17.5, 4, 1.6, 492), Color(0, 0, 0, 0.8))
	var sleeve := Rect2(20, 6, 334, 488)
	var face := Rect2(20, 52, 334, 442)
	var tex: Texture2D = tile.get("cover")
	if tex:
		var ts := tex.get_size()
		var want := face.size.x/face.size.y
		var src := Rect2((ts.x - ts.y*want)/2, 0, ts.y*want, ts.y) if ts.x/ts.y > want else Rect2(0, (ts.y - ts.x/want)/2, ts.x, ts.x/want)
		draw_texture_rect_region(tex, face, src)
	else:
		shade(face, Color("1f8fe6"), Color("06318f"))
		draw_circle(face.get_center() - Vector2(0, 35), 128, Color(1, 1, 1, 0.09), true, -1.0, true)
		draw_circle(face.get_center() - Vector2(0, 35), 128, Color(1, 1, 1, 0.4), false, 2.0, true)
	if not tile.get("titled", false):
		shade(Rect2(20, 330, 334, 164), Color(0, 0.02, 0.1, 0), Color(0, 0.02, 0.1, 0.92))
		var title := str(tile.title).to_upper()
		var px := 52
		while px > 20 and display.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > 300: px -= 2
		draw_string(display, Vector2(34, 470), title, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color.WHITE)
	# The band: brushed, with the mark and the name of the station.
	shade(Rect2(20, 6, 334, 24), Color("2b2f3a"), Color("0d0f15"))
	shade(Rect2(20, 30, 334, 19), Color("07080c"), Color("14171f"))
	draw_rect(Rect2(20, 49, 334, 3), tile.get("ink", Look.accent))
	var logo: Texture2D = preload("logo_white.png")
	draw_texture_rect(logo, Rect2(30, 14, 46, 46.0*logo.get_height()/logo.get_width()), false)
	draw_string(display, Vector2(150, 37), "CR8V GAMES", HORIZONTAL_ALIGNMENT_RIGHT, 194, 25, Color.WHITE)
	# Clear plastic over it all: a soft edge and one long reflection.
	draw_rect(sleeve, Color(1, 1, 1, 0.16), false, 1.5)
	draw_polygon(PackedVector2Array([Vector2(20, 6), Vector2(150, 6), Vector2(20, 250)]), PackedColorArray([Color(1, 1, 1, 0.13), Color(1, 1, 1, 0.02), Color(1, 1, 1, 0.0)]))
	if tile.get("badge", "") != "":
		var tag := StyleBoxFlat.new()
		tag.bg_color = Color("ffd23f")
		tag.set_corner_radius_all(15)
		draw_style_box(tag, Rect2(266, 64, 76, 30))
		draw_string(display, Vector2(266, 86), {update = "NEW"}.get(tile.badge, str(tile.badge)), HORIZONTAL_ALIGNMENT_CENTER, 76, 20, Color("20160a"))
