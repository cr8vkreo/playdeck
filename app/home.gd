extends Control
# Console-style home screen. A row of tiles along the top (games first, then
# system tiles); the highlighted tile's art fills the screen behind a big
# title, a Play button and info cards. Left/right moves along the row, down
# reaches the buttons, confirm opens, Triangle / Y (or Tab) shows options.
# The library fills `tiles` and answers the signals.
signal activated(cat_key, item_key)
signal option_chosen(cat_key, item_key, option_key)

const WHITE := Color(1, 1, 1)
const TILE := 104.0
const BIG := 156.0
const GAP := 14.0
const ROW_Y := 96.0

# Each tile: {cat, key, title, sub, cover (Texture2D) or icon (mark id),
# badge, buttons: [[key, label]], cards: [{title, body, big}]}
var tiles := []
var options_for: Callable
var index := 0
var row := 0                 # 0 tiles, 1 buttons
var button_index := 0
var fx := 0.0
var grow := []
var menu := []
var menu_row := 0
var menu_open := 0.0
var status := ""
var profile := ""
var online := false
var font := FontVariation.new()
var bold := FontVariation.new()
var display := FontVariation.new()
var logo: Texture2D = preload("logo.png")
var logo_white: Texture2D = preload("logo_white.png")
var marks := []
var hits := []
var t := 0.0
var cv: CanvasItem = self
var layer := Control.new()

func _ready():
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	font.base_font = ThemeDB.fallback_font
	bold.base_font = ThemeDB.fallback_font
	bold.variation_embolden = 0.8
	display.base_font = preload("Display.ttf")
	display.spacing_glyph = 1
	layer.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	layer.mouse_filter = MOUSE_FILTER_IGNORE
	layer.draw.connect(func ():
		cv = layer
		draw_menu()
		cv = self)
	add_child(layer)

func set_tiles(list: Array):
	var key = current().get("key", "")
	var cat = current().get("cat", "")
	tiles = list
	var found = -1
	for i in tiles.size():
		if tiles[i].key == key and tiles[i].cat == cat: found = i
	if found >= 0: index = found
	index = clampi(index, 0, maxi(0, tiles.size() - 1))
	grow.resize(tiles.size())
	for i in grow.size():
		if grow[i] == null: grow[i] = 1.0 if i == index else 0.0
	button_index = clampi(button_index, 0, maxi(0, current().get("buttons", []).size()))
	if menu_open > 0.5 and current().is_empty(): close_menu()
	queue_redraw()

func select_key(cat: String, key: String):
	for i in tiles.size():
		if tiles[i].cat == cat and tiles[i].key == key:
			index = i
			fx = float(i)
			grow.resize(tiles.size())
			for k in grow.size(): grow[k] = 1.0 if k == i else 0.0

func current() -> Dictionary:
	return tiles[index] if index < tiles.size() else {}

func moved():
	if get_parent().has_method("sound"): get_parent().sound(get_parent().tap)
	queue_redraw()

func move(delta: int):
	if row == 0:
		var i = clampi(index + delta, 0, tiles.size() - 1)
		if i == index: return
		index = i
		button_index = 0
	else:
		var count = current().get("buttons", []).size() + 1
		var b = clampi(button_index + delta, 0, count - 1)
		if b == button_index: return
		button_index = b
	moved()

func activate():
	var tile = current()
	if tile.is_empty(): return
	if row == 1:
		var buttons = tile.get("buttons", [])
		if button_index >= buttons.size():
			open_menu()
			return
		var choice = buttons[button_index][0]
		if choice != "open":
			option_chosen.emit(tile.cat, tile.key, choice)
			return
	activated.emit(tile.cat, tile.key)

func open_menu():
	var tile = current()
	if tile.is_empty() or not options_for.is_valid(): return
	menu = options_for.call(tile.cat, tile.key)
	if menu.is_empty(): return
	menu_row = 0
	menu_open = max(menu_open, 0.01)
	moved()

