extends "res://fighter.gd"
# You. The last keeper, with a lamp at the hip.
const WALK := 2.0
const RUN := 4.1
const FAST := 6.1
const PARRY := 0.20
var wish := {}                       # what the hands want this moment
var wind := 100.0                    # stamina
var wind_max := 100.0
var rest := 0.0                      # until it comes back
var spent := false                   # ran dry: no running until some is back
var arm := "sword"
var level := {life = 0, wind = 0, might = 0, lamp = 0}
var shards := 0
var flasks := 3
var flasks_max := 3
var light := 0
var lock: Node3D
var guard := false
var guard_age := 9.0                 # since the shield went up by a press of yours
var guard_down := false
var want := ""                       # the next press, kept a moment
var want_t := 0.0
var chain := 0
var chain_t := 0.0
var charge := 0.0
var held := false
var dir := Vector3.ZERO              # of a roll
var safe := false                    # a blow goes through
var glowing := 0.0
var run_t := 0.0
var last_ground := Vector3.ZERO
var seat := ""                       # kneeling at a lantern
var help := 1.0                      # gentler for those who want it
var lamp := OmniLight3D.new()        # what a keeper always has on them
func setup(g: Node) -> void:
	game = g
	team = 0
	body("keeper", 1.0)
	weight = 0.6
	equip(arm)
	figures()
	hp = hp_max
	wind = wind_max
	lamp.light_color = Color(1.0, 0.74, 0.45)
	lamp.omni_range = 7.5
	lamp.omni_attenuation = 1.1
	lamp.position = Vector3(-0.55, 1.45, 0.85)
	add_child(lamp)
func figures() -> void:
	hp_max = 100.0 + 14.0 * level.life
	wind_max = 100.0 + 8.0 * level.wind
func equip(a: String) -> void:
	arm = a
	fig.hold("r", a)
	fig.hold("l", Moves.ARMS[a].left)
	chain = 0
func power() -> float: return Moves.ARMS[arm].dmg * (1.0 + 0.10 * level.might) * (1.0 + 0.08 * shards)
func heal_size() -> float: return 48.0 + 9.0 * level.lamp
func stance() -> Dictionary:
	if arm == "great": return {idle = "great_idle", carry = "great_idle"}
	return {idle = "cut_idle", carry = "cut_idle"} if lock or game.danger > 0.0 else {idle = "idle"}
func guard_up() -> bool: return guard
func gaze() -> Node3D: return lock if lock and is_instance_valid(lock) else null
func spend(n: float) -> void:
	wind -= n
	rest = 0.55 if wind > 0.0 else 1.0
	if wind <= 0.0:
		wind = maxf(wind, -20.0)
		spent = true
func press(s: String) -> void:
	want = s
	want_t = 0.32
func take() -> String:
	var s := want
	want = ""
	return s
