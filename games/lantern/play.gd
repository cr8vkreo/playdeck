extends Node3D
# A street, the people in it, and what happens when they meet. No picture is
# needed to run it: every rule lives here, and the checks run it blind.
signal told(what: String, more: Variant)
const Aim := preload("aim.gd")
const You := preload("res://you.gd")
const Foe := preload("res://foe.gd")
const Things := preload("res://things.gd")
const Blows := preload("res://blows.gd")
const Hits := preload("res://hits.gd")
const Clips := preload("res://moves.gd")
const Cam := preload("res://cam.gd")
const Fx := preload("res://fx.gd")
const Stage := preload("res://stage.gd")
const Story := preload("res://story.gd")
const Someone := preload("res://fighter.gd")
const EASE := [["STUDENT", "They show their blows longer and hit softer", 1.28, 0.6, 1.5], ["DISCIPLE", "As it was meant", 1.0, 1.0, 1.0], ["MASTER", "Quick, hard, and they do not wait", 0.84, 1.45, 0.65]]
var ring: Node
var sounds: Node
var cups: RefCounted
var things: RefCounted
var cam := Cam.new()
var fx := Fx.new()
var aim := Aim.new()
var stage := Stage.new()
var you: Node3D
var foes: Array = []
var ease_ := 1
var time := 0.0
var slow := 1.0                    # slow motion
var slow_t := 0.0
var chapter := 0
var fight_ := -1                   # which fight of the chapter is on
var done := 0                      # how many are over
var queue: Array = []              # who still comes in this fight
var flames := 5
var boss: Node3D = null
var loose_things: Array = []       # {name, node, pos, vel, spin, lie}
var score := {}
var busy := {}                     # both together: {how, a, b, t, ...}
var luck := RandomNumberGenerator.new()
var fall_t := -1.0
var over_ := false
var scene := {}                    # a scene is on: {t, long, ...}
var hint := ""
var open_foe: Node3D = null        # who can be thrown now
var folk := {}                     # people of a scene
var beats: Array = []
var walks := {}                    # who walks where in a scene
var after_ := Callable()
var seen := {}                     # scenes you already saw tonight
var with_scenes := true
var over_t := -1.0                 # since the last one of the chapter fell
var tide := 0
var tide_t := 0.0
func _ready() -> void: luck.randomize()
func build() -> void:
	Clips.open("res://moves.txt")
	things = Things.new("res://kit")
	fx.game = self
	add_child(fx)
	aim.game = self
	add_child(aim)
	cam.game = self
	add_child(cam)
	stage.game = self
	add_child(stage)
	you = You.new()
	you.game = self
	add_child(you)
	you.make("ren")
func wind_scale() -> float: return EASE[ease_][2]
func hurt_scale() -> float: return EASE[ease_][3]
func rest_scale() -> float: return EASE[ease_][4]
func guard_scale() -> float: return [0.6, 1.0, 1.35][ease_]
# ---- places
func keep_in(p: Vector3, r: float) -> Vector3: return stage.keep_in(p, r)
func floor_at(p: Vector3) -> float: return stage.floor_at(p)
# Eyes on one of them, or on nobody again.
func lock_on() -> void:
	if you.lock:
		you.lock = null
		return
	var least := INF
	var look := -cam.basis.z
	for f: Node3D in foes:
		if not f.alive() or not f.here: continue
		var d: Vector3 = f.position - you.position
		if d.length() > 12.0: continue
		var bad: float = d.length() * 0.25 + (1.0 - Vector3(d.x, 0, d.z).normalized().dot(Vector3(look.x, 0, look.z).normalized())) * 4.0
		if bad < least:
			least = bad
			you.lock = f
func nearest(w: Node3D, most: float) -> Node3D:
	var best: Node3D = null
	for f: Node3D in foes:
		if not f.alive() or not f.here: continue
		var d: float = w.to(f).length()
		if d < most:
			most = d
			best = f
	return best
# ---- a chapter
func clear_() -> void:
	for f: Node3D in foes: f.queue_free()
	for l: Dictionary in loose_things: l.node.queue_free()
	foes.clear()
	loose_things.clear()
	queue.clear()
	busy = {}
	boss = null
	open_foe = null
	fight_ = -1
	done = 0
	over_ = false
	fall_t = -1.0
	scene = {}
	cam.scene = {}
	beats = []
	walks = {}
	for n: String in folk: folk[n].queue_free()
	folk = {}
	over_t = -1.0
	tide = 0
	tide_t = 2.0
	hint = ""
	slow = 1.0
	slow_t = 0.0
