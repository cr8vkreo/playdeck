extends Node3D
# The bedroom, him, the eye, and what there is to find.
signal told(what: String, more: Variant)
const Room := preload("res://room.gd")
const Hero := preload("res://hero.gd")
const Cam := preload("res://cam.gd")
const Fx := preload("res://fx.gd")
const NEED := 100                    # notes for the last record
const SCALE := [0, 3, 5, 7, 10, 12, 15, 17, 19, 22, 24]
var ring: Node
var sounds: Node
var room: Node3D
var hero: Node3D
var cam := Cam.new()
var fx := Fx.new()
var time := 0.0
var count := 0                       # notes he has
var found := 0                       # records he has
var run_ := 0                        # notes in a row
var run_t := 9.0
var heal := 0
var show_t := 0.0                    # the eye is somewhere else for so long
var after := Callable()
var waiting: Array = []              # records that want to be shown
var out_t := -1.0
var end_t := -1.0                    # since all of it came together
var beat_was := 0
var shine := 0.0
func build() -> void:
	hero = Hero.new()
	room = Room.new()
	room.game = self
	add_child(room)
	hero.game = self
	hero.room = room
	add_child(hero)
	hero.build()
	cam.game = self
	add_child(cam)
	cam.make_current()
	fx.game = self
	add_child(fx)
	hero.told.connect(_he)
	room.told.connect(_it)
	begin({})
func beat() -> float: return sounds.beat() if sounds else room.clock * 1.5667
# What was found before: {records = [ids], beats = [numbers], time}.
func begin(kept: Dictionary) -> void:
	time = float(kept.get("time", 0.0))
	show_t = 0.0
	after = Callable()
	waiting = []
	out_t = -1.0
	end_t = -1.0
	fx.all = []
	room.reset()
	for id: Variant in kept.get("records", []):
		var r: Dictionary = room.record(str(id))
		if not r.is_empty():
			r.got = true
			r.there = true
	for i: Variant in kept.get("beats", []): if i is int and i >= 0 and i < room.beats.size(): room.beats[i].got = true
	count = room.beats.filter(func (b: Dictionary) -> bool: return b.got).size()
	found = room.records.filter(func (r: Dictionary) -> bool: return r.got).size()
	if count >= NEED: room.record("beats").there = true
	hero.hearts = hero.HEARTS
	hero.safe = 0.0
	home()
func pose() -> void: hero.put_(Vector3(6.9, 0, 0.8), 1.9)          # beside the title
func home() -> void:
	hero.put_(Vector3(8.2, 0, 3.2), -2.25)
	hero.near_ = room.near(hero.feet)
	cam.snap()
func kept() -> Dictionary:
	var b: Array = []
	for i in room.beats.size(): if room.beats[i].got: b.append(i)
	return {records = room.records.filter(func (r: Dictionary) -> bool: return r.got).map(func (r: Dictionary) -> String: return r.id), beats = b, time = time}
func parts() -> Dictionary:
	var o := {}
	for r: Dictionary in room.records: o[r.id] = r.got
	return o
# Shows something for a moment, then the eye comes back to him.
func look(from: Vector3, to: Vector3, at: Vector3, at2: Vector3, long: float, stays: float, then := Callable()) -> void:
	cam.show_ = {from = from, to = to, look = at, look2 = at2, long = long, t = 0.0}
	show_t = stays
	after = then
func back() -> void:
	show_t = 0.0
	cam.show_ = {}
	cam.now = 1.6 if cam.now < 1.6 else cam.now
	cam.at = hero.feet + Vector3(0, 1.25, 0)
	var f := after
	after = Callable()
	if f.is_valid(): f.call()
func arrive() -> void:                 # the first look at the room, then him
	var h: Vector3 = hero.feet
	look(Vector3(14.5, 17.5, 11.0), h + Vector3(-1.6, 1.1, 3.0), Vector3(-4, 6, -4), h + Vector3(0, 0.9, 0), 4.2, 5.2)
