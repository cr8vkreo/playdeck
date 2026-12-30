extends Control
# The display of the fight. It reads the simulation and never changes it.
#   var hud := preload("res://ui/hud.gd").new(); layer.add_child(hud)      (a CanvasLayer over the fight; it fills the window by itself)
#   hud.set_up(sim, mode, ears)     at the start of a match. mode: "versus" "computer" "training" "demo". ears = sfx/sounds.gd or null
#   hud.tick(sim.events)            once after every sim.step(). That is all.      (hud.event(e) for each one works too, then call hud.tick([]))
#   hud.training                    the training room display (ui/training.gd), only there when mode is "training"
#   hud.names = ["", ""]            optional: other names than those of the fighters, for example of the players
#   hud.visible = false             for a finisher or a photo
# Three fighters a side later: when the simulation has  sim.team  = [[first, second, third], [...]] with the same fields as sim.p, the resting ones
# appear as small bars under the big one. Nothing here has to be changed for that.
const Kit := preload("kit.gd")
const Portraits := preload("portraits.gd")
const Training := preload("training.gd"); const Settings := preload("settings.gd")
const WORDS := [[8, "HEAVY"], [14, "SAVAGE"], [20, "RUTHLESS"], [27, "BRUTAL"], [35, "WORLDBREAKER"], [45, "OUT OF THIS WORLD"]]
const CALL_TIME := 62; const REST := 80                 # ticks a call stays, and a finished combo
var sim: RefCounted
var mode := "versus"; var ears: Node; var training: Control; var names := ["", ""]
var faces := Portraits.new()
var clock := 0                        # ticks seen, for everything that moves here
var side := [fresh(), fresh()]
var loud := {}                        # the one big word: {text, small, from, long, kind}
var last_round := false
var best := [[0, 0], [0, 0]]          # [longest combo, hardest combo] of each side in this match, for the page of results
var base := Transform2D.IDENTITY; var W := 1280.0; var H := 800.0

static func fresh() -> Dictionary:
	return {hp = 1.0, trail = 1.0, hurt_at = -999, meter = 0.0, bar_at = -999, n = 0, damage = 0, hit_at = -999, end_at = -1, word = "", word_at = -999, call = "", call_at = -999, called = {}, wins = 0, win_at = -999}

func _init() -> void: add_child(faces)
func _ready() -> void: set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE
func set_up(fight: RefCounted, mode_ := "versus", ears_: Node = null) -> void:
	sim = fight; mode = mode_; ears = ears_; side = [fresh(), fresh()]; loud = {}; clock = 0; best = [[0, 0], [0, 0]]
	if training: training.queue_free(); training = null
	if mode == "training": training = Training.new(); add_child(training); training.set_up(sim, self)
	for i in 2: faces.of(sim.p[i].id, coat(i), "face"); side[i].wins = sim.p[i].wins
	if sim.phase == "intro": event({kind = "round", who = -1, number = sim.round_number})          # said before the first tick: nobody could hear it
	queue_redraw()
func coat(i: int) -> int: return 1 if i == 1 and sim.p[0].id == sim.p[1].id else 0
func full(f: RefCounted) -> float: return maxf(1.0, f.d.health)

func tick(events: Array) -> void:
	if sim == null: return
	clock += 1
	for e: Dictionary in events: event(e)
	for i in 2:
		var s: Dictionary = side[i]; var f: RefCounted = sim.p[i]; var hp: float = f.hp / full(f)
		if hp < s.hp - 0.0001: s.hurt_at = clock
		s.hp = hp
		if hp > s.trail: s.trail = hp
		elif clock - s.hurt_at > 34 and f.combo == 0: s.trail = maxf(hp, s.trail - 0.012)          # it waits until the combo is over
		s.meter = move_toward(s.meter, float(f.meter), 45.0)
	if ears and ears.has_method("pulse") and mode != "training": ears.pulse(sim.phase == "fight" and (side[0].hp < 0.2 or side[1].hp < 0.2))
	if training: training.tick(events)
	queue_redraw()

