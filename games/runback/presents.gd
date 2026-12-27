extends Control
# "CR8V GAMES presents", before the first menu: the tape runs back, stops, and plays.
# Any button goes on at once. The game waits behind it, music too, until that button is let go, so that it cannot
# also choose something in the menu. The core is the same in every game (tests/presents.sh); LONG, HITS and paint()
# are this one's own.
const Kit := preload("res://kit.gd")
const LONG := 2.4
const OUT := 0.34
const HITS := [[0.0, "rewind", -8.0, 1.0], [0.62, "tape_on", -4.0, 1.0]]
const TONES := [Color("ff8a1e"), Color("19d3c5"), Color("ff3d8b"), Color("ffe14a")]; const INK := Color("15100f"); const CREAM := Color("f6ead2")
func paint(at: float, o: float) -> void:
	var a := 1.0 - o; var here := Vector2(W * 0.5, H * 0.45); draw_rect(Rect2(0, 0, W, H), see(INK, a)); var f := Kit.big(); var since := at - 0.62
	var back := clampf(1.0 - at / 0.62, 0.0, 1.0); var play := clampf(since * 2.2, 0.0, 1.0); play = 1.0 - pow(1.0 - play, 3.0); glow(here, 700, see(Color("a8481a"), 0.26 * a))
	for i in 4:                                         # four tracks, down one side, round the bend and away
		var off := i * 30.0; var c := see(TONES[i], a * 0.95); var x := W * 0.5 - 610.0 + off; var y := H * 0.735 + off; var r := 170.0 - off; var way := play * (H * 0.735 - 150.0 + 270.0 + W)
		var seg := minf(way, y - r + off); if seg > 0.0: draw_line(Vector2(x, 0), Vector2(x, seg), c, 27.0)
		var bend := clampf((way - (y - r + off)) / (r * 1.5), 0.0, 1.0); if bend > 0.0: draw_arc(Vector2(x + r, y - r + off), r, PI, PI - bend * PI * 0.5, 24, c, 27.0)
		if bend >= 1.0: draw_line(Vector2(x + r - 1, y + off), Vector2(minf(W, x + way - y), y + off), c, 27.0)
	var tear := back * 1.0 + o * 0.8
	for band in 8:                                      # while it winds the picture is torn into strips
		if tear < 0.02 and band > 0: break
		var shift := 0.0 if tear < 0.02 else (dice(band + floorf(at * 24.0) * 7.0) - 0.5) * 420.0 * tear; var see_ := a * (1.0 if tear < 0.02 else 0.18)
		if tear >= 0.02 and band % 2: continue
		var p := here + Vector2(shift, 0 if tear < 0.02 else (band - 3.5) * 7.0 * tear)
		for i in 3: rim(NAME, p + Vector2(0, 0), 142, see(TONES[[2, 1, 0][i]], see_), f, [58, 40, 22][i])
		say(NAME, p, 142, see(CREAM, see_), f)
	if since > 0.35: for l: Array in spell("PRESENTS", 40, Kit.bold(), 16.0): say(l[0], here + Vector2(l[1], 124), 40, see(CREAM, minf(a, (since - 0.35) * 5.0)), Kit.bold())
	for i in int(5 + 26 * tear): var y := H * dice(i + floorf(at * 30.0) * 3.0); draw_rect(Rect2(W * dice(i * 2.2 + floorf(at * 30.0)) - 200.0, y, 120.0 + 700.0 * dice(i * 1.3) * (0.2 + tear), 2.0 + 5.0 * tear * dice(i * 6.0)), Color(1, 1, 1, (0.05 + 0.40 * tear) * a))
	for i in int(H / 5.0): draw_rect(Rect2(0, i * 5.0, W, 1.5), Color(0, 0, 0, 0.16 * a))
	var m := Kit.mono(); var word := "REW" if since < 0.0 else "PLAY"; var q := Vector2(W - 250, 70)
	if since < 0.0:
		for i in 2: draw_colored_polygon(PackedVector2Array([q + Vector2(-20 - i * 22, 0), q + Vector2(2 - i * 22, -13), q + Vector2(2 - i * 22, 13)]), see(CREAM, a))
	else: draw_colored_polygon(PackedVector2Array([q + Vector2(-20, -14), q + Vector2(4, 0), q + Vector2(-20, 14)]), see(CREAM, a))
	draw_string(m, q + Vector2(18, 12), word, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, see(CREAM, a))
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