func tick(dt: float) -> void:
	frame = dt
	for k: String in ["light", "heavy", "roll", "heal", "swap", "use"]: if wish.get(k, false): press(k)      # also while a blow holds its breath
	if state == "act" and wish.get("heavy", false): held = true
	if not wish.get("heavy_down", false): held = false
	if stop > 0.0:
		stop -= dt
		draw_(0.0)
		return
	st += dt
	if state != "roll": fig.low = 0.0
	fig.drinking = state == "drink" and st < 0.92
	want_t -= dt
	if want_t <= 0.0: want = ""
	chain_t -= dt
	if chain_t <= 0.0: chain = 0
	rest -= dt
	if rest <= 0.0 and state != "act": wind = minf(wind_max, wind + (46.0 if not guard else 16.0) * dt)
	if spent and wind > wind_max * 0.25: spent = false
	# A parry is a press at the right moment. The button held down since before a blow only blocks.
	var g: bool = wish.get("guard", false)
	guard_age = 0.0 if g and not guard_down else guard_age + dt
	guard_down = g
	safe = false
	fig.aim = move_toward(fig.aim, 0.0, dt * 6.0)
	match state:
		"stand": stand(dt)
		"act": strike(dt)
		"roll": rolling(dt)
		"hurt":
			slide(vel * dt)
			vel = vel.move_toward(Vector3.ZERO, 16.0 * dt)
			if st > 0.38 or (st > 0.24 and want == "roll"): unbind()
		"open":
			slide(vel * dt)
			vel = vel.move_toward(Vector3.ZERO, 12.0 * dt)
			if st > 0.95 or (st > 0.6 and want == "roll"): unbind()
		"down":
			slide(vel * dt)
			vel = vel.move_toward(Vector3.ZERO, 9.0 * dt)
			safe = st > 0.35
			if st > 0.5: loose = false
			if fig.clip == "knock_back" and st > 0.95: fig.play("up_back_fast", 0.0, 0.14, 1.45)
			if fig.clip == "up_back_fast" and (st > 1.95 or (st > 1.45 and want == "roll")): unbind()
		"drink":
			if want == "roll" and st > 0.12 and wind > 0.0:           # out of it, with or without the gulp
				take()
				roll()
			else: walk(dt, 1.3)
			if state == "drink" and st - dt < 0.62 and st >= 0.62:
				hp = minf(hp_max, hp + heal_size())
				flasks -= 1
				glowing = 1.0
				game.healed()
			if state == "drink" and st > 1.10: unbind()
		"kneel":
			safe = true
			if fig.clip == "fix_kneel" and fig.time > 2.6: fig.time = 1.4
		"rise":
			safe = true
			if st > 0.75: unbind()
		"use": if st > 0.6: unbind()
		"dead": pass
	settle(dt)
	if state != "dead" and fall <= 0.0 and game.land.ground(position.x, position.z, stood()) > -5.0: last_ground = position
	if state != "dead" and position.y < -0.9:
		game.splash(position, 1.2)
		die("sea")
	glowing = maxf(0.0, glowing - dt * 1.2)
	lamp.light_energy = (0.85 + 0.05 * sin(game.fog_clock * 7.0) + glowing * 2.0) * (0.0 if state == "dead" and st > 1.5 else 1.0)
	draw_(dt)
func unbind() -> void:
	carried = false
	fig.both_goal = 1.0
	to("stand")
	still()
	charge = 0.0
func heading() -> Vector3:
	var m: Vector2 = wish.get("move", Vector2.ZERO)
	return Basis(Vector3.UP, game.cam.yaw) * Vector3(m.x, 0, -m.y)
func walk(dt: float, most: float) -> void:
	var h := heading()
	var fast := false
	var speed := most * minf(1.0, h.length())
	if most >= RUN and wish.get("run", false) and h.length() > 0.4 and not spent and wind > 0.0:
		fast = true
		speed = FAST
		wind -= 11.0 * dt
		rest = 0.4
		if wind <= 0.0: spent = true
	run_t = run_t + dt if fast else 0.0
	vel = vel.move_toward(h.normalized() * speed if h.length() > 0.05 else Vector3.ZERO, (30.0 if vel.length() < speed else 24.0) * dt)
	slide(vel * dt)
	if lock and not fast and is_instance_valid(lock): face(lock.position - position, 12.0, dt)
	elif vel.length() > 0.3: face(vel, 13.0, dt)
	fig.both_goal = 0.0 if state == "drink" else 1.0
	var up: bool = Moves.ARMS[arm].left != ""
	if state == "drink": gait(vel, dt, "eat_drink", minf(st * 1.2, 1.3), speed)
	elif guard: gait(vel, dt, "shield_idle" if up else "great_block", -1.0 if up else 0.27, speed)
	else: gait(vel, dt, "", -1.0, speed)
	if state == "drink": fig.over_time = minf(st * 1.2, 1.3)