func close_menu():
	menu = []
	queue_redraw()

# Returns true when the event was used.
func handle(e: InputEvent) -> bool:
	if not e.is_pressed(): return false
	var key = e.keycode if e is InputEventKey else -1
	var pad_button = e.button_index if e is InputEventJoypadButton else -1
	var options = pad_button == JOY_BUTTON_Y or key == KEY_TAB
	if not menu.is_empty():
		if e.is_action_pressed("ui_up", true): menu_row = posmod(menu_row - 1, menu.size()); moved()
		elif e.is_action_pressed("ui_down", true): menu_row = posmod(menu_row + 1, menu.size()); moved()
		elif e.is_action_pressed("ui_accept"): choose(menu_row)
		elif e.is_action_pressed("ui_cancel") or e.is_action_pressed("ui_left") or options: close_menu()
		else: return false
		return true
	if e.is_action_pressed("ui_left", true): move(-1)
	elif e.is_action_pressed("ui_right", true): move(1)
	elif e.is_action_pressed("ui_down", true):
		if row == 0 and not current().is_empty():
			row = 1
			button_index = 0
			moved()
	elif e.is_action_pressed("ui_up", true):
		if row == 1:
			row = 0
			moved()
	elif e.is_action_pressed("ui_cancel"):
		if row == 1:
			row = 0
			moved()
		else: return false
	elif e.is_action_pressed("ui_accept"): activate()
	elif options: open_menu()
	else: return false
	return true

func choose(i: int):
	var choice = menu[i][0]
	var tile = current()
	close_menu()
	option_chosen.emit(tile.cat, tile.key, choice)

func _gui_input(e):
	if not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT): return
	for i in range(hits.size() - 1, -1, -1):
		var h = hits[i]
		if not h[0].has_point(e.position): continue
		match h[1]:
			"tile":
				row = 0
				if h[2] == index: activate()
				else:
					index = h[2]
					button_index = 0
					moved()
			"button":
				row = 1
				button_index = h[2]
				activate()
			"menu":
				choose(h[2])
			"top":
				activated.emit(h[2], "page")
		accept_event()
		return
	if not menu.is_empty():
		close_menu()
		accept_event()

func _process(delta: float):
	if not is_visible_in_tree(): return
	t += delta
	var k = 1.0 - pow(0.0002, delta)
	fx = lerpf(fx, float(index), k)
	for i in grow.size():
		grow[i] = lerpf(grow[i], 1.0 if i == index and row == 0 else (0.72 if i == index else 0.0), k)
	menu_open = move_toward(menu_open, 1.0 if not menu.is_empty() else 0.0, delta * 6.0)
	queue_redraw()
	layer.queue_redraw()
	if layer.get_index() != get_child_count() - 1: move_child(layer, -1)

# Mark icons are child nodes; reuse a small pool each frame.
func icon(id: String, r: Rect2, col: Color, n: int) -> int:
	while marks.size() <= n:
		var m = preload("mark.gd").new("games", WHITE)
		add_child(m)
		marks.append(m)
	var m = marks[n]
	m.symbol = id
	m.position = r.position
	m.size = r.size
	m.ink = col
	m.visible = true
	m.queue_redraw()
	return n + 1

func _draw():
	hits.clear()
	var n = 0
	n = draw_top(n)
	if tiles.is_empty():
		for i in range(n, marks.size()): marks[i].visible = false
		return
	# Tile row: the highlighted tile sits near the left and grows.
	var x = 64.0 - (fx - floorf(fx)) * (TILE + GAP)
	var first = int(floorf(fx))
	for i in range(maxi(0, first - 1), tiles.size()):
		var g: float = grow[i] if i < grow.size() else 0.0
		var s = lerpf(TILE, BIG, g)
		var px = x + (i - first) * (TILE + GAP) + extra_before(i, first)
		if px > 1290: break
		if px + s < -20: continue
		var r = Rect2(px, ROW_Y + (BIG - s) * 0.18, s, s)
		n = draw_tile(tiles[i], r, i == index, g, n)
		hits.append([r, "tile", i])
	n = draw_hero(n)
	for i in range(n, marks.size()): marks[i].visible = false

