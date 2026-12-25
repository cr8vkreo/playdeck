extends Control
# Everything drawn flat, for a picture 1080 high: an envelope with your choices written on it, stamps, postmarks, and little tags while you play.
const Kit := preload("res://kit.gd")
const Menu := preload("res://menu.gd")
const PAPER := Color(0.97, 0.91, 0.78)
const SHADE := Color(0.86, 0.77, 0.60)
const INK := Color(0.10, 0.17, 0.22)
const TEAL := Color(0.05, 0.36, 0.36)
const RED := Color(0.76, 0.13, 0.10)
const GOLD := Color(1.0, 0.80, 0.36)
var ring: Node
var k := 1.0
var W := 1920.0
var hits: Array = []
var veil := 0.0
var t_ := 0.0
var page_t := 0.0
var page_was := ""
var warm := {}
var note := {}                       # {text, t}
var said := ""
var said_t := 0.0
var said_a := 0.0
var got_t := 9.0
var tip := ""
var tip_a := 0.0
var tip_was: Array = []
func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
func clear() -> void:
	note = {}
	said = ""
	said_t = 0.0
	said_a = 0.0
	got_t = 9.0
	stage = ""
	stage_t = 0.0
	did = {}
	veil = 0.0
var stage := ""
var stage_t := 0.0
var did := {}
func told(what: String, more: Variant) -> void:
	did[what] = true
	match what:
		"letter":
			got_t = 0.0
			note = {text = "A lost letter  ·  %d of 3" % more, t = 0.0}
		"hooked": note = {text = "It rides to the balcony by itself", t = 0.0}
		"stamped": if more.kind == "parcel": note = {text = "Stamped!", t = 0.0}
# What helps now. Said once he has been at it for a moment.
func help() -> String:
	var p: Node = ring.play
	var h: Node3D = p.hero
	var o: Dictionary = p.room.parcel()
	var y: float = (h.feet if not h.load_.is_empty() and h.load_ == o else o.p).y
	if p.free_play: return ""
	if p.time < 7.0 and not did.has("take"): return "The last parcel of the night goes into the chute under the clock"
	if not did.has("jump") and p.time < 14.0: return "[MOVE] run   [LOOK] look   [JUMP] jump"
	if h.state == "push": return "Hold [HAND] and pull back to bring it with you"
	if h.state == "hook": return "Swing with the stick. [JUMP] jump off"
	if not o.hook.is_empty(): return "Get up to the balcony too: another hook, or the ladder"
	if y > 4.2: return "Into the chute with it. Hold [HAND], let go to throw"
	var near_scale: bool = h.feet.x > 1.2 and h.feet.z < -4.0
	if near_scale and h.feet.y > 3.4: return "Throw the parcel at a hook, then jump for the next one"
	if near_scale or o.p.x > 1.7 and o.p.z < -5.0:
		if p.room.pans[0].hi.y > 3.8: return "The near pan is up. From the end of the belt: throw the parcel onto it, then jump and climb after it"
		return "The heavier pan goes down. Two sacks on the far one lift the near one"
	if h.feet.y > 2.0 and y > 2.0 and h.feet.x < -6.5: return "Pull the lever and take the parcel along the belt"
	if not h.load_.is_empty() and h.load_ == o: return "Hold [HAND], let go to throw. The belt starts on top of the big cabinet" if not did.has("throw") else "Throw it up on the big cabinet and climb after it"
	if y > 2.0 and o.p.x < -6.5: return "Jump at the edge and hold on. The trolley makes a good step"
	if not did.has("take"): return "The parcel waits on the long table. [HAND] pick it up"
	return ""