func stand(dt: float) -> void:
	var g: bool = wish.get("guard", false) and wind > 0.0
	guard = g
	walk(dt, RUN if not guard else 2.1)
	if want == "": return
	var go := take()
	if go in ["light", "heavy", "roll"] and wind <= 0.0: return
	match go:
		"light": light_blow()
		"heavy": heavy_blow()
		"roll": roll()
		"heal":
			if flasks > 0 and hp < hp_max:
				to("drink")
				guard = false
				fig.over_time = 0.0
				game.sounds.at("drink", position, -8.0)
			elif flasks <= 0: game.say("The flask is empty")
		"swap": game.next_arm()
		"use": game.use()
func light_blow() -> void:
	guard = false
	var f: Node3D = game.opened(self)
	if f:
		var d := f.position - position
		d.y = 0.0
		var how: String = {great = "riposte_great", spear = "riposte_spear"}.get(arm, "riposte")
		act(how, Moves.YOU[how])
		aim_yaw = turned(d)
		pull = d - d.normalized() * (f.wide + 0.95)
		fig.tread.go(fig, pull, 0.24)
		done["prey"] = f
		f.pierced(self)
		return
	f = game.unseen(self)
	if f:
		stab(f)
		return
	if run_t > 0.35:
		begin(arm + "_run")
		return
	chain = chain % 3 + 1
	begin("%s_l%d" % [arm, chain])
var aim_yaw := INF                   # where a blow turns to in its first moments
var pull := Vector3.ZERO             # and how far it still has to come closer
# From behind, on one who does not see it coming. Two movements made for each other.
func stab(f: Node3D) -> void:
	run_t = 0.0
	act("stab", Moves.YOU.stab, 0.12)
	yaw = f.yaw
	carried = true
	fig.both_goal = 0.0
	done["prey"] = f
	f.stabbed(self)
	pull = f.position + Basis(Vector3.UP, f.yaw) * Moves.BEHIND - position
	pull.y = 0.0
	fig.tread.go(fig, pull, 0.24)
	game.sounds.at("swing_small", position, -9.0)
func crowds() -> bool:
	if move.get("safe", false): return true
	return game.nearest(self, wide + 0.45, 0.9) != null
func heavy_blow() -> void:
	guard = false
	held = true
	begin(arm + ("_run" if run_t > 0.35 else "_h"))
func begin(n: String) -> void:
	still()
	var h := heading()
	aim_yaw = yaw
	if lock and is_instance_valid(lock): aim_yaw = turned(lock.position - position)
	elif h.length() > 0.3: aim_yaw = turned(h)
	else:
		var f: Node3D = game.nearest(self, 3.2, 1.1)
		if f: aim_yaw = turned(f.position - position)
	yaw = lerp_angle(yaw, aim_yaw, 0.35)
	charge = 0.0
	act(n, Moves.YOU[n])
	spend(move.cost)
	game.sounds.at("swing_" + ("big" if arm == "great" else "small"), position, -7.0, 1.0, maxf(0.0, move.parts[0][3] - 0.02))
func strike(dt: float) -> void:
	var m := move
	safe = m.get("safe", false)
	if m.has("hold"):
		var top: float = m.parts[0][3]
		if held and mt < top and mt + dt >= top - 0.02 and charge < m.hold:
			charge += dt
			if charge >= m.hold: game.fx.gleam(fig.blade("r", 0.1, 1.0)[1])
			dt = 0.0
	if aim_yaw != INF and st < 0.20:
		if lock and is_instance_valid(lock) and move_name != "stab": aim_yaw = turned(lock.position - position)
		yaw = rotate_toward(yaw, aim_yaw, 22.0 * dt)
	elif lock and is_instance_valid(lock) and not m.get("safe", false) and not (m.hits as Array).is_empty() and mt < float(m.hits[0][1]):      # it goes round you while you wind up: you turn with it
		yaw = rotate_toward(yaw, turned(lock.position - position), 3.2 * maxf(dt, frame if held else 0.0))
	if pull != Vector3.ZERO:
		var by := pull * minf(1.0, dt / maxf(dt, 0.24 - st))
		pull -= by
		slide(by)
		if st >= 0.24: pull = Vector3.ZERO
	var more := follow(dt)
	cut(Moves.ARMS[arm].low, Moves.ARMS[arm].high, 0.26)
	if mt >= m.next and want in ["light", "heavy"] and wind > 0.0:
		var w := take()
		chain_t = 0.6
		if w == "light": light_blow()
		else: heavy_blow()
		return
	if mt >= m.out and want == "roll" and wind > 0.0:
		take()
		roll()
		return
	if mt >= m.out and want == "heal":
		unbind()
		return
	# The blow is done and only the arm still swings out: you may walk on or raise the shield, nobody stands there waiting.
	if mt >= m.out and (heading().length() > 0.3 or wish.get("guard", false)): more = false
	if not more:
		chain_t = 0.45
		var keep := chain
		unbind()
		chain = keep
