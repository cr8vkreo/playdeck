extends Node3D
# The night itself: who is in the town, what has been lit, and what comes of it.
const Figure := preload("res://figure.gd")
const Land := preload("res://land.gd")
const World := preload("res://world.gd")
const Knight := preload("res://knight.gd")
const Foe := preload("res://foe.gd")
const Cam := preload("res://cam.gd")
const Fx := preload("res://fx.gd")
const Moves := preload("res://moves.gd")
const LEVELS := [["life", "FLAME", "How much you can take"], ["wind", "BREATH", "How long you can swing, block and roll"], ["might", "HAND", "How hard you hit"], ["lamp", "OIL", "How much a drink gives back"]]
const EASE := [["GENTLE", "They hit softer and wait longer", 0.55, 1.6], ["STEADY", "As it was meant", 1.0, 1.0], ["CRUEL", "They hit harder and do not wait", 1.35, 0.7]]
const NOTES := {
	move = ["[MOVE] to walk, [LOOK] to look around. Hold [ROLL] to run"],
	camera = ["Kneel at a lantern with [USE]. It heals you, fills your flask, and is where you wake if you fall"],
	attack = ["[LIGHT] for a quick cut, three in a row. [HEAVY] for a heavy one: hold it to put more in. [LOCK] keeps your eyes on one foe"],
	guard = ["Hold [GUARD] to stand behind your shield. Raise it just as a blow lands and you throw it back, then [LIGHT] goes deep"],
	behind = ["This one has its back to you. Go softly, or with [GUARD] held, and [LIGHT] close behind it goes deep"],
	roll = ["[ROLL] rolls through a blow. Everything costs breath, the green bar: let it come back"],
	heal = ["[HEAL] drinks from the flask"],
}
# In a great fight, one line when something went wrong this often; gone as soon as you have done it.
const LESSONS := {roll = "[ROLL] into the blow, not away", counter = "After a block: [HEAVY]", deep = "[LIGHT] close to him: strike deep", breath = "Keep some breath for a roll"}
const LESSON := {long = 5.0, between = 6.0}
var ring: Node
var land := Land.new()
var world := World.new()
var cam := Cam.new()
var fx := Fx.new()
var you := Knight.new()
var folk: Array[Node3D] = []
var foes: Array[Node3D] = []
var sounds: Node
var cups: RefCounted
var luck := RandomNumberGenerator.new()
var ease_ := 1
var bite := 1.0
var patience := 1.0
var danger := 0.0
var strikers := 0.0
var last_strike: Node3D
var lamps: Array = []                # {at, name, lit, node, flame, light}
var here := 0                        # the lantern you wake at
var items: Array = []
var taken: Array = []
var beaten: Array = []
var gate_open := false
var gate_node: Node3D
var fogs := {}                       # id -> {node, at, w, mat, out}
var drop := {}                       # the light you left: {at, n, node}
var boss: Node3D
var arena := {}
var waves: Array = []
var shots: Array = []
var lines: Array = []
var trial := ""                      # one fight only
var trial_t := 0.0
var touched := 0
var slow := 0.0
var hush := 0.0
var clean := true
var used: Array = []                 # flasks and such in this fight
var time := 0.0
var deaths := 0
var last_fall := ""
var ending := -1.0
var over_t := -1.0
var hint := ""
var near := {}                       # what [USE] would do
var shrine: Node3D
var beam: Node3D
var ready_ := false
var fog_clock := 0.0
var wrongs := {}                     # lesson -> how often it went wrong; -1: learned
var lesson := ""
var lesson_t := 9.0                  # since the last line came up
signal told(what: String, more: Variant)
func build() -> void:
	luck.randomize()
	Figure.Rig.load_all()
	Moves.fit()
	land.open()
	add_child(world)
	world.setup(land, ring.set_.low)
	fx.game = self
	add_child(fx)
	cam.game = self
	add_child(cam)
	cam.near = 0.08
	cam.far = 420.0
	you.setup(self)
	add_child(you)
	folk.append(you)
	var m: Dictionary = land.head.marks
	for l: Dictionary in m.lanterns: lamps.append(lantern(v(l.at), l.name))
	for f: Dictionary in m.foes:
		var n := Foe.new()
		add_child(n)
		var more := {}
		if f.has("sit"): more.sit = true
		if f.has("near"): more.near = float(f.near)
		n.setup(self, f.kind, v(f.at), f.yaw, more)
		foes.append(n)
		folk.append(n)
	for b: Dictionary in m.bosses:
		var n := Foe.new()
		add_child(n)
		n.setup(self, b.id, v(b.at), PI)
		n.close = 0.0
		foes.append(n)
		folk.append(n)
		b.foe = n
	for f: Dictionary in m.fogs: fog(f.id, v(f.at), f.w, f.h)
	for b: Dictionary in m.bosses: if b.out != null: fog(b.id + "_out", v(b.out), 4.6, 6.0)
	var g: Dictionary = m.gates[0]
	land.add([g.at[0], g.at[2], 0.35, 1.6, 0.0, 5.0, 10.0, 0.0, 0.0], "gate")
	gate_node = bars(v(g.at), g.w, g.h)
	var i := 0
	for t: Dictionary in m.items:
		items.append({at = v(t.at), what = t.what, id = "i%d" % i, node = mote(v(t.at) + Vector3(0, 0.75, 0), {oil = Color(1.0, 0.6, 0.2), shard = Color(0.5, 0.85, 1.0), light = Color(1.0, 0.92, 0.7)}[t.what])})
		i += 1
	for f: Array in m.flames: fx.flame(Vector3(f[0], f[1], f[2]), 0.75 * float(f[3]))
	shrine = Figure.new()                               # the first keeper, in stone, over the well
	add_child(shrine)
	shrine.setup("keeper", 1.35)
	shrine.hold("l", "lamp")
	shrine.play("torch_idle", 0.3, 0.0)
	shrine.step(1.0 / 60.0)
	shrine.position = v(m.statue)
	var stone := ShaderMaterial.new()
	stone.shader = preload("res://stone.gdshader")
	stone.set_shader_parameter("grain", Figure.noise())
	shrine.skin.material_override = stone
	great()
	ready_ = true