func event(e: Dictionary) -> void:
	match e.kind:
		"round":
			for s: Dictionary in side: s.called = {}; s.n = 0; s.end_at = -1; s.call = ""; s.word = ""; s.trail = 1.0
			if mode == "training": return
			var need: int = sim.sys.round.wins_needed - 1; last_round = sim.p[0].wins >= need and sim.p[1].wins >= need
			shout("LAST ROUND" if last_round else "ROUND %d" % e.number, "", 9999, "round")
		"fight": if mode != "training": shout("FIGHT!", "", 40, "fight")
		"hit":
			var s: Dictionary = side[e.by]
			if e.damage > 0:
				if e.combo <= 1: s.n = 0; s.word = ""
				s.n = maxi(e.combo, 0); s.damage = e.total; s.hit_at = clock; s.end_at = -1; best[e.by] = [maxi(best[e.by][0], e.combo), maxi(best[e.by][1], e.total)]
				for w: Array in WORDS: if s.n == w[0]: s.word = w[1]; s.word_at = clock
			if e.get("counter", false): call_out(e.by, "COUNTER HIT", 3)
		"combo_end": var s: Dictionary = side[e.by]; s.n = e.hits; s.damage = e.damage; s.end_at = clock
		"launch": call_out(e.by, "LAUNCH", 1, true)
		"wall": call_out(1 - e.who, "WALL CRACK", 2)
		"ground": call_out(1 - e.who, "FLOOR BOUNCE", 1, true)
		"otg": call_out(e.by, "PICK-UP", 1, true)
		"throw_tech": call_out(e.who, "THROW ESCAPED", 3)
		"push_block": call_out(e.who, "PUSHED OFF", 2, true)
		"outbreak": call_out(e.who, "BURST" if e.get("type", "") == "burst" else "RAGE", 4)
		"meter": side[e.who].bar_at = clock
		"ko": shout("DOUBLE K.O." if e.get("both", false) else "K.O.", "", 150, "ko")
		"time": shout("TIME", "", 110, "ko")
		"round_end":
			for i in 2: if e.wins[i] > side[i].wins: side[i].wins = e.wins[i]; side[i].win_at = clock
			if e.winner < 0: shout("NOBODY WINS", "Both get the round", 170, "win")
			else: shout(who(e.winner), "WINS WITHOUT A SCRATCH" if e.get("perfect", false) else "WINS THE ROUND", 170, "win"); loud.side = e.winner
func who(i: int) -> String: return str(names[i]).to_upper() if names[i] != "" else Kit.name_of(sim.p[i].id)
# rank: a more important call replaces a lesser one, never the other way round. rare: only the first time in a round.
func call_out(i: int, text: String, rank: int, rare := false) -> void:
	var s: Dictionary = side[i]
	if rare and s.called.has(text): return
	if clock - s.call_at < CALL_TIME and s.get("rank", 0) > rank: return
	s.called[text] = true; s.call = text; s.rank = rank; s.call_at = clock
func shout(text: String, small: String, long: int, kind: String) -> void: loud = {text = text, small = small, from = clock, long = long, kind = kind, side = -1}

# ---- the picture -----------------------------------------------------------
func _draw() -> void:
	if sim == null: return
	var g := Kit.page(self); W = g[1]; H = g[2]; base = Transform2D(0.0, Vector2(g[0], g[0]), 0.0, Vector2.ZERO); draw_set_transform_matrix(base)
	if sim.phase == "finisher": return          # nothing in front of the finisher
	var quiet: bool = not loud.is_empty() and loud.kind in ["ko", "win"]
	for i in 2:
		top(i); bottom(i)
		if not quiet: combo(i)
	watch()
	if not loud.is_empty(): big_word()
	last_word()
# Everything is written down for the left side; the right one is its mirror.
func rect(i: int, x: float, y: float, w: float, h: float) -> Rect2: return Rect2(x if i == 0 else W - x - w, y, w, h)
func px(i: int, x: float) -> float: return x if i == 0 else W - x
func way(i: int) -> float: return 1.0 if i == 0 else -1.0