func begin(c: int, from := 0) -> void:
	clear_()
	chapter = c
	stage.load_(Story.CHAPTERS[c].place)
	score = {time = 0.0, hits = 0, taken = 0.0, parries = 0, throws = 0, best = 0, falls = 0, down = 0}
	you.hp_max = 100.0 + (20.0 if you.gifts.has("iron") else 0.0)
	you.hp = you.hp_max
	you.tip = 0.0
	you.focus = 0.0
	you.burning = 0.0
	you.streak = 0
	if you.held != "": you.lose()
	you.riding = false
	you.fling = Vector3.ZERO
	you.vel = Vector3.ZERO
	you.lock = null
	you.stand()
	done = from
	var at: Array = Story.CHAPTERS[c].start if from == 0 else Story.CHAPTERS[c].fights[from - 1].rest
	you.position = Vector3(at[0], 0, at[1])
	you.yaw = 0.0
	you.actor.play("idle", {join = 0.01})
	for i in Story.CHAPTERS[c].fights.size():
		stage.gate(i, i < from, true)
		if i >= from: people(i)
	if Story.CHAPTERS[c].has("endless"): for i in stage.gates.size(): stage.gate(i, false, true)
	for t: Array in Story.CHAPTERS[c].things: drop(t[0], Vector3(t[1], 0.02, t[2]), true)
	cam.snap()
	if from == 0 and Story.CHAPTERS[c].has("open"): once("c%d" % c, Story.CHAPTERS[c].open, Callable())
# Those who already stand there when you come; the others wait out of sight.
func people(i: int) -> void:
	for f: Dictionary in Story.CHAPTERS[chapter].fights[i].foes: if f.get("wait", 0) == 0: come(f, i)
func come(f: Dictionary, i: int) -> Node3D:
	var n := Foe.new()
	n.game = self
	n.luck.seed = luck.randi()
	add_child(n)
	n.be(f.kind, f.get("thing", ""), f.get("paint", {}))
	n.position = Vector3(f.at[0], 0, f.at[1])
	n.yaw = deg_to_rad(f.get("turn", 180.0))
	n.pose = f.get("pose", "idle")
	n.slot = luck.randf_range(0, TAU)
	n.set_meta("fight", i)
	n.rotation.y = n.yaw
	n.actor.play(n.pose)
	foes.append(n)
	if n.k.has("boss"): boss = n
	return n
# The endless night: a wave, a breath, the next one.
func night(dt: float) -> void:
	if fight_ < 0: fight_ = 0
	if living() > 0: return
	tide_t -= dt
	if tide_t > 0.0: return
	if tide > 0:
		you.hp = minf(you.hp_max, you.hp + 18.0)
		told.emit("tide_over", tide)
	tide += 1
	tide_t = 2.4
	for f: Node3D in foes.duplicate():
		if f.resting:
			foes.erase(f)
			f.queue_free()
	var t: Array = Story.TIDES[(tide - 1) % Story.TIDES.size()].duplicate()
	for i in (tide - 1) / Story.TIDES.size(): t.append(["tee", "stripe", "vest", "suit"][luck.randi() % 4])
	var near := you.position.z > -10.0
	for i in t.size():
		var n := come({kind = t[i], at = [(i - (t.size() - 1) * 0.5) * 1.3, -16.4 + (i % 2) * 0.8 if near else 1.6 - (i % 2) * 0.8], turn = 180.0 if near else 0.0, thing = ["pipe", "bat", "staff"][luck.randi() % 3] if t[i] != "boiler" and luck.randf() < 0.08 * tide else ""}, 0)
		n.wake()
	told.emit("tide", tide)
# ---- scenes: the camera walks, people speak, somebody does something
func once(id: String, list: Array, after: Callable) -> void:
	if seen.has(id) or not with_scenes:
		if after.is_valid(): after.call()
		return
	seen[id] = true
	show_(list, after)
func show_(list: Array, after: Callable) -> void:
	beats = list.duplicate()
	after_ = after
	you.vel = Vector3.ZERO
	if you.state in ["blow", "guard", "dodge"]: you.stand()
	told.emit("scene", true)
	next_beat()
static func v3(a: Array) -> Vector3: return Vector3(a[0], a[1], a[2])
func next_beat() -> void:
	if beats.is_empty():
		scene_over()
		return
	var b: Dictionary = beats.pop_front()
	if b.has("place"): stage.load_(b.place)
	var o := Vector3.ZERO
	if b.has("near") and boss and is_instance_valid(boss):
		o = boss.actor.spot(1)
		o.y = 0.0
	for n: String in b.get("drop", []):
		walks.erase(folk[n])
		folk[n].queue_free()
		folk.erase(n)
	for n: String in b.get("hide", []): who_(n).visible = false
	for n: String in b.get("bring", []): who_(n).visible = true
	for n: String in b.get("cast", {}):
		var c: Dictionary = b.cast[n]
		var w := Someone.new()
		w.game = self
		add_child(w)
		w.make(c.who, c.get("paint", {}))
		w.position = Vector3(c.at[0], 0, c.at[1])
		w.yaw = deg_to_rad(c.turn)
		w.rotation.y = w.yaw
		if c.has("clip"):
			w.enter("play", 1.0)
			w.actor.play(c.clip)
		folk[n] = w
	scene = {time = 0.0, long = b.long, todo = b.get("do", []).duplicate(true)}
	cam.scene = {from = o + v3(b.from), to = o + v3(b.to), look = o + v3(b.look), look2 = o + v3(b.get("look2", b.look)), time = 0.0, long = b.long, fov = b.get("fov", 45.0)}
	told.emit("say", b.get("say", []))
func scene_over() -> void:
	beats = []
	if not busy.is_empty():
		for w: Node3D in [busy.a, busy.b]:
			w.let_go()
			w.stand()
		busy = {}
	you.visible = true
	for n: String in folk: folk[n].queue_free()
	folk = {}
	walks = {}
	scene = {}
	cam.scene = {}
	cam.snap()
	told.emit("say", [])
	told.emit("scene", false)
	var f := after_
	after_ = Callable()
	if f.is_valid(): f.call()
