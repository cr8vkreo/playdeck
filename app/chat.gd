extends Control
# Messages with friends and the party. A panel on the right with everything
# typed or picked from quick lines, plus small notices at the top left when
# something arrives while it is closed.
signal sent(source, text)
signal opened
signal closed

const Look = preload("look.gd")
const Feedback = preload("feedback.gd")
const QUICK := ["Good fight!", "Rematch?", "Ready when you are", "One sec", "Nice shot", "GG"]
const WIDTH := 430.0
var sources := []            # [{key, name, note}] to page through
var at := 0
var lines: Callable          # key -> [{me, text, ok}]
var showing := false
var toasts := []             # [{who, text, until}]
var panel := PanelContainer.new()
var title := Label.new()
var note := Label.new()
var scroll := ScrollContainer.new()
var list := VBoxContainer.new()
var entry := LineEdit.new()
var quick := GridContainer.new()
var asks := Label.new()              # the question that goes with the kind
var kinds := HBoxContainer.new()   # instead of the quick ones when it is about a game
var kind := "broken"
var send_button: Button
var by_pad := false                # a controller was used last, so it does not start in the text
var arrows := []                   # only when there is more than one to turn to
var bold := FontVariation.new()

func _ready():
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	bold.base_font = ThemeDB.fallback_font
	bold.variation_embolden = 0.7
	panel.set_anchors_preset(PRESET_RIGHT_WIDE)
	panel.offset_left = -WIDTH
	panel.add_theme_stylebox_override("panel", skin(Color(Look.deep, 0.97), 0, 18))
	add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	panel.add_child(column)
	var head := HBoxContainer.new()
	column.add_child(head)
	var left := make("‹", flip.bind(-1), 44)
	head.add_child(left)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	title.clip_text = true
	title.add_theme_font_override("font", bold)
	title.add_theme_font_size_override("font_size", 23)
	head.add_child(title)
	var right := make("›", flip.bind(1), 44)
	head.add_child(right)
	arrows = [left, right]
	head.add_child(make("✕", hide_panel, 44))
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.add_theme_font_size_override("font_size", 15)
	note.add_theme_color_override("font_color", Look.muted)
	column.add_child(note)
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	list.size_flags_horizontal = SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 7)
	scroll.add_child(list)
	quick.columns = 2
	column.add_child(quick)
	for line in QUICK:
		var b := make(line, send.bind(line), 0)
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		quick.add_child(b)
	column.add_child(kinds)
	asks.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	asks.add_theme_font_size_override("font_size", 16)
	column.add_child(asks)
	for k in Feedback.SHORT:
		var b := make(Feedback.SHORT[k].capitalize(), pick.bind(k), 0)
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.set_meta("kind", k)
		kinds.add_child(b)
	var row := HBoxContainer.new()
	column.add_child(row)
	entry.placeholder_text = "Message"
	entry.max_length = 200
	entry.custom_minimum_size.y = 52
	entry.size_flags_horizontal = SIZE_EXPAND_FILL
	entry.keep_editing_on_text_submit = true
	entry.add_theme_font_size_override("font_size", 19)
	entry.add_theme_stylebox_override("normal", skin(Color(0, 0, 0, 0.35), 12, 10))
	entry.add_theme_stylebox_override("focus", skin(Color(0, 0, 0, 0.1), 12, 10, 3))
	entry.text_submitted.connect(func (s): send(s))
	row.add_child(entry)
	send_button = make("Send", func (): send(entry.text), 84)
	row.add_child(send_button)
	panel.hide()