func top(i: int) -> void:
	var s: Dictionary = side[i]; var f: RefCounted = sim.p[i]; var c: Color = Kit.SIDE[i]; var d := -way(i)
	var hurt := maxf(0.0, 1.0 - (clock - s.hurt_at) / 9.0); var shake := Vector2(0, sin(clock * 2.6) * 3.0 * hurt)
	var x0 := 128.0; var w := W * 0.5 - 62.0 - x0; var r := rect(i, x0, 30, w, 34); r.position += shake
	Kit.panel(self, r.grow_individual(5, 5, 5, 5), Kit.INK, d, 0.0, 5.0)
	Kit.fill(self, r, Color("4a403b"), d)
	# It empties from the outside: what is left always touches the clock, so both can be compared at a glance.
	var part := func(k: float) -> Rect2: var wide := (w - 8.0) * k + 8.0; return Rect2(r.end.x - wide if i == 0 else r.position.x, r.position.y, wide, r.size.y)
	if s.trail > s.hp + 0.001: Kit.fill(self, part.call(s.trail), Kit.PAPER if hurt > 0.4 else Kit.hot(), d)
	if s.hp > 0.0:
		var low: bool = s.hp < 0.25; var q: Rect2 = part.call(s.hp)
		Kit.fill(self, q, c.lerp(Color.WHITE, 0.55 * absf(sin(clock * 0.12))) if low else c, d)
		if q.size.x > 60: Kit.dots(self, Rect2(q.position.x + (0.0 if i == 0 else maxf(8.0, q.size.x - 190)), q.position.y, minf(182, q.size.x - 8), q.size.y).grow_individual(-8 if i == 0 else 0, -2, -8 if i == 1 else 0, -2), Color(Kit.INK, 0.30), i == 1)
	Kit.line(self, r, Kit.INK, 3.0, d)
	for k in [0.25, 0.5, 0.75]: var mx: float = r.end.x - w * k if i == 0 else r.position.x + w * k; draw_line(Vector2(mx + d * 3.5, r.position.y + 2), Vector2(mx - d * 3.5, r.end.y - 2), Color(Kit.INK, 0.45), 2.0)
	# the face
	var p := rect(i, 22, 16, 110, 92); Kit.panel(self, p, c.darkened(0.45), d, 0.0, 5.0)
	var tx := faces.of(f.id, coat(i), "face")
	if tx: picture(tx, p, d, i == 1)
	Kit.line(self, p, Kit.INK, 5.0, d); Kit.line(self, p.grow(-3), c, 2.5, d)
	Kit.write(self, "P%d" % (i + 1) if not (mode == "computer" and i == 1) else "CPU", px(i, 36), 104, 21, c, Kit.bold(), -1 if i == 0 else 1, 8)
	var room := w - 175.0; var n := who(i); var size_ := Kit.fit(n, 27, Kit.big(), room, 17)
	Kit.write(self, cut(n, size_, Kit.big(), room), px(i, 146), 86, size_, Kit.PAPER, Kit.big(), -1 if i == 0 else 1, 9)
	# rounds won: a filled star against an empty ring
	if mode != "training":
		for k: int in sim.sys.round.wins_needed:
			var at := Vector2(px(i, W * 0.5 - 88.0 - k * 34.0), 87)
			draw_circle(at, 13, Kit.INK, true, -1, true)
			if k < s.wins:
				var pop: float = 1.0 + 0.9 * exp(-(clock - s.win_at) * 0.12) if k == s.wins - 1 else 1.0
				star(at, 12.0 * pop, Kit.PAPER)
			else: draw_arc(at, 8, 0, TAU, 24, Color(Kit.PAPER, 0.55), 2.5, true)
	if sim.get("team") is Array:
		var list: Array = sim.team[i]; var y := 128.0
		for m: RefCounted in list:
			if m == f: continue
			var b := rect(i, 60, y, 200, 14); Kit.fill(self, b.grow(3), Kit.INK, d); Kit.fill(self, b, Color("4a403b"), d)
			var k: float = clampf(m.hp / full(m), 0.0, 1.0); var red: float = clampf(m.red / full(m), 0.0, 1.0)
			for q: Array in [[red, Kit.hot()], [k, c]]: if q[0] > 0.0: Kit.fill(self, Rect2(b.end.x - b.size.x * q[0] if i == 0 else b.position.x, b.position.y, b.size.x * q[0], b.size.y), q[1], d)
			var mp := rect(i, 22, y - 13, 44, 38); Kit.fill(self, mp, c.darkened(0.45), d); var mt := faces.of(m.id, 0, "face")
			if mt: picture(mt, mp, d, i == 1)
			Kit.line(self, mp, Kit.INK, 3.0, d)
			Kit.write(self, Kit.name_of(m.id) if m.hp > 0 else "OUT", px(i, 74), y + 21, 18, Kit.PAPER, Kit.bold(), -1 if i == 0 else 1, 6); y += 48.0
