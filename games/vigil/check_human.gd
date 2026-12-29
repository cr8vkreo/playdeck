extends SceneTree
# How hard is it for a person? Somebody who only knows what can be seen: which movement a foe has begun, a reaction later.
# When it will cut they have learned by watching, roughly. They misjudge, get greedy, panic and run out of breath.
#   BOSS = bellward maren king   TIMES = 10   FROM = 0 (first seed)   EASE = 0 1 2   ARM = sword great spear
#   SKILL = new average good sure    LEVEL = -1 as this one fight gives it, else that much of each strength (0: as you begin)
#   OUT = a file for the numbers   MERGE = such files, with commas: adds them up and plays nothing   SAY = 1 every attack
const REACT := 0.30
const REACT_SD := 0.06
const PEOPLE := {
	# bias: how far off a learned timing is, and wobble: how unsteady the thumb. wrong: blows misjudged. mix: takes one movement
	# for another that begins the same. panic: rolls at once. greed: one more blow. guard: hides behind a shield instead.
	new = {bias = 0.12, wobble = 0.07, wrong = 0.33, mix = 0.5, panic = 0.18, greed = 0.35, guard = 0.35, spare = 8.0, low = 0.35, bold = 1.0, learn = 0.25},
	average = {bias = 0.05, wobble = 0.05, wrong = 0.20, mix = 0.25, panic = 0.08, greed = 0.22, guard = 0.25, spare = 24.0, low = 0.45, bold = 0.7, learn = 0.35},
	# never wrong and never greedy, only the reaction is left. No person: it shows what the fight allows, and that a loss is not this player's clumsiness.
	sure = {bias = 0.0, wobble = 0.0, wrong = 0.0, mix = 0.0, panic = 0.0, greed = 0.0, guard = 0.0, spare = 35.0, low = 0.55, bold = 0.5, learn = 1.0},
	good = {bias = 0.025, wobble = 0.035, wrong = 0.10, mix = 0.12, panic = 0.03, greed = 0.12, guard = 0.15, spare = 32.0, low = 0.55, bold = 0.6, learn = 0.5},
}
const REACH := {sword = 1.35, great = 1.75, spear = 2.1}
var ring: Node
var play: Node
var me := Person.new()
var facts := {}                      # movement -> what it really does: {clip, cuts, waves, shots, long}. Only seen by watching it.
var live := false                    # me at the controls
var sum := {}
func _initialize() -> void: go.call_deferred()
static func env(k: String, d: String) -> String: return OS.get_environment(k) if OS.has_environment(k) and OS.get_environment(k) != "" else d
static func none() -> Dictionary: return {move = Vector2.ZERO, look = Vector2.ZERO, turn = 0.0, run = false, light = false, heavy = false, lock = false, heal = false, swap = false, use = false, roll = false, guard = false, heavy_down = false, mouse = Vector2.ZERO}
func go() -> void:
	if env("MERGE", "") != "":
		for p: String in env("MERGE", "").split(",", false): add(JSON.parse_string(FileAccess.get_file_as_string(p)))
		tell()
		quit()
		return
	await fresh()
	var id := env("BOSS", "bellward")
	var arm := env("ARM", "sword")
	var skill := env("SKILL", "average")
	var ease_ := int(env("EASE", "1"))
	var level := int(env("LEVEL", "0"))
	sum = {boss = id, arm = arm, skill = skill, ease = ease_, level = level, fights = [], hits = {}, moves = {}, facts = {}}
	await watch(id, ease_)
	sum.facts = facts
	for i in int(env("TIMES", "10")): await one(id, arm, skill, ease_, level, int(env("FROM", "0")) + i)
	if env("OUT", "") != "":
		var f := FileAccess.open(env("OUT", ""), FileAccess.WRITE)
		f.store_string(JSON.stringify(sum))
		f.close()
	tell()
	quit()
# A new night for every fight, so that a seed gives the same fight whatever was played before it.
func fresh() -> void:
	live = false
	if ring:
		ring.queue_free()
		await process_frame
	seed(1)
	ring = load("res://Ring.tscn").instantiate()
	ring.launcher = {}
	root.add_child(ring)
	ring.pads.hands = func(dt: float) -> Dictionary: return me.hands(dt) if live else none()
	play = ring.play
	await process_frame
