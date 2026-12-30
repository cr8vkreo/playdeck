extends Control
# Side-scrolling home screen, the "Station" theme and what the others build
# on (home_ribbon.gd, home_edge.gd). Game cases ride an endless belt: they swing
# towards the centre in 3D as they pass, titles fly by at a different speed,
# and nothing ever sits completely still. Swipe, wheel, stick, D-pad and
# arrow keys all scroll; down reaches the buttons, up the system bar with
# the party, clips, friends, updates, Wi-Fi and settings; confirm opens;
# Triangle / Y (or Tab) shows options. Fills any screen shape.
# The library fills `tiles` and answers the signals.
const Signs := preload("signs.gd")
const Look = preload("look.gd")
const Picture = preload("picture.gd")
signal activated(cat_key, item_key)
signal option_chosen(cat_key, item_key, option_key)

const WHITE := Color(1, 1, 1)
const CARD := Vector2(288, 400)
const REACH := 5
# System bar: [icon, key, label]
const BAR := [["store", "store", "Store"], ["party", "party", "Party"], ["clips", "clips", "Clips"], ["trophy", "trophies", "Trophies"], ["friends", "friends", "Friends"], ["download", "updates", "Updates"], ["wifi", "wifi", "Wi-Fi"], ["settings", "settings", "Settings"], ["power", "exit", "Exit"]]

# Each tile: {cat, key, title, tag, sub, cover (Texture2D) or icon (mark id),
# badge, ribbon, buttons: [[key, label]], news}
var tiles := []
var options_for: Callable
var index := 0
var target := 0              # unwrapped, so the belt can loop for ever
var pos := 0.0
var vel := 0.0
var row := 0                 # -1 system bar, 0 cases, 1 buttons
var button_index := 0
var bar_index := 0
var bar_open := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var hover := -1
var badges := {}             # system bar key -> count
var settings_for: Callable
var menu_title := ""
var menu_cat := ""           # "settings" when the menu is not about a game
var menu := []
var menu_row := 0
var menu_open := 0.0
var status := ""
var profile := ""
var online := false
var light := false
var entrance := 0.0          # cases fly in from the right
var waiting := false         # held back while the start-up intro plays
var zoom := 0.0              # the chosen case rushes the camera
var launching := false
var lively := 4.0            # seconds left at the full frame rate
var ticker := 0.0
var row_glow := 0.0
var font := FontVariation.new()
var bold := FontVariation.new()
var display := FontVariation.new()
var emblem: Texture2D            # the turning mark, from emblem.gd
var columns_for: Callable        # the lists the other themes show
var picture := ""
var halo := GradientTexture2D.new()
var faces := {}
var marks := []
var hits := []
var held := {}
var hold_dir := 0
var hold_time := 0.0
var pressed_at := Vector2.INF
var dragging := false
var t := 0.0
# A case that stays chosen turns over and shows the game being played.
const SETTLE := 1.7          # seconds before it turns
const SHOWN := 26.0          # and how long until it turns back to rest
var flips := true            # Personalize
var idle := 0.0
var flip := 0.0              # 0 the front, 1 the back
var back: SubViewport
var back_of := ""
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
	halo.gradient = Gradient.new()
	paint()
	halo.gradient.offsets = PackedFloat32Array([0, 0.5, 1])
	halo.fill = GradientTexture2D.FILL_RADIAL
	halo.fill_from = Vector2(0.5, 0.5)
	halo.fill_to = Vector2(1.0, 0.5)
	halo.width = 128
	halo.height = 128
	layer.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	layer.mouse_filter = MOUSE_FILTER_IGNORE
	layer.draw.connect(func ():
		cv = layer
		draw_menu()
		cv = self)
	add_child(layer)

# Takes the chosen colours.
func paint():
	var c := Look.accent
	halo.gradient.colors = PackedColorArray([Color(c.lerp(Color.WHITE, 0.1), 0.75), Color(c.lerp(Look.glow, 0.35), 0.25), Color(Look.glow, 0)])

# ---- Tiles -----------------------------------------------------------------

