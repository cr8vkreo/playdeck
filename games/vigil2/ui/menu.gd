extends Control
# The pause: everything on one page, what he can choose on the left, all buttons on the right. Godot's own buttons and sliders, so keys, mouse and controller work by themselves;
# the row that is chosen is lit and has a gold edge. Closing it is ring.pause(), as with the button itself.
const Kit := preload("kit.gd")
const Settings := preload("settings.gd")
signal changed
# what it does, then the action of play/hands.gd, or [controller, keyboard] where it is no button
const TABLE := [["Move", ["Left stick", "W A S D"]], ["Look", ["Right stick", "Mouse"]], ["Light blow, shoot", "light"], ["Heavy blow (hold: charge)", "heavy"], ["Guard, aim the bow", "guard"], ["Jump", "jump"], ["Roll (hold: sprint)", "roll"],
	["Lock on to a foe", "lock"], ["Next foe", ["Flick right stick", "Mouse wheel"]], ["Change weapon", "next"], ["Call at the stone", "use"], ["Pause", "pause"]]
var ring: Node; var rows := {}; var lit := StyleBoxFlat.new(); var unlit := StyleBoxEmpty.new(); var sheet := Control.new(); var help := Control.new(); var quiet := false; var leave: Label
func begin(r: Node) -> void:
	ring = r; visible = false; mouse_filter = MOUSE_FILTER_STOP; set_process(false)
	for s: StyleBox in [lit, unlit]: s.content_margin_left = 18; s.content_margin_right = 14
	lit.bg_color = Color(Kit.GOLD, 0.2); lit.border_color = Kit.GOLD; lit.border_width_left = 5
	theme = Theme.new(); theme.default_font = Kit.plain(); theme.default_font_size = 24; theme.set_color("font_color", "Label", Kit.BONE); for s: String in ["normal", "hover", "pressed", "focus", "hover_pressed", "disabled"]: theme.set_stylebox(s, "Button", StyleBoxEmpty.new())
	for s: Array in [["slider", Color(Kit.BONE, 0.3)], ["grabber_area", Kit.DIM], ["grabber_area_highlight", Kit.GOLD]]: var b := StyleBoxFlat.new(); b.bg_color = s[1]; b.content_margin_top = 3; b.content_margin_bottom = 3; b.set_corner_radius_all(3); theme.set_stylebox(s[0], "HSlider", b)
	for s: Array in [["grabber", Kit.BONE], ["grabber_highlight", Color.WHITE], ["grabber_disabled", Kit.DIM]]:
		var g := Gradient.new(); g.set_color(0, s[1]); g.set_color(1, Color(s[1], 0.0)); g.set_offset(0, 0.88); g.set_offset(1, 0.98); var t := GradientTexture2D.new(); t.gradient = g; t.width = 24; t.height = 24; t.fill = GradientTexture2D.FILL_RADIAL; t.fill_from = Vector2(0.5, 0.5); t.fill_to = Vector2(1.0, 0.5); theme.set_icon(s[0], "HSlider", t)
	var dark := ColorRect.new(); dark.color = Color(0.03, 0.03, 0.035, 0.86); dark.set_anchors_preset(PRESET_FULL_RECT); dark.mouse_filter = MOUSE_FILTER_IGNORE; add_child(dark)
	var mid := CenterContainer.new(); mid.set_anchors_preset(PRESET_FULL_RECT); add_child(mid); var both := HBoxContainer.new(); both.add_theme_constant_override("separation", 60); mid.add_child(both); var left := VBoxContainer.new(); left.custom_minimum_size.x = 500; left.add_theme_constant_override("separation", 5); both.add_child(left)
	var title := Label.new(); title.text = "Paused"; title.add_theme_font_override("font", Kit.big()); title.add_theme_font_size_override("font_size", 58); left.add_child(title)
	choice(left, "go", "Continue", close); slide(left, "sound", "Sounds", 10); slide(left, "music", "Music", 10); slide(left, "mouse", "Mouse speed", 10); slide(left, "stick", "Stick speed", 10)
	turn(left, "invert", "Look up and down", ["Normal", "Inverted"]); turn(left, "shake", "Camera shake", ["Off", "On"]); turn(left, "graphics", "Graphics", ["Low", "Medium", "High"]); choice(left, "again", "Start again", func() -> void: close(); ring.again()); leave = choice(left, "quit", "Quit", func() -> void: ring.leave())
	sheet.custom_minimum_size = Vector2(590, 620); sheet.draw.connect(draw_table); sheet.mouse_filter = MOUSE_FILTER_IGNORE; both.add_child(sheet)
	help.set_anchors_preset(PRESET_BOTTOM_WIDE); help.offset_top = -60; help.mouse_filter = MOUSE_FILTER_IGNORE; help.draw.connect(draw_help); add_child(help)
	var all: Array = rows.values(); for i in all.size(): all[i].focus_neighbor_top = all[i].get_path_to(all[i - 1]); all[i].focus_neighbor_bottom = all[i].get_path_to(all[(i + 1) % all.size()])          # round and round
