extends RefCounted
# Six small games on one screen. The level plays them, this says what counts.
const LIST := [
	["rain", "BUTTON RAIN", "Catch the most buttons before the time is up.", "o", 30.0],
	["biscuit", "BISCUIT FLOOR", "Every biscuit you step on breaks. Stay up the longest.", "C", 60.0],
	["hot", "HOT POTATO", "Touch somebody to get rid of the bomb. It does not wait for ever.", "bomb", 90.0],
	["climb", "UP THE SHELVES", "First one to the top. The floor is coming after you.", "-", 60.0],
	["king", "KING OF THE SPOOL", "Stand on top of the spool. Alone it counts more, so push.", "G", 35.0],
	["pegs", "PEG PANIC", "Jump on as many pegs as you can. Keep off the pins.", "1", 35.0]]
static func of(id: String) -> Array:
	for q: Array in LIST: if q[0] == id: return q
	return LIST[0]
var id := ""; var stage: Variant; var luck := RandomNumberGenerator.new(); var clock := 0.0; var left := 30.0; var wait := 3.2; var over := false; var out: Array = []; var score: Array = []; var beat := 0.0; var bomb := -1; var fuse := 0.0; var pass_ := 0.0; var think := 0.0; var after := 0.0; var note := ""
static func level(which: String) -> Dictionary:
	var w := 26; var h := 16; var g: Array = []
	if which == "climb": h = 72
	for y in h: g.append(".".repeat(w))
	var put := func (y: int, x: int, s: String) -> void: var r: String = g[h - 1 - y]; g[h - 1 - y] = r.substr(0, x) + s + r.substr(x + s.length())
	var theme := "meadow"
	match which:
		"rain": put.call(0, 0, "#".repeat(w)); put.call(1, 0, "#".repeat(w)); put.call(5, 3, "-----"); put.call(5, 18, "-----"); put.call(8, 10, "------"); put.call(2, 0, "s"); put.call(2, 25, "s"); put.call(2, 12, "P")
		"biscuit": theme = "canyon"; put.call(4, 3, "C".repeat(20)); put.call(8, 5, "C".repeat(16)); put.call(12, 7, "C".repeat(12)); put.call(13, 12, "P")
		"hot": theme = "night"; put.call(0, 0, "#".repeat(w)); put.call(1, 0, "#".repeat(w)); put.call(5, 0, "-----"); put.call(5, 21, "-----"); put.call(5, 9, "--------"); put.call(9, 4, "------"); put.call(9, 16, "------"); put.call(2, 12, "s"); put.call(2, 5, "P")
		"climb":
			theme = "snow"; put.call(0, 0, "#".repeat(w)); put.call(1, 0, "#".repeat(w)); put.call(2, 12, "P"); for i in 20:
				var y := 5 + i * 3; var x: int = [2, 10, 18, 10][i % 4]; put.call(y, x, ("CCCCCC" if i % 5 == 4 else "------")); if i % 4 in [0, 2]: put.call(y, 20 if x < 9 else 1, "----")
			put.call(65, 8, "----------"); put.call(66, 12, "O")
		"king": theme = "canyon"; put.call(0, 0, "#".repeat(w)); put.call(1, 0, "#".repeat(w)); put.call(2, 0, "wwww"); put.call(2, 22, "wwww"); put.call(5, 5, "----"); put.call(5, 17, "----"); for y in range(2, 8): put.call(y, 11, "wwww")
		"pegs": theme = "night"; put.call(0, 0, "#".repeat(w)); put.call(1, 0, "#".repeat(w)); put.call(5, 4, "------"); put.call(5, 16, "------"); put.call(9, 10, "------"); put.call(2, 13, "P")
	if which == "king": put.call(2, 7, "P")
	return {name = "", by = "", theme = theme, rows = g, stickers = []}
