extends Control
# "CR8V GAMES presents", before the first menu: a felt patch for every letter, sewn on one by one.
# Any button goes on at once. The game waits behind it, music too, until that button is let go, so that it cannot
# also choose something in the menu. The core is the same in every game (tests/presents.sh); LONG, HITS and paint()
# are this one's own.
const Kit := preload("res://kit.gd")
const LONG := 2.2
const OUT := 0.34
const HITS := [[0.20, "patch", -9.0, 0.95], [0.34, "patch", -9.0, 1.05], [0.48, "patch", -9.0, 1.12], [0.62, "patch", -9.0, 1.2], [0.98, "button", -5.0, 1.0]]
const CLOTH := Color("2a1f4a"); const PAPER := Color("fff6e4"); const FELT := [Color("ff4b57"), Color("ffb51f"), Color("12b5a0"), Color("7a4dff"), Color("2f8dff")]
func patch(at: Vector2, half: Vector2, turn: float, grow: Vector2, c: Color, a: float, thread: float) -> void:
	draw_set_transform_matrix(base * Transform2D(turn, grow, 0.0, at)); var b := StyleBoxFlat.new(); b.set_corner_radius_all(20); b.corner_detail = 6
	b.bg_color = Color(0, 0, 0, 0.35 * a); draw_style_box(b, Rect2(-half + Vector2(4, 9), half * 2.0)); b.bg_color = see(c, a); draw_style_box(b, Rect2(-half, half * 2.0))
	b.bg_color = Color(1, 1, 1, 0.10 * a); draw_style_box(b, Rect2(-half + Vector2(4, 4), Vector2(half.x * 2.0 - 8, half.y * 0.8)))
	var q := half - Vector2(11, 11); var ends := [Vector2(-q.x, -q.y), Vector2(q.x, -q.y), Vector2(q.x, q.y), Vector2(-q.x, q.y)]; var all := 4.0 * (q.x + q.y); var run := 0.0
	for i in 4:
		var p: Vector2 = ends[i]; var e: Vector2 = ends[(i + 1) % 4]; var l := p.distance_to(e); var d := (e - p) / l; var x := 7.0
		while x < l - 12.0:
			if (run + x) / all < thread: draw_line(p + d * x, p + d * (x + 9.0), see(PAPER, 0.9 * a), 3.5, true)
			x += 17.0
		run += l
	draw_set_transform_matrix(base)
func paint(at: float, o: float) -> void:
	var a := 1.0 - o * o; var here := Vector2(W * 0.5, H * 0.45); draw_rect(Rect2(0, 0, W, H), see(CLOTH, a))
	for i in int(W / 26.0) + 1: draw_line(Vector2(i * 26.0, 0), Vector2(i * 26.0, H), Color(1, 1, 1, 0.022 * a), 9.0)
	for i in int(H / 26.0) + 1: draw_line(Vector2(0, i * 26.0), Vector2(W, i * 26.0), Color(0, 0, 0, 0.06 * a), 9.0)
	glow(here, 640, see(Color("6a4bd8"), 0.34 * a))
	var f := Kit.big(); var x := -9.0 * 118.0 * 0.5 - 12.0; var n := 0
	for c: String in NAME:
		if c == " ": x += 44.0; continue
		var s := at - 0.10 - n * 0.066; var i := n; n += 1; x += 118.0
		if s < 0.0: continue
		var fall := maxf(0.0, 1.0 - s / 0.18); var land := maxf(0.0, s - 0.18); var press := 0.24 * exp(-land * 11.0) * cos(land * 26.0) if land > 0.0 else 0.0
		var p := here + Vector2(x - 59.0 - 20.0, -fall * fall * 460.0 + (dice(i) - 0.5) * 26.0 + o * o * (500.0 + 300.0 * dice(i * 3.0))); var turn := (dice(i * 1.3) - 0.5) * 0.22 + fall * 0.8 + o * (dice(i) - 0.5) * 3.0
		patch(p, Vector2(55, 66), turn, Vector2(1.0 + press, 1.0 - press), FELT[(i * 2) % 5], a, clampf((land - 0.05) * 2.6, 0.0, 1.0)); say(c, p + Vector2(0, 2), 100, see(PAPER, a), f, turn, Vector2(1.0 + press, 1.0 - press))
	var s2 := at - 0.95
	if s2 > 0.0: var g := 1.0 + 0.35 * exp(-s2 * 12.0) * cos(s2 * 24.0) - maxf(0.0, 1.0 - s2 * 10.0); var p2 := here + Vector2(0, 142 + o * o * 600.0); patch(p2, Vector2(150, 34), -0.03, Vector2(g, g), PAPER, a, 0.0); say("PRESENTS", p2 + Vector2(0, 1), 38, see(CLOTH, a), f, -0.03, Vector2(g, g))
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