func tick(dt: float, turn: Vector2) -> void:
	if dt <= 0.0: return
	if end_t < 0.0: time += dt
	run_t += dt
	room.beat = beat()
	if int(room.beat) != beat_was:
		beat_was = int(room.beat)
		if sounds and sounds.heard("bass") and beat_was % 2 == 0: room.kick(0.35)
	if show_t > 0.0:
		if hero.wish.get("jump", false) and cam.show_.get("t", 0.0) > 0.35 and end_t < 0.0: show_t = 0.0001
		show_t -= dt
		if show_t <= 0.0: back()
		if hero.state != "dance": hero.wish = {}
	room.step(dt)
	hero.tick(dt)
	_pick(dt)
	if show_t <= 0.0 and not waiting.is_empty() and hero.state in ["stand", "air", "roll"]: _show_record(waiting.pop_front())
	if out_t >= 0.0:
		out_t += dt
		if out_t > 2.1 and out_t - dt <= 2.1: ring.through(func () -> void:
			hero.hearts = hero.HEARTS
			hero.safe = 1.5
			out_t = -1.0
			home())
	if end_t >= 0.0: _ending(dt)
	cam.tick(dt, turn if show_t <= 0.0 else Vector2.ZERO)
	fx.step(dt)
	sounds.hum("wheels", clampf(1.3 - (room.train[0].at as Vector3).distance_to(hero.feet) / 14.0, 0.0, 1.0), room.train[1].at)
	sounds.hum("roll", clampf((room.ball.v as Vector3).length() / 8.0, 0.0, 1.0), room.ball.p)
	sounds.hum("wire", clampf(absf(hero.wire_v) / 9.0, 0.25, 1.0) if hero.state == "grind" else 0.0, hero.feet)
func _pick(dt: float) -> void:
	var c: Vector3 = hero.feet + Vector3(0, 0.62, 0)
	for b: Dictionary in room.beats:
		if b.got or absf(b.p.y - c.y) > 1.1 or absf(b.p.x - c.x) > 0.8 or absf(b.p.z - c.z) > 0.8: continue
		if Vector2(b.p.x - c.x, b.p.z - c.z).length() > 0.70: continue
		b.got = true
		count += 1
		run_ = run_ + 1 if run_t < 1.3 else 0
		run_t = 0.0
		sounds.play("beat", -5.0, pow(2.0, SCALE[mini(run_, SCALE.size() - 1)] / 12.0), 0.0)
		fx.spark(b.p, Color(1.0, 0.82, 0.30), 7)
		heal += 1
		if heal >= 5 and hero.hearts < hero.HEARTS:
			heal = 0
			hero.hearts += 1
			told.emit("heart", hero.hearts)
		told.emit("beat", count)
		if count == NEED: reveal("beats")
	shine += dt
	for r: Dictionary in room.records:
		if r.got or not r.there: continue
		if shine > 0.16 and (r.p as Vector3).distance_to(cam.global_position) < 30.0: fx.twinkle(r.p)
		if r.t > 0.4 and (r.p as Vector3).distance_to(c + Vector3(0, 0.15, 0)) < 1.15 and not hero.state in ["hurt", "out"]: _got(r)
	if shine > 0.16: shine = 0.0
func reveal(id: String) -> void:
	var r: Dictionary = room.record(id)
	if r.there: return
	r.there = true
	r.t = -99.0
	r.node.scale = Vector3.ONE * 0.01
	waiting.append(id)
func _show_record(id: String) -> void:
	var r: Dictionary = room.record(id)
	r.t = -0.5
	var p: Vector3 = r.p
	var side: Vector3 = (hero.feet - p) * Vector3(1, 0, 1)
	side = side.normalized() if side.length() > 1.0 else Vector3(0.6, 0, 0.8)
	var from := p + side * 4.2 + Vector3(0, 1.3, 0)
	var k: float = room.ray(p, from, 0.25)
	from = p + (from - p) * maxf(0.35, k - 0.05)
	look(from, from.lerp(p, 0.18), p, p, 2.0, 2.4)
	sounds.soon(0.5, "shows", -2.0)
	told.emit("shown", id)