func start(which: String, s: Variant, seed_ := 0) -> void:
	id = which; stage = s; left = of(which)[4]; luck.seed = seed_ if seed_ else int(Time.get_ticks_usec()); s.rule = self; s.versus = which in ["king", "rain", "hot", "climb"]; s.grabs = false; s.hold = true; s.span = maxf(26.0, 15.6 * s.aspect); s.eye = Vector2(13.0, s.tall_view() * 0.5 - 0.6)
	var n: int = s.pals.size(); for a: Variant in s.pals: score.append(0.0); a.p.x = 13.0 + (a.seat - (n - 1) * 0.5) * (1.6 if which != "king" else 6.0); a.face = -1.0 if a.p.x > 13.0 else 1.0; a.power = 0
	if which == "king": for a: Variant in s.pals: a.p.x = [2.0, 24.0, 6.5, 19.5][a.seat]; a.p.y = 3.0 if a.seat < 2 else 2.0
	if which == "hot": bomb = luck.randi() % n; fuse = luck.randf_range(9.0, 14.0)
func standing() -> Array: return stage.pals.filter(func (a: Variant) -> bool: return not a.seat in out)
func popped(a: Variant) -> void:
	if over: a.wait = 1e9; return
	if id == "pegs": score[a.seat] = maxf(0.0, score[a.seat] - 2.0); return
	if id in ["rain", "king"]: return
	drop(a)
func drop(a: Variant) -> void:
	if a.seat in out: return
	out.append(a.seat); a.wait = 1e9; if id != "climb": score[a.seat] = out.size() - 100.0
	else: score[a.seat] = a.p.y - 100.0
func hit(_a: Variant, _b: Variant) -> void: pass
func finish_() -> void: if not over: over = true; after = 0.0; stage.cue("go", stage.eye)
func step(dt: float) -> void:
	if over: after += dt; return
	clock += dt; left -= dt; think -= dt; pass_ = maxf(0.0, pass_ - dt)
	for a: Variant in stage.pals: if a.state == "bubble" and not a.seat in out: a.put(Vector2(13.0 + (a.seat - 1.5) * 2.0, 12.0)); a.safe = 1.5
	match id:
		"rain":
			beat -= dt
			if beat <= 0.0: beat = lerpf(0.42, 0.2, clampf(clock / 30.0, 0.0, 1.0)); var f: Variant = stage.add_foe("button", Vector2(luck.randf_range(1.0, 25.0), 15.5)); f.awake = true; f.clock = 0.0; f.v = Vector2(luck.randf_range(-2.0, 2.0), 0.0)
			for a: Variant in stage.pals: score[a.seat] = a.buttons
		"biscuit": if standing().size() <= 1: finish_()
		"hot":
			fuse -= dt; beat -= dt; if beat <= 0.0: beat = clampf(fuse * 0.09, 0.09, 0.8); stage.cue("tick", stage.eye)
			var h: Variant = stage.pals[bomb]
			if pass_ <= 0.0 and h.alive(): for a: Variant in standing(): if a != h and a.alive() and a.box().grow(0.12).intersects(h.box()): bomb = a.seat; pass_ = 0.9; a.stun = 0.35; stage.cue("bonk", a.mid()); break
			if fuse <= 0.0:
				stage.cue("boom", h.mid()); h.pop(); if not h.seat in out: drop(h)
				var rest := standing(); if rest.size() <= 1: finish_()
				else: bomb = rest[luck.randi() % rest.size()].seat; fuse = luck.randf_range(8.0, 12.0); pass_ = 1.0
		"climb":
			var top := 0.0; for a: Variant in standing(): top = maxf(top, a.p.y)
			var half: float = stage.tall_view() * 0.5; var up := maxf(half - 0.6 + maxf(0.0, clock - 4.0) * 0.72, top - half * 0.35); stage.eye.y = lerpf(stage.eye.y, clampf(up, half - 0.6, 72.0 - half), 1.0 - exp(-3.0 * dt))
			for a: Variant in standing(): if a.alive() and a.p.y < stage.eye.y - half - 1.0: a.pop()
			for a: Variant in standing():
				if not a.seat in out: score[a.seat] = a.p.y
				if stage.got.size() > 0 and stage.got[0] and a.p.y > 64.0: score[a.seat] = 1000.0; finish_(); break
			if standing().is_empty(): finish_()
		"king":
			var on: Array = stage.pals.filter(func (a: Variant) -> bool: return a.alive() and a.ground and absf(a.p.x - 13.0) < 2.3 and a.p.y > 7.5); bomb = on[0].seat if on.size() == 1 else -1
			for a: Variant in on: score[a.seat] += dt / on.size()
			if on.size() > 0:
				beat += dt; if beat > 1.0: beat = 0.0; stage.cue("tick", stage.eye)
		"pegs":
			beat -= dt
			if beat <= 0.0 and stage.foes.size() < 14: beat = lerpf(1.3, 0.55, clampf(clock / 30.0, 0.0, 1.0)); var r := luck.randf(); var f: Variant = stage.add_foe("cushion" if r < 0.17 and clock > 8.0 else "hop" if r < 0.38 else "peg", Vector2(luck.randf_range(2.0, 24.0), 15.0)); f.awake = true; f.phase = "float"; f.dir = 1.0 if luck.randf() < 0.5 else -1.0
			for a: Variant in stage.pals: if a.buttons > 0: score[a.seat] += a.buttons; a.buttons = 0
	if left <= 0.0: finish_()
	if think <= 0.0: think = 0.2; for a: Variant in stage.pals: if a.brain and a.alive(): aim(a)
