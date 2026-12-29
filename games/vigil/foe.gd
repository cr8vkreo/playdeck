extends "res://fighter.gd"
# Those who stayed. Husks shuffle, the garrison keeps its guard, and the three
# who still have a name fight with everything the town left them.
var kind := "husk"
var k := {}
var home := Vector3.ZERO
var home_yaw := 0.0
var awake := false
var boss := false
var poise := 10.0
var poise_t := 0.0
var wait := 1.0
var plan := "come"                   # come, circle, back
var plan_t := 0.0
var side := 1.0
var cool := {}                       # blow -> until it may come again
var phase := 1
var guard := false
var turned_over := false
var opened := false                  # staggered: open for a deep thrust
var hidden := 0.0
var bar := 0.0                       # how long its health shows
var ghost := 1.0                     # health bar that follows slowly
var sit := false
var lost := 0.0
var turn_after := false
var queue: Array = []                # blows that come in a fixed order
var last_blow := ""
var waited := 0.0                    # since the last blow was over
var bored := 0.0                     # you keep away
var blow := 0                        # counts his blows
var marked := -1                     # the blow that has already met you, one way or another
var thrust_in := false
var said := false
var dealt := 0
var close := 9.0                     # notices you from here
var leap_from := Vector3.ZERO
var leap_to := Vector3.ZERO
var stuck := 0.0
func setup(g: Node, what: String, at: Vector3, y: float, more := {}) -> void:
	game = g
	kind = what
	k = Moves.KIND[what]
	boss = k.has("under")
	home = at
	home_yaw = y
	sit = more.get("sit", false)
	close = more.get("near", k.get("sees", 30.0))
	weight = 3.0 if boss else 1.6 if kind == "knight" else 1.0
	body(what, k.size)
	fig.hold("r", k.right)
	fig.hold("l", k.left)
	fig.shine("fill", 1.5 if boss else 1.9)
	fig.shine("rim", 1.6)
	fig.shine("lift", 0.5 if boss else 1.0)
	back_home()
func back_home() -> void:
	hp_max = k.hp
	hp = hp_max
	poise = k.poise
	position = home
	yaw = home_yaw
	awake = false
	opened = false
	turned_over = false
	phase = 1
	turn_after = false
	queue = k.get("first", []).duplicate()
	last_blow = ""
	waited = 0.0
	bored = 0.0
	marked = -1
	thrust_in = false
	wait = 1.0
	cool.clear()
	vel = Vector3.ZERO
	bar = 0.0
	ghost = 1.0
	hidden = 0.0
	guard = false
	visible = true
	to("stand")
	still()
	fig.shine("fade", 0.0)
	fig.shine("heat", 0.0)
	fig.layer("", false)
	fig.play("crouch_idle" if sit else k.idle, game.luck.randf() * 2.0, 0.0)
	fig.tread.stop(fig)
	carried = false
	fig.both_goal = 1.0
	draw_(1.0 / 60.0)
func stance() -> Dictionary: return {idle = k.idle, carry = k.get("carry", ""), walks = k.get("walks", WALKS)}
func gaze() -> Node3D: return you() if awake else null
func you() -> Node3D: return game.you
func far() -> float:
	var d: Vector3 = you().position - position
	d.y = 0.0
	return maxf(0.0, d.length() - you().wide - wide * 0.4)
func wake(loud := true) -> void:
	if awake or not alive(): return
	awake = true
	wait = 0.5 if not boss else 0.9 if queue.is_empty() else breather()
	if loud: game.sounds.at({husk = "husk_wake", soldier = "sold_wake", knight = "knight_wake"}.get(kind, "boss_" + kind), chest(), -4.0)
	for f: Node3D in game.folk: if f != self and f.team == 1 and not f.boss and f.position.distance_to(position) < 5.0 and f.alive(): f.awake = true