func _got(r: Dictionary) -> void:
	r.got = true
	found += 1
	hero.got()
	sounds.play("found", -1.0, 1.0, 0.0)
	fx.spark(r.p, Color(1.0, 0.84, 0.35), 26)
	fx.ring_(r.p, 1.6, Color(1.0, 0.8, 0.3, 0.7))
	ring.buzz(0.4, 0.5, 0.3)
	var h: Vector3 = hero.feet + Vector3(0, 0.95, 0)
	# in front of him, wherever there is room for the eye
	var best := Vector3.ZERO
	var far := -1.0
	for a: float in [0.45, -0.45, 1.0, -1.0, 1.7, -1.7, 2.5, 3.1]:
		var d: Vector3 = Basis(Vector3.UP, a) * hero.ahead() * 3.1 + Vector3(0, 0.35, 0)
		var k: float = room.ray(h, h + d, 0.25)
		if k > far + 0.12:
			far = k
			best = d
		if far > 0.95: break
	hero.yaw = atan2(best.x, best.z) + 0.55
	look(h + best * maxf(0.4, far - 0.04), h + best * maxf(0.34, far * 0.80 - 0.04), h, h + Vector3(0, 0.12, 0), 1.4, 2.1, func () -> void: if found >= 8: _all())
	cam.show_.on = hero.feet
	told.emit("record", r.id)
# ---- the whole song is back
func _all() -> void:
	end_t = 0.0
	hero.put_(Vector3(6.9, 0, 0.8), PI * 0.5)                     # with the Block behind him
	hero.near_ = room.near(hero.feet)
	hero.to("dance")
	room.train_s = 58.0                                          # the train keeps out of the picture, and waits by the bed
	room.wait_at = 82.0
	told.emit("all", null)
	_view(0)
func _view(i: int) -> void:
	var h: Vector3 = hero.feet
	var q: Array = [[Vector3(-1.4, 0.7, 4.0), Vector3(1.6, 0.9, 3.6)], [Vector3(3.4, 2.6, 5.0), Vector3(0.5, 1.4, 3.4)], [Vector3(-3.2, 0.4, 2.6), Vector3(-1.0, 1.0, 3.8)], [Vector3(2.0, 0.6, 3.4), Vector3(4.4, 6.5, 9.0)]][i % 4]
	var b := Basis(Vector3.UP, PI * 0.5)
	var off: Array = [Vector3.ZERO, Vector3.ZERO]
	if ring.mode == "done":                                      # he stands beside the page
		for n in 2: off[n] = b * ((q[n] * Vector3(1, 0, 1)).cross(Vector3.UP) * 0.30)
	look(h + b * q[0] + off[0], h + b * q[1] + off[1], h + Vector3(0, 0.8, 0) + off[0], h + Vector3(0, 0.9 if i % 4 < 3 else 1.6, 0) + off[1], 5.0, 99.0)
func _ending(dt: float) -> void:
	end_t += dt
	hero.wish = {}
	if int(end_t / 5.1) != int((end_t - dt) / 5.1): _view(int(end_t / 5.1))
	if int(end_t * 1.5667) != int((end_t - dt) * 1.5667): fx.party(hero.feet + Vector3(0, 0.4, 0), int(end_t * 1.5667))
	if end_t > 7.5 and end_t - dt <= 7.5:
		told.emit("done", null)
		_view(1)
func stay() -> void:
	end_t = -1.0
	room.wait_at = -1.0
	hero.to("stand")
	back()
	cam.snap()