func skip() -> void: if not scene.is_empty() and scene.time > 0.3: scene_over()
func who_(n: String) -> Node3D: return you if n == "ren" else boss if n == "boss" else folk[n]
func act_out(d: Array) -> void:
	var w := who_(d[1])
	match d[2]:
		"play":
			w.enter("play")
			w.actor.play(d[3], {join = 0.25})
		"walk": walks[w] = Vector3(d[3][0], 0, d[3][1])
		"turn": w.set_meta("turn", deg_to_rad(d[3]))
		"hits":
			w.enter("play")
			w.actor.play(d[4], {join = 0.15})
			scene.todo.append([d[0] + float(Clips.info(d[4]).hit) / Clips.FPS, d[3], "struck", d[1]])
		"struck":
			var way: Vector3 = who_(d[3]).to(w).normalized()
			fx.blow(w.actor.spot(5), way, true, false, false)
			sounds.at("hit_big", w.actor.spot(5), 0.0)
			w.fall(way, "die")
			w.hp = 0.0
			cam.kick(0.3, way)
		"pair":
			var o := who_(d[3])
			var e := Clips.info(d[4] + "_a")
			w.position = Vector3(0.0, 0, 0.9)
			w.yaw = 0.0
			var frame := Transform3D(Basis(Vector3.UP, w.yaw), w.position)
			frame.origin -= frame.basis * Vector3(-e.place[0], 0, -e.place[1])
			w.hold_on(frame, d[4] + "_a")
			o.hold_on(frame, d[4] + "_b")
			busy = {a = w, b = o, how = d[4], frame = frame, t = 0.0, scene = true}
func scene_step(dt: float) -> void:
	scene.time += dt
	for d: Array in scene.todo.duplicate():
		if scene.time < float(d[0]): continue
		scene.todo.erase(d)
		act_out(d)
	for w: Node3D in walks:
		var d: Vector3 = walks[w] - w.position
		d.y = 0.0
		if w.state == "play": w.stand()
		w.vel = w.vel.move_toward(d.normalized() * 1.5 if d.length() > 0.2 else Vector3.ZERO, dt * 5.0)
		w.turn_to(walks[w], 5.0, dt)
	if boss and boss.has_meta("turn"): boss.yaw = rotate_toward(boss.yaw, boss.get_meta("turn"), dt * 3.0)
	for n: String in folk: folk[n].tick(dt)
	if not busy.is_empty() and busy.has("scene"):
		for w: Node3D in [busy.a, busy.b]: w.mount(busy.frame)
	if scene.time >= scene.long: next_beat()
func start_fight(i: int) -> void:
	fight_ = i
	queue = Story.CHAPTERS[chapter].fights[i].foes.filter(func (f: Dictionary) -> bool: return f.get("wait", 0) > 0)
	for f: Node3D in foes: if f.get_meta("fight") == i: f.wake()
	told.emit("fight", i)
func living() -> int: return foes.filter(func (f: Node3D) -> bool: return f.alive() and f.get_meta("fight") == fight_).size()
func story(dt: float) -> void:
	var all: Array = Story.CHAPTERS[chapter].fights
	if Story.CHAPTERS[chapter].has("endless"):
		night(dt)
		return
	if over_t >= 0.0:
		over_t += dt
		if over_t > 2.6:
			over_t = -1.0
			once("e%d" % chapter, Story.CHAPTERS[chapter].close, func () -> void: told.emit("chapter", chapter))
		return
	if fight_ < 0:
		if done < all.size() and you.position.z < all[done].line and not you.state in ["pair", "down"]:
			var i := done
			if all[i].has("open"): once("f%d.%d" % [chapter, i], all[i].open, start_fight.bind(i))
			else: start_fight(i)
		return
	var n := living()
	var came := false
	for f: Dictionary in queue:
		if n <= int(f.wait) - 1:
			var w := come(f, fight_)
			w.wake()
			came = true
			f = f.duplicate()
		if came:
			queue.erase(queue.filter(func (q: Dictionary) -> bool: return q.at == f.at and q.kind == f.kind)[0])
			break
	if n == 0 and queue.is_empty() and busy.is_empty():
		var i := fight_
		fight_ = -1
		done = i + 1
		stage.gate(i, true)
		turns.clear()
		you.hp = minf(you.hp_max, you.hp + 15.0)
		told.emit("cleared", i)
		if done >= all.size(): over_t = 0.0
# ---- who may attack now
var turns: Array = []
func manage(_dt: float) -> void:
	turns = turns.filter(func (f: Node3D) -> bool: return is_instance_valid(f) and f.alive() and f.turn_)
	var most: int = [1, 2, 2][ease_]
	if foes.size() < 2: most = 1
	if turns.size() >= most: return
	var c := foes.filter(func (f: Node3D) -> bool: return f.alive() and f.here and not f.turn_ and f.state == "stand" and f.rest <= 0.0)
	if c.is_empty(): return
	c.sort_custom(func (a: Node3D, b: Node3D) -> bool: return a.to(you).length() + a.tried * 0.4 < b.to(you).length() + b.tried * 0.4)
	var f: Node3D = c[0]
	if turns.size() == 1 and luck.randf() > 0.02: return             # the second one does not come at once
	f.turn_ = true
	f.tried += 1
	turns.append(f)