func set_tiles(list: Array):
	var key = current().get("key", "")
	var cat = current().get("cat", "")
	var count = tiles.size()
	tiles = list
	var found = clampi(index, 0, maxi(0, tiles.size() - 1))
	for i in tiles.size():
		if tiles[i].key == key and tiles[i].cat == cat: found = i
	if tiles.size() != count or found != index: jump(found)
	button_index = clampi(button_index, 0, current().get("buttons", []).size())
	bake()

func jump(i: int):
	index = i
	target = i
	pos = float(i)
	vel = 0.0

func select_key(cat: String, key: String):
	for i in tiles.size():
		if tiles[i].cat == cat and tiles[i].key == key and i != index: jump(i)

func current() -> Dictionary:
	return tiles[index] if index < tiles.size() else {}

# Draw each case face once; reuse it until its text or art changes.
func bake():
	var keep := {}
	for tile in tiles:
		var id = str([tile.cat, tile.key, tile.title, tile.get("badge", ""), tile.get("ribbon", ""), tile.get("cover"), tile.get("ink")])
		tile.face = id
		keep[id] = true
		if faces.has(id): continue
		var view := SubViewport.new()
		view.size = Vector2i(540, 750)
		view.size_2d_override = Vector2i(364, 504)
		view.size_2d_override_stretch = true
		view.transparent_bg = true
		view.disable_3d = true
		view.render_target_update_mode = SubViewport.UPDATE_ONCE
		# A clear margin round the face lets filtering smooth its edges.
		var face = preload("case.gd").new(tile)
		face.position = Vector2(2, 2)
		view.add_child(face)
		add_child(view)
		faces[id] = view
	for id in faces.keys():
		if keep.has(id): continue
		faces[id].queue_free()
		faces.erase(id)

func enter():
	entrance = 0.0
	waiting = false
	launching = false
	zoom = 0.0
	lively = 4.0

# ---- The other side --------------------------------------------------------

func turn_over(delta: float):
	var tile := current()
	var ready := flips and not light and not launching and not waiting and entrance >= 1.0 and tile.get("film") != null and row != -1 and menu.is_empty() and watching() and absf(target - pos) < 0.02
	idle = idle + delta if ready else 0.0
	var want := idle > SETTLE and idle < SETTLE + SHOWN
	var id := str(tile.get("key", ""))
	# Another clip for the same game waits until the case shows its front.
	if want and flip <= 0.0 and (back_of != id or back.get_child(0).tile.film != tile.film): open_back(tile, id)
	flip = move_toward(flip, 1.0 if want and back_of == id else 0.0, delta*(1.7 if want else 3.4))
	var on := flip > 0.0
	if back:
		var mode := SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
		if back.render_target_update_mode != mode:
			back.render_target_update_mode = mode
			back.get_child(0).roll(on)
	if on: lively = maxf(lively, 0.4 if flip < 1.0 else 0.0)

func watching() -> bool:
	return not get_window() or get_window().has_focus()

func open_back(tile: Dictionary, id: String):
	if back: back.queue_free()
	back = SubViewport.new()
	back.size = Vector2i(540, 750)
	back.size_2d_override = Vector2i(364, 504)
	back.size_2d_override_stretch = true
	back.transparent_bg = true
	back.disable_3d = true
	back.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var side = preload("flipside.gd").new(tile, tile.film)
	side.position = Vector2(2, 2)
	back.add_child(side)
	add_child(back)
	back_of = id

# How far round the case is, eased so it swings and settles.
func half_turn() -> float:
	return PI*(flip*flip*(3.0 - 2.0*flip))

# ---- Input -----------------------------------------------------------------

func moved():
	lively = 4.0
	idle = 0.0
	if get_parent().has_method("sound"): get_parent().sound(get_parent().tap)

func move(delta: int):
	if row == -1:
		var b = clampi(bar_index + delta, 0, BAR.size() - 1)
		if b == bar_index: return
		bar_index = b
	elif row == 0:
		if tiles.size() < 2: return
		var next = target + delta
		if tiles.size() < 3: next = clampi(next, 0, tiles.size() - 1)
		if next == target: return
		target = next
		index = posmod(target, tiles.size())
		button_index = 0
		ticker = 0.0
	else:
		var b = clampi(button_index + delta, 0, button_count() - 1)
		if b == button_index: return
		button_index = b
	moved()

