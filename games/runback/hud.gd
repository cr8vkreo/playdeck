extends Control
# Everything drawn flat, for a picture 1080 high: an old tape machine and the sleeve of a record.
const Signs := preload("res://signs.gd")
const Kit := preload("kit.gd")
const Story := preload("story.gd")
const Tape := preload("tape.gd")
const Pads := preload("pads.gd")
const TONES := [Color("ff8a1e"), Color("19d3c5"), Color("ff3d8b"), Color("ffe14a")]
const CREAM := Color("f6ead2")
const INK := Color("15100f")
const GOLD := Color("f1b63a")
const RED := Color("e5303a")
const SAY := {hold = "HOLD THE POWER DOWN", play = "START THE TAPE MACHINE", wheel = "TURN THE WHEEL", take = "TAKE IT", tap = "TAP HIM ON THE SHOULDER"}
const TAG := {hold = "POWER", wheel = "WHEEL", play = "TAPE DECK", tap = "GUARD", take = "TAKE"}
const RANKS := ["", "GOLD", "PLATINUM", "DIAMOND"]
const RANK_TONE := [CREAM, Color("f1b63a"), Color("dfe6ee"), Color("8fe6ff")]
var ring: Node
var k := 1.0
var W := 1920.0
var H := 1080.0
var hits: Array = []
var t_ := 0.0
var page_t := 0.0
var leaf := 0
var words := ["", ""]
var words_t := 0.0
var toasts: Array = []             # [text, tone, seconds]
var one_ := 9.0
var cut_t := -1.0
var why := ""
var back_ := 0.0                   # how far the picture is a tape running back
var jump := 0.0                    # a take that skips
var jump_at := Vector3.ZERO
var waves := {}
var warm := 0
var soft: GradientTexture2D = null
func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
func point() -> Vector2: return get_local_mouse_position()
func clear() -> void:
	toasts = []
	say("", "")
	fresh()
func fresh() -> void:
	cut_t = -1.0
	one_ = 9.0
	jump = 0.0
	back_ = 0.0
	toasts = []
func say(a: String, who: String) -> void:
	words = [a, who]
	words_t = 0.0
func toast(a: String, tone: int) -> void:
	toasts.append([a, tone, 0.0])
	if toasts.size() > 3: toasts.pop_front()
func one() -> void: one_ = 0.0
func cut_(w: String) -> void:
	cut_t = 0.0
	why = {guard = "THE GUARD SAW YOU", eye = "THE CAMERA SAW YOU", laser = "YOU TOUCHED A LASER"}.get(w, "")
func rewind(on: bool) -> void:
	back_ = 1.0 if on else 0.0
	if on:
		cut_t = -1.0
		toasts = []
func glitch(c: Node3D) -> void:
	jump = 1.0
	jump_at = c.position + Vector3(0, 1.0, 0)
func tick(dt: float) -> void:
	t_ += dt
	page_t += dt
	words_t += dt
	one_ += dt
	if cut_t >= 0.0: cut_t += dt
	jump = move_toward(jump, 0.0, dt * 1.8)
	for q: Array in toasts: q[2] += dt
	toasts = toasts.filter(func (q: Array) -> bool: return q[2] < 3.2)
	queue_redraw()
# ---- letters and shapes, in a picture 1080 high
func v(x: float, y: float) -> Vector2: return Vector2(x, y) * k
func box(x: float, y: float, w: float, h: float, c: Color) -> void: draw_rect(Rect2(v(x, y), v(w, h)), c)
func wide(s: String, f: Font, z: float) -> float: return f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(1, int(z * k))).x / k
func tx(s: String, x: float, y: float, z: float, c: Color, f: Font, al := 0, shade := 0.0) -> float:
	var n := maxi(1, int(z * k))
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, n).x
	var p := v(x, y) - Vector2(w * al * 0.5, 0)
	if shade > 0.0: draw_string(f, p + v(0, z * 0.05 + 1.5), s, HORIZONTAL_ALIGNMENT_LEFT, -1, n, Color(0, 0, 0, shade * c.a))
	draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, n, c)
	return w / k
# Words over several lines. Gives how high it became.
func para(s: String, x: float, y: float, w: float, z: float, c: Color, f: Font, al := 0, lead := 1.22) -> float:
	var line := ""
	var h := 0.0
	for q: String in s.split(" "):
		var n := (line + " " + q).strip_edges()
		if wide(n, f, z) > w and line != "":
			tx(line, x, y + h, z, c, f, al)
			h += z * lead
			line = q
		else: line = n
	if line != "":
		tx(line, x, y + h, z, c, f, al)
		h += z * lead
	return h
func slab(x: float, y: float, w: float, h: float, c: Color, r := 10.0, edge := Color.TRANSPARENT, thick := 0.0) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(int(r * k))
	if thick > 0.0:
		s.border_color = edge
		s.set_border_width_all(maxi(1, int(thick * k)))
	draw_style_box(s, Rect2(v(x, y), v(w, h)))
