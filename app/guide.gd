extends Control
# The menu that drops down from the profile picture: who you are, your party,
# your friends and what everybody plays. The same one opens over a game.
# The library says what is in it (`rows_for`), this draws it and moves in it.
#
# A row is a Dictionary:
#   head      a small heading; nothing to press
#   title, sub, pic   a person or an action; `icon` instead of a picture
#   peer      whose voice moves the ring ("me" for our own)
#   dot       colour of the small light on the picture
#   signs     icons at the right end, `tip` a word there
#   act       what a press does; `into` a page of this menu it opens
#   quiet     drawn fainter
const Look = preload("look.gd")
const Picture = preload("picture.gd")
const Mark = preload("mark.gd")
signal closed
const WIDE := 416.0
const GREEN := Color("3dffa0")
var rows_for: Callable       # page -> rows
var top_for: Callable        # -> {name, pic, line, on}
var level_for: Callable      # peer -> loudness
var showing := false
var page := ""               # "", "peer:<id>", "friend:<id>"
var title := ""
var rows := []
var at := 0
var spots := {}              # where the cursor was on each page
var scroll := 0.0
var open_t := 0.0
var turn_t := 1.0
var t := 0.0
var fresh := 0.0
var hits := []
var held := {}
var under := 78.0            # it hangs below the picture
var bold := FontVariation.new()
var display := FontVariation.new()

func _ready():
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	bold.base_font = ThemeDB.fallback_font
	bold.variation_embolden = 0.75
	display.base_font = preload("Display.ttf")
	display.spacing_glyph = 1
	hide()

func open(where := ""):
	showing = true
	spots.clear()
	mouse_filter = MOUSE_FILTER_STOP
	show()
	turn(where)

func close():
	if not showing: return
	showing = false
	mouse_filter = MOUSE_FILTER_IGNORE
	closed.emit()

func turn(to: String):
	if page != "" or not rows.is_empty(): spots[page] = at
	page = to
	at = -1
	scroll = 0.0
	turn_t = 0.0
	update()
	at = spots.get(page, at)
	step(0)

func update():
	if not showing: return
	var was: String = str(rows[at].get("title", "")) if at >= 0 and at < rows.size() else ""
	rows = rows_for.call(page)
	if rows.is_empty() and page != "": return turn("")
	fresh = 0.0
	if was != "" and str(rows[mini(at, rows.size() - 1)].get("title", "")) != was:
		for i in rows.size():
			if str(rows[i].get("title", "")) == was: at = i
	step(0)

func can(i: int) -> bool: return i >= 0 and i < rows.size() and (rows[i].has("act") or rows[i].has("into"))

func step(way: int):
	if rows.is_empty(): return
	var i := clampi(at + way, 0, rows.size() - 1)
	while not can(i):
		i += way if way != 0 else 1
		if i < 0: return
		if i >= rows.size():
			if way > 0: return
			i = rows.size() - 1
			while i > 0 and not can(i): i -= 1
			break
	at = i

func press(i: int):
	if not can(i): return
	at = i
	if rows[i].has("into"): turn(rows[i].into)
	else:
		rows[i].act.call()
		update()

func back():
	if page != "": turn("")
	else: close()

func pushed(e: InputEvent, action: String) -> bool:
	if not e.is_action_pressed(action, true): return false
	if e is InputEventJoypadMotion:
		if held.has(action): return false
		held[action] = true
	return true

# Everything but the mouse goes through here while it is open.
func handle(e: InputEvent):
	if e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_BACK: close()
	elif e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_TAB: close()
	elif pushed(e, "ui_down"): step(1)
	elif pushed(e, "ui_up"): step(-1)
	elif e.is_action_pressed("ui_accept"): press(at)
	elif e.is_action_pressed("ui_cancel") or (page != "" and pushed(e, "ui_left")): back()