func button_count() -> int:
	return current().get("buttons", []).size() + int(has_options())

func has_options() -> bool:
	var tile = current()
	return options_for.is_valid() and not tile.is_empty() and not options_for.call(tile.cat, tile.key).is_empty()

func activate():
	if row == -1: return press_bar(bar_index)
	var tile = current()
	if tile.is_empty() or launching: return
	var choice = "open"
	if row == 1:
		var buttons = tile.get("buttons", [])
		if button_index >= buttons.size():
			open_menu()
			return
		choice = buttons[button_index][0]
	if tile.cat == "games" and choice in ["open", "play"]:
		launching = true
		lively = 4.0
	elif choice == "open": activated.emit(tile.cat, tile.key)
	else: option_chosen.emit(tile.cat, tile.key, choice)

func open_menu():
	if not has_options(): return
	show_menu("", str(current().title), options_for.call(current().cat, current().key))

func open_settings(at := 0):
	show_menu("settings", "Settings", settings_for.call())
	menu_row = clampi(at, 0, menu.size() - 1)

func press_bar(i: int):
	row = -1
	bar_index = i
	if BAR[i][1] == "settings": open_settings()
	elif BAR[i][1] == "exit": ask_exit()
	else: activated.emit(BAR[i][1], "page")

# Leaving is one press away on every home screen, and asks once.
func ask_exit():
	show_menu("exit", "Are you sure?", [["quit", "Yes"], ["stay", "No"]])

func show_menu(cat: String, title: String, list: Array):
	menu_cat = cat
	menu_title = title
	menu = list
	menu_row = 0
	menu_open = maxf(menu_open, 0.01)
	moved()

func close_menu():
	menu = []

func choose(i: int):
	var choice = menu[i][0]
	var tile = current()
	close_menu()
	if menu_cat != "": option_chosen.emit(menu_cat, "", choice)
	else: option_chosen.emit(tile.cat, tile.key, choice)

# A stick reports many events while it is pushed; count the push once.
func pushed(e: InputEvent, action: String, echo := false) -> bool:
	if not e.is_action_pressed(action, echo): return false
	if e is InputEventJoypadMotion:
		if held.has(action): return false
		held[action] = true
	return true

# Returns true when the event was used.
func handle(e: InputEvent) -> bool:
	if launching or waiting: return true
	if not e.is_pressed() and not e is InputEventJoypadMotion: return false
	var options = (e is InputEventJoypadButton and e.button_index == JOY_BUTTON_Y) or (e is InputEventKey and e.keycode == KEY_TAB)
	if not menu.is_empty():
		if pushed(e, "ui_up", true): menu_row = posmod(menu_row - 1, menu.size()); moved()
		elif pushed(e, "ui_down", true): menu_row = posmod(menu_row + 1, menu.size()); moved()
		elif e.is_action_pressed("ui_accept"): choose(menu_row)
		elif e.is_action_pressed("ui_cancel") or pushed(e, "ui_left") or options: close_menu()
		else: return false
		return true
	if pushed(e, "ui_left"): hold(-1)
	elif pushed(e, "ui_right"): hold(1)
	elif pushed(e, "ui_down"):
		if row == -1 or (row == 0 and button_count() > 0):
			row += 1
			button_index = 0
			moved()
	elif row != 0 and e.is_action_pressed("ui_cancel"):
		row = 0
		moved()
	elif e.is_action_pressed("ui_cancel"): ask_exit()
	elif pushed(e, "ui_up"):
		if row > -1:
			row -= 1
			moved()
	elif e.is_action_pressed("ui_accept"): activate()
	elif options: open_menu()
	else: return false
	return true

func hold(dir: int):
	move(dir)
	hold_dir = dir
	hold_time = 0.38