# A button as it is on what you hold.
func key(what: String, x: float, y: float, z := 34.0) -> float:
	var pad: bool = ring.pads.by_pad
	var s: String = ring.pads.key(what)
	var f := Kit.bold()
	var w := maxf(z * 1.25, wide(s, f, z * 0.78) + z * 0.6)
	if pad and s.length() == 1:
		w = z * 1.25
		draw_circle(v(x + w * 0.5, y - z * 0.34), w * 0.5 * k, INK)
		draw_circle(v(x + w * 0.5, y - z * 0.34), (w * 0.5 - 3.0) * k, Color("55505f") if Signs.maker == "nintendo" else Signs.hue(Pads.PAD[what]).darkened(0.18))
		tx(s, x + w * 0.5 - z * 0.03, y - z * 0.05, z * 0.82, Color.WHITE, f, 1)
	else:
		slab(x, y - z * 0.90, w, z * 1.14, CREAM, 7, INK, 2.5)
		tx(s, x + w * 0.5 - z * 0.03, y - z * 0.06, z * 0.78, INK, f, 1)
	return w
func stripes(x: float, y: float, w: float, z: float, a := 1.0) -> void: for i in 4: box(x, y + i * z, w, z * 0.72, Color(TONES[i], a))
func place(p: Vector3) -> Vector2:
	var c: Camera3D = ring.cam
	return Vector2(-1, -1) if c.is_position_behind(p) else c.unproject_position(p) / k
func beat() -> float: return pow(1.0 - fmod(ring.job.tick / float(Tape.BEAT), 1.0), 2.0)
# ---- the picture
func _draw() -> void:
	k = minf(size.y / 1080.0, size.x / 1440.0)
	W = size.x / k
	H = size.y / k
	hits = []
	if warm < 2:                       # the letters are made before they are needed
		warm += 1
		for f: Font in [Kit.big(), Kit.plain(), Kit.bold(), Kit.mono()]: for z: float in [24.0, 34.0, 44.0]: tx("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789.,!?'", -9000, -100, z, CREAM, f)
	match ring.mode:
		"menu": _menu()
		"open": _open()
		"count":
			_tags()
			_strip()
			_count()
		"rec":
			_marks()
			_tags()
			_strip()
			_prompt()
			_toasts()
		"cut":
			_tags()
			_strip()
			_cut()
		"reel": _reel()
		"arm": _arm()
		"final":
			_bars(1.0)
			_strip()
			_toasts()
		"result": _result()
		"pause": _pause()
	if ring.curtain > 0.0: _curtain(ring.curtain)
func _curtain(a: float) -> void:             # four colours go across, and it is dark behind them
	for i in 4:
		var g := clampf(a * 1.7 - i * 0.18, 0.0, 1.0)
		box(-20, 0, (W + 40) * g, H, TONES[i].darkened(0.1))
	box(-20, 0, (W + 40) * clampf(a * 1.75 - 0.75, 0.0, 1.0), H, INK)
func _bars(a: float) -> void:
	box(0, 0, W, 96 * a, INK)
	box(0, H - 96 * a, W, 96 * a, INK)
# ---- the tape
func wave(i: int) -> Dictionary:
	var t: Tape = ring.job.takes[i]
	if not t: return {}
	var w: Dictionary = waves.get(i, {})
	if w.is_empty() or w.tape != t: w = {tape = t, up = 0, v = PackedFloat32Array()}
	while (w.up + 1) * 20 <= t.n:
		var a: int = w.up * 20
		var g := clampf(t.at(a).distance_to(t.at(a + 19)) / 1.5, 0.0, 1.0)
		if t.flag(a + 10) & 24 > 0: g = maxf(g, 0.8)
		w.v.append(0.16 + 0.84 * g * (0.72 + 0.28 * sin(w.up * 2.4 + i)))
		w.up += 1
	waves[i] = w
	return w
func lane(i: int, x: float, y: float, w: float, h: float, a := 1.0) -> void:
	var t: Tape = ring.job.takes[i]
	if not t: return
	var c: Color = Color(TONES[i], a)
	var g := wave(i)
	var step := w / 128.0
	for q: int in g.up:
		var u: float = g.v[q] * h * 0.86
		box(x + q * step + 0.5, y + (h - u) * 0.5, step - 1.2, u, c)
	var from := -1
	for z: int in t.acts: for b: Array in t.acts[z]:
		if b[0] == "hold": from = z
		elif b[0] == "let" and from >= 0:
			box(x + w * from / Tape.LONG, y + h * 0.42, w * (z - from) / Tape.LONG, h * 0.16, Color(CREAM, a))
			from = -1
	if from >= 0: box(x + w * from / Tape.LONG, y + h * 0.42, w * (t.n - from) / Tape.LONG, h * 0.16, Color(CREAM, a))
	if t.cut >= 0: box(x + w * t.n / Tape.LONG - 2, y, 4, h, Color(RED, a))
