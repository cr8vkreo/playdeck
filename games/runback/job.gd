extends Node3D
# The heist, tick by tick. Everything in here happens the same way every time, so a take that
# was recorded does the same again, for real: it holds the lever, turns the wheel, carries the
# record. What no longer fits is cut out of the tape.
const Tape := preload("res://tape.gd")
const Cass := preload("res://cass.gd")
const Guard := preload("res://guard.gd")
const Stage := preload("res://stage.gd")
const Props := preload("res://props.gd")
const TOGETHER := 24              # ticks between the two wheels, at most
const OPEN := 640                 # the vault stays open for four bars
const LURE := 720
const NEAR_BEAT := 6
const SOON := 12                   # ticks a press waits for something to use
signal told(what: String, more: Variant)
var stage := Stage.new()
var props := Props.new()
var guard := Guard.new()
var crew: Array[Cass] = []        # four, one a track
var takes: Array = [null, null, null, null]
var armed := 0                    # the track that is being recorded, or -1: only playing back
var you: Cass = null
var told_ := {}                   # what the builder of the place wrote down
var tick := 0
var running := false
var things: Array = []            # {kind, home, start, at, by, safe}
var wheels := [-9999, -9999]
var wheel_by := [-1, -1]
var vault_till := -1
var lure_till := -1
var lure_from := -1
var lasers := true
var gone := [99999, 99999, 99999, 99999]   # when a copy skipped
var dark := 0                     # ticks since the lasers went off or on
var eye_yaw := 0.0
var watch: Tape = null            # the guard, kept for the rewind
var logs := {}                    # what the place looked like at every tick
var score := {}
var seen_by := ""
var soon_ := 0
var near_ := {}                   # what the live one could use now
func build() -> void:
	stage.game = self
	add_child(stage)
	stage.load_("goldtooth")
	told_ = stage.info.job
	props.job = self
	add_child(props)
	props.build()
	add_child(guard)
	guard.job = self
	guard.make("guard")
	for i in 4:
		var c := Cass.new()
		add_child(c)
		c.job = self
		c.make("cass")
		c.visible = false
		crew.append(c)
	things = [{kind = "tape", start = _v(told_.tape)}]
	for g: Array in told_.golds: things.append({kind = "gold", start = _v(g)})
	reset(0)
static func _v(a: Array) -> Vector3: return Vector3(a[0], a[1], a[2])
# ---- from the top
func reset(arm: int) -> void:
	armed = arm
	tick = 0
	wheels = [-9999, -9999]
	wheel_by = [-1, -1]
	vault_till = -1
	lure_till = -1
	lure_from = -1
	lasers = true
	dark = 99
	eye_yaw = 0.0
	near_ = {}
	soon_ = 0
	gone = [99999, 99999, 99999, 99999]
	watch = Tape.new()
	logs = {gate = PackedFloat32Array(), lever = PackedFloat32Array(), eye = PackedFloat32Array(), things = PackedVector3Array(), wheel = PackedVector2Array()}
	score = {skips = 0, acts = 0, beats = 0, home = false, golds = 0, home_at = -1, last = 0, thrown = false, danced = 0}
	for t: Dictionary in things:
		t.at = t.start
		t.by = -1
		t.safe = false
	stage.gate(0, false, true)
	you = null
	for i in 4:
		var c := crew[i]
		if i == arm:
			takes[i] = Tape.new()
			c.begin(i, true, takes[i])
			you = c
		elif takes[i]: c.begin(i, false, takes[i])
		else:
			c.state = "gone"
			c.visible = false
			c.position = Vector3(0, -50, 0)
	guard.begin()
	props.reset()
func played() -> int: return takes.filter(func (t: Variant) -> bool: return t != null and t.n > 0).size()
func bar() -> int: return tick / Tape.BAR
static func off_beat(t: int) -> int:
	var r := t % Tape.BEAT
	return mini(r, Tape.BEAT - r)
