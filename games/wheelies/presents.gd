extends Control
# "CR8V GAMES presents", before the first menu: three lamps, and off behind the flag.
# Any button goes on at once. The game waits behind it, music too, until that button is let go, so that it cannot
# also choose something in the menu. The core is the same in every game (tests/presents.sh); LONG, HITS and paint()
# are this one's own.
const Kit := preload("res://kit.gd")
const LONG := 2.15
const OUT := 0.42
const HITS := [[0.30, "beep", -7.0, 1.0], [0.75, "beep", -7.0, 1.0], [1.20, "beep", -7.0, 1.0], [1.65, "go", -5.0, 1.0]]
const PLATE := Color("1c1040"); const INK := Color("0d0620"); const PAPER := Color("f6f1e8"); const HUES := [Color("ff4a1c"), Color("ffb21a"), Color("17c3b2"), Color("9a4bff")]
func paint(at: float, o: float) -> void:
	var here := Vector2(W * 0.5, H * 0.55); var go := at - 1.65; var f := Kit.big(); var edge := o * (W + 900.0) - 420.0       # the flag comes from the left and takes the page along
	var from := maxf(0.0, edge) if o > 0.0 else 0.0
	if from < W: draw_rect(Rect2(from, 0, W - from, H), PLATE)
	for i in 14:
		var d := Vector2.from_angle(i * TAU / 14.0 + at * 0.12); var e := Vector2.from_angle((i + 0.5) * TAU / 14.0 + at * 0.12)
		if o <= 0.0: draw_colored_polygon(PackedVector2Array([here, here + d * 1400.0, here + e * 1400.0]), Color(1, 1, 1, 0.035))
	if o <= 0.0: glow(here, 620, see(Color("7a2cff"), 0.4))
	for i in 3:
		var p := Vector2(W * 0.5 + (i - 1) * 118.0, H * 0.25); if p.x < edge + 60.0: continue
		var on := at > 0.30 + i * 0.45; var c := Color("2bff7a") if go > 0.0 else Color("ff3b26"); var pop := 1.0 + 0.35 * exp(-maxf(0.0, at - (1.65 if go > 0.0 else 0.30 + i * 0.45)) * 12.0) if on else 1.0
		draw_circle(p, 50, INK, true, -1.0, true); if on: glow(p, 130, see(c, 0.7))
		draw_circle(p, 38.0 * pop, c if on else Color("33225c"), true, -1.0, true); draw_circle(p + Vector2(-11, -13), 9, Color(1, 1, 1, 0.75 if on else 0.12), true, -1.0, true)
	var n := 0
	for l: Array in spell(NAME, 132, f, 4.0):
		var i := n; n += 1; var s := at - 0.06 - i * 0.05; if s < 0.0 or here.x + l[1] < edge + 60.0: continue
		var g := 1.0 + 0.55 * exp(-s * 8.0) * cos(s * 21.0) - maxf(0.0, 1.0 - s * 9.0); var hop := 0.0
		if go > 0.0: hop = absf(sin(clampf(go * 6.0 - i * 0.30, 0.0, PI))) * 58.0
		var p := here + Vector2(l[1], (10.0 if i % 2 else -10.0) - hop); var turn := 0.05 * (1.0 if i % 2 else -1.0)
		rim(l[0], p + Vector2(0, 9), 132, INK, f, 30, turn, Vector2(g, g)); rim(l[0], p, 132, INK, f, 26, turn, Vector2(g, g)); say(l[0], p, 132, HUES[i % 4] if l[0] != " " else INK, f, turn, Vector2(g, g))
	var s2 := at - 0.75
	if s2 > 0.0 and W * 0.5 > edge: var g2 := 1.0 + 0.4 * exp(-s2 * 9.0) * cos(s2 * 20.0) - maxf(0.0, 1.0 - s2 * 9.0); rim("PRESENTS", here + Vector2(0, 136), 54, INK, Kit.bold(), 16, -0.02, Vector2(g2, g2)); say("PRESENTS", here + Vector2(0, 136), 54, PAPER, Kit.bold(), -0.02, Vector2(g2, g2))
	if o > 0.0:
		var q := H / 9.0
		for r in 9: for c in 5: var x := edge - 5.0 * q + c * q + 26.0 * sin(r * 0.8 + at * 14.0); draw_rect(Rect2(x, r * q, q + 1, q + 1), PAPER if (r + c) % 2 else INK)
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