func _strip() -> void:
	var j: Node = ring.job
	var w := minf(1180.0, W - 560.0)
	var x := (W - w) * 0.5
	var y := 40.0
	slab(x - 16, y - 14, w + 32, 106, Color(INK, 0.82), 12)
	for b in 17: box(x + w * b / 16.0 - 1, y, 2, 78, Color(CREAM, 0.42 if b % 4 == 0 else 0.13))
	for i in 4:
		if i == j.armed: box(x, y + i * 20 - 0.5, w, 18, Color(TONES[i], 0.13))
		lane(i, x, y + i * 20, w, 17, 1.0 if i == j.armed else 0.86)
	var p := x + w * clampf(j.tick / float(Tape.LONG), 0.0, 1.0)
	box(p - 2, y - 8, 4, 94, CREAM)
	draw_colored_polygon(PackedVector2Array([v(p - 9, y - 14), v(p + 9, y - 14), v(p, y - 2)]), CREAM)
	var b := mini(j.tick / Tape.BAR, 15)
	if ring.mode in ["rec", "count", "cut", "reel"]:
		var on: bool = fmod(t_, 1.0) < 0.6 or ring.mode != "rec"
		if on: draw_circle(v(x - 196, y + 22), 11 * k, RED)
		tx("TAKE %d" % (j.armed + 1), x - 176, y + 34, 38, TONES[maxi(0, j.armed)], Kit.bold(), 0, 0.8)
	else: tx("THE RECORD", x - 216, y + 34, 38, CREAM, Kit.bold(), 0, 0.8)
	tx("BAR %02d" % (b + 1), x - 206, y + 70, 28, CREAM, Kit.mono(), 0, 0.8)
	for i in 4:
		var now: bool = j.tick / Tape.BEAT % 4 == i and ring.mode != "count"
		draw_circle(v(x + w + 44 + i * 34, y + 38), (12.0 + 6.0 * beat() if now else 8.0) * k, CREAM if now else Color(CREAM, 0.34))
	if ring.spool: tx("x3  >>", x + w + 32, y + 84, 28, GOLD, Kit.mono(), 0, 0.8)
# Who is who, over their heads.
func _tags() -> void:
	var j: Node = ring.job
	for c: Node3D in j.crew:
		if c.live or not c.visible or not c.there(): continue
		var p := place(c.position + Vector3(0, 1.62 if c.low else 2.02, 0))
		if p.x < 0: continue
		var far_: float = c.position.distance_to(ring.cam.position)
		var z := clampf(110.0 / maxf(far_, 1.0), 14.0, 34.0)
		draw_circle(p * k, z * 0.78 * k, Color(TONES[c.take], 0.92))
		tx(str(c.take + 1), p.x - z * 0.03, p.y + z * 0.34, z, INK, Kit.bold(), 1)
	var g: Node3D = j.guard
	if g.visible and g.up() and (g.worry > 0.02 or g.state in ["look", "got"]):
		var p := place(g.position + Vector3(0, 2.22, 0))
		if p.x >= 0:
			var w: float = maxf(g.worry, 0.12)
			draw_circle(p * k, 25 * k, Color(INK, 0.85))
			draw_arc(p * k, 20 * k, -PI / 2, -PI / 2 + TAU * w, 32, GOLD.lerp(RED, w), 7 * k, true)
			tx("!" if w > 0.5 else "?", p.x - 1, p.y + 12, 34, CREAM, Kit.bold(), 1)
	elif g.visible and g.state == "down":
		var p := place(g.position + g.global_basis.y * 0.0 + Vector3(0, 0.9, 0))
		var left: int = ceili((g.long - g.clock) / float(Tape.BAR))
		if p.x >= 0 and g.position.distance_to(ring.cam.position) < 9.0: tx("WAKES IN %d BAR%s" % [left, "" if left == 1 else "S"], p.x, p.y, 26, CREAM, Kit.bold(), 1, 0.8)
	if j.you and j.you.seen > 0.02:                  # how much of you they have
		var s: float = j.you.seen
		var c := GOLD.lerp(RED, s)
		slab(W * 0.5 - 130, H - 226, 260, 16, Color(INK, 0.8), 8)
		box(W * 0.5 - 125, H - 222, 250 * s, 8, c)
		tx("SEEN", W * 0.5, H - 236, 28, c, Kit.bold(), 1, 0.8)
		for i in 5: draw_rect(Rect2(v(i * 5, i * 5), v(W - i * 10, H - i * 10)), Color(RED, 0.16 * s * (1.0 - i * 0.18)), false, 6 * k)