func tick(dt: float) -> void:
	t_ += dt
	k = size.y / 1080.0
	W = size.x / k
	if not note.is_empty():
		note.t += dt
		if note.t > 2.6: note = {}
	got_t += dt
	var now := help() if ring.mode == "game" and ring.set_.hints else ""
	if now != stage:
		stage = now
		stage_t = 0.0
	stage_t += dt
	var show_: bool = stage != "" and (stage_t > 1.2 or ring.play.time < 2.0) and stage_t < 12.0
	if show_ and said != stage and said_a <= 0.0: said = stage
	said_a = move_toward(said_a, 1.0 if show_ and said == stage else 0.0, dt * 5.0)
	var q: Array = ring.play.hero.reach_for() if ring.mode == "game" and ring.play.hero.state in ["stand", "air"] else []
	tip_a = move_toward(tip_a, 1.0 if not q.is_empty() else 0.0, dt * 9.0)
	if not q.is_empty(): tip_was = q
	if ring.menu.name() != page_was:
		page_was = ring.menu.name()
		page_t = 0.0
	page_t += dt
	for i in ring.menu.rows.size():
		var id := "%s/%d" % [ring.menu.name(), i]
		warm[id] = move_toward(warm.get(id, 0.0), 1.0 if i == ring.menu.at else 0.0, dt * 7.0)
	queue_redraw()
func lit(i: int) -> float: return smoothstep(0.0, 1.0, warm.get("%s/%d" % [ring.menu.name(), i], 0.0))
# ---- letters and paper
func big() -> Font: return Kit.font("lilita-one")
func plain() -> Font: return Kit.font("fredoka-500")
func strong() -> Font: return Kit.font("fredoka-700")
func wide(t: String, s: int, f: Font) -> float: return f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x
func txt(p: Vector2, t: String, s: int, c: Color, f: Font = null, align := 0, shade := 0.0) -> void:
	if f == null: f = plain()
	if align != 0: p.x -= wide(t, s, f) * (0.5 if align == 1 else 1.0)
	if shade > 0.0: draw_string(f, p + Vector2(0, maxf(2.0, s * 0.05)), t, HORIZONTAL_ALIGNMENT_LEFT, -1, s, Color(0, 0, 0, shade * c.a))
	draw_string(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, s, c)
func plate(r: Rect2, c: Color, round_ := 14.0) -> void:
	var b := StyleBoxFlat.new()
	b.bg_color = c
	b.set_corner_radius_all(int(round_))
	b.anti_aliasing = true
	draw_style_box(b, r)
func key_(p: Vector2, w: String, s: int, a := 1.0) -> float:       # one button, drawn; how wide it was
	var n: String = ring.pads.key(w)
	if ring.pads.by_pad and n.length() == 1:
		var c: Color = {A = Color("3f9a4a"), B = Color("c8382c"), X = Color("2f6fc4"), Y = Color("d9a21f")}.get(n, INK)
		var r := s * 0.62
		draw_circle(p + Vector2(r, -s * 0.34), r, Color(0, 0, 0, 0.35 * a))
		draw_circle(p + Vector2(r, -s * 0.38), r, Color(c, a))
		txt(p + Vector2(r, -s * 0.38 + s * 0.31), n, int(s * 0.86), Color(1, 1, 1, a), strong(), 1)
		return r * 2.0
	var l := wide(n, int(s * 0.78), strong()) + s * 0.7
	plate(Rect2(p + Vector2(0, -s * 0.98), Vector2(l, s * 1.24)), Color(0, 0, 0, 0.4 * a), s * 0.26)
	plate(Rect2(p + Vector2(0, -s * 1.04), Vector2(l, s * 1.20)), Color(0.97, 0.95, 0.90, a), s * 0.26)
	txt(p + Vector2(l * 0.5, -s * 0.44 + s * 0.27), n, int(s * 0.78), Color(INK, a), strong(), 1)
	return l
func parts(t: String) -> Array:
	var out: Array = []
	for q: String in t.split("["):
		var i := q.find("]")
		if i < 0: out.append([false, q])
		else:
			out.append([true, q.substr(0, i)])
			out.append([false, q.substr(i + 1)])
	return out.filter(func (q: Array) -> bool: return q[1] != "")
