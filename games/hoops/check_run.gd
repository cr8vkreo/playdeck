extends SceneTree
# Whole games between computers, and what came out: PER=1..3 GAMES=n LEVEL=0..3
const World = preload("world.gd")
const Brain = preload("brain.gd")
const People = preload("people.gd")
func _initialize() -> void:
	var per := int(OS.get_environment("PER")) if OS.has_environment("PER") else 1; var games := int(OS.get_environment("GAMES")) if OS.has_environment("GAMES") else 10; var level := int(OS.get_environment("LEVEL")) if OS.has_environment("LEVEL") else 2
	var bad := 0; var sum := {}; var kinds := {}; var made := {}; var wins := {}; var plays := {}; var frames := 0; var began := Time.get_ticks_msec(); var sm := RandomNumberGenerator.new(); sm.seed = int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 5
	for g in games:
		var w := World.new(); var pool := People.ORDER.duplicate(); var crews := [[], []]
		for k in per * 2: crews[k % 2].append(pool.pop_at(sm.randi_range(0, pool.size() - 1)))
		w.setup(crews, 100 + g); var minds: Array = []
		for b in w.men: var q := Brain.new(); q.setup(w, b, level, g); minds.append(q)
		var stuck := 0; var last := Vector3.ZERO
		while w.phase != "over" and w.tick < 60 * 60 * 9:
			for k in w.men.size(): w.men[k].pad = minds[k].play()
			w.step(); frames += 1
			for e in w.events:
				sum[e.kind] = sum.get(e.kind, 0) + 1
				if e.kind == "release": kinds[e.kind_] = kinds.get(e.kind_, 0) + 1; sum["three" if e.three else "two"] = sum.get("three" if e.three else "two", 0) + 1; sum.q = sum.get("q", 0.0) + e.q; sum.c = sum.get("c", 0.0) + e.c; if e.green: sum.green = sum.get("green", 0) + 1
				if e.kind == "score": made[e.kind_] = made.get(e.kind_, 0) + 1; if e.worth - (1 if e.dark else 0) >= 2: sum.made3 = sum.get("made3", 0) + 1
				if e.kind == "handle": kinds["_" + e.move] = kinds.get("_" + e.move, 0) + 1
			w.events.clear()
			for b in w.men: if not is_finite(b.pos.x) or b.pos.length() > 20 or not is_finite(b.vel.x): bad += 1; print("LOST ", b.id, b.state, b.pos)
			if w.ball.p.distance_to(last) < 0.0005 and w.phase == "live": stuck += 1
			else: stuck = 0
			last = w.ball.p
			if stuck > 300: bad += 1; print("STUCK ", w.ball.mode, " ", w.ball.p, " ", w.men.map(func (b): return b.state)); break
		if w.phase != "over": bad += 1; print("NO END ", w.score, " ", w.tick / 3600.0)
		for t in 2: for who in crews[t]: plays[who] = plays.get(who, 0) + 1; wins[who] = wins.get(who, 0) + (1 if w.winner == t else 0)
		if g < 3: print(crews, " ", w.score, " %.1f min " % (w.tick / 3600.0), w.men.map(func (b): return "%s %d/%d r%d a%d s%d b%d k%d" % [b.id, b.stats.made, b.stats.taken, b.stats.rebounds, b.stats.assists, b.stats.steals, b.stats.blocks, b.stats.ankles]))
	for k in kinds: if made.has(k): kinds[k] = "%d/%d" % [made[k], kinds[k]]
	sum.q = snappedf(sum.get("q", 0.0) / maxf(1, sum.get("release", 1)), 0.01); sum.c = snappedf(sum.get("c", 0.0) / maxf(1, sum.get("release", 1)), 0.01)
	print("shots ", kinds); print("made ", made); print("events ", sum); var rate := {}
	for k in plays: rate[k] = "%d/%d" % [wins[k], plays[k]]
	print("wins ", rate); print("us per step ", snappedf(1000.0 * (Time.get_ticks_msec() - began) / maxf(1, frames), 0.1)); print("BAD ", bad); quit(1 if bad else 0)
