extends SceneTree
# Two people and one chase, played by two computer drivers. PART=couch:TRACK one screen, both rounds and the result · wire:TRACK two computers with a slow and lossy line between them
# · flow every way in and out through the menu, and what happens when somebody leaves · junk nonsense from the other computer
const NONE := {x = 0.0, gas = 0.0, stop = 0.0, brake = false, boost = 0}
var bad := 0; var all: Array = []; var clock := 0.0; var post: Array = []; var loss := 0.05; var trip := 0.045
func ok(v: bool, what: String) -> void: if not v: bad += 1; print("WRONG: ", what)
func _initialize() -> void: go.call_deferred()
func go() -> void:
	var p := OS.get_environment("PART").split(":"); seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 5)
	match p[0]:
		"couch": await couch(p[1])
		"wire": await wire(p[1])
		"away": await away(p[1])
		"flow": flow()
		"junk": junk()
	for r: Node in all: r.free()
	print("REDLINE ", OS.get_environment("PART"), " ", "ALL GOOD" if bad == 0 else "%d WRONG" % bad, " %d s" % (Time.get_ticks_msec() / 1000)); quit(bad)
class Officer extends "mind.gd":
	func choose(_c: RefCounted) -> void: think = 5.0; prey = race.them if race.them.wrecked <= 0.0 else null
func ring() -> Node3D: var r: Node3D = load("res://Ring.tscn").instantiate(); r.set_.sound = 0; r.set_.music = 0; root.add_child(r); r.set_process(false); all.append(r); return r
func people(r: Node3D, skill := 0.93) -> void:
	var a := Officer.new(); a.race = r.race; var b: RefCounted = load("res://mind.gd").new(); b.race = r.race; b.skill = skill; r.race.me.assist = 0.94; r.race.them.assist = 0.94
	r.pair.robots = [func(c: RefCounted, dt: float) -> Dictionary: var w := a.cop(c, dt); w.call = int(r.race.duo.t * 60.0) == 1500; return w, func(c: RefCounted, dt: float) -> Dictionary: return b.rival(c, dt)]
func sane(c: RefCounted, g: Node3D) -> bool: var w: Vector2 = g.road.room(c.s, c.d); return is_finite(c.s) and is_finite(c.d) and is_finite(c.v) and is_finite(c.y) and c.v < 125.0 and (c.wrecked > 0.0 or c.d > w.x - 1.6 and c.d < w.y + 1.6)
func couch(track: String) -> void:          # SEED also says how good the one is who runs
	var r := ring(); r.track = track; var p: RefCounted = r.pair; p.dress(); p.settle(); var said := {}; var crazy := 0; var near := 999.0
	for match_ in [int(OS.get_environment("MATCH"))]:
		p.first = match_; p.set_out(); ok(r.mode == "race" and r.kind == "pursuit" and p.views.size() == 2, "it does not start"); var g: Node3D
		for run in 2:
			ok(p.run == run, "round %d is %d" % [run, p.run]); g = r.race; people(r, 0.93 - 0.35 * float(match_)); g.told.connect(func(w: String, _m: Variant) -> void: said[w] = said.get(w, 0) + 1); ok(g.duo.gap() > 40.0, "the runner starts %.0f m ahead" % g.duo.gap()); ok(p.views[0].c == (g.me if p.badge() == 0 else g.them), "the first player looks at the wrong car"); var t := 0.0; near = 999.0; var before: float = g.them.total; var wrecks := 0
			while r.race == g and r.mode == "race" and t < 150.0:
				t += 1.0 / 60.0; r._process(1.0 / 60.0); if int(t * 60.0) % 60 == 0: await process_frame          # what the engine keeps for the end of a frame would pile up
				if not is_instance_valid(g) or r.race != g: break
				near = minf(near, absf(g.duo.gap())); for c: RefCounted in [g.me, g.them]: if not sane(c, g): crazy += 1; if crazy < 6: print("  lost: %s s %.0f d %.2f v %.1f wrecked %.1f" % [c.who, c.s, c.d, c.v, c.wrecked])
				before = maxf(before, g.them.total) if is_instance_valid(g) else before
			var q: Dictionary = p.runs[1 - p.first if run == 0 else p.first]; print("couch %s round %d: %.0f s, ran %.1f s, %s, away %s, hurt %.2f, nearest %.0f m, %.1f km" % [track, run, t, q.get("secs", -1.0), q.get("why", "?"), q.get("away"), q.get("hurt", -1.0), near, before / 1000.0])
			ok(q.has("secs"), "the round does not end"); ok(before > 300.0, "nobody drives")
		ok(r.mode == "over" and r.menu.name() == "over", "no result (%s %s)" % [r.mode, r.menu.name()]); ok(p.wins[0] + p.wins[1] <= match_ + 1, "wins %s" % [p.wins])
	ok(crazy == 0, "%d times a car was somewhere it cannot be" % crazy); print("couch %s wins %s, %s" % [track, p.wins, said]); ok(root.disable_3d, "both halves are there, but the whole picture is drawn as well"); r.back_now(); ok(not root.disable_3d and p.views.is_empty(), "the split screen stays")