# Where the job goes on, and when the other wheel turns.
func _marks() -> void:
	var j: Node = ring.job
	if not j.you: return
	var goal := Vector3.INF
	var name_ := ""
	if j.you.carry_ >= 0:
		goal = Vector3(j.told_.van[0], 1.1, j.told_.van[1])
		name_ = "VAN"
	else:
		var other := next_wheel()
		if not other.is_empty():
			goal = j._v(j.told_.wheels[other.which])
			var p := place(goal)
			var left: float = other.at - j.tick - ring.part
			var near: bool = j.you.position.distance_to(goal) < 4.2
			name_ = "WHEEL IN %d" % ceili(left / Tape.BEAT) if left > 0 else "NOW"
			if p.x >= 0 and near and left < 200 and left > -j.TOGETHER:
				var r := 42.0 + 150.0 * maxf(0.0, left) / 160.0
				var c: Color = TONES[other.take]
				draw_arc(p * k, 42 * k, 0, TAU, 48, Color(CREAM, 0.9), 5 * k, true)
				draw_arc(p * k, r * k, 0, TAU, 64, c if left > 8 else Color("3dff7a"), 8 * k, true)
				tx("NOW" if left <= 8 else str(ceili(left / Tape.BEAT)), p.x, p.y + 14, 44, CREAM, Kit.bold(), 1, 0.9)
				return
		elif j.vault_open() and j.things[0].by < 0 and not j.things[0].safe:
			goal = j.things[0].at + Vector3(0, 0.5, 0)
			name_ = "THE MASTER"
		elif not j.holding() and not _has("hold"):
			goal = j._v(j.told_.lever)
			name_ = "POWER"
		elif not _has("wheel"):
			goal = j._v(j.told_.wheels[0 if j.you.position.x < 0 else 1])
			name_ = "WHEEL"
	if goal == Vector3.INF or not ring.set_.hints: return
	var d: float = Vector2(goal.x - j.you.position.x, goal.z - j.you.position.z).length()
	if d < 1.5: return
	var p := place(goal)
	var c: Vector3 = ring.cam.global_transform.affine_inverse() * goal
	if p.x < 60 or p.x > W - 60 or p.y < 150 or p.y > H - 120:
		var e := Vector2(c.x, -c.y).normalized() if absf(c.x) + absf(c.y) > 0.01 else Vector2.DOWN
		if c.z > 0.0: e.y = absf(e.y)
		p = Vector2(clampf(W * 0.5 + e.x * W, 90, W - 90), clampf(H * 0.5 + e.y * H * 0.6, 190, H - 190))
	var g := 6.0 * beat()
	draw_colored_polygon(PackedVector2Array([v(p.x, p.y - 15 - g), v(p.x + 15 + g, p.y), v(p.x, p.y + 15 + g), v(p.x - 15 - g, p.y)]), Color(INK, 0.8))
	draw_colored_polygon(PackedVector2Array([v(p.x, p.y - 10 - g), v(p.x + 10 + g, p.y), v(p.x, p.y + 10 + g), v(p.x - 10 - g, p.y)]), GOLD)
	tx("%s  %d M" % [name_, roundi(d)] if not name_.begins_with("WHEEL IN") else name_, p.x, p.y + 48, 26, CREAM, Kit.bold(), 1, 0.9)
func _has(what: String) -> bool:
	for t: Tape in ring.job.takes: if t: for q: int in t.acts: for a: Array in t.acts[q]: if a[0] == what: return true
	return false
# A take that turns a wheel later, or just did, while nobody turns the other one with it.
func next_wheel() -> Dictionary:
	var j: Node = ring.job
	var at := [-1, -1]
	var who := [0, 0]
	for i in 4:
		if i == j.armed or not j.takes[i]: continue
		for q: int in j.takes[i].acts:
			if q < j.tick - j.TOGETHER: continue
			for a: Array in j.takes[i].acts[q]:
				if a[0] == "wheel" and (at[a[1]] < 0 or q < at[a[1]]):
					at[a[1]] = q
					who[a[1]] = i
	if at[0] >= 0 and at[1] >= 0 and absi(at[0] - at[1]) <= j.TOGETHER: return {}
	if absi(j.wheels[0] - j.wheels[1]) <= j.TOGETHER and j.wheels[0] > 0: return {}
	for i in 2: if at[i] >= 0: return {which = 1 - i, at = at[i], take = who[i]}
	return {}
func _prompt() -> void:
	var j: Node = ring.job
	var y: Node3D = j.you
	if not y: return
	var s := ""
	if y.state == "hold": s = "LET GO"
	elif not j.near_.is_empty(): s = SAY.get(j.near_.what, "") if j.near_.what != "take" else ("TAKE THE MASTER" if j.near_.which == 0 else "TAKE THE GOLD RECORD")
	if s != "":
		var g := beat()
		var w := wide(s, Kit.bold(), 44) + 110
		slab(W * 0.5 - w * 0.5 - 14 - g * 4, H - 186 - g * 4, w + 28 + g * 8, 72 + g * 8, Color(INK, 0.86), 14, Color(GOLD, 0.25 + 0.75 * g), 3)
		var q := key("USE", W * 0.5 - w * 0.5 + 8, H - 138, 40)
		tx(s, W * 0.5 - w * 0.5 + q + 26, H - 135, 44, CREAM, Kit.bold())
	if one_ < 0.9:
		var a := clampf(2.2 - one_ * 2.6, 0.0, 1.0)
		tx("ON THE ONE", W * 0.5, H * 0.36 - one_ * 40, 74 + 26 * maxf(0.0, 1.0 - one_ * 6.0), Color(GOLD, a), Kit.big(), 1, 0.7)
	if ring.set_.hints:
		var x := W - 40.0
		var h := H - 40.0
		slab(W - 262, h - 216, 300, 246, Color(INK, 0.62), 16)
		for q: Array in [["BACK", "RUN IT BACK"], ["SNEAK", "STAND" if y.low else "SNEAK"], ["RUN", "RUN"], ["DANCE", "DANCE"], ["SPOOL", "WAIT FASTER"]]:
			tx(q[1], x, h, 28, Color(CREAM, 0.92), Kit.bold(), 2, 0.9)
			var n := wide(ring.pads.key(q[0]), Kit.bold(), 28 * 0.78) + 28 * 0.6
			key(q[0], x - wide(q[1], Kit.bold(), 28) - maxf(n, 35.0) - 12, h, 28)
			h -= 44
	if y.carry_ >= 0:
		var a := "THE MASTER" if y.carry_ == 0 else "GOLD RECORD"
		slab(36, H - 92, wide(a, Kit.bold(), 34) + 86, 56, Color(INK, 0.82), 28)
		draw_circle(v(66, H - 64), 20 * k, GOLD)
		draw_circle(v(66, H - 64), 6 * k, INK)
		tx(a, 100, H - 52, 34, CREAM, Kit.bold())
	if j.score.home and ring.mode == "rec": tx("THE TAPE IS HOME. GET MORE GOLD, OR RUN IT BACK", W * 0.5, H - 40, 32, GOLD, Kit.bold(), 1, 0.9)