# ---- watching: every movement once in each half of the fight, from a place where it cannot hurt
func watch(id: String, ease_: int) -> void:
	ring.set_.ease = ease_
	var names := {}
	for phase in [1, 2]:
		ring.fight(id)
		play.luck.seed = 5
		var b: Node3D = play.boss
		play.hush = 0.0
		b.awake = true
		var list: Array = (b.k.moves if phase == 1 else b.k.get("more", b.k.moves)).map(func(m: Array) -> String: return m[0])
		if phase == 2 and b.k.has("turn") and not b.k.turn in list: list.append(b.k.turn)
		for n: String in list:
			b.back_home()
			b.awake = true
			b.phase = phase
			b.wait = 99.0
			var mid: Vector3 = play.v(play.arena.mid)
			b.position = mid
			var d: Dictionary = b.Moves.FOE[n]
			play.you.position = mid + Vector3(0, 0, clampf((float(d.get("near", 0.0)) + float(d.get("far", 6.0))) * 0.5, 3.0, 9.0))
			b.yaw = b.turned(play.you.position - b.position)
			play.waves.clear(); play.lines.clear()
			for s: Dictionary in play.shots: s.life = 0.0
			await process_frame
			b.attack(n)
			var s := {clip = b.fig.clip, cuts = [], ends = [], waves = [], shots = [], long = 0.0, name = n}
			var was := false
			var t0: float = play.time
			for f in 600:
				play.you.state = "kneel"
				play.you.hp = play.you.hp_max
				await process_frame
				var t: float = play.time - t0
				if b.state != "act" or b.move_name != n: break
				var on := cutting(b)
				if on and not was: s.cuts.append(t)
				if was and not on: s.ends.append(t)
				was = on
				for q: Dictionary in play.waves + play.lines: if not q.has("known"): q.known = true; s.waves.append(t)
				for q: Dictionary in play.shots: if not q.has("known"): q.known = true; s.shots.append(t)
				s.long = t
			while s.ends.size() < s.cuts.size(): s.ends.append(s.long)
			names[n + ("" if phase == 1 else "|2")] = s
	facts = names
static func cutting(b: Node3D) -> bool:
	if b.state != "act": return false
	for h: Array in b.move.get("hits", []): if b.mt >= h[0] and b.mt <= h[1]: return true
	return false
# ---- one fight
func one(id: String, arm: String, skill: String, ease_: int, level: int, n: int) -> void:
	await fresh()
	seed(1000 + n)
	ring.set_.ease = ease_
	ring.fight(id)
	play.luck.seed = 5000 + n
	var y: Node3D = play.you
	if level >= 0:
		for k: String in y.level: y.level[k] = level
		if level == 0: y.shards = 0; y.flasks_max = 3
		y.flasks = y.flasks_max
		y.figures()
		y.hp = y.hp_max
		y.wind = y.wind_max
	y.equip(arm)
	var b: Node3D = play.boss
	me = Person.new()
	me.setup(play, b, PEOPLE[skill], facts, n, float(REACH.get(arm, 1.35)))
	live = true
	var t := 0.0
	while t < 300.0 and y.alive() and b.alive():
		await process_frame
		t += 1.0 / 60.0
	await process_frame
	me.look()
	live = false
	var r := {seed = n, won = not b.alive(), time = play.trial_t, left = maxf(0.0, b.hp) / b.hp_max, hp = maxf(0.0, y.hp), hits = me.hits, blocks = me.blocks, killer = me.killer if not y.alive() else "", flasks = y.flasks, rolls = me.rolls, late = t >= 300.0, swings = me.swings, met = me.met, twice = me.twice, phase = b.phase}
	sum.fights.append(r)
	for h: Array in me.took:
		if not sum.hits.has(h[0]): sum.hits[h[0]] = []
		sum.hits[h[0]].append([h[1], h[2], h[3]])
	for m: String in me.seen:
		if not sum.moves.has(m): sum.moves[m] = {n = 0, warn = [], gaps = [], open = [], next = [], ring = []}
		for k: String in sum.moves[m]:
			if k == "n": sum.moves[m].n += me.seen[m].n
			else: sum.moves[m][k].append_array(me.seen[m][k])
	print("  seed %2d %-4s %3.0f s, foe has %2.0f%% left (half %d), hit %d times, blocked %d, %s" % [n, "won" if r.won else "time" if r.late else "lost", r.time, r.left * 100.0, r.phase, r.hits, r.blocks, "fell to " + r.killer if r.killer != "" else "%.0f health and %d flasks left" % [r.hp, r.flasks]])
