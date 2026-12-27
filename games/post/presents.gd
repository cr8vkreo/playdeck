extends Control
# "CR8V GAMES presents", before the first menu: toy blocks tumble into two rows, a record turns behind them.
# Any button goes on at once. The game waits behind it, music too, until that button is let go, so that it cannot
# also choose something in the menu. The core is the same in every game (tests/presents.sh); LONG, HITS and paint()
# are this one's own.
const Kit := preload("res://kit.gd")
const LONG := 2.35
const OUT := 0.34
const HITS := [[0.24, "land1", -3.0, 0.9], [0.42, "land2", -3.0, 0.95], [0.60, "land3", -3.0, 1.0], [0.82, "land1", -3.0, 1.1], [1.00, "land2", -3.0, 1.15], [1.24, "ding", -6.0, 1.0]]
const NIGHT := Color(0.13, 0.06, 0.29); const INK := Color(0.07, 0.035, 0.15); const CREAM := Color(0.99, 0.95, 0.87); const GOLD := Color(1.0, 0.70, 0.10); const HUES := [Color(1.0, 0.26, 0.20), Color(1.0, 0.66, 0.08), Color(0.08, 0.72, 0.70), Color(0.50, 0.26, 0.96)]
func font_() -> Font: return Kit.font("lilita-one")
func block(at: Vector2, r: float, turn: float, grow: Vector2, c: Color, letter: String, a: float) -> void:
	draw_set_transform_matrix(base * Transform2D(turn, grow, 0.0, at)); var d := Vector2(r * 0.30, -r * 0.26)
	quad(Vector2(-r, -r), Vector2(r, -r), Vector2(r, -r) + d, Vector2(-r, -r) + d, see(c.lightened(0.28), a)); quad(Vector2(r, -r), Vector2(r, -r) + d, Vector2(r, r) + d, Vector2(r, r), see(c.darkened(0.42), a))
	draw_rect(Rect2(-r, -r, r * 2, r * 2), see(c, a)); draw_rect(Rect2(-r + 8, -r + 8, r * 2 - 16, r * 2 - 16), see(c.darkened(0.22), a), false, 5.0); draw_rect(Rect2(-r, -r, r * 2, 5), Color(1, 1, 1, 0.35 * a)); draw_set_transform_matrix(base)
	say(letter, at + Vector2(3, 5).rotated(turn), int(r * 1.45), see(INK, 0.5 * a), font_(), turn, grow); say(letter, at, int(r * 1.45), see(CREAM, a), font_(), turn, grow)
func paint(at: float, o: float) -> void:
	var a := 1.0 - o; var here := Vector2(W * 0.5, H * 0.46); draw_rect(Rect2(0, 0, W, H), see(NIGHT, a)); glow(here, 720, see(Color(0.95, 0.30, 0.55), 0.26 * a))
	var fade := a; a = pow(a, 5.0); var disc := here + Vector2(0, -10); var up := 1.0 - pow(1.0 - clampf(at / 0.5, 0.0, 1.0), 3.0); var r := 330.0 * up
	if r > 1.0:
		draw_circle(disc, r, see(GOLD.darkened(0.10), a), true, -1.0, true)
		for i in 9: draw_arc(disc, r * (0.40 + i * 0.066), 0, TAU, 72, see(GOLD.darkened(0.34), 0.55 * a), 2.0, true)
		for i in 2: var w := at * 2.6 + i * PI; draw_colored_polygon(PackedVector2Array([disc, disc + Vector2.from_angle(w) * r, disc + Vector2.from_angle(w + 0.17) * r, disc + Vector2.from_angle(w + 0.34) * r]), Color(1, 1, 1, 0.20 * a))
	a = fade; var foot := here.y + 168.0; draw_rect(Rect2(0, foot, W, H - foot), see(INK, a)); draw_rect(Rect2(0, foot, W, 6), see(Color(0.42, 0.20, 0.72), a)); var n := 0; var size_ := 62.0
	for row: Array in [["GAMES", 0], ["CR8V", 1]]:
		var word: String = row[0]
		for i in word.length():
			var s: float = at - 0.06 - n * 0.09 - row[1] * 0.12; var k := n; n += 1; if s < 0.0: continue
			var fall := maxf(0.0, 1.0 - s / 0.20); var land := maxf(0.0, s - 0.20); var press := 0.20 * exp(-land * 11.0) * cos(land * 24.0) if land > 0.0 else 0.0; var hop := absf(sin(minf(land * 9.0, PI))) * 16.0 * exp(-land * 4.0)
			var p := Vector2(here.x + (i - (word.length() - 1) * 0.5) * (size_ * 2.0 + 9.0) - 8.0, foot - size_ - row[1] * (size_ * 2.0 + 3.0) - fall * fall * 620.0 - hop + size_ * press); block(p, size_, (dice(k * 1.9) - 0.5) * 0.07 + fall * (2.2 if k % 2 else -2.2), Vector2(1.0 + press * 0.6, 1.0 - press), HUES[k % 4], word[i], a)
	var s2 := at - 1.20; if s2 > 0.0: var g := 1.0 + 0.4 * exp(-s2 * 10.0) * cos(s2 * 22.0) - maxf(0.0, 1.0 - s2 * 9.0); say("PRESENTS", Vector2(here.x, foot + 72), 58, see(GOLD, a), font_(), 0.0, Vector2(g, g))