func _toasts() -> void:
	var y := 196.0
	for q: Array in toasts:
		var a := minf(clampf(q[2] * 7.0, 0.0, 1.0), clampf((3.2 - q[2]) * 3.0, 0.0, 1.0))
		var c: Color = [CREAM, Color("19d3c5"), GOLD, RED][q[1]]
		var w := wide(q[0], Kit.bold(), 38) + 60
		var x := lerpf(-w, 36.0, a)
		slab(x, y - 40, w, 56, Color(INK, 0.86), 8)
		box(x, y - 40, 10, 56, c)
		tx(q[0], x + 32, y, 38, c, Kit.bold())
		y += 68
	if jump > 0.0:
		var p := place(jump_at)
		if p.x >= 0: for i in 9: box(p.x - 90 + sin(i * 7.1 + t_ * 40) * 40, p.y - 120 + i * 28, 180, 9, Color(TONES[i % 4], jump * 0.7))
# ---- between the takes
func _count() -> void:
	var n := 4 - int(ring.count)
	var a: Array = ring.advice()
	var g := fmod(ring.count, 1.0)
	var c := v(W * 0.5, H * 0.46)
	draw_circle(c, 118 * k, Color(INK, 0.72))
	draw_arc(c, 104 * k, -PI / 2, -PI / 2 + TAU * g, 48, TONES[ring.job.armed], 12 * k, true)
	tx(str(maxi(1, n)), W * 0.5 - 4, H * 0.46 + 54, 150, CREAM, Kit.big(), 1)
	var w := minf(W - 120.0, 1160.0)
	slab((W - w) * 0.5, H - 268, w, 178, Color(INK, 0.84), 14)
	stripes((W - w) * 0.5 + 34, H - 236, 78, 26)
	tx("TAKE %d" % (ring.job.armed + 1), (W - w) * 0.5 + 142, H - 212, 34, TONES[ring.job.armed], Kit.bold())
	var y := H - 170
	for s: String in a: y += para(s, (W - w) * 0.5 + 142, y, w - 180, 38, CREAM, Kit.plain(), 0, 1.12)
func _cut() -> void:
	var a := clampf(cut_t * 9.0, 0.0, 1.0)
	box(0, 0, W, H, Color(RED, 0.30 * (1.0 - clampf(cut_t * 2.0, 0.0, 1.0)) + 0.10))
	draw_set_transform(v(W * 0.5, H * 0.5), -0.07, Vector2.ONE * (2.2 - 1.2 * a))
	var f := Kit.big()
	var z := int(230 * k)
	var w := f.get_string_size("Cut!", HORIZONTAL_ALIGNMENT_LEFT, -1, z).x
	for i in 4: draw_string(f, Vector2(-w * 0.5, 60 * k) + v(8, 8) * (4 - i), "Cut!", HORIZONTAL_ALIGNMENT_LEFT, -1, z, Color(TONES[i], a))
	draw_string(f, Vector2(-w * 0.5, 60 * k), "Cut!", HORIZONTAL_ALIGNMENT_LEFT, -1, z, Color(CREAM, a))
	draw_set_transform(Vector2.ZERO)
	tx(why, W * 0.5, H * 0.5 + 190, 54, Color(CREAM, a), Kit.bold(), 1, 0.9)
func _reel() -> void:                       # an old tape, running backwards
	var g := t_ * 60.0
	for i in 7:
		var y := fmod(i * 173.0 - g * (9.0 + i), H + 160.0)
		if y < 0: y += H + 160.0
		box(0, y - 80, W, 5 + 9 * absf(sin(i * 3.1 + t_ * 9)), Color(CREAM, 0.10 + 0.10 * absf(sin(i + t_ * 20))))
	for i in range(0, int(H), 6): box(0, i, W, 2, Color(0, 0, 0, 0.13))
	box(0, 0, W, H, Color(0.10, 0.16, 0.30, 0.10))
	_strip()
	for i in 3:
		var x := W * 0.5 - 250 - fmod(t_ * 300 + i * 60, 180)
		draw_colored_polygon(PackedVector2Array([v(x, H - 118), v(x + 46, H - 148), v(x + 46, H - 88)]), Color(CREAM, 0.9))
	tx("Run it back", W * 0.5 - 170, H - 94, 78, CREAM, Kit.big(), 0, 0.8)