func turn_over(f: Node3D) -> void:
	f.turn_ = false
	f.plan = []
	turns.erase(f)
# ---- a blow meets somebody
func blows(w: Node3D) -> void:
	if w.state != "blow" or w.blow.is_empty() or w.frozen > 0.0 or w.blow_name == "grab_": return
	var there: Array = (foes if w == you else [you]).filter(func (o: Node3D) -> bool: return o.alive() and not o.state in ["down", "pair", "rise"] and o.safe <= 0.0)
	if not w.blow.has("hold") and w.actor.frame() < float(Clips.info(w.blow.clip).hit) - 5.0:
		w.hit.last = w.hit.edge()
		return
	var by := {}
	for o: Node3D in there: by[o.actor] = o
	for h: Dictionary in w.hit.test(by.keys()): meet(w, by[h.who], h)
static func high(p: String) -> bool: return p == "head"
func meet(w: Node3D, o: Node3D, h: Dictionary) -> void:
	var b: Dictionary = w.blow
	var way: Vector3 = w.to(o)
	way = way.normalized() if way.length() > 0.01 else w.ahead()
	w.landed = true
	var facing: bool = o.ahead().dot(-way) > 0.1
	var limb := 13
	if not b.has("hold"): limb = Clips.NAMES.find(Clips.info(b.clip).limb)
	if o == you:
		if facing and you.state in ["guard", "stand", "blow"] and you.guard_up and you.guard_t <= you.parry_for * (1.35 if you.gifts.has("eye") else 1.0):
			parry(w, h, limb)
			return
		if facing and you.state == "guard" and not w.red:
			covered(w, you, h, way)
			return
	elif facing and o.covers():
		covered(w, o, h, way)
		return
	hurt(w, o, h, way)
func hurt(w: Node3D, o: Node3D, h: Dictionary, way: Vector3) -> void:
	var b: Dictionary = w.blow
	var much: float = b.hurt * luck.randf_range(0.92, 1.08)
	var tips: float = b.tip
	if w == you:
		much *= you.might * (1.4 if you.burning > 0.0 else 1.0)
		you.focus = minf(3.0, you.focus + 0.045 + (0.03 if b.has("big") else 0.0))
		you.streak += 1
		score.hits += 1
		score.best = maxi(score.best, you.streak)
	else:
		much *= hurt_scale()
		you.streak = 0
		score.taken += much
	if high(h.part): much *= 1.15
	o.hp = maxf(0.0, o.hp - much)
	o.tip = minf(o.tip_max, o.tip + tips)
	o.since_tip = 0.0
	o.flash = 0.22
	o.last_from = way
	var stop := 0.075 if b.has("big") else 0.045
	w.frozen = stop
	o.frozen = stop
	var push := way
	if h.way is Vector3 and Vector3(h.way.x, 0, h.way.z).length() > 0.3: push = (way * 1.4 + Vector3(h.way.x, 0, h.way.z).normalized() * 0.6).normalized()
	o.bump(push if b.has("kick") or not high(h.part) else (Vector3(h.way.x, 0, h.way.z) + way * 0.4).normalized(), 1.35 if b.has("big") else 0.85, high(h.part))
	fx.blow(h.place, h.way, b.has("big"), b.has("hold"), b.has("fire") or w == you and you.burning > 0.0)
	sounds.at("hit_big" if b.has("big") else "hit", h.place, 0.0 if b.has("big") else -3.0)
	if b.has("hold"): sounds.at("wood" if w.way_held() != "one" else "pipe", h.place, -5.0)
	sounds.at("grunt", o.position + Vector3.UP * 1.6, -7.0, 0.82 if o.size > 1.05 else 1.18 if o.who == "pell" else 1.0, 0.02)
	cam.kick(0.30 if b.has("big") else 0.14, push)
	if w == you or o == you: ring.buzz(0.25, 0.7 if b.has("big") else 0.25, 0.11)
	if b.has("hold") and w == you:
		w.held_left -= 1
	if o != you: o.bar = 4.0
	if o.hp <= 0.0:
		killed(w, o, push, b)
		return
	if o == you:
		told.emit("hurt", much)
		react(o, b, push)
		if o.tip >= o.tip_max:
			o.tip = 0.0
			o.fall(push, "down")
		return
	if o.tip >= o.tip_max and o.state != "open":
		unbalance(o)
		return
	if o.state == "open": return
	react(o, b, push)
func react(o: Node3D, b: Dictionary, push: Vector3) -> void:
	var does: String = b.does
	var heavy: bool = o != you and o.k.has("heavy")
	if o != you and o.state == "blow" and heavy and not b.has("big"): return            # does not stop for a slap
	if o != you and o.k.has("boss") and does in ["down", "sweep", "spin"]: does = "stagger"
	if heavy and does == "down" and not b.has("fire"): does = "stagger"
	if o != you:
		o.string = []
		if o.turn_ and does != "flinch": turn_over(o)
	match does:
		"flinch": o.reel(push, b.push, 0.26)
		"stagger": o.reel(push, b.push, 0.42)
		"spin":
			o.reel(push, b.push, 0.50)
			o.bend_v.z += 9.0 * (1.0 if luck.randf() < 0.5 else -1.0)
		"sweep":
			if o == you or o.tip < o.tip_max * 0.45: o.reel(push, 0.2, 0.36)
			else: o.fall(push, "sweep")
		_: o.fall(push * float(b.push) * 0.75, "down")
	if o.state == "down": sounds.at("body", o.position, -2.0, 1.0, 0.34)
	if o != you and o.held != "" and does in ["down"] and not o.k.has("boss"): fly_off(o, push)