# Where the computer players want to be.
func aim(a: Variant) -> void:
	var b: Variant = a.brain; b.shy = []; var to := Vector2(13.0, 2.0)
	match id:
		"rain", "pegs":
			var far := 1e9; for f: Variant in stage.foes: if f.dead <= 0.0 and f.kind != "cushion": var d: float = absf(f.p.x - a.p.x) + absf(f.p.y - a.p.y) * 0.6 + (3.0 if f.kind == "hop" else 0.0); if d < far: far = d; to = Vector2(f.p.x, f.p.y + (0.0 if id == "rain" else 1.2))
			if id == "pegs": b.shy = stage.foes.filter(func (f: Variant) -> bool: return f.kind == "cushion").map(func (f: Variant) -> Vector2: return f.p)
		"biscuit":
			var best_ := -1e9
			for y in [4, 8, 12]: for x in range(3, 23):
				if stage.at(x, y) != 67 or stage.crumbs.has(Vector2i(x, y)): continue
				var room := 0; for q in range(-3, 4): if stage.at(x + q, y) == 67: room += 1
				var s: float = room * 1.6 - absf(x + 0.5 - a.p.x) * 1.1 - absf(y + 1.0 - a.p.y) * 0.9 + (0.0 if y + 1.0 <= a.p.y + 0.5 else -4.0) + fmod(sin(x * 7.1 + a.seat * 3.3 + floorf(clock)) * 43.0, 1.0) * 2.0; if s > best_: best_ = s; to = Vector2(x + 0.5, y + 1.0)
		"hot":
			var h: Variant = stage.pals[bomb]
			if h == a:
				var n: Variant = null; var far := 1e9; for o: Variant in standing(): if o != a and o.alive() and o.p.distance_to(a.p) < far: far = o.p.distance_to(a.p); n = o
				if n: to = n.p
			else: to = Vector2(3.0 if h.p.x > 13.0 else 23.0, 2.0 if h.p.y > 5.0 else 6.0 if absf(h.p.x - a.p.x) < 9.0 else 10.0); if to.y > 9.0: to.x = 6.0 if h.p.x > 13.0 else 19.0
		"climb": to = Vector2(12.5, 66.0)
		"king": to = Vector2(12.0 + a.seat * 0.6, 8.0)
	b.target = to
func text() -> String: return str(ceili(maxf(0.0, left)))
func shown(seat: int) -> String:
	if id in ["biscuit", "hot"]: return "OUT" if seat in out else "IN"
	if id == "climb": return "OUT" if seat in out else "%d m" % maxi(0, roundi(stage.pals[seat].p.y - 2.0))
	return str(roundi(maxf(0.0, score[seat]))) if id != "king" else "%.0f s" % score[seat]
# First place is 0, and equal scores share a place.
func places() -> Array: return range(score.size()).map(func (i: int) -> int: return score.filter(func (o: float) -> bool: return o > score[i] + 0.001).size())