func _arm() -> void:
	var j: Node = ring.job
	var m: RefCounted = ring.menu
	var a := clampf(page_t * 4.0, 0.0, 1.0)
	var top := H - 480.0 * smoothstep(0.0, 1.0, a)
	box(0, top, W, 480, Color(INK, 0.94))
	stripes(0, top - 24, W, 6)
	var s: Array = ring.advice()
	if ring.checking >= 0: s = ["Playing it through ..."]
	var w := maxf(wide(s[0], Kit.plain(), 40), wide(s[1], Kit.plain(), 40) if s.size() > 1 else 0.0) + 72
	slab(36, 34, w, 64 + 46 * (s.size() - 1) + 6, Color(INK, 0.84), 12)
	for i in s.size(): tx(s[i], 72, 80 + i * 46, 40, CREAM if i == 0 else Color(CREAM, 0.72), Kit.plain())
	var x := 230.0
	var wd := W - x - 60.0
	for b in 17:
		box(x + wd * b / 16.0 - 1, top + 34, 2, 300, Color(CREAM, 0.30 if b % 4 == 0 else 0.10))
		if b < 16: tx(str(b + 1), x + wd * (b + 0.5) / 16.0, top + 28, 20, Color(CREAM, 0.5), Kit.mono(), 1)
	for i in 4:
		var y := top + 40 + i * 74
		var on: bool = m.at == i
		if on: slab(40, y - 2, W - 72, 72, Color(TONES[i], 0.20), 10, TONES[i], 3)
		hits.append([Rect2(v(40, y - 2), v(W - 72, 72)), i])
		draw_circle(v(80, y + 34), 24 * k, TONES[i])
		tx(str(i + 1), 78, y + 47, 38, INK, Kit.bold(), 1)
		var t: Tape = j.takes[i]
		tx(("CUT" if t.cut >= 0 else "TAKE") if t else "EMPTY", 118, y + 46, 32, (RED if t.cut >= 0 else CREAM) if t else Color(CREAM, 0.42), Kit.bold())
		if t:
			lane(i, x, y + 6, wd, 40)
			var last := -999.0
			for q: int in t.acts: for b: Array in t.acts[q]:
				var n: String = TAG.get(b[0], "")
				if b[0] == "take": n = "MASTER" if b[1] == 0 else "GOLD"
				var p := x + wd * q / Tape.LONG
				if n == "" or p - last < wide(n, Kit.bold(), 22) + 14: continue
				last = p
				box(p - 1.5, y + 4, 3, 62, CREAM)
				tx(n, p + 6, y + 65, 22, CREAM, Kit.bold())
		elif on: tx("THIS TRACK IS FREE", x + wd * 0.5, y + 46, 34, Color(TONES[i], 0.85), Kit.bold(), 1)
	if ring.checking >= 0 or ring.loop_ > 0.0:           # what you see up there is this moment
		var p := x + wd * clampf((ring.checking if ring.checking >= 0 else ring.reel_t) / Tape.LONG, 0.0, 1.0)
		box(p - 1.5, top + 34, 3, 300, CREAM)
	var y := top + 372.0
	var on: bool = m.at == 4
	var ok: bool = ring.won
	var ww := wide("MASTER IT", Kit.big(), 46) + 90
	slab(W - ww - 40, y - 18, ww, 80, (GOLD if on else Color(GOLD, 0.35)) if ok else Color(CREAM, 0.22 if on else 0.08), 14, CREAM if on else Color.TRANSPARENT, 3)
	tx("Master it", W - ww * 0.5 - 40, y + 38, 46, INK if ok and on else (CREAM if ok else Color(CREAM, 0.4)), Kit.big(), 1)
	hits.append([Rect2(v(W - ww - 40, y - 18), v(ww, 80)), 4])
	x = 48.0
	var say: Array = []
	if m.at < 4:
		say = [["USE", "RECORD OVER IT" if j.takes[m.at] else "RECORD"]]
		var other: bool = ring.spare[m.at] != null
		if j.takes[m.at] and other: say.append(["DANCE", "SWAP WITH THE TAKE BEFORE"])
		elif j.takes[m.at]: say.append(["DANCE", "EMPTY IT"])
		elif other: say.append(["DANCE", "BRING THE TAKE BACK"])
	elif ok: say = [["USE", "PLAY ALL OF IT AND PRESS THE RECORD"]]
	elif ring.checking < 0: tx("The master tape is not in the van yet.", x, y + 34, 34, Color(CREAM, 0.7), Kit.plain())
	for q: Array in say:
		if q[0] == "DANCE" and not ring.pads.by_pad:
			slab(x, y + 4, 44, 40, CREAM, 7, INK, 2.5)
			tx("X", x + 21, y + 34, 28, INK, Kit.bold(), 1)
			x += 58
		else: x += key(q[0], x, y + 35, 36) + 14
		var from := x
		x += tx(q[1], x, y + 37, 36, CREAM, Kit.bold()) + 44
		if q[0] == "DANCE": hits.append([Rect2(v(from - 60, y - 10), v(x - from + 20, 64)), m.at, "other"])
# ---- the pages
func _logo(x: float, y: float, z: float, a := 1.0) -> void:
	var f := Kit.big()
	for i in 4:
		tx("Run it", x + (4 - i) * z * 0.035, y + (4 - i) * z * 0.035, z, Color(TONES[i], a), f)
		tx("back", x + z * 0.42 + (4 - i) * z * 0.035, y + z * 0.86 + (4 - i) * z * 0.035, z, Color(TONES[i], a), f)
	tx("Run it", x, y, z, Color(CREAM, a), f)
	tx("back", x + z * 0.42, y + z * 0.86, z, Color(CREAM, a), f)
