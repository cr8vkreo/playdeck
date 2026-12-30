extends Control
# The training room: what was pressed, what it did, and combos to follow. ui/hud.gd makes it and feeds it. It only reads.
#   training.trial(index)     shows the combo with this place in the fighter's list, to follow step by step. -1 = none.
#   training.finished         signal(index): every step has landed
#   Whether the boxes are shown is a setting: Settings.of("boxes"). Drawing them in the world is the fight's own job.
# The numbers are about player 1 attacking player 2. Pressed buttons are read from sim.p[0].old, the same bits as Sim.LEFT, L, M ...
signal finished(index: int)
const Kit := preload("kit.gd"); const Settings := preload("settings.gd"); const Signs := preload("../signs.gd")
const FREE := ["idle", "walk", "back", "crouch", "jump"]
const LETTERS := ["L", "M", "H", "S", "T", "D"]          # bit 4 and up, in this order
var sim: RefCounted; var hud: Control
var keys := false                     # the last press came from the keyboard: then key names are shown
var hands: Array = []                 # [direction, buttons, ticks], the newest first
var move := {}                        # last attack: name, startup, active, recovery
var edge: Variant = null              # ticks of advantage, null = not known
var wait := {}                        # the exchange that is being measured
var last := {hits = 0, damage = 0, scale = 100, strain = 0, stun = 0}
var best := 0
var steps: Array = []; var at := 0; var index := -1; var state := ""; var state_at := 0; var clock := 0
var base := Transform2D.IDENTITY; var W := 1280.0; var H := 800.0

func _ready() -> void: set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE
func set_up(fight: RefCounted, hud_: Control) -> void: sim = fight; hud = hud_
func _input(e: InputEvent) -> void:
	if e is InputEventKey: keys = true
	elif e is InputEventJoypadButton or e is InputEventJoypadMotion and absf(e.axis_value) > 0.5: keys = false
func trial(n: int) -> void:
	index = n; at = 0; state = ""; steps = []
	if n >= 0 and n < sim.p[0].d.combos.size(): steps = sim.p[0].d.combos[n].steps
	queue_redraw()

func tick(events: Array) -> void:
	clock += 1
	var now: int = sim.p[0].old; var x := (1 if now & 2 else 0) - (1 if now & 1 else 0); var y := (1 if now & 4 else 0) - (1 if now & 8 else 0); var dir := 5 + x + y * 3; var b := now >> 4
	if hands.is_empty() or hands[0][0] != dir or hands[0][1] != b: hands.push_front([dir, b, 1])
	else: hands[0][2] = mini(99, hands[0][2] + 1)
	if hands.size() > 14: hands.resize(14)
	var a: RefCounted = sim.p[0]; var v: RefCounted = sim.p[1]
	for e: Dictionary in events:
		match e.kind:
			"move":
				if e.who == 0: var m: Dictionary = a.moves[e.move]; move = {name = m.name, startup = int(m.startup), active = int(m.active), recovery = int(m.recovery)}; edge = null; wait = {}; step(e.move, false)
			"hit": if e.by == 0: last.hits = e.combo; last.damage = e.total; best = maxi(best, e.total); step(e.move, true); wait = {on = true, mine = -1, theirs = -1}
			"block": if e.by == 0: wait = {on = true, mine = -1, theirs = -1}
			"jump": if e.who == 0: step("super_jump" if e.get("super", false) else "jump", true)
			"dash": if e.who == 0: step("air_dash" if e.get("air", false) else "dash", true)
			"combo_end": if e.by == 0 and index >= 0 and at > 0 and at < steps.size(): state = "missed"; state_at = clock; at = 0
	if v.combo > 0 or v.stun > 0: last.scale = v.scale; last.strain = v.strain; last.stun = v.stun
	else: last.stun = 0; last.strain = 0
	# Who can act first: the tick each of the two is free again, after the last touch.
	if wait.get("on", false):
		if wait.mine < 0 and a.state in FREE and not a.air: wait.mine = clock
		if wait.theirs < 0 and v.state in FREE and not v.air: wait.theirs = clock
		if v.state in ["down", "airhit"]: wait = {}; edge = null
		elif wait.mine >= 0 and wait.theirs >= 0: edge = wait.theirs - wait.mine; wait = {}
	queue_redraw()