static func v(a: Array) -> Vector3: return Vector3(a[0], a[1], a[2])
# ---- things in the world
func lantern(at: Vector3, name: String) -> Dictionary:
	var n := Node3D.new()
	add_child(n)
	n.position = at
	var m := MeshInstance3D.new()
	m.mesh = Figure.Rig.made("lamp", true)
	m.material_override = Figure.paint()
	m.material_override.set_shader_parameter("glow", 0.0)
	m.scale = Vector3.ONE * 2.6
	m.position.y = 1.02
	n.add_child(m)
	for q: Array in [[0.34, 0.16, 0.08], [0.24, 0.12, 0.22], [0.09, 0.80, 0.62], [0.22, 0.08, 0.99]]:
		var c := MeshInstance3D.new()
		c.mesh = CylinderMesh.new()
		c.mesh.top_radius = q[0] * (0.9 if q[1] < 0.5 else 0.7)
		c.mesh.bottom_radius = q[0]
		c.mesh.height = q[1]
		c.mesh.radial_segments = 10
		c.position.y = q[2]
		var s := StandardMaterial3D.new()
		s.albedo_color = Color(0.10, 0.10, 0.12) if q[0] < 0.3 else Color(0.22, 0.23, 0.25)
		s.metallic = 0.5
		s.roughness = 0.6
		c.material_override = s
		n.add_child(c)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.68, 0.34)
	l.omni_range = 9.0
	l.light_energy = 0.0
	l.position.y = 1.7
	n.add_child(l)
	land.add([at.x, at.z, 0.34, -1, 0, at.y - 1, at.y + 1.6, 0, 1])
	return {at = at, name = name, lit = false, node = n, lamp = m, light = l, glow = 0.0}
func mote(at: Vector3, col: Color) -> Node3D:
	var n: Node3D = fx.flame(at - Vector3(0, 0.35, 0), 0.6, -1.0, col)
	return n
func fog(id: String, at: Vector3, w: float, h: float) -> void:
	var n := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(w, h)
	q.center_offset = Vector3(0, h * 0.5, 0)
	n.mesh = q
	var m := ShaderMaterial.new()
	m.shader = preload("res://fog.gdshader")
	m.set_shader_parameter("grain", Figure.noise())
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	n.position = at
	land.add([at.x, at.z, w * 0.5, 0.35, 0, at.y - 1, at.y + 7.0, 0, 1], "fog_" + id)
	fogs[id] = {node = n, at = at, mat = m, open = 0.0, shut = true}
func fog_set(id: String, shut: bool) -> void:
	if not fogs.has(id): return
	fogs[id].shut = shut
	land.shut("fog_" + id, shut)
func bars(at: Vector3, w: float, h: float) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.position = at
	var s := StandardMaterial3D.new()
	s.albedo_color = Color(0.09, 0.09, 0.10)
	s.metallic = 0.7
	s.roughness = 0.5
	for i in 9:
		var b := MeshInstance3D.new()
		b.mesh = CylinderMesh.new()
		b.mesh.top_radius = 0.035
		b.mesh.bottom_radius = 0.035
		b.mesh.radial_segments = 6
		var z := lerpf(-w * 0.5 + 0.1, w * 0.5 - 0.1, i / 8.0)
		b.mesh.height = h - 0.9 * absf(z) / w * 1.8
		b.position = Vector3(0, b.mesh.height * 0.5, z)
		b.material_override = s
		n.add_child(b)
	for y in [0.5, 1.6, 2.6]:
		var b := MeshInstance3D.new()
		b.mesh = BoxMesh.new()
		b.mesh.size = Vector3(0.05, 0.10, w)
		b.position.y = y
		b.material_override = s
		n.add_child(b)
	return n
func great() -> void:                                  # the lamp of the lighthouse, dark until the end
	var at := v(land.head.marks.great)
	var m := MeshInstance3D.new()
	m.mesh = SphereMesh.new()
	m.mesh.radius = 2.0
	m.mesh.height = 4.2
	var s := StandardMaterial3D.new()
	s.albedo_color = Color(0.05, 0.05, 0.06)
	s.emission_enabled = true
	s.emission = Color(1.0, 0.75, 0.42)
	s.emission_energy_multiplier = 0.0
	s.roughness = 0.2
	m.material_override = s
	add_child(m)
	m.position = at
	world.great = m
	beam = Node3D.new()
	add_child(beam)
	beam.position = at
	for i in 2:
		var b := MeshInstance3D.new()
		b.mesh = CylinderMesh.new()
		b.mesh.top_radius = 9.0
		b.mesh.bottom_radius = 1.2
		b.mesh.height = 150.0
		b.mesh.cap_top = false
		b.mesh.cap_bottom = false
		var q := ShaderMaterial.new()
		q.shader = preload("res://beam.gdshader")
		b.material_override = q
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.rotation = Vector3(-PI * 0.5 + 0.06, 0, 0) if i == 0 else Vector3(PI * 0.5 - 0.06, 0, 0)
		b.position = Vector3(0, 4.0, -75.0) if i == 0 else Vector3(0, 4.0, 75.0)
		beam.add_child(b)
	beam.visible = false
func lamp_great(k: float) -> void:
	(world.great.material_override as StandardMaterial3D).emission_energy_multiplier = k * 6.0
	beam.visible = k > 0.02
	for b: Node in beam.get_children(): (b as MeshInstance3D).material_override.set_shader_parameter("on", k)