func lured() -> bool: return tick < lure_till and tick > lure_from + 14
func vault_open() -> bool: return tick < vault_till
func holding() -> bool: return crew.any(func (c: Cass) -> bool: return c.state == "hold" or (c.there() and not c.live and c.hold_ > 0.5))
# ---- one tick
func step(w: Dictionary) -> void:
	var dt := 1.0 / Tape.RATE
	if tick >= Tape.LONG: return
	for c in crew:
		if c.live or not c.there(): continue
		var t: Tape = c.tape
		if tick >= t.n:
			if t.cut >= 0: _skip(c, "")
			else: _leave(c)
			continue
		for a: Array in t.acts.get(tick, []):
			if c.there(): do_(c, a[0], a[1])
		if not c.there(): continue
		c.low = t.flag(tick) & 4 > 0
		c.position = t.at(tick)
		if stage.blocked(c.position):                # the vault never opened this time
			c.position = t.at(maxi(0, tick - 4))
			_skip(c, "vault")
			continue
		c.yaw = t.way(tick)
		c.busy_ = maxf(move_toward(c.busy_, 0.0, dt * 1.6), 1.0 if t.flag(tick) & 24 > 0 else (clampf((t.at(tick) - t.at(tick - 1)).length() * 38.0, 0.0, 1.0) if c.hold_ < 0.5 else 0.75))
		if t.flag(tick) & 3 > 0: told.emit("step", c)
		_noise(c, (t.at(tick) - t.at(tick - 1)).length())
	if you and you.there():
		near_ = use_near(you) if you.state in ["free", "dance"] else {}
		var p := you.position
		# A press a moment too soon (a step before the desk, the last bit of putting something down) is kept until it fits.
		if w.get("use", false): soon_ = SOON
		if soon_ > 0:
			soon_ -= 1
			if you.state == "hold" or not near_.is_empty() or soon_ == 0:
				soon_ = 0
				_use()
		if w.get("dance", false) and not w.get("use", false) and you.state == "free" and you.carry_ < 0:
			_do_live("dance", (tick / Tape.BEAT) % 3)
		you.tick(w, dt)
		var f := 0
		if not you.riding:
			for s: String in you.actor.fell: f |= 1 if s == "l" else 2
		if you.low: f |= 4
		if you.state in ["busy", "throw"]: f |= 8
		if you.state == "dance": f |= 16
		if f & 3 > 0: told.emit("step", you)
		var t: Tape = you.tape
		t.put(you.position, you.rotation.y, f)
		if tick % 2 == 0: t.keep(you.fig.skel, you._i, you.fig.fist)
		_noise(you, (you.position - p).length())
	_place(dt)
	guard.tick(dt)
	watch.put(guard.global_position, guard.rotation.y, 0)
	if tick % 2 == 0: watch.keep(guard.fig.skel, guard._i, guard.fig.fist)
	_watched(dt)
	logs.gate.append(stage.gates[0].open)
	logs.lever.append(props.lever)
	logs.eye.append(eye_yaw)
	logs.wheel.append(Vector2(props.wheel[0], props.wheel[1]))
	for q: Dictionary in things: logs.things.append(q.at)
	tick += 1
	if tick == Tape.LONG: told.emit("over", null)
func _noise(c: Cass, went: float) -> void:          # running is heard close by, but not a step that falls on the beat
	if went > 0.075 and went < 0.5 and tick % 20 == 0 and guard.up() and c.position.distance_to(guard.position) < 4.2 and off_beat(tick) > 1: guard.hear(c.position)
func _leave(c: Cass) -> void:                    # that take ended here, and so does she
	_put_down(c)
	c.state = "gone"
	c.hold_ = 0.0
	told.emit("left", c)
func _skip(c: Cass, why: String) -> void:
	_put_down(c)
	gone[c.take] = tick
	c.state = "gone"
	c.hold_ = 0.0
	if why != "": score.skips += 1
	told.emit("skip", [c, why])
func caught(c: Cass, why: String) -> void:
	if not c.there() or c.state == "cut": return
	if c.live:
		c.tape.cut = tick
		c.tape.why = why
		c.state = "cut"
		seen_by = why
		guard.look_at_ = c.position
		if guard.up() and why == "guard": guard.enter("got")
		told.emit("cut", why)
	else: _skip(c, why)
func _put_down(c: Cass) -> void:
	if c.carry_ < 0: return
	var q: Dictionary = things[c.carry_]
	q.by = -1
	q.at = c.position + Vector3(0, 0.12, 0)
	c.carry_ = -1
# ---- the place
func _place(dt: float) -> void:
	var held := holding()
	if held == lasers:
		lasers = not held
		dark = 0
		told.emit("lasers", lasers)
	dark += 1
	props.lever = move_toward(props.lever, 1.0 if held else 0.0, dt * 5.0)
	var open := vault_open()
	if stage.gates[0].want and not open: told.emit("vault_shut", null)
	stage.gate(0, open)
	var g: Dictionary = stage.gates[0]
	g.open = move_toward(g.open, 1.0 if open else 0.0, dt * 1.1)
	# the eye over the door goes from side to side in eight beats
	var f := fmod(tick / float(Tape.BEAT * 8), 1.0)
	eye_yaw = (absf(f * 4.0 - 2.0) - 1.0) * 1.15
	for i in 2: props.wheel[i] = clampf((tick - wheels[i]) / 30.0, 0.0, 1.0) * PI if wheels[i] > -9000 else 0.0
	for c in crew:
		if c.carry_ < 0 or not c.there(): continue
		var q: Dictionary = things[c.carry_]
		q.at = c.position
		var v: Array = told_.van
		if Vector2(c.position.x - v[0], c.position.z - v[1]).length() < 1.35:
			q.safe = true
			q.by = -1
			q.at = Vector3(-4.7 - 0.25 * c.take, 0.66, 13.7 + 0.12 * c.take)
			c.carry_ = -1
			if q.kind == "tape":
				score.home = true
				score.home_at = tick
			else: score.golds += 1
			score.last = tick
			told.emit("home", q)
