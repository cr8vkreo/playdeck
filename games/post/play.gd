extends Node3D
# One night's last parcel: the room, him, the eye and what happens between them.
signal told(what: String, more: Variant)
const Room := preload("res://room.gd")
const Hero := preload("res://hero.gd")
const Cam := preload("res://cam.gd")
const Fx := preload("res://fx.gd")
var ring: Node
var sounds: Node
var room: Node3D
var hero: Node3D
var cam := Cam.new()
var fx := Fx.new()
var time := 0.0
var end_t := -1.0                    # since the parcel went down the chute
var free_play := false               # he has posted it and stays to play about
var slow := 1.0
var bell_t := 0.0
var belt_voice := 0.0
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
	begin()
func late() -> float: return 0.75 + time / 3600.0 if end_t < 0.0 else 1.0
func begin() -> void:
	time = 0.0
	end_t = -1.0
	free_play = false
	fx.flying = []
	fx.all = []
	var s: Array = room.spots.start
	hero.put_(Vector3(s[0], s[1], s[2]), float(s[3]))
	room.reset()
	hero.near_ = room.solid()
	cam.snap()
func tick(dt: float, turn: Vector2) -> void:
	if dt <= 0.0: return
	if end_t < 0.0: time += dt
	else:
		end_t += dt
		_ending(dt)
	room.step(dt)
	hero.tick(dt)
	for l: Dictionary in room.letters:
		if not l.got and (l.p as Vector3).distance_to(hero.feet + Vector3(0, 0.6, 0)) < 0.85:
			l.got = true
			fx.spark(l.p, Color(1.0, 0.92, 0.7), 12)
			sounds.play("letter", -3.0)
			told.emit("letter", room.letters.filter(func (q: Dictionary) -> bool: return q.got).size())
	fx.arc(hero.aim() if hero.wind > 0.10 else {}, hero.load_)
	cam.tick(dt, turn)
	fx.step(dt)
	# the parcel never gets lost
	var p: Dictionary = room.parcel()
	if p.gone < 0.0 and not p.held and (p.p.y < -1.0 or absf(p.p.x) > 11.2 or absf(p.p.z) > 8.2): room.home(p)
	sounds.hum("belt", room.speed, Vector3(-2.7, 2.2, -6.8))
	sounds.hum("wheels", clampf(absf(room.trolley.v) / 1.6, 0.0, 1.0), (room.trolley.lo + room.trolley.hi) * 0.5)
	sounds.hum("chain", clampf(absf(room.pan_v) * 1.2, 0.0, 1.0), Vector3(4.6, 5.0, -6.9))
func _he(what: String, more: Variant) -> void:
	var at: Vector3 = hero.feet
	match what:
		"foot": sounds.at("step", more, -11.0, 1.12)
		"jump":
			sounds.play("jump" if more != 2 else "jump2", -7.0, 1.0)
			fx.puff(at, 4)
		"kick":
			sounds.play("jump", -7.0, 1.12)
			fx.puff(more, 5)
			ring.buzz(0.1, 0.25, 0.08)
		"land":
			var hard: float = more[0]
			sounds.at("land", at, clampf(-16.0 + hard, -14.0, -2.0), 1.05)
			if hard > 5.0: fx.puff(at, 6)
			if hard > 9.0: ring.buzz(0.25, 0.25, 0.10)
		"slam":
			sounds.play("slam", -5.0)
			fx.ring_(at, 1.6)
			fx.puff(at, 14, 1.5)
			cam.shake = 0.8
			ring.buzz(0.6, 0.5, 0.18)
			var b: Array = room.spots.bell
			if at.distance_to(Vector3(b[0], b[1], b[2])) < 1.4: ding(Vector3(b[0], b[1] + 0.15, b[2]))
		"wind", "roll": sounds.play("whoosh", -8.0)
		"skid":
			sounds.at("skid", at, -8.0)
			fx.puff(at, 6)
		"scrape": fx.puff(more + Vector3(0, 0.3, 0), 2)
		"bonk":
			sounds.at("bonk", at, -4.0)
			fx.spark(at + Vector3(0, 0.9, 0) + hero.ahead() * 0.3, Color(1.0, 0.9, 0.6), 6)
			ring.buzz(0.4, 0.2, 0.12)
		"bounce":
			sounds.play("bounce", -3.0, 1.15 - more * 0.02)
			fx.puff(at, 10, 1.3)
		"flat":
			sounds.play("flat", -4.0)
			fx.ring_(at, 1.3)
			cam.shake = 0.7
			ring.buzz(0.8, 0.6, 0.25)
		"pop": sounds.play("pop", -2.0)
		"catch":
			sounds.at("grab", more, -5.0)
			ring.buzz(0.15, 0.15, 0.06)
		"climb": sounds.at("cloth", at, -8.0)
		"ladder", "grip": sounds.at("grab", at, -6.0)
		"grabbed":
			sounds.play("hook", -4.0)
			ring.buzz(0.25, 0.2, 0.08)
		"take": sounds.at("take", at, -4.0, 1.0 if more.kind == "parcel" else 0.85)
		"throw": sounds.at("throw", at, -5.0)
		"drop": sounds.at("cloth", at, -8.0)
		"knock": sounds.at("box", at, -3.0)
		"lever":
			sounds.at("lever", hero.hand_at, -1.0)
			ring.buzz(0.2, 0.2, 0.08)
		"ding": ding(more)
	told.emit(what, more)