func unbalance(o: Node3D) -> void:
	o.string = []
	if o.turn_: turn_over(o)
	o.broken(2.6 if not o.k.has("boss") else 2.2)
	sounds.at("break", o.position, 0.0)
	fx.ring_(o.position + Vector3(0, 1.1, 0), Color(1.0, 0.72, 0.30))
	slow_down(0.35, 0.22)
	told.emit("open", o)
func covered(w: Node3D, o: Node3D, h: Dictionary, way: Vector3) -> void:
	var b: Dictionary = w.blow
	sounds.at("block", h.place, -3.0)
	fx.puff(h.place, 5)
	w.frozen = 0.045
	o.frozen = 0.045
	o.bump(way, 0.45, false)
	o.tip = minf(o.tip_max, o.tip + float(b.tip) * (1.25 if o == you else 0.8))
	o.since_tip = 0.0
	cam.kick(0.08, way)
	if o == you:
		if o.tip >= o.tip_max:
			o.tip = o.tip_max * 0.3
			o.broken(0.9)
			told.emit("guard_broken", null)
			sounds.at("break", o.position)
		else: o.steps.go(o.actor, way * float(b.push) * 0.6, 0.2, 0.03)
		return
	o.bar = 4.0
	if o.tip >= o.tip_max: unbalance(o)
	else:
		o.loose()
		o.enter("guard", 0.45)
		o.steps.go(o.actor, way * float(b.push) * 0.6, 0.2, 0.03)
		o.rest = minf(o.rest, 0.15)
func parry(w: Node3D, h: Dictionary, limb: int) -> void:
	sounds.at("parry", h.place, 0.0)
	fx.spark(h.place)
	score.parries += 1
	cups.count("parries", 1, "hands", 50)
	you.focus = minf(3.0, you.focus + 0.22)
	you.tip = maxf(0.0, you.tip - 14.0)
	you.safe = maxf(you.safe, 0.16)
	w.tip = minf(w.tip_max, w.tip + 26.0)
	w.since_tip = 0.0
	w.bar = 4.0
	w.frozen = 0.09
	you.frozen = 0.05
	you.turn_to(w.position, 60.0, 0.05)
	var side := "l" if you.to(w).rotated(Vector3.UP, -you.yaw).x + (h.place - you.position).rotated(Vector3.UP, -you.yaw).x < 0.0 else "r"
	you.catch_ = {side = side, who = w, limb = limb, t = 0.34}
	you.bend_v += Vector3(0.6, 0, 3.5 if side == "l" else -3.5)
	var away: Vector3 = -w.to(you).normalized()
	cam.kick(0.12, away)
	slow_down(0.45, 0.12)
	ring.buzz(0.5, 0.2, 0.09)
	if you.gifts.has("mirror"): w.hp = maxf(1.0, w.hp - 6.0)
	if w.tip >= w.tip_max: unbalance(w)
	elif w.string.is_empty() or not w.k.has("boss"):
		w.string = []
		if w.turn_: turn_over(w)
		w.reel(away, 0.45, 0.62)
		w.bend_v += Vector3(-3.0, 0, 5.0 if side == "l" else -5.0)
	told.emit("parry", null)
func killed(w: Node3D, o: Node3D, push: Vector3, b: Dictionary) -> void:
	if o == you:
		o.fall(push * 0.6, "die")
		fall_t = 0.0
		score.falls += 1
		slow_down(0.3, 0.7)
		sounds.play("fallen", -2.0)
		told.emit("fallen", null)
		return
	if o.k.has("boss") and o.phase == 1:
		o.phase = 2
		o.hp = o.hp_max * 0.5
		o.hp_max *= 0.5
		o.ghost = 1.0
		unbalance(o)
		o.tip = o.tip_max
		told.emit("phase", o)
		return
	if o.turn_: turn_over(o)
	if o.held != "": fly_off(o, push)
	o.fall(push * (1.1 if b.has("big") else 0.55), "die" if not b.has("big") else "down")
	score.down += 1
	cups.count("down", 1, "row", 100)
	sounds.at("body", o.position, -1.0, 1.0, 0.36)
	if o == you.lock: you.lock = null
	if o == open_foe: open_foe = null
	var last := living() == 0 and queue.is_empty()
	if last or o.k.has("boss"): slow_down(0.22, 0.75 if o.k.has("boss") else 0.5)
	if o.k.has("boss"): told.emit("beaten", o)
func slow_down(k: float, t: float) -> void:
	slow = minf(slow, k)
	slow_t = maxf(slow_t, t)