func _watched(dt: float) -> void:
	var e := _v(told_.eye)
	var worst := 0.0
	for c in crew:
		if not c.there() or c.state == "cut": continue
		if lasers and dark > 10:
			for x: float in told_.lasers:
				if absf(c.position.x - x) < 0.20 and c.position.z < 0.0 and c.position.z > -4.0: caught(c, "laser")
		if not c.there() or c.state == "cut": continue
		var s: float = guard.sees(c) if c.state != "throw" else 0.0
		var d := c.position - e
		d.y = 0.0
		var by := "guard"
		if c.position.z < 0.0 and c.position.z > -4.2 and d.length() < 6.4 and absf(wrapf(atan2(-d.x, -d.z) - eye_yaw, -PI, PI)) < 0.40:
			if s < 0.9: by = "eye"
			s = maxf(s, 0.9)
		if s > 0.0 and by == "guard":
			guard.look_at_ = c.position
			if guard.state in ["round", "stand"] and c.seen > 0.25: guard.enter("look", 40)
			elif guard.state == "look": guard.clock = 0
		c.seen = move_toward(c.seen, 1.0 if s > 0.0 else 0.0, dt * (s * 1.9 if s > 0.0 else 0.8))
		if by == "guard": worst = maxf(worst, c.seen)
		if c.seen >= 1.0: caught(c, by)
	guard.worry = worst
func thud(p: Vector3) -> void: told.emit("thud", p)
# ---- what hands can do
func use_near(c: Cass) -> Dictionary:
	var p := c.position
	var best := {}
	var least := 9.0
	var l := _v(told_.lever)
	var all := [["hold", 0, Vector3(l.x + 0.62, 0, l.z), 0.95], ["play", 0, Vector3(told_.play[0] - 0.62, 0, told_.play[2]), 0.95]]
	for i in 2: all.append(["wheel", i, Vector3(told_.wheels[i][0], 0, told_.wheels[i][2] + 0.60), 0.95])
	if c.carry_ < 0:
		for i in things.size():
			var q: Dictionary = things[i]
			if q.by < 0 and not q.safe: all.append(["take", i, Vector3(q.at.x, 0, q.at.z), 1.25])
	if guard.up() and c.carry_ < 0:
		var d := p - guard.position
		if d.length() < 1.5 and absf(wrapf(turned_(d) - guard.yaw, -PI, PI)) > 1.7: all.append(["tap", 0, guard.position, 1.5])
	for a: Array in all:
		var d: float = Vector2(p.x - a[2].x, p.z - a[2].z).length()
		if d < a[3] and d < least and (a[0] != "take" or p.z > -4.0 == (a[2].z > -4.0)):
			least = d
			best = {what = a[0], which = a[1], spot = a[2]}
	return best
static func turned_(d: Vector3) -> float: return atan2(-d.x, -d.z)
func _use() -> void:
	if you.state == "hold": _do_live("let", 0)
	elif not near_.is_empty(): _do_live(near_.what, near_.which)
	elif you.state == "free": told.emit("nothing", null)
func _do_live(what: String, which: int) -> void:
	you.tape.act(tick, what, which)
	var o := off_beat(tick)
	you.on_beat = o <= NEAR_BEAT
	score.acts += 1
	if you.on_beat: score.beats += 1
	do_(you, what, which)
	told.emit("act", [you, what, you.on_beat])