# A step lights up when it lands. A move that never hits by itself counts when it begins.
func step(id: String, landed: bool) -> void:
	if at >= steps.size(): return
	var want: String = steps[at][0]
	if id.trim_suffix("_hit") != want: return
	if not landed and a_hits(want): return
	at += 1; state = ""
	if at == steps.size(): state = "done"; state_at = clock; finished.emit(index); if hud.ears: hud.ears.page("done")
func a_hits(id: String) -> bool: var m: Dictionary = sim.p[0].moves.get(id, {}); return not m.is_empty() and (not m.hits.is_empty() or not m.projectiles.is_empty())

# ---- the picture
func _process(_dt: float) -> void: if state == "done" and clock - state_at > 110: at = 0; state = ""
func _draw() -> void:
	if sim == null: return
	var g := Kit.page(self); W = g[1]; H = g[2]; base = Transform2D(0.0, Vector2(g[0], g[0]), 0.0, Vector2.ZERO); draw_set_transform_matrix(base)
	pressed(); numbers()
	if index >= 0 and not steps.is_empty(): follow()
func pressed() -> void:
	var y := H - 142.0
	for i in hands.size():
		if y < 344: break
		var q: Array = hands[i]; var a := 1.0 - i * 0.05; draw_rect(Rect2(16, y - 13, 148, 26), Color(Kit.INK, 0.62 * a))
		Kit.write(self, str(q[2]) if q[2] < 99 else "99+", 50, y, 18, Color(Kit.GREY, a), Kit.bold(), 1); Kit.arrow(self, Vector2(68, y), q[0], 10, Color(Kit.PAPER, a)); var x := 86.0
		for b in 6: if q[1] & (1 << b): Kit.write(self, LETTERS[b], x, y, 21, Color(HUES[b], a), Kit.bold()); x += 17
		y -= 28.0
const HUES := [Color("8fd3ff"), Color("ffe08a"), Color("ff9c86"), Color("b9f09a"), Color("e2c3ff"), Color("f7eedb")]
func numbers() -> void:
	var rows := [["Damage", str(last.damage), "best %d" % best], ["Hits", str(last.hits), "each does %d%%" % last.scale], ["Stun left", str(last.stun), "ticks"]]
	if not move.is_empty(): rows.append(["Start-up", str(move.startup), "active %d, recovery %d" % [move.active, move.recovery]])
	var r := Rect2(W - 316, 330, 296, 62.0 + rows.size() * 34 + 66); draw_rect(r, Color(Kit.INK, 0.72)); draw_rect(Rect2(r.position, Vector2(5, r.size.y)), Kit.SIDE[0])
	var x := r.position.x + 20; var y := r.position.y + 25; var name_: String = move.get("name", "No attack yet"); Kit.write(self, name_, x, y, Kit.fit(name_, 25, Kit.big(), 256), Kit.PAPER, Kit.big()); y += 36
	for q: Array in rows:
		Kit.write(self, q[0], x, y, 20, Kit.GREY, Kit.bold()); Kit.write(self, q[1], x + 148, y, 24, Kit.PAPER, Kit.bold(), 1); Kit.write(self, q[2], x + 158, y, Kit.fit(q[2], 18, Kit.plain(), 116, 12), Kit.GREY, Kit.plain()); y += 34
	var word := "Not measured" if edge == null else "You move %d first" % edge if edge > 0 else "They move %d first" % -edge if edge < 0 else "Both move at once"
	Kit.write(self, word, x, y, 21, Kit.GREY if edge == null else Color("b9f09a") if edge > 0 else Color("ffb39f") if edge < 0 else Kit.PAPER, Kit.bold()); y += 32
	Kit.write(self, "Strain", x, y, 20, Kit.GREY, Kit.bold()); var b := Rect2(x + 76, y - 8, 186, 16); draw_rect(b, Color("4a403b")); draw_rect(Rect2(b.position, Vector2(b.size.x * minf(1.0, last.strain / 100.0), 16)), Kit.hot() if last.strain >= 80 else Kit.PAPER)
	Kit.write(self, str(last.strain), b.get_center().x, y, 17, Kit.PAPER, Kit.bold(), 0, 6)