# ---- the game that is kept
func state() -> Dictionary: return {here = here, lit = lamps.map(func (l: Dictionary) -> bool: return l.lit), taken = taken, beaten = beaten, gate = gate_open, arm = you.arm, level = you.level.duplicate(), shards = you.shards, most = you.flasks_max, light = you.light, drop = {} if drop.is_empty() else {x = drop.at.x, y = drop.at.y, z = drop.at.z, n = drop.n}, time = time, deaths = deaths, ease = ease_}
static func num(x: Variant, lo: float, hi: float) -> float: return clampf(float(x), lo, hi) if (x is int or x is float) and is_finite(float(x)) else lo
func fresh() -> void: load_({})
func load_(s: Dictionary) -> void:
	trial = ""
	calm()
	var lit: Variant = s.get("lit")
	for i in lamps.size():
		lamps[i].lit = lit is Array and i < lit.size() and lit[i] is bool and lit[i]
		lamps[i].glow = 1.0 if lamps[i].lit else 0.0
	here = int(num(s.get("here", -1), -1, lamps.size() - 1))
	if here >= 0 and not lamps[here].lit: here = -1
	var t: Variant = s.get("taken")
	taken = t.filter(func (x: Variant) -> bool: return x is String) if t is Array else []
	for i: Dictionary in items: i.node.visible = not i.id in taken
	var b: Variant = s.get("beaten")
	beaten = b.filter(func (x: Variant) -> bool: return x is String and x in ["bellward", "maren", "king"]) if b is Array else []
	var g: Variant = s.get("gate")
	set_gate(g is bool and g)
	var a: Variant = s.get("arm")
	you.equip(a if a is String and a in Moves.ORDER else "sword")
	var l: Variant = s.get("level")
	for k: String in you.level: you.level[k] = int(num(l.get(k, 0) if l is Dictionary else 0, 0, 30))
	you.shards = int(num(s.get("shards", 0), 0, 9))
	you.flasks_max = int(num(s.get("most", 3), 3, 9))
	you.light = int(num(s.get("light", 0), 0, 9999999))
	time = num(s.get("time", 0.0), 0.0, 1e9)
	deaths = int(num(s.get("deaths", 0), 0, 1e6))
	ease_ = int(num(s.get("ease", 1), 0, 2))
	undrop()
	var d: Variant = s.get("drop")
	if d is Dictionary and d.has("n"): leave_light(Vector3(num(d.get("x"), -100, 100), num(d.get("y"), -5, 60), num(d.get("z"), -400, 30)), int(num(d.n, 0, 9999999)))
	arrive()
func set_gate(o: bool) -> void:
	gate_open = o
	land.shut("gate", not o)
	gate_node.position.y = 5.0 + (3.6 if o else 0.0)
func hard() -> void:
	bite = EASE[ease_][2]
	patience = EASE[ease_][3]
	you.help = 1.0
func calm() -> void:
	boss = null
	arena = {}
	waves.clear()
	shots.clear()
	lines.clear()
	fx.wipe()
	ending = -1.0
	over_t = -1.0
	slow = 0.0
	danger = 0.0
	lamp_great(0.0)
	world.sky.set_shader_parameter("dawn", 0.0)
	cam.scene = {}
	hard()
# Wake at the last lantern, or on the jetty.
func arrive() -> void:
	calm()
	for f: Node3D in foes: put(f)
	for id: String in fogs:
		var who := id.trim_suffix("_out")
		fog_set(id, not who in beaten)
		fogs[id].node.visible = not who in beaten
	you.figures()
	you.hp = you.hp_max
	you.wind = you.wind_max
	you.flasks = you.flasks_max
	you.lock = null
	you.vel = Vector3.ZERO
	you.fall = 0.0
	you.guard = false
	you.fig.shine("fade", 0.0)
	if here >= 0:
		var l: Dictionary = lamps[here]
		you.position = land.push(l.at + Vector3(1.15, 0, 0.4), 0.4)
		you.yaw = you.turned(l.at - you.position)
	else:
		you.position = v(land.head.marks.start)
		you.yaw = 0.0
	you.position.y = land.ground(you.position.x, you.position.z, you.position.y + 0.5)
	you.unbind()
	you.fig.play("idle", 0.0, 0.0)
	cam.snap()
func put(f: Node3D) -> void:
	f.back_home()
	if f.boss and f.kind in beaten:
		f.hp = 0.0
		f.state = "dead"
		f.st = 9.0
		f.visible = false
# One fight and nothing else.
func fight(id: String) -> void:
	trial = id
	calm()
	for f: Node3D in foes: put(f)
	for f: Node3D in foes:
		if f.kind == id: f.back_home()
		else:
			f.state = "dead"
			f.st = 9.0
			f.visible = false
	var n: int = {bellward = 2, maren = 4, king = 6}[id]
	for k: String in you.level: you.level[k] = n
	you.shards = {bellward = 1, maren = 1, king = 2}[id]
	you.flasks_max = {bellward = 4, maren = 4, king = 5}[id]
	you.figures()
	you.hp = you.hp_max
	you.wind = you.wind_max
	you.flasks = you.flasks_max
	you.fig.shine("fade", 0.0)
	you.lock = null
	you.vel = Vector3.ZERO
	you.guard = false
	undrop()
	for i: String in fogs:
		fog_set(i, true)
		fogs[i].node.visible = true
	enter(id)
func ring_of(id: String) -> Dictionary:
	for b: Dictionary in land.head.marks.bosses: if b.id == id: return b
	return {}
func enter(id: String) -> void:
	arena = ring_of(id)
	boss = arena.foe
	boss.back_home()
	you.position = v(arena.enter) + Vector3(0, 0, -5.0)
	you.yaw = 0.0
	if boss.position.z < you.position.z - 13.0: boss.position = Vector3(boss.position.x, land.ground(boss.position.x, you.position.z - 13.0, you.position.y + 0.6), you.position.z - 13.0)
	you.unbind()
	you.fig.play("idle", 0.0, 0.0)
	cam.snap()
	fog_set(id, true)
	trial_t = 0.0
	touched = 0
	used.clear()
	hush = 1.1
	told.emit("enter", id)