func _gui_input(e):
	if e is InputEventMouseMotion:
		for h in hits:
			if h[0].has_point(e.position) and can(h[1]): at = h[1]
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_DOWN: step(1)
		elif e.button_index == MOUSE_BUTTON_WHEEL_UP: step(-1)
		elif e.button_index == MOUSE_BUTTON_LEFT:
			if not sheet().has_point(e.position): close()
			for h in hits:
				if h[0].has_point(e.position):
					if h[1] == -1: back()
					else: press(h[1])
					break
	accept_event()

func tall(row: Dictionary) -> float: return 34.0 if row.has("head") else 54.0

func whole() -> float: return rows.reduce(func (sum, r): return sum + tall(r), 0.0)

func top_height() -> float: return 104.0 if page == "" else 62.0

func sheet() -> Rect2:
	var h := minf(top_height() + whole() + 22.0, size.y - under - 22.0)
	return Rect2(size.x - WIDE - 24.0, under, WIDE, h)

func _process(delta: float):
	open_t = move_toward(open_t, 1.0 if showing else 0.0, delta*6.5)
	if open_t <= 0.0:
		if visible: hide()
		return
	t += delta
	turn_t = minf(1.0, turn_t + delta*6.0)
	fresh += delta
	if showing and fresh > 1.0: update()
	for action in held.keys():
		if not Input.is_action_pressed(action): held.erase(action)
	# Keep the chosen row in sight.
	var room := sheet().size.y - top_height() - 22.0
	var y := 0.0
	for i in mini(at, rows.size()): y += tall(rows[i])
	var want := clampf(scroll, y + 60.0 - room, maxf(0.0, y - 40.0))
	scroll = lerpf(scroll, clampf(want, 0.0, maxf(0.0, whole() - room)), 1.0 - exp(-16.0*delta))
	queue_redraw()

