extends RefCounted
# Profile pictures. A picture is a short word: "f3" is a boxer, "s2:5" a
# symbol in a colour, "me:<letters>" an avatar, "own:<data>" a small photograph the player chose.
# Photographs are cut to 72 x 72 and only ever go to friends.
const Look = preload("look.gd")
const Persona = preload("persona.gd")
const FACES := 18
const SIGNS := ["crown", "flame", "bolt", "star", "skull", "diamond", "glove", "eight"]
const EDGE := 72
const BYTES := 2100
static var sheet: Texture2D
static var made := {}
static var booth             # takes the pictures of avatars, see booth.gd

static func valid(pic) -> bool:
	if not pic is String or pic.length() > 3200: return false
	if pic.begins_with("own:"): return photo(pic) != null
	if pic.begins_with("me:"): return not Persona.read(pic).is_empty()
	if pic.begins_with("f"): return pic.substr(1).is_valid_int() and int(pic.substr(1)) >= 0 and int(pic.substr(1)) < FACES
	if not pic.begins_with("s") or pic.count(":") != 1: return false
	var a: String = pic.substr(1).get_slice(":", 0)
	var b: String = pic.get_slice(":", 1)
	return a.is_valid_int() and b.is_valid_int() and int(a) in range(SIGNS.size()) and int(b) in range(Look.COLOURS.size())

# How large a JPEG says it is, read before anything is unpacked, so a tiny
# file cannot blow up into a huge picture.
static func jpeg_size(b: PackedByteArray) -> Vector2i:
	if b.size() < 4 or b[0] != 0xFF or b[1] != 0xD8: return Vector2i.ZERO
	var i := 2
	while i + 9 < b.size():
		if b[i] != 0xFF: return Vector2i.ZERO
		var kind := b[i + 1]
		if kind in [0xC0, 0xC1, 0xC2]: return Vector2i(b[i + 7]*256 + b[i + 8], b[i + 5]*256 + b[i + 6])
		if kind == 0xDA: return Vector2i.ZERO
		i += 2 + b[i + 2]*256 + b[i + 3]
	return Vector2i.ZERO

static func photo(pic: String) -> Texture2D:
	if made.has(pic): return made[pic]
	var data := Marshalls.base64_to_raw(pic.trim_prefix("own:"))
	var tex: Texture2D = null
	if data.size() <= BYTES and jpeg_size(data) == Vector2i(EDGE, EDGE):
		var image := Image.new()
		if image.load_jpg_from_buffer(data) == OK and image.get_size() == Vector2i(EDGE, EDGE): tex = ImageTexture.create_from_image(image)
	if made.size() > 80: made.clear()
	made[pic] = tex
	return tex

# Any picture file on this computer, cut square and made small.
static func from_file(path: String) -> String:
	var f := FileAccess.open(path, FileAccess.READ)
	if not f or f.get_length() > 30*1024*1024: return ""
	var image := Image.new()
	if image.load(path) != OK or image.is_empty(): return ""
	if image.is_compressed(): image.decompress()
	image.convert(Image.FORMAT_RGB8)
	var side := mini(image.get_width(), image.get_height())
	# Portraits keep the head: cut from nearer the top.
	image = image.get_region(Rect2i((image.get_width() - side)/2, int((image.get_height() - side)*0.25), side, side))
	image.resize(EDGE, EDGE, Image.INTERPOLATE_LANCZOS)
	for q in [0.9, 0.8, 0.7, 0.6, 0.5, 0.4, 0.3, 0.2]:
		var data := image.save_jpg_to_buffer(q)
		if data.size() <= BYTES: return "own:" + Marshalls.raw_to_base64(data)
	return ""