func _gui_input(e):
	if launching or waiting: return
	if e is InputEventMouseButton:
		lively = 4.0
		if not menu.is_empty() and e.button_index != MOUSE_BUTTON_LEFT:
			accept_event()
			return
		if e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_LEFT]: row = 0; move(-1)
		elif e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_RIGHT]: row = 0; move(1)
		elif e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed: pressed_at = e.position
			else:
				if dragging: settle()
				elif pressed_at != Vector2.INF: tap(e.position)
				pressed_at = Vector2.INF
				dragging = false
		accept_event()
	elif e is InputEventMouseMotion and pressed_at == Vector2.INF:
		var was = hover
		hover = -1
		for h in hits:
			if h[1] == "bar" and h[0].has_point(e.position): hover = h[2]
		if hover != was: lively = maxf(lively, 1.0)
	elif e is InputEventMouseMotion and pressed_at != Vector2.INF and menu.is_empty() and tiles.size() > 1:
		if not dragging and absf(e.position.x - pressed_at.x) > 14: dragging = true
		if dragging:
			lively = 4.0
			row = 0
			pos -= e.relative.x/260.0
			vel = lerpf(vel, -e.velocity.x/260.0, 0.5)

# Let go of a swipe: carry on in the same direction, then lock to a case.
func settle():
	target = roundi(pos + clampf(vel*0.16, -3.0, 3.0))
	if tiles.size() < 3: target = clampi(target, 0, tiles.size() - 1)
	var was = index
	index = posmod(target, tiles.size())
	button_index = 0
	ticker = 0.0
	if index != was: moved()

func tap(p: Vector2):
	# An open menu or question has the whole screen: what lies under it is out of
	# reach, and a tap beside it only puts it away.
	var asked := not menu.is_empty()
	for i in range(hits.size() - 1, -1, -1):
		var h = hits[i]
		if asked and h[1] != "menu": continue
		if not h[0].has_point(p): continue
		match h[1]:
			"tile":
				row = 0
				if h[2] == target: activate()
				else: move(h[2] - target)
			"button":
				row = 1
				button_index = h[2]
				activate()
			"menu": choose(h[2])
			"bar": press_bar(h[2])
			"profile": activated.emit("profile", "page")
			"exit": ask_exit()
		return
	if not menu.is_empty(): close_menu()

# ---- Motion ----------------------------------------------------------------

func _process(delta: float):
	if not is_visible_in_tree():
		if back and back.render_target_update_mode != SubViewport.UPDATE_DISABLED:
			back.render_target_update_mode = SubViewport.UPDATE_DISABLED
			back.get_child(0).roll(false)
		flip = 0.0
		idle = 0.0
		return
	delta = minf(delta, 0.05)
	t += delta
	lively = maxf(0.0, lively - delta)
	for action in held.keys():
		if not Input.is_action_pressed(action): held.erase(action)
	if hold_dir != 0:
		if menu.is_empty() and Input.is_action_pressed("ui_right" if hold_dir > 0 else "ui_left"):
			hold_time -= delta
			if hold_time <= 0.0:
				move(hold_dir)
				hold_time = 0.13
		else: hold_dir = 0
	# A spring pulls the belt to the chosen case, with a slight overshoot.
	if not dragging:
		var steps := 4
		for i in steps:
			vel += ((target - pos)*120.0 - vel*17.0)*delta/steps
			pos += vel*delta/steps
	if not waiting: entrance = minf(1.0, entrance + delta/0.9)
	row_glow = move_toward(row_glow, 1.0 if row == 1 else 0.0, delta*6.0)
	for i in BAR.size():
		bar_open[i] = lerpf(bar_open[i], 1.0 if (row == -1 and bar_index == i) or hover == i else 0.0, 1.0 - exp(-14.0*delta))
	menu_open = move_toward(menu_open, 1.0 if not menu.is_empty() else 0.0, delta*6.0)
	ticker += delta
	turn_over(delta)
	if launching:
		zoom += delta/0.42
		if zoom >= 1.0:
			var tile = current()
			enter()
			activated.emit(tile.cat, tile.key)
	queue_redraw()
	layer.queue_redraw()
	if layer.get_index() != get_child_count() - 1: move_child(layer, -1)

# ---- Drawing ---------------------------------------------------------------