func touch(f: Node3D, p: Vector3, _n: int) -> void:
	var d := power() * float(move.dmg) * (1.0 + 0.5 * clampf(charge / maxf(0.01, move.get("hold", 1.0)), 0.0, 1.0))
	var r: String = f.struck(self, d, float(move.poise) * (1.0 + 0.4 * minf(1.0, charge)), p)
	if r == "block":
		stop = 0.05
		game.shake(0.10)
	else:
		stop = 0.055 if arm != "great" else 0.085
		game.shake(0.14 if arm != "great" else 0.24)
		game.buzz(0.25, 0.4 if arm != "great" else 0.7, 0.1)
func does(d: Array) -> void:
	match d[1]:
		"pierce":
			var f: Node3D = done.get("prey")
			if f and is_instance_valid(f) and f.alive():
				f.struck(self, power() * float(move.dmg), 0.0, f.chest(), true)
				stop = 0.12
				game.shake(0.3)
				game.buzz(0.5, 0.9, 0.18)
				if move_name == "stab": game.cups.win("unseen")
				else:
					game.cups.count("ripostes", 1, "riposte20", 20)
					game.cups.win("riposte")
		"thud":
			var q: Vector3 = fig.blade("r", 0.1, 1.2)[1]
			game.thud(q, d[2])
func roll() -> void:
	var h := heading()
	guard = false
	still()
	dir = h.normalized() if h.length() > 0.2 else -ahead()
	var backstep := h.length() <= 0.2
	move = (Moves.STEP_BIG if arm == "great" else Moves.STEP) if backstep else Moves.ROLL
	loose = not backstep
	fig.both_goal = 1.0 if backstep else 0.0
	step_to = []
	if backstep: fig.tread.leap(fig, dir * move.far, move.time * 0.92)
	else: yaw = turned(dir)
	mt = 0.0
	gone = 0.0
	done = {}
	spend(20.0 if not backstep else 12.0)
	to("roll")
	var c := Moves.at(move, 0.0)
	fig.play(c[0], c[1], 0.06, c[2])
	fig.layer("", false)
	game.sounds.at("roll", position, -10.0)
	game.dust(position, 0.5)
func rolling(dt: float) -> void:
	mt += dt
	safe = mt >= move.safe[0] and mt <= move.safe[1] + 0.06 * (1.0 - help)
	var c := Moves.at(move, mt)
	if c[0] != fig.clip: fig.play(c[0], c[1] - c[2] * dt, 0.07, c[2])
	else: fig.seek(c[1], c[2], dt)
	loose = move == Moves.ROLL and mt < move.time * 0.85
	if move == Moves.ROLL: fig.low = -0.42 * smoothstep(0.0, 0.09, mt) * smoothstep(0.32, 0.17, mt)          # low over the ground, not a dive
	var g := clampf(mt / (move.time * 0.92), 0.0, 1.0)
	var far: float = (1.0 - pow(1.0 - g, 1.7)) * move.far
	slide(dir * (far - gone))
	gone = far
	if mt >= move.time * 0.80 and want in ["light", "heavy"] and wind > 0.0:
		run_t = 0.4 if want == "light" and move == Moves.ROLL else 0.0
		var w := take()
		if w == "light": light_blow()
		else: heavy_blow()
		run_t = 0.0
	elif mt >= move.time * 0.86 and want == "roll" and wind > 0.0:
		take()
		roll()
	elif mt >= move.time: unbind()
