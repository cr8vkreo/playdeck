extends "res://fighter.gd"
# Somebody else's head: waits for a turn, walks round you, shows a blow and gives it.
# A string is what they do in one go. "!" cannot be held off by the arms: get out of the way.
const KINDS := {
	tee = {who = "tee", name = "Runner", hp = 46.0, tip = 46.0, stance = "brawl_idle", speed = 1.0, guard = 0.10, wind = 0.56, strings = [["brawl_jab"], ["brawl_jab", "brawl_cross"], ["brawl_cross"], ["low"]]},
	stripe = {who = "stripe", name = "Collector", hp = 54.0, tip = 52.0, stance = "brawl_idle", speed = 1.0, guard = 0.18, wind = 0.52, strings = [["long_jab", "straight"], ["hook_r"], ["brawl_jab", "hook"], ["low_l", "straight"]]},
	vest = {who = "vest", name = "Dock hand", hp = 66.0, tip = 60.0, stance = "brawl_idle", speed = 1.1, guard = 0.22, wind = 0.52, strings = [["mid_l"], ["round"], ["low", "high"], ["long_jab", "round"], ["front"]]},
	suit = {who = "suit", name = "Clerk", hp = 72.0, tip = 72.0, stance = "brawl_idle", speed = 1.1, guard = 0.42, wind = 0.46, strings = [["long_jab", "straight", "hook"], ["body", "upper"], ["lunge"], ["long_jab", "side"]]},
	boiler = {who = "boiler", name = "Loader", hp = 120.0, tip = 105.0, stance = "brawl_idle", speed = 0.78, guard = 0.05, wind = 0.70, heavy = true, strings = [["hook_r"], ["upper"], ["!grab"], ["hook_r", "upper"]]},
	hask = {who = "hask", name = "BUTCHER HASK", under = "He collects for the Ledger", hp = 330.0, tip = 150.0, stance = "sword_idle", speed = 0.92, guard = 0.16, wind = 0.58, heavy = true, boss = true, thing = "cleaver", strings = [["swing", "swing_b"], ["smash"], ["swing", "swing_b", "smash"], ["!grab"]], more = [["swing", "swing_b", "swing", "smash"], ["!lunge", "smash"], ["!grab"], ["smash", "smash"]]},
	pell = {who = "pell", name = "SISTER PELL", under = "She keeps the dye house", hp = 300.0, tip = 130.0, stance = "spear_idle", speed = 1.25, guard = 0.34, wind = 0.48, boss = true, thing = "staff", strings = [["thrust", "sweep"], ["thrust", "thrust"], ["sweep"], ["round"]], more = [["thrust", "thrust", "!over"], ["sweep", "great"], ["round", "thrust", "sweep"], ["!over"]]},
	vane = {who = "vane", name = "MR. VANE", under = "He wrote the Ledger", hp = 380.0, tip = 150.0, stance = "brawl_idle", speed = 1.15, guard = 0.45, wind = 0.44, boss = true, strings = [["long_jab", "cross", "hook"], ["side"], ["low", "high"], ["body", "upper"]], more = [["long_jab", "cross", "hook", "round"], ["!lunge", "upper"], ["low", "high", "!side"], ["round", "mid_l", "hook_r"]]},
}
var kind := "tee"
var k := {}
var here := false                  # has seen you
var turn_ := false                 # it is this one's turn to attack
var string: Array = []
var red := false                   # this blow goes through a guard
var rest := 1.0
var slot := 0.0
var ring_at := 2.9
var mood := 0.0
var phase := 1
var bar := 0.0                     # how long the bar over the head still shows
var ghost := 1.0
var armed_first := ""
var pose := "idle"                 # what they do before they see you
var tried := 0
var luck := RandomNumberGenerator.new()
var after := 0.0
func be(kind_: String, thing := "", paint := {}) -> void:
	kind = kind_
	k = KINDS[kind_]
	make(k.who, paint)
	hp = k.hp
	hp_max = hp
	tip_max = k.tip
	stance = k.stance
	hurt_look = 1.0
	var t: String = thing if thing != "" else k.get("thing", "")
	if t != "": arm(t)
func arm(t: String) -> void:
	take(t)
	armed_first = t
	stance = {one = "sword_idle", two = "great_idle", staff = "spear_idle"}[way_held()]
func strings_() -> Array:
	if held != "" and not k.has("boss"): return {one = [["swing"], ["swing", "swing_b"], ["poke"], ["smash"]], two = [["great_b"], ["great"], ["over"]], staff = [["thrust"], ["sweep"], ["thrust", "sweep"]]}[way_held()]
	if k.has("boss") and k.has("thing") and held == "": return [["straight", "hook"], ["hook_r"], ["front"], ["!grab"]]
	return k.more if phase == 2 else k.strings
func rest_pose() -> String: return pose if not here else "idle"
func wake() -> void:
	if here or not alive(): return
	here = true
	ready_ = true
	rest = luck.randf_range(0.5, 1.2)