func icon(id: String, r: Rect2, col: Color, n: int) -> int:
	while marks.size() <= n:
		var fresh = preload("mark.gd").new("games", WHITE)
		add_child(fresh)
		marks.append(fresh)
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
	var n = draw_top()
	for i in range(n, marks.size()): marks[i].visible = false
	if tiles.is_empty(): return
	draw_belt()
	draw_titles()
	draw_buttons()
	draw_ticker()

func draw_belt():
	var count := tiles.size()
	var near := roundi(pos)
	var reach := mini(REACH, maxi(0, (count - 1)/2)) if count > 2 else count - 1
	var order := []
	for i in range(near - reach, near + reach + 1):
		if count < 3 and (i < 0 or i >= count): continue
		order.append(i)
	order.sort_custom(func (a, b): return absf(a - pos) > absf(b - pos))
	var come := 1.0 - pow(1.0 - entrance, 3.0)
	for i in order:
		var d := float(i) - pos
		var away := absf(d)
		var close := 1.0 - clampf(away, 0.0, 1.0)
		var c := Vector2(size.x/2.0, size.y*0.355)
		c.x += signf(d)*(262.0*minf(away, 1.0) + 208.0*maxf(away - 1.0, 0.0))
		c.x += (1.0 - come)*(size.x*0.75 + (d + reach)*170.0)
		c.y += sin(t*1.25 + i*1.3)*(5.0 + 3.0*close) + 14.0*(1.0 - close)
		var s := lerpf(0.72, 1.0, close*close*(3.0 - 2.0*close))*(1.0 - 0.04*row_glow*close)
		var turn := -clampf(d, -1.0, 1.0)*0.72 + sin(t*0.85 + i)*0.09*(0.4 + close) + clampf(vel*0.035, -0.35, 0.35)
		var alpha := clampf(maxi(reach, 1) + 0.6 - away, 0.0, 1.0)*come
		var fade := lerpf(0.62, 1.0, close)
		if launching:
			if i == target:
				s *= 1.0 + 1.6*zoom*zoom
				turn *= 1.0 - zoom
				alpha *= 1.0 - clampf((zoom - 0.6)/0.4, 0.0, 1.0)*0.6
			else: alpha *= 1.0 - zoom
		if close > 0.02:
			var g := CARD*s*(1.75 + 0.07*sin(t*2.1))
			draw_texture_rect(halo, Rect2(c - g/2.0, g), false, Color(1, 1, 1, close*alpha))
		if not light: draw_case(tiles[posmod(i, count)], c, s, turn, Color(fade, fade, fade, alpha), close, true)
		draw_case(tiles[posmod(i, count)], c, s, turn, Color(fade, fade, fade, alpha), close)
		var w := CARD.x*s*absf(cos(turn))
		hits.append([Rect2(c.x - w/2.0, c.y - CARD.y*s/2.0, w, CARD.y*s), "tile", i])