# ---- what it sounds and looks like
func _he(what: String, more: Variant) -> void:
	var at: Vector3 = hero.feet
	match what:
		"foot":
			sounds.at("step", more, -12.0, 1.1)
		"jump":
			sounds.play(["jump", "jump", "jump_2", "jump_3", "long"][more], -7.0)
			fx.puff(at, 4)
		"kick":
			sounds.play("jump", -7.0, 1.1)
			fx.puff(more, 5)
			ring.buzz(0.1, 0.25, 0.08)
		"land":
			var hard: float = more[0]
			sounds.at("land", at, clampf(-17.0 + hard, -15.0, -3.0), 1.05)
			if hard > 5.0: fx.puff(at, 6)
			if hard > 9.0: ring.buzz(0.25, 0.25, 0.10)
		"slam":
			sounds.play("slam", -5.0)
			fx.ring_(at, 1.6)
			fx.puff(at, 14, 1.5)
			cam.shake = 0.8
			ring.buzz(0.6, 0.5, 0.18)
		"wind", "roll": sounds.play("whoosh", -9.0)
		"ram":
			sounds.play("ram", -5.0)
			fx.puff(at, 7, 1.2)
		"butt":
			sounds.play("butt", -3.0)
			fx.spark(at + Vector3(0, 0.9, 0) + hero.way_ * 0.45, Color(1.0, 0.88, 0.5), 12)
			cam.shake = 0.5
			ring.buzz(0.6, 0.3, 0.14)
		"dust": fx.puff(more, 1)
		"skid":
			sounds.at("skid", at, -9.0)
			fx.puff(at, 6)
		"scrape": fx.puff(more + Vector3(0, 0.3, 0), 1)
		"bonk":
			sounds.at("bonk", at, -5.0)
			fx.spark(at + Vector3(0, 0.9, 0) + hero.ahead() * 0.3, Color(1.0, 0.9, 0.6), 6)
			ring.buzz(0.4, 0.2, 0.12)
		"bounce":
			sounds.play("bounce", -4.0, 1.15 - more * 0.015)
			fx.puff(at, 8, 1.2)
		"bass":
			sounds.play("bass", -2.0 if more else -7.0, 1.0 if more else 1.2)
			room.kick(3.2 if more else 1.8)
			fx.ring_(at, 3.0 if more else 1.8, Color(0.75, 0.45, 1.0, 0.7))
			cam.shake = 0.7 if more else 0.3
			ring.buzz(0.8, 0.6, 0.25)
		"catch":
			sounds.at("grab", more, -6.0)
			ring.buzz(0.15, 0.15, 0.06)
		"grip": sounds.at("grab", more, -14.0, 1.15)
		"climb": sounds.at("up", at, -9.0)
		"cloth": sounds.at("cloth", at, -8.0)
		"wire":
			sounds.at("grab", at, -5.0)
			ring.buzz(0.2, 0.3, 0.12)
		"sparks": fx.trail(more[0], more[1])
		"toot":
			sounds.at("toot", at, -3.0)
			fx.spark(at + Vector3(0, 0.7, 0), Color(1.0, 0.9, 0.6), 10)
			ring.buzz(0.6, 0.4, 0.2)
		"hurt":
			sounds.play("ouch", -4.0)
			fx.spark(at + Vector3(0, 0.7, 0), Color(1.0, 0.45, 0.35), 10)
			cam.shake = 0.6
			ring.buzz(0.7, 0.5, 0.22)
		"out":
			sounds.play("out", -4.0)
			out_t = 0.0
	told.emit(what, more)
func _it(what: String, more: Variant) -> void:
	match what:
		"bowl": sounds.at("butt", more, -8.0, 0.8)
		"pin": sounds.at("pin", more, -3.0)
		"clack": sounds.at("pin", more[0], clampf(-16.0 + more[1] * 1.6, -14.0, -5.0), 1.1)
		"knock": sounds.at("bonk", more[0], clampf(-16.0 + more[1], -14.0, -6.0), 1.4)
		"strike":
			sounds.play("strike", -3.0, 1.0, 0.0)
			fx.party(more, 0)
			if not room.record("strike").there: reveal("strike")
		"home": fx.puff(more, 8, 1.4)
		"again": fx.puff(more[0], 8, 1.4)
		"mad": sounds.at("mad", more, -6.0)
		"swat":
			sounds.at("swat", more.p, -3.0)
			fx.spark(more.p + Vector3(0, 0.4, 0), Color(1.0, 0.7, 0.3), 10)
			ring.buzz(0.4, 0.3, 0.1)
		"pop":
			sounds.at("pop", more.p, -4.0)
			fx.puff(more.p + Vector3(0, 0.3, 0), 10, 1.2)
		"dark": reveal("dark")
	told.emit(what, more)