# ---- Rows
func row(into: Control, key: String, text: String, c: Control) -> HBoxContainer:
	var p := PanelContainer.new(); p.custom_minimum_size.y = 50; p.add_theme_stylebox_override("panel", unlit); into.add_child(p); var line := HBoxContainer.new(); line.mouse_filter = MOUSE_FILTER_IGNORE; line.add_theme_constant_override("separation", 14)
	var l := Label.new(); l.text = text; l.custom_minimum_size.x = 190; l.size_flags_vertical = SIZE_SHRINK_CENTER; line.add_child(l); if c is Button: p.add_child(c)
	p.add_child(line); if not c is Button: c.size_flags_horizontal = SIZE_EXPAND_FILL; c.size_flags_vertical = SIZE_FILL; line.add_child(c)
	c.focus_mode = FOCUS_ALL; rows[key] = c; c.set_meta("name", l)
	for m: Control in [p, c]: m.mouse_entered.connect(func() -> void: if not c.has_focus(): c.grab_focus())
	c.focus_entered.connect(func() -> void: p.add_theme_stylebox_override("panel", lit); say("pick", -14.0)); c.focus_exited.connect(func() -> void: p.add_theme_stylebox_override("panel", unlit)); return line
func value(line: HBoxContainer, wide := 62.0) -> Label: var v := Label.new(); v.custom_minimum_size.x = wide; v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; v.size_flags_vertical = SIZE_SHRINK_CENTER; line.add_child(v); return v
func choice(into: Control, key: String, text: String, what: Callable) -> Label: var b := Button.new(); row(into, key, text, b); b.pressed.connect(func() -> void: say("yes", -8.0); what.call()); return b.get_meta("name")
func slide(into: Control, key: String, text: String, step: int) -> void:
	var s := HSlider.new(); s.min_value = Settings.least(key); s.max_value = Settings.most(key); s.step = step; s.value = Settings.of(key); var v := value(row(into, key, text, s)); v.text = str(int(s.value))
	s.value_changed.connect(func(x: float) -> void: Settings.put(key, int(x)); v.text = str(int(x)); say("pick", -8.0); changed.emit())
func turn(into: Control, key: String, text: String, words: Array) -> void:          # words[0] is false or 0
	var b := Button.new(); var line := row(into, key, text, b); var v := value(line, 120); v.size_flags_horizontal = SIZE_EXPAND_FILL; v.text = words[int(Settings.of(key))]
	var go := func(by: int) -> void: var n := posmod(int(Settings.of(key)) + by, words.size()); Settings.put(key, bool(n) if Settings.of(key) is bool else n); v.text = words[n]; say("yes", -10.0); changed.emit()
	b.pressed.connect(go.bind(1)); b.gui_input.connect(func(e: InputEvent) -> void: for w: Array in [["ui_left", -1], ["ui_right", 1]]: if e.is_action_pressed(w[0]): go.call(w[1]); b.accept_event())