func picture(tx: Texture2D, r: Rect2, d: float, mirror: bool) -> void:
	var p := Kit.slab(r, d); var uv := PackedVector2Array()
	for q in p: var u := (q - r.position) / r.size; uv.append(Vector2(1.0 - u.x if mirror else u.x, u.y))
	draw_colored_polygon(p, Color.WHITE, uv, tx)
func star(at: Vector2, r: float, c: Color) -> void:
	var p := PackedVector2Array()
	for k in 10: p.append(at + Vector2.from_angle(-PI * 0.5 + k * PI / 5.0) * (r if k % 2 == 0 else r * 0.45))
	draw_colored_polygon(p, c)
func cut(s: String, size_: int, f: Font, room: float) -> String:
	if Kit.wide(s, size_, f) <= room: return s
	while s.length() > 1 and Kit.wide(s + "...", size_, f) > room: s = s.left(-1)
	return s.strip_edges() + "..."

func watch() -> void:
	var r := Rect2(W * 0.5 - 50, 18, 100, 62); draw_style_box(plate(), r)
	if sim.clock < 0: Kit.write(self, "TRAINING" if mode == "training" else "NO CLOCK", W * 0.5, 49, 19, Kit.PAPER, Kit.bold(), 0); return
	var n := ceili(sim.clock / 60.0); var hurry: bool = n <= 10 and sim.phase == "fight"
	var beat := 1.0 - fmod(sim.clock / 60.0, 1.0) if hurry else 1.0
	Kit.write(self, "%02d" % n, W * 0.5, 50, 54 + int(10 * (1.0 - minf(1.0, beat * 3.0))), Kit.hot().lightened(0.25) if hurry else Kit.PAPER, Kit.big(), 0)
var plate_: StyleBoxFlat
func plate() -> StyleBox:
	if plate_ == null: plate_ = StyleBoxFlat.new(); plate_.bg_color = Kit.INK; plate_.border_color = Kit.PAPER; plate_.set_border_width_all(3); plate_.set_corner_radius_all(6); plate_.shadow_color = Color(Kit.INK, 0.5); plate_.shadow_size = 4
	return plate_

# Super meter: the big number is the bars that are ready, the slanted bar the way to the next one.
func bottom(i: int) -> void:
	var s: Dictionary = side[i]; var f: RefCounted = sim.p[i]; var c: Color = Kit.SIDE[i]; var d := way(i); var bar: int = sim.sys.meter.bar; var most: int = sim.sys.meter.max / bar
	var y := H - 62.0; var full_: int = f.meter / bar; var w := 300.0; var r := rect(i, 92, y, w, 24); var lit := maxf(0.0, 1.0 - (clock - s.bar_at) / 24.0)
	Kit.panel(self, r.grow(4), Kit.INK, d, 0.0, 4.0); Kit.fill(self, r, Color("3b332f"), d)
	var k: float = 1.0 if full_ >= most else fmod(s.meter, bar) / bar
	if k > 0.03: Kit.fill(self, Rect2(r.position.x if i == 0 else r.end.x - w * k, r.position.y, w * k, 24), (c if full_ >= most else Kit.PAPER).lerp(Color.WHITE, lit), d)
	for n in most:
		var q := rect(i, 96 + n * 34, y + 32, 28, 10); Kit.fill(self, q.grow(3), Kit.INK, d); Kit.fill(self, q, c if n < full_ else Color("4a403b"), d)
	Kit.shout(self, base, str(full_), Vector2(px(i, 58), y + 14), 66, Kit.PAPER if full_ > 0 else Kit.GREY, c, 1.0 + 0.35 * lit * lit, 0.0)
	Kit.write(self, "MAX" if full_ >= most else "SUPER", px(i, 108), y + 12, 20, Kit.INK if k > 0.3 else Kit.PAPER, Kit.bold(), -1 if i == 0 else 1)
	# the way back: one Outbreak in a round
	if not sim.sys.has("outbreak"): return
	var rage: int = f.rage; var used: bool = f.bursts >= sim.sys.outbreak.uses_per_round
	var o := rect(i, 98, y - 34, 172, 26); Kit.fill(self, o.grow(3), Kit.INK, d)
	if rage > 0:
		s.rage_all = maxi(s.get("rage_all", 1), rage); Kit.fill(self, o, Color("3b332f"), d); var rk: float = float(rage) / s.rage_all
		if rk > 0.05: Kit.fill(self, Rect2(o.position.x if i == 0 else o.end.x - o.size.x * rk, o.position.y, o.size.x * rk, o.size.y), Kit.hot(), d)
		Kit.write(self, "RAGE  %d" % ceili(rage / 60.0), o.get_center().x, o.get_center().y, 20, Kit.PAPER, Kit.bold(), 0, 6)
	elif used: s.rage_all = 1; Kit.fill(self, o, Color("3b332f"), d); Kit.write(self, "OUTBREAK USED", o.get_center().x, o.get_center().y, 18, Kit.GREY, Kit.bold(), 0)
	else: s.rage_all = 1; Kit.fill(self, o, Kit.PAPER, d); Kit.write(self, "OUTBREAK", o.get_center().x, o.get_center().y, 20, Kit.INK, Kit.bold(), 0)