func tick(dt: float) -> void:
	frame = dt
	fig.visible = position.distance_squared_to(game.cam.position) < (1300.0 if game.world.light else 3000.0)
	if state == "dead":
		st += dt
		if vel.length_squared() > 0.01:
			slide(vel * dt)
			vel = vel.move_toward(Vector3.ZERO, 9.0 * dt)
		loose = st < 0.4 and not carried
		if st > 2.6: fig.shine("fade", clampf((st - 2.6) / 1.8, 0.0, 1.0))
		if st - dt < 2.7 and st >= 2.7: game.fx.souls(chest() - Vector3(0, 0.8 * size, 0), 26 if not boss else 90)
		if st >= 4.4 and visible: visible = false
		if visible: draw_(dt)
		return
	ghost = move_toward(ghost, hp / hp_max, dt * 0.35) if poise_t > -0.6 else ghost
	bar -= dt
	st += dt
	if stop > 0.0:
		stop -= dt
		draw_(0.0)
		return
	poise_t -= dt
	var mend: Array = k.get("mend", [4.0, k.poise * 0.35])
	if poise_t < 0.5 - mend[0] and not opened: poise = minf(k.poise, poise + mend[1] * dt)
	for c: String in cool: cool[c] -= dt
	if not awake:
		asleep(dt)
		return
	match state:
		"stand": think(dt)
		"act": swing(dt)
		"hurt":
			slide(vel * dt)
			vel = vel.move_toward(Vector3.ZERO, 14.0 * dt)
			if st > 0.42: ready_()
		"open":
			slide(vel * dt)
			vel = vel.move_toward(Vector3.ZERO, 12.0 * dt)
			if st > k.get("down", 2.1 if not boss else 2.6): ready_()
		"pierced":                                     # sinks round the blade, goes down when it leaves, gets up again
			if boss:
				if st > k.get("pierced", 1.35): ready_()
			elif fig.clip == "hurt_chest" and st > 0.80:
				loose = true
				fig.play("knock_back", 0.0, 0.10, 1.0)
			elif fig.clip == "knock_back" and st > 2.2:
				loose = false
				fig.play("up_back_fast", 0.0, 0.14, 1.2)
			elif fig.clip == "up_back_fast" and st > 3.4: ready_()
		"stabbed":                                     # from behind: falls on his face; a strong one gets up
			if fig.clip == "stab_back_b" and st > 1.95:
				carried = false
				fig.play("up_face", 0.0, 0.14, 1.5)
			elif fig.clip == "up_face" and st > 3.8: ready_()
	settle(dt)
	draw_(dt)
func ready_() -> void:
	carried = false
	fig.both_goal = 1.0
	opened = false
	thrust_in = false
	poise = k.poise
	still()
	to("stand")
	wait = game.luck.randf_range(0.3, 0.9) if not k.has("first") else breather()
	waited = 0.0
# How long he walks and measures you before the next blow.
func breather() -> float: return game.luck.randf_range(k.rest[0], k.rest[1]) * (k.get("hurry", 0.75) if phase == 2 else 1.0) * game.patience
func asleep(dt: float) -> void:
	var d := far()
	var y: Node3D = you()
	if y.alive() and not boss and d < close and absf(y.position.y - position.y) < 3.0 and (d < 1.0 + maxf(0.0, y.vel.length() - 2.4) * 1.6 and y.vel.length() > 2.4 or absf(wrapf(turned(y.position - position) - yaw, -PI, PI)) < 1.5):          # it hears you run, not walk
		if game.land.ray(chest(), y.chest(), 0.4) > 0.97: wake()
	if d < 40.0:
		draw_(dt)
