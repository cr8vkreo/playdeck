extends Control
# Everything flat on the screen. Drawn for a height of 1080 and scaled.
const Signs := preload("res://signs.gd")
const Kit := preload("kit.gd")
const Arsenal := preload("arsenal.gd")
const Menu := preload("menu.gd")
const Roles := preload("roles.gd")
const INK := Color("0b0d11"); const PAPER := Color("f3f1ea"); const SOFT := Color(0.95, 0.94, 0.91, 0.66); const HOT := Color("ffc21a"); const BAD := Color("ff4b33")
const CROSS := [Color("ffffff"), Color("ffd21f"), Color("4dff7c"), Color("ff6ad5")]
const BARS := ["DAMAGE", "FIRE RATE", "ACCURACY", "MOBILITY", "RANGE"]
var ring: Node
var k := 1.0; var w := 1920.0; var clock := 0.0; var slide := 0.0; var words: Array = []; var call_ := {text = "", sub = "", age = 9.0}; var hits: Array = []; var legend := 0.0
var quiet := 0; var table := false; var chart: ImageTexture; var chart_for: Node3D; var hit := 9.0; var hit_big := false; var hit_head := false; var gap := 0.0; var pop := 0.0; var numbers := 9.0; var shown := [0.0, 0.0, 0.0, 0.0, 0.0]
func _ready() -> void: mouse_filter = MOUSE_FILTER_IGNORE
func fresh() -> void: words.clear(); hit = 9.0; pop = 0.0
func tell(text: String, tone: Color, size_ := 30) -> void:
	words.push_front([text, tone, 0.0, size_]); if words.size() > 4: words.pop_back()
func shout(text: String, sub: String) -> void: call_ = {text = text, sub = sub, age = 0.0}
func mark(killed: bool, head: bool) -> void: hit = 0.0; hit_big = killed; hit_head = head
func fired() -> void: pop = 1.0; numbers = 0.0
func tick(dt: float) -> void:
	size = get_viewport_rect().size; position = Vector2.ZERO; clock += dt; hit += dt; numbers += dt; pop = maxf(0.0, pop - dt * 9.0); call_.age += dt; legend = maxf(0.0, legend - dt) if ring.mode == "game" else legend
	for q: Array in words: q[2] += dt
	words = words.filter(func (q: Array) -> bool: return q[2] < 1.6); slide = minf(1.0, slide + dt * 5.0); queue_redraw()
# ---- small tools
func txt(s: String, p: Vector2, sz: int, c: Color, f: Font = null, align := 0) -> void:
	f = Kit.bold() if f == null else f; if align == 1: p.x -= f.get_string_size(s, 0, -1, sz).x / 2.0
	elif align == 2: p.x -= f.get_string_size(s, 0, -1, sz).x
	draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, c)
func out(s: String, p: Vector2, sz: int, c: Color, f: Font = null, align := 0, edge := 6) -> void:
	f = Kit.bold() if f == null else f; if align == 1: p.x -= f.get_string_size(s, 0, -1, sz).x / 2.0
	elif align == 2: p.x -= f.get_string_size(s, 0, -1, sz).x
	draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, edge, Color(INK, c.a * 0.7)); draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, c)
func fade(r: Rect2, a: Color, b: Color) -> void: draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray([a, b, b, a]))
func box(r: Rect2, c: Color, cut := 12.0) -> void: draw_colored_polygon(PackedVector2Array([r.position, Vector2(r.end.x - cut, r.position.y), Vector2(r.end.x, r.position.y + cut), r.end, Vector2(r.position.x + cut, r.end.y), Vector2(r.position.x, r.end.y - cut)]), c)
func _draw() -> void:
	if size.y < 10: return
	k = size.y / 1080.0; w = size.x / k; hits.clear(); draw_set_transform(Vector2.ZERO, 0, Vector2(k, k)); if ring == null: return
	match ring.mode:
		"wait": opening()
		"game":
			if ring.tale.on: story()
			elif ring.nightly(): nights()
			else: field(ring.fight)
		"pause": draw_rect(Rect2(0, 0, w, 1080), Color(INK, 0.45)); page()
		"menu": page()
		"over": draw_rect(Rect2(0, 0, w, 1080), Color(INK, 0.55)); outcome()
	if ring.wipe > 0.0 and ring.mode != "wait": draw_rect(Rect2(0, 0, w, 1080), Color(INK, ring.wipe))

# ---- while you shoot
func field(fight := false) -> void:
	var m: Node3D = ring.man; var c := Vector2(w / 2, 540); if fight: under_fire(c); if not ring.war.me.live or ring.war.over > 0.0: around(c, m); return
	if m.scoped > 0.5: scope(c, m)
	else: cross(c, m)
	if hit < 0.32:
		var t := hit / (0.32 if hit_big else 0.22); if t < 1.0: var a := 1.0 - t * t; var r0 := 11.0 + 7.0 * t * (1.6 if hit_big else 1.0); var r1 := r0 + (15.0 if hit_big else 11.0); var tone := BAD if hit_big else HOT if hit_head else PAPER; for d: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]: draw_line(c + d * r0 * 0.74, c + d * r1 * 0.74, Color(INK, a * 0.55), 6.0); draw_line(c + d * r0 * 0.74, c + d * r1 * 0.74, Color(tone, a), 3.2, true)
	var y := 470.0
	for q: Array in words: var t: float = q[2]; var a := clampf(minf(t * 14.0, (1.6 - t) * 3.0), 0, 1); out(q[0], Vector2(c.x + 96 - 24 * exp(-t * 18.0), y), q[3], Color(q[1], a), Kit.bold(), 0, 6); y -= q[3] * 1.25
	weapon(m); quiet = quiet + 1 if (fight or ring.tale.on) and m.hold_.is_empty() and m.view.clip != "takedown" and m.from_behind() != null else 0
	if quiet > 2: prompt("%s   KNIFE" % (Signs.b("R1") if m.o.pad else "V"), HOT)
	elif ring.tale.on and ring.tale.ask != "": asks(m)
	elif ring.nightly() and not ring.night.ask.is_empty(): offer_(ring.night.ask, m)
	elif ring.near != "": prompt("%s   TAKE THE %s" % [Signs.b("X") if m.o.pad else "E", Arsenal.ALL[ring.near].name])
	elif m.ammo[m.id()] == 0 and not m.loading(): prompt("NOT A ROUND LEFT FOR IT" if m.spare.get(m.id(), 1) <= 0 else "RELOADING" if m.idle_empty > 0.0 else "EMPTY", BAD)
	elif m.view.clip == "" and m.ammo[m.id()] <= int(m.gun().mag * 0.25) and m.gun().mag > 5: prompt("%s   RELOAD" % (Signs.b("X") if m.o.pad else "R"))
	if m.scoped > 0.5 and m.breath < 3.95: var v: float = m.breath / 4.0; draw_rect(Rect2(c.x - 90, 1010, 180, 5), Color(1, 1, 1, 0.2)); draw_rect(Rect2(c.x - 90, 1010, 180 * v, 5), BAD if m.gasp > 0.0 else PAPER)
	var r: Dictionary = ring.run
	if r.state in ["on", "done"]:
		box(Rect2(c.x - 170, 38, 340, 92), Color(INK, 0.72)); txt(ring.clocked(r.time), Vector2(c.x, 98), 60, HOT if r.state == "done" else PAPER, Kit.big(), 1); txt("%d OF %d DOWN" % [r.down, ring.foes] + ("   ·   %d WRONG" % r.wrong if r.wrong > 0 else ""), Vector2(c.x, 122), 20, SOFT, Kit.bold(), 1)
	elif ring.rack.on: out("%.2f" % ring.rack.time, Vector2(c.x, 92), 54, PAPER, Kit.big(), 1)
	if call_.age < 2.8 and call_.text != "": var t: float = call_.age; var a := clampf(minf(t * 8.0, (2.8 - t) * 2.0), 0, 1); out(call_.text, Vector2(c.x, 262), int(74 + 40 * exp(-t * 14.0)), Color(HOT, a), Kit.big(), 1, 9); out(call_.sub, Vector2(c.x, 304), 27, Color(PAPER, a), Kit.bold(), 1, 6)
	if fight: around(c, m); return
	if ring.tale.on or ring.nightly(): return
	if legend > 0.0: keys(clampf(legend, 0, 1))
