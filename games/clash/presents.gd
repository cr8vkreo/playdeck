extends Control
# "CR8V GAMES presents", before the first menu: two sides crash into each other.
# Any button goes on at once. The game waits behind it, music too, until that button is let go, so that it cannot
# also choose something in the menu. The core is the same in every game (tests/presents.sh); LONG, HITS and paint()
# are this one's own.
const Kit := preload("res://kit.gd")
const LONG := 2.1
const OUT := 0.32
const HITS := [[0.0, "swing3", -8.0, 0.8], [0.26, "heavy2", -5.0, 0.8], [0.26, "ko1", -9.0, 1.0]]
const LEFT := Color("e8283f"); const RIGHT := Color("2166f0"); const INK := Color("0b0d22"); const HOT := Color("ffcf3f")
func paint(at: float, o: float) -> void:
	var u := clampf(at / 0.26, 0.0, 1.0); var off := (1.0 - u * u) * (W * 0.62) + o * o * W * 0.75; var mid := W * 0.5
	if o <= 0.0: draw_rect(Rect2(0, 0, W, H), Color.BLACK)
	var since := maxf(0.0, at - 0.26); var shake := exp(-since * 9.0) * 16.0 if at > 0.26 else 0.0
	var j := Vector2(sin(at * 91.0), cos(at * 77.0)) * shake
	for s: float in [-1.0, 1.0]:
		var c := LEFT if s < 0.0 else RIGHT; var x := mid + s * off + j.x; var far := x + s * W
		quad(Vector2(x + 90, 0), Vector2(far, 0), Vector2(far, H), Vector2(x - 90, H), c)
		for i in 9:                                     # the wind of it
			var y := H * (i + 0.5) / 9.0; var run := W * (0.16 + 0.34 * dice(i + s * 3.0)); var from := x + s * (60.0 + W * 0.42 * dice(i * 2.3 + s)) + 90.0 * (1.0 - 2.0 * y / H)
			quad(Vector2(from, y - 5), Vector2(from + s * run, y - 1), Vector2(from + s * run, y + 1), Vector2(from, y + 5), see(c.lightened(0.35), 0.5))
		quad(Vector2(x + 90, 0), Vector2(x + 90 + s * 14, 0), Vector2(x - 90 + s * 14, H), Vector2(x - 90, H), see(Color.WHITE, 0.85))
	if at < 0.26: return
	var f := Kit.big(); var grow := 1.0 + 0.7 * exp(-since * 14.0); var a := 1.0 - o * 1.6
	var here := Vector2(mid, H * 0.47) + j
	quad(here + Vector2(-W, 96), here + Vector2(W, 60), here + Vector2(W, 60 + 74 * minf(1.0, since * 7.0)), here + Vector2(-W, 96 + 74 * minf(1.0, since * 7.0)), see(INK, a))
	rim(NAME, here, 150, see(INK, a), f, 30, -0.03, Vector2(grow, grow)); say(NAME, here, 150, see(Color.WHITE, a), f, -0.03, Vector2(grow, grow))
	say("P R E S E N T S", here + Vector2(0, 114), 38, see(HOT, minf(a, since * 6.0 - 0.6)), f, -0.014)
	draw_rect(Rect2(0, 0, W, H), Color(1, 1, 1, exp(-since * 11.0)))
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