# The two ways to get away: the police car stays where it is, or it never gets hold of anybody.
func away(track: String) -> void:
	var r := ring(); r.track = track; var p: RefCounted = r.pair; p.dress(); p.settle(); p.first = 0; p.set_out()
	for run in 2:
		var g: Node3D = r.race; people(r, 1.0); var t := 0.0
		if run == 0: p.robots[0] = func(_c: RefCounted, _dt: float) -> Dictionary: return NONE.duplicate()
		else:
			var m: RefCounted = load("res://mind.gd").new(); m.race = g; m.skill = 0.9
			p.robots[0] = func(c: RefCounted, dt: float) -> Dictionary: var w: Dictionary = m.rival(c, dt); w.gas = w.gas if g.duo.gap() > 90.0 else 0.0; w.boost = 0; return w
		while r.race == g and r.mode == "race" and t < 160.0:
			t += 1.0 / 60.0; r._process(1.0 / 60.0); if int(t * 60.0) % 60 == 0: await process_frame
			if r.race != g: break
		var q: Dictionary = p.runs[1 - p.first if run == 0 else p.first]; print("away %s round %d: %s" % [track, run, q]); ok(q.get("away", false), "nobody gets away"); ok(q.get("secs", 0.0) > (110.0 if run == 1 else 5.0), "too soon")
# ---- two computers in one: what one says arrives at the other a little later, as text, some of it never
class Line extends RefCounted:
	signal heard(d); signal arrived
	var side := 0; var peer_name := ""; var nickname := ""; var latency := 90; var phase := "room"; var here := "redline"; var link: RefCounted; var post: Array; var test: SceneTree; var sent := 0; var other: RefCounted; var up := true
	func together() -> bool: return up
	func tell(d: Dictionary) -> void: if up: post.append([test.clock + test.trip, other, JSON.stringify(d)]); sent += 1
class Quick extends RefCounted:
	var line: RefCounted
	func send_fast(m: Dictionary) -> void: line.sent += JSON.stringify(m).length() / 100; if randf() > line.test.loss: line.post.append([line.test.clock + line.test.trip * randf_range(0.8, 1.6), line.other, JSON.stringify(m.d)])
func lines() -> Array:
	var a := Line.new(); var b := Line.new(); a.other = b; b.other = a; b.side = 1; a.nickname = "Darius"; b.peer_name = "Darius"; b.nickname = "Knox"; a.peer_name = "Knox"; for l: Line in [a, b]: l.post = post; l.test = self; l.latency = int(trip * 2000.0); l.link = Quick.new(); l.link.line = l
	return [a, b]
func deliver() -> void:
	var due := post.filter(func(m: Array) -> bool: return m[0] <= clock); if due.is_empty(): return
	for m: Array in due: post.erase(m)
	for m: Array in due: if m[1].up: m[1].heard.emit(JSON.parse_string(m[2]))
func both(a: Node3D, b: Node3D, dt := 1.0 / 60.0) -> void: clock += dt; deliver(); a._process(dt); b._process(dt)
func press(r: Node3D, key: String) -> bool:
	for i in r.menu.rows.size(): if r.menu.rows[i].key == key: r.menu.at = i; r.menu.press(); return true
	return false
func meet(track: String) -> Array:
	var a := ring(); var b := ring(); var l := lines(); a.track = track; b.track = "coast"; a.look.car = "vesper"; b.look = {car = "vesper", paint = 4, livery = 1, mark = 2}; for i in 2: var r: Node3D = [a, b][i]; r.online(l[i]); r.lobby()
	for i in 20: both(a, b)
	return [a, b, l]
