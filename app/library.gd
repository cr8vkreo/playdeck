extends Control
# White and turquoise home screen, in the spirit of a console dashboard.
const MINT = Color("13bfb2")
const INK = Color("ffffff")
const TEXT = Color("15212c")
const PANEL = Color(1, 1, 1, 0.82)
const CARD = Color("e7eff2")
const MUTED = Color("6b7d8c")
const LINE = Color("d5e2e7")
const ART = {"ringside_i": preload("city.jpg"), "ringside": preload("dark.jpg"), "corner": preload("corner.jpg")}
const ICON = preload("icon.svg")
var vault = preload("vault.gd").new()
var wifi = preload("wifi.gd").new()
var releases = preload("releases.gd").new()
var duel = preload("duel.gd").new()
var room_edit: LineEdit
var room_draft = ""
var friends = preload("friends.gd").new()
var alias_edit: LineEdit
var code_edit: LineEdit
var nick_draft := ""
var code_draft := ""
var friend_page = 0
var friend_index = 0
var progress_label: Label
const TABS = [0, 4, 1, 3, 2]
const DEFAULT_LAN = "Play offline or connect to a host on the same Wi-Fi."
var playing = false
var game
var overlay
var pad
var tab = 0
var selected = "ringside"
var page = 0
var update_page = 0
var details = false
var host_index = 0
var ui = Control.new()
var ip: LineEdit
var pin: LineEdit
var font = FontVariation.new()
var title_font = FontVariation.new()
var focus_target
var note = ""
var low = OS.has_feature("mobile")
var last_ip = ""
var last_code = ""
var confirm_id = ""
var picker: FileDialog
var inbox := ""
var next_scan := 0
var stamps := {}

var click := AudioStreamPlayer.new()
var tap: AudioStreamWAV
var go: AudioStreamWAV
var started_at := 0
var hero: TextureRect
var splash: Control
var backdrop = preload("backdrop.gd").new()
var clock_label: Label
var tile_focus := false


func _ready():
	font.base_font = ThemeDB.fallback_font
	font.variation_embolden = 0.68
	title_font.base_font = ThemeDB.fallback_font
	title_font.variation_embolden = 1.08
	title_font.variation_transform = Transform2D(Vector2(0.88, 0), Vector2(-0.1, 1), Vector2.ZERO)
	add_child(backdrop)
	add_child(ui)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(wifi)
	wifi.setup(vault)
	add_child(duel)
	duel.changed.connect(on_change)
	duel.launch_match.connect(launch)
	duel.closed.connect(exit_match)
	add_child(friends)
	friends.setup(wifi.config)
	nick_draft = friends.nickname
	friends.changed.connect(friend_change)
	selected = wifi.config.get_value("display", "last", "ringside")
	add_child(releases)
	releases.setup(wifi.config, vault)
	releases.changed.connect(on_change)
	last_ip = wifi.address
	last_code = wifi.code
	wifi.changed.connect(wifi_change)
	get_window().files_dropped.connect(dropped)
	inbox = wifi.config.get_value("host", "inbox", "")
	low = wifi.config.get_value("display", "low", low)
	Engine.max_fps = 30
	tap = tone(2300.0, 0.035, 160.0)
	go = tone(660.0, 0.26, 9.0, 1.5)
	click.volume_db = -17
	add_child(click)
	get_viewport().gui_focus_changed.connect(func (_c): sound(tap))
	backdrop.still = low
	refresh()
	if DisplayServer.get_name() != "headless":
		add_child(preload("boot.gd").new())

func tone(freq: float, seconds: float, decay: float, step := 1.0) -> AudioStreamWAV:
	var rate := 22050
	var count := int(rate * seconds)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		var t := float(i) / rate
		var f := freq * (step if t > seconds * 0.3 else 1.0)
		var v := sin(TAU * f * t) * exp(-t * decay) * minf(1, t * 800) * minf(1, (count - i) / 120.0)
		data.encode_s16(i * 2, int(20000 * v))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav

func sound(stream):
	if playing or DisplayServer.get_name() == "headless": return
	click.stream = stream
	click.play()


func stats(id) -> Dictionary:
	return wifi.config.get_value("stats", id, {"last": 0, "seconds": 0, "plays": 0})


func wifi_change():
	if not playing and wifi.peer == null and releases.auto and not releases.offers.is_empty():
		releases.call_deferred("install_next")
	on_change()

func friend_change():
	if playing: return
	if tab == 3 and not friends.incoming.is_empty():
		get_viewport().gui_release_focus()
	on_change()

func on_change():
	if playing: return
	if get_viewport().gui_get_focus_owner() is LineEdit: return
	call_deferred("refresh")

func _notification(what):
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if playing: leave()
		elif tab or details: change(0)
		else: get_tree().quit()

func _input(e):
	if playing or not e.is_pressed() or (e is InputEventKey and e.echo): return
	if get_viewport().gui_get_focus_owner() is LineEdit:
		if e.is_action_pressed("ui_cancel"):
			get_viewport().gui_release_focus()
			refresh()
			get_viewport().set_input_as_handled()
		return

	var k = e.keycode if e is InputEventKey else -1
	var b = e.button_index if e is InputEventJoypadButton else -1
	if b == JOY_BUTTON_LEFT_SHOULDER or k == KEY_PAGEUP: change(TABS[posmod(TABS.find(tab) - 1, TABS.size())])
	elif b == JOY_BUTTON_RIGHT_SHOULDER or k == KEY_PAGEDOWN: change(TABS[posmod(TABS.find(tab) + 1, TABS.size())])
	elif e.is_action_pressed("ui_cancel"): change(0)

func box(c: Color, r := 13, edge := Color.TRANSPARENT, w := 0):
	var b = StyleBoxFlat.new()
	b.bg_color = c
	b.set_corner_radius_all(r)
	b.set_border_width_all(w)
	b.border_color = edge
	return b

