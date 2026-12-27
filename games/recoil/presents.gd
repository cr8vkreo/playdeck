extends Control
# "CR8V GAMES presents", before the first menu: typed out and taken into the sights.
# Any button goes on at once. The game waits behind it, music too, until that button is let go, so that it cannot
# also choose something in the menu. The core is the same in every game (tests/presents.sh); LONG, HITS and paint()
# are this one's own.
const Kit := preload("res://kit.gd")
const LONG := 2.2
const OUT := 0.26
const HITS := [[0.12, "tick", -9.0, 1.2], [0.26, "tick", -9.0, 1.25], [0.40, "tick", -9.0, 1.2], [0.54, "tick", -9.0, 1.3], [0.68, "tick", -9.0, 1.2], [0.92, "slide_back", -6.0, 1.0], [1.10, "slide_home", -2.0, 0.95]]
const INK := Color("0a0c0f"); const PAPER := Color("f3f1ea"); const HOT := Color("ffc21a")
func paint(at: float, o: float) -> void:
	var a := 1.0 - o; var here := Vector2(W * 0.5, H * 0.46); var f := Kit.big()
	draw_rect(Rect2(0, 0, W, H), see(INK, a)); glow(here, 700, see(Color("c8741a"), 0.20 * a))
	for i in 26:                                        # dust in the light
		var y := fposmod(H * dice(i * 1.9) - at * (14.0 + 30.0 * dice(i)), H); draw_circle(Vector2(W * dice(i * 3.3) + 22.0 * sin(at + i), y), 1.0 + 1.6 * dice(i * 7.0), see(HOT, 0.30 * a))
	var lock := clampf((at - 0.86) / 0.24, 0.0, 1.0); lock = lock * lock * (3.0 - 2.0 * lock); var since := at - 1.10
	var full := wide(NAME, 128, f); var n := clampi(int((at - 0.10) * 17.0), 0, NAME.length()); var part := NAME.substr(0, n)
	var x := here.x - full * 0.5; draw_string(f, Vector2(x, here.y + 45), part, HORIZONTAL_ALIGNMENT_LEFT, -1, 128, see(PAPER, a))
	if at < 1.0 and fmod(at, 0.22) < 0.14: draw_rect(Rect2(x + wide(part, 128, f) + 10, here.y - 48, 10, 96), see(HOT, a))
	var open := 1.0 + 0.9 * (1.0 - lock) + o * 0.8 + (0.035 * exp(-since * 16.0) if since > 0.0 else 0.0); var r := Vector2(full * 0.5 + 62, 112) * open; var show := minf(1.0, at * 3.0) * a
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			var c := here + Vector2(sx * r.x, sy * r.y); draw_polyline(PackedVector2Array([c - Vector2(sx * 58, 0), c, c - Vector2(0, sy * 46)]), see(HOT, show), 6.0)
	for d: Vector2 in [Vector2.LEFT, Vector2.RIGHT]: draw_line(here + d * (r.x + 14), here + d * W, see(HOT, 0.35 * show), 1.5)
	for d: Vector2 in [Vector2.UP, Vector2.DOWN]: draw_line(here + d * (r.y + 14), here + d * H, see(HOT, 0.35 * show), 1.5)
	for i in range(-12, 13): if i != 0: var tick := 12.0 if i % 4 == 0 else 6.0; var q := here.x + i * 40.0 * open; draw_line(Vector2(q, here.y + r.y + 90 - tick), Vector2(q, here.y + r.y + 90 + tick), see(HOT, 0.28 * show), 1.5)
	if since > 0.0:
		var w := 250.0 * minf(1.0, since * 9.0); draw_rect(Rect2(here.x - w * 0.5, here.y + 134, w, 44), see(HOT, a)); say("PRESENTS", here + Vector2(0, 156), 32, see(INK, minf(a, since * 9.0 - 0.6)), Kit.bold())
		draw_rect(Rect2(0, 0, W, H), Color(1.0, 0.86, 0.6, 0.45 * exp(-since * 16.0) * a))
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