# Hits, damage, a word: beside the attacker's own bar, at the edge, where nobody fights.
func combo(i: int) -> void:
	var s: Dictionary = side[i]; var c: Color = Kit.SIDE[i]; var a := 1.0; var y := 178.0
	if sim.get("team") is Array: y += 48.0 * (sim.team[i].size() - 1)
	if s.end_at >= 0: a = clampf((s.end_at + REST - clock) / 14.0, 0.0, 1.0)
	if s.n >= 2 and a > 0.0:
		var pop := 1.0 + 0.28 * exp(-(clock - s.hit_at) * 0.28); var edge := px(i, 34); var n := str(s.n); var big_ := 92
		var w := Kit.wide(n, big_, Kit.big()) * 1.02
		Kit.shout(self, base, n, Vector2(edge + way(i) * (w * 0.5 + 6), y + 16), big_, Color(Kit.PAPER, a), c, pop, -0.05 * way(i))
		Kit.write(self, "HITS", edge + way(i) * (w + 26), y + 4, 34, Color(c, a), Kit.big(), -1 if i == 0 else 1, 10)
		Kit.write(self, "%d damage" % s.damage, edge + way(i) * (w + 26), y + 38, 25, Color(Kit.PAPER, a), Kit.bold(), -1 if i == 0 else 1, 9)
		if s.word != "":
			var t: float = clock - s.word_at; var f := Kit.big(); var p := Kit.fit(s.word, 36, f, 270); var ww := Kit.wide(s.word, p, f) + 40; var come := minf(1.0, t / 5.0)
			var r := rect(i, 26 - 60 * (1.0 - come), y + 76, ww, 46); Kit.panel(self, r, Color(c, a), way(i), 3.0, 5.0)
			Kit.write(self, s.word, r.get_center().x, r.get_center().y + 1, p, Color(Kit.INK, a), f, 0)
	var t2: int = clock - s.call_at
	if s.call != "" and t2 < CALL_TIME:
		var a2 := clampf((CALL_TIME - t2) / 10.0, 0.0, 1.0); var f := Kit.big(); var ww := Kit.wide(s.call, 27, f) + 40; var slide := 70.0 * maxf(0.0, 1.0 - t2 / 5.0)
		var r := rect(i, 26 - slide, y + 134, ww, 40); Kit.panel(self, r, Color(Kit.INK, a2), way(i), 0.0, 0.0); Kit.line(self, r, Color(c, a2), 3.0, way(i))
		Kit.write(self, s.call, r.get_center().x, r.get_center().y + 1, 27, Color(Kit.PAPER, a2), f, 0)