func inside_ring(p: Vector3) -> Vector3:
	if arena.is_empty(): return p
	var m := v(arena.mid)
	if arena.has("box"): return Vector3(clampf(p.x, -6.5, 6.5), p.y, clampf(p.z, arena.box[2] + 2.5, arena.box[3] - 2.5))
	var d := p - m
	d.y = 0.0
	return m + d.limit_length(float(arena.r) - 2.5)
# ---- every moment
func tick(dt: float, turn: Vector2) -> void:
	if slow > 0.0:
		slow -= dt
		dt *= 0.25
	time += dt
	fog_clock += dt
	strikers = maxf(0.0, strikers - dt)
	danger = maxf(0.0, danger - dt)
	for f: Node3D in foes: if f.awake and f.alive() and f.far() < 14.0: danger = 1.5
	if boss and hush > 0.0:
		hush -= dt
		if hush <= 0.0:
			boss.wake()
			told.emit("boss", boss.k)
	if boss and boss.alive() and you.alive(): trial_t += dt
	you.tick(dt)
	for f: Node3D in foes:
		if f.state == "dead" and not f.visible: continue
		if f.position.distance_squared_to(you.position) < 3600.0 or f.awake: f.tick(dt)
		else: f.fig.visible = false
	apart(dt)
	blows(dt)
	if you.lock and (not is_instance_valid(you.lock) or not you.lock.alive() or you.lock.position.distance_to(you.position) > (24.0 if not you.lock.boss else 42.0)): relock()
	for f: Node3D in folk:
		var on: bool = f.state == "act" and f.visible and f.was.size() > 0
		if on: fx.trail(f, true, Color(0.75, 0.88, 1.0, 0.40) if f.team == 0 else Color(1.0, 0.45, 0.15, 0.85) if f.kind == "king" and f.phase == 2 else Color(0.4, 0.85, 1.0, 0.55) if f.kind == "maren" else Color(0.9, 0.85, 0.75, 0.30))
	look_around(dt)
	fx.step(dt)
	cam.tick(dt, turn)
	world.step(dt, cam.position)
	sounds.ears(cam, dt)
	if ending >= 0.0: dawn(dt)
	if over_t >= 0.0:
		var before := over_t
		over_t += dt
		if before < 3.6 and over_t >= 3.6: told.emit("woken", null)
func apart(dt: float) -> void:
	for f: Node3D in foes:
		if not f.alive() or not f.visible or f.off_ground or f.hidden > 0.0: continue
		var d: Vector3 = you.position - f.position
		if absf(d.y) > 1.6 or not you.alive(): continue
		d.y = 0.0
		var need: float = f.wide + you.wide + f.girth()
		if you.state == "roll" and f.size < 1.2 and you.safe:          # a roll goes past somebody, close by, not through them
			var on: float = d.dot(you.dir)
			var room := need * 0.95
			if on > room or on < -room - 0.9: continue
			var off: Vector3 = d - you.dir * on
			var way: Vector3 = off.normalized() if off.length() > 0.03 else you.dir.cross(Vector3.UP)
			var least := sqrt(maxf(0.0, room * room - on * on)) if on > -room * 0.7 else room * 0.8
			if off.length() < least: you.slide(way * minf(least - off.length(), 6.5 * dt))
			continue
		if d.length() < need and d.length() > 0.001:
			var push := d.normalized() * (need - d.length())
			you.slide(push * clampf(f.weight / (f.weight + you.weight), 0.3, 1.0))
			if not f.boss: f.slide(-push * 0.3)
	# and they do not stand in each other either
	for i in foes.size():
		var a: Node3D = foes[i]
		if not a.awake or not a.alive() or not a.visible or a.off_ground or a.hidden > 0.0: continue
		for j in range(i + 1, foes.size()):
			var b: Node3D = foes[j]
			if not b.awake or not b.alive() or not b.visible or b.off_ground or b.hidden > 0.0: continue
			var d: Vector3 = a.position - b.position
			if absf(d.y) > 1.6: continue
			d.y = 0.0
			var need: float = a.wide + b.wide
			if d.length() >= need: continue
			var push := (d.normalized() if d.length() > 0.001 else Vector3.RIGHT) * (need - d.length())
			a.slide(push * b.weight / (a.weight + b.weight))
			b.slide(-push * a.weight / (a.weight + b.weight))