# ---- throws and grabs
const THROWS := [["hip_throw", 0.62, 34.0], ["clinch_knee", 0.36, 30.0]]
func throw_or_push(w: Node3D, way: Vector3) -> void:
	var t: Node3D = null
	var near_ := 2.2
	for f: Node3D in foes:
		if f.alive() and f.state == "open" and w.to(f).length() < near_:
			near_ = w.to(f).length()
			t = f
	if t:
		together(w, t)
		return
	var f: Node3D = w.pick(way)
	if f and w.to(f).length() < 1.5 and not f.state in ["down", "pair", "rise"]:       # a shove with both hands
		w.turn_to(f.position, 60.0, 0.05)
		w.strike("front", 1.0, f)
	else: w.strike("front", 1.0, null)
	w.chain = ""
func together(a: Node3D, b: Node3D) -> void:
	var i := 0 if b.alive() and (b.hp > 0.0) and not b.k.has("heavy") else 1
	var t: Array = THROWS[i]
	var d: Vector3 = a.to(b)
	a.yaw = a.turned(d) if d.length() > 0.05 else a.yaw
	var e := Clips.info(t[0] + "_a")
	var frame := Transform3D(Basis(Vector3.UP, a.yaw), a.position)
	frame.origin -= frame.basis * Vector3(-e.place[0], 0, -e.place[1])
	busy = {a = a, b = b, how = t[0], hit = false, t = 0.0, hurt = t[2], frame = frame}
	b.string = []
	if b.turn_: turn_over(b)
	if b.held != "" and not b.k.has("boss"): fly_off(b, -d.normalized())
	a.hold_on(frame, t[0] + "_a")
	b.hold_on(frame, t[0] + "_b")
	a.safe = 9.0
	score.throws += 1
	cups.count("throws", 1, "throws", 30)
	sounds.at("cloth", a.position, 0.0)
	told.emit("throw", b)
	cam.duel(a, b)
func grabbed(a: Node3D, o: Node3D) -> void:
	if o.safe > 0.0 or o.state in ["down", "pair", "rise"] or not busy.is_empty(): return
	a.landed = true
	a.yaw = a.turned(a.to(o))
	var e := Clips.info("clinch_knee_a")
	var frame := Transform3D(Basis(Vector3.UP, a.yaw), a.position)
	frame.origin -= frame.basis * Vector3(-e.place[0], 0, -e.place[1])
	busy = {a = a, b = o, how = "clinch_knee", hit = false, t = 0.0, hurt = a.blow.get("hurt", 20.0) * hurt_scale(), frame = frame}
	for w: Node3D in [a, o]: if w.held != "" and Blows.THINGS[w.held].way != "one" or w == you and you.held != "": fly_off(w, a.ahead() * -0.6)          # both hands are needed
	a.hold_on(frame, "clinch_knee_a")
	o.hold_on(frame, "clinch_knee_b")
	sounds.at("cloth", a.position)
func both(dt: float) -> void:
	if busy.is_empty() or busy.has("scene"): return
	var a: Node3D = busy.a
	var b: Node3D = busy.b
	busy.t += dt
	a.mount(busy.frame)
	b.mount(busy.frame)
	var land: float = {hip_throw = 1.12, clinch_knee = 0.53}[busy.how]
	if not busy.hit and busy.t >= land:
		busy.hit = true
		var at_: Vector3 = b.chest() if busy.how != "hip_throw" else b.actor.spot(1)
		b.flash = 0.5
		fx.blow(at_, Vector3.DOWN, true, false, false)
		if busy.how == "hip_throw": fx.dust(Vector3(at_.x, b.position.y + 0.05, at_.z), 14)
		sounds.at("slam" if busy.how == "hip_throw" else "hit_big", at_, 2.0)
		cam.kick(0.45, Vector3.DOWN)
		ring.buzz(0.6, 0.9, 0.18)
		var much: float = busy.hurt
		if a == you: much *= you.might * (1.4 if you.burning > 0.0 else 1.0)
		if b != you and not b.k.has("boss"): much = maxf(much, b.hp + 1.0)
		if b != you and b.k.has("boss"): much = maxf(much, b.hp_max * 0.20)
		b.hp = maxf(0.0, b.hp - much)
		if b == you:
			score.taken += much
			told.emit("hurt", much)
	if a.actor.ended or a.actor.time > Clips.length(a.actor.clip) - 0.03 or busy.how == "clinch_knee" and busy.t > 1.15:
		var how: String = busy.how
		busy = {}
		a.let_go()
		b.let_go()
		a.safe = 0.25
		a.stand()
		if a != you: a.finish()
		b.tip = 0.0
		var w: Vector3 = a.to(b).normalized()
		if how == "hip_throw":
			b.down_way = "back"
			b.enter("down", 0.35)
			if b.hp <= 0.0: gone(b)
		elif b.hp <= 0.0:
			b.fall(w, "die")
			if b == you:
				fall_t = 0.0
				score.falls += 1
				told.emit("fallen", null)
			else: gone(b)
		else: b.fall(w * 0.5, "down")
func gone(b: Node3D) -> void:
	if b == you: return
	if b.k.has("boss") and b.phase == 1:
		b.phase = 2
		b.hp_max *= 0.5
		b.hp = b.hp_max
		b.ghost = 1.0
		told.emit("phase", b)
		return
	score.down += 1
	cups.count("down", 1, "row", 100)
	if b == you.lock: you.lock = null
	if b == open_foe: open_foe = null
	if b.k.has("boss"): told.emit("beaten", b)
	if living() == 0 and queue.is_empty(): slow_down(0.3, 0.4)