func crowds() -> bool: return far() < 0.75 * size
func think(dt: float) -> void:
	var y: Node3D = you()
	var d := far()
	var to_you := y.position - position
	to_you.y = 0.0
	wait -= dt
	plan_t -= dt
	if not y.alive():
		vel = vel.move_toward(Vector3.ZERO, 10.0 * dt)
		gait(vel, dt, "", -1.0, k.walk)
		return
	if not boss:                                       # they give up when you are far from where they stood
		lost = lost + dt if d > 16.0 or home.distance_to(position) > 26.0 else 0.0
		if lost > 2.5:
			go_back(dt)
			return
	if turn_after:
		turn_after = false
		if k.has("then"): second()
		attack(k.turn)
		return
	if k.has("first"):
		measure(dt, d, to_you)
		return
	if wait <= 0.0 and game.may_strike(self) and absf(wrapf(turned(to_you) - yaw, -PI, PI)) < 0.8:
		var b := pick(d)
		if b != "":
			attack(b)
			return
	if plan_t <= 0.0:
		var r: float = game.luck.randf()
		plan_t = game.luck.randf_range(0.8, 2.0)
		side = 1.0 if game.luck.randf() < 0.5 else -1.0
		plan = "come" if r < 0.55 or wait <= 0.0 else "circle" if r < 0.88 else "back"
	guard = k.has("guard") and d < 5.0 and (wait > 0.15 and game.luck.randf() < 0.995) and plan != "come" or (guard and d < 4.0 and wait > 0.0)
	var goal := 1.5 * size if wait <= 0.4 else 2.4 * size
	var want := Vector3.ZERO
	var f := to_you.normalized()
	var s := Vector3(-f.z, 0, f.x) * side
	var fast: bool = d > 5.0 * maxf(1.0, size * 0.8) and not guard
	if d > goal + 0.4 and (plan == "come" or d > 6.0 or wait <= 0.0): want = f * (k.run if fast else k.walk * 1.35)
	elif plan == "circle" and d < 7.0: want = s * k.walk * 0.9 + f * (0.4 if d > goal + 1.0 else -0.3)
	elif plan == "back" and d < 4.0: want = -f * k.walk * 0.9
	elif d < goal * 0.55: want = -f * k.walk * 0.7
	for o: Node3D in game.folk:                        # not on top of each other
		if o == self or not o.alive() or o.team == 0: continue
		var gap: Vector3 = position - o.position
		gap.y = 0.0
		if gap.length() < (wide + o.wide) * 1.9: want += gap.normalized() * 1.4
	# Round a corner: when the straight way is shut, slip along it.
	if want.length() > 1.0 and vel.length() < 0.5: stuck += dt
	else: stuck = maxf(0.0, stuck - dt * 2.0)
	if stuck > 0.5: want = want.rotated(Vector3.UP, 1.2 * side)
	if stuck > 1.4:
		stuck = 0.0
		side = -side
	vel = vel.move_toward(want, 12.0 * dt)
	var before := position
	slide(vel * dt)
	if dt > 0.0: vel = vel.limit_length(position.distance_to(before) / dt + 1.0)
	face(to_you, 5.0 if not boss else 4.2, dt)
	gait(vel, dt, "shield_idle" if guard else "", -1.0, want.length())
# The one with the bell: he walks round you at a distance for a while, then takes a blow that fits it.
func measure(dt: float, d: float, to_you: Vector3) -> void:
	waited += dt
	bored = bored + dt if d > k.bored_at else 0.0
	if plan_t <= 0.0:
		plan_t = game.luck.randf_range(1.2, 2.4)
		side = 1.0 if game.luck.randf() < 0.5 else -1.0
	var f := to_you.normalized()
	var facing := absf(wrapf(turned(to_you) - yaw, -PI, PI)) < 0.6
	var may: bool = wait <= 0.0 and you().state != "down" and you().since_up >= k.wait_up
	if may and facing:
		var b := choose(d)
		if b != "":
			attack(b)
			return
	var want := Vector3.ZERO
	if wait <= 0.0 and d > 0.8: want = f * (k.run if d > k.bored_at else k.near)          # nothing fits from here: closer
	elif d > k.gap[1]: want = f * (k.run if d > k.bored_at + 1.5 else k.near)
	else: want = Vector3(-f.z, 0, f.x) * side * k.circle + (-f * k.step_back if d < k.gap[0] else Vector3.ZERO)
	if want.length() > 1.0 and vel.length() < 0.5: stuck += dt
	else: stuck = maxf(0.0, stuck - dt * 2.0)
	if stuck > 0.5:
		stuck = 0.0
		side = -side
	vel = vel.move_toward(want, 9.0 * dt)
	var before := position
	slide(vel * dt)
	if dt > 0.0: vel = vel.limit_length(position.distance_to(before) / dt + 1.0)
	face(to_you, 4.2, dt)
	gait(vel, dt, "", -1.0, want.length())
func fits(b: String, d: float) -> bool:
	var m: Dictionary = Moves.FOE[b]
	return d >= m.near and d <= m.far
func choose(d: float) -> String:
	var far_: Array = k.far_ones
	if not queue.is_empty():
		var b: String = queue[0]
		if d <= Moves.FOE[b].far:                      # close enough: the distance to begin with does not count here
			queue.pop_front()
			return b
		if bored < k.bored: return ""
	var sum := 0.0
	var could: Array = []
	for m: Array in (k.more if phase == 2 else k.moves):
		if m[0] == last_blow or cool.get(m[0], 0.0) > 0.0 or not fits(m[0], d): continue
		if last_blow in far_ and m[0] in far_: continue
		if not queue.is_empty() and not m[0] in ["bw_leap", "bw_rush"]: continue
		could.append(m)
		sum += m[1]
	var r: float = game.luck.randf() * sum
	for c: Array in could:
		r -= c[1]
		if r <= 0.0: return c[0]
	return ""