func look_around(dt: float) -> void:
	near = {}
	hint = ""
	var p: Vector3 = you.position
	for i in lamps.size():
		var l: Dictionary = lamps[i]
		l.glow = move_toward(l.glow, 1.0 if l.lit else 0.0, dt * 0.9)
		var d: float = p.distance_to(l.at)
		l.light.visible = l.glow > 0.0 and d < 45.0
		if l.light.visible:
			l.light.light_energy = l.glow * (1.9 + 0.15 * sin(fog_clock * 8.0 + i))
			if d < 14.0 and luck.randf() < dt * 3.0: fx.one(l.at + Vector3(0, 1.5, 0) + fx.rnd(0.2), Vector3(0, 0.6, 0) + fx.rnd(0.15), Color(1.0, 0.7, 0.35), 1.4, 0.035, 0.0, 0.5, -0.2)
		l.lamp.material_override.set_shader_parameter("glow", l.glow * 1.6)
		if d < 2.1 and danger <= 0.0 and boss == null: near = {what = "lamp", n = i, text = "Rest" if l.lit else "Light the lantern"}
	for i: Dictionary in items:
		if i.node.visible and p.distance_to(i.at) < 1.7: near = {what = "item", item = i, text = "Take it"}
	if not gate_open and p.distance_to(gate_node.position) < 2.6: near = {what = "gate", text = "Open the gate"}
	for id: String in fogs:
		var f: Dictionary = fogs[id]
		if f.node.visible: f.mat.set_shader_parameter("on", clampf(1.0 - f.open, 0.0, 1.0) * lerpf(0.04, 1.0, smoothstep(1.5, 6.5, cam.position.distance_to(f.at + Vector3(0, 1.5, 0)))))
		if not f.shut and f.node.visible:
			f.open += dt * 0.7
			if f.open >= 1.0: f.node.visible = false
		elif f.shut: f.open = 0.0
		if f.shut and not id.ends_with("_out") and boss == null and p.distance_to(f.at) < 2.4 and trial == "": near = {what = "fog", id = id, text = "Go through the mist"}
	if not drop.is_empty() and you.alive() and p.distance_to(drop.at) < 1.5:
		you.light += drop.n
		told.emit("back", drop.n)
		sounds.play("got_light", -3.0)
		fx.souls(drop.at, 24)
		cups.win("fetched")
		undrop()
	if trial == "":
		for n: Dictionary in land.head.marks.notes:
			if p.distance_to(v(n.at)) < 3.4: hint = NOTES[n.text][0]
	if hint == "" and trial == "" and you.hp < you.hp_max * 0.45 and you.flasks > 0 and deaths == 0 and danger > 0.0: hint = NOTES.heal[0]
	teach(dt)
	if fmod(fog_clock, 0.4) < dt and danger <= 0.0 and not world.light:                  # something drifts over the ground
		var a := luck.randf() * TAU
		var q: Vector3 = p + Vector3(cos(a), 0, sin(a)) * luck.randf_range(4, 14)
		fx.one(q + Vector3(0, 0.35, 0), Vector3(0.35, 0.02, 0.1), Color(0.45, 0.58, 0.70, 0.10), 5.0, 2.2, 0.35, 0.0, 0.0, true)
func use() -> void:
	match near.get("what", ""):
		"lamp":
			var l: Dictionary = lamps[near.n]
			here = near.n
			you.yaw = you.turned(l.at - you.position)
			you.kneel(true)
			if not l.lit:
				l.lit = true
				sounds.play("lit", 0.0)
				fx.souls(l.at + Vector3(0, 1.0, 0), 40)
				told.emit("lit", l.name)
				if lamps.all(func (q: Dictionary) -> bool: return q.lit): cups.win("all_lamps")
				cups.win("lamp")
			else: sounds.play("rest", -3.0)
			rest()
			told.emit("rest", near.n)
		"item":
			var i: Dictionary = near.item
			i.node.visible = false
			taken.append(i.id)
			sounds.play("got", -2.0)
			fx.souls(i.at, 18)
			match i.what:
				"oil":
					you.flasks_max += 1
					you.flasks += 1
					told.emit("item", ["A FLASK OF OIL", "You can drink once more"])
				"shard":
					you.shards += 1
					told.emit("item", ["BELL BRONZE", "Your weapons bite deeper"])
				"light":
					you.light += 350
					told.emit("item", ["A KEPT FLAME", "350 light"])
			if items.all(func (q: Dictionary) -> bool: return q.id in taken): cups.win("found_all")
			told.emit("keep", null)
		"gate":
			if you.position.x < gate_node.position.x:
				set_gate(true)
				gate_node.position.y = 5.0
				create_tween().tween_property(gate_node, "position:y", 8.6, 2.2)
				sounds.at("gate", gate_node.position, 0.0)
				told.emit("say", "The way to the square is open")
				cups.win("short")
				told.emit("keep", null)
			else: say("It is barred from the other side")
		"fog": told.emit("through", near.id)
func rest() -> void:
	for f: Node3D in foes: if not f.boss: put(f)
	you.figures()
	you.hp = you.hp_max
	you.wind = you.wind_max
	you.flasks = you.flasks_max
	told.emit("keep", null)
func cost() -> int:
	var n: int = you.level.life + you.level.wind + you.level.might + you.level.lamp
	return int(160 + 70 * n + 9 * n * n)
func raise(k: String) -> bool:
	if you.light < cost() or you.level[k] >= 30: return false
	you.light -= cost()
	you.level[k] += 1
	you.figures()
	you.hp = you.hp_max
	you.wind = you.wind_max
	sounds.play("raise", -2.0)
	fx.souls(you.position, 20)
	cups.win("raised")
	if you.level.life + you.level.wind + you.level.might + you.level.lamp >= 15: cups.win("strong")
	told.emit("keep", null)
	return true
func travel(i: int) -> void:
	here = i
	told.emit("keep", null)
	arrive()
	you.kneel(false)
	cups.win("travel")
func next_arm() -> void:
	var i := Moves.ORDER.find(you.arm)
	you.equip(Moves.ORDER[(i + 1) % 3])
	sounds.play("draw", -8.0)
	told.emit("arm", you.arm)
func leave_light(at: Vector3, n: int) -> void:
	undrop()
	if n <= 0: return
	drop = {at = at, n = n, node = fx.flame(at + Vector3(0, 0.2, 0), 1.0, -1.0, Color(1.0, 0.85, 0.5))}
func undrop() -> void:
	if not drop.is_empty(): drop.node.queue_free()
	drop = {}
# ---- who fights whom
func may_strike(f: Node3D) -> bool:                   # they do not all come at once
	if f.boss: return true
	if strikers > 0.0 and last_strike != f: return false
	if ease_ < 2: for o: Node3D in foes: if o != f and o.state == "act" and o.awake and o.alive(): return false
	strikers = 0.9 * patience
	last_strike = f
	return true
func nearest(f: Node3D, far: float, angle: float) -> Node3D:
	var best: Node3D = null
	var d := far
	for o: Node3D in foes:
		if not o.alive() or not o.visible or o.hidden > 0.0: continue
		var e: Vector3 = o.position - f.position
		if absf(e.y) > 2.5: continue
		var l: float = e.length() - o.wide
		if l < d and absf(wrapf(f.turned(e) - f.yaw, -PI, PI)) < angle:
			d = l
			best = o
	return best