func long(t: String, s: int, f: Font) -> float:
	var x := 0.0
	for q: Array in parts(t):
		if q[0]: x += (s * 1.24 if ring.pads.by_pad and ring.pads.key(q[1]).length() == 1 else wide(ring.pads.key(q[1]), int(s * 0.78), strong()) + s * 0.7) + s * 0.12
		else: x += wide(q[1], s, f)
	return x
func line(p: Vector2, t: String, s: int, c: Color, f: Font, align := 0) -> void:
	if align == 1: p.x -= long(t, s, f) * 0.5
	for q: Array in parts(t):
		if q[0]: p.x += key_(p, q[1], s, c.a) + s * 0.12
		else:
			txt(p, q[1], s, c, f)
			p.x += wide(q[1], s, f)
func postmark(c: Vector2, r: float, a: String, b: String, col: Color) -> void:      # rings, wavy lines, a date
	draw_arc(c, r, 0, TAU, 48, col, 4.0, true)
	draw_arc(c, r * 0.66, 0, TAU, 40, col, 2.5, true)
	txt(c + Vector2(0, r * 0.12), b, int(r * 0.36), col, big(), 1)
	var f := strong()
	var n := a.length()
	for i in n:
		var g := (i - (n - 1) * 0.5) * 0.235
		draw_set_transform_matrix(_base * Transform2D(g, c + Vector2(sin(g), -cos(g)) * r * 0.745))
		draw_string(f, Vector2(-wide(a[i], int(r * 0.22), f) * 0.5, 0), a[i], HORIZONTAL_ALIGNMENT_LEFT, -1, int(r * 0.22), col)
	draw_set_transform_matrix(_base)
	for i in 4:
		var l := PackedVector2Array()
		for j in 25: l.append(c + Vector2(r * 1.06 + j * r * 0.085, (i - 1.5) * r * 0.26 + sin(j * 0.8) * r * 0.055))
		draw_polyline(l, col, 3.5, true)
func stamp(p: Vector2, w: float, h: float) -> void:             # a stamp with his cap on it
	var bite := 13.0
	draw_rect(Rect2(p + Vector2(4, 6), Vector2(w, h)), Color(0, 0, 0, 0.22))
	draw_rect(Rect2(p, Vector2(w, h)), Color(1.0, 0.97, 0.90))
	for i in int(w / bite) + 1: for y: float in [0.0, h]: draw_circle(p + Vector2(i * w / int(w / bite), y), 4.2, PAPER)
	for i in int(h / bite) + 1: for x: float in [0.0, w]: draw_circle(p + Vector2(x, i * h / int(h / bite)), 4.2, PAPER)
	draw_rect(Rect2(p + Vector2(11, 11), Vector2(w - 22, h - 22)), TEAL)
	var c := p + Vector2(w * 0.5, h * 0.47)
	draw_circle(c + Vector2(0, 0), w * 0.33, Color(0.98, 0.76, 0.34))
	var cap := func (x: float, y: float) -> Vector2: return c + Vector2(x, y) * w * 0.25 * Vector2(1.05, 1.0)
	draw_colored_polygon(PackedVector2Array([cap.call(-1.0, 0.35), cap.call(-0.86, -0.62), cap.call(0.86, -0.78), cap.call(1.02, 0.28)]), Color(0.05, 0.44, 0.42))
	draw_colored_polygon(PackedVector2Array([cap.call(-1.05, 0.52), cap.call(-1.02, 0.18), cap.call(1.04, 0.10), cap.call(1.08, 0.44)]), Color(0.93, 0.66, 0.20))
	draw_colored_polygon(PackedVector2Array([cap.call(-1.0, 0.50), cap.call(1.02, 0.42), cap.call(1.30, 0.72), cap.call(0.4, 0.86), cap.call(-0.7, 0.82)]), Color(0.32, 0.12, 0.09))
	draw_colored_polygon(PackedVector2Array([cap.call(-0.30, -0.34), cap.call(0.30, -0.38), cap.call(0.32, 0.02), cap.call(-0.28, 0.06)]), Color(1.0, 0.90, 0.62))
	draw_polyline(PackedVector2Array([cap.call(-0.30, -0.34), cap.call(0.02, -0.10), cap.call(0.30, -0.38)]), RED, 3.0, true)
	txt(p + Vector2(w * 0.5, h - 20), "NIGHT 12", 21, Color(1.0, 0.95, 0.82), strong(), 1)