func wire(track: String) -> void:
	var m := meet(track); var a: Node3D = m[0]; var b: Node3D = m[1]; var P: Array = [a.pair, b.pair]; ok(a.menu.name() == "pair" and b.menu.name() == "pair", "not at the table: %s %s" % [a.menu.name(), b.menu.name()]); ok(b.track == track, "the guest does not see the road"); press(a, "pgo"); for i in 20: both(a, b)
	ok(a.mode == "menu", "it starts before both are ready"); press(b, "pgo"); for i in 30: both(a, b)
	ok(a.mode == "race" and b.mode == "race", "it does not start: %s %s" % [a.mode, b.mode]); if a.mode != "race" or b.mode != "race": return
	var said := [{}, {}]
	for run in 2:
		var g: Node3D = a.race; var h: Node3D = b.race; people(a); people(b); var t := 0.0; ok(g.road.id == h.road.id and g.road.flip == h.road.flip, "two different roads"); ok(g.wire.mine != g.me or h.wire.mine == h.them, "both in the same car"); ok(g.others.all.size() == h.others.all.size() and range(g.others.all.size()).all(func(i: int) -> bool: return g.others.all[i].kind == h.others.all[i].kind), "other people on the road")
		for i in 2: [g, h][i].told.connect(func(w: String, _m: Variant) -> void: said[i][w] = said[i].get(w, 0) + 1)
		var off := {me = [], them = [], van = []}; var crazy := 0; var differ := 0.0; var in_each := 0
		while a.race == g and b.race == h and a.mode == "race" and t < 160.0:
			t += 1.0 / 60.0; both(a, b); if int(t * 60.0) % 60 == 0: await process_frame
			if a.race != g or b.race != h: break
			if g.go < 0.5 or h.go < 0.5: continue
			for q: Array in [["me", g.me, h.me], ["them", g.them, h.them]]:
				off[q[0]].append(Vector2(absf(g.road.gap(q[1].s, q[2].s)), absf(q[1].d - q[2].d)).length()); if (q[1].wrecked > 0.0) != (q[2].wrecked > 0.0): differ += 1.0 / 60.0
			for r: Node3D in [g, h]: for c: RefCounted in [r.me, r.them]: if not sane(c, r): crazy += 1; if crazy < 6: print("  lost: %s %s s %.0f d %.2f v %.1f wrecked %.1f" % ["host" if r == g else "guest", c.who, c.s, c.d, c.v, c.wrecked])
			for r: Node3D in [g, h]: if r.me.wrecked <= 0.0 and r.them.wrecked <= 0.0 and absf(r.road.gap(r.me.s, r.them.s)) < 3.4 and absf(r.me.d - r.them.d) < 1.3 and absf(r.me.y - r.them.y) < 1.0 and r.me.ghost <= 0.0 and r.them.ghost <= 0.0: in_each += 1
			if int(t * 60.0) % 30 == 0: for i in g.others.all.size(): var x: Dictionary = g.others.all[i]; var y: Dictionary = h.others.all[i]; if x.gone <= 0.0 and y.gone <= 0.0: off.van.append(absf(g.road.gap(x.s, y.s)))
		var mid := {}; for k: String in off: off[k].sort(); mid[k] = "%.1f/%.1f" % [off[k][off[k].size() / 2], off[k][int(off[k].size() * 0.95)]] if off[k].size() > 4 else "?"
		var x: Dictionary = P[0].runs[1 - P[0].first if run == 0 else P[0].first]; var y: Dictionary = P[1].runs[1 - P[1].first if run == 0 else P[1].first]; print("wire %s round %d: %.0f s, %s | %s, apart (half/most of the time) %s, one wrecked and the other not %.1f s, in each other %d frames" % [track, run, t, x, y, mid, differ, in_each])
		ok(x.has("secs") and y.has("secs") and x.away == y.away and x.why == y.why and absf(x.secs - y.secs) < 0.2, "they do not agree on how it ended"); ok(crazy == 0, "%d times a car was somewhere it cannot be" % crazy); ok(off.me[off.me.size() / 2] < 4.0 and off.them[off.them.size() / 2] < 4.0, "the cars are not where they are"); ok(off.van.size() < 9 or off.van[off.van.size() / 2] < 4.0, "the traffic is not the same"); ok(differ < 5.0, "wrecked on one side only for %.1f s" % differ); ok(in_each < 40, "in each other for %d frames" % in_each)
		for i in 60: both(a, b)
	ok(a.mode == "over" and b.mode == "over", "no result: %s %s" % [a.mode, b.mode]); ok(P[0].wins == P[1].wins, "two different winners"); print("wire %s wins %s, host %s, guest %s, lines %d and %d hundred letters" % [track, P[0].wins, said[0], said[1], m[2][0].sent, m[2][1].sent])
	a.since = 2.0; b.since = 2.0; var first: int = P[0].first; press(a, "again"); for i in 20: both(a, b)
	ok(a.mode == "over", "once more without asking the other one"); press(b, "again"); for i in 30: both(a, b)
	ok(a.mode == "race" and b.mode == "race" and P[0].first == 1 - first and P[1].first == 1 - first, "once more does not work"); people(a); people(b)
	for i in 400: both(a, b)
	b.pause(); var s: float = b.race.wire.mine.total; for i in 60: both(a, b)
	ok(b.race != null and b.race.wire.mine.total > s, "the pause stops the other one's game"); press(b, "quit"); for i in 30: both(a, b)
	ok(a.mode == "menu" and a.menu.name() == "pair" and P[0].note.contains("stopped"), "nobody says that the other one stopped: %s %s %s" % [a.mode, a.menu.name(), P[0].note])