func list(x: float, y: float, w: float, step := 66.0, z := 46.0) -> void:
	var m: RefCounted = ring.menu
	for i: int in m.rows.size():
		var r: Dictionary = m.rows[i]
		var on: bool = i == m.at
		var h := y + i * step
		var c: Color = TONES[i % 4]
		if on:
			var g := 1.0 + 0.012 * sin(t_ * 9.4)
			slab(x - 24, h - step * 0.74, w * g, step * 0.94, c, 10)
		var ink: Color = INK if on else CREAM
		tx(r.name, x + (12 if on else 0), h, z, ink, Kit.bold(), 0, 0.0 if on else 0.8)
		if r.get("turns", false):
			var q := x + w - 60
			if r.has("of"):
				for b in 10: box(q - 260 + b * 26, h - 24, 18, 20, Color(ink, 1.0 if b < r.of else 0.22))
			else: tx(r.value, q, h, z * 0.86, ink, Kit.bold(), 2)
			hits.append([Rect2(v(x - 24, h - step * 0.74), v(w, step * 0.94)), i, (q - 130) * k])
		else: hits.append([Rect2(v(x - 24, h - step * 0.74), v(w, step * 0.94)), i])
func foot(what: Array) -> void:
	var x := 100.0
	for q: Array in what:
		x += key(q[0], x, H - 44, 30) + 12
		x += tx(q[1], x, H - 44, 30, CREAM, Kit.bold(), 0, 0.8) + 34
func _shade(a: float) -> void:                 # darker to the left, where the words are
	if not soft:
		soft = GradientTexture2D.new()
		soft.width = 256
		soft.height = 2
		soft.gradient = Gradient.new()
		soft.gradient.set_color(0, INK)
		soft.gradient.set_color(1, Color(INK, 0.0))
	draw_texture_rect(soft, Rect2(Vector2.ZERO, v(W * 0.62, H)), false, Color(1, 1, 1, a))
func _menu() -> void:
	var m: RefCounted = ring.menu
	if m.name() != "main":
		_page()
		return
	_shade(0.92)
	_logo(100, 210, 190, 1.0)
	stripes(100, 420, 560, 9)
	tx("A FOUR TRACK HEIST", 100, 496, 36, CREAM, Kit.mono(), 0, 0.8)
	var n: int = m.rows.size()
	list(124, minf(590.0, H - 90.0 - n * 64), 560, 64)
	var h: String = m.rows[m.at].hint
	tx(h, 100, H - 44, 32, Color(CREAM, 0.85), Kit.plain(), 0, 0.8)
	var b: Dictionary = ring.best
	if b.rank > 0:
		disc(W - 190, H - 200, 120, RANK_TONE[b.rank])
		tx("Best: " + RANKS[b.rank].capitalize(), W - 190, H - 44, 36, CREAM, Kit.plain(), 1, 0.9)
func disc(x: float, y: float, r: float, c: Color) -> void:
	draw_circle(v(x, y), r * k, c.darkened(0.45))
	draw_circle(v(x, y), (r - 3) * k, c)
	for i in 9: draw_arc(v(x, y), r * (0.42 + i * 0.062) * k, 0, TAU, 64, c.darkened(0.22), 1.5 * k, true)
	for s: float in [0.0, PI]:                  # light that turns on the grooves
		var a := t_ * 0.9 + s
		var p := PackedVector2Array([v(x, y)])
		for i in 7: p.append(v(x + cos(a + i * 0.06) * r * 0.97, y + sin(a + i * 0.06) * r * 0.97))
		draw_colored_polygon(p, Color(1, 1, 1, 0.30))
	draw_circle(v(x, y), r * 0.36 * k, Color("8a1420"))
	for i in 4: draw_arc(v(x, y), r * (0.17 + i * 0.045) * k, t_ * 1.6, t_ * 1.6 + PI * 1.2, 32, TONES[i], r * 0.035 * k, true)
	draw_circle(v(x, y), r * 0.035 * k, INK)
func _page() -> void:
	var m: RefCounted = ring.menu
	box(0, 0, W, H, Color(INK, 0.86))
	if m.name() == "keys":
		_guide()
		return
	var h: Array = m.heading()
	stripes(0, 120, 76, 18)
	tx(h[0], 100, 184, 92, CREAM, Kit.big())
	if h[1] != "": tx(h[1], 100, 250, 40, Color(CREAM, 0.8), Kit.plain())
	list(124, 340, 900 if m.name() == "options" else 620, 68)
	if m.rows[m.at].hint != "": tx(m.rows[m.at].hint, 100, H - 96, 34, Color(CREAM, 0.8), Kit.plain())
	foot([["USE", "CHOOSE"]] if ring.pads.by_pad else [])