func say(what: String, loud: float) -> void: var ears: Node = ring.listeners.get("sounds"); if ears and visible and not quiet: ears.page(what, loud)

# ---- Open and shut
func show_it(on: bool) -> void:
	visible = on; set_process(on); if not on: return
	leave.text = "Quit to CR8V Station" if ring.launcher.has("home") else "Quit"; quiet = true; rows.go.grab_focus(); quiet = false; _process(0.0)
func close() -> void: if get_tree().paused: ring.pause()
func _process(_dt: float) -> void: Kit.page(self); sheet.queue_redraw(); help.queue_redraw()
func act(what: String, down: bool) -> void: var a := InputEventAction.new(); a.action = what; a.pressed = down; get_viewport().set_input_as_handled(); get_viewport().push_input(a)
func _input(e: InputEvent) -> void:
	if not visible: return
	if e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_B: close(); get_viewport().set_input_as_handled(); return
	if e is InputEventKey: for k: Array in [["keep_up", "ui_up"], ["keep_down", "ui_down"], ["keep_left", "ui_left"], ["keep_right", "ui_right"]]: if e.is_action_pressed(k[0], true): act(k[1], true); return          # the hand lies on W A S D anyway
	if e is InputEventJoypadButton and e.button_index == JOY_BUTTON_A and not e.is_action("ui_accept"): act("ui_accept", e.pressed); return          # Godot's own list gives it only to keys
	if get_viewport().gui_get_focus_owner() == null and e.is_pressed() and not e is InputEventMouse: rows.go.grab_focus()

# ---- The buttons, both columns; what he holds now is bright
func draw_table() -> void:
	var x := [0.0, 262.0, 438.0]; var y := 44.0; Kit.write(sheet, "Buttons", x[0], y, 24, Kit.GOLD, Kit.bold())
	for i in 2: Kit.write(sheet, ["Controller", "Keyboard"][i], x[i + 1], y, 24, Kit.GOLD if (i == 0) == Kit.pads else Color(Kit.DIM, 0.8), Kit.bold()); if (i == 0) == Kit.pads: sheet.draw_line(Vector2(x[i + 1], y + 20), Vector2(x[i + 1] + 120, y + 20), Kit.GOLD, 2.0)
	for l: Array in TABLE:
		y += 45.0; Kit.write(sheet, l[0], x[0], y, 23, Kit.BONE, Kit.plain()); sheet.draw_line(Vector2(0, y + 22), Vector2(590, y + 22), Color(Kit.BONE, 0.1), 1.0)
		for i in 2:
			var a := 1.0 if (i == 0) == Kit.pads else 0.6; var at: float = x[i + 1]
			if l[1] is Array: Kit.write(sheet, l[1][i], at, y, 22, Color(Kit.BONE, a), Kit.plain()); continue
			var list := Kit.names(ring.hands.KEYS, l[1], i == 0); if l[1] == "next" and i == 1: for w: String in ring.player.bag: list += Kit.names(ring.hands.KEYS, w, false)
			for n: Array in list: at += Kit.coin(sheet, at, y, 32, n[0], n[1], a) + 8
func draw_help() -> void:
	var now := get_viewport().gui_get_focus_owner(); var pad := Kit.pads; var change: bool = now is HSlider or now == rows.invert or now == rows.shake or now == rows.graphics; var parts: Array = [["D-pad", Kit.BONE] if pad else ["Arrows", Kit.BONE], "choose, change" if change else "choose"]
	if not now is HSlider: parts += [[Kit.Signs.b("A"), Kit.Signs.hue("A")] if pad else ["Enter", Kit.BONE], "change" if change else "press"]
	Kit.line(help, parts + [[Kit.Signs.b("B"), Kit.Signs.hue("B")] if pad else ["Esc", Kit.BONE], "back to the fight"], help.size.x / 2, 20, 22, Kit.DIM, 0)