func second() -> void:
	phase = 2
	queue = k.then.duplicate()
	fig.shine("heat", heat())
	game.second(self)
func go_back(dt: float) -> void:
	var h := home - position
	h.y = 0.0
	if h.length() < 0.5 or lost > 14.0:
		back_home()
		return
	vel = vel.move_toward(h.normalized() * k.walk * 1.6, 8.0 * dt)
	slide(vel * dt)
	face(vel, 5.0, dt)
	gait(vel, dt)
	if far() < 8.0: lost = 0.0
func pick(d: float) -> String:
	var list: Array = k.more if phase == 2 else k.moves
	var sum := 0.0
	var could: Array = []
	for m: Array in list:
		var b: Dictionary = Moves.FOE[m[0]]
		if d < b.near * maxf(1.0, size * 0.8) or d > b.far or cool.get(m[0], 0.0) > 0.0: continue
		var g: float = m[1]
		could.append([m[0], g])
		sum += g
	var r: float = game.luck.randf() * sum
	for c: Array in could:
		r -= c[1]
		if r <= 0.0: return c[0]
	return ""
func attack(b: String) -> void:
	still()
	guard = false
	fig.layer("", false)
	act(b, Moves.FOE[b], 0.16)
	cool[b] = Moves.length(move) + move.get("rests", 0.0) if k.has("first") else (2.5 if not boss else 4.0) * (1.0 if b != "mar_back" else 2.0)
	last_blow = b
	blow += 1
	bored = 0.0
	if move.has("leap"):
		leap_from = position
		leap_to = Vector3.INF
	if move.has("metres"):
		if b != "bw_rouse": game.sounds.at(b, chest())
	else: game.sounds.at({husk = "husk_go", soldier = "sold_go", knight = "knight_go"}.get(kind, "boss_go"), chest(), -9.0, 1.0 / sqrt(size))
	var h: Array = move.hits
	for q: Array in h: game.sounds.at("swing_big" if size > 1.05 or kind == "knight" else "swing_small", position, -4.0, 1.0 / size, maxf(0.0, q[0] - 0.05))
func swing(dt: float) -> void:
	var first: float = move.hits[0][0] if not move.hits.is_empty() else INF
	var pace: float = 1.0 + (k.get("pace", 0.10) if phase == 2 else 0.0)
	# It follows you while it winds up, and stops a moment before it cuts.
	var free_ := not move.has("turns")
	for q: Array in move.get("turns", []): if mt >= q[0] and mt < q[1]: face(you().position - position, q[2], dt)
	for h: Array in move.hits: if mt > h[0] - 0.14 and mt < h[1]: free_ = false
	if move.has("scrape") and mt > move.scrape[0] and mt < move.scrape[1] and game.luck.randf() < dt * 22.0: game.fx.sparks(on_floor(fig.blade("r", 0.1, 1.2)[1]), 3)
	if free_ and mt < Moves.length(move) - 0.5 and hidden <= 0.0: face(you().position - position, move.turn * (1.0 if mt < first else 0.75), dt)
	if move.has("reach_you") and mt < move.reach_you[0] and mt + dt * pace >= move.reach_you[0]:
		stride(clampf((far() - move.reach_you[2]) / move.reach_you[1], move.reach_you[3], 0.999))
	if move.has("one_hand"): fig.both_goal = 0.0 if mt > move.one_hand[0] and mt < move.one_hand[1] else 1.0
	var more := follow(dt * pace)
	if move.has("leap"):
		var l: Array = move.leap
		if mt >= l[0] and mt <= l[1]:
			if leap_to == Vector3.INF:
				leap_from = position
				var d: Vector3 = you().position - position
				d.y = 0.0
				leap_to = position + d.normalized() * maxf(0.0, d.length() - move.get("short", 1.6 * size))
			var g: float = (mt - l[0]) / (l[1] - l[0])
			var p := leap_from.lerp(leap_to, smoothstep(0.0, 1.0, g))
			p = game.land.push(p, wide, tall())
			var floor_: float = game.land.ground(p.x, p.z, leap_from.y + 0.5)
			position = Vector3(p.x, maxf(leap_from.y, floor_) + sin(g * PI) * l[2], p.z)
			off_ground = true
		elif off_ground:
			off_ground = false
			position.y = game.land.ground(position.x, position.z, position.y + 0.5)
	if hidden > 0.0:
		hidden -= dt
		fig.shine("fade", clampf(minf(1.0, hidden * 4.0 if hidden < 0.25 else 1.0), 0.0, 1.0))
	var a: float = {great = 1.42, bell = 1.35, tide = 1.32, ember = 1.70, axe = 0.70, rust = 0.82}[k.right]
	cut(0.25, a, {bell = 0.55, ember = 0.32, tide = 0.26}.get(k.right, 0.16))
	if boss and heat() > 0.0 and not was.is_empty() and game.luck.randf() < 0.7: game.fx.embers(was[1], 2)
	if not more:
		fig.aim = 0.0
		off_ground = false
		carried = false
		fig.actor.warp = 1.0
		still()
		to("stand")
		wait = breather()
		waited = 0.0
		plan_t = 0.0
		if move_name == "mar_back": wait = 0.05