# The winner of the match may ask for the finisher while the last blow is still slow. Nobody knows that unless it is written there.
func last_word() -> void:
	if sim.phase != "ko" or sim.count <= 0 or sim.winner < 0 or sim.get("last_word") != false or mode == "computer" and sim.winner == 1: return
	if sim.p[sim.winner].wins + 1 < sim.sys.round.wins_needed: return
	var i: int = sim.winner; var pads := Input.get_connected_joypads().size(); var alone := mode != "versus"; var keys: bool = pads == 0 or not alone and pads <= i; var half := 1 if not alone and pads == 0 and i == 1 else 0
	var q := [0, [Training.button("H", keys, half), Training.button("S", keys, half)], false]; var h := 46.0; var cw := Training.coins(self, q, 0, 0, h, keys, false, true); var word := "LAST WORD"; var ww := Kit.wide(word, 40, Kit.big())
	var r := Rect2(W * 0.5 - (ww + cw + 90) * 0.5, H * 0.31 + 172, ww + cw + 90, 70); Kit.panel(self, r, Kit.INK, 1.0, 0.0, 0.0); Kit.line(self, r, Kit.SIDE[i], 4.0)
	Kit.write(self, word, r.position.x + 32, r.get_center().y + 1, 40, Kit.SIDE[i], Kit.big()); Training.coins(self, q, r.position.x + 50 + ww, r.get_center().y, h, keys)
	Kit.fill(self, Rect2(r.position.x, r.end.y + 6, r.size.x * clampf(sim.count / float(sim.sys.round.ko_slow_ticks), 0.0, 1.0), 9), Kit.SIDE[i])
# The few loud moments, in the upper third, over the heads.
func big_word() -> void:
	var t: float = clock - loud.from; var left: float = loud.long - t
	if loud.kind == "round": left = 20.0 if sim.phase == "intro" else 0.0; t = 100.0 - sim.count if sim.count <= 100 else -1.0          # waits for the end of the entrances
	if left <= 0.0: loud = {}; return
	if t < 0.0: return
	var a := clampf(left / 10.0, 0.0, 1.0); var hit := exp(-t * 0.38); var at := Vector2(W * 0.5, H * 0.31); var c: Color = Kit.SIDE[loud.side] if loud.side >= 0 else Kit.SIDE[0]
	match loud.kind:
		"round", "fight":
			var go: bool = loud.kind == "fight"; var w := W * minf(1.0, t / 6.0)
			var band := Rect2(W * 0.5 - w * 0.5 - 60, at.y - 50, w + 120, 100); Kit.fill(self, band, Color(Kit.hot() if go else Kit.INK, a * 0.92))
			Kit.fill(self, Rect2(band.position + Vector2(0, 108), Vector2(band.size.x, 9)), Color(Kit.PAPER if go else Kit.hot(), a))
			Kit.shout(self, base, loud.text, at, 112 if go else 92, Color(Kit.PAPER, a), Kit.INK if go else Kit.hot(), 1.0 + 0.8 * hit, -0.02)
		"ko":
			var g := 1.0 + 1.6 * exp(-t * 0.5); Kit.burst(self, at + Vector2(9, 11), Vector2(330, 150) * g, 15, 4, Color(Kit.INK, a)); Kit.burst(self, at, Vector2(318, 142) * g, 15, 4, Color(Kit.hot(), a))
			Kit.burst(self, at, Vector2(262, 108) * g, 15, 9, Color(Kit.PAPER, a))
			var size_ := Kit.fit(loud.text, 160, Kit.big(), 400); Kit.shout(self, base, loud.text, at, size_, Color(Kit.INK, a).lerp(Color(Kit.hot(), a), 0.0), Color(Kit.hot(), a), 1.0 + 1.2 * hit, -0.07)
		"win":
			var f := Kit.big(); var size_ := Kit.fit(loud.text, 104, f, W * 0.62, 40); var name_ := cut(loud.text, size_, f, W * 0.7); var ww := maxf(Kit.wide(name_, size_, f), Kit.wide(loud.small.to_upper(), 34, Kit.bold())) + 150
			var r := Rect2(at.x - ww * 0.5, at.y - 66, ww, 122); r.position.x += -W * exp(-t * 0.4) * (1.0 if loud.side != 1 else -1.0)
			Kit.panel(self, r, Color(Kit.INK, a * 0.94), 1.0, 0.0, 0.0); Kit.fill(self, Rect2(r.position + Vector2(-14, 104), Vector2(r.size.x + 4, 48)), Color(c if loud.side >= 0 else Kit.PAPER, a))
			Kit.shout(self, base, name_, r.position + Vector2(ww * 0.5, 50), size_, Color(Kit.PAPER, a), Kit.INK, 1.0, 0.0); Kit.write(self, loud.small.to_upper(), r.get_center().x - 8, r.position.y + 129, 33, Color(Kit.INK, a), Kit.bold(), 0)