# A blow comes in. Says what became of it.
func struck(by: Node3D, dmg: float, _shake: float, p: Vector3, m := {}) -> String:
	if state == "dead" or state == "kneel": return "miss"
	if safe:
		if state == "roll" and not done.has("slip"):
			done["slip"] = true
			game.slipped()
		return "miss"
	var from := (by.position - position) if by else (p - position)
	from.y = 0.0
	var front := absf(wrapf(turned(from) - yaw, -PI, PI)) < 1.35
	dmg *= help
	if state == "stand" and guard and front:
		if guard_age < PARRY and m.get("parry", true) and by and by.has_method("thrown"):
			game.parried(p)
			by.thrown()
			stop = 0.10
			rest = 0.0
			taken = 0.42
			taken_as = "shield_bash" if Moves.ARMS[arm].left != "" else "cut_parry"
			fig.actor.over(taken_as, {again = true, from = 0.18 if Moves.ARMS[arm].left != "" else 0.0, rate = 1.2, join = 0.08})
			return "parry"
		var kept: float = Moves.ARMS[arm].guard
		spend(dmg * (1.15 - kept * 0.5) + float(m.get("drain", 0.0)))
		hp -= dmg * (1.0 - kept)
		game.blocked(p)
		vel = -from.normalized() * (3.0 + dmg * 0.04)
		slide(vel * 0.03)
		jolted(from, 2.0 + dmg * 0.05)
		if hp <= 0.0:
			die("blow")
			return "hit"
		if wind <= 0.0:
			guard = false
			to("open")
			still()
			fig.layer("", false)
			fig.play("shield_break", 0.0, 0.05, 0.95)
			game.sounds.at("break", position, -2.0)
			game.shake(0.3)
		else:
			taken = 0.38
			taken_as = "shield_take" if Moves.ARMS[arm].left != "" else ""
			if taken_as != "": fig.actor.over(taken_as, {again = true, rate = 1.3, join = 0.06})
		return "block"
	hp -= dmg
	game.hurt(dmg, on_body(p))
	flash = 0.85
	jolted(from, 10.0 + minf(6.0, dmg * 0.2))
	hit_from = from
	if hp <= 0.0:
		die("blow")
		return "hit"
	var knock: int = m.get("knock", 0)
	if state == "act" and move.has("tough") and mt >= move.tough[0] and mt <= move.tough[1] and knock < 2: return "hit"
	guard = false
	still()
	fig.layer("", false)
	if knock < 2: shoved(-from.normalized() * 4.0, 15.0)
	else:
		fig.tread.stop(fig)
		vel = -from.normalized() * 7.0
		loose = true
	if knock >= 2:
		yaw = turned(from)
		to("down")
		fig.play("knock_back", 0.0, 0.05, 1.0)
	elif knock == 1 and dmg > 24.0:
		to("open")
		st = 0.45
		fig.play("shield_break", 0.0, 0.05, 1.3)
	else:
		to("hurt")
		fig.play("hurt_chest" if game.luck.randf() < 0.6 else "hurt_head", 0.0, 0.04, 0.95)
	return "hit"
var hit_from := Vector3.FORWARD
func die(how: String) -> void:
	hp = 0.0
	guard = false
	still()
	fig.layer("", false)
	to("dead")
	loose = how == "sea"
	fig.tread.stop(fig)
	fig.both_goal = 0.0
	fig.play("fall_face" if how == "blow" and absf(wrapf(turned(hit_from) - yaw, -PI, PI)) > 1.8 else "die_back", 0.0, 0.10, 1.15)
	game.fell(how)
func kneel(down: bool) -> void:
	still()
	guard = false
	fig.layer("", false)
	to("kneel" if down else "rise")
	fig.play("fix_kneel", 0.0 if down else 4.4, 0.18, 1.2)