# ---- what came out
func add(s: Dictionary) -> void:
	if sum.is_empty():
		sum = s
		return
	sum.fights.append_array(s.fights)
	for k: String in s.hits: sum.hits[k] = sum.hits.get(k, []) + s.hits[k]
	for m: String in s.moves:
		if not sum.moves.has(m): sum.moves[m] = s.moves[m]
		else: for k: String in s.moves[m]: sum.moves[m][k] += s.moves[m][k]
static func mid(a: Array) -> float:
	if a.is_empty(): return NAN
	var b := a.duplicate()
	b.sort()
	return b[b.size() / 2]
static func least(a: Array) -> float: return a.min() if not a.is_empty() else NAN
static func num(v: float) -> String: return "  - " if is_nan(v) else "%4.2f" % v
func tell() -> void:
	var f: Array = sum.fights
	var won := f.filter(func(r: Dictionary) -> bool: return r.won)
	var lost := f.filter(func(r: Dictionary) -> bool: return not r.won)
	var time := func(l: Array) -> Array: return l.map(func(r: Dictionary) -> float: return r.time)
	var mean := func(l: Array, k: String) -> float: return l.reduce(func(a: float, r: Dictionary) -> float: return a + float(r[k]), 0.0) / maxf(1.0, l.size())
	print("HUMAN %s, %s, %s player, ease %d, level %d" % [sum.boss, sum.arm, sum.skill, sum.ease, sum.level])
	print("  won %d of %d (%.0f%%). Time when won %s s (%s to %s), when lost %s s. Foe's health left when lost: %.0f%%, reached the second half in %d fights" % [won.size(), f.size(), 100.0 * won.size() / maxf(1, f.size()), num(mid(time.call(won))), num(least(time.call(won))), num(time.call(won).max() if won.size() else NAN), num(mid(time.call(lost))), 100.0 * mean.call(lost, "left"), f.filter(func(r: Dictionary) -> bool: return int(r.phase) == 2).size()])
	print("  a fight: hit %.1f times, blocked %.1f, rolled %.1f, swung %.1f, met %.1f cuts and rings; %.1f flasks unused when lost; %d fights ran out of time" % [mean.call(f, "hits"), mean.call(f, "blocks"), mean.call(f, "rolls"), mean.call(f, "swings"), mean.call(f, "met"), mean.call(lost, "flasks"), f.filter(func(r: Dictionary) -> bool: return r.late).size()])
	var by := {}
	for r: Dictionary in f: if r.killer != "": by[r.killer] = by.get(r.killer, 0) + 1
	print("  fell to: ", by)
	print("  attacks whose blow and its own ring both hurt: %.0f in %d fights" % [mean.call(f, "twice") * f.size(), f.size()])
	print("  what hurt, unguarded: movement, times, health it takes, how many such blows 100 health survives")
	var keys: Array = sum.hits.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return sum.hits[a].size() > sum.hits[b].size())
	for k: String in keys:
		var open: Array = sum.hits[k].filter(func(h: Array) -> bool: return not h[1])
		var whole: Array = open.filter(func(h: Array) -> bool: return not h[2]).map(func(h: Array) -> float: return h[0])          # the last one is cut short by the end
		var shut: Array = sum.hits[k].filter(func(h: Array) -> bool: return h[1]).map(func(h: Array) -> float: return h[0])
		var d := mid(whole)
		print("    %-22s %3d  %s  %s%s" % [k, open.size(), "%.0f" % d if not is_nan(d) else "?", str(ceili(100.0 / d) - 1) if d > 0.0 else "?", "   (guarded %d, %.0f)" % [shut.size(), mid(shut)] if shut.size() else ""])
	var all: Array = []
	for k: String in keys: for h: Array in sum.hits[k]: if not h[1] and not h[2]: all.append(h[0])
	if all.size(): print("    all: average %.0f, so %d ordinary blows survived with 100 health" % [all.reduce(func(a: float, b: float) -> float: return a + b, 0.0) / all.size(), ceili(100.0 / mid(all)) - 1])
	print("  seconds, at the least / in the middle")
	print("    movement             seen  warning before the cut   gap inside a combo   after it, until he moves again   until his next cut")
	var opens: Array = []
	var warns: Array = []
	var nexts: Array = []
	for m: String in sum.moves:
		var q: Dictionary = sum.moves[m]
		opens.append_array(q.open)
		warns.append_array(q.warn)
		nexts.append_array(q.next)
		print("    %-20s %4d       %s / %s              %s               %s / %s                   %s / %s%s" % [m, q.n, num(least(q.warn)), num(mid(q.warn)), num(least(q.gaps)), num(least(q.next)), num(mid(q.next)), num(least(q.open)), num(mid(q.open)), "   ring seen %s s before it hits" % num(least(q.ring)) if q.ring.size() else ""])
	print("  each movement by itself (|2: second half): cuts at, rings and shots at, over at")
	for m: String in sum.facts: print("    %-20s %s  %s  %.2f" % [m, " ".join(sum.facts[m].cuts.map(func(x: float) -> String: return num(x))), " ".join((sum.facts[m].waves + sum.facts[m].shots).map(func(x: float) -> String: return num(x) + "*")), sum.facts[m].long])
	if opens.size(): print("  openings: %d. Until he moves again %.2f / %.2f, %d%% last 1.5 s or longer; until the next cut %.2f / %.2f. Shortest warning %.2f s" % [opens.size(), least(nexts), mid(nexts), 100 * nexts.filter(func(o: float) -> bool: return o >= 1.5).size() / maxi(1, nexts.size()), least(opens), mid(opens), least(warns)])