func extra_before(i: int, first: int) -> float:
	var e = 0.0
	for j in range(first, i):
		if j < grow.size(): e += (BIG - TILE) * grow[j]
	return e

func rounded(r: Rect2, rad: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var corners = [[r.end - Vector2(rad, rad), 0.0], [Vector2(r.position.x + rad, r.end.y - rad), PI / 2], [r.position + Vector2(rad, rad), PI], [Vector2(r.end.x - rad, r.position.y + rad), PI * 1.5]]
	for c in corners:
		for k in 7:
			var a = c[1] + k * (PI / 2) / 6.0
			pts.append(c[0] + Vector2(cos(a), sin(a)) * rad)
	return pts

func draw_cover(tex: Texture2D, r: Rect2, rad: float, a := 1.0):
	var pts = rounded(r, rad)
	var ts = tex.get_size()
	var src: Rect2
	if ts.x / ts.y > r.size.x / r.size.y: src = Rect2((ts.x - ts.y * r.size.x / r.size.y) / 2, 0, ts.y * r.size.x / r.size.y, ts.y)
	else: src = Rect2(0, (ts.y - ts.x * r.size.y / r.size.x) / 2, ts.x, ts.x * r.size.y / r.size.x)
	var uvs := PackedVector2Array()
	for p in pts:
		var u = (p - r.position) / r.size
		uvs.append((src.position + u * src.size) / ts)
	draw_colored_polygon(pts, Color(1, 1, 1, a), uvs, tex)

func draw_tile(tile: Dictionary, r: Rect2, sel: bool, g: float, n: int) -> int:
	var rad = 10.0
	draw_colored_polygon(rounded(Rect2(r.position + Vector2(0, 6), r.size), rad), Color(0, 0, 0, 0.35))
	if tile.get("cover"):
		draw_cover(tile.cover, r, rad)
		# Early-2000s case look: a black brand band across the top.
		var band = r.size.y * 0.13
		var top = rounded(Rect2(r.position, Vector2(r.size.x, band + rad)), rad)
		var clipped := PackedVector2Array()
		for p in top: clipped.append(Vector2(p.x, minf(p.y, r.position.y + band)))
		draw_colored_polygon(clipped, Color(0.03, 0.03, 0.05, 0.92))
		draw_rect(Rect2(r.position.x, r.position.y + band, r.size.x, maxf(1.0, band * 0.1)), Color(1, 1, 1, 0.55))
		var lh = band * 0.66
		draw_texture_rect(logo_white, Rect2(r.position + Vector2(band * 0.3, band * 0.17), Vector2(lh * logo_white.get_width() / logo_white.get_height(), lh)), false)
		draw_string(display, Vector2(r.end.x - band * 0.3 - 60, r.position.y + band * 0.76), "CR8V GAMES", HORIZONTAL_ALIGNMENT_RIGHT, 60, maxi(6, int(band * 0.42)), Color(1, 1, 1, 0.8))
	else:
		var pts = rounded(r, rad)
		var cols := PackedColorArray()
		for p in pts:
			var v = (p.y - r.position.y) / r.size.y
			cols.append(Color(0.16, 0.2, 0.28, 0.9).lerp(Color(0.07, 0.09, 0.14, 0.9), v))
		draw_polygon(pts, cols)
		var s = r.size.x * 0.42
		n = icon(tile.get("icon", "games"), Rect2(r.get_center() - Vector2(s, s) / 2, Vector2(s, s)), WHITE, n)
	if tile.get("badge", "") != "":
		draw_circle(r.position + Vector2(r.size.x - 12, r.size.y - 12), 7, Color("2fe0c8"))
	if sel and g > 0.4:
		var pulse = 0.75 + 0.25 * sin(t * 3.2)
		var ring = rounded(r.grow(4), rad + 4)
		ring.append(ring[0])
		draw_polyline(ring, Color(1, 1, 1, pulse * g), 3.0, true)
	return n

func draw_top(n: int) -> int:
	var lh = 34.0
	draw_texture_rect(logo, Rect2(56, 30, lh * logo.get_width() / logo.get_height(), lh), false)
	text(Vector2(132, 58), "Games", 22, WHITE, HORIZONTAL_ALIGNMENT_LEFT, -1, bold)
	draw_rect(Rect2(132, 66, 62, 3), WHITE)
	# Right side: system shortcuts, profile and clock.
	var clock = clock_text()
	var cw = bold.get_string_size(clock, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	text(Vector2(1224 - cw, 58), clock, 22, WHITE, HORIZONTAL_ALIGNMENT_LEFT, -1, bold)
	var px = 1224 - cw - 58
	draw_circle(Vector2(px + 18, 50), 18, Color("13bfb2"))
	text(Vector2(px, 58), profile.left(1).to_upper(), 19, WHITE, HORIZONTAL_ALIGNMENT_CENTER, 36, bold)
	draw_circle(Vector2(px + 32, 64), 6, Color("2fe08a") if online else Color("7d8794"))
	hits.append([Rect2(px - 4, 28, 44, 44), "top", "friends"])
	var ix = px - 60
	for item in [["settings", "settings"], ["wifi", "wifi"], ["friends", "friends"], ["download", "updates"]]:
		n = icon(item[0], Rect2(ix, 38, 24, 24), Color(1, 1, 1, 0.9), n)
		hits.append([Rect2(ix - 10, 28, 44, 44), "top", item[1]])
		ix -= 52
	return n

func draw_hero(n: int) -> int:
	var tile = current()
	var fade = 1.0 - clampf(absf(fx - index) * 1.5, 0, 1)
	var a = 0.25 + 0.75 * fade
	var y = 330.0
	if tile.get("tag", "") != "":
		text(Vector2(64, y), str(tile.tag).to_upper(), 15, Color(1, 1, 1, 0.75 * a), HORIZONTAL_ALIGNMENT_LEFT, -1, bold)
	var title = str(tile.title)
	var size = 74 if title.length() <= 12 else 52
	text(Vector2(60, y + 74), title.to_upper() if tile.get("cover") else title, size, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_LEFT, 900, display)
	if tile.get("sub", "") != "":
		text(Vector2(64, y + 110), tile.sub, 19, Color(1, 1, 1, 0.82 * a), HORIZONTAL_ALIGNMENT_LEFT, 900)
	# Buttons: the main action as a white pill, then a round options button.
	var bx = 64.0
	var by = y + 140
	var buttons = tile.get("buttons", [])
	for i in buttons.size():
		var label = buttons[i][1]
		var w = maxf(200.0 if i == 0 else 140.0, bold.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 64)
		var r = Rect2(bx, by, w, 56)
		var focused = row == 1 and button_index == i
		draw_style(r, Color(1, 1, 1, 0.96 if i == 0 else 0.16), focused)
		var ink = Color("10151c") if i == 0 else WHITE
		text(Vector2(bx, by + 36), label, 20, ink, HORIZONTAL_ALIGNMENT_CENTER, w, bold, i != 0)
		hits.append([r, "button", i])
		bx += w + 16
	if options_for.is_valid() and not options_for.call(tile.cat, tile.key).is_empty():
		var r = Rect2(bx, by, 56, 56)
		draw_style(r, Color(1, 1, 1, 0.16), row == 1 and button_index == buttons.size())
		for k in 3: draw_circle(Vector2(bx + 17 + k * 11, by + 28), 3, WHITE)
		hits.append([r, "button", buttons.size()])
	# Info cards.
	var cards = tile.get("cards", [])
	var cx = 64.0
	var widths = [520.0, 300.0, 300.0]
	for i in cards.size():
		var w = widths[i] if i < widths.size() else 300.0
		var r = Rect2(cx, 590, w, 140)
		draw_colored_polygon(rounded(r, 14), Color(0.06, 0.08, 0.12, 0.62 * a + 0.1))
		text(Vector2(cx + 24, 624), cards[i].title, 15, Color(1, 1, 1, 0.7 * a), HORIZONTAL_ALIGNMENT_LEFT, w - 48, bold)
		if cards[i].get("big", false):
			text(Vector2(cx + 24, 680), cards[i].body, 38, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_LEFT, w - 48, display)
		else:
			paragraph(Vector2(cx + 24, 656), cards[i].body, 16, Color(1, 1, 1, 0.9 * a), w - 48, 3)
		cx += w + 16
	if status != "":
		text(Vector2(64, 770), status, 15, Color(1, 1, 1, 0.78), HORIZONTAL_ALIGNMENT_LEFT, 900)
	text(Vector2(700, 770), "✕ Select    △ Options    ◯ Back", 15, Color(1, 1, 1, 0.65), HORIZONTAL_ALIGNMENT_RIGHT, 520)
	return n

func draw_style(r: Rect2, fill: Color, focused: bool):
	var pts = rounded(r, r.size.y / 2)
	draw_colored_polygon(pts, fill)
	if focused:
		var ring = rounded(r.grow(4), r.size.y / 2 + 4)
		ring.append(ring[0])
		draw_polyline(ring, Color(1, 1, 1, 0.75 + 0.25 * sin(t * 3.2)), 3.0, true)

func draw_menu():
	if menu_open <= 0.0: return
	cv.draw_rect(Rect2(0, 0, 1280, 800), Color(0, 0, 0, 0.45 * menu_open))
	var w = 420.0
	var x = 1280.0 - w * ease(menu_open, 0.4)
	cv.draw_rect(Rect2(x, 0, w + 4, 800), Color(0.09, 0.11, 0.15, 0.97))
	text(Vector2(x + 40, 210), str(current().get("title", "")), 26, WHITE, HORIZONTAL_ALIGNMENT_LEFT, w - 80, bold)
	for i in menu.size():
		var y = 250.0 + i * 64.0
		var sel = i == menu_row
		var r = Rect2(x + 24, y, w - 48, 54)
		if sel: cv.draw_colored_polygon(rounded(r, 10), Color(1, 1, 1, 0.14))
		text(Vector2(x + 48, y + 35), menu[i][1], 20, Color(1, 1, 1, 1.0 if sel else 0.8), HORIZONTAL_ALIGNMENT_LEFT, w - 96, bold if sel else font)
		hits.append([r, "menu", i])

func paragraph(p: Vector2, s: String, size: int, col: Color, width: float, lines: int):
	var words = s.split(" ")
	var line = ""
	var y = p.y
	var count = 0
	for word in words:
		var test = word if line == "" else line + " " + word
		if font.get_string_size(test, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width and line != "":
			count += 1
			if count == lines:
				text(Vector2(p.x, y), line + "…", size, col, HORIZONTAL_ALIGNMENT_LEFT, width)
				return
			text(Vector2(p.x, y), line, size, col, HORIZONTAL_ALIGNMENT_LEFT, width)
			y += size * 1.45
			line = word
		else: line = test
	if line != "": text(Vector2(p.x, y), line, size, col, HORIZONTAL_ALIGNMENT_LEFT, width)

func text(p: Vector2, s: String, size: int, col: Color, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0, f: Font = null, shadow := true):
	var use = f if f else font
	if shadow: cv.draw_string(use, p + Vector2(0, 2), s, align, width, size, Color(0, 0, 0, 0.45 * col.a))
	cv.draw_string(use, p, s, align, width, size, col)

static func clock_text() -> String:
	var now = Time.get_datetime_dict_from_system()
	return "%d:%02d %s" % [(now.hour + 11) % 12 + 1, now.minute, "AM" if now.hour < 12 else "PM"]