# The palm throws a wave ahead of it.
func palm(w: Node3D) -> void:
	sounds.play("focus", -2.0)
	slow_down(0.4, 0.28)
	fx.gather(w)
	told.emit("palm", null)
# ---- things that lie about
func drop(n: String, at: Vector3, lies := false, vel := Vector3.ZERO, left := 0) -> void:
	var m: Node3D = things.make(n)
	add_child(m)
	m.position = at
	m.rotation = Vector3(PI * 0.5, luck.randf_range(0, TAU), 0) if lies else Vector3(luck.randf(), luck.randf(), luck.randf())
	loose_things.append({name = n, node = m, vel = vel, lie = lies, left = left, by = null, hit = []})
func fly_off(o: Node3D, push: Vector3) -> void:
	var at: Vector3 = o.actor.spot(13)
	var left: int = o.held_left
	var n: String = o.lose()
	drop(n, at, false, push * 1.2 + Vector3(luck.randf_range(-0.6, 0.6), 2.4, luck.randf_range(-0.6, 0.6)), left)
func shatter(w: Node3D) -> void:
	sounds.at("wood" if w.way_held() != "one" else "pipe", w.position, 0.0)
	fx.puff(w.actor.spot(13), 8)
func thing_near(w: Node3D) -> Dictionary:
	var best := {}
	var most := 1.35
	for l: Dictionary in loose_things:
		if not l.lie: continue
		var d := Vector2(l.node.position.x - w.position.x, l.node.position.z - w.position.z).length()
		if d < most:
			most = d
			best = l
	return best
func use(w: Node3D, way: Vector3) -> void:
	var l := thing_near(w)
	if not l.is_empty() and w.held == "":
		loose_things.erase(l)
		l.node.queue_free()
		w.take(l.name, l.left)
		w.bend_v.x += 5.0
		sounds.at("pick_up", w.position, -4.0)
		told.emit("took", l.name)
		return
	if w.held != "":
		var f: Node3D = w.pick(way)
		var from: Vector3 = w.actor.spot(13)
		var goal: Vector3 = f.chest() if f else from + (way if way.length() > 0.3 else w.ahead()) * 7.0
		if f: w.turn_to(f.position, 60.0, 0.05)
		var d: Vector3 = goal - from
		var left: int = w.held_left - 2
		var n: String = w.lose()
		w.loose()
		w.enter("blow")
		w.blow = Blows.ALL.jab
		w.blow_name = "throw"
		w.landed = true
		w.actor.play("box_cross_long", {from = 0.12, rate = 1.3, join = 0.08})
		drop(n, from + d.normalized() * 0.3, false, d.normalized() * 13.0 + Vector3(0, d.length() * 0.35, 0), maxi(1, left))
		loose_things[-1].by = w
		sounds.at("swing_big", w.position)
		return
	told.emit("nothing", null)
func fly(dt: float) -> void:
	for l: Dictionary in loose_things:
		if l.lie: continue
		var m: Node3D = l.node
		var was := m.position
		l.vel.y -= 9.8 * dt
		m.position += l.vel * dt
		m.rotate(Vector3(0.3, 0.1, 1).normalized(), dt * l.vel.length() * 1.6)
		if l.by != null and l.vel.length() > 5.0:
			for f: Node3D in foes:
				if not f.alive() or f.state in ["down", "pair"] or f in l.hit: continue
				for b: Array in Hits.body(f.actor):
					var n := Hits.between(was, m.position, b[1], b[2])
					if n[0].distance_to(n[1]) > b[3] + 0.09: continue
					l.hit.append(f)
					var way := Vector3(l.vel.x, 0, l.vel.z).normalized()
					f.hp = maxf(0.0, f.hp - 14.0)
					f.tip = minf(f.tip_max, f.tip + 24.0)
					f.bar = 4.0
					f.flash = 0.5
					f.bump(way, 1.2, b[0] == "head")
					fx.blow(n[1], way, true, true, false)
					sounds.at("pipe", n[1])
					l.vel = -l.vel * 0.2 + Vector3(0, 2.0, 0)
					l.by = null
					if f.hp <= 0.0: killed(you, f, way, {push = 0.6})
					elif f.tip >= f.tip_max: unbalance(f)
					else: react(f, {does = "stagger", push = 0.5}, way)
					break
				if l.by == null: break
		var p := keep_in(m.position, 0.08)
		if absf(p.x - m.position.x) + absf(p.z - m.position.z) > 0.001:
			l.vel.x *= -0.35
			l.vel.z *= -0.35
			m.position = Vector3(p.x, m.position.y, p.z)
		var y := floor_at(m.position) + 0.03
		if m.position.y < y:
			m.position.y = y
			if absf(l.vel.y) > 1.6:
				sounds.at("wood" if l.name in ["bat", "staff"] else "pipe", m.position, -10.0)
				l.vel = Vector3(l.vel.x * 0.5, -l.vel.y * 0.3, l.vel.z * 0.5)
			else:
				l.lie = true
				m.rotation = Vector3(PI * 0.5, m.rotation.y, 0)