static func disc(c: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in 48: pts.append(c + Vector2.from_angle(k*TAU/48.0)*r)
	return pts

# Draws it round, whatever it is. An unknown one shows the first letter.
static func paint(on: CanvasItem, c: Vector2, r: float, pic: String, who: String, a := 1.0):
	var tex: Texture2D = null
	var src := Rect2(0, 0, 1, 1)
	if pic.begins_with("own:"): tex = photo(pic)
	elif pic.begins_with("me:"):
		var look := Persona.read(pic)
		var shot: Texture2D = booth.shot(pic, false, on) if is_instance_valid(booth) and not look.is_empty() else null
		if shot:
			var back := disc(c, r)
			var two := Look.swatch(look[Persona.BACK])
			var tones := PackedColorArray()
			var over := PackedVector2Array()
			for p in back:
				tones.append(Color(two[0].lerp(two[1], clampf((p.y - c.y)/r*0.5 + 0.5, 0, 1)), a))
				over.append((p - c)/r*0.5 + Vector2(0.5, 0.5))
			on.draw_polygon(back, tones)
			on.draw_colored_polygon(back, Color(1, 1, 1, a), over, shot)
			back.append(back[0])
			on.draw_polyline(back, Color(1, 1, 1, 0.85*a), maxf(1.2, r*0.06), true)
			return
	elif pic.begins_with("f") and valid(pic):
		if not sheet: sheet = load("res://faces.jpg")
		tex = sheet
		var n := int(pic.substr(1))
		src = Rect2((n % 6)/6.0, (n/6)/3.0, 1.0/6.0, 1.0/3.0)
	var ring := disc(c, r)
	if tex:
		var uv := PackedVector2Array()
		for p in ring: uv.append(src.position + ((p - c)/r*0.5 + Vector2(0.5, 0.5))*src.size)
		on.draw_colored_polygon(ring, Color(1, 1, 1, a), uv, tex)
	elif pic.begins_with("s") and valid(pic):
		var two := Look.swatch(int(pic.get_slice(":", 1)))
		var cols := PackedColorArray()
		for p in ring: cols.append(Color(two[0].lerp(two[1], clampf((p.y - c.y)/r*0.5 + 0.5, 0, 1)), a))
		on.draw_polygon(ring, cols)
		emblem(on, SIGNS[int(pic.substr(1).get_slice(":", 0))], c, r, Color(1, 1, 1, a))
	else:
		on.draw_colored_polygon(ring, Color(1, 1, 1, a))
		var f := ThemeDB.fallback_font
		on.draw_string(f, Vector2(c.x - r, c.y + r*0.38), who.left(1).to_upper(), HORIZONTAL_ALIGNMENT_CENTER, r*2, int(r*1.1), Color(Look.ink, a))
	ring.append(ring[0])
	on.draw_polyline(ring, Color(1, 1, 1, 0.85*a), maxf(1.2, r*0.06), true)

static func emblem(on: CanvasItem, id: String, c: Vector2, r: float, ink: Color):
	var u := r*0.6
	var shape := func (pts): 
		var out := PackedVector2Array()
		for i in range(0, pts.size(), 2): out.append(c + Vector2(pts[i], pts[i + 1])*u)
		on.draw_colored_polygon(out, ink)
	match id:
		"crown": shape.call([-1.0, -0.45, -0.5, 0.05, 0.0, -0.8, 0.5, 0.05, 1.0, -0.45, 0.8, 0.7, -0.8, 0.7])
		"flame": shape.call([0.05, -1.05, 0.55, -0.35, 0.75, 0.25, 0.5, 0.8, 0.0, 1.0, -0.5, 0.8, -0.75, 0.25, -0.5, -0.2, -0.2, 0.1])
		"bolt": shape.call([0.3, -1.05, -0.65, 0.15, -0.05, 0.15, -0.3, 1.05, 0.65, -0.2, 0.05, -0.2])
		"star":
			var pts := []
			for i in 10:
				var p := Vector2.UP.rotated(i*PI/5)*(1.05 if i % 2 == 0 else 0.45)
				pts.append_array([p.x, p.y])
			shape.call(pts)
		"skull":
			on.draw_circle(c + Vector2(0, -0.15)*u, 0.8*u, ink, true, -1.0, true)
			shape.call([-0.45, 0.4, 0.45, 0.4, 0.4, 0.95, -0.4, 0.95])
			for x in [-0.33, 0.33]: on.draw_circle(c + Vector2(x, -0.05)*u, 0.2*u, Color(0, 0, 0, 0.75*ink.a), true, -1.0, true)
		"diamond": shape.call([-0.55, -0.7, 0.55, -0.7, 1.0, -0.15, 0.0, 1.0, -1.0, -0.15])
		"glove":
			on.draw_circle(c + Vector2(0.05, -0.2)*u, 0.72*u, ink, true, -1.0, true)
			on.draw_circle(c + Vector2(-0.6, 0.1)*u, 0.32*u, ink, true, -1.0, true)
			shape.call([-0.42, 0.55, 0.52, 0.55, 0.45, 1.05, -0.35, 1.05])
		"eight":
			for q in [[-0.42, 0.42], [0.44, 0.52]]: on.draw_circle(c + Vector2(0, q[0])*u, q[1]*u, ink, false, 0.27*u, true)