func skin(c: Color, r: int, pad: int, edge := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(r)
	s.set_content_margin_all(pad)
	s.set_border_width_all(edge)
	s.border_color = Color.WHITE
	return s

func make(s: String, go: Callable, width: int) -> Button:
	var b := Button.new()
	b.text = s
	b.custom_minimum_size = Vector2(width, 44)
	b.add_theme_font_size_override("font_size", 17)
	b.add_theme_stylebox_override("normal", skin(Color(1, 1, 1, 0.13), 12, 6))
	b.add_theme_stylebox_override("hover", skin(Color(1, 1, 1, 0.24), 12, 6))
	b.add_theme_stylebox_override("pressed", skin(Color(1, 1, 1, 0.35), 12, 6))
	b.add_theme_stylebox_override("focus", skin(Color(1, 1, 1, 0.06), 12, 6, 3))
	b.pressed.connect(go)
	return b

func current() -> String:
	return sources[at].key if at < sources.size() else ""

func show_panel(from: Array, key: String):
	sources = from
	at = 0
	for i in from.size():
		if from[i].key == key: at = i
	toasts.clear()
	showing = true
	panel.show()
	update()
	if not by_pad and not DisplayServer.is_touchscreen_available() and not sources.is_empty(): entry.edit()
	else: (kinds if about() else quick).get_child(0).grab_focus()
	opened.emit()

func hide_panel():
	if not showing: return
	showing = false
	entry.clear()
	get_viewport().gui_release_focus()
	panel.hide()
	closed.emit()

func flip(delta: int):
	if sources.size() < 2: return
	at = posmod(at + delta, sources.size())
	update()
	opened.emit()

func about() -> bool: return current().begins_with("about:")

func pick(k: String):
	kind = k
	update()

func update():
	quick.visible = not about()
	for b in arrows: b.visible = sources.size() > 1
	kinds.visible = about()
	entry.max_length = Feedback.LONGEST if about() else 200
	asks.visible = about()
	entry.max_length = 600 if about() else 200
	asks.text = Feedback.KINDS[kind][1]
	entry.placeholder_text = "Write it here" if about() else "Message"
	for b in kinds.get_children(): b.modulate = Color.WHITE if b.get_meta("kind") == kind else Color(1, 1, 1, 0.45)
	if not showing: return
	var none := sources.is_empty()
	title.add_theme_font_size_override("font_size", 23 if none or sources[at].name.length() < 18 else 19)
	title.text = "MESSAGES" if none else sources[at].name.to_upper()
	note.text = "Add a friend or join a party to chat." if none else sources[at].note
	entry.editable = not none
	send_button.disabled = none
	for c in list.get_children(): c.queue_free()
	if none: return
	for m in lines.call(current()):
		var l := Label.new()
		l.text = (m.who + ":  " if m.has("who") and not m.me else "") + m.text + (m.get("state", "") if m.has("state") else "" if m.ok else "\n(sends when they’re online)")
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = WIDTH - 130
		l.size_flags_horizontal = SIZE_SHRINK_END if m.me else SIZE_SHRINK_BEGIN
		l.add_theme_font_size_override("font_size", 18)
		l.add_theme_color_override("font_color", Look.ink if m.me else Color.WHITE)
		l.add_theme_stylebox_override("normal", skin(Color(0.9, 0.96, 1) if m.me else Color(1, 1, 1, 0.14), 12, 10))
		list.add_child(l)
	await get_tree().process_frame
	await get_tree().process_frame
	scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)

func send(text: String):
	text = text.strip_edges()
	if text == "" or sources.is_empty(): return
	entry.clear()
	sent.emit(current(), text)
	update()

func toast(who: String, text: String):
	toasts.append({who = who, text = text, until = Time.get_ticks_msec() + 7000})
	while toasts.size() > 3: toasts.pop_front()
	queue_redraw()

func toast_rect(i: int) -> Rect2:
	return Rect2(20, 92 + i * 74, 420, 66)

# The panel is last in the tree, so it sees input first. Returns true when a
# notice was tapped.
func tapped(e: InputEvent) -> bool:
	if not ((e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT) or e is InputEventScreenTouch) or not e.pressed: return false
	for i in toasts.size():
		if toast_rect(i).has_point(e.position): return true
	return false

func _process(_dt):
	if toasts.is_empty(): return
	var now := Time.get_ticks_msec()
	toasts = toasts.filter(func (x): return x.until > now)
	queue_redraw()

func _draw():
	for i in toasts.size():
		var r := toast_rect(i)
		var a := clampf((toasts[i].until - Time.get_ticks_msec()) / 500.0, 0, 1)
		var s := skin(Color(Look.deep, 0.95 * a), 14, 0)
		draw_style_box(s, r)
		draw_rect(Rect2(r.position + Vector2(14, 14), Vector2(4, 38)), Color(Look.accent, a))
		draw_string(bold, r.position + Vector2(30, 27), toasts[i].who, HORIZONTAL_ALIGNMENT_LEFT, 380, 17, Color(Look.accent, a))
		draw_string(ThemeDB.fallback_font, r.position + Vector2(30, 51), toasts[i].text, HORIZONTAL_ALIGNMENT_LEFT, 380, 18, Color(1, 1, 1, a), TextServer.JUSTIFICATION_NONE)
