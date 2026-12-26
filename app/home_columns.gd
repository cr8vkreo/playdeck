extends "home.gd"
# What the themes made of columns share: icons or panels across, a list in
# each, one row chosen. Left and right change the column, up and down the row.
# The library supplies the columns:
#   {key, label, icon, items: [{title, sub, pic, tile (a game), act}]}
const START := "games"
var columns := []
var col := 0
var rows := {}                # column key -> chosen row
var slide := 0.0              # column position on screen, and its speed
var rush := 0.0
var roll := {}                # column key -> list position on screen
var swiped := false

func set_tiles(list: Array):
	super.set_tiles(list)
	var key: String = columns[col].key if col < columns.size() else START
	var first := columns.is_empty()
	columns = columns_for.call() if columns_for.is_valid() else []
	for i in columns.size():
		if columns[i].key == key: col = i
	col = clampi(col, 0, maxi(0, columns.size() - 1))
	for c in columns:
		rows[c.key] = clampi(rows.get(c.key, 0), 0, maxi(0, c.items.size() - 1))
		if not roll.has(c.key): roll[c.key] = float(rows[c.key])
	if first: slide = col
	rows[START] = index
	sync()

# The rest of the launcher follows `index`, the chosen game.
func sync():
	if tiles.is_empty(): return
	index = clampi(rows.get(START, 0), 0, tiles.size() - 1)
	target = index

func select_key(cat: String, key: String):
	super.select_key(cat, key)
	rows[START] = index
	roll[START] = float(index)

func here() -> Dictionary:
	return columns[col] if col < columns.size() else {}

func chosen() -> Dictionary:
	var c := here()
	if c.is_empty() or c.items.is_empty(): return {}
	return c.items[clampi(rows[c.key], 0, c.items.size() - 1)]

func on_games() -> bool:
	return here().get("key", "") == START and not tiles.is_empty()

func has_options() -> bool:
	return on_games() and super.has_options()

func across(way: int):
	var next := clampi(col + way, 0, columns.size() - 1)
	if next == col: return
	col = next
	ticker = 0.0
	moved()

func down(way: int):
	var c := here()
	if c.is_empty() or c.items.is_empty(): return
	var next := clampi(rows[c.key] + way, 0, c.items.size() - 1)
	if next == rows[c.key]: return
	rows[c.key] = next
	if c.key == START:
		sync()
		ticker = 0.0
	moved()

func move(delta: int):
	across(delta)

func activate():
	var item := chosen()
	if item.is_empty() or launching: return
	if here().key == START and item.has("tile"):
		launching = true
		lively = 4.0
	elif item.has("act"): item.act.call()

func handle(e: InputEvent) -> bool:
	if launching or waiting: return true
	if not menu.is_empty(): return super.handle(e)
	if not e.is_pressed() and not e is InputEventJoypadMotion: return false
	if pushed(e, "ui_left"): hold(-1)
	elif pushed(e, "ui_right"): hold(1)
	elif pushed(e, "ui_up", true): down(-1)
	elif pushed(e, "ui_down", true): down(1)
	elif e.is_action_pressed("ui_accept"): activate()
	elif e.is_action_pressed("ui_cancel"):
		if here().get("key", "") == START: ask_exit()
		for i in columns.size():
			if columns[i].key == START and i != col: across(i - col)
	elif (e is InputEventJoypadButton and e.button_index == JOY_BUTTON_Y) or (e is InputEventKey and e.keycode == KEY_TAB): open_menu()
	else: return false
	return true

func _gui_input(e):
	if launching or waiting: return
	if e is InputEventMouseButton:
		lively = 4.0
		if not menu.is_empty() and e.button_index != MOUSE_BUTTON_LEFT:
			accept_event()
			return
		if e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_UP: down(-1)
		elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_DOWN: down(1)
		elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_LEFT: across(-1)
		elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_RIGHT: across(1)
		elif e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				pressed_at = e.position
				swiped = false
			else:
				if not swiped and pressed_at != Vector2.INF: tap(e.position)
				pressed_at = Vector2.INF
		accept_event()
	elif e is InputEventMouseMotion and pressed_at != Vector2.INF and menu.is_empty():
		var d: Vector2 = e.position - pressed_at
		if absf(d.x) > 90.0 and absf(d.x) > absf(d.y):
			across(-int(signf(d.x)))
			swiped = true
			pressed_at = e.position
		elif absf(d.y) > 62.0:
			down(-int(signf(d.y)))
			swiped = true
			pressed_at = e.position

func tap(p: Vector2):
	if not menu.is_empty(): return super.tap(p)
	for i in range(hits.size() - 1, -1, -1):
		var h = hits[i]
		if not h[0].has_point(p): continue
		match h[1]:
			"column":
				if h[2] == col: return
				across(h[2] - col)
				return
			"row":
				if rows[here().key] == h[2]: activate()
				else: down(h[2] - rows[here().key])
				return
			"play":
				activate()
				return
	super.tap(p)

func _process(delta: float):
	if not is_visible_in_tree(): return
	delta = minf(delta, 0.05)
	for i in 4:
		rush += ((col - slide)*150.0 - rush*21.0)*delta/4
		slide += rush*delta/4
	for key in roll: roll[key] = lerpf(roll[key], rows.get(key, 0), 1.0 - exp(-15.0*delta))
	super._process(delta)

# The case of the chosen game, or its way to the camera when it starts.
func draw_chosen(c: Vector2, s: float, a: float):
	if tiles.is_empty(): return
	var turn := -0.34 + sin(t*0.8)*0.16
	if launching:
		c = c.lerp(size/2.0, ease(zoom, 0.5))
		s *= 1.0 + 1.5*zoom*zoom
		turn *= 1.0 - zoom
		a *= 1.0 - clampf((zoom - 0.6)/0.4, 0.0, 1.0)*0.6
	c.y += sin(t*1.2)*6.0
	var g := CARD*s*(1.8 + 0.07*sin(t*2.1))
	draw_texture_rect(halo, Rect2(c - g/2.0, g), false, Color(1, 1, 1, a))
	if not light: draw_case(tiles[index], c, s, turn, Color(1, 1, 1, a), 1.0, true)
	draw_case(tiles[index], c, s, turn, Color(1, 1, 1, a), 1.0)
	hits.append([Rect2(c - CARD*s/2.0, CARD*s), "play", 0])

func hint() -> String:
	return Signs.word("Cross  Select     Triangle  ", true) + "Options     " + Signs.word("◀ ▶ Sections     ▲ ▼ List     Share  Friends     Circle  Exit", true)

func count_of(key: String) -> int:
	return int(badges.get(key, 0))

func bubble(at: Vector2, n: int, a: float):
	if n <= 0: return
	draw_circle(at, 11, Color(Color("ff5a5f"), a), true, -1.0, true)
	text(at + Vector2(-11, 5), str(n), 13, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_CENTER, 22, bold, false)
