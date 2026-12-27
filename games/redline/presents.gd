extends Control
# "CR8V GAMES presents", before the first menu: headlights sweep the name out of the dark.
# Any button goes on at once. The game waits behind it, music too, until that button is let go, so that it cannot
# also choose something in the menu. The core is the same in every game (tests/presents.sh); LONG, HITS and paint()
# are this one's own.
const Kit := preload("res://kit.gd")
const LONG := 2.2
const OUT := 0.28
const HITS := [[0.05, "whoosh", -3.0, 0.72], [1.12, "shift", -6.0, 0.9]]
const RED := Color("ff2f3a"); const ICE := Color("eef3f8"); const NIGHT := Color("05070b")
func paint(at: float, o: float) -> void:
	var a := 1.0 - o; var here := Vector2(W * 0.5, H * 0.46); var road := H * 0.655; draw_rect(Rect2(0, 0, W, H), see(NIGHT, a))
	var u := clampf((at - 0.05) / 0.85, 0.0, 1.0); var car := lerpf(-W * 0.25, W * 1.75, u * u * (3.0 - 2.0 * u)); var f := Kit.big()
	for i in 14:                                        # the town going by
		var s := 0.35 + dice(i * 1.7); var x := fposmod(W * 1.4 * dice(i) - at * 520.0 * s, W * 1.4) - W * 0.2; var y := H * (0.12 + 0.20 * dice(i * 4.1)); draw_line(Vector2(x, y), Vector2(x + 130.0 * s, y), see(Color("ff9a5a") if i % 3 else Color("7aa8ff"), 0.13 * a), 3.0 + 3.0 * s)
	glow(Vector2(car + 120, here.y), 520, see(Color("cfe2ff"), 0.50 * a)); quad(Vector2(car - 40, road - 60), Vector2(car + W * 0.7, road - 330), Vector2(car + W * 0.7, road + 90), Vector2(car - 40, road - 40), see(Color("cfe2ff"), 0.07 * a))
	draw_rect(Rect2(0, road, W, 2), see(ICE, 0.16 * a)); glow(Vector2(car, road + 40), 330, see(Color("cfe2ff"), 0.20 * a))
	for l: Array in spell(NAME, 142, f, 2.0):
		var p := here + Vector2(l[1], 0); var lit := clampf((car - p.x + 260.0) / 260.0, 0.0, 1.0); var near := exp(-pow((car - p.x) / 210.0, 2.0))
		if lit <= 0.0: continue
		say(l[0], p + Vector2(0, 6), 142, see(Color("38465c"), lit * a), f, 0.0, Vector2.ONE, 0.20); say(l[0], p, 142, see(ICE.lerp(Color.WHITE, near), lit * a), f, 0.0, Vector2.ONE, 0.20)
		draw_set_transform_matrix(base * Transform2D(Vector2(1, 0), Vector2(0.20, -0.45), Vector2(p.x - 20.0, road + 40.0))); draw_string(f, Vector2(-wide(l[0], 142, f) * 0.5, 50), l[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 142, see(ICE, 0.07 * lit * a)); draw_set_transform_matrix(base)
	for y: float in [-34.0, -6.0]:                      # and its tail lights stay in the eye
		var tail := maxf(0.0, car - 60.0); var from := maxf(0.0, tail - W * 1.1); if tail > 0.0: draw_polygon(PackedVector2Array([Vector2(from, road + y), Vector2(tail, road + y - 5), Vector2(tail, road + y + 5)]), PackedColorArray([Color(RED, 0), Color(RED, 0.9 * a), Color(RED, 0.9 * a)]))
	var s2 := at - 0.95; if s2 > 0.0: var w := 860.0 * (1.0 - pow(1.0 - minf(1.0, s2 * 3.0), 3.0)); quad(here + Vector2(-w * 0.5, 96), here + Vector2(w * 0.5 + 8, 96), here + Vector2(w * 0.5, 104), here + Vector2(-w * 0.5 - 8, 104), see(RED, a)); say("P R E S E N T S", here + Vector2(0, 178), 34, see(ICE, minf(a, s2 * 4.0 - 0.5)), Kit.bold(), 0.0, Vector2.ONE, 0.20)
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