func flow() -> void:
	var r := ring(); var m: RefCounted = r.menu; m.open("main"); ok(press(r, "police") and press(r, "couch") and m.name() == "pair", "no way to the table"); var p: RefCounted = r.pair; ok(p.seats[0] != p.seats[1], "both with the same hands"); var was: Array = p.seats.duplicate(); m.at = 1; m.press(); ok(p.seats[0] != p.seats[1], "both with the same hands after changing: %s from %s" % [p.seats, was])
	m.at = 3; m.press(); ok(m.name() == "rides", "no cars to choose"); m.at = 5; var id: String = m.rows[5].id; m.press(); ok(m.name() == "pair" and p.looks[1].car == id, "the car is not taken"); press(r, "proad"); ok(m.name() == "tracks", "no roads"); m.at = 2; m.press(); ok(m.name() == "pair" and r.track == m.TRACKS[2][0], "the road is not taken"); var f: int = p.first; press(r, "pfirst"); ok(p.first == 1 - f, "the badge does not change hands")
	press(r, "pgo"); ok(r.mode == "race" and r.kind == "pursuit" and r.race.me != null and r.race.them != null, "it does not start"); for i in 60: r._process(1.0 / 60.0)
	r.pause(); ok(m.name() == "pause", "no pause"); press(r, "change"); ok(r.mode == "menu" and m.name() == "pair" and p.views.is_empty(), "no way back to the table"); m.back(); m.back(); ok(m.name() == "main", "no way back: %s" % m.name()); m.open("main"); press(r, "police"); press(r, "hunt"); ok(m.name() == "tracks" and m.kind == "hunt", "the patrol is gone"); m.at = 0; m.press(); m.press(); ok(r.kind == "hunt" and r.mode == "race", "the patrol does not start"); r.back_now()
	press(r, "roam"); m.at = 0; m.press(); ok(r.kind == "roam", "free roam does not start"); r.back_now(); press(r, "police"); press(r, "net"); ok(m.name() == "net" and m.rows.size() == 1, "online without the launcher: %d rows" % m.rows.size()); m.press(); ok(m.name() == "police", "no way back from there")
	# with the launcher
	var asked := []; var net := {me = "Darius", code = "ABC-123", online = true, known = false, can = true, how = "", word = "", blocked = "", lobbies = [{n = 3, name = "Somebody\nWith a very long name that never ends", line = ""}], friends = [{id = "f1", name = "Knox", on = true, asked = false, inside = false, line = ""}, {id = "f2", name = "Cass", on = false, asked = false, inside = false, line = ""}], asks = [{kind = "knock", id = "f1", name = "Knox"}], party = []}
	var act_ := func(w: String, a: Variant) -> void:
		asked.append([w, a])
		if w == "known": net.known = true
		if w in ["look", "quick", "host"]: net.how = w
		if w == "stop": net.how = ""
	r.launcher = {net = func() -> Dictionary: return net.duplicate(true), act = act_, party = func() -> Dictionary: return {}, stay = func() -> void: asked.append(["stay", null])}
	press(r, "net"); for k: String in ["ask", "quick", "look", "host", "mates"]: ok(m.rows.any(func(q: Dictionary) -> bool: return q.key == k), "online: no " + k)
	press(r, "ask"); ok(asked[-1][0] == "yes", "a yes is not passed on"); press(r, "quick"); ok(m.name() == "stranger", "no word about strangers"); press(r, "known"); ok(m.name() == "net" and asked[-1][0] == "quick" and net.how == "quick", "quick play does not begin: %s %s" % [m.name(), asked[-1]]); press(r, "look"); ok(m.name() == "lobbies", "no lobbies"); press(r, "lobby"); ok(asked[-1] == ["join", 3], "cannot join"); m.back(); ok(asked[-1][0] == "stop" and m.name() == "net", "the search goes on"); net.party = [{name = "Knox", line = ""}]; r.pair.look(); r.pair.refill(); press(r, "off"); ok(asked[-1][0] == "leave", "no way out of the party: %s" % [asked[-1]]); press(r, "mates"); m.at = 0; m.press(); ok(asked[-1] == ["invite", "f1"], "nobody is invited: %s at %d in %s" % [asked[-1], m.at, m.rows]); m.back(); m.back()
	r.waiting(true); ok(m.name() == "net", "no page to wait on"); m.back(); ok(asked[-1][0] == "stay", "whoever does not want to wait still waits")
	# somebody leaves
	r.launcher = {}; var q := meet("neon"); var a: Node3D = q[0]; var b: Node3D = q[1]; press(a, "pgo"); press(b, "pgo"); for i in 60: both(a, b)
	ok(a.mode == "race" and b.mode == "race", "no race"); q[2][0].heard.emit({}); for i in 5: both(a, b)
	ok(a.mode == "menu" and a.menu.name() == "pair" and not a.pair.ready, "the other one left the game, and nothing happens: %s %s" % [a.mode, a.menu.name()]); for i in 20: both(a, b)
	ok(b.mode == "menu", "the other side drives on alone"); for r_: Node3D in [a, b]: r_.lobby()
	for i in 20: both(a, b)
	press(a, "pgo"); press(b, "pgo"); for i in 60: both(a, b)
	ok(a.mode == "race" and b.mode == "race", "no second race"); a.online(null); b.online(null); ok(a.mode == "menu" and a.menu.name() == "net" and b.menu.name() == "net", "the room closes, and nothing happens"); for i in 20: both(a, b)
	q = [a, b, lines()]; a.online(q[2][0]); b.online(q[2][1]); a.lobby(); b.lobby(); for i in 20: both(a, b)
	press(a, "pgo"); press(b, "pgo"); for i in 300: both(a, b)
	ok(a.mode == "race" and b.mode == "race", "no third race"); q[2][0].up = false; q[2][1].up = false; for i in 700: both(a, b)
	ok(a.mode == "menu" and b.mode == "menu", "a dead line is not noticed")