func _guide() -> void:
	stripes(0, 74, 76, 18)
	tx("Guide", 100, 138, 92, CREAM, Kit.big())
	for i in 2:
		var on := leaf == i
		var s: String = ["THE JOB", "BUTTONS"][i]
		var x := 470.0 + i * 240
		slab(x, 84, 220, 58, TONES[i] if on else Color(CREAM, 0.12), 10)
		tx(s, x + 110, 126, 36, INK if on else CREAM, Kit.bold(), 1)
	if leaf == 0:
		var w := (W - 100 * 2 - 30 * 3) / 4.0
		for i in 4:
			var x := 100 + i * (w + 30)
			slab(x, 210, w, 640, Color(TONES[i], 0.14), 16, TONES[i], 3)
			tx(str(i + 1), x + 30, 330, 120, TONES[i], Kit.big())
			para(Story.CARDS[i][0], x + 30, 420, w - 50, 46, CREAM, Kit.bold(), 0, 1.0)
			para(Story.CARDS[i][1], x + 30, 540, w - 56, 35, Color(CREAM, 0.9), Kit.plain())
	else:
		var y := 268.0
		tx("CONTROLLER", 760, 206, 30, Color(CREAM, 0.6), Kit.mono())
		tx("KEYBOARD", 1060, 206, 30, Color(CREAM, 0.6), Kit.mono())
		for q: Array in [["MOVE", "Walk"], ["LOOK", "Look round"], ["USE", "Take, turn, hold, let go, tap"], ["RUN", "Run. He hears you when you are close"], ["SNEAK", "Go low, stand up"], ["DANCE", "Dance"], ["BACK", "Run it back: end this take"], ["SPOOL", "Let time go faster while you wait"]]:
			tx(q[1], 100, y, 40, CREAM, Kit.plain())
			tx(Signs.say(Pads.PAD[q[0]]).to_upper(), 760, y, 38, TONES[0], Kit.bold())
			tx(Pads.KEYS[q[0]].to_upper(), 1060, y, 38, TONES[1], Kit.bold())
			box(100, y + 18, minf(W - 200, 1240), 2, Color(CREAM, 0.12))
			y += 68
		para("Gold for the master. Platinum and diamond for three gold records, only three takes, and most things done on the beat.", 100, y + 22, minf(W - 200, 1240), 36, Color(GOLD, 0.95), Kit.plain())
	list(124, H - 70, 220, 66)
	tx("LEFT AND RIGHT TURN THE SHEET", W - 100, H - 70, 28, Color(CREAM, 0.6), Kit.mono(), 2)
	for i in 2: hits.append([Rect2(v(470.0 + i * 240, 84), v(220, 58)), 0, "leaf%d" % i])
func _pause() -> void:
	if ring.menu.name() == "pause":
		_shade(1.0)
		box(0, 0, W, H, Color(INK, 0.35))
		stripes(0, 120, 76, 18)
		tx("Paused", 100, 184, 110, CREAM, Kit.big(), 0, 0.8)
		list(124, 330, 620, 68)
	else: _page()
func _open() -> void:
	_bars(1.0)
	if words[0] != "":
		var a := clampf(words_t * 5.0, 0.0, 1.0)
		if words[1] == "": tx((words[0] as String).left(int(words_t * 26)), 80, H - 130, 40, Color(CREAM, a), Kit.mono(), 0, 0.9)
		else: tx(words[0], W * 0.5, H - 34, 42, Color(CREAM, a), Kit.plain(), 1)
	var s := "SKIP"
	var x := W - 60 - wide(s, Kit.bold(), 28)
	tx(s, x, 60, 28, Color(CREAM, 0.7), Kit.bold())
	var b := Signs.b("START") if ring.pads.by_pad else "ESC"
	tx(b, x - 16, 60, 28, GOLD, Kit.bold(), 2)
func _result() -> void:
	var r: Dictionary = ring.result
	if r.is_empty(): return
	var a := smoothstep(0.0, 1.0, clampf(page_t * 1.6, 0.0, 1.0))
	_shade(1.0)
	box(0, 0, W, H, Color(INK, 0.45))
	var c: Color = RANK_TONE[r.rank]
	var cx := W - 470.0
	disc(lerpf(W + 400, cx, a), H * 0.44, 330, c)
	tx(RANKS[r.rank].capitalize(), 100, 220, 170, c, Kit.big(), 0, 0.8)
	tx("THE MASTER IS YOURS AGAIN" if not r.new else "THE MASTER IS YOURS AGAIN. NEW BEST", 106, 284, 38, CREAM, Kit.bold(), 0, 0.8)
	var y := 372.0
	for q: Array in [["TAKES", str(r.takes), r.good[1], "3 or fewer"], ["GOLD RECORDS", "%d of 3" % r.golds, r.good[0], "All three"], ["ON THE BEAT", "%d%%" % r.on, r.good[2], "60% or more"], ["HOME", "BAR %d" % (r.at / Tape.BAR + 1), null, ""]]:
		tx(q[0], 106, y, 40, Color(CREAM, 0.75), Kit.bold())
		tx(q[1], 400, y, 44, CREAM, Kit.bold())
		if q[2] != null:
			slab(590, y - 34, 250, 44, Color(Color("3dff7a"), 0.22) if q[2] else Color(CREAM, 0.08), 22)
			tx(q[3], 715, y - 3, 28, Color("9dffb8") if q[2] else Color(CREAM, 0.6), Kit.plain(), 1)
		y += 64
	list(124, y + 50, 620, 66)