# The same for you and for a take: false when it cannot be done any more.
func do_(c: Cass, what: String, which: int) -> void:
	if not c.live: told.emit("act", [c, what, off_beat(tick) <= NEAR_BEAT])
	match what:
		"hold":
			c.hold_ = 1.0 if not c.live else c.hold_
			var l := _v(told_.lever)
			if c.live: c.at_(Vector3(l.x + 0.62, 0, l.z), Vector3.LEFT, {r = [l, null]}, 0, "hold")
		"let":
			if c.live: c.loose()
			else: c.hold_ = 0.0
		"wheel":
			wheels[which] = tick
			wheel_by[which] = c.take
			if c.live:
				var p := _v(told_.wheels[which])
				c.at_(Vector3(p.x, 0, p.z + 0.60), Vector3.FORWARD, {l = [p, null], r = [p, null]}, 20 if c.on_beat else 32)
			if absi(wheels[0] - wheels[1]) <= TOGETHER and wheel_by[0] != wheel_by[1]:
				vault_till = tick + OPEN
				told.emit("vault_open", null)
			else: told.emit("wheel", which)
		"play":
			lure_from = tick
			lure_till = tick + LURE
			if c.live: c.at_(Vector3(told_.play[0] - 0.62, 0, told_.play[2]), Vector3.RIGHT, {r = [_v(told_.play), null]}, 14 if c.on_beat else 24)
			told.emit("lure", null)
		"take":
			var q: Dictionary = things[which]
			if q.by >= 0 or q.safe or Vector2(q.at.x - c.position.x, q.at.z - c.position.z).length() > 1.6:
				_skip(c, "empty")
				return
			q.by = c.take
			c.carry_ = which
			if c.live:
				var d: Vector3 = Vector3(q.at.x, 0, q.at.z) - c.position
				c.at_(c.position, d if d.length() > 0.1 else -c.basis.z, {r = [q.at + Vector3(0, 0.05, 0), null]}, 12 if c.on_beat else 22)
			told.emit("got", q)
		"tap":
			var d := guard.position - c.position
			d.y = 0.0
			if not guard.up() or d.length() > 1.9:
				_skip(c, "nobody")
				return
			var y := turned_(d)
			var b := Basis(Vector3.UP, y)
			var f := Transform3D(b, guard.position - b * Vector3(0, 0, -0.8))
			f.origin.y = 0.0
			guard.look_at_ = c.position
			guard.frame_ = f
			guard.enter("turned")
			score.thrown = true
			if c.live:
				c.frame_ = f
				c.stand_yaw = y
				c.low = false
				c.enter("throw")
			told.emit("tap", c)
		"dance":
			score.danced += 1
			if c.live:
				c.enter("dance")
				c.actor.play(["dance", "dance_glide", "dance_twist"][which], {again = true})
# ---- bodies and walls
func keep_out(c: Cass, p: Vector3) -> Vector3:
	p = stage.keep_in(p, Cass.WIDE)
	var all: Array = [guard] if guard.up() else []
	for o in crew: if o != c and o.there() and o.visible: all.append(o)
	for o: Node3D in all:
		var d := Vector2(p.x - o.position.x, p.z - o.position.z)
		var l := d.length()
		if l < 0.52 and l > 0.001:
			d = d / l * (0.52 - l) * 0.6
			p += Vector3(d.x, 0, d.y)
	return stage.keep_in(p, Cass.WIDE)
# Is there nothing between two points? Low things only hide who is low.
func clear(a: Vector3, b: Vector3) -> bool:
	var d := b - a
	for q: Array in stage.boxes():
		var lo := 0.0
		var hi := 1.0
		for x: Array in [[a.x, d.x, q[0], q[2]], [a.z, d.z, q[1], q[3]], [a.y, d.y, -1.0, q[4]]]:
			if absf(x[1]) < 0.00001:
				if x[0] < x[2] or x[0] > x[3]: hi = -1.0
				continue
			var t0: float = (x[2] - x[0]) / x[1]
			var t1: float = (x[3] - x[0]) / x[1]
			lo = maxf(lo, minf(t0, t1))
			hi = minf(hi, maxf(t0, t1))
		if lo < hi: return false
	return true
# ---- what you see, every picture: takes from their tape, the place as it was
func draw(part: float) -> void:
	for c in crew:
		if not c.visible: continue
		if not c.there(): continue
		if not c.live: c.reel(maxf(0.0, tick - 1.0 + part))
	props.show_(tick)
# The whole building backwards: every take, the watch, the doors.
func reel(t: float) -> void:
	var i := clampi(int(t), 0, maxi(0, logs.gate.size() - 1))
	tick = i
	for c in crew:
		if not takes[c.take] or takes[c.take].n == 0: continue
		c.visible = t < mini(takes[c.take].n, gone[c.take])
		if c.visible: c.reel(t)
	if watch.n > 0: guard.reel(watch.at(i), watch.way(i), watch, t)
	if logs.gate.is_empty(): return
	stage.gates[0].open = logs.gate[i]
	props.lever = logs.lever[i]
	eye_yaw = logs.eye[i]
	props.wheel = [logs.wheel[i].x, logs.wheel[i].y]
	for q in things.size(): things[q].at = logs.things[i * things.size() + q]
	props.show_(i)