func panel(x, y, w, h, col, r := 13):
	var p = Panel.new()
	p.mouse_filter = MOUSE_FILTER_IGNORE
	p.position = Vector2(x, y)
	p.size = Vector2(w, h)
	var style = box(col, r)
	if col.a > 0.5 and col.a < 0.99 or col == PANEL:
		style.shadow_color = Color(0.05, 0.3, 0.33, 0.10)
		style.shadow_size = 18
		style.shadow_offset = Vector2(0, 6)
	p.add_theme_stylebox_override("panel", style)
	ui.add_child(p)
	return p

func label(x, y, w, h, s, sz, col = TEXT, bold = false, wrap = false):
	var l = Label.new()
	l.mouse_filter = MOUSE_FILTER_IGNORE
	l.position = Vector2(x, y)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_color", col)
	l.add_theme_font_size_override("font_size", sz)
	if bold: l.add_theme_font_override("font", font)
	if wrap: l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.clip_text = true
	l.text = s
	l.size = Vector2(w, h)
	ui.add_child(l)
	return l

func button(x, y, w, h, s, fn, accent = false, subtle = false):
	var b = Button.new()
	b.position = Vector2(x, y)
	b.custom_minimum_size = Vector2(w, h)
	b.size = Vector2(w, h)
	b.text = s
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", font)
	b.add_theme_font_size_override("font_size", 19)
	var r = mini(int(h / 2), 30)
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var c = MINT if accent else (Color.TRANSPARENT if subtle else Color(1, 1, 1, 0.9))
		if state == "hover" or state == "pressed": c = Color("2fd3c6") if accent else (Color(0.08, 0.75, 0.7, 0.10) if subtle else Color("f2fbfa"))
		if state == "disabled": c = Color("b7c9cf") if accent else Color(1, 1, 1, 0.5)
		var style = box(c, r) if state != "focus" else box(Color.TRANSPARENT, r, Color("0aa79b"), 3)
		if state == "normal" and not subtle:
			style.shadow_color = Color(0.05, 0.3, 0.33, 0.12)
			style.shadow_size = 8
			style.shadow_offset = Vector2(0, 3)
		b.add_theme_stylebox_override(state, style)
	for role in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(role, INK if accent else TEXT)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.9) if accent else MUTED)
	b.pressed.connect(fn)
	ui.add_child(b)
	return b

func image_at(tex, x, y, w, h):
	var img = TextureRect.new()
	img.position = Vector2(x, y)
	img.size = Vector2(w, h)
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	img.mouse_filter = MOUSE_FILTER_IGNORE
	img.texture = tex
	ui.add_child(img)
	return img

func art(tex, x, y, w, h, r := 18.0):
	var img = image_at(tex, x, y, w, h)
	img.material = ShaderMaterial.new()
	img.material.shader = preload("round.gdshader")
	img.material.set_shader_parameter("size", Vector2(w, h))
	img.material.set_shader_parameter("radius", r)
	return img

func mark(id, x, y, sz, col = MUTED):
	var icon = preload("mark.gd").new(id, col)
	icon.position = Vector2(x, y)
	icon.size = Vector2(sz, sz)
	ui.add_child(icon)

func gradient(x, y, w, h, colours, points, vertical = false):
	var tex = GradientTexture2D.new()
	tex.gradient = Gradient.new()
	tex.gradient.colors = PackedColorArray(colours)
	tex.gradient.offsets = PackedFloat32Array(points)
	tex.width = 2 if vertical else 256
	tex.height = 256 if vertical else 2
	tex.fill_to = Vector2.DOWN if vertical else Vector2.RIGHT
	var shade = image_at(tex, x, y, w, h)
	shade.stretch_mode = TextureRect.STRETCH_SCALE

func heading(x, y, w, h, s, sz):
	var l = label(x, y, w, h, s, sz)
	l.add_theme_font_override("font", preload("Display.ttf"))
	return l

func link(x, y, w, h, fn):
	var hit = button(x, y, w, h, "", fn, false, true)
	hit.add_theme_stylebox_override("hover", box(Color(0.08, 0.75, 0.7, 0.08), 12))
	hit.add_theme_stylebox_override("pressed", box(Color(0.08, 0.75, 0.7, 0.16), 12))
	hit.add_theme_stylebox_override("focus", box(Color.TRANSPARENT, 12, Color("0aa79b"), 3))
	return hit

func badge(x, y, s, col = MINT):
	return label(x, y, 300, 23, s, 14, col, true)

