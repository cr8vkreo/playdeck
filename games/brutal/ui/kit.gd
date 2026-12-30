extends RefCounted
# Letters, colours and shapes that every page and the display share. The look: a comic printed slightly wrong. Ink, paper, two printing colours
# (one per side), dots. Everything leans by the same amount. A side is never told by its colour alone: it also has a number and a place.
const Signs := preload("../signs.gd")
const INK := Color("15110f"); const PAPER := Color("f7eedb"); const GREY := Color("b9ad98"); const DEEP := Color("241c1a")
const SIDE := [Color("ffb21a"), Color("2cc3cf")]
const LEAN := 0.22                    # how far things lean, sideways per height
static var gore := true               # off: nothing on the pages is red either
static var fonts := {}
static var dots_: Array = []          # dense on the right, dense on the left
static func hot() -> Color: return Color("f2402c") if gore else Color("ff8a1c")
static func font(file: String) -> Font:
	if not fonts.has(file):
		var path := "res://fonts/" + file + ".woff2"; var made: Font = null
		if FileAccess.file_exists(path): made = FontFile.new(); made.data = FileAccess.get_file_as_bytes(path)
		elif ResourceLoader.exists(path): made = load(path)
		fonts[file] = Signs.into(made if made else ThemeDB.fallback_font)
	return fonts[file]
static func big() -> Font: return font("protest-strike")
static func bold() -> Font: return font("barlow-700-normal")
static func plain() -> Font: return font("barlow-500-normal")

# What a fighter is like, in the words of DESIGN.md. Name, title, health and moves come from the move file.
const ABOUT := {thunder = ["Heavy hits, long reach, armour.", "Slow to start, one jump."], ninja = ["Fast, two jumps, long combos.", "Little health, short reach."]}
static var files := {}
static func file(id: String) -> Dictionary:
	if not files.has(id): var v: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://moves/" + id + ".json")); files[id] = v if v is Dictionary else {}
	return files[id]
static func name_of(id: String) -> String: return str(file(id).get("name", id)).to_upper()
static func title_of(id: String) -> String: return str(file(id).get("title", ""))

# ---- the page: always 800 high or more, whatever the window, and the same letters everywhere
static func page(c: Control) -> Array:          # [scale, width, height]
	var k := minf(c.size.x / 1280.0, c.size.y / 800.0); return [k, c.size.x / k, c.size.y / k]

# ---- words
static func wide(s: String, px: int, f: Font) -> float: return f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
static func fit(s: String, px: int, f: Font, room: float, least := 16) -> int:          # the largest size up to px that has room
	while px > least and wide(s, px, f) > room: px -= 1
	return px
# side -1 = begins at x, 0 = its middle, 1 = ends there. y is the middle of the capitals. edge = thickness of the ink around it.
static func write(c: CanvasItem, s: String, x: float, y: float, px: int, col: Color, f: Font, side := -1, edge := 0) -> void:
	var at := Vector2(x - wide(s, px, f) * (side + 1) * 0.5, y + px * 0.355)
	if edge > 0: c.draw_string_outline(f, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, edge, Color(INK, col.a))
	c.draw_string(f, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)
# Loud words: turned, grown, with a second print beside the first.
static func shout(c: CanvasItem, base: Transform2D, s: String, at: Vector2, px: int, col: Color, behind: Color, grow := 1.0, turn := -0.05, side := 0) -> void:
	c.draw_set_transform_matrix(base * Transform2D(turn, Vector2(grow, grow), -LEAN * 0.6, at))
	var f := big(); var p := Vector2(-wide(s, px, f) * (side + 1) * 0.5, px * 0.355); var e := maxi(6, px / 6)
	c.draw_string_outline(f, p + Vector2(px, px) * 0.05, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, e, Color(INK, col.a))
	c.draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, e, Color(INK, col.a))
	c.draw_string(f, p + Vector2(px, px) * 0.05, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(behind, col.a))
	c.draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col); c.draw_set_transform_matrix(base)
static func lines(s: String, px: int, f: Font, room: float) -> PackedStringArray:
	var out := PackedStringArray(); var now := ""
	for w in s.split(" "):
		var more := w if now == "" else now + " " + w
		if now != "" and wide(more, px, f) > room: out.append(now); now = w
		else: now = more
	out.append(now); return out

# ---- shapes. d = 1 leans to the right at the top, -1 the other way
static func slab(r: Rect2, d := 1.0) -> PackedVector2Array:
	var s := r.size.y * LEAN * d
	return PackedVector2Array([r.position + Vector2(maxf(s, 0), 0), Vector2(r.end.x + minf(s, 0), r.position.y), r.end - Vector2(maxf(s, 0), 0), Vector2(r.position.x - minf(s, 0), r.end.y)])