func opened(f: Node3D) -> Node3D:
	for o: Node3D in foes:
		if o.alive() and o.opened and o.state == "open":
			var e: Vector3 = o.position - f.position
			if absf(e.y) < 1.5 and e.length() < 1.75 + o.wide * 1.3 and absf(wrapf(f.turned(e) - f.yaw, -PI, PI)) < 1.4: return o
	return null
# Somebody close ahead who shows you his back and has not noticed you.
func unseen(f: Node3D) -> Node3D:
	for o: Node3D in foes:
		if o.awake or o.boss or o.sit or not o.alive() or o.state != "stand" or not o.visible: continue
		var e: Vector3 = o.position - f.position
		if absf(e.y) < 0.6 and e.length() < 1.75 and absf(wrapf(f.turned(e) - f.yaw, -PI, PI)) < 0.9 and absf(wrapf(f.turned(e) - o.yaw, -PI, PI)) < 1.0: return o
	return null
func seen() -> Array:                                  # whom you could keep your eyes on
	var o: Array = []
	for f: Node3D in foes:
		if not f.alive() or not f.visible or f.hidden > 0.0: continue
		var d: Vector3 = f.position - you.position
		if d.length() > (20.0 if not f.boss else 40.0) or absf(d.y) > 5.0: continue
		var a := wrapf(you.turned(d) - cam.yaw, -PI, PI)
		if absf(a) > 1.3: continue
		if land.ray(cam.position, f.chest(), 0.4) < 0.96 and land.ray(you.chest(), f.chest(), 0.4) < 0.96: continue
		o.append([f, a, d.length()])
	return o
func lock_on() -> void:
	if you.lock:
		you.lock = null
		return
	var best: Node3D = null
	var g := INF
	for s: Array in seen():
		var k: float = s[2] + absf(s[1]) * 9.0
		if k < g:
			g = k
			best = s[0]
	you.lock = best
	if best: sounds.play("lock", -12.0)
	else:
		cam.yaw = you.yaw
		cam.pitch = -0.16
func relock() -> void:
	you.lock = null
	if boss and boss.alive() or danger > 0.0:
		var f := nearest(you, 9.0, 1.6)
		if f and f.awake: you.lock = f
func switch(side: float) -> void:
	if not you.lock: return
	var mine := wrapf(you.turned(you.lock.position - you.position) - cam.yaw, -PI, PI)
	var best: Node3D = null
	var g := INF
	for s: Array in seen():
		if s[0] == you.lock: continue
		var d: float = (mine - s[1]) * side
		if d > 0.0 and d < g:
			g = d
			best = s[0]
	if best:
		you.lock = best
		sounds.play("lock", -14.0, 1.1)
# ---- shockwaves, blades of water, fire
func wave(by: Node3D, at: Vector3, r: float, dmg: float, kind: String, mark := -1) -> void:          # mark: the blow it belongs to
	at.y = land.ground(at.x, at.z, by.position.y + 0.6) + 0.04
	var col: Color = {stone = Color(0.55, 0.60, 0.66), water = Color(0.35, 0.75, 0.95), fire = Color(1.0, 0.42, 0.10), sound = Color(1.0, 0.78, 0.40)}[kind]
	var o: Dictionary = fx.torus(at, 0.4, col, {stone = 0.55, water = 0.9, fire = 1.3, sound = 1.1}[kind], r / 9.5 + 0.12, kind == "fire")
	waves.append({by = by, at = at, r = 0.6, most = r, dmg = dmg * bite, kind = kind, hit = false, ring = o, mark = mark})
	sounds.at({stone = "slam", water = "splash_big", fire = "fire", sound = "toll_low"}[kind], at, 1.0)
	shake(0.42 if kind == "stone" else 0.25)
	if kind in ["stone", "fire"]: fx.dust(at, 2.0)
	if kind == "water": fx.spray(at, 18, 1.8)
	world.ripple(at, 1.0)
func line(by: Node3D, at: Vector3, dir: Vector3, far: float) -> void:
	lines.append({by = by, at = at, dir = dir, far = far, gone = 0.0, hit = false, last = 0.0})
	sounds.at("fire", at, -1.0)
func shoot(by: Node3D, at: Vector3, dir: Vector3, kind: String) -> void:
	var n: Node3D
	if kind == "ember": n = fx.flame(at, 0.8)
	else:
		n = MeshInstance3D.new()
		n.mesh = crescent()
		var m := ShaderMaterial.new()
		m.shader = preload("res://crescent.gdshader")
		m.set_shader_parameter("grain", Figure.noise())
		n.material_override = m
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fx.add_child(n)
	shots.append({by = by, at = at, dir = dir.normalized(), kind = kind, node = n, life = 4.5 if kind == "ember" else 1.7, dmg = float(by.move.dmg) * bite, age = 0.0})
	sounds.at("ember" if kind == "ember" else "cut_water", at, -2.0)
static var _moon: ArrayMesh
static func crescent() -> ArrayMesh:
	if _moon: return _moon
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	var P := PackedVector3Array()
	var U := PackedVector2Array()
	var I := PackedInt32Array()
	for i in 21:
		var g := lerpf(-1.15, 1.15, i / 20.0)
		var w := 0.62 * cos(g * 1.3)
		var d := Vector3(sin(g) * 1.5, 0, -cos(g) * 1.5 + 1.1)
		P.append(d)
		P.append(d + Vector3(0, 0, maxf(0.02, w)))
		U.append(Vector2(i / 20.0, 0))
		U.append(Vector2(i / 20.0, 1))
		if i < 20: I.append_array([i * 2, i * 2 + 1, i * 2 + 2, i * 2 + 1, i * 2 + 3, i * 2 + 2])
	a[Mesh.ARRAY_VERTEX] = P
	a[Mesh.ARRAY_TEX_UV] = U
	a[Mesh.ARRAY_INDEX] = I
	_moon = ArrayMesh.new()
	_moon.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return _moon