func ding(at: Vector3) -> void:
	sounds.at("ding", at, -2.0)
	fx.spark(at, Color(1.0, 0.85, 0.4), 8)
func _it(what: String, more: Variant) -> void:
	match what:
		"bump": if more[1] > 2.0: sounds.at("box" if more[0].kind != "sack" else "sack", more[0].p, clampf(-14.0 + more[1] * 1.6, -12.0, -3.0))
		"land":
			sounds.at("box" if more[0].kind != "sack" else "sack", more[0].p, clampf(-16.0 + more[1] * 1.6, -14.0, -2.0))
			if more[1] > 4.0: fx.puff(more[0].p, 5)
		"head":
			sounds.at("bonk", hero.feet, -5.0, 1.2)
			hero.sq = -0.25
		"press_warn": sounds.at("press_warn", more, -6.0)
		"press":
			sounds.at("press", more, -5.0)
			fx.puff(more + Vector3(0, 0, 0.7), 8, 1.2)
			if hero.feet.distance_to(more) < 5.0: cam.shake = maxf(cam.shake, 0.45)
		"stamped":
			if more.kind == "parcel": hero.stamps += 1
			fx.spark(more.p + Vector3(0, more.h, 0), Color(1.0, 0.5, 0.3), 8)
			told.emit("stamped", more)
		"hooked":
			sounds.at("hook", more.p, 0.0)
			fx.spark(more.p + Vector3(0, more.h, 0), Color(1.0, 0.9, 0.6), 10)
			told.emit("hooked", more)
		"unhooked":
			sounds.at("hook", more.p, -3.0, 0.8)
			told.emit("unhooked", more)
		"posted": posted()
# ---- the end of the night
func posted() -> void:
	end_t = 0.0
	sounds.play("chute", -3.0)
	var m: Vector3 = room.mouth()
	fx.spark(m, Color(1.0, 0.85, 0.5), 20)
	ring.buzz(0.3, 0.5, 0.3)
	told.emit("posted", null)
func _ending(_dt: float) -> void:
	if free_play: return
	var m: Vector3 = room.mouth()
	if hero.state in ["stand", "roll"] and end_t > 0.15: hero.to("wait")
	if hero.state == "wait":
		if end_t > 0.5 and hero.actor.clip != "very_happy":
			hero.actor.play("very_happy", {from = 0.4})
			hero.actor.then("idle")
	hero.glance = m + Vector3(0, 1.0, 0)
	if end_t > 0.55 and end_t - _dt <= 0.55:
		sounds.play("bell", -5.0)
		sounds.play("won", -4.0)
		fx.letters(m + Vector3(-0.3, 1.9, 0), Vector3(-2.4, 5.0, -1.0), 34)
		var from: Vector3 = cam.global_position
		var h: Vector3 = hero.feet
		var side := Vector3(-3.2, 1.5, -1.9)
		if h.y < 4.0: side = Vector3(-3.0, 1.6, 1.0)
		var free_: float = room.ray(h + Vector3(0, 0.9, 0), h + side, 0.25)
		cam.show_ = {from = from, to = h + Vector3(0, 0.9, 0) + (side - Vector3(0, 0.9, 0)) * maxf(0.3, free_ - 0.05), look = h + Vector3(0, 1.0, 0), look2 = h + Vector3(0.3, 0.95, 0.2), long = 1.6, t = 0.0}
	if end_t > 1.4 and end_t - _dt <= 1.4: fx.letters(m + Vector3(-0.3, 1.9, 0), Vector3(-1.6, 5.6, -2.0), 26)
	if end_t > 3.4 and end_t - _dt <= 3.4: told.emit("done", null)
func stay() -> void:
	free_play = true
	hero.glance = Vector3.ZERO
	cam.show_ = {}
	cam.at = hero.feet + Vector3(0, 1.2, 0)
	hero.actor.play("idle")
	hero.to("stand")
	room.home(room.parcel())
	room.done = false
	end_t = -1.0