# ---- the story: what is said, where to go, and black where there is nothing to see
const ON_KEY := {JUMP = ["A", "SPACE"], SKIP = ["A", "SPACE"]}
func asks(m: Node3D) -> void: var q: Array = ON_KEY.get(ring.tale.ask, ["X", "E"]); prompt("%s   %s" % [Signs.b(q[0]) if m.o.pad else q[1], ring.tale.ask], HOT)
func opening() -> void: draw_rect(Rect2(0, 0, w, 1080), Color.BLACK); txt("NIGHT FREIGHT" if ring.bound_ == "tale" else "LAST FERRY", Vector2(w / 2, 530), 64, Color(PAPER, 0.85), Kit.big(), 1); draw_rect(Rect2(w / 2 - 95, 556, 190, 5), HOT); txt("One moment", Vector2(w / 2, 606), 24, SOFT, Kit.plain(), 1)
func story() -> void:
	var s: Node = ring.tale; var m: Node3D = ring.man; var c := Vector2(w / 2, 540); var calm: bool = s.film or s.locked; var bars_: float = 118.0 * smoothstep(0.0, 1.0, s.bars)
	if not calm: under_fire(c); if ring.war.me.live: goal(s, m); field(false)
	if s.notice > 0.02 and not calm: noticed(c, s.notice)
	if s.white > 0.0: draw_rect(Rect2(0, 0, w, 1080), Color(0.86, 0.92, 1.0, minf(0.9, s.white)))
	if s.black > 0.0: draw_rect(Rect2(0, 0, w, 1080), Color(0, 0, 0, s.black))
	if bars_ > 0.5: draw_rect(Rect2(0, 0, w, bars_), Color.BLACK); draw_rect(Rect2(0, 1080 - bars_, w, bars_), Color.BLACK)
	var y := 470.0
	for i in s.lines.size():                 # written one letter after the other
		var t: float = (s.t - 0.7 - i * 1.5) * 34.0; if t <= 0.0: break
		var text: String = s.lines[i]; var n := mini(text.length(), int(t)); txt(text.left(n) + ("_" if n < text.length() or i == s.lines.size() - 1 and fmod(clock, 0.8) < 0.4 else ""), Vector2(150, y), 46 if i == 0 else 30, PAPER if i == 0 else SOFT, Kit.big() if i == 0 else Kit.bold()); y += 58 if i == 0 else 46
	if s.card != "" and s.card_t < 5.0: var a := clampf(minf(s.card_t * 1.6, (5.0 - s.card_t) * 1.2), 0, 1); var wide: float = Kit.big().get_string_size(s.card, 0, -1, 128).x; var gap_: float = 1.0 + 0.02 * s.card_t; txt(s.card, Vector2(c.x - wide * 0.5 * gap_, 470), int(128 * gap_), Color(PAPER, a), Kit.big()); draw_rect(Rect2(c.x - 180 * minf(1.0, s.card_t * 1.4), 500, 360 * minf(1.0, s.card_t * 1.4), 7), Color(HOT, a))
	if s.cap.age < s.cap.long and s.cap.text != "": said(c, s)
	if calm and s.ask != "": var q: Array = ON_KEY.get(s.ask, ["X", "E"]); txt("%s   %s" % [Signs.b(q[0]) if m.o.pad else q[1], s.ask], Vector2(w - 72, 1048), 22, Color(PAPER, 0.6), Kit.bold(), 2)
	if not ring.war.me.live and s.dead_wait > 0.5: var a := clampf((s.dead_wait - 0.5) * 2.0, 0, 1); out("YOU WENT DOWN", Vector2(c.x, 560), 92, Color(BAD, a), Kit.big(), 1, 10); out("Back to %s" % s.BEATS[s.beat].to_lower(), Vector2(c.x, 606), 27, Color(PAPER, a), Kit.bold(), 1, 6)
func said(c: Vector2, s: Node) -> void:
	var a := clampf(minf(s.cap.age * 9.0, (s.cap.long - s.cap.age) * 5.0), 0, 1); var f := Kit.bold(); var tone: Color = {MARLOW = Color("8fc1ff"), TALLY = HOT, GUARD = Color("ff9a5c")}.get(s.cap.who, SOFT); var l0 := f.get_string_size(s.cap.who, 0, -1, 25).x + 22.0; var l1 := f.get_string_size(s.cap.text, 0, -1, 31).x; var x := c.x - (l0 + l1) * 0.5; var y := 1022.0 if s.bars > 0.5 else 948.0
	if s.bars < 0.5: fade(Rect2(x - 90, y - 38, (l0 + l1) * 0.5 + 90, 56), Color(INK, 0.0), Color(INK, 0.62 * a)); fade(Rect2(c.x, y - 38, (l0 + l1) * 0.5 + 90, 56), Color(INK, 0.62 * a), Color(INK, 0.0))
	txt(s.cap.who, Vector2(x, y - 1), 25, Color(tone, a), f); txt(s.cap.text, Vector2(x + l0, y), 31, Color(PAPER, a), f)
func goal(s: Node, m: Node3D) -> void:
	if s.goal != "":
		var t: float = s.goal_t; var a := clampf(t * 5.0, 0, 1); var x := 66.0 - 30.0 * exp(-t * 9.0); fade(Rect2(x, 50, 560, 56), Color(INK, 0.62 * a), Color(INK, 0.0)); draw_rect(Rect2(x, 58, 6, 40), Color(HOT, a)); out(s.goal, Vector2(x + 24, 91), 36, Color(PAPER, a), Kit.big(), 0, 7)
	if s.spot == Vector3.INF or m.ads > 0.5 or not m.hold_.is_empty(): return
	var cam: Camera3D = m.cam; var to: Vector3 = s.spot - cam.global_position; var far := to.length(); var p: Vector2 = cam.unproject_position(s.spot) / k; var back := cam.is_position_behind(s.spot); var c := Vector2(w / 2, 540); if back: p = c + (c - p).normalized() * 4000.0
	var r := Rect2(90, 130, w - 180, 700); var inside := r.has_point(p) and not back; if not inside: var d := p - c; var q := minf((r.size.x * 0.5) / maxf(1.0, absf(d.x)), (r.size.y * 0.5) / maxf(1.0, absf(d.y))); p = r.get_center() + d * q; p = p.clamp(r.position, r.end)
	var a := clampf(s.goal_t * 3.0 - 0.5, 0, 1) * (0.55 if inside and (p - c).length() < 90.0 else 1.0); var b := 10.0 + 1.5 * sin(clock * 4.0)
	for z: Array in [[b + 4.0, Color(INK, 0.6 * a)], [b, Color(HOT, a)], [b * 0.45, Color(INK, 0.85 * a)]]: draw_colored_polygon(PackedVector2Array([p + Vector2(0, -z[0]), p + Vector2(z[0], 0), p + Vector2(0, z[0]), p + Vector2(-z[0], 0)]), z[1])
	out("%d m" % roundi(far), p + Vector2(0, 38), 21, Color(PAPER, a), Kit.bold(), 1, 6)
func noticed(c: Vector2, much: float) -> void:      # somebody is about to look twice
	var a := clampf(much * 3.0, 0, 1); draw_arc(c, 118.0, -PI * 0.78, -PI * 0.22, 40, Color(INK, 0.55 * a), 14.0, true); draw_arc(c, 118.0, -PI / 2 - PI * 0.28 * much, -PI / 2 + PI * 0.28 * much, 40, Color(PAPER.lerp(BAD, smoothstep(0.3, 0.9, much)), a), 8.0, true); out("SEEN?" if much < 0.7 else "SEEN", c + Vector2(0, -136), 24, Color(PAPER.lerp(BAD, much), a), Kit.big(), 1, 6)
func tale_done() -> void:
	var s: Node = ring.tale; var q: Dictionary = s.whole; var e := 1.0 - pow(1.0 - slide, 3); cover(Kit.picture("tile_tale"), Rect2(0, 0, w, 1080), Color(0.5, 0.52, 0.56)); draw_rect(Rect2(0, 0, w, 1080), Color(INK, 0.45)); var x := 150.0 - 60.0 * (1.0 - e); txt("NIGHT FREIGHT", Vector2(x, 300), 128, PAPER, Kit.big()); tape(Rect2(x + 4, 326, 300, 12), 1.0); txt("The first night. Eleven trains to go.", Vector2(x + 330, 342), 28, SOFT, Kit.plain()); var y := 440.0
	for l: Array in [["ON THE CLOCK", ring.clocked(q.time) + ("   BEST" if q.get("new", false) else "")], ["WENT DOWN", "NEVER" if q.falls == 0 else str(q.falls)], ["TAKEN WITHOUT A SOUND", str(ring.man.quiet)], ["THE ALARM", "NOBODY HEARD YOU COMING" if not q.loud else "THEY HEARD YOU"], ["BROUGHT DOWN", str(q.get("downs", 0))], ["SHOTS THAT HIT", "%d%%" % roundi(100.0 * q.get("hits", 0) / maxf(1.0, q.get("shots", 0)))]]: txt(l[0], Vector2(x, y), 26, SOFT); txt(l[1], Vector2(x + 430, y), 30, PAPER, Kit.bold()); y += 52
	for i in ring.menu.rows.size(): var b := Rect2(x + i * 474, 840, 450, 76); hits.append([b, i]); bar_button(b, "", i == ring.menu.at); txt(ring.menu.rows[i].name, Vector2(b.get_center().x, b.get_center().y + 13), 34, INK if i == ring.menu.at else PAPER, Kit.big(), 1)
# ---- the night on the pier
const JADE := Color("33ffbd")
func ticket(r: Rect2, c: Color, holes := true) -> void:      # a stub with bites out of both ends
	var l := PackedVector2Array(); var n := 7; var b := r.size.y * 0.20; l.append(r.position); l.append(Vector2(r.end.x, r.position.y))
	for i in n + 1: var a := -PI / 2 - PI * i / n; l.append(Vector2(r.end.x, r.get_center().y) + Vector2(cos(a), sin(a)) * b)
	l.append(r.end); l.append(Vector2(r.position.x, r.end.y))
	for i in n + 1: var a := PI / 2 - PI * i / n; l.append(Vector2(r.position.x, r.get_center().y) + Vector2(cos(a), sin(a)) * b)
	draw_colored_polygon(l, c); if not holes: return
	for i in int(r.size.y / 9.0): draw_rect(Rect2(r.position.x + 26, r.position.y + 4 + i * 9.0, 2, 4), Color(INK, 0.45)); draw_rect(Rect2(r.end.x - 28, r.position.y + 4 + i * 9.0, 2, 4), Color(INK, 0.45))