var _base := Transform2D()
func envelope(r: Rect2, tilt: float) -> void:                   # the paper all pages stand on, with its striped edge
	_base = Transform2D(tilt, r.get_center()) * Transform2D(0.0, -r.get_center())
	_base = Transform2D(0.0, Vector2.ZERO).scaled(Vector2(k, k)) * _base
	draw_set_transform_matrix(_base)
	for i in 5: draw_rect(r.grow(2.0 + i * 4.0).abs(), Color(0, 0, 0, 0.055))
	draw_rect(Rect2(r.position + Vector2(8, 14), r.size), Color(0, 0, 0, 0.30))
	draw_rect(r, PAPER)
	draw_colored_polygon(PackedVector2Array([r.position + Vector2(0, r.size.y), r.position + r.size, r.get_center() + Vector2(0, r.size.y * 0.16)]), Color(SHADE, 0.20))
	var e := 22.0
	var n := int(r.size.x / 44.0)
	var w := r.size.x / n
	for i in n:
		var c := RED if i % 2 == 0 else TEAL
		for y: float in [r.position.y, r.end.y - e]: draw_colored_polygon(PackedVector2Array([Vector2(r.position.x + i * w + 12, y), Vector2(minf(r.end.x, r.position.x + i * w + w * 0.62 + 12), y), Vector2(r.position.x + i * w + w * 0.62, y + e), Vector2(r.position.x + i * w, y + e)]), c)
	n = int((r.size.y - e * 2.0) / 44.0)
	var h := (r.size.y - e * 2.0) / n
	for i in n:
		var c := TEAL if i % 2 == 0 else RED
		for x: float in [r.position.x, r.end.x - e]: draw_colored_polygon(PackedVector2Array([Vector2(x, r.position.y + e + i * h + 12), Vector2(x + e, r.position.y + e + i * h), Vector2(x + e, r.position.y + e + i * h + h * 0.62), Vector2(x, r.position.y + e + i * h + h * 0.62 + 12)]), c)
func flat() -> void:
	_base = Transform2D(0.0, Vector2.ZERO).scaled(Vector2(k, k))
	draw_set_transform_matrix(_base)
# ---- all of it
func _draw() -> void:
	hits = []
	flat()
	if ring.mode in ["game", "done"]: playing()
	if ring.mode != "game": page()
	flat()
	var dark := maxf(ring.curtain, veil if ring.mode == "menu" else 0.0)
	if veil > 0.0 and ring.mode == "menu" and ring.curtain <= 0.0: pass
	if ring.curtain > 0.0: draw_rect(Rect2(0, 0, W, 1080), Color(0.04, 0.05, 0.08, dark))
