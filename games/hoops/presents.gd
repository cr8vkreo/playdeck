extends Control
# "CR8V GAMES presents", before the first menu: a ball on the blacktop, a word for every bounce.
# Any button goes on at once. The game waits behind it, music too, until that button is let go, so that it cannot
# also choose something in the menu. The core is the same in every game (tests/presents.sh); LONG, HITS and paint()
# are this one's own.
const Kit := preload("res://kit.gd")
const LONG := 2.35
const OUT := 0.3
const HITS := [[0.34, "bounce1", 0.0, 0.92], [0.86, "bounce3", -2.0, 0.96], [1.30, "bounce2", -5.0, 1.0], [1.62, "bounce4", -9.0, 1.04]]
const INK := Color("0f1116"); const PAPER := Color("f6f3ea"); const HOT := Color("e5312c"); const TAPE := Color("ece4cf"); const BALL := Color("e2722b")
const FALLS := [0.34, 0.86, 1.30, 1.62, 1.86]
func height(at: float) -> float:                    # above the ground, 1 is as high as it was dropped from
	if at < FALLS[0]: return 1.0 - pow(at / FALLS[0], 2.0)
	for i in 4:
		if at < FALLS[i + 1]: var u: float = (at - FALLS[i]) / (FALLS[i + 1] - FALLS[i]); return 4.0 * u * (1.0 - u) * [0.56, 0.34, 0.17, 0.07][i]
	return 0.0
func paint(at: float, o: float) -> void:
	var a := 1.0 - o; var floor_ := H * 0.80; var mid := W * 0.5
	draw_rect(Rect2(0, 0, W, H), see(INK, a))
	for i in 170: draw_circle(Vector2(W * dice(i), H * dice(i * 1.7 + 5.0)), 0.8 + 1.4 * dice(i * 3.1), Color(1, 1, 1, a * 0.05))
	draw_arc(Vector2(mid, floor_ + 250), 420, PI, TAU, 64, see(PAPER, 0.20 * a), 9.0, true); draw_line(Vector2(0, floor_ + 60), Vector2(W, floor_ + 60), see(PAPER, 0.20 * a), 9.0)
	glow(Vector2(mid, H * 0.40), 620, see(Color("ffb45a"), 0.16 * a))
	var f := Kit.marker(); var words := [["CR8V", FALLS[0], Vector2(mid - 310, H * 0.37), -0.05, HOT], ["GAMES", FALLS[1], Vector2(mid + 232, H * 0.40), -0.05, PAPER]]
	for w: Array in words:
		var s: float = at - w[1]
		if s < 0.0: continue
		var g := 1.0 + 0.5 * exp(-s * 16.0) - 0.10 * sin(minf(s * 14.0, PI)); var here: Vector2 = w[2] - Vector2(0, 26.0 * exp(-s * 8.0) * absf(cos(s * 12.0)))
		for i in 7:                                     # paint runs down
			var x := (dice(i + w[1] * 9.0) - 0.5) * 300.0; draw_line(here + Vector2(x, 30), here + Vector2(x, 30 + minf(s * 110.0, 34.0 + 60.0 * dice(i * 5.0))), see(w[4], a * 0.75), 4.0)
		say(w[0], here, 168, see(w[4], a), f, w[3], Vector2(g, 2.0 - g if g < 1.3 else g))
	var s2 := at - FALLS[2]
	if s2 > 0.0:
		var here := Vector2(mid, H * 0.585); var w := 300.0 * minf(1.0, s2 * 6.0)
		quad(here + Vector2(-w * 0.5 - 6, -24), here + Vector2(w * 0.5, -30), here + Vector2(w * 0.5 + 7, 25), here + Vector2(-w * 0.5, 28), see(TAPE, a)); say("PRESENTS", here, 34, see(INK, minf(a, s2 * 7.0 - 0.6)), f, -0.02)
	var roll := maxf(0.0, at - FALLS[1]); var y := floor_ - 52.0 - height(at) * (floor_ + 60.0); var c := Vector2(mid + roll * roll * 330.0, y); var low := height(at)
	draw_set_transform_matrix(base * Transform2D(0.0, Vector2(1.0, 0.2), 0.0, Vector2(c.x, floor_ + 2))); draw_circle(Vector2.ZERO, 54.0 * (1.0 + low), Color(0, 0, 0, a * 0.6 * (1.0 - low * 0.8))); draw_set_transform_matrix(base)
	draw_set_transform_matrix(base * Transform2D(at * 1.5 + roll * roll * 5.0, c)); draw_circle(Vector2.ZERO, 53, see(INK, a), true, -1.0, true); draw_circle(Vector2.ZERO, 49, see(BALL, a), true, -1.0, true); draw_circle(Vector2(-12, -14), 26, Color(1, 0.85, 0.6, 0.16 * a), true, -1.0, true)
	draw_line(Vector2(-49, 0), Vector2(49, 0), see(INK, a), 3.5, true); draw_line(Vector2(0, -49), Vector2(0, 49), see(INK, a), 3.5, true); draw_arc(Vector2(-62, 0), 46, -0.86, 0.86, 20, see(INK, a), 3.5, true); draw_arc(Vector2(62, 0), 46, PI - 0.86, PI + 0.86, 20, see(INK, a), 3.5, true)
	draw_set_transform_matrix(base)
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