func blows(dt: float) -> void:
	var p: Vector3 = you.position
	for w: Dictionary in waves:
		w.r += 9.5 * dt
		w.ring.r = w.r
		var d := Vector2(p.x - w.at.x, p.z - w.at.z).length()
		if w.mark >= 0 and w.by.marked == w.mark: w.hit = true
		if not w.hit and absf(d - w.r) < 0.55 and absf(p.y - w.at.y) < 1.3 and w.r <= w.most:
			var r: String = you.struck(null, w.dmg, 0.0, w.at + Vector3(0, 1, 0), {knock = 1, parry = false})
			w.hit = true
			if w.mark >= 0: w.by.marked = w.mark
			if r == "hit": touched += 1
		if w.kind == "fire" and luck.randf() < 0.8:
			var a := luck.randf() * TAU
			fx.embers(w.at + Vector3(cos(a), 0, sin(a)) * w.r, 2)
	waves = waves.filter(func (w: Dictionary) -> bool: return w.r < w.most)
	for l: Dictionary in lines:
		l.gone += 13.0 * dt
		var q: Vector3 = l.at + l.dir * l.gone
		if l.gone - l.last > 0.8:
			l.last = l.gone
			q.y = land.ground(q.x, q.z, l.at.y + 0.6)
			if q.y > -5.0 and not land.inside(q.x, q.y + 0.6, q.z):
				fx.flame(q, 1.5, 0.7)
				fx.embers(q, 5)
			else: l.gone = l.far
		if not l.hit and Vector2(p.x - q.x, p.z - q.z).length() < 0.95 and absf(p.y - l.at.y) < 1.3:
			l.hit = true
			if you.struck(null, 22.0 * bite, 0.0, q, {knock = 1, parry = false}) == "hit": touched += 1
	lines = lines.filter(func (l: Dictionary) -> bool: return l.gone < l.far)
	for s: Dictionary in shots:
		s.life -= dt
		s.age += dt
		var speed := 14.0
		if s.kind == "ember":
			speed = lerpf(2.0, 11.5, smoothstep(0.35, 1.3, s.age))
			var to: Vector3 = (you.chest() - s.at).normalized()
			if s.age < 2.2: s.dir = s.dir.slerp(to, minf(1.0, dt * (3.4 if s.age > 0.4 else 0.6))).normalized()
			if luck.randf() < 0.5: fx.embers(s.at, 1)
		elif luck.randf() < 0.6: fx.spray(s.at - Vector3(0, 0.7, 0), 2)
		s.at += s.dir * speed * dt
		s.node.position = s.at - (Vector3(0, 0.3, 0) if s.kind == "ember" else Vector3.ZERO)
		if s.kind != "ember": s.node.rotation = Vector3(0, atan2(-s.dir.x, -s.dir.z), 0.12)
		if land.inside(s.at.x, s.at.y, s.at.z): s.life = 0.0
		elif s.at.distance_to(you.chest()) < (0.65 if s.kind == "ember" else 1.0) and not s.has("past"):
			var r: String = you.struck(null, s.dmg, 0.0, s.at, {parry = false})
			if r == "miss": s.past = true
			else: s.life = 0.0
			if r == "hit": touched += 1
		if s.life <= 0.0:
			if s.kind == "ember": fx.embers(s.at, 12)
			else: fx.spray(s.at, 14, 1.4)
			s.node.queue_free()
	shots = shots.filter(func (s: Dictionary) -> bool: return s.life > 0.0)
# ---- what is heard, seen and counted
func wet(p: Vector3) -> bool:
	for w: Array in land.head.marks.water: if absf(p.x - w[0]) < w[3] * 0.5 and absf(p.z - w[2]) < w[4] * 0.5 and p.y < w[1] + 0.05: return true
	return false
func footstep(f: Node3D, speed: float) -> void:
	var far: float = f.position.distance_to(cam.position)
	if far > 24.0: return
	var db: float = -17.0 + minf(5.0, speed) + (f.size - 1.0) * 14.0 + (0.0 if f.team == 0 else -3.0)
	if f.wet:
		sounds.at("step_wet", f.position, db + 3.0, 1.0 / f.size)
		if far < 16.0:
			world.ripple(f.position, 0.45)
			fx.spray(f.position + Vector3(0, 0.15, 0), 3, 0.6)
	else: sounds.at("step", f.position, db, 1.0 / sqrt(f.size))
	if f.team == 0 or f.kind in ["knight", "king", "bellward"]: sounds.at("clank", f.position, db - 7.0, 1.0 / f.size)
	if f.size > 1.3: shake(0.05)
func shake(k: float) -> void: if ring.set_.shake: cam.shake = minf(0.8, maxf(cam.shake, k))
func buzz(a: float, b: float, t: float) -> void: ring.buzz(a, b, t)
func dust(p: Vector3, k: float) -> void:
	if wet(p):
		fx.spray(p, 10, 1.2)
		world.ripple(p, 0.7)
	else: fx.dust(p, k)
func thud(p: Vector3, k: float) -> void:
	p.y = land.ground(p.x, p.z, you.position.y + 1.0)
	if p.y < -5.0: return
	dust(p, 1.3)
	sounds.at("slam", p, -3.0 + k * 3.0)
	shake(0.2 + 0.2 * k)
	fx.sparks(p + Vector3(0, 0.1, 0), 10)
func splash(p: Vector3, k: float) -> void:
	fx.spray(Vector3(p.x, 0.0, p.z), 30, 2.0 * k)
	sounds.at("splash_big", p, 0.0)