# One case, turned about its vertical axis. Cut into strips so the picture
# keeps correct perspective without a 3D scene. `mirror` draws the reflection.
func draw_case(tile: Dictionary, c: Vector2, s: float, turn: float, col: Color, close: float, mirror := false):
	var view = faces.get(tile.get("face", ""))
	if not view or col.a <= 0.01: return
	# Only the big one turns, never the small pictures in a list.
	var behind := false
	var away := 0.0
	if flip > 0.0 and s > 0.5 and str(tile.get("key", "")) == back_of:
		turn += half_turn()
		behind = cos(turn) < 0.0
		# It backs away while it turns, so its near corner stays clear of the name below.
		away = sin(PI*flip)
		s *= 1.0 - 0.10*away
		if behind: view = back
	const CUTS := 14
	var half := CARD*s/2.0
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var shine := PackedColorArray()
	var glint := PackedVector2Array()
	var ids := PackedInt32Array()
	var depth := lerpf(0.23, 0.09, close)
	var sweep := fposmod(t*0.32, 1.9) - 0.4
	for k in CUTS + 1:
		var u := float(k)/CUTS
		var a := (u - 0.5)*2.0
		var p := 1.0/(1.0 + a*half.x*sin(turn)/(620.0 + 1100.0*away))
		var x := c.x + a*half.x*cos(turn)*p
		var lit := 1.0 - 0.28*absf(sin(turn))*(1.0 - u if sin(turn) < 0.0 else u)
		var v := 1.0 - u if behind else u
		var tint := Color(col.r*lit, col.g*lit, col.b*lit, col.a)
		if mirror:
			var y := c.y + half.y*p + 8.0
			pts.append(Vector2(x, y))
			pts.append(Vector2(x, y + half.y*2.0*depth*p))
			uvs.append(Vector2(v, 1.0))
			uvs.append(Vector2(v, 1.0 - depth))
			cols.append(Color(tint, col.a*0.32))
			cols.append(Color(tint, 0.0))
		else:
			pts.append(Vector2(x, c.y - half.y*p))
			pts.append(Vector2(x, c.y + half.y*p))
			uvs.append(Vector2(v, 0.0))
			uvs.append(Vector2(v, 1.0))
			cols.append(tint)
			cols.append(tint)
			var rim := clampf(minf(u, 1.0 - u)*14.0, 0.0, 1.0)
			glint.append(Vector2(x, c.y - half.y*p + 3.0))
			glint.append(Vector2(x, c.y + half.y*p - 3.0))
			for e in 2:
				var gap := (u + e*0.25 - sweep)/0.11
				shine.append(Color(1, 1, 1, 0.34*exp(-gap*gap)*close*rim*col.a))
		if k < CUTS:
			var b := k*2
			ids.append_array([b, b + 2, b + 1, b + 1, b + 2, b + 3])
	var rid := get_canvas_item()
	RenderingServer.canvas_item_add_triangle_array(rid, ids, pts, cols, uvs, PackedInt32Array(), PackedFloat32Array(), view.get_texture().get_rid())
	if not mirror and close > 0.05: RenderingServer.canvas_item_add_triangle_array(rid, ids, glint, shine)

# Titles live on a faster belt than the cases, so they rush past.
func draw_titles():
	var count := tiles.size()
	var y := size.y*0.355 + 296.0
	for i in [floori(pos), floori(pos) + 1]:
		if count < 2 and i != 0: continue
		var tile = tiles[posmod(i, count)]
		var d := float(i) - pos
		var a := clampf(1.0 - absf(d)*1.9, 0.0, 1.0)*entrance*(1.0 - zoom)
		if a <= 0.0: continue
		var line = str(tile.get("tag", "")) if tile.get("tag", "") != "" else str(tile.get("sub", ""))
		text(Vector2(d*980.0, y), str(tile.title).to_upper(), 58, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_CENTER, size.x, display)
		text(Vector2(d*1250.0, y + 29), line, 17, Color(Look.accent.lerp(WHITE, 0.6), a), HORIZONTAL_ALIGNMENT_CENTER, size.x, font)