func sign_of(id: String, c: Vector2, s: float, tone: Color) -> void:      # the five cards, each with one drawing
	match id:
		"candle": draw_rect(Rect2(c.x - s * 0.13, c.y - s * 0.02, s * 0.26, s * 0.42), tone); draw_colored_polygon(PackedVector2Array([c + Vector2(0, -0.44) * s, c + Vector2(0.13, -0.18) * s, c + Vector2(0.0, -0.07) * s, c + Vector2(-0.13, -0.18) * s]), Color(1.0, 0.62, 0.2))
		"hare": draw_circle(c + Vector2(0, 0.16) * s, s * 0.21, tone); for q: float in [-1.0, 1.0]: draw_colored_polygon(PackedVector2Array([c + Vector2(0.03 * q, 0.02) * s, c + Vector2(0.10 * q, -0.42) * s, c + Vector2(0.20 * q, -0.38) * s, c + Vector2(0.17 * q, 0.06) * s]), tone)
		"oak": draw_rect(Rect2(c.x - s * 0.07, c.y, s * 0.14, s * 0.40), tone.darkened(0.3)); for q: Vector2 in [Vector2(0, -0.20), Vector2(-0.18, -0.06), Vector2(0.18, -0.06)]: draw_circle(c + q * s, s * 0.19, tone)
		"twin": for q: float in [-1.0, 1.0]: draw_circle(c + Vector2(0.15 * q, -0.17) * s, s * 0.12, tone); draw_colored_polygon(PackedVector2Array([c + Vector2(0.15 * q - 0.13, 0.34) * s, c + Vector2(0.15 * q - 0.10, -0.01) * s, c + Vector2(0.15 * q + 0.10, -0.01) * s, c + Vector2(0.15 * q + 0.13, 0.34) * s]), tone)
		"swallow": draw_colored_polygon(PackedVector2Array([c + Vector2(-0.44, -0.24) * s, c + Vector2(-0.08, -0.10) * s, c + Vector2(0.0, -0.22) * s, c + Vector2(0.08, -0.10) * s, c + Vector2(0.44, -0.24) * s, c + Vector2(0.10, 0.10) * s, c + Vector2(0.14, 0.38) * s, c + Vector2(0.0, 0.20) * s, c + Vector2(-0.14, 0.38) * s, c + Vector2(-0.10, 0.10) * s]), tone)
func card_(id: String, r: Rect2, name_ := false) -> void:
	var q: Dictionary = ring.night.CARDS[id] if ring.night else ring.Night.CARDS[id]; draw_rect(r.grow(2), Color(INK, 0.8)); draw_rect(r, Color("efe6cf")); draw_rect(r.grow(-r.size.x * 0.07), Color("1c2430")); draw_rect(r.grow(-r.size.x * 0.10), Color(q.tone, 0.55), false, 1.5); sign_of(id, r.get_center() - Vector2(0, r.size.y * 0.06 if name_ else 0.0), r.size.x * 0.72, q.tone)
	if name_: txt(q.name, Vector2(r.get_center().x, r.end.y - r.size.y * 0.09), int(r.size.x * 0.125), Color("efe6cf"), Kit.big(), 1)
func offer_(a: Dictionary, m: Node3D) -> void:
	var can: bool = a.cost >= 0; var short_: bool = a.cost > ring.night.tickets; var s: String = ("%s   " % (Signs.b("X") if m.o.pad else "E") if can else "") + a.text; var wide := Kit.bold().get_string_size(s, 0, -1, 28).x; var x := w / 2 - (wide + (150.0 if a.cost > 0 else 0.0)) / 2; out(s, Vector2(x, 690), 28, SOFT if not can else PAPER, Kit.bold(), 0, 8)
	if a.cost > 0: var r := Rect2(x + wide + 24, 660, 126, 42); ticket(r, BAD if short_ else HOT); txt(str(a.cost), Vector2(r.get_center().x, 691), 28, INK, Kit.big(), 1)
	if a.has("hold"): var u: float = clampf(ring.night.held / a.hold, 0, 1); draw_rect(Rect2(w / 2 - 130, 712, 260, 8), Color(INK, 0.6)); draw_rect(Rect2(w / 2 - 130, 712, 260 * u, 8), HOT)
func nights() -> void:
	var s: Node3D = ring.night; var m: Node3D = ring.man; var c := Vector2(w / 2, 540); under_fire(c); if ring.war.me.live: field(false)
	if s.white > 0.0: draw_rect(Rect2(0, 0, w, 1080), Color(0.80, 1.0, 0.90, minf(0.85, s.white * 0.8)))
	# the round, on a board with lamps round it
	var tone := JADE if s.tide else Color("ff5a48"); var r := Rect2(60, 52, 150, 150); draw_rect(r, Color(INK, 0.72)); var n := 0
	for side in 4: for i in 7: var p: Vector2 = [Vector2(i, 0), Vector2(7, i), Vector2(7 - i, 7), Vector2(0, 7 - i)][side] / 7.0 * r.size + r.position; var on_ := (n + int(clock * (9.0 if s.phase == "calm" else 2.5))) % 3 != 0; draw_circle(p, 6.0 if on_ else 4.0, Color("ffd27a") if on_ else Color(0.30, 0.22, 0.12)); n += 1
	txt("ROUND" if not s.tide else "TIDE", Vector2(135, 90), 24, Color("ffd27a"), Kit.bold(), 1); var big := 92 if s.round_ < 100 else 66; txt(str(maxi(1, s.round_)), Vector2(135, 178), big, tone, Kit.big(), 1)
	if s.phase == "calm" and s.round_ > 0: txt("NEXT ONE IN %d" % ceili(s.t), Vector2(230, 90), 22, SOFT)
	# tickets and what they bought
	var y := 1006.0; var t := Rect2(60, y - 62, 236, 80); ticket(t, Color("ffd24a") if not s.timers.has("double") else Color("ff9a3a")); txt(str(s.tickets), Vector2(t.get_center().x, y - 6), 54, INK, Kit.big(), 1); txt("TICKETS", Vector2(t.get_center().x, y + 12), 15, Color(INK, 0.8), Kit.bold(), 1)
	for q: Dictionary in s.pops: var u: float = q.age / 1.1; out(("+%d" if q.n > 0 else "%d") % q.n, Vector2(330 + q.x + 40.0 * u, y - 20 - 70.0 * u), 32, Color(HOT if q.n > 0 else BAD, 1.0 - u * u), Kit.big(), 0, 6)
	for i in s.cards.size(): card_(s.cards[i], Rect2(60 + i * 62, y - 152, 52, 76))
	# what is running out
	var x: float = c.x - (s.timers.size() - 1) * 130.0; for k_: String in s.timers: var q: Array = s.PRIZES[k_]; var left: float = s.timers[k_]; var a := 1.0 if left > 6.0 or fmod(left, 0.5) > 0.2 else 0.35; box(Rect2(x - 120, 996, 240, 50), Color(INK, 0.7), 8); draw_rect(Rect2(x - 120, 1041, 240 * left / 30.0, 5), Color(q[2], a)); txt(q[0], Vector2(x, 1030), 24, Color(q[2], a), Kit.bold(), 1); x += 260.0
	if s.ferry.state == "called": var left: float = maxf(0.0, s.HOLD - s.ferry.t); box(Rect2(c.x - 190, 38, 380, 92), Color(INK, 0.72)); txt("%d" % ceili(left), Vector2(c.x, 100), 62, Color("ffd27a"), Kit.big(), 1); txt("SECONDS TO THE FERRY", Vector2(c.x, 122), 19, SOFT, Kit.bold(), 1)
	elif s.ferry.state == "here": box(Rect2(c.x - 230, 38, 460, 70), Color(INK, 0.72)); txt("GET ON THE FERRY", Vector2(c.x, 92), 48, Color("ffd27a") if fmod(clock, 0.7) < 0.45 else PAPER, Kit.big(), 1)
	if s.ferry.state in ["called", "here"]: beacon(m, Vector3(16.4, 1.2, -70.0))
	if s.card_t < 2.6 and s.card_id != "": var u: float = s.card_t; var a := smoothstep(0.0, 0.25, u) * (1.0 - smoothstep(2.1, 2.6, u)); var wide := 190.0 * maxf(0.04, absf(cos(minf(1.0, u / 0.55) * PI))); if a > 0.02: card_(s.card_id, Rect2(w - 330 - wide / 2, 330 + 26.0 * (1.0 - a), wide, 276), wide > 120.0)
	if not ring.war.me.live and s.dead_wait > 0.4: var a := clampf((s.dead_wait - 0.4) * 1.5, 0, 1); out("THE SEA HAS YOU", Vector2(c.x, 540), 104, Color(JADE.lerp(PAPER, 0.3), a), Kit.big(), 1, 12); out("Round %d" % maxi(1, s.round_), Vector2(c.x, 592), 32, Color(PAPER, a), Kit.bold(), 1, 7)