static func fill(c: CanvasItem, r: Rect2, col: Color, d := 1.0) -> void: if r.size.x > absf(r.size.y * LEAN) + 0.5: c.draw_colored_polygon(slab(r, d), col)
static func line(c: CanvasItem, r: Rect2, col: Color, w: float, d := 1.0) -> void: var p := slab(r, d); p.append(p[0]); p.append(p[1]); c.draw_polyline(p, col, w, true)
static func panel(c: CanvasItem, r: Rect2, col: Color, d := 1.0, edge := 4.0, shade := 7.0) -> void:
	if shade > 0: fill(c, Rect2(r.position + Vector2(shade, shade), r.size), Color(INK, 0.55 * col.a), d)
	fill(c, r, col, d); if edge > 0: line(c, r, Color(INK, col.a), edge, d)
# Dots that grow from nothing to touching: a printed shadow. to_right: which end is dense.
static func dots(c: CanvasItem, r: Rect2, col: Color, to_right := true) -> void:
	if dots_.is_empty():
		var n := Vector2i(256, 128); var im := Image.create_empty(n.x, n.y, false, Image.FORMAT_RGBA8); var g := 16.0
		for y in n.y: for x in n.x:
			var row := floori(y / (g * 0.5)); var off := g * 0.5 if row % 2 else 0.0; var a := 0.0
			for dy in [-1, 0, 1]:
				var ro: int = row + dy; var o := g * 0.5 if posmod(ro, 2) else 0.0; var cx := (roundf((x - o - g * 0.5) / g) + 0.5) * g + o; var cy := (ro + 0.5) * g * 0.5
				a = maxf(a, clampf(cx / n.x * 6.6 - Vector2(x + 0.5 - cx, y + 0.5 - cy).length() + 0.5, 0.0, 1.0))
			im.set_pixel(x, y, Color(1, 1, 1, a))
		for k in 2: im.generate_mipmaps(); dots_.append(ImageTexture.create_from_image(im)); im.clear_mipmaps(); im.flip_x()
	var tall := r.size.x * 0.5; var y := 0.0          # round dots whatever the shape: tiles below each other, the last one cut
	while y < r.size.y:
		var h := minf(tall, r.size.y - y); c.draw_texture_rect_region(dots_[0 if to_right else 1], Rect2(r.position + Vector2(0, y), Vector2(r.size.x, h)), Rect2(0, 0, 256, 128.0 * h / tall), col); y += tall
# A burst with uneven points: only for the few loud moments.
static func burst(c: CanvasItem, at: Vector2, size: Vector2, points: int, seed_: int, col: Color, deep := 0.66) -> void:
	var p := PackedVector2Array()
	for i in points * 2:
		var a := TAU * i / (points * 2.0); var k := (0.86 + 0.24 * dice(i * 3.1 + seed_)) if i % 2 == 0 else deep * (0.92 + 0.14 * dice(i * 1.7 + seed_))
		p.append(at + Vector2(cos(a), sin(a)) * size * k)
	c.draw_colored_polygon(p, col)
static func dice(i: float) -> float: return fposmod(sin(i * 127.1 + 11.7) * 43758.5453, 1.0)

# ---- buttons, as they are written on what is in your hands
const WAY := {neutral = 5, any = 5, none = 5, forward = 6, back = 4, down = 2, up = 8}
# A direction as on a number pad, seen by somebody who looks right. An arrow, drawn, so that no letters are needed.
static func arrow(c: CanvasItem, at: Vector2, way: int, r: float, col := PAPER) -> void:
	if way == 5: c.draw_circle(at, r * 0.28, col); return
	var v := Vector2((way - 1) % 3 - 1, 1 - floorf((way - 1) / 3.0)).normalized(); var s := v.orthogonal()
	c.draw_colored_polygon(PackedVector2Array([at + v * r, at + s * r * 0.72 - v * 0.05 * r, at + s * r * 0.27 - v * 0.05 * r, at + s * r * 0.27 - v * r * 0.85, at - s * r * 0.27 - v * r * 0.85, at - s * r * 0.27 - v * 0.05 * r, at - s * r * 0.72 - v * 0.05 * r]), col)
# One button: a coin with its name. Returns how much room it took.
static func coin(c: CanvasItem, x: float, y: float, h: float, text: String, hue := PAPER, dim := false) -> float:
	var f := bold(); var px := int(h * 0.62); var w := maxf(h, wide(text, px, f) + h * 0.5); var r := Rect2(x, y - h * 0.5, w, h)
	var box := StyleBoxFlat.new(); box.bg_color = Color("3a302c") if dim else INK; box.border_color = Color(hue, 0.45 if dim else 1.0); box.set_border_width_all(maxi(2, int(h * 0.09))); box.set_corner_radius_all(int(h * 0.5)); box.anti_aliasing = true
	c.draw_style_box(box, r); write(c, text, x + w * 0.5, y, px, Color(PAPER, 0.55) if dim else hue.lerp(Color.WHITE, 0.25), f, 0)
	return w