func draw_buttons():
	var buttons = current().get("buttons", [])
	var widths := []
	var total := 0.0
	for b in buttons:
		var w := maxf(150.0, bold.get_string_size(b[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 60.0)
		widths.append(w)
		total += w + 14.0
	var more := has_options()
	if more: total += 54.0 + 14.0
	total -= 14.0
	# They rise into place once the belt slows down.
	var calm := clampf(1.0 - absf(target - pos)*2.2, 0.0, 1.0)*entrance*(1.0 - zoom)
	var x := (size.x - total)/2.0
	var y := size.y*0.355 + 346.0 + (1.0 - calm)*26.0
	for i in buttons.size():
		var r := Rect2(x, y, widths[i], 54)
		var focused: bool = row == 1 and button_index == i
		pill(r, Color(1, 1, 1, (0.97 if i == 0 else 0.17)*calm), focused, calm)
		text(Vector2(x, y + 35), buttons[i][1], 20, Color(Look.ink if i == 0 else WHITE, calm), HORIZONTAL_ALIGNMENT_CENTER, widths[i], bold, i != 0)
		if calm > 0.5: hits.append([r, "button", i])
		x += widths[i] + 14.0
	if more:
		var r := Rect2(x, y, 54, 54)
		pill(r, Color(1, 1, 1, 0.17*calm), row == 1 and button_index == buttons.size(), calm)
		for k in 3: draw_circle(Vector2(x + 16 + k*11, y + 27), 3, Color(1, 1, 1, calm), true, -1.0, true)
		if calm > 0.5: hits.append([r, "button", buttons.size()])

func hint() -> String:
	return Signs.word("Cross  Select     Triangle  ", true) + "Options     " + Signs.word("▲ Menu bar     Share  Friends     Circle  Exit", true)

# A news line that keeps rolling along the bottom.
func draw_ticker():
	var y := size.y - 62.0
	var line: String = status if status != "" else str(current().get("news", ""))
	var x := 56.0
	var room := size.x - 112.0
	var a := entrance*(1.0 - zoom)
	if line != "":
		draw_rect(Rect2(0, y - 25, size.x, 38), Color(Look.dark, 0.42*a))
		var w := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 90.0
		if status != "":
			text(Vector2(0, y), line, 16, Color(1, 1, 1, 0.95*a), HORIZONTAL_ALIGNMENT_CENTER, size.x)
		else:
			var at := -fposmod(ticker*62.0, w)
			while at < size.x:
				text(Vector2(at + x, y), line, 16, Color(Look.accent.lerp(WHITE, 0.75), 0.95*a))
				at += w
	text(Vector2(x, size.y - 17), hint(), 14, Color(1, 1, 1, 0.65*a), HORIZONTAL_ALIGNMENT_CENTER, room)

func draw_brand(at: Vector2, a: float):
	if emblem: draw_texture_rect(emblem, Rect2(at.x - 18, at.y - 41, 116, 81), false, Color(1, 1, 1, a))

# Clock and the player's picture, ending at `right`. Returns where they start.
func draw_status(right: float, y: float, a: float, ink := WHITE, named := false) -> float:
	var clock := clock_text()
	var cw := bold.get_string_size(clock, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	text(Vector2(right - cw, y + 8), clock, 22, Color(ink, a), HORIZONTAL_ALIGNMENT_LEFT, -1, bold, ink == WHITE)
	var px := right - cw - 64.0
	Picture.paint(self, Vector2(px + 22, y), 22, picture, profile, a)
	draw_circle(Vector2(px + 38, y + 16), 7, Color(Look.deep, a), true, -1.0, true)
	draw_circle(Vector2(px + 38, y + 16), 5, Color(Color("3dffa0") if online else Look.muted.darkened(0.2), a), true, -1.0, true)
	hits.append([Rect2(px - 4, y - 24, 52, 50), "profile", 0])
	if named:
		var nw := bold.get_string_size(profile, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		text(Vector2(px - 14 - nw, y + 7), profile, 18, Color(ink, a), HORIZONTAL_ALIGNMENT_LEFT, -1, bold, ink == WHITE)
		return px - 14 - nw
	return px

# The way out, always in the same corner. Returns where it starts.
func draw_power(right: float, y: float, a: float) -> float:
	var r := Rect2(right - 98.0, y - 22.0, 98.0, 44.0)
	var on := row == -1 and bar_index == BAR.size() - 1
	pill(r, Color(1, 1, 1, lerpf(0.16, 0.97, bar_open[BAR.size() - 1])*a), on, a)
	text(Vector2(r.position.x + 43, y + 7), "Exit", 18, Color(WHITE.lerp(Look.ink, bar_open[BAR.size() - 1]), a), HORIZONTAL_ALIGNMENT_LEFT, -1, bold, not on)
	hits.append([r, "exit" if get_script().resource_path != "res://home.gd" else "bar", BAR.size() - 1])
	return r.position.x - 26.0

func draw_top() -> int:
	var a := entrance*(1.0 - zoom)
	var n := 0
	draw_brand(Vector2(52, 46), a)
	var px := draw_status(draw_power(size.x - 40.0, 46.0, a), 46.0, a)
	n = icon("power", Rect2(size.x - 40.0 - 98.0 + 15.0, 36.0, 20, 20), Color(Look.ink if row == -1 and bar_index == BAR.size() - 1 else WHITE, a), n)
	# The highlighted icon opens into a pill with its name.
	var ix := px - 26.0
	for i in range(BAR.size() - 2, -1, -1):
		var o: float = bar_open[i]
		var name_w := bold.get_string_size(BAR[i][2], HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 12.0
		var w := 48.0 + name_w*o
		ix -= w
		var r := Rect2(ix, 22, w, 48)
		var on := row == -1 and bar_index == i
		pill(r, Color(1, 1, 1, lerpf(0.12, 0.97, o)*a), on, a)
		var ink := WHITE.lerp(Look.ink, o)
		n = icon(BAR[i][0], Rect2(ix + 13, 35, 22, 22), Color(ink, a), n)
		if o > 0.35:
			text(Vector2(ix + 44, 53), BAR[i][2], 18, Color(ink, a*clampf((o - 0.35)*2.0, 0, 1)), HORIZONTAL_ALIGNMENT_LEFT, -1, bold, false)
		var count := int(badges.get(BAR[i][1], 0))
		if count > 0:
			draw_circle(Vector2(ix + w - 6, 26), 10, Color(Color("2fd98a") if BAR[i][1] in ["friends", "party"] else Color("ff5a5f"), a), true, -1.0, true)
			text(Vector2(ix + w - 16, 31), str(count), 13, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_CENTER, 20, bold, false)
		hits.append([r, "bar", i])
		ix -= 10.0
	return n

func rounded(r: Rect2, rad: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var corners = [[r.end - Vector2(rad, rad), 0.0], [Vector2(r.position.x + rad, r.end.y - rad), PI/2], [r.position + Vector2(rad, rad), PI], [Vector2(r.end.x - rad, r.position.y + rad), PI*1.5]]
	for c in corners:
		for k in 9:
			var a = c[1] + k*(PI/2)/8.0
			pts.append(c[0] + Vector2(cos(a), sin(a))*rad)
	return pts

func pill(r: Rect2, fill: Color, focused: bool, a: float):
	draw_colored_polygon(rounded(r, r.size.y/2 - 0.5), fill)
	if focused:
		var ring = rounded(r.grow(5), r.size.y/2 + 4.5)
		ring.append(ring[0])
		draw_polyline(ring, Color(1, 1, 1, (0.7 + 0.3*sin(t*4.0))*a), 3.0, true)

func draw_menu():
	if menu_open <= 0.0: return
	cv.draw_rect(Rect2(Vector2.ZERO, size), Color(Look.dark, 0.5*menu_open))
	var w := 420.0
	var x := size.x - w*ease(menu_open, 0.4)
	cv.draw_rect(Rect2(x, 0, w + 4, size.y), Color(Look.deep, 0.97))
	cv.draw_rect(Rect2(x, 0, 3, size.y), Look.accent)
	var top := size.y/2.0 - 190.0
	text(Vector2(x + 40, top), menu_title, 28, WHITE, HORIZONTAL_ALIGNMENT_LEFT, w - 80, bold)
	for i in menu.size():
		var r := Rect2(x + 24, top + 36 + i*64, w - 48, 54)
		var sel := i == menu_row
		if sel: cv.draw_colored_polygon(rounded(r, 12), Color(1, 1, 1, 0.16 + 0.05*sin(t*4.0)))
		text(Vector2(x + (54 if sel else 48), r.position.y + 35), menu[i][1], 20, Color(1, 1, 1, 1.0 if sel else 0.8), HORIZONTAL_ALIGNMENT_LEFT, w - 96, bold if sel else font)
		hits.append([r, "menu", i])

func text(p: Vector2, s: String, px: int, col: Color, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0, f: Font = null, shadow := true):
	var use = f if f else font
	if shadow: cv.draw_string(use, p + Vector2(0, 2), s, align, width, px, Color(Look.dark, 0.5*col.a))
	cv.draw_string(use, p, s, align, width, px, col)

static func clock_text() -> String:
	var now = Time.get_datetime_dict_from_system()
	return "%d:%02d %s" % [(now.hour + 11) % 12 + 1, now.minute, "AM" if now.hour < 12 else "PM"]