func beacon(m: Node3D, at: Vector3) -> void:
	var cam: Camera3D = m.cam; if cam.is_position_behind(at): return
	var p: Vector2 = cam.unproject_position(at) / k; var b := 11.0 + 2.0 * sin(clock * 4.0); draw_colored_polygon(PackedVector2Array([p + Vector2(0, -b), p + Vector2(b, 0), p + Vector2(0, b), p + Vector2(-b, 0)]), Color("ffd27a")); out("%d m" % roundi(at.distance_to(m.position)), p + Vector2(0, 36), 21, PAPER, Kit.bold(), 1, 6)
func night_page() -> void:
	txt("LAST FERRY", Vector2(68, 208), 150, PAPER, Kit.big()); var x := 76.0; for i in 22: draw_circle(Vector2(x + i * 24, 246), 6.0 if (i + int(clock * 5.0)) % 3 != 0 else 4.0, Color("ffd27a") if (i + int(clock * 5.0)) % 3 != 0 else Color(0.34, 0.25, 0.13))
	draw_multiline_string(Kit.plain(), Vector2(72, 306), "Halcyon Pier, the last night of the season, 1962. The storm took the way back to the beach. The band played on, and then the sea started sending people up.", HORIZONTAL_ALIGNMENT_LEFT, 860, 27, 3, PAPER); var y := 452.0
	for q: Array in [["TICKETS", "Every hit pays. They open doors, buy guns and the fortune teller's cards"], ["WINDOWS", "They tear the boards off. Nail them back on between rounds"], ["POWER", "Out at the pier head. It wakes the cards, the high striker and the lighthouse"], ["HIGH TIDE", "Every fifth round the water comes up, and something heavy with it"], ["THE WAY OUT", "From round %d on, ring for the ferry and hold the pier head" % ring.Night.FERRY_FROM]]: txt(q[0], Vector2(72, y), 24, HOT); txt(q[1], Vector2(262, y), 24, PAPER, Kit.plain()); y += 44
	var s: Dictionary = ring.set_; txt("BEST   ROUND %d   ·   %d DOWN%s" % [s.night_best, s.night_kills, "   ·   MADE THE FERRY" if s.night_sailed else ""] if s.night_best > 0 else "NOBODY HAS TRIED IT YET", Vector2(72, y + 34), 32, Color("ffd27a"), Kit.big())
func night_done() -> void:
	var s: Node3D = ring.night; var q: Dictionary = s.whole; if q.is_empty(): return
	var e := 1.0 - pow(1.0 - slide, 3); cover(Kit.picture("tile_night"), Rect2(0, 0, w, 1080), Color(0.62, 0.64, 0.66)); fade(Rect2(0, 0, w * 0.8, 1080), Color(INK, 0.94), Color(INK, 0.1)); var x := 150.0 - 60.0 * (1.0 - e); txt("THE LAST FERRY" if q.won else "ROUND %d" % q.round, Vector2(x, 280), 150, Color("ffd27a") if q.won else PAPER, Kit.big()); txt("You made it. Nobody else did" if q.won else "The furthest you have ever got" if q.best else "Your best is round %d" % ring.set_.night_best, Vector2(x + 6, 336), 30, HOT if q.best or q.won else SOFT, Kit.plain()); var y := 440.0
	for l: Array in [["SENT BACK TO THE SEA", str(q.kills)], ["TO THE HEAD", str(q.heads)], ["WITH THE KNIFE", str(q.knifed)], ["TICKETS EARNED", str(q.tickets)], ["ON YOUR FEET", ring.clocked(q.time).split(".")[0]], ["SHOTS THAT HIT", "%d%%" % roundi(100.0 * q.hits / maxf(1.0, q.shots))]]: txt(l[0], Vector2(x + 6, y), 26, SOFT); txt(l[1], Vector2(x + 440, y), 32, PAPER, Kit.bold()); y += 54
	for i in ring.menu.rows.size(): var b := Rect2(x + i * 474, 860, 450, 76); hits.append([b, i]); bar_button(b, "", i == ring.menu.at); txt(ring.menu.rows[i].name, Vector2(b.get_center().x, b.get_center().y + 13), 34, INK if i == ring.menu.at else PAPER, Kit.big(), 1)
# ---- a fight
func under_fire(c: Vector2) -> void:
	var war: Node3D = ring.war; var low: float = clampf(1.0 - war.me.hp / 60.0, 0.0, 1.0) if war.me.live else 0.45; var a := clampf(low * 0.62 + war.flash * 0.40 + 0.06 * low * sin(clock * 7.3), 0.0, 0.85); if a < 0.01: return
	var red := Color(0.55, 0.02, 0.01, a); var no := Color(0.55, 0.02, 0.01, 0.0); var d := 250.0; var x0 := 0.0; var x1 := w      # four edges that run out towards the middle
	for q: Array in [[Vector2(x0, 0), Vector2(x1, 0), Vector2(x1 - d * 1.3, d), Vector2(x0 + d * 1.3, d)], [Vector2(x0, 1080), Vector2(x1, 1080), Vector2(x1 - d * 1.3, 1080 - d), Vector2(x0 + d * 1.3, 1080 - d)], [Vector2(x0, 0), Vector2(x0, 1080), Vector2(x0 + d * 1.3, 1080 - d), Vector2(x0 + d * 1.3, d)], [Vector2(x1, 0), Vector2(x1, 1080), Vector2(x1 - d * 1.3, 1080 - d), Vector2(x1 - d * 1.3, d)]]: draw_polygon(PackedVector2Array(q), PackedColorArray([red, red, no, no]))
	if not war.me.live: return
	for q: Dictionary in war.marks:
		var to: Vector3 = q.from - ring.man.position; var ang: float = wrapf(atan2(-to.x, -to.z) - ring.man.yaw, -PI, PI); var up := -PI / 2 - ang; var t: float = q.age / 1.6; draw_arc(c, 190.0, up - 0.30, up + 0.30, 18, Color(INK, 0.5 * (1.0 - t)), 24.0, true); draw_arc(c, 190.0, up - 0.27, up + 0.27, 18, Color(0.95, 0.10, 0.05, 1.0 - t * t), 14.0, true)
func around(c: Vector2, m: Node3D) -> void:
	var war: Node3D = ring.war; chart_(Vector2(172, 172), m); bar(c)
	var y := 60.0
	for q: Dictionary in war.feed:
		var a := clampf(minf(q.age * 10.0, (5.5 - q.age) * 2.0), 0, 1); var f := Kit.bold(); var mid := "  %s%s  " % [Arsenal.called(q.gun), "  HEAD" if q.head else ""]; var l0 := f.get_string_size(q.by, 0, -1, 23).x; var l1 := f.get_string_size(mid, 0, -1, 18).x; var l2 := f.get_string_size(q.who, 0, -1, 23).x; var x := w - 60 - l0 - l1 - l2
		draw_rect(Rect2(x - 14, y - 25, l0 + l1 + l2 + 28, 34), Color(INK, (0.72 if q.mine else 0.42) * a)); if q.mine: draw_rect(Rect2(x - 14, y - 25, 4, 34), Color(HOT, a))
		txt(q.by, Vector2(x, y), 23, Color((q.by_c as Color).lerp(PAPER, 0.35), a)); txt(mid, Vector2(x + l0, y - 1), 18, Color(HOT if q.head else SOFT, a * 0.9)); txt(q.who, Vector2(x + l0 + l1, y), 23, Color((q.who_c as Color).lerp(PAPER, 0.35), a)); y += 40
	y = 432.0
	for q: Dictionary in war.pops:
		var t: float = q.age; var a := clampf(minf(t * 14.0, (2.1 - t) * 2.5), 0, 1); out(q.text, Vector2(c.x + 150, y), int(44 + 26 * exp(-t * 16.0)), Color(HOT, a), Kit.big(), 0, 8); out(q.sub, Vector2(c.x + 150, y + 30), 24, Color(PAPER, a), Kit.bold(), 0, 6); var yy := y + 60
		for s: String in q.words: out(s, Vector2(c.x + 150, yy), 23, Color(HOT, a), Kit.bold(), 0, 6); yy += 28
		y = yy + 36
	if war.count_in > 0.0 and ring.wipe < 0.5: var n := ceili(war.count_in); var t := 1.0 - fmod(war.count_in, 1.0); out(str(n), Vector2(c.x, 560), int(150 + 60 * exp(-t * 9.0)), Color(HOT, 1.0 - t * 0.6), Kit.big(), 1, 12)
	if not war.me.live and war.over <= 0.0:
		var a := clampf(war.dead_t * 4.0, 0, 1); fade(Rect2(0, 700, w * 0.5, 200), Color(INK, 0.0), Color(INK, 0.66 * a)); fade(Rect2(w * 0.5, 700, w * 0.5, 200), Color(INK, 0.66 * a), Color(INK, 0.0)); var who: Object = war.killer
		out("%s GOT YOU" % (who.tag if who else "SOMEBODY"), Vector2(c.x, 772), 64, Color(BAD, a), Kit.big(), 1, 8); out("%s  ·  %d of 100 left" % [Arsenal.ALL[war.killer_gun].name, maxi(1, roundi(who.hp))] if who and who.live else Arsenal.ALL[war.killer_gun].name if war.killer_gun != "" else "", Vector2(c.x, 812), 26, Color(PAPER, a), Kit.bold(), 1); out("A  BACK IN" if war.dead_t > 1.1 else "BACK IN %d" % ceili(war.me.back_in), Vector2(c.x, 860), 26, Color(HOT, a), Kit.bold(), 1)
	if war.over > 0.0: var r: int = war.result(); out(["LOST", "EVEN", "WON"][r + 1], Vector2(c.x, 500), 190, HOT if r >= 0 else BAD, Kit.big(), 1, 16)
	if call_.age < 2.8 and call_.text != "" and (not war.me.live or war.over > 0.0) and war.over <= 0.0: var t: float = call_.age; out(call_.text, Vector2(c.x, 262), 60, Color(HOT, clampf((2.8 - t) * 2.0, 0, 1)), Kit.big(), 1, 9)
	if table: draw_rect(Rect2(0, 0, w, 1080), Color(INK, 0.45)); roll(Vector2(c.x - 640, 210), 1280)