func page() -> void:
	var m: RefCounted = ring.menu
	var name_: String = m.name()
	if ring.mode == "pause": draw_rect(Rect2(0, 0, W, 1080), Color(0.02, 0.04, 0.06, 0.45))
	elif ring.mode == "menu" and veil > 0.0: draw_rect(Rect2(0, 0, W, 1080), Color(0.04, 0.05, 0.08, veil))
	var come := 1.0 - pow(1.0 - clampf(page_t / 0.28, 0.0, 1.0), 3.0)
	var rows: Array = m.rows
	var left := 110.0 + maxf(0.0, (W - 1728.0) * 0.12)
	var s := Vector2(700, 0)
	match name_:
		"main": s.y = 330.0 + rows.size() * 84.0
		"options": s = Vector2(860, 200.0 + rows.size() * 74.0)
		"keys": s = Vector2(1180, 850)
		"leave": s = Vector2(700, 340)
		"done": s.y = 560.0 + rows.size() * 0.0 + 190.0
		_: s.y = 210.0 + rows.size() * 84.0
	var r := Rect2(Vector2(left, (1080.0 - s.y) * 0.5), s)
	if name_ in ["leave", "keys"]: r.position.x = (W - s.x) * 0.5 if name_ == "leave" else r.position.x
	r.position.x -= (1.0 - come) * 90.0
	envelope(r, -0.022 if name_ != "keys" and name_ != "options" else -0.008)
	var x := r.position.x + 74.0
	var y := r.position.y
	if name_ == "main":
		stamp(Vector2(r.end.x - 172, y + 48), 122, 146)
		postmark(Vector2(r.end.x - 232, y + 112), 62, "CENTRAL SORTING", "12:00", Color(INK, 0.50))
		txt(Vector2(x, y + 126), "Night", 104, TEAL, big())
		txt(Vector2(x, y + 220), "Post", 104, RED, big())
		draw_line(Vector2(x, y + 250), Vector2(r.end.x - 74, y + 250), Color(INK, 0.35), 3.0)
		y += 318.0
	else:
		txt(Vector2(x, y + 118), m.heading(), 66, TEAL, big())
		y += 196.0
	if name_ == "keys":
		controls(r, y)
		return
	if name_ == "done":
		var q: Dictionary = ring.result
		postmark(Vector2(r.end.x - 238, r.position.y + 118), 66, "DELIVERED", Menu.clock(q.time), Color(RED, 0.75))
		for l: Array in [["Your night", Menu.clock(q.time)], ["Your quickest", Menu.clock(ring.best) + ("  ·  new" if q.new else "")], ["Lost letters", "%d of 3" % q.letters], ["Stamps on it", ["None", "One"][q.stamps] if q.stamps < 2 else str(q.stamps)]]:
			txt(Vector2(x, y), l[0], 36, Color(INK, 0.72), plain())
			txt(Vector2(r.end.x - 74, y), l[1], 38, INK, strong(), 2)
			draw_line(Vector2(x, y + 16), Vector2(r.end.x - 74, y + 16), Color(INK, 0.18), 2.0)
			y += 58.0
		y += 48.0
	if name_ == "leave":
		var each := (r.size.x - 148.0) / rows.size()
		for i in rows.size():
			var b := Rect2(x + i * each, y - 40, each - 20, 84)
			var a := lit(i)
			plate(b, Color(RED.lerp(INK, 0.1), a) if a > 0.0 else Color(0, 0, 0, 0))
			if a < 1.0: draw_rect(b.grow(-3), Color(INK, 0.35 * (1.0 - a)), false, 3.0)
			txt(b.get_center() + Vector2(0, 15), rows[i].name, 42, INK.lerp(Color(1, 0.96, 0.88), a), strong(), 1)
			hits.append([_to(b), i, 0.0])
		return
	var step_ := 74.0 if name_ == "options" else 62.0 if name_ == "done" else 84.0
	for i in rows.size():
		var w: Dictionary = rows[i]
		var a := lit(i)
		var b := Rect2(r.position.x + 48, y - step_ * 0.62, r.size.x - 96, step_ * 0.88)
		if b.size.x * a > 24.0:
			draw_colored_polygon(PackedVector2Array([b.position, Vector2(b.position.x + b.size.x * a, b.position.y + 3), Vector2(b.position.x + b.size.x * a - 14, b.end.y - 2), Vector2(b.position.x + 6, b.end.y)]), Color(RED, 0.95))
		var c := INK.lerp(Color(1.0, 0.96, 0.88), a)
		var sz := 48 if step_ > 80.0 else 40
		txt(Vector2(x + a * 14.0, y), w.name, sz, c, strong())
		if w.has("value"):
			var vx := r.end.x - 90.0
			if w.has("of"):
				for j in 10:
					var on: bool = j < w.of
					var q := Vector2(vx - (9 - j) * 25.0 - 8.0, y - 14)
					draw_circle(q, 9.0 if on else 5.0, Color(c, 1.0 if on else 0.45))
				hits.append([_to(b), i, _to(Rect2(vx - 130, y, 1, 1)).position.x])
			else:
				txt(Vector2(vx, y), w.value, 36, c, plain(), 2)
				hits.append([_to(b), i, -1.0])
			if a > 0.5:
				var lx := vx - (260.0 if w.has("of") else wide(w.value, 36, plain()) + 26.0)
				draw_colored_polygon(PackedVector2Array([Vector2(lx, y - 26), Vector2(lx, y - 2), Vector2(lx - 14, y - 14)]), c)
				draw_colored_polygon(PackedVector2Array([Vector2(vx + 14, y - 26), Vector2(vx + 14, y - 2), Vector2(vx + 28, y - 14)]), c)
		else: hits.append([_to(b), i, 0.0])
		y += step_
	flat()
	if name_ in ["main", "options", "pause"]:
		var foot := "[JUMP] choose   [ROLL] back" if ring.pads.by_pad else "Enter choose    Esc back"
		var fw := long(foot, 28, plain())
		plate(Rect2(W - fw - 90, 1002, fw + 50, 50), Color(0.03, 0.09, 0.11, 0.62), 25)
		line(Vector2(W - fw - 65, 1036), foot, 28, Color(1, 0.95, 0.85), plain())
	if name_ == "main" and ring.best > 0.0: txt(Vector2(W - 60, 80), "Quickest night  %s     Lost letters  %d of 3" % [Menu.clock(ring.best), ring.most], 30, Color(1, 0.95, 0.85, 0.9), plain(), 2, 0.6)