# The buttons of an action in the hands of player 1. [direction 1-9 or 0, [names], in the air]
static func press_of(moves: Dictionary, id: String, with_keys: bool) -> Array:
	if id in ["jump", "super_jump"]: return [8, [], id == "super_jump"]
	if id in ["dash", "air_dash"]: return [0, [button("D", with_keys)], id == "air_dash"]
	var m: Dictionary = moves.get(id, {}); if m.is_empty(): return [0, [id.to_upper()], false]
	var names_ := []
	for p: String in m.input.press: names_.append(button(p, with_keys))
	var d: int = Kit.WAY.get(m.input.dir, 5); return [0 if d == 5 else d, names_, m.state == ["air"]]
static func button(action: String, with_keys: bool, player := 0) -> String:
	if with_keys: return Settings.key_name(Settings.of("keys%d" % (player + 1))[action])
	return Signs.b(Settings.of("pad")[action])
static func hue(action_name: String, with_keys: bool) -> Color:
	if not with_keys: for k: String in ["A", "B", "X", "Y"]: if Signs.b(k) == action_name: return Signs.hue(k)
	return Kit.PAPER
# Draws them and returns the width. dry: only measure.
static func coins(c: CanvasItem, q: Array, x: float, y: float, h: float, with_keys: bool, dim := false, dry := false) -> float:
	var x0 := x
	if q[0] > 0:
		if not dry: Kit.arrow(c, Vector2(x + h * 0.45, y - (h * 0.22 if q[2] and q[1].is_empty() else 0.0)), q[0], h * 0.42, Color(Kit.PAPER, 0.5 if dim else 1.0)); if q[2] and q[1].is_empty(): Kit.arrow(c, Vector2(x + h * 0.45, y + h * 0.25), q[0], h * 0.42, Color(Kit.PAPER, 0.5 if dim else 1.0))
		x += h * 0.98
	for n: String in q[1]:
		if dry: x += maxf(h, Kit.wide(n, int(h * 0.62), Kit.bold()) + h * 0.5) + 3
		else: x += Kit.coin(c, x, y, h, n, hue(n, with_keys), dim) + 3
	return x - x0
func follow() -> void:
	var c: Dictionary = sim.p[0].d.combos[index]; var moves: Dictionary = sim.p[0].moves; var h := 30.0; var room := W - 2 * 440.0; var lines := [[]]; var x := 0.0
	for i in steps.size():
		var q := press_of(moves, steps[i][0], keys); var w := coins(self, q, 0, 0, h, keys, false, true) + 16
		if x + w > room and x > 0: lines.append([]); x = 0
		lines[-1].append([q, x, w, i]); x += w
	# Never more than two rows: the row that is being played, and the next.
	var row := 0
	for k in lines.size(): for q: Array in lines[k]: if q[3] == mini(at, steps.size() - 1): row = k
	row = clampi(row, 0, maxi(0, lines.size() - 2)); var shown := lines.slice(row, row + 2)
	var r := Rect2(W * 0.5 - room * 0.5 - 16, H - 52.0 - shown.size() * 40.0, room + 32, 42.0 + shown.size() * 40.0); draw_rect(r, Color(Kit.INK, 0.8)); draw_rect(Rect2(r.position, Vector2(r.size.x, 4)), Kit.SIDE[0])
	var word := "%s   %d hits, %d damage" % [c.name, c.hits, c.damage]; var hue_ := Kit.PAPER
	if state == "done": word = "DONE!  %d damage" % last.damage; hue_ = Color("b9f09a")
	elif state == "missed" and clock - state_at < 90: word = "It dropped. Start again."; hue_ = Color("ffb39f")
	Kit.write(self, word, r.position.x + 16, r.position.y + 21, 21, hue_, Kit.bold()); Kit.write(self, "%d / %d" % [at, steps.size()], r.end.x - 16, r.position.y + 21, 21, Kit.GREY, Kit.bold(), 1)
	for k in shown.size():
		for q: Array in shown[k]:
			var p := Vector2(r.position.x + 16 + q[1], r.position.y + 60 + k * 40); var box := Rect2(p.x - 6, p.y - 18, q[2] - 6, 36)
			if q[3] == at: draw_rect(box, Kit.SIDE[0], false, 3.0)          # the next one is framed, those that landed get a line
			elif q[3] < at: draw_rect(Rect2(box.position.x, box.end.y - 4, box.size.x, 4), Color("b9f09a"))
			coins(self, q[0], p.x, p.y, h, keys, q[3] > at)