func heat() -> float: return 1.0 if kind == "king" and phase == 2 else 0.0
func on_floor(p: Vector3) -> Vector3: return Vector3(p.x, position.y + 0.05, p.z)
func touch(f: Node3D, p: Vector3, n: int) -> void:
	var m := move
	if m.has("one"):                                   # a cut and its wave: one blow, one hurt
		if marked == blow: return
		marked = blow
	if m.has("parries") and not m.parries[n]:
		m = m.duplicate()
		m.parry = false
	var r: String = f.struck(self, float(m.dmgs[n] if m.has("dmgs") else m.dmg) * game.bite, 0.0, p, m)
	if r == "block": stop = 0.06
	elif r == "hit":
		stop = 0.05
		dealt += 1
func does(d: Array) -> void:
	var tip: Vector3 = fig.blade("r", 0.1, 1.2)[1]
	var low := Vector3(tip.x, position.y, tip.z)
	match d[1]:
		"thud": game.thud(low, d[2])
		"wave": game.wave(self, low, d[2] , d[3], "stone" if kind == "bellward" else "water", blow if move.has("one") else -1)
		"toll":
			game.wave(self, position, d[2], d[3], "sound")
			game.sounds.at("toll", chest(), 2.0, 0.92)
			game.shake(0.35)
		"fire": game.wave(self, low if move_name == "king_leap" else position, d[2], d[3], "fire")
		"line": if phase == 2: game.line(self, low, ahead(), d[2])
		"glow": game.fx.gather(chest() + Vector3(0, 0.7 * size, 0), Color(1.0, 0.7, 0.3) if kind != "maren" else Color(0.4, 0.9, 1.0))
		"scrape":
			game.dust(position + ahead() * 0.4, 0.8)
			game.sounds.at("step", position, 0.0, 0.7)
		"glint":
			game.fx.gleam(tip, Color(1.0, 0.85, 0.5))
			game.sounds.at("bw_glint", chest())
		"rouse":
			game.sounds.at("bw_rouse", chest(), 3.0)
			game.fx.embers(chest(), 40)
			game.shake(0.4)
		"gleam": game.fx.gleam(tip, Color(0.6, 0.95, 1.0))
		"cut": game.shoot(self, chest() - Vector3(0, 0.35, 0), ahead().rotated(Vector3.UP, d[2]), "water")
		"ember": game.shoot(self, chest() + Vector3(0, 1.0 * size, 0) + Vector3(cos(yaw), 0, -sin(yaw)) * float(d[2]) * size, Vector3.UP * 0.5 + ahead().rotated(Vector3.UP, float(d[2]) * 0.9), "ember")
		"vanish":
			hidden = 1.0
			game.fx.mist(position, 30)
			game.sounds.at("vanish", position, -3.0)
		"appear":
			var y: Node3D = you()
			var b: Vector3 = y.position + y.ahead().rotated(Vector3.UP, game.luck.randf_range(2.2, 4.0)) * 3.2
			b = game.inside_ring(b)
			b.y = game.land.ground(b.x, b.z, position.y + 0.6)
			if b.y > -5.0: position = b
			yaw = turned(y.position - position)
			hidden = 0.25
			game.fx.mist(position, 30)
