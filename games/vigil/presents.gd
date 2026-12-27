extends Control
# "CR8V GAMES presents", before the first menu: a candle finds the name, and it keeps watch a moment.
# Any button goes on at once. The game waits behind it, music too, until that button is let go, so that it cannot
# also choose something in the menu. The core is the same in every game (tests/presents.sh); LONG, HITS and paint()
# are this one's own.
const Kit := preload("res://kit.gd")
const LONG := 2.9
const OUT := 0.6
const HITS := [[0.10, "lit", -8.0, 0.9], [0.55, "toll_low", -8.0, 1.0]]
const INK := Color(0.012, 0.014, 0.022); const PALE := Color(0.93, 0.89, 0.80); const GOLD := Color(1.0, 0.72, 0.34)
func paint(at: float, o: float) -> void:
	var a := 1.0 - o; var here := Vector2(W * 0.5, H * 0.455); var f := Kit.big(); draw_rect(Rect2(0, 0, W, H), see(INK, a))
	var burn := smoothstep(0.05, 0.9, at) * (0.90 + 0.06 * sin(at * 13.0) + 0.04 * sin(at * 29.0 + 1.0)); glow(here + Vector2(0, 60), 760, see(Color(0.95, 0.45, 0.13), 0.30 * burn * a)); glow(here + Vector2(0, 130), 300, see(GOLD, 0.24 * burn * a))
	for i in 34:
		var live := fposmod(at * (0.16 + 0.22 * dice(i)) + dice(i * 2.7), 1.0); var p := Vector2(W * 0.5 + (dice(i * 5.1) - 0.5) * 900.0 + 34.0 * sin(at * 1.3 + i), H * (0.98 - live * 0.95)); draw_circle(p, 1.0 + 1.9 * dice(i * 9.0), see(Color(1.0, 0.62, 0.24), sin(live * PI) * 0.85 * burn * a))
	var n := 0
	for l: Array in spell("CR8V Games", 146, f, lerpf(26.0, 9.0, 1.0 - pow(1.0 - clampf(at / 2.6, 0.0, 1.0), 2.0))):
		var far := absf(l[1]) / 520.0; n += 1; var on := smoothstep(0.30 + far * 0.55, 1.0 + far * 0.55, at) * a; var p := here + Vector2(l[1], 0)
		say(l[0], p + Vector2(0, 5), 146, Color(0, 0, 0, 0.8 * on), f); say(l[0], p, 146, see(GOLD.lerp(PALE, smoothstep(0.7, 1.6, at)), on * (0.86 + 0.14 * burn)), f)
	var s := clampf((at - 0.95) / 0.8, 0.0, 1.0); s = s * s * (3.0 - 2.0 * s); var y := here.y + 112.0
	for d: float in [-1.0, 1.0]: draw_polygon(PackedVector2Array([Vector2(here.x + d * 20, y - 1.5), Vector2(here.x + d * (20 + 330 * s), y), Vector2(here.x + d * 20, y + 1.5)]), PackedColorArray([see(GOLD, a * s), Color(GOLD, 0), see(GOLD, a * s)]))
	quad(Vector2(here.x, y - 9 * s - 0.1), Vector2(here.x + 9 * s + 0.1, y), Vector2(here.x, y + 9 * s + 0.1), Vector2(here.x - 9 * s - 0.1, y), see(GOLD, a * s))
	for l: Array in spell("PRESENTS", 30, Kit.plain(), 13.0): say(l[0], Vector2(here.x + l[1], y + 48), 30, see(PALE, 0.85 * s * a), Kit.plain())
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