func flat(c: Color, r: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(r)
	return s

func text(p: Vector2, s: String, px: int, col: Color, f: Font = null, wide := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT):
	var use := f if f else ThemeDB.fallback_font
	if wide > 0.0:
		# Cut what does not fit, with a sign that it was cut.
		var full := s
		while s.length() > 1 and use.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > wide: s = s.left(-1)
		if s != full: s = s.left(-1).strip_edges() + "…"
	draw_string(use, p, s, align, wide, px, col)

func _draw():
	hits.clear()
	var k := ease(open_t, 0.35)
	var r := sheet()
	r.position.y -= (1.0 - k)*26.0
	var a := open_t
	var back_box := flat(Color(Look.deep.darkened(0.12), 0.985*a), 22)
	back_box.border_color = Color(1, 1, 1, 0.16*a)
	back_box.set_border_width_all(1)
	back_box.shadow_color = Color(Look.dark, 0.55*a)
	back_box.shadow_size = 34
	draw_style_box(back_box, r)
	var x := r.position.x
	var y := r.position.y
	if page == "":
		var me: Dictionary = top_for.call()
		var band := flat(Color(Look.top.lerp(Look.glow, 0.45), 0.9*a), 22)
		band.corner_radius_bottom_left = 0
		band.corner_radius_bottom_right = 0
		draw_style_box(band, Rect2(x + 1, y + 1, WIDE - 2, 96))
		face(Vector2(x + 54, y + 49), 31, me.pic, me.name, "me", GREEN if me.on else Look.muted.darkened(0.3), a)
		text(Vector2(x + 102, y + 47), str(me.name).to_upper(), 30, Color(1, 1, 1, a), display, WIDE - 126)
		text(Vector2(x + 103, y + 73), me.line, 16, Color(1, 1, 1, 0.85*a), null, WIDE - 126)
	else:
		var br := Rect2(x + 12, y + 10, 44, 44)
		draw_style_box(flat(Color(1, 1, 1, 0.10*a), 22), br)
		Mark.paint(self, "back", br.grow(-12), Color(1, 1, 1, a))
		hits.append([br, -1])
		text(Vector2(x + 72, y + 41), title.to_upper(), 27, Color(1, 1, 1, a), display, WIDE - 96)
	var area := Rect2(x, y + top_height(), WIDE, r.size.y - top_height() - 14.0)
	var ry := area.position.y - scroll
	var slip := (1.0 - ease(turn_t, 0.3))*(30.0 if page != "" else -30.0)*k
	for i in rows.size():
		var row: Dictionary = rows[i]
		var h := tall(row)
		# Rows fade out at the edges instead of being cut.
		var inside := clampf((ry + h - area.position.y)/h, 0.0, 1.0)*clampf((area.end.y - ry)/h, 0.0, 1.0)
		if ry + h < area.position.y + 6 or ry > area.end.y - 8:
			ry += h
			continue
		var fade := a*turn_t*(inside if inside < 0.98 else 1.0)
		if row.has("head"):
			text(Vector2(x + 24 + slip, ry + 24), row.head, 13, Color(Look.accent, fade), bold, WIDE - 48)
		else:
			var rr := Rect2(x + 10, ry + 1, WIDE - 20, h - 2)
			var on := i == at and can(i)
			if on:
				var hot := flat(Color(1, 1, 1, (0.15 + 0.035*sin(t*4.0))*fade), 14)
				hot.border_color = Color(1, 1, 1, 0.75*fade)
				hot.set_border_width_all(2)
				draw_style_box(hot, rr)
			var ink := Color(1, 1, 1, fade*(0.55 if row.get("quiet", false) else 1.0))
			var tx := x + 24.0 + slip
			if row.has("pic"):
				face(Vector2(x + 42 + slip, ry + h/2), 18, row.pic, row.title, row.get("peer", ""), row.get("dot", Color.TRANSPARENT), ink.a)
				tx += 48
			elif row.has("icon"):
				Mark.paint(self, row.icon, Rect2(x + 31 + slip, ry + h/2 - 11, 22, 22), row.get("tint", ink) * Color(1, 1, 1, 1 if not row.has("tint") else fade))
				tx += 48
			var end := rr.end.x - 14.0
			if row.get("tip", "") != "":
				var tw := bold.get_string_size(row.tip, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
				end -= tw
				text(Vector2(end, ry + h/2 + 5), row.tip, 15, Color(Look.accent, ink.a), bold)
				end -= 10
			if row.has("into") and row.get("tip", "") == "":
				end -= 14
				Mark.paint(self, "next", Rect2(end, ry + h/2 - 7, 14, 14), Color(1, 1, 1, 0.5*ink.a))
				end -= 6
			for sign_now in row.get("signs", []):
				end -= 18
				Mark.paint(self, sign_now, Rect2(end, ry + h/2 - 9, 18, 18), Color("ffd257") * Color(1, 1, 1, ink.a) if sign_now == "crown" else Color(Color("ff7d86") if sign_now == "mic_off" else Color.WHITE, ink.a))
				end -= 8
			var sub: String = row.get("sub", "")
			text(Vector2(tx, ry + (24 if sub != "" else 33)), row.title, 18, ink, bold, end - tx)
			if sub != "": text(Vector2(tx, ry + 43), sub, 14, Color(Look.muted, ink.a), null, end - tx)
			if area.has_point(Vector2(area.position.x + 5, ry + h/2)): hits.append([rr, i])
		ry += h
	if whole() > area.size.y:
		var part := area.size.y/whole()
		draw_style_box(flat(Color(1, 1, 1, 0.3*a), 2), Rect2(r.end.x - 7, area.position.y + scroll*part, 3, area.size.y*part))

func face(c: Vector2, rad: float, pic: String, who: String, peer: String, dot: Color, a: float):
	Picture.paint(self, c, rad, pic, who, a)
	var v: float = level_for.call(peer) if peer != "" and level_for.is_valid() else 0.0
	if v > 0.03: draw_arc(c, rad + 2.0 + v*3.0, 0, TAU, 36, Color(GREEN, a), 3.0, true)
	if dot.a > 0.0:
		var p := c + Vector2(rad, rad)*0.72
		draw_circle(p, 6.5, Color(Look.deep, a), true, -1.0, true)
		draw_circle(p, 4.5, Color(dot, a), true, -1.0, true)