func _to(b: Rect2) -> Rect2:                                    # where a tilted row lies on the screen, near enough to point at
	var c := _base.scaled(Vector2(1.0 / k, 1.0 / k)) * b.get_center()
	return Rect2(c - b.size * 0.5, b.size)
const SHEET := [["Run", "Left stick", "W A S D"], ["Look round", "Right stick", "Mouse"], ["Jump, higher the longer you hold", "A", "Space"], ["Jump again as you land: higher", "A", "Space"], ["Off a wall, or up over an edge", "A", "Space"], ["Pick up, pull, push, ring", "X", "E or left mouse"], ["Throw: hold, then let go", "X", "E or left mouse"], ["Roll. In the air: come down hard", "B", "Shift or right mouse"], ["Put down what you carry", "B", "Shift or right mouse"], ["Look where he looks", "LT", "Q"], ["Pause", "Start", "Esc"]]
func controls(r: Rect2, y: float) -> void:
	var x := r.position.x + 74.0
	var a := r.position.x + 590.0
	var b := r.position.x + 772.0
	txt(Vector2(a, y - 62), "Controller", 30, Color(INK, 0.6), plain())
	txt(Vector2(b, y - 62), "Keyboard", 30, Color(INK, 0.6), plain())
	for q: Array in SHEET:
		txt(Vector2(x, y), q[0], 34, INK, plain())
		txt(Vector2(a, y), q[1], 34, RED, strong())
		txt(Vector2(b, y), q[2], 32, TEAL, strong())
		draw_line(Vector2(x, y + 14), Vector2(r.end.x - 74, y + 14), Color(INK, 0.14), 2.0)
		y += 50.0
	y += 24.0
	var w := Rect2(x - 20, y - 36, 170, 58)
	plate(w, RED)
	txt(w.get_center() + Vector2(0, 13), "Back", 36, Color(1, 0.96, 0.88), strong(), 1)
	hits.append([_to(w), 0, 0.0])