# ---- the same in every game ----
const NAME := "CR8V GAMES"
var ring: Node                   # the game, and what makes its sounds
var ears: Node
var t := 0.0
var out := -1.0                  # seconds since it began to leave
var waits := true
var said := 0
var voices: Array[AudioStreamPlayer] = []
var glow_: GradientTexture2D
var base := Transform2D.IDENTITY
var W := 1280.0                  # the page: at least 1280 by 800, whatever the window
var H := 800.0
static func play(game: Node, sounds: Node) -> Control:
	var l := CanvasLayer.new(); l.layer = 90
	var me: Control = new(); me.ring = game; me.ears = sounds
	game.add_child(l); l.add_child(me)
	return me
func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE
	for i in 3: voices.append(AudioStreamPlayer.new()); add_child(voices[i])
	var g := Gradient.new(); g.set_color(0, Color.WHITE); g.set_color(1, Color(1, 1, 1, 0)); g.add_point(0.35, Color(1, 1, 1, 0.42))
	glow_ = GradientTexture2D.new(); glow_.gradient = g; glow_.fill = GradientTexture2D.FILL_RADIAL; glow_.fill_from = Vector2(0.5, 0.5); glow_.fill_to = Vector2(1.0, 0.5); glow_.width = 256; glow_.height = 256
	ring.set_process(false); ring.set_process_input(false)
	if ears: ears.process_mode = PROCESS_MODE_DISABLED
func _exit_tree() -> void: go_on()
func go_on() -> void:
	if not waits: return
	waits = false; ring.set_process(true); ring.set_process_input(true)
	if ears: ears.process_mode = PROCESS_MODE_INHERIT
# Away at once: somebody else is waiting in a room.
func cut() -> void: go_on(); get_parent().queue_free()
func leave() -> void: if out < 0.0: out = 0.0
func _input(e: InputEvent) -> void:
	if not e.is_pressed() or e.is_echo(): return
	if e is InputEventKey and e.keycode >= KEY_F1 and e.keycode <= KEY_F12: return
	if e is InputEventJoypadButton and e.button_index in [7, 8]: return      # the sticks' own buttons do nothing in our games
	if e is InputEventKey or e is InputEventJoypadButton or e is InputEventMouseButton or e is InputEventScreenTouch: leave()
func _process(dt: float) -> void:
	dt = minf(dt, 1.0 / 20.0); t += dt
	while out < 0.0 and said < HITS.size() and t >= HITS[said][0]:
		var h: Array = HITS[said]; var p := voices[said % 3]; said += 1
		p.stream = ears.clips.get(h[1]) if ears else null
		if p.stream: p.volume_db = h[2] + linear_to_db(maxf(0.0001, ears.loud)); p.pitch_scale = h[3]; p.play()
	if t >= LONG: leave()
	if out >= 0.0:
		out += dt
		if waits and (out > 0.4 or not Input.is_anything_pressed()): go_on()
		if out > OUT and not waits: get_parent().queue_free()
	queue_redraw()
func _draw() -> void:
	var k := minf(size.x / 1280.0, size.y / 800.0); W = size.x / k; H = size.y / k
	base = Transform2D(0.0, Vector2(k, k), 0.0, Vector2.ZERO); draw_set_transform_matrix(base)
	paint(t, clampf(out / OUT, 0.0, 1.0))
# Words with their middle at a point.
func say(s: String, at: Vector2, px: int, c: Color, f: Font, turn := 0.0, grow := Vector2.ONE, lean := 0.0) -> void:
	draw_set_transform_matrix(base * Transform2D(turn, grow, lean, at))
	draw_string(f, Vector2(-wide(s, px, f) * 0.5, px * 0.35), s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, c); draw_set_transform_matrix(base)
func rim(s: String, at: Vector2, px: int, c: Color, f: Font, thick: int, turn := 0.0, grow := Vector2.ONE, lean := 0.0) -> void:
	draw_set_transform_matrix(base * Transform2D(turn, grow, lean, at))
	draw_string_outline(f, Vector2(-wide(s, px, f) * 0.5, px * 0.35), s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, thick, c); draw_set_transform_matrix(base)
func wide(s: String, px: int, f: Font) -> float: return f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
# Letter by letter: [letter, where its middle lies from the middle of the word].
func spell(s: String, px: int, f: Font, gap := 0.0) -> Array:
	var list := []; var x := 0.0
	for c: String in s: var w := wide(c, px, f); list.append([c, x + w * 0.5]); x += w + gap
	for l: Array in list: l[1] -= (x - gap) * 0.5
	return list
func glow(at: Vector2, r: float, c: Color) -> void: draw_texture_rect(glow_, Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), false, c)
func see(c: Color, a: float) -> Color: return Color(c, c.a * clampf(a, 0.0, 1.0))
func quad(a: Vector2, b: Vector2, c: Vector2, d: Vector2, col: Color) -> void: draw_colored_polygon(PackedVector2Array([a, b, c, d]), col)
static func dice(i: float) -> float: return fposmod(sin(i * 127.1 + 11.7) * 43758.5453, 1.0)