func bar(c: Vector2) -> void:           # the count and the clock
	var war: Node3D = ring.war; var t := "%d:%02d" % [int(war.left / 60.0), int(fmod(war.left, 60.0))]; box(Rect2(c.x - 78, 30, 156, 62), Color(INK, 0.78), 10); txt(t, Vector2(c.x, 76), 42, BAD if war.left < 30.0 and fmod(war.left, 1.0) > 0.5 else PAPER, Kit.big(), 1); var q := []
	if war.teams: q = [[war.score[0], war.BLUE], [war.score[1], war.ORANGE]]
	else: var l: Array = war.order(); var lead: Object = l[0] if l[0] != war.me else l[1]; q = [[war.me.kills, war.BLUE], [lead.kills, war.ORANGE]]
	for i in 2:
		var s := -1.0 if i == 0 else 1.0; var r := Rect2(c.x + (-298 if i == 0 else 86), 38, 212, 46); draw_rect(r, Color(INK, 0.66)); var full: float = r.size.x * clampf(float(q[i][0]) / war.limit, 0, 1); draw_rect(Rect2(r.end.x - full if i == 0 else r.position.x, r.position.y, full, r.size.y), Color(q[i][1], 0.80)); txt(str(q[i][0]), Vector2(c.x + s * 112, 74), 36, PAPER, Kit.big(), 1)
	txt("%s  ·  FIRST TO %d" % ["BLUE AND ORANGE" if war.teams else "YOU ARE %s" % ordinal(war.place_()), war.limit], Vector2(c.x, 116), 18, SOFT, Kit.bold(), 1)
static func ordinal(n: int) -> String: return "%d%s" % [n, "TH" if n % 100 in [11, 12, 13] else {1: "ST", 2: "ND", 3: "RD"}.get(n % 10, "TH")]
const DOT := 4.0
func chart_(at: Vector2, m: Node3D) -> void:      # the town from above, turned the way you look
	var town: Node3D = ring.lane; if chart == null: chart = ImageTexture.create_from_image(drawing(town))
	var r := 128.0; var k_ := 4.6; draw_rect(Rect2(at - Vector2(r + 4, r + 4), Vector2(r * 2 + 8, r * 2 + 8)), Color(INK, 0.80)); var yaw: float = m.yaw; var fwd := Vector2(-sin(yaw), -cos(yaw)); var right := Vector2(cos(yaw), -sin(yaw)); var me := Vector2(m.position.x, m.position.z); if not ring.war.me.live and ring.war.doll: me = Vector2(ring.war.doll.position.x, ring.war.doll.position.z)
	var big := Vector2(chart.get_width(), chart.get_height()); var pts := PackedVector2Array(); var uv := PackedVector2Array()
	for q: Vector2 in [Vector2(-r, -r), Vector2(r, -r), Vector2(r, r), Vector2(-r, r)]: pts.append(at + q); var g := me + (right * q.x - fwd * q.y) / k_; uv.append((g * DOT + big * 0.5) / big)
	draw_polygon(pts, PackedColorArray([Color.WHITE]), uv, chart); var war: Node3D = ring.war
	for b: Object in war.all:
		if b == war.me or not b.live: continue
		var mate: bool = war.friends(war.me, b); var since: float = minf(war.clock - b.last_shot, 0.0 if war.clock < b.tagged else 9.0); if not mate and since > 1.7: continue
		var g := Vector2(b.position.x, b.position.z) - me; var p := Vector2(g.dot(right), -g.dot(fwd)) * k_; if maxf(absf(p.x), absf(p.y)) > r - 6.0: if mate: continue
		p = p.clamp(Vector2(-r + 7, -r + 7), Vector2(r - 7, r - 7)); if mate: arrow(at + p, yaw - b.yaw, 8.5, Color("7db4ff"))
		else: draw_circle(at + p, 8.0, Color(INK, 0.6)); draw_circle(at + p, 6.2, Color(1.0, 0.24, 0.12, clampf((1.7 - since) * 1.6, 0, 1)))
	arrow(at, 0.0, 11.0, HOT); draw_rect(Rect2(at - Vector2(r, r), Vector2(r * 2, r * 2)), Color(1, 1, 1, 0.22), false, 2.0)
func arrow(p: Vector2, turn: float, s: float, c: Color) -> void: draw_colored_polygon(PackedVector2Array([p + Vector2(0, -1.25).rotated(turn) * s, p + Vector2(0.85, 0.95).rotated(turn) * s, p + Vector2(0, 0.45).rotated(turn) * s, p + Vector2(-0.85, 0.95).rotated(turn) * s]), c)
static func drawing(town: Node3D) -> Image:
	var e: Vector2 = town.EDGE; var W := int((e.x * 2 + 4) * DOT); var H := int((e.y * 2 + 4) * DOT); var im := Image.create(W, H, false, Image.FORMAT_RGBA8); im.fill(Color(0, 0, 0, 0)); im.fill_rect(Rect2i(8, 8, W - 16, H - 16), Color(0.20, 0.23, 0.20, 0.92)); im.fill_rect(Rect2i(8, H / 2 - 18, W - 16, 36), Color(0.31, 0.32, 0.34, 0.95))
	for q: Array in town.plan:
		var r: Rect2 = q[0]; var c := [Color(0.80, 0.77, 0.70), Color(0.66, 0.70, 0.72), Color(0.50, 0.50, 0.47)][q[1]] as Color; var yaw: float = q[2] if q.size() > 2 else 0.0; var m := r.get_center(); var far := r.size.length() * 0.5
		for y in range(int((m.y - far) * DOT) - 1, int((m.y + far) * DOT) + 2): for x in range(int((m.x - far) * DOT) - 1, int((m.x + far) * DOT) + 2):
			var p := (Vector2(x, y) / DOT - m).rotated(yaw); if absf(p.x) > r.size.x * 0.5 or absf(p.y) > r.size.y * 0.5: continue
			var i := Vector2i(x + W / 2, y + H / 2); if i.x >= 0 and i.y >= 0 and i.x < W and i.y < H: im.set_pixelv(i, c)
	return im
func roll(at: Vector2, wide: float) -> float:      # everybody, best first
	var war: Node3D = ring.war; var y := at.y; var groups := [[war.order(), PAPER, "EVERYBODY"]] if not war.teams else [[war.order().filter(func (x: Object) -> bool: return x.team == 0), Color("6aa6ff"), "BLUE   %d" % war.score[0]], [war.order().filter(func (x: Object) -> bool: return x.team == 1), Color("ff8a4a"), "ORANGE   %d" % war.score[1]]]
	for g: Array in groups:
		draw_rect(Rect2(at.x, y, wide, 42), Color(INK, 0.92)); draw_rect(Rect2(at.x, y, 6, 42), g[1]); txt(g[2], Vector2(at.x + 26, y + 31), 28, g[1], Kit.big()); for q: Array in [["DOWN", 0.62], ["FELL", 0.76], ["POINTS", 0.97]]: txt(q[0], Vector2(at.x + wide * q[1], y + 28), 19, SOFT, Kit.bold(), 2)
		y += 42
		for x: Object in g[0]:
			var mine: bool = x == war.me; draw_rect(Rect2(at.x, y, wide, 37), Color(HOT, 0.90) if mine else Color(INK, 0.70)); var c := INK if mine else PAPER if x.live else Color(PAPER, 0.5); txt(x.tag, Vector2(at.x + 26, y + 27), 24, c); for q: Array in [[x.kills, 0.62], [x.deaths, 0.76], [x.points, 0.97]]: txt(str(q[0]), Vector2(at.x + wide * q[1], y + 27), 25, c, Kit.bold(), 2)
			y += 39
		y += 14
	return y