func wrongly(what: String, most: int) -> void:
	if boss == null or wrongs.get(what, 0) < 0: return
	wrongs[what] = wrongs.get(what, 0) + 1
	if wrongs[what] < most or lesson != "" or lesson_t < LESSON.between: return
	lesson = what
	lesson_t = 0.0
func learned(what: String) -> void:
	wrongs[what] = -1
	if lesson == what: lesson = ""
func breathless() -> void:
	told.emit("refused", null)
	wrongly("breath", 3)
func teach(dt: float) -> void:
	lesson_t += dt
	if lesson == "": return
	if boss == null or lesson_t > LESSON.long:
		if lesson == "breath": learned("breath")
		lesson = ""
	else: hint = LESSONS[lesson]
func say(t: String) -> void: told.emit("say", t)
func healed() -> void:
	fx.embers(you.chest(), 16, Color(1.0, 0.75, 0.35))
	sounds.play("healed", -6.0)
	used.append("flask")
func slipped() -> void:
	learned("roll")
	sounds.play("slip", -14.0)
	cups.count("slips", 1, "slips", 100)
func parried(p: Vector3) -> void:
	sounds.play("parry", 0.0, 1.0, 0.0)
	fx.sparks(p, 30, Color(1.0, 0.9, 0.6))
	fx.gleam(p, Color(1.0, 0.95, 0.8))
	slow = 0.22
	shake(0.25)
	buzz(0.6, 0.8, 0.16)
	told.emit("parry", null)
	cups.win("parry")
	cups.count("parries", 1, "parry50", 50)
func blocked(p: Vector3, by_blade := false) -> void:
	if by_blade: wrongly("counter", 3)
	sounds.at("block", p, -3.0)
	fx.sparks(p, 12)
	shake(0.12)
	buzz(0.3, 0.2, 0.08)
func hurt(d: float, p: Vector3) -> void:
	sounds.at("hurt", p, -2.0)
	sounds.at("grunt", p, -6.0)
	shake(0.18 + d * 0.006)
	buzz(0.5, 0.9, 0.16)
	fx.cut(p, Vector3.UP * 0.3, false)
	told.emit("hurt", d)
	wrongly("roll", 2)
	if boss: touched += 1
func cut_(p: Vector3, d: Vector3, n: float, deep: bool, kind: String) -> void:
	sounds.at("deep" if deep else "hit_armour" if kind in ["knight", "bellward", "king"] else "hit", p, 0.0)
	fx.cut(p, d, true)
	if kind in ["knight", "bellward", "king", "soldier"]: fx.sparks(p, 8)
	if deep:
		fx.cut(p, d + Vector3.UP, true)
		slow = 0.25
	told.emit("cut", [p, n])
func staggered(f: Node3D) -> void:
	sounds.at("stance_broken" if f.boss else "stagger", f.chest(), 1.0)
	fx.gleam(f.chest(), Color(1.0, 0.85, 0.5))
	told.emit("open", f)
	if f.boss: wrongly("deep", 1)
func second(f: Node3D) -> void:
	slow = 0.5
	shake(0.5)
	if f.kind != "bellward": sounds.at("boss_" + f.kind, f.chest(), 3.0, 0.9)          # his own comes when he strikes the bell
	fx.embers(f.chest(), 40) if f.kind != "maren" else fx.mist(f.position, 40)
	told.emit("second", f)
func slain(f: Node3D) -> void:
	var n: int = f.k.light
	if trial == "": you.light += n
	told.emit("light", n)
	sounds.at("fall_" + ("boss" if f.boss else "foe"), f.chest(), 0.0)
	cups.count("downs", 1, "downs200", 200)
	if cups.one_of("kinds", f.kind) >= 6: cups.win("everyone")
	if f.kind == "knight": cups.win("knight")
	if not f.boss: return
	slow = 1.6
	waves.clear()
	lines.clear()
	for s: Dictionary in shots: s.life = 0.0
	cups.win(f.kind)
	if touched == 0: cups.win("untouched")
	if not "flask" in used: cups.win("dry")
	if you.arm != "" and cups.one_of("boss_arms", you.arm) >= 3: cups.win("all_arms")
	if ease_ == 2: cups.win("cruel")
	cups.keep()
	boss = null
	told.emit("beaten", f)
	if trial != "": return
	if not f.kind in beaten: beaten.append(f.kind)
	for id: String in [f.kind, f.kind + "_out"]: fog_set(id, false)
	told.emit("keep", null)
	if f.kind == "king":
		cups.win("dawn")
		if deaths == 0: cups.win("one_life")
		if time < 1500.0: cups.win("fast")
		ending = 0.0
func fell(how: String) -> void:
	last_fall = how
	deaths += 1
	sounds.play("dead", 0.0)
	slow = 0.7
	you.lock = null
	if trial == "":
		leave_light(you.last_ground, you.light)
		you.light = 0
		cups.win("fell")
	told.emit("dead", how)
	over_t = 0.0
	told.emit("keep", null)
# The lamp burns again.
func dawn(dt: float) -> void:
	var before := ending
	ending += dt
	if before < 4.0 and ending >= 4.0:
		var g := v(land.head.marks.great)
		cam.scene = {from = Vector3(16, 12.5, -318), to = Vector3(27, 24, -300), look = Vector3(0, 16, -345), look2 = g + Vector3(0, -6, 0), time = 0.0, long = 13.0, stay = true}
		sounds.play("great", 2.0)
		you.unbind()
		told.emit("ending", null)
	if ending >= 5.0: lamp_great(clampf((ending - 5.0) / 3.0, 0.0, 1.0))
	beam.rotation.y += dt * 0.35
	world.sky.set_shader_parameter("dawn", clampf((ending - 6.0) / 10.0, 0.0, 0.85))
	world.env.ambient_light_energy = 0.95 + 0.5 * clampf((ending - 6.0) / 10.0, 0.0, 1.0)
	if before < 17.5 and ending >= 17.5: told.emit("ended", null)
