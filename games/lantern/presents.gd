extends Control
# "CR8V GAMES presents", before the first menu: one stroke of a wide brush.
# Any button goes on at once. The game waits behind it, music too, until that button is let go, so that it cannot
# also choose something in the menu. The core is the same in every game (tests/presents.sh); LONG, HITS and paint()
# are this one's own.
const Kit := preload("res://kit.gd")
const LONG := 2.35
const OUT := 0.36
const HITS := [[0.16, "swing_big1", -4.0, 0.8], [1.10, "slam", -6.0, 1.1]]
const NIGHT := Color(0.018, 0.02, 0.032); const PALE := Color(0.97, 0.93, 0.83); const RED := Color(0.72, 0.075, 0.045); const GOLD := Color(1.0, 0.66, 0.26)
func hang(x: float, len_: float, r: float, at: float, a: float) -> void:
	var sway := 0.07 * sin(at * 1.5 + x * 0.01); var p := Vector2(x + sin(sway) * len_, len_); draw_line(Vector2(x, 0), p, Color(0, 0, 0, 0.9 * a), 3.0); glow(p + Vector2(0, r), r * 4.2, see(Color(1.0, 0.25, 0.08), 0.34 * a))
	draw_set_transform_matrix(base * Transform2D(-sway, p + Vector2(0, r))); draw_set_transform_matrix(base * Transform2D(-sway, Vector2(1.0, 0.86), 0.0, p + Vector2(0, r))); draw_circle(Vector2.ZERO, r, see(Color(0.86, 0.11, 0.05), a), true, -1.0, true); draw_circle(Vector2(0, r * 0.08), r * 0.62, see(Color(1.0, 0.45, 0.12), 0.55 * a), true, -1.0, true)
	for i in [-2, -1, 0, 1, 2]: draw_arc(Vector2(0, 0), r, 0, 0.001, 2, Color.BLACK); draw_line(Vector2(i * r * 0.36, -r * sqrt(1.0 - pow(i * 0.36, 2.0))), Vector2(i * r * 0.36, r * sqrt(1.0 - pow(i * 0.36, 2.0))), Color(0.35, 0.02, 0.02, 0.35 * a), 2.0)
	for s: float in [-1.0, 1.0]: draw_rect(Rect2(-r * 0.42, s * r - 7, r * 0.84, 14), see(Color(0.10, 0.05, 0.03), a))
	draw_line(Vector2(0, r + 6), Vector2(0, r + 44), see(GOLD, a), 4.0); draw_set_transform_matrix(base)
func paint(at: float, o: float) -> void:
	var a := 1.0 - o; var here := Vector2(W * 0.5, H * 0.50); draw_rect(Rect2(0, 0, W, H), see(NIGHT, a))
	for q: Array in [[0.10, 60.0, 46.0], [0.23, 130.0, 34.0], [0.80, 110.0, 38.0], [0.92, 50.0, 48.0]]: hang(W * q[0], q[1], q[2], at, a * smoothstep(0.0, 0.35, at))
	for i in 60: var y := fposmod(H * dice(i) + at * (900.0 + 500.0 * dice(i * 2.0)), H + 80.0) - 80.0; var x := W * dice(i * 3.7); draw_line(Vector2(x, y), Vector2(x - 6, y + 46), Color(0.7, 0.8, 1.0, 0.10 * a), 1.3)
	var u := clampf((at - 0.16) / 0.42, 0.0, 1.0); u = 1.0 - pow(1.0 - u, 2.2); var left_ := here.x - 520.0; var long := 1040.0
	for i in 46:                                        # its hairs: each begins and runs dry somewhere else
		var v := (i + 0.5) / 46.0 - 0.5; var from := left_ + 90.0 * pow(absf(v) * 2.0, 2.0) + 46.0 * dice(i); var to := left_ + long - 150.0 * dice(i * 2.9) * (0.35 + absf(v)); var x := minf(to, left_ + long * u); if x <= from: continue
		var y := here.y + v * 196.0; var bend := 16.0; draw_polygon(PackedVector2Array([Vector2(from, y - 3.4 + bend * v), Vector2((from + x) * 0.5, y - 3.6 - 9), Vector2(x, y - 1.4 - 4), Vector2(x, y + 1.0 - 4), Vector2((from + x) * 0.5, y + 3.6 - 9), Vector2(from, y + 3.4 + bend * v)]), PackedColorArray([see(RED.darkened(0.25 * dice(i * 5.0)), a), see(RED.lightened(0.10 * dice(i * 7.0)), a), see(RED, a), see(RED, a), see(RED.lightened(0.06), a), see(RED.darkened(0.2), a)]))
	for l: Array in spell(NAME, 150, Kit.brush(), 0.0):
		var on := clampf((left_ + long * clampf((at - 0.34) / 0.52, 0.0, 1.0) - (here.x + l[1])) / 90.0 + 0.5, 0.0, 1.0) * a; if on > 0.0: var p := here + Vector2(l[1], -8); say(l[0], p + Vector2(4, 7), 150, Color(0.12, 0.0, 0.0, 0.65 * on), Kit.brush()); say(l[0], p, 150, see(PALE, on), Kit.brush(), 0.0, Vector2(1, 1) * (1.0 + 0.16 * (1.0 - on)))
	var s := at - 1.10
	if s > -0.10: var g := 1.0 + maxf(0.0, -s) * 9.0 + 0.10 * exp(-maxf(0.0, s) * 14.0); var k := clampf((s + 0.10) * 10.0, 0.0, 1.0) * a; var p := here + Vector2(0, 156); draw_set_transform_matrix(base * Transform2D(-0.02, Vector2(g, g), 0.0, p)); draw_rect(Rect2(-138, -27, 276, 54), see(GOLD, k)); draw_rect(Rect2(-131, -20, 262, 40), see(NIGHT, 0.9 * k), false, 2.0); draw_set_transform_matrix(base); say("P R E S E N T S", p, 28, see(NIGHT, k), Kit.bold(), -0.02, Vector2(g, g))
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