# Whatever the other computer sends: nothing breaks, nothing is taken over that cannot be.
func junk() -> void:
	var m := meet("coast"); var a: Node3D = m[0]; var b: Node3D = m[1]; var bits: Array = [null, true, -1, 1e30, NAN, INF, "", "x".repeat(5000), [], {}, [1, 2], {a = 1}, 0.5, 3, "coast", [[1, 2, 3, 4, 5, 6, 7]]]; var L: Array = m[2]
	var fields := {"p": ["car", "paint", "livery", "mark", "ready", "here", "track", "first"], "go": ["run", "first", "track", "spot", "flip", "dice", "n", "cars"], "in": [], "run": [], "q": [], "c": ["n", "a", "b", "t", "v", "w", "y"], "v": ["l"], "h": ["i", "hurt", "m", "w", "v", "y", "was"], "l": ["i", "g", "s", "d", "v"], "b": ["i", "z"], "e": ["i", "z"], "o": ["away", "why", "secs", "hurt"]}
	for i in 1500:
		var k: String = fields.keys().pick_random(); var d := {k = k, r = bits.pick_random()}; for f: String in fields[k]: d[f] = bits.pick_random()
		if not k in ["q"]: L[i % 2].heard.emit(d)
	ok(a.mode == "menu" and b.mode == "menu", "nonsense starts a race"); press(a, "pgo"); press(b, "pgo"); for i in 60: both(a, b)
	ok(a.mode == "race" and b.mode == "race", "no race after the nonsense: %s %s" % [a.mode, b.mode]); if a.mode != "race": return
	people(a); people(b); for i in 500: both(a, b)
	for i in 6000:
		var k: String = ["c", "v", "h", "l", "b", "e", "o", "in", "run", "p", "go"].pick_random(); var d := {k = k, r = a.pair.nth}; for f: String in fields[k]: d[f] = bits.pick_random() if randf() < 0.6 else randi() % 9
		if k == "c" and randf() < 0.7: d.v = range(20).map(func(_i: int) -> Variant: return [NAN, INF, -5e9, 1e9, 0.5, "x", null].pick_random()); d.n = 10000 + i; d.a = 5; d.b = 1; d.t = 5
		if k == "o": d.away = null
		if i % 2 == 0: L[0].heard.emit(d)
		else: L[1].heard.emit(d)
		if i % 20 == 0: both(a, b); if a.race: for r: Node3D in [a.race, b.race]: for c: RefCounted in [r.me, r.them]: if not sane(c, r): ok(false, "nonsense gets into %s: s %s d %s v %s" % [c.who, c.s, c.d, c.v]); return
	ok(a.mode == "race" and b.mode == "race", "nonsense ends the race")