func think(dt: float) -> void:
	bar = maxf(0.0, bar - dt)
	ghost = maxf(hp / hp_max, ghost - dt * 0.5)
	if not alive() or not here: return
	var you: Node3D = game.you
	face = you
	ready_ = true
	mood -= dt
	rest -= dt
	var d := to(you)
	var far := d.length()
	match state:
		"stand", "guard":
			if state == "guard":
				turn_to(you.position, 8.0, dt)
				vel = vel.move_toward(Vector3.ZERO, dt * 12.0)
				if clock > long: stand()
				return
			turn_to(you.position, 8.0, dt)
			if not string.is_empty():
				after -= dt
				if after <= 0.0: go_on_(far)
				elif far > first_reach() + 0.45: vel = vel.move_toward(d / far * 2.4 * float(k.speed), dt * 14.0)
				else: vel = vel.move_toward(Vector3.ZERO, dt * 14.0)
				return
			if turn_ and rest <= 0.0 and you.alive() and not you.state in ["down", "pair", "rise"]:
				var r := first_reach_of(plan)
				if plan.is_empty():
					var all := strings_()
					plan = all[luck.randi() % all.size()]
					return
				if far <= r + (1.15 if not k.has("heavy") else 0.8):
					string = plan.duplicate()
					plan = []
					go_on_(far)
				else: vel = vel.move_toward(d / maxf(far, 0.01) * (4.2 if far > 4.0 else 3.1) * float(k.speed), dt * 14.0)
				return
			circle(d, far, dt)
		"blow":
			vel = Vector3.ZERO
			if blow_name == "grab_":
				if clock < 0.5: turn_to(you.position, 5.0, dt)
				return
			var t := wind_left()
			turn_to(you.position, 7.0 if t > 0.16 else 1.2, dt)
			if t <= 0.0 and actor.rate < 1.0: actor.rate = 1.0
			if actor.frame() >= float(actor.info.live[1]) + 5.0:
				if not string.is_empty() and far < 2.6: go_on_(far)
				elif actor.may_leave(): finish()
		_: vel = vel.move_toward(Vector3.ZERO, dt * 12.0)
var plan: Array = []
func first_reach() -> float: return first_reach_of(string)
func first_reach_of(s: Array) -> float:
	if s.is_empty(): return 1.2
	var n: String = str(s[0]).trim_prefix("!")
	return 1.0 if n == "grab" else reach_of(n)
func go_on_(_far: float) -> void:
	var n: String = string.pop_front()
	red = n.begins_with("!")
	n = n.trim_prefix("!")
	if n == "grab":
		grab()
		return
	var i := Clips.info(Blows.ALL[n].clip)
	var t: float = float(k.wind) * game.wind_scale() * (0.80 if state == "blow" else 1.0) * (0.88 if phase == 2 else 1.0) * (1.22 if red else 1.0)
	strike(n, clampf(float(i.hit) / Clips.FPS / t, 0.35, 0.99), game.you)
	game.shown(self, t)
# Both arms come for you. Held by them, you take a knee to the ribs.
func grab() -> void:
	loose()
	enter("blow")
	blow = {clip = "push_soft", hurt = 20.0, tip = 26.0, does = "stagger", push = 0.4, grab = true}
	blow_name = "grab_"
	landed = false
	actor.play("push_soft", {from = 0.0, rate = 0.5, join = 0.30})
	game.shown(self, 0.62)
func finish() -> void:
	string = []
	rest = luck.randf_range(0.7, 1.5) * game.rest_scale() * (0.7 if phase == 2 else 1.0)
	game.turn_over(self)
	stand()
func circle(d: Vector3, far: float, dt: float) -> void:
	if mood <= 0.0:
		mood = luck.randf_range(1.2, 2.8)
		slot += luck.randf_range(-0.7, 0.7)
		ring_at = luck.randf_range(2.5, 3.4) + (0.5 if held != "" and way_held() != "one" else 0.0)
	var way := d / maxf(far, 0.01)
	var goal: Vector3 = game.you.position + Vector3(sin(slot), 0, cos(slot)) * ring_at
	var g := goal - position
	g.y = 0.0
	var v := g.limit_length(1.0) * (1.5 if far < 4.5 else 3.4) * float(k.speed)
	if far < ring_at - 0.5: v -= way * 1.4
	if g.length() < 0.25: v = Vector3.ZERO
	vel = vel.move_toward(v, dt * 7.0)
# Whether the arms are up in time against your blow.
func covers() -> bool:
	if not state in ["stand", "guard"] or red or not here: return false
	if state == "guard": return true
	var c: float = k.guard + minf(0.3, tried * 0.07) + (0.12 if phase == 2 else 0.0)
	return luck.randf() < c * game.guard_scale()
func tick(dt: float) -> void:
	if blow_name == "grab_" and state == "blow" and frozen <= 0.0:
		var you: Node3D = game.you
		var d := to(you)
		var g := smoothstep(0.35, 0.62, clock)
		if clock > 0.35 and clock < 0.95: slide_by = d.normalized() * 2.6 if d.length() > 0.78 else Vector3.ZERO
		else: slide_by = Vector3.ZERO
		if not landed and clock > 0.55 and clock < 0.95 and d.length() < 0.95 and ahead().dot(d.normalized()) > 0.5: game.grabbed(self, you)
		elif clock > 1.35: finish()
		grip = g if clock < 1.0 else maxf(0.0, 1.0 - (clock - 1.0) * 4.0)
	else:
		slide_by = Vector3.ZERO
		grip = 0.0
	super(dt)
var slide_by := Vector3.ZERO
var grip := 0.0
func close_in(dt: float) -> void:
	if blow_name == "grab_": slide = slide_by
	else: super(dt)
func hands_(dt: float) -> void:
	super(dt)
	if grip > 0.0 and state == "blow":
		var you: Node3D = game.you
		for s: String in ["l", "r"]:
			var at_: Vector3 = you.actor.spot(7 if s == "r" else 11, Vector3(0, 0.05, 0))
			actor.reach[s] = [at_, grip]