# A blow from you.
func struck(by: Node3D, dmg: float, shake: float, p: Vector3, deep := false) -> String:
	if not alive() or hidden > 0.0 or state in ["pierced", "stabbed"] and not deep and not (thrust_in and k.has("pierced")): return "miss"
	bar = 5.0
	var from := by.position - position
	from.y = 0.0
	var front := absf(wrapf(turned(from) - yaw, -PI, PI)) < 1.2
	if not awake:
		wake()
		dmg *= 1.6
		game.cups.win("unseen")
	awake = true
	if guard and front and state == "stand" and not deep:
		poise -= shake * 0.75
		hp -= dmg * 0.12
		game.blocked(p)
		vel = -from.normalized() * 2.2
		jolted(from, 2.5)
		taken = 0.4
		taken_as = "shield_take"
		fig.actor.over("shield_take", {again = true, rate = 1.3, join = 0.06})
		if poise <= 0.0: break_()
		elif hp <= 0.0: fall_()
		return "block"
	if opened and not deep: dmg *= 1.25
	p = on_body(p)
	hp -= dmg
	if deep and state == "pierced": thrust_in = true
	poise_t = 0.5
	flash = 1.0
	hit_from = from
	jolted(from, (5.0 if not k.get("tough", false) else 2.4) + shake * 0.05)
	stop = 0.05 if not deep else 0.12
	game.cut_(p, (p - by.chest()).normalized(), dmg, deep, kind)
	if hp <= 0.0:
		fall_()
		return "hit"
	if state == "stand" and k.has("first"): wait = minf(wait, maxf(0.0, k.least * minf(1.0, game.patience) - waited))          # struck while he walks: he answers sooner
	if boss and phase == 1 and k.has("then"): turn_after = turn_after or hp <= hp_max * k.second          # but first he ends what he does
	elif boss and phase == 1 and hp < hp_max * 0.55:
		phase = 2
		turn_after = true
		fig.shine("heat", heat())
		game.second(self)
	if opened or state == "act" and move.has("firm"): return "hit"
	poise -= shake
	if poise <= 0.0: break_()
	elif not k.get("tough", false) and (state != "act" or shake > 24.0 or kind == "husk"):
		still()
		carried = false
		fig.layer("", false)
		fig.aim = 0.0
		to("hurt")
		fig.play("hurt_head" if game.luck.randf() < 0.5 else "hurt_chest", 0.0, 0.04, 0.8)
		shoved(-from.normalized() * (2.4 + shake * 0.03), 14.0)
		guard = false
	return "hit"
# Out of balance: for a while anything goes in.
func break_() -> void:
	opened = true
	carried = false
	fig.both_goal = 1.0
	poise = k.poise
	guard = false
	fig.aim = 0.0
	if off_ground:
		off_ground = false
		position.y = game.land.ground(position.x, position.z, position.y)
	still()
	fig.layer("", false)
	to("open")
	shoved(-ahead() * 2.4, 12.0)
	if kind == "bellward" and Moves.Clips.has("bw_stagger"): fig.play("bw_stagger", 0.0, 0.06)
	else: fig.play("shield_break", 0.0, 0.06, 0.55 if not boss else 0.42)
	game.staggered(self)
func thrown() -> void:                                 # your shield sent it back
	poise -= k.get("thrown", 45.0) if boss else 200.0
	stop = 0.10
	if poise <= 0.0: break_()
	elif boss: mt = minf(mt, 99.0)
func pierced(_by: Node3D) -> void:
	yaw = turned(_by.position - position)
	fig.tread.stop(fig)
	to("pierced")
	fig.play("hurt_chest", 0.0, 0.10, 0.22)
# Somebody has come up behind. The two movements belong together: he may not turn away any more.
func stabbed(_by: Node3D) -> void:
	awake = true
	still()
	fig.layer("", false)
	fig.tread.stop(fig)
	vel = Vector3.ZERO
	fig.both_goal = 0.0
	carried = true
	to("stabbed")
	fig.play("stab_back_b", 0.0, 0.12, 1.086)
var hit_from := Vector3.FORWARD
func fall_() -> void:
	hp = 0.0
	opened = false
	fig.aim = 0.0
	still()
	fig.layer("", false)
	var by := state
	to("dead")
	fig.both_goal = 0.0
	if by != "stabbed":                                # which already falls
		carried = false
		fig.tread.stop(fig)
		loose = true
		var behind := absf(wrapf(turned(hit_from) - yaw, -PI, PI)) > 1.8
		vel = -hit_from.normalized() * (2.6 if not boss else 0.0)
		fig.play("fall_face" if behind and not boss else "die_back" if boss or game.luck.randf() < 0.55 else "fall_back", 0.0, 0.10, 1.0 if not boss else 0.75)
	if off_ground: position.y = game.land.ground(position.x, position.z, position.y)
	off_ground = false
	game.slain(self)