func outcome() -> void:
	if ring.tale.on:
		if ring.menu.name() == "over": tale_done()
		else: page()
		return
	if ring.nightly():
		if ring.menu.name() == "over": night_done()
		else: page()
		return
	if not ring.fight: result(); return
	if ring.menu.name() != "over": page(); return
	var war: Node3D = ring.war; var m: Node3D = ring.man; var r: int = war.result(); var e := 1.0 - pow(1.0 - slide, 3); var x := w / 2 - 760; var y0 := 70.0 + 40 * (1.0 - e); box(Rect2(x, y0, 1520, 940), Color(INK, 0.90), 26); txt(["LOST", "EVEN", "WON"][r + 1], Vector2(x + 52, y0 + 128), 124, HOT if r >= 0 else BAD, Kit.big()); txt("%d : %d" % war.score if war.teams else ordinal(war.place_()) + " OF %d" % war.all.size(), Vector2(x + 1468, y0 + 128), 108, PAPER, Kit.big(), 2); draw_rect(Rect2(x + 52, y0 + 152, 1416, 3), Color(1, 1, 1, 0.14)); roll(Vector2(x + 52, y0 + 176), 880)
	var y := y0 + 206.0
	for q: Array in [["SHOTS THAT HIT", "%d%%" % roundi(100.0 * m.hits / maxf(1.0, m.shots))], ["HEADSHOTS", str(war.stats.heads)], ["FARTHEST", "%d m" % roundi(war.stats.far)], ["MOST WITHOUT FALLING", str(war.stats.streak)]]: txt(q[0], Vector2(x + 984, y), 23, SOFT); txt(q[1], Vector2(x + 1468, y), 28, PAPER, Kit.bold(), 2); y += 40
	var most: Array = war.medals.keys(); most.sort_custom(func (a: String, b: String) -> bool: return war.medals[a] > war.medals[b]); for s: String in most.slice(0, 6): txt("%s  x%d" % [s, war.medals[s]] if war.medals[s] > 1 else s, Vector2(x + 984, y + 12), 22, HOT); y += 31
	for i in ring.menu.rows.size(): var b := Rect2(x + 984, y0 + 640 + i * 68, 484, 58); hits.append([b, i]); box(b, HOT if i == ring.menu.at else Color(1, 1, 1, 0.08)); txt(ring.menu.rows[i].name, b.position + Vector2(24, 40), 30, INK if i == ring.menu.at else PAPER, Kit.big())
func prompt(s: String, tone := PAPER) -> void: out(s, Vector2(w / 2, 690), 28, tone, Kit.bold(), 1, 7)
func cross(c: Vector2, m: Node3D) -> void:
	var a: float = 1.0 - smoothstep(0.35, 0.8, m.ads); a *= 1.0 - clampf(m.view.run + m.view.dash, 0, 1); if not m.climb.is_empty() or m.view.clip in ["away", "melee", "inspect"]: a = 0.0
	var goal: float = tan(deg_to_rad(m.spread())) / tan(deg_to_rad(m.cam.fov) * 0.5) * 540.0; if m.id() == "shotgun": goal = maxf(goal, tan(deg_to_rad(2.3)) / tan(deg_to_rad(m.cam.fov) * 0.5) * 540.0)
	gap = lerpf(gap, goal, 0.45); if a <= 0.01: return
	var tone: Color = CROSS[ring.set_.cross]; var g := gap + pop * 5.0
	if m.id() == "shotgun": draw_arc(c, g, 0, TAU, 48, Color(INK, a * 0.45), 5.0, true); draw_arc(c, g, 0, TAU, 48, Color(tone, a * 0.9), 2.4, true)
	else: for d: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]: draw_line(c + d * (g - 1.0), c + d * (g + 15.0), Color(INK, a * 0.5), 5.4); draw_line(c + d * g, c + d * (g + 14.0), Color(tone, a), 2.8)
	draw_circle(c, 2.6, Color(INK, a * 0.5)); draw_circle(c, 1.6, Color(tone, a))
func scope(c: Vector2, m: Node3D) -> void:
	var r := 505.0; var pts := PackedVector2Array(); var n := 72; var far := maxf(w, 1080.0)
	for i in n: var a0 := TAU * i / n; var a1 := TAU * (i + 1) / n; draw_colored_polygon(PackedVector2Array([c + Vector2.from_angle(a0) * r, c + Vector2.from_angle(a1) * r, c + Vector2.from_angle(a1) * far, c + Vector2.from_angle(a0) * far]), Color(0.004, 0.004, 0.006))
	for j in 3: var q0 := r - j * 34.0; var q1 := q0 - 34.0; var c0 := Color(0, 0, 0, [0.95, 0.42, 0.13][j]); var c1 := Color(0, 0, 0, [0.42, 0.13, 0.0][j]); for i in n: var a0 := Vector2.from_angle(TAU * i / n); var a1 := Vector2.from_angle(TAU * (i + 1) / n); draw_polygon(PackedVector2Array([c + a0 * q0, c + a1 * q0, c + a1 * q1, c + a0 * q1]), PackedColorArray([c0, c0, c1, c1]))
	draw_arc(c, r, 0, TAU, 128, Color(0, 0, 0), 5.0, true); var ink := Color(0.01, 0.01, 0.012, 0.95)
	for d: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		draw_line(c + d * 9.0, c + d * r, ink, 1.6); draw_line(c + d * 250.0, c + d * r, ink, 8.0)
		for j in range(1, 6): var p := c + d * j * 42.0; var s := Vector2(d.y, d.x) * (9.0 if j % 2 == 0 else 5.0); draw_line(p - s, p + s, ink, 1.6)
	draw_circle(c, 2.6, Color(1.0, 0.16, 0.08)); draw_circle(c, 5.0, Color(1.0, 0.16, 0.08, 0.25))
func weapon(m: Node3D) -> void:
	var g: Dictionary = m.gun(); var n: int = m.ammo[m.id()]; var full: int = g.mag; var x := w - 74; var low := n <= int(full * 0.25); fade(Rect2(w - 520, 902, 520, 128), Color(INK, 0.0), Color(INK, 0.62)); draw_rect(Rect2(w - 46, 902, 5, 128), HOT)
	txt(str(n), Vector2(x - 74, 990), 86 + int(6 * pop), BAD if low else PAPER, Kit.big(), 2); txt("/ %d" % m.spare.get(m.id(), full), Vector2(x, 988), 34, BAD if m.spare.get(m.id(), 9) <= 0 else SOFT, Kit.bold(), 2); txt(g.name, Vector2(x, 1020), 24, PAPER, Kit.bold(), 2)
	var other: Dictionary = m.what_(m.slots[1 - m.hand]); if m.slots[0] != m.slots[1]: txt(other.name, Vector2(x, 892), 20, Color(PAPER, 0.45), Kit.bold(), 2)
	var step := minf(11.0, 250.0 / full)
	for i in full: draw_rect(Rect2(x - 176 - i * step, 1004, step * 0.55, 16), Color(HOT if not low else BAD, 0.95) if i < n else Color(1, 1, 1, 0.16))
func keys(a: float) -> void:
	var pad: bool = ring.man.o.pad or not ring.Pads.all().is_empty(); var y := 640.0; box(Rect2(48, y - 44, 470, 372), Color(INK, 0.66 * a))
	for q: Array in Menu.KEYS.slice(0, 10): txt(Signs.say(q[0]) if pad else q[1], Vector2(74, y), 21, Color(HOT, a), Kit.bold()); txt(q[2].split("  /  ")[0].split(". ")[0], Vector2(270, y), 21, Color(PAPER, a), Kit.bold()); y += 33

# ---- pages
func logo(p: Vector2) -> void: txt("RECOIL", p, 168, PAPER, Kit.big()); tape(Rect2(p + Vector2(4, 24), Vector2(330, 14)), 1.0); out("HALCYON LANE  ·  BETA", p + Vector2(352, 41), 24, PAPER, Kit.bold(), 0, 8)
func tape(r: Rect2, a: float) -> void:      # the yellow and black stripes that hang around every range
	draw_rect(r, Color(HOT, a)); var s := r.size.y; var x := r.position.x - s
	while x < r.end.x:
		var l := PackedVector2Array(); for q: Vector2 in [Vector2(x, r.end.y), Vector2(x + s, r.position.y), Vector2(x + s * 2, r.position.y), Vector2(x + s, r.end.y)]: l.append(Vector2(clampf(q.x, r.position.x, r.end.x), q.y))
		if l[2].x - l[1].x > 0.5 or l[3].x - l[0].x > 0.5: draw_polyline(PackedVector2Array([l[0], l[1]]), Color(INK, a), 0.1); quad(l, Color(INK, a))
		x += s * 2.4
func quad(l: PackedVector2Array, c: Color) -> void:
	if absf((l[2] - l[0]).cross(l[3] - l[1])) > 1.0 and l[0].x < l[3].x and l[1].x < l[2].x: draw_colored_polygon(l, c)
func cover(pic: Texture2D, r: Rect2, c := Color.WHITE) -> void:      # fills the frame, cut to fit
	if pic == null: draw_rect(r, Color("1a1f27")); return
	var s := pic.get_size(); var z := maxf(r.size.x / s.x, r.size.y / s.y); var part := r.size / z; draw_texture_rect_region(pic, r, Rect2((s - part) * 0.5, part), c)