# ---- the person ------------------------------------------------------------------------------------------------------
class Person extends RefCounted:
	var play: Node
	var foe: Node3D
	var p := {}
	var luck := RandomNumberGenerator.new()
	var facts := {}
	var know := {}                       # movement -> {cuts, waves, shots, open, n}: what I believe
	var reach := 1.35
	var now := 0.0
	# what happened, for the numbers
	var hits := 0
	var blocks := 0
	var rolls := 0
	var swings := 0
	var met := 0                         # cuts, rings and shots that came
	var killer := "?"
	var took: Array = []
	var seen := {}
	var hp := 0.0
	var rings: Array = []                # every ring and fire line I have seen
	var shots: Array = []
	var twice := 0                       # attacks whose blow and ring both hurt
	# what is going on out there, noticed at once by the books, by me only after a reaction
	var was_st := 0.0
	var was_act := false
	var was_name := ""
	var was_cut := false
	var a := {}                          # the attack that runs, or ran last
	var free_from := -1.0                # last cut of the last attack (game time), for the openings
	var free_name := ""
	var broken := false                  # staggered or changed in between: not an opening he gave
	# what I am up to
	var dangers: Array = []
	var plan := "wait"                   # wait, go, heal
	var left := 0                        # blows I still mean to give
	var heavy := false
	var spare := 20.0
	var next_press := 0.0
	var rolled := -9.0                   # when I last rolled
	var roll_until := -1.0               # I keep pressing it until then
	var rolls_then := 0
	var way := Vector3.ZERO
	var side := 1.0
	var side_t := 0.0
	var guard_to := -1.0
	var wake_up := -1.0                  # just been hit: maybe rolls blindly
	var last_state := ""
	var last_blow := ""
	var last_mt := 0.0
	var tail: Array = []                 # the eye follows with a small delay: [time, distance, place]
	func setup(g: Node, f: Node3D, who: Dictionary, what: Dictionary, n: int, r: float) -> void:
		play = g
		foe = f
		p = who
		facts = what
		reach = r
		luck.seed = 77 + n * 13
		hp = play.you.hp
		for m: String in what:
			if m.ends_with("|2") and what.has(m.trim_suffix("|2")): continue
			var late := m.ends_with("|2")                     # only seen by those who got that far: known half as well
			var off := luck.randfn(0.0, float(p.bias) * (2.0 if late else 1.0))
			var q: Dictionary = what[m]
			var last: float = q.ends[-1] if q.ends.size() else q.waves[-1] if q.waves.size() else q.shots[-1] if q.shots.size() else 0.0
			know[m.trim_suffix("|2")] = {cuts = q.cuts.map(func(x: float) -> float: return x + off), waves = q.waves.map(func(x: float) -> float: return x + off), shots = q.shots.duplicate(), open = maxf(0.3, float(q.long) - last + luck.randfn(0.5, 0.2)), clip = q.clip}
	func book(m: String) -> Dictionary:
		if not seen.has(m): seen[m] = {n = 0, warn = [], gaps = [], open = [], next = [], ring = []}
		return seen[m]
	func react() -> float: return clampf(luck.randfn(REACT, REACT_SD), 0.16, 0.55)
	# What can be seen, every picture.
	func look() -> void:
		var y: Node3D = play.you
		var act: bool = foe.state == "act"
		if foe.opened or foe.state in ["open", "pierced"]: broken = true
		if act and (not was_act or foe.move_name != was_name or foe.st < was_st - 0.001): begins()
		var on: bool = act and load("res://check_human.gd").cutting(foe)
		if on and not was_cut: cuts()
		if was_cut and not on:
			free_from = play.time
			free_name = a.get("name", "")
			a.ended = now
			a.gend = play.time
		if was_act and not act and not a.is_empty(): a.over = true
		was_act = act
		was_name = foe.move_name
		was_st = foe.st
		was_cut = on
		for w: Dictionary in play.waves + play.lines:
			if not w.has("src"):
				rings.append(w)
				w.src = a.get("name", "?") + (" ring" if w.has("r") else " fire line")
				w.born = play.time
				w.eye = now + react()
				w.sure = luck.randf() >= float(p.wrong)
				w.wobble = luck.randfn(1.0, 0.12)
				if w.has("r") and dangers.size():             # the one I waited for: now I go by what I see
					for d: Dictionary in dangers: if d.kind == "wave" and not d.done and not d.has("eye"): d.eye = w; break
				danger_made(w.src)
		for w: Dictionary in rings:
			if w.hit and not w.has("told"):
				w.told = true
				book(a.get("name", "?")).ring.append(play.time - w.born)
		for s: Dictionary in play.shots: if not s.has("src"):
			s.src = a.get("name", "?") + " shot"
			shots.append(s)
			s.eye = now + react()
			s.sure = luck.randf() >= float(p.wrong)
			danger_made(s.src)
		# What it cost me.
		if y.hp < hp - 0.01:
			var why := "?"
			for w: Dictionary in rings: if w.hit and not w.has("paid"): w.paid = true; why = w.src
			if why == "?" and act: for k: Variant in foe.done: if k is Array and k[1] == y and not a.get("paid", {}).has(k): a.paid[k] = true; why = a.get("name", "?") + ("" if a.cuts < 2 else " %d" % a.cuts)
			for s: Dictionary in shots: if why == "?" and s.life <= 0.0 and not s.has("paid") and s.at.distance_to(y.chest()) < 1.6: s.paid = true; why = s.src
			if not y.alive() and play.last_fall == "sea": why = "the sea"
			if why == "?": why = a.get("name", "?") + " (?)"
			var kept: bool = y.alive() and y.state == "stand" or y.state == "open" and y.guard_down
			took.append([hp - y.hp, kept, not y.alive()])
			took[-1].push_front(why)
			if kept: blocks += 1
			else:
				hits += 1
				a.hurt = a.get("hurt", {})
				a.hurt[" ring" in why] = true
				if a.hurt.size() == 2 and not a.has("twice"): a.twice = true; twice += 1
				wake_up = now + react()
			killer = why
		hp = y.hp
		if y.state == "roll" and last_state != "roll": rolls += 1
		if y.state == "act" and (last_state != "act" or y.move_name != last_blow or y.mt < last_mt):
			swings += 1
			left -= 1
		last_state = y.state
		last_blow = y.move_name
		last_mt = y.mt
		tail.append([now, foe.far(), foe.position])
		while tail.size() > 1 and tail[0][0] < now - 0.15: tail.pop_front()
	func danger_made(_what: String) -> void:                  # a ring or a shot ends the opening as well
		met += 1
		if a.is_empty(): return
		a.shot = true
		if a.cuts == 0 and not a.warned:
			a.warned = true
			book(a.name).warn.append(play.time - a.g0)
			opened_until()
		free_from = play.time
		free_name = a.name
		a.ended = now
	func opened_until() -> void:
		if free_from >= 0.0 and free_name != "" and free_name != "used":
			if not broken: book(free_name).open.append(play.time - free_from)
			broken = false
			free_name = "used"
	func begins() -> void:
		var n: String = foe.move_name
		if free_name != "" and free_name != "used" and not broken:
			book(free_name).next.append(play.time - free_from)
			if know.has(free_name): know[free_name].open = lerpf(know[free_name].open, play.time - free_from, float(p.learn))
		a = {name = n, t0 = now, g0 = play.time, cuts = 0, warned = false, paid = {}, seen = now + react(), known = false, over = false, ended = -1.0, last = -1.0, clip = foe.fig.clip, again = -1.0, greedy = luck.randf() < float(p.greed)}
		book(n).n += 1
		# One that begins just the same may be taken for the other.
		a.as = n
		var like: Array = know.keys().filter(func(k: String) -> bool: return k != n and know[k].clip == a.clip)
		if like.size() and luck.randf() < float(p.mix): a.as = like[luck.randi() % like.size()]
	func cuts() -> void:
		met += 1
		if a.is_empty(): return
		if a.cuts == 0 and not a.warned:
			a.warned = true
			book(a.name).warn.append(play.time - a.g0)
			opened_until()
		elif a.cuts > 0 and a.has("gend"): book(a.name).gaps.append(play.time - a.gend)
		# Now I have seen when it really comes.
		if know.has(a.name) and a.cuts < know[a.name].cuts.size():
			var c: Array = know[a.name].cuts
			c[a.cuts] = lerpf(c[a.cuts], now - a.t0, float(p.learn))
		a.cuts += 1
		a.last = now
		if a.as != a.name and a.again < 0.0 and know.has(a.name): a.again = now + react()       # that was the other one
	# What I expect, once I have noticed that something comes.
	func expect(from := 0) -> void:
		dangers.clear()
		var k: Dictionary = know.get(a.as, {cuts = [0.9 + luck.randfn(0.0, 0.25)], waves = [], shots = [], open = 0.8})
		for i in range(from, k.cuts.size()): dangers.append(danger(a.t0 + float(k.cuts[i]), "cut"))
		for w: float in k.waves: if a.t0 + w > now: dangers.append(danger(a.t0 + w, "wave"))
	func danger(t: float, kind: String) -> Dictionary:
		var d := {t = t + luck.randfn(0.0, float(p.wobble)), kind = kind, done = false}
		if luck.randf() < float(p.wrong):                    # misjudged: much too early, too late, or "that will not reach me"
			var r := luck.randf()
			if r < 0.4: d.t -= luck.randf_range(0.25, 0.45)
			elif r < 0.75: d.t += luck.randf_range(0.15, 0.32)
			else: d.done = true
		return d
	# ---- the thumbs
	func toward(d: Vector3) -> Vector2:
		var l := Basis(Vector3.UP, -play.cam.yaw) * Vector3(d.x, 0, d.z).normalized()
		return Vector2(l.x, -l.z)
	func hands(dt: float) -> Dictionary:
		now += dt
		look()
		var o: Dictionary = load("res://check_human.gd").none()
		var y: Node3D = play.you
		if not y.alive() or not foe.alive(): return o
		if y.lock != foe and now > 0.7 and now > next_press and foe.awake and foe.hidden <= 0.0:
			o.lock = true
			next_press = now + 0.5
			return o
		var d: Vector3 = tail[0][2] - y.position
		d.y = 0.0
		var far: float = tail[0][1]
		var closing: float = (tail[0][1] - tail[-1][1]) / 0.15
		side_t -= dt
		if side_t <= 0.0:
			side_t = luck.randf_range(1.2, 3.5)
			side = 1.0 if luck.randf() < 0.5 else -1.0
		if not a.is_empty() and not a.known and now >= a.seen:
			a.known = true
			expect()
			var k: Dictionary = know.get(a.as, {})
			if luck.randf() < float(p.panic) and far < 7.0: press_roll(d)
			elif y.Moves.ARMS[y.arm].left != "" and y.wind > 35.0 and luck.randf() < float(p.guard) and not k.is_empty(): guard_to = a.t0 + (float(k.cuts[-1]) if k.cuts.size() else float(k.waves[-1]) + 0.4 if k.waves.size() else 0.0) + 0.45
			if plan == "go" and not a.greedy: left = 0
		if not a.is_empty() and a.again >= 0.0 and now >= a.again:
			a.again = -1.0
			a.as = a.name
			expect(a.cuts)
		if y.state != last_state and y.state in ["hurt", "down"]: left = 0
		if wake_up >= 0.0 and now >= wake_up and y.state in ["hurt", "down", "stand"]:
			wake_up = -1.0
			left = 0
			if luck.randf() < 0.3 + float(p.panic): press_roll(d)
		defend(y, d, far, closing)
		if now < roll_until:
			if rolls > rolls_then: roll_until = -1.0               # here it is
			else:
				o.move = toward(way) if way != Vector3.ZERO else Vector2.ZERO
				if now >= next_press:
					o.roll = true
					next_press = now + 0.13
				return o
		if y.state == "roll":                                 # the stick stays where it was
			o.move = toward(way) if way != Vector3.ZERO else Vector2.ZERO
			return o
		if now < guard_to and y.wind > 4.0:
			o.guard = true
			return o
		if foe.hidden > 0.0:                                  # gone: keep moving
			o.move = toward(firm(d.cross(Vector3.UP) * side, 1.2))
			return o
		var comes: bool = not a.is_empty() and a.known and not a.over and dangers.any(func(q: Dictionary) -> bool: return not q.done and q.t > now - 0.1)
		if foe.opened and foe.state == "open" and foe.st > 0.35: return deep(o, y, d)
		# Drinking, when it looks safe.
		var hurt: bool = y.hp < y.hp_max * float(p.low) and y.flasks > 0
		if y.state == "drink": return o
		if hurt and not comes and left <= 0:
			if y.state == "stand" and (far > 4.5 or opening() > 0.6) and now >= next_press:
				o.heal = true
				next_press = now + 0.4
				return o
			o.move = toward(firm(-d + d.cross(Vector3.UP) * side * 0.4, 1.6))
			o.run = y.wind > 25.0
			return o
		# Hitting back.
		if left <= 0 and y.state != "act": choose(y, far, dt, comes)
		if left > 0:
			if far > reach and y.state != "act":
				o.move = toward(d)
				o.run = far > 6.0 and y.wind > 40.0
				if now > give_up: left = 0
			elif y.wind <= 0.0: left = 0
			elif now >= next_press and (y.state == "stand" or y.state == "act" and y.mt > float(y.move.next) - 0.25):
				o.heavy = heavy
				o.heavy_down = heavy
				o.light = not heavy
				next_press = now + luck.randf_range(0.16, 0.26)
			return o
		# Waiting for him: near enough, going round.
		var want := Vector3.ZERO
		if comes: want = d.cross(Vector3.UP) * side + (-d if far < 3.0 else Vector3.ZERO)
		elif far > 3.4: want = d
		elif far < 1.9: want = -d + d.cross(Vector3.UP) * side
		else: want = d.cross(Vector3.UP) * side
		o.move = toward(firm(want, 1.2)) * (1.0 if far > 4.5 or comes else 0.65)
		o.run = far > 8.0 and y.wind > 50.0 and not comes
		return o
	var give_up := 0.0
	# How long he will leave me alone from now, as I believe.
	func opening() -> float:
		if a.is_empty() or not a.known or a.ended < 0.0: return 0.0
		if a.cuts < int(know.get(a.as, {cuts = []}).cuts.size()) and not a.over: return 0.0
		if now < a.ended + 0.18: return 0.0
		return maxf(0.0, a.ended + float(know.get(a.as, {open = 0.7}).open) - now)
	func choose(y: Node3D, far: float, dt: float, comes: bool) -> void:
		if comes or y.state != "stand": return
		if y.wind < spare: return
		var free_ := opening()
		var one := {sword = 0.42, great = 0.75, spear = 0.40}.get(y.arm, 0.45) as float
		if free_ > 0.35 and far < 5.0 and not a.has("used"):
			a.used = true
			left = clampi(int((free_ - maxf(0.0, far - reach) / 4.0) / one), 1, 3)
			heavy = free_ > 1.0 and luck.randf() < 0.25
			if heavy: left = 1
			if a.greedy: left += 1
		elif free_ <= 0.35 and (a.is_empty() or a.over) and far < reach + 1.6 and luck.randf() < float(p.bold) * dt:       # he only stands there
			left = 1 + (1 if luck.randf() < float(p.greed) else 0)
			heavy = false
		if left > 0:
			give_up = now + 1.3
			spare = maxf(2.0, luck.randfn(float(p.spare), 10.0))
	func deep(o: Dictionary, y: Node3D, d: Vector3) -> Dictionary:
		if foe.far() > 0.7: o.move = toward(d)
		elif now >= next_press and y.wind > 0.0:
			o.light = true
			next_press = now + 0.28
		return o
	# People see where the ground ends.
	func drops(w: Vector3, far: float) -> bool:
		var y: Node3D = play.you
		for g: float in [0.35, 0.7, 1.0]:
			var q: Vector3 = y.position + w * far * g
			if play.land.ground(q.x, q.z, y.position.y + 0.3) < y.position.y - 1.2: return true
		return false
	func firm(w: Vector3, far: float) -> Vector3:
		if w.length_squared() < 0.01: return w
		w = w.normalized()
		for turn: float in [0.0, 0.8, -0.8, 1.6, -1.6, 2.4, -2.4, PI]: if not drops(w.rotated(Vector3.UP, turn), far): return w.rotated(Vector3.UP, turn)
		return w
	func press_roll(d: Vector3) -> void:
		var r := luck.randf()
		way = d.cross(Vector3.UP) * side if r < 0.45 else d if r < 0.80 else -d
		way = firm(way, 5.0)
		roll_until = now + 0.34
		rolls_then = rolls
		rolled = now
		left = 0
	func defend(y: Node3D, d: Vector3, far: float, closing: float) -> void:
		const LEAD := 0.15
		for q: Dictionary in dangers:
			if q.done: continue
			var t: float = q.t
			if q.has("eye"):
				if q.eye.hit: q.done = true
				if now >= q.eye.eye: t = now + arrive(q.eye, y) * float(q.eye.wobble)
				else: t += maxf(0.0, far - 0.6) / 9.5       # not taken in yet: by feel
			elif q.kind == "wave": t += maxf(0.0, far - 0.6) / 9.5
			if t - now > LEAD: continue
			q.done = true
			if q.has("eye"): q.eye.mine = true
			if now - rolled < 0.40 and rolled + 0.40 > t: continue            # still in the last one
			if now < guard_to and y.wind > 12.0: continue
			if q.kind == "cut" and far > 3.0 * foe.size + 1.0 and closing < 3.0: continue                  # it will not reach
			press_roll(d)
			return
		for w: Dictionary in play.waves + play.lines:
			if w.hit or w.has("mine") or now < float(w.get("eye", INF)) or not w.sure: continue
			var eta := arrive(w, y) * float(w.wobble)
			if eta < 0.0 or eta > LEAD: continue
			w.mine = true
			if now - rolled < 0.35 or now < guard_to: continue
			press_roll(d)
			return
		for s: Dictionary in play.shots:
			if s.has("mine") or now < float(s.get("eye", INF)) or not s.sure: continue
			var e: Vector3 = y.chest() - s.at
			if e.dot(s.dir) < 0.0 or e.length() > 2.8: continue
			s.mine = true
			if now - rolled < 0.35 or now < guard_to: continue
			press_roll(d)
			way = firm(e.cross(Vector3.UP) * side, 5.0)
			return
	func arrive(w: Dictionary, y: Node3D) -> float:
		if w.has("r"):
			var e := Vector2(y.position.x - w.at.x, y.position.z - w.at.z).length()
			return (e - float(w.r)) / 9.5 if w.most > e - 0.6 else 9.0
		var q: Vector3 = y.position - (w.at + w.dir * w.gone)
		q.y = 0.0
		return q.length() / 13.0 if q.dot(w.dir) > 0.0 and q.cross(w.dir).length() < 1.3 else 9.0