func refresh():
	if playing: return
	for offers in [wifi.pending, releases.offers]:
		for id in offers.keys():
			if not vault.newer(offers[id]): offers.erase(id)
	if is_instance_valid(ip):
		last_ip = ip.text
		last_code = pin.text
		ip = null
		pin = null
	if is_instance_valid(room_edit): room_draft = room_edit.text
	room_edit = null
	if is_instance_valid(alias_edit): nick_draft = alias_edit.text
	if is_instance_valid(code_edit): code_draft = code_edit.text
	code_edit = null
	alias_edit = null
	progress_label = null
	for n in ui.get_children():
		ui.remove_child(n)
		n.queue_free()
	focus_target = null
	clock_label = null
	panel(0, 0, 1280, 80, Color(1, 1, 1, 0.55), 0)
	panel(0, 79, 1280, 1, LINE, 0)
	image_at(ICON, 28, 18, 44, 44)
	heading(84, 12, 178, 56, "PLAYDECK", 28)
	link(19, 10, 230, 60, change.bind(0))
	var waiting = wifi.pending.keys()
	for id in releases.offers:
		if not waiting.has(id): waiting.append(id)
	var total = waiting.size() + int(releases.latest != "")
	var offset = 258
	for id in TABS:
		var w = [136, 150, 112, 140, 140][id]
		var active = tab == id
		var colour = MINT if active else MUTED
		if active: panel(offset, 18, w - 10, 44, Color(0.07, 0.75, 0.70, 0.13), 22)
		mark(["games", "download", "wifi", "friends", "play"][id], offset + 15, 30, 20, colour)
		label(offset + 43, 18, w - 50, 44, ["Library", "Updates", "Wi-Fi", "Friends", "Netplay"][id], 17, colour if active else TEXT, true)
		if (id == 1 and total) or (id == 3 and not friends.incoming.is_empty()):
			panel(offset + w - 30, 14, 20, 20, MINT, 10)
			label(offset + w - 30, 13, 20, 21, str(total) if id == 1 else "1", 12, INK, true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		link(offset, 18, w - 10, 44, change.bind(id))
		offset += w
	panel(1000, 20, 40, 40, MINT, 20)
	label(1000, 20, 40, 40, friends.nickname.left(1).to_upper(), 20, INK, true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel(1030, 50, 11, 11, Color("2fe08a") if friends.active() else Color("b7c6ce"), 6)
	label(1050, 16, 120, 26, friends.nickname, 16, TEXT, true)
	label(1050, 40, 120, 22, "Online on LAN" if friends.active() else "Offline", 13, MUTED)
	link(992, 12, 180, 56, change.bind(3))
	clock_label = label(1170, 18, 86, 44, Time.get_time_string_from_system().left(5), 22, TEXT, true)
	clock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	match tab:
		0: library()
		1: updates()
		2: network()
		3: friends_page()
		4: room_page()
	if focus_target and not focus_target.disabled: focus_target.grab_focus()

func change(id):
	if tab == 4 and id != 4 and duel.phase != "idle": duel.close()
	tab = id
	note = ""
	details = false
	confirm_id = ""
	refresh()

func select(id):
	tile_focus = false
	selected = id
	wifi.config.set_value("display", "last", id)
	wifi.config.save("user://wifi.cfg")
	details = false
	note = ""
	refresh()

func favorite():
	var favorites = wifi.config.get_value("display", "favorites", [])
	if selected in favorites: favorites.erase(selected)
	else: favorites.append(selected)
	wifi.config.set_value("display", "favorites", favorites)
	wifi.config.save("user://wifi.cfg")
	page = 0
	refresh()

func library():
	if vault.installed.is_empty():
		heading(63, 245, 950, 70, "YOUR LIBRARY IS EMPTY", 45)
		label(65, 316, 1060, 55, "Check GitHub for signed game downloads or import a .deck file.", 21, MUTED)
		focus_target = button(65, 400, 266, 59, "Open updates", change.bind(1), true)
		return
	if not vault.installed.has(selected): selected = vault.installed.keys()[0]
	var d = vault.installed[selected]
	var favorites = wifi.config.get_value("display", "favorites", [])
	var ids = vault.installed.keys()
	ids.sort_custom(func (a, b):
		if (a in favorites) != (b in favorites): return a in favorites
		return vault.installed[a].title.naturalnocasecmp_to(vault.installed[b].title) < 0)
	# Game row: console-style tiles, the selected one larger with a glow.
	var at = ids.find(selected)
	var first = clampi(at - 3, 0, maxi(0, ids.size() - 7))
	var x = 48
	var tile_button
	for i in range(first, mini(first + 7, ids.size())):
		var id = ids[i]
		var active = id == selected
		var s = 150 if active else 112
		var y = 100 if active else 119
		if active:
			panel(x - 6, y - 6, s + 12, s + 12, Color.WHITE, 26)
			panel(x - 6, y - 6, s + 12, s + 12, Color.TRANSPARENT, 26).add_theme_stylebox_override("panel", box(Color.TRANSPARENT, 26, MINT, 3))
		art(ART.get(id, ICON), x, y, s, s, 20 if active else 16)
		if id in favorites: mark("filled", x + s - 26, y + 8, 18, Color("ffd36b"))
		var pending = wifi.pending.has(id) or releases.offers.has(id)
		if pending: panel(x + 8, y + 8, 12, 12, MINT, 6)
		var hit = link(x - 4, y - 4, s + 8, s + 8, tile_pressed.bind(id))
		hit.focus_entered.connect(tile_focused.bind(id))
		if active: tile_button = hit
		x += s + 22
	label(x + 4, 140, 1232 - x, 40, d.title, 24, TEXT, true)
	label(x + 4, 176, 1232 - x, 30, "Update ready" if wifi.pending.has(selected) or releases.offers.has(selected) else d.genre.capitalize() + "   ·   v" + d.version, 16, MINT if wifi.pending.has(selected) or releases.offers.has(selected) else MUTED)
	if ids.size() > 7: label(48, 262, 400, 24, "%d games   ·   move left or right for more" % ids.size(), 14, MUTED)
	# Hero card: art on the right fading into white glass on the left.
	var card_y = 292
	panel(48, card_y, 1184, 270, PANEL, 28)
	var hero_art = art(ART.get(selected, ICON), 470, card_y, 762, 270, 28)
	hero = hero_art
	gradient(462, card_y, 430, 270, [Color(1, 1, 1, 1), Color(1, 1, 1, 0.6), Color(1, 1, 1, 0)], [0, 0.4, 1])
	var sub = {"ringside_i": "CITY GLOVES", "ringside": "AFTER DARK", "corner": "SPARRING CLUB"}.get(selected, d.genre)
	panel(88, card_y + 40, 26, 3, MINT, 2)
	label(124, card_y + 24, 330, 34, d.genre, 14, MINT, true)
	var title = d.title.to_upper()
	heading(84, card_y + 52, 520, 92, title, 70 if title.length() <= 11 else 46)
	var spaced = FontVariation.new()
	spaced.base_font = font
	spaced.spacing_glyph = 5
	label(88, card_y + 138, 400, 34, sub, 18, Color("0aa79b")).add_theme_font_override("font", spaced)
	focus_target = button(88, card_y + 186, 190, 58, "    PLAY", launch, true)
	focus_target.add_theme_font_size_override("font_size", 21)
	mark("play", 124, card_y + 205, 19, INK)
	var bx = 292
	if selected in ["ringside", "ringside_i"]:
		button(bx, card_y + 186, 132, 58, "Netplay", change.bind(4))
		bx += 146
	button(bx, card_y + 186, 132, 58, "Controls", show_info)
	bx += 146
	var star = button(bx, card_y + 186, 58, 58, "", favorite)
	star.tooltip_text = "Remove from favorites" if selected in favorites else "Add to favorites"
	mark("filled" if selected in favorites else "star", bx + 16, card_y + 202, 26, Color("f2b632") if selected in favorites else MUTED)
	if tile_focus and tile_button:
		focus_target = tile_button
	# Activity cards.
	var cy = 584
	panel(48, cy, 600, 132, PANEL, 22)
	label(76, cy + 14, 400, 34, "What’s new", 19, TEXT, true)
	label(76, cy + 50, 548, 74, d.notes, 16, MUTED, false, true).vertical_alignment = VERTICAL_ALIGNMENT_TOP
	panel(664, cy, 250, 132, PANEL, 22)
	mark("clock", 692, cy + 22, 18, MINT)
	badge(720, cy + 18, "PLAY TIME", MUTED)
	var st = stats(selected)
	var mins = int(st.seconds / 60)
	heading(690, cy + 50, 210, 48, ("%dh %02dm" % [mins / 60, mins % 60] if mins >= 60 else ("%d min" % mins if mins else ("< 1 min" if st.plays else "0 min"))), 34)
	label(692, cy + 96, 210, 26, d.players.to_lower(), 15, MUTED)
	panel(930, cy, 302, 132, PANEL, 22)
	panel(958, cy + 29, 10, 10, MINT, 5)
	label(978, cy + 16, 240, 34, "Installed   ·   v" + d.version + "   ·   Build " + str(d.build), 15, MUTED)
	var waiting = wifi.pending.has(selected) or releases.offers.has(selected)
	button(956, cy + 62, 250, 50, "Update available" if waiting else "Manage updates", change.bind(1), waiting)
	# Status line.
	mark("download", 50, 748, 18, MINT)
	var status = note if note != "" else releases.info
	if releases.restart_ready: status = "Restart Playdeck to finish updating."
	elif releases.latest != "" and not releases.busy: status = "Playdeck " + releases.latest + " available. Open Updates to install."
	progress_label = label(78, 734, 640, 46, status, 15, MUTED if note == "" else Color("c97a12"))
	link(40, 736, 690, 42, change.bind(1))
	button(780, 734, 200, 44, "Graphics   ·   " + ("Low" if low else "Auto"), toggle_low, false, true).add_theme_font_size_override("font_size", 15)
	label(990, 734, 242, 44, "Playdeck v" + releases.installed + "   /   " + system_name(), 14, MUTED).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	if details:
		for n in ui.get_children():
			if n is Button:
				n.focus_mode = Control.FOCUS_NONE
				n.mouse_filter = MOUSE_FILTER_IGNORE
		panel(0, 0, 1280, 800, Color(0.93, 0.97, 0.97, 0.85), 0)
		panel(223, 146, 834, 510, Color.WHITE, 28)
		label(266, 176, 734, 64, d.title + "   /   Controls", 31, TEXT, true)
		label(266, 244, 740, 192, d.controls, 21, TEXT, false, true)
		label(266, 439, 734, 89, "Press F10, hold Options / Start or tap Library to return. Touch controls appear during fights on mobile without a controller.", 17, MUTED, false, true)
		focus_target = button(266, 553, 174, 58, "Done", show_info, true)

# Moving along the game row changes the selection, like a console home screen.
func tile_focused(id):
	if id == selected or playing: return
	tile_focus = true
	selected = id
	wifi.config.set_value("display", "last", id)
	call_deferred("refresh")

func tile_pressed(id):
	if id == selected: launch()
	else: select(id)

func show_info():
	details = not details
	refresh()

func toggle_low():
	low = not low
	wifi.config.set_value("display", "low", low)
	wifi.config.save("user://wifi.cfg")
	refresh()

func flip(update, pages):
	if update: update_page = (update_page + 1) % pages
	else: page = (page + 1) % pages
	refresh()

func system_name():
	return "Ubuntu / Linux" if OS.get_name() == "Linux" else OS.get_name()

func updates():
	heading(45, 95, 450, 65, "UPDATES", 42)
	focus_target = button(969, 104, 266, 52, "Checking…" if releases.busy else "Check for updates", releases.check, true)
	focus_target.disabled = releases.busy or releases.restart_ready
	panel(45, 177, 1190, 148, PANEL, 9)
	image_at(ICON, 66, 198, 56, 56)
	label(142, 193, 670, 42, "Playdeck   ·   " + system_name() + "   ·   v" + releases.installed, 23, TEXT, true)
	label(143, 231, 760, 34, "GitHub   /   " + releases.REPO + "   /   Signed updates", 16, MUTED)
	progress_label = label(73, 268, 1127, 42, releases.info, 17, MINT)
	if releases.restart_ready:
		focus_target = button(930, 201, 279, 58, "Restart Playdeck", releases.restart, true)
	elif releases.latest != "":
		var word = "Install" if OS.get_name() in ["Android", "Linux"] else "Download"
		button(930, 201, 279, 58, word + " v" + releases.latest, releases.download_launcher, true).disabled = releases.busy
	elif releases.checked != "":
		label(924, 204, 281, 51, "Last checked   " + releases.checked, 17, MUTED).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	else:
		label(930, 204, 276, 51, "Checks every 30 minutes", 17, MUTED).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	label(45, 335, 508, 58, "Game downloads", 24, TEXT, true)
	button(887, 338, 348, 50, "Automatic updates   ·   " + ("On" if releases.auto else "Off"), func (): releases.set_auto(not releases.auto))
	var ids = releases.offers.keys()
	for id in wifi.pending:
		if not ids.has(id): ids.append(id)
	for id in vault.installed:
		if not ids.has(id): ids.append(id)
	var pages = maxi(1, ceili(ids.size() / 3.0))
	update_page = clampi(update_page, 0, pages - 1)
	if ids.is_empty(): label(45, 426, 1170, 79, "Check for updates to find games, or import a signed .deck file.", 20, MUTED)
	for i in mini(3, ids.size() - update_page * 3):
		var id = ids[update_page * 3 + i]
		var cur = vault.installed.get(id)
		var net = releases.offers.get(id)
		var lan = wifi.pending.get(id)
		var online = net != null and (lan == null or net.build >= lan.build)
		var d = net if online else (lan if lan != null else cur)
		var y = 401 + i * 88
		panel(45, y, 1190, 80, PANEL, 6)
		image_at(ART.get(id, ICON), 57, y + 9, 105, 62)
		label(183, y + 5, 400, 38, d.title, 20, TEXT, true)
		var version = "Installed   v" + cur.version + "   ·   Build " + str(cur.build) if cur else "New game"
		label(184, y + 40, 408, 29, version, 15, MUTED)
		if online or lan:
			label(591, y + 12, 339, 54, ("GitHub" if online else "Wi-Fi") + "   /   v" + d.version + "   ·   " + String.humanize_size(d.size), 17, MINT)
			var fn = releases.get_game.bind(id) if online else wifi.check.bind(id)
			button(976, y + 14, 232, 52, "Update" if cur else "Install", fn, true).disabled = releases.busy or wifi.peer != null
		else:
			label(593, y + 14, 330, 52, "Available offline", 17, MUTED)
			if cur.path.begins_with("user://"):
				button(976, y + 14, 232, 52, ("Confirm removal" if confirm_id == id else ("Undo update" if id in ART else "Remove build")), undo.bind(id))
			else: label(1038, y + 13, 159, 51, "Bundled", 17, MUTED)
	label(47, 665, 1188, 44, wifi.status if wifi.status != DEFAULT_LAN else "Game updates install in the library. Launcher updates require your approval.", 16, MUTED)
	if not OS.has_feature("mobile"):
		button(45, 721, 203, 53, "Import .deck", browse)
		button(263, 721, 207, 53, "Stop watching" if inbox != "" else "Watch folder", watch_folder)
	button(487, 721, 225, 53, "Check Wi-Fi host" if wifi.address != "" else "Wi-Fi sharing", check_feed)
	if inbox != "": label(732, 718, 256, 59, inbox.get_file(), 16, MUTED)
	if pages > 1: button(1001, 720, 234, 53, "Page %d of %d" % [update_page + 1, pages], flip.bind(true, pages))

func room_page():
	var idle = duel.phase == "idle"
	var lobby = duel.phase == "lobby"
	var match_game = vault.installed.get(selected)
	heading(45, 98, 620, 62, "PRIVATE MATCH", 42)
	label(46, 161, 1190, 41, duel.info, 18, MUTED)
	if not match_game or selected not in ["ringside", "ringside_i"]:
		label(46, 260, 900, 56, "Select Ringside I or Ringside II in your library to play.", 23)
		focus_target = button(46, 340, 244, 56, "Choose game", change.bind(0), true)
		return
	var direct = "Wi-Fi" if duel.lan else "Internet"
	panel(45, 217, 555, 496, PANEL, 10)
	image_at(ART[selected], 45, 217, 555, 165)
	gradient(45, 217, 555, 165, [Color(1, 1, 1, 0.95), Color(1, 1, 1, 0.6), Color(1, 1, 1, 0)], [0, 0.42, 1])
	badge(74, 249, "DIRECT   /   " + direct.to_upper())
	heading(71, 276, 415, 73, match_game.title.to_upper(), 52)
	badge(74, 405, "YOUR FIGHTER", MUTED)
	if idle or (lobby and not duel.confirmed):
		button(74, 444, 63, 56, "‹", duel.choose.bind(-1))
		button(502, 444, 63, 56, "›", duel.choose.bind(1))
	heading(144, 431, 351, 78, duel.PICKS[duel.pick], 37).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge(74, 531, "MATCH RULES", MUTED)
	if idle:
		button(74, 566, 491, 57, duel.RULES[duel.rules] + "     ›", rule_next)
		label(74, 636, 500, 52, "The room creator chooses the rules.", 17, MUTED)
	else:
		label(74, 568, 491, 52, duel.RULES[duel.rules], 23, TEXT, true)
		label(74, 635, 495, 49, ("Blue corner" if duel.side == 0 else "Red corner") + "    /    " + direct, 17, MINT)
	panel(619, 217, 616, 496, PANEL, 10)
	if idle:
		button(650, 249, 267, 54, "Internet", transport.bind(false), not duel.lan)
		button(929, 249, 274, 54, "Same Wi-Fi", transport.bind(true), duel.lan)
		focus_target = button(650, 329, 553, 62, "Create room", open_room.bind(true), true)
		panel(650, 419, 553, 1, CARD, 0)
		badge(650, 441, "JOIN WITH A CODE", MUTED)
		room_edit = edit(650, 478, 339, "XXXX-XXXX-XXXX", room_draft, 16)
		room_edit.text_submitted.connect(join_code)
		button(1003, 479, 200, 62, "Join room", open_room.bind(false))
		label(651, 562, 539, 109, "Both devices need the same game and Wi-Fi network. No internet or account is needed." if duel.lan else "PeerJS introduces the players. WebRTC encrypts the fight. Play with trusted people, as direct connections reveal your network address.", 17, MUTED, false, true)
	elif lobby or duel.phase == "loading":
		badge(653, 247, "OPPONENT")
		label(653, 284, 545, 45, duel.peer_name, 26, TEXT, true)
		heading(651, 338, 515, 70, duel.PICKS[duel.opponent], 45)
		label(653, 412, 502, 40, "Ready" if duel.other_ready else "Choosing a fighter…", 19, MINT)
		label(653, 464, 530, 43, "Ping   " + str(duel.latency) + " ms      /      Host   " + ("You" if duel.host else duel.peer_name), 18, MUTED)
		focus_target = button(653, 534, 547, 59, "Ready" if not duel.confirmed else "Waiting for opponent…", duel.confirm, true)
		focus_target.disabled = duel.confirmed
		button(653, 609, 547, 53, "Leave room", cancel_room)
	else:
		if duel.link.creator and duel.link.signaled:
			badge(654, 264, "YOUR ROOM CODE")
			heading(650, 312, 551, 81, formatted_code(), 53)
			button(652, 407, 547, 55, "Copy code", copy_room)
			label(653, 479, 530, 91, "Your friend opens " + match_game.title + " in Playdeck, selects " + direct + " and enters this code. Expires in five minutes.", 18, MUTED, false, true)
		else:
			heading(653, 299, 547, 73, "CONNECTING…", 40)
			label(653, 388, 531, 107, "Keep this screen open while both devices establish a direct connection.", 19, MUTED, false, true)
		focus_target = button(653, 605, 547, 55, "Cancel", cancel_room)
	label(46, 727, 1172, 48, "For two players on one device, select Play in Library and choose Player vs Player.", 17, MUTED)

func formatted_code():
	var code = duel.link.code
	return code.left(4) + "-" + code.substr(4, 4) + "-" + code.right(4)

func copy_room():
	DisplayServer.clipboard_set(formatted_code())
	duel.info = "Code copied. Share it privately with your opponent."
	refresh()

func cancel_room():
	duel.close("Room closed.")

func join_code(_text):
	open_room(false)

func transport(local):
	duel.lan = local
	refresh()

func rule_next():
	duel.rules = (duel.rules + 1) % 3
	refresh()

func open_room(creator):
	if duel.phase != "idle" or selected not in ["ringside", "ringside_i"] or not vault.installed.has(selected): return
	if releases.busy or wifi.peer:
		duel.info = "Finishing an update check. Try again in a moment."
		refresh()
		return
	var code = room_edit.text if is_instance_valid(room_edit) else room_draft
	if is_instance_valid(room_edit):
		room_edit.release_focus()
		room_edit.clear()
	room_draft = ""
	var d = vault.installed[selected]
	if not str(d.version).begins_with("0.9."):
		duel.info = "This netplay build supports Ringside 0.9. Check your installed version."
		refresh()
		return
	duel.begin(creator, code, selected, d.sha256, friends.nickname)

func exit_match(reason):
	note = reason
	if playing: leave()
	else: refresh()


func friends_page():
	heading(45, 94, 640, 65, "FRIENDS", 42)
	label(46, 158, 1190, 42, friends.status, 18, MUTED)
	panel(45, 216, 555, 542, PANEL, 10)
	panel(619, 216, 616, 542, PANEL, 10)
	badge(74, 238, "DISPLAY NAME")
	alias_edit = edit(74, 276, 303, "Player", nick_draft, 18)
	alias_edit.text_submitted.connect(save_name)
	button(395, 277, 172, 62, "Save name", save_name)
	var interfaces = wifi.addresses()
	var addr = friends.address if friends.active() else (interfaces[friend_index % interfaces.size()] if interfaces.size() else "")
	badge(74, 368, "YOUR FRIEND CODE" if friends.active() else "LOCAL ADDRESS")
	label(74, 398, 495, 58, (addr + "-" + friends.pin if friends.active() else (addr if addr != "" else "No private Wi-Fi address")), 26, TEXT, true)
	if friends.active():
		button(74, 472, 210, 54, "Go offline", friends.disable)
		button(302, 472, 266, 54, "New code", new_code)
	else:
		focus_target = button(74, 472, 210, 54, "Go online", friends.enable.bind(addr), true)
		focus_target.disabled = addr == ""
		if interfaces.size() > 1: button(302, 472, 266, 54, "Switch address", switch_friend_ip)
	label(74, 545, 489, 164, "Use this on trusted private Wi-Fi. Friends can see when you’re online and which game you’re playing. Game sharing is separate. This doesn’t start an online match.", 18, MUTED, false, true)
	label(649, 232, 535, 51, "Add a friend", 25, TEXT, true)
	if not friends.incoming.is_empty():
		var req = friends.incoming
		label(650, 282, 550, 47, req.name + "   ·   " + req.ip, 18, MINT, true)
		focus_target = button(650, 335, 236, 54, "Accept", friends.answer.bind(true), true)
		button(899, 335, 211, 54, "Decline", friends.answer.bind(false))
	elif not friends.outgoing.is_empty():
		label(650, 280, 523, 55, "Waiting for " + friends.outgoing.ip + "…", 18, MUTED)
		focus_target = button(650, 341, 233, 51, "Cancel request", friends.cancel)
	else:
		label(650, 281, 545, 37, "Enter the code from your friend’s Playdeck.", 17, MUTED)
		code_edit = edit(650, 327, 316, "192.168.1.8-123456", code_draft, 22)
		code_edit.text_submitted.connect(send_request)
		var send = button(982, 328, 223, 62, "Send request", send_request, true)
		send.disabled = not friends.active()
		if friends.active(): focus_target = send
	badge(650, 420, "YOUR FRIENDS    /    " + str(friends.seen.size()) + " ONLINE")
	var ids = friends.peers.keys()
	ids.sort_custom(func (a, b): return (friends.seen.has(a) and not friends.seen.has(b)) or (friends.seen.has(a) == friends.seen.has(b) and friends.peers[a].name < friends.peers[b].name))
	var pages = maxi(1, ceili(ids.size() / 3.0))
	friend_page = clampi(friend_page, 0, pages - 1)
	if ids.is_empty():
		label(651, 460, 504, 109, "No friends yet. Go online on both devices, then send a request. Accepted friends stay on this device.", 18, MUTED, false, true)
	for i in mini(ids.size() - friend_page * 3, 3):
		var id = ids[i + friend_page * 3]
		var online = friends.seen.has(id)
		var y = 455 + i * 75
		panel(649, y + 26, 11, 11, MINT if online else MUTED, 6)
		label(677, y, 337, 34, friends.peers[id].name, 18, TEXT, true)
		var title = friends.seen[id].game if online else ""
		label(678, y + 33, 332, 29, ("Playing " + title if title != "" else "Online") if online else "Offline", 16, MINT if online else MUTED)
		button(1032, y + 7, 172, 49, "Confirm" if confirm_id == id else "Remove", remove_friend.bind(id))
	if pages > 1: button(650, 692, 262, 46, "Next   %d / %d" % [friend_page + 1, pages], next_friends.bind(pages))

func next_friends(pages):
	friend_page = (friend_page + 1) % pages
	refresh()

func remove_friend(id):
	if confirm_id == id:
		confirm_id = ""
		friends.remove(id)
	else:
		confirm_id = id
		refresh()

func save_name(_value = ""):
	nick_draft = alias_edit.text.strip_edges()
	alias_edit.release_focus()
	friends.rename_player(nick_draft)

func send_request(_value = ""):
	var code = code_edit.text.strip_edges()
	code_edit.clear()
	code_edit.release_focus()
	friends.request(code)

func new_code():
	friends.rotate_pin()
	refresh()

func switch_friend_ip():
	friend_index += 1
	refresh()

func undo(id):
	if wifi.peer or releases.busy: return
	if confirm_id != id:
		confirm_id = id
		wifi.status = "Remove this build? Your saves are kept. Bundled games return to their earlier version."
	else:
		confirm_id = ""
		vault.rollback(id)
		if not vault.installed.has(selected): selected = "ringside"
		wifi.status = "Build removed. Check for updates to reinstall."
	refresh()

func check_feed():
	if wifi.address == "": change(2)
	else: wifi.check()

func edit(x, y, w, placeholder, value, limit = 15):
	var e = LineEdit.new()
	e.position = Vector2(x, y)
	e.size = Vector2(w, 65)
	e.placeholder_text = placeholder
	e.max_length = limit
	e.text = value
	if w < 200: e.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	e.add_theme_font_size_override("font_size", 24)
	e.add_theme_stylebox_override("normal", box(Color.WHITE, 14, LINE, 2))
	e.add_theme_stylebox_override("focus", box(Color.WHITE, 14, MINT, 3))
	e.add_theme_color_override("font_color", TEXT)
	e.add_theme_color_override("font_placeholder_color", Color("9aabb6"))
	e.add_theme_color_override("caret_color", MINT)
	e.alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui.add_child(e)
	return e

func network():
	heading(45, 95, 640, 65, "WI-FI SHARING", 42)
	label(46, 158, 1190, 42, wifi.status, 18, MUTED)
	panel(44, 256, 578, 491, PANEL)
	panel(642, 256, 593, 491, PANEL)
	label(78, 279, 516, 56, "Join a library", 28, TEXT, true)
	label(78, 341, 492, 94, "Connect both devices to the same Wi-Fi.\nEnter the address and code on the host.", 20, MUTED, false, true)
	label(78, 451, 285, 36, "Host address", 18, MINT, true)
	label(412, 451, 178, 36, "Pairing code", 18, MINT, true)
	ip = edit(78, 496, 315, "192.168.1.10", last_ip)
	pin = edit(410, 496, 173, "6 digits", last_code, 6)
	focus_target = button(78, 603, 216, 63, "Connect", connect_host, true)
	if wifi.address != "": button(312, 603, 216, 63, "Forget host", forget)
	label(678, 279, 522, 56, "Share this library", 28, TEXT, true)
	label(678, 341, 510, 94, "Share only on trusted Wi-Fi. Anyone on this\nnetwork with your code can get your games.", 20, MUTED, false, true)
	var list = wifi.addresses()
	var live = wifi.server.is_listening()
	var addr = wifi.host_ip if live else (list[host_index % list.size()] if list.size() else "")
	label(678, 451, 280, 36, "This address", 18, MINT, true)
	label(991, 451, 207, 36, "Pairing code", 18, MINT, true)
	label(678, 493, 304, 66, addr if addr != "" else "No local IP", 26, TEXT, true)
	label(991, 493, 202, 66, wifi.host_code if live else "– – – – – –", 27, TEXT, true)
	button(678, 603, 235, 63, "Stop sharing" if live else "Start sharing", wifi.share.bind(addr))
	if not live and list.size() > 1: button(930, 603, 268, 63, "Switch address", switch_ip)
	label(679, 682, 520, 50, "Keep the host awake and Playdeck open.", 17, MUTED)

func switch_ip():
	host_index += 1
	refresh()

func connect_host():
	wifi.pair(ip.text.strip_edges(), pin.text.strip_edges())
	if wifi.peer: change(1)

func forget():
	ip.text = ""
	pin.text = ""
	wifi.forget()

func watch_folder():
	if inbox != "":
		set_inbox("")
		return
	picker = FileDialog.new()
	picker.file_mode = FileDialog.FILE_MODE_OPEN_DIR
	picker.access = FileDialog.ACCESS_FILESYSTEM
	picker.title = "Choose a trusted folder for signed .deck updates"
	picker.use_native_dialog = true
	add_child(picker)
	picker.dir_selected.connect(set_inbox)
	picker.canceled.connect(picker.queue_free)
	picker.dir_selected.connect(func (_path): picker.queue_free())
	picker.popup_centered_ratio(0.8)

func set_inbox(path: String):
	inbox = path
	wifi.config.set_value("host", "inbox", path)
	wifi.config.save("user://wifi.cfg")
	stamps.clear()
	next_scan = 0
	wifi.notice("Watching for signed updates in " + path if path != "" else "Folder watching stopped.")

func _process(_dt):
	if is_instance_valid(clock_label): clock_label.text = Time.get_time_string_from_system().left(5)
	if not playing and releases.busy and is_instance_valid(progress_label):
		var size = releases.client.get_body_size()
		if size > 0 and releases.stage != "feed":
			progress_label.text = releases.info + "    " + str(int(100.0 * releases.client.get_downloaded_bytes() / size)) + "%"
	if duel.phase != "idle" or inbox == "" or playing or wifi.peer or releases.stage == "game" or Time.get_ticks_msec() < next_scan: return
	next_scan = Time.get_ticks_msec() + 5000
	var dir = DirAccess.open(inbox)
	if not dir: return
	for name in dir.get_files():
		if not name.ends_with(".deck"): continue
		var path = inbox.path_join(name)
		var stamp = FileAccess.get_modified_time(path)
		if stamps.get(name) == stamp: continue
		var data = vault.read(path)
		var d = vault.parse(data)
		if d.is_empty(): continue
		stamps[name] = stamp
		if vault.newer(d) and vault.install(data):
			wifi.pending.erase(d.id)
			wifi.notice(d.title + "  " + d.version + " installed from your folder.")

func browse():
	picker = FileDialog.new()
	picker.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	picker.access = FileDialog.ACCESS_FILESYSTEM
	picker.add_filter("*.deck", "Playdeck game")
	picker.use_native_dialog = true
	add_child(picker)
	picker.file_selected.connect(func (f): dropped([f]))
	picker.canceled.connect(picker.queue_free)
	picker.file_selected.connect(func (_path): picker.queue_free())
	picker.popup_centered_ratio(0.8)

func dropped(paths):
	if duel.phase != "idle" or playing or wifi.peer or releases.stage == "game" or paths.is_empty(): return
	for f in paths:
		if f.ends_with(".deck"):
			var data = vault.read(f)
			if vault.install(data):
				var d = vault.parse(data)
				wifi.pending.erase(d.id)
				wifi.status = d.title + "  " + d.version + " installed. Share it on Wi-Fi."
			else: wifi.status = vault.error
	change(1)

func launch():
	if playing or not vault.installed.has(selected): return
	if (wifi.peer and wifi.wanted != "") or releases.stage in ["game", "launcher"]:
		note = "Installing an update. Wait for it to finish."
		refresh()
		return
	sound(go)
	playing = true
	get_viewport().gui_release_focus()
	splash = Control.new()
	splash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade = ColorRect.new()
	shade.color = INK
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	splash.add_child(shade)
	var name = Label.new()
	name.text = vault.installed[selected].title.to_upper()
	name.add_theme_font_override("font", title_font)
	name.add_theme_color_override("font_color", TEXT)
	name.add_theme_font_size_override("font_size", 64)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name.position = Vector2(0, 330)
	name.size = Vector2(1280, 90)
	splash.add_child(name)
	var bar = ColorRect.new()
	bar.color = MINT
	bar.position = Vector2(560, 438)
	bar.size = Vector2(160, 4)
	splash.add_child(bar)
	add_child(splash)
	call_deferred("start_game")

func start_game():
	await get_tree().process_frame
	game = vault.open_game(selected)
	if is_instance_valid(splash): splash.queue_free()
	ui.hide()
	if not game:
		playing = false
		if duel.phase != "idle": duel.close(vault.error)
		note = vault.error
		ui.show()
		refresh()
		return
	Engine.max_fps = 60
	add_child(game)
	if selected in ["ringside", "ringside_i"] and low:
		game.perf.level = 5
		game.perf.ceiling = 5
		game.perf.apply()
	overlay = CanvasLayer.new()
	overlay.layer = 110
	add_child(overlay)
	pad = preload("pad.gd").new()
	pad.game = game
	pad.ring = selected in ["ringside", "ringside_i"]
	pad.with_touch = selected in ART
	pad.leave.connect(leave)
	overlay.add_child(pad)
	started_at = Time.get_ticks_msec()
	if tab == 4:
		if duel.phase == "loading": duel.loaded(game, overlay)
		else: leave()

func leave():
	if not playing or not game or not pad.enabled: return
	pad.enabled = false
	if duel.phase != "idle": duel.close()
	pad.release_all()
	call_deferred("finish_game")

func finish_game():
	var st := stats(selected)
	st.plays += 1
	st.seconds += int((Time.get_ticks_msec() - started_at) / 1000)
	st.last = int(Time.get_unix_time_from_system())
	wifi.config.set_value("stats", selected, st)
	wifi.config.save("user://wifi.cfg")
	overlay.free()
	game.free()
	game = null
	playing = false
	releases.install_next()
	get_tree().paused = false
	get_viewport().scaling_3d_scale = 1
	Engine.max_fps = 30
	ui.show()
	refresh()