func tile(r: Rect2, q: Dictionary, sel: bool, pic: String, lead := false) -> void:
	if sel: r.position.y -= 12.0 * minf(1.0, slide * 1.5); draw_rect(r.grow(6), HOT)
	draw_rect(r, Color("14181f")); if pic != "": cover(Kit.picture(pic), r, Color.WHITE if sel else Color(0.62, 0.65, 0.70))
	draw_polygon(PackedVector2Array([Vector2(r.position.x, r.end.y - 190), Vector2(r.end.x, r.end.y - 190), r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray([Color(INK, 0.0), Color(INK, 0.0), Color(INK, 0.94), Color(INK, 0.94)]))
	var big := 74 if lead else 44; var wide := Kit.big().get_string_size(q.name, 0, -1, big).x; if wide > r.size.x - 44: big = int(big * (r.size.x - 44) / wide)
	txt(q.name, Vector2(r.position.x + 24, r.end.y - 52), big, HOT if sel else PAPER, Kit.big()); draw_string(Kit.plain(), Vector2(r.position.x + 26, r.end.y - 20), q.hint, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 40, 22, SOFT)
	if sel and lead: tape(Rect2(r.position, Vector2(r.size.x, 12)), 1.0)
func bar_button(r: Rect2, s: String, sel: bool, danger := false) -> void: draw_rect(r, (BAD if danger else HOT) if sel else Color(INK, 0.84)); if not sel: draw_rect(Rect2(r.position, Vector2(5, r.size.y)), Color(1, 1, 1, 0.20))
func answers(r: Rect2, i: int, q: Dictionary, sel: bool) -> void:      # all there is to choose from, side by side
	var ink := Color(INK, 0.9) if sel else PAPER
	if q.has("opts"):
		var n: int = q.opts.size(); var cw := r.size.x / n
		for j in n: var c := Rect2(r.position + Vector2(j * cw + 3, 0), Vector2(cw - 6, r.size.y)); var on: bool = j == q.on; draw_rect(c, (INK if sel else PAPER) if on else Color(INK, 0.16) if sel else Color(1, 1, 1, 0.08)); txt(q.opts[j], Vector2(c.get_center().x, c.get_center().y + 9), 24 if n < 5 else 22, (HOT if sel else INK) if on else Color(ink, 0.75), Kit.bold(), 1)
	else:
		var b := Rect2(r.position + Vector2(3, r.size.y * 0.5 - 7), Vector2(r.size.x - 110, 14)); var part := clampf(float(q.v - q.from) / float(q.to - q.from), 0.0, 1.0); draw_rect(b, Color(INK, 0.22) if sel else Color(1, 1, 1, 0.14)); draw_rect(Rect2(b.position, Vector2(b.size.x * part, 14)), INK if sel else PAPER); draw_rect(Rect2(b.position + Vector2(b.size.x * part - 4, -8), Vector2(8, 30)), INK if sel else HOT); txt(q.value, Vector2(r.end.x, r.get_center().y + 10), 28, ink, Kit.bold(), 2); r = b.grow_individual(0, 16, 0, 16)
	hits.append([r, i, true])
func page() -> void:
	var m: RefCounted = ring.menu; var ti: Array = m.title(); var n: String = m.name(); if n == "guns": guns(ti); return
	if n == "role": roles(ti); return
	var e := 1.0 - pow(1.0 - slide, 3); var l: Array = m.places(w); var from := Vector2(0, 46.0 * (1.0 - e))
	if n in ["main", "training", "leave"]: fade_down(Rect2(0, 380, w, 700), 0.94); fade_down(Rect2(0, 0, w, 330), 0.60, true)
	elif n == "tale": cover(Kit.picture("tile_tale"), Rect2(0, 0, w, 1080)); fade_down(Rect2(0, 300, w, 780), 0.97); fade_down(Rect2(0, 0, w, 330), 0.55, true)
	elif n == "night": cover(Kit.picture("tile_night"), Rect2(0, 0, w, 1080)); fade(Rect2(0, 0, w * 0.75, 1080), Color(INK, 0.93), Color(INK, 0.0)); fade_down(Rect2(0, 500, w, 580), 0.8)
	elif n == "pause": fade_down(Rect2(0, 700, w, 380), 0.94)
	else: draw_rect(Rect2(0, 0, w, 1080), Color(INK, 0.84))
	if n == "main": logo(Vector2(68, 208))
	elif n == "tale": txt("NIGHT FREIGHT", Vector2(68, 208), 150, PAPER, Kit.big()); tape(Rect2(72, 232, 300, 12), 1.0); draw_multiline_string(Kit.plain(), Vector2(72, 296), "Halcyon Lane was a test that nobody ever called off, and somebody has started the countdown again. The clock it runs on comes in by rail tonight, in car nine. Two of you are on that train.", HORIZONTAL_ALIGNMENT_LEFT, 900, 27, 4, PAPER)
	elif n == "night": night_page()
	elif n != "pause": txt(ti[0], Vector2(68, 150), 92, PAPER, Kit.big()); tape(Rect2(72, 170, 190, 10), 1.0); txt(ti[1], Vector2(284, 184), 24, SOFT, Kit.plain())
	if n == "pause":
		if ring.fight: txt("PAUSED", Vector2(w / 2 - 490, 116), 60, PAPER, Kit.big()); var c: int = maxi(0, int(ring.war.left)); txt("%d:%02d" % [c / 60, c % 60], Vector2(w / 2 + 490, 116), 60, HOT, Kit.big(), 2); roll(Vector2(w / 2 - 490, 140), 980)
		elif ring.nightly(): txt("PAUSED", Vector2(w / 2, 430), 120, PAPER, Kit.big(), 1); txt("Round %d  ·  %d sent back to the sea  ·  %d tickets" % [ring.night.round_, ring.night.kills, ring.night.tickets], Vector2(w / 2, 480), 28, SOFT, Kit.plain(), 1)
		else: txt("PAUSED", Vector2(w / 2, 430), 120, PAPER, Kit.big(), 1); txt(ring.tally(), Vector2(w / 2, 480), 28, SOFT, Kit.plain(), 1)
	if n == "guide": guide()
	for i in l.size():
		var q: Dictionary = m.rows[i]; var sel: bool = i == m.at; var r: Rect2 = l[i]; r.position += from; hits.append([r, i])
		if n == "main" and i < 6 or n == "training": tile(r, q, sel, (["tile_tale", "tile_night", "tile_fight", "tile_set", "foe", "card_" + str(ring.man.slots[0])] if n == "main" else ["foe", "friend", "card_" + str(ring.man.slots[0])])[i], i == 0 and n == "main"); continue
		if n in ["set", "settings", "tale", "night"]:
			if q.has("turns"): draw_rect(r, HOT if sel else Color(1, 1, 1, 0.05)); txt(q.name, Vector2(r.position.x + 22, r.get_center().y + 10), 28, INK if sel else PAPER, Kit.bold()); var part := 0.32 if n == "set" else 0.40 if n == "tale" else 0.46; answers(Rect2(r.position + Vector2(r.size.x * part, 9), Vector2(r.size.x * (1.0 - part) - 16, r.size.y - 18)), i, q, sel); continue
			draw_rect(r, HOT if sel else Color(1, 1, 1, 0.10)); var big_: bool = q.key in ["fight", "go_on", "go_in", "night_in"] and i == 0; txt(q.name, Vector2(r.position.x + 22, r.get_center().y + (16 if big_ else 11)), 46 if big_ else 30, INK if sel else PAPER, Kit.big()); if n == "tale": txt(q.get("hint", ""), Vector2(r.end.x - 24, r.get_center().y + 10), 26, Color(INK, 0.8) if sel else SOFT, Kit.plain(), 2)
			continue
		bar_button(r, q.name, sel, q.key in ["leave_now", "quit"]); txt(q.name, Vector2(r.get_center().x, r.get_center().y + 13), 36 if r.size.x > 230 else 28, INK if sel else PAPER, Kit.big(), 1)
	if n in ["set", "settings"]: txt(m.rows[m.at].get("hint", ""), Vector2(72, 1000 if n == "settings" else 960), 26, SOFT, Kit.plain())
	txt(Signs.say("A  choose      B  ") + ("back" if n != "pause" else "go on"), Vector2(w - 72, 1040), 22, SOFT, Kit.plain(), 2)
func fade_down(r: Rect2, a: float, up := false) -> void: var c0 := Color(INK, a if up else 0.0); var c1 := Color(INK, 0.0 if up else a); draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray([c0, c0, c1, c1]))
func guide() -> void:      # everything worth knowing on one page: buttons on the left, habits on the right
	var pad: bool = ring.pads.by_pad or not ring.Pads.all().is_empty(); var y := 262.0; var half := w * 0.44
	for q: Array in Menu.KEYS:
		var s: String = Signs.say(q[0]) if pad else q[1]; var wide := maxf(66.0, Kit.bold().get_string_size(s, 0, -1, 22).x + 30.0); box(Rect2(72, y - 29, wide, 42), Color(1, 1, 1, 0.14), 9); txt(s, Vector2(72 + wide / 2, y), 22, HOT, Kit.bold(), 1); txt(q[2], Vector2(330, y), 24, PAPER, Kit.plain()); y += 55
	var x := half + 90.0; y = 262.0; for q: Array in Menu.TIPS: txt(q[0], Vector2(x, y), 30, PAPER, Kit.big()); draw_multiline_string(Kit.plain(), Vector2(x, y + 32), q[1], HORIZONTAL_ALIGNMENT_LEFT, w - x - 72, 22, 2, SOFT); y += 92
func guns(ti: Array) -> void:
	var m: RefCounted = ring.menu; draw_rect(Rect2(0, 0, w, 1080), Color(INK, 0.66)); var all := 1500.0; var x0 := (w - all) / 2; txt(ti[0], Vector2(x0 - 3, 130), 74, PAPER, Kit.big()); txt(ti[1], Vector2(x0, 170), 25, SOFT, Kit.plain()); draw_rect(Rect2(x0, 186, 120, 6), HOT); var cw := 484.0; var ch := 336.0
	for i in 5:
		var id: String = Arsenal.ORDER[i]; var g: Dictionary = Arsenal.ALL[id]; var r := Rect2(x0 + (i % 3) * (cw + 24), 222 + (i / 3) * (ch + 24), cw, ch); var sel: bool = i == m.at; hits.append([r, i]); draw_rect(r.grow(5) if sel else r, HOT if sel else Color(1, 1, 1, 0.10)); draw_rect(r.grow(-2) if not sel else r, Color("14171d")); var pic := Kit.picture("card_" + id); if pic: draw_texture_rect(pic, Rect2(r.position + Vector2(2, 2), Vector2(cw - 4, (cw - 4) * 0.5)), false)
		txt(g.name, r.position + Vector2(24, ch - 52), 40, HOT if sel else PAPER, Kit.big()); txt(g.kind, r.position + Vector2(24, ch - 22), 20, SOFT); var s: int = ring.man.slots.find(id); if s >= 0: box(Rect2(r.end - Vector2(168, 66), Vector2(148, 40)), HOT if s == ring.man.hand else Color(1, 1, 1, 0.16), 8); txt("IN HAND" if s == ring.man.hand else "CARRIED", r.end - Vector2(94, 38), 22, INK if s == ring.man.hand else PAPER, Kit.bold(), 1)
	var g: Dictionary = Arsenal.ALL[Arsenal.ORDER[clampi(m.at, 0, 4)]]; var p := Vector2(x0 + 2 * (cw + 24), 222 + ch + 24); draw_rect(Rect2(p, Vector2(cw, ch)), Color("14171d", 0.9)); draw_multiline_string(Kit.plain(), p + Vector2(24, 40), g.text, HORIZONTAL_ALIGNMENT_LEFT, cw - 48, 23, 3, PAPER)
	for i in 5: shown[i] = lerpf(shown[i], g.bars[i] / 100.0, 0.25); var y := p.y + 134 + i * 34; txt(BARS[i], Vector2(p.x + 24, y + 9), 19, SOFT); draw_rect(Rect2(p.x + 160, y - 3, cw - 190, 10), Color(1, 1, 1, 0.12)); draw_rect(Rect2(p.x + 160, y - 3, (cw - 190) * shown[i], 10), HOT)
	txt("%d ROUNDS    ·    %d A MINUTE" % [g.mag, int(g.rate)], Vector2(p.x + 24, p.y + ch - 20), 19, SOFT); txt("A  take it      B  back", Vector2(x0, 1010), 22, SOFT, Kit.plain())
func roles(ti: Array) -> void:      # everybody on one page, the way they stand there
	var m: RefCounted = ring.menu; draw_rect(Rect2(0, 0, w, 1080), Color(INK, 0.74)); var all := minf(w - 144.0, 1776.0); var x0 := (w - all) / 2; txt(ti[0], Vector2(x0 - 3, 122), 84, PAPER, Kit.big()); tape(Rect2(x0 + 2, 140, 190, 10), 1.0); txt(ti[1], Vector2(x0 + 214, 153), 25, SOFT, Kit.plain()); var gap_ := 20.0; var cw := (all - gap_ * 3) / 4.0; var ch := 640.0
	for i in 4:
		var id: String = Roles.ORDER[i]; var q: Dictionary = Roles.ALL[id]; var sel: bool = i == m.at; var r := Rect2(x0 + i * (cw + gap_), 186, cw, ch); hits.append([r, i]); if sel: r.position.y -= 8.0; draw_rect(r.grow(6), HOT)
		draw_rect(r, Color("14181f")); cover(Kit.picture("class_" + id), r, Color.WHITE if sel else Color(0.60, 0.63, 0.68)); draw_polygon(PackedVector2Array([Vector2(r.position.x, r.end.y - 380), Vector2(r.end.x, r.end.y - 380), Vector2(r.end.x, r.end.y - 150), Vector2(r.position.x, r.end.y - 150)]), PackedColorArray([Color(INK, 0.0), Color(INK, 0.0), Color(INK, 0.92), Color(INK, 0.92)])); draw_rect(Rect2(r.position.x, r.end.y - 150, cw, 150), Color(INK, 0.92))
		var p := Vector2(r.position.x + 24, r.end.y); txt(q.name, p + Vector2(0, -192), 60, HOT if sel else PAPER, Kit.big()); txt("%s  +  %s" % [Arsenal.ALL[q.one].name, Arsenal.ALL[q.two].name], p + Vector2(2, -156), 22, PAPER, Kit.bold()); draw_rect(Rect2(p + Vector2(2, -138), Vector2(cw - 50, 2)), Color(1, 1, 1, 0.18)); txt(q.skill, p + Vector2(2, -104), 25, HOT, Kit.bold()); draw_multiline_string(Kit.plain(), p + Vector2(2, -74), q.text, HORIZONTAL_ALIGNMENT_LEFT, cw - 44, 22, 3, SOFT)
		if ring.set_.role == id: box(Rect2(r.end.x - 142, r.position.y + 16, 126, 36), HOT, 8); txt("YOURS", Vector2(r.end.x - 79, r.position.y + 43), 23, INK, Kit.bold(), 1)
	var own: Dictionary = Roles.ALL.own; var b := Rect2(x0, 850, all, 128); var on: bool = m.at == 4; hits.append([b, 4]); if on: draw_rect(b.grow(6), HOT)
	draw_rect(b, Color("14181f")); txt(own.name, b.position + Vector2(24, 62), 52, HOT if on else PAPER, Kit.big()); txt(own.skill, b.position + Vector2(26, 100), 24, HOT, Kit.bold()); txt(own.text, b.position + Vector2(190, 100), 22, SOFT, Kit.plain()); var mine := [ring.set_.own_one, ring.set_.own_two]
	for i in 2: var pic := Kit.picture("card_" + mine[i]); var r := Rect2(b.end.x - 470 + i * 236, b.position.y + 8, 224, 112); if pic: draw_texture_rect(pic, r, false, Color.WHITE if on else Color(0.7, 0.72, 0.76))
	if ring.set_.role == "own": box(Rect2(b.position.x + 330, b.position.y + 26, 126, 36), HOT, 8); txt("YOURS", Vector2(b.position.x + 393, b.position.y + 53), 23, INK, Kit.bold(), 1)
	txt("A  take it      B  back", Vector2(x0, 1030), 22, SOFT, Kit.plain())
func result() -> void:
	if ring.menu.name() != "over": page(); return
	var r: Dictionary = ring.run; var e := 1.0 - pow(1.0 - slide, 3); var x := w / 2 - 560; var y := 190.0 + 40 * (1.0 - e); box(Rect2(x, y, 1120, 700), Color(INK, 0.90), 26); txt("THE COURSE", Vector2(x + 56, y + 78), 30, SOFT); txt(r.rank, Vector2(x + 52, y + 178), 112, HOT, Kit.big()); txt(ring.clocked(r.total), Vector2(x + 1064, y + 178), 112, PAPER, Kit.big(), 2)
	txt("NEW BEST" if r.new else "BEST  " + ring.clocked(ring.set_.best), Vector2(x + 1064, y + 78), 30, HOT if r.new else SOFT, Kit.bold(), 2); draw_rect(Rect2(x + 56, y + 206, 1008, 3), Color(1, 1, 1, 0.14)); var q := [["ON THE CLOCK", ring.clocked(r.raw)], ["LEFT STANDING", "%d    +%d s" % [r.left, r.left * int(ring.MISS)]], ["WRONG ONES HIT", "%d    +%d s" % [r.wrong, r.wrong * int(ring.WRONG)]], ["TO THE HEAD", str(r.heads)], ["SHOTS THAT HIT", "%d OF %d    %d%%" % [r.hits, r.shots, roundi(100.0 * r.hits / maxf(1.0, r.shots))]]]
	for i in q.size(): txt(q[i][0], Vector2(x + 56, y + 262 + i * 48), 28, SOFT); txt(q[i][1], Vector2(x + 560, y + 262 + i * 48), 30, PAPER, Kit.bold(), 2)
	var m: RefCounted = ring.menu
	for i in m.rows.size(): var b := Rect2(x + 640, y + 228 + i * 66, 424, 56); hits.append([b, i]); box(b, HOT if i == m.at else Color(1, 1, 1, 0.08)); txt(m.rows[i].name, b.position + Vector2(24, 39), 30, INK if i == m.at else PAPER, Kit.big())
	var next := ""; for i in range(ring.RANKS.size() - 1, -1, -1): if ring.RANKS[i][0] < r.total: next = "%s is under %d seconds" % [ring.RANKS[i][1], int(ring.RANKS[i][0])]; break
	txt(next if next != "" else "There is nothing above this", Vector2(x + 56, y + 640), 26, SOFT, Kit.plain())