const VERB := {take = "Pick up", lever = "Pull the lever", bell = "Ring", ladder = "Climb", trolley = "Hold on", hook = "Grab the hook", throw = "Hold, then let go to throw"}
func playing() -> void:
	var p: Node = ring.play
	if said_a > 0.0:
		var s := 34
		var w := long(said, s, plain()) + 76.0
		if w > W - 80.0:
			s = 28
			w = long(said, s, plain()) + 60.0
		var y := 62.0 + (1.0 - said_a) * -50.0
		var b := Rect2((W - w) * 0.5, y, w, 70)
		plate(Rect2(b.position + Vector2(0, 5), b.size), Color(0, 0, 0, 0.35 * said_a), 10)
		plate(b, Color(PAPER, said_a), 10)
		draw_rect(Rect2(b.position + Vector2(12, 0), Vector2(8, b.size.y)), Color(RED, said_a))
		draw_rect(Rect2(b.position + Vector2(26, 0), Vector2(4, b.size.y)), Color(TEAL, said_a))
		line(Vector2(b.position.x + 50, y + 47), said, s, Color(INK, said_a), plain())
	if tip_a > 0.0 and not tip_was.is_empty() and ring.mode == "game":
		var word: String = VERB[tip_was[0]]
		if tip_was[0] == "take": word = "Pick up the " + tip_was[1].kind
		var t := "[HAND]  " + word + ("     [ROLL]  Put down" if tip_was[0] == "throw" else "")
		var c := Vector2(W * 0.5, 980.0)
		var w := long(t, 34, strong()) + 60.0
		plate(Rect2(c.x - w * 0.5, 936, w, 64), Color(0.03, 0.09, 0.11, 0.62 * tip_a), 32)
		line(Vector2(c.x, 980), t, 34, Color(1.0, 0.96, 0.88, tip_a), strong(), 1)
	if not note.is_empty():
		var a := clampf(minf(note.t * 6.0, (2.6 - note.t) * 3.0), 0.0, 1.0)
		txt(Vector2(W * 0.5, 240.0 - (1.0 - a) * 20.0), note.text, 54, Color(GOLD, a), big(), 1, 0.7)
	if got_t < 4.0:
		var a := clampf(4.0 - got_t, 0.0, 1.0)
		for i in 3:
			var on: bool = p.room.letters[i].got
			var b := Rect2(W - 330 + i * 92, 60, 76, 50)
			draw_rect(Rect2(b.position + Vector2(3, 5), b.size), Color(0, 0, 0, 0.3 * a))
			draw_rect(b, Color(PAPER if on else Color(0.2, 0.25, 0.28), a * (1.0 if on else 0.6)))
			if on: draw_polyline(PackedVector2Array([b.position, b.get_center() + Vector2(0, 6), Vector2(b.end.x, b.position.y)]), Color(RED, a), 3.0, true)
	# where the parcel is, when it is far off or out of the picture
	var o: Dictionary = p.room.parcel()
	if o.gone < 0.0 and not o.held and ring.mode == "game" and (o.p as Vector3).distance_to(p.hero.feet) > 5.5:
		var c: Camera3D = p.cam
		var at: Vector3 = o.p + Vector3(0, 0.75, 0)
		var s := c.unproject_position(at) / k
		if c.is_position_behind(at): s = Vector2(W - s.x, 1060)
		s = s.clamp(Vector2(60, 150), Vector2(W - 60, 1000))
		draw_circle(s, 25, Color(0.03, 0.09, 0.11, 0.55))
		draw_rect(Rect2(s - Vector2(13, 11), Vector2(26, 22)), Color(0.88, 0.60, 0.34))
		draw_rect(Rect2(s - Vector2(2.5, 11), Vector2(5, 22)), RED)
		draw_rect(Rect2(s - Vector2(13, 2), Vector2(26, 4)), RED)