# ---- nobody stands in anybody
func apart(dt: float) -> void:
	var all: Array = [you]
	all.append_array(foes)
	all = all.filter(func (w: Node3D) -> bool: return (w.solid() or w.state == "down" and w.alive()) and not w.riding and w.state != "pair")
	for turn in 2:
		for i in all.size():
			for j in range(i + 1, all.size()):
				var a: Node3D = all[i]
				var b: Node3D = all[j]
				var d: Vector3 = a.to(b)
				var need: float = a.wide + b.wide
				var far := d.length()
				if far >= need: continue
				var n := d / far if far > 0.001 else Vector3.RIGHT
				var by := (need - far) * (1.0 if dt > 0.0 else 0.0)
				var lies: bool = a.state == "down" or b.state == "down"
				if lies or a.state == "rise" and a.clock < 0.45 or b.state == "rise" and b.clock < 0.45: by = minf(by, dt * (1.0 if lies else 2.4))          # you step off somebody who lies there, nobody jumps
				var share := 0.5
				if a.state == "down" and b.state == "down": continue
				if lies: share = 0.0 if a.state == "down" else 1.0
				elif a.state == "blow" and b.state != "blow": share = 0.2
				elif b.state == "blow" and a.state != "blow": share = 0.8
				shove(a, -n * by * share)
				shove(b, n * by * (1.0 - share))
	# those on the floor: you step round them, not on them
	for f: Node3D in foes:
		if f.state != "down" and not f.resting: continue
		var c: Vector3 = f.actor.spot(2)
		for w: Node3D in all:
			var d: Vector3 = w.position - c
			d.y = 0.0
			if w.state != "down" and d.length() < 0.42: shove(w, (d.normalized() if d.length() > 0.01 else Vector3.RIGHT) * minf(0.42 - d.length(), dt * 2.5))
func shove(w: Node3D, by: Vector3) -> void:
	var was: Vector3 = w.position
	w.position = keep_in(w.position + by, w.wide)
	w.position.y = was.y
	if w.steps.on:
		for i in 2: w.steps.from[i] += w.position - was
	w.global_position = w.position
# ---- a step
func tick(dt: float, turn: Vector2) -> void:
	slow_t -= dt
	if slow_t <= 0.0: slow = move_toward(slow, 1.0, dt * 5.0)
	var d := dt * slow
	if not scene.is_empty(): scene_step(d)
	if scene.is_empty():
		time += dt
		if fight_ >= 0: score.time += dt
	manage(d)
	if fall_t < 0.0 and scene.is_empty(): you.think(d)
	elif not scene.is_empty(): you.vel = you.vel.move_toward(scene.get("walk", Vector3.ZERO), d * 9.0)
	for f: Node3D in foes: if not f.resting: if scene.is_empty(): f.think(d)
	both(d)
	you.tick(d)
	for f: Node3D in foes: f.tick(d)
	blows(you)
	for f: Node3D in foes: if not f.resting: blows(f)
	apart(d)
	fly(d)
	open_foe = null
	for f: Node3D in foes: if f.alive() and f.state == "open" and you.to(f).length() < 2.2: open_foe = f
	if fall_t >= 0.0: fallen(dt)
	elif scene.is_empty(): story(d)
	stage.step(d)
	fx.step(d)
	aim.step(dt)
	cam.tick(dt, turn)
# You fall: a flame goes out, and you stand up burning. When the last is out, the chapter is lost.
func fallen(dt: float) -> void:
	fall_t += dt
	if fall_t > 1.9 and not over_ and fall_t - dt <= 1.9:
		if flames <= 0:
			over_ = true
			told.emit("lost", null)
			return
		flames -= 1
		told.emit("flame", flames)
	if fall_t > 3.0 and not over_:
		fall_t = -1.0
		you.hp = you.hp_max
		you.tip = 0.0
		you.burning = 12.0 if you.gifts.has("ember") else 8.0
		you.rise()
		you.safe = 1.7
		sounds.play("rise", 0.0)
		fx.ring_(you.position + Vector3(0, 0.6, 0), Color(1.0, 0.45, 0.12), 4.0)
		for f: Node3D in foes:
			if f.alive() and f.here and you.to(f).length() < 3.2 and f.state != "pair":
				if f.turn_: turn_over(f)
				f.string = []
				f.reel(you.to(f).normalized(), 1.3, 0.8)
func shown(f: Node3D, t: float) -> void:
	if f.red: fx.warn(f)
	sounds.at("warn" if f.red else "swing_foe", f.position + Vector3.UP * 1.4, -6.0 if f.red else -13.0, 1.0, maxf(0.0, t - 0.22) if not f.red else 0.0)
func swung(w: Node3D) -> void: sounds.at("swing_big" if w.blow.has("big") else "swing", w.position + Vector3.UP * 1.3, -7.0)
func footfall(w: Node3D, at: Vector3) -> void:
	var fast: float = clampf(w.vel.length() / 4.0, 0.25, 1.0)
	sounds.at("step_wet" if stage.wet else "step", at, -23.0 + 9.0 * fast + (3.0 if w == you else 0.0))
	if stage.wet and fast > 0.6: fx.splash(at, 2)
