extends Node3D
# A race to look at: the world, eight karts, a camera and a picture for each person.
const Race := preload("race.gd")
const Racer := preload("racer.gd")
const World := preload("world.gd")
const Kart := preload("kart.gd")
const Cam := preload("cam.gd")
const Fx := preload("fx.gd")
const Doll := preload("doll.gd")
signal heard(who, what, more)
var race: Node
var world := World.new()
var fx := Fx.new()
var karts: Array = []
var cams: Array = []
var boxes: Array = []            # SubViewportContainers, when the screen is shared
var seen: Array = []             # the racers the cameras follow
var stage: Node                  # where the pictures go
var built := ""
var low := false
var beside := false              # two people side by side instead of above each other
var ghost: Node3D
var ghost_c: RefCounted
var ghost_data := PackedFloat32Array()
var tape := PackedFloat32Array()
var taped := 0.0
var host_3d := false
var smooth := Viewport.MSAA_4X
var scale_ := 1.0
func _ready() -> void:
	add_child(world)
	add_child(fx)
	host_3d = get_viewport().disable_3d
func _exit_tree() -> void: get_viewport().disable_3d = host_3d
# Where on the screen each person looks, as parts of the whole.
static func parts(n: int, side: bool) -> Array:
	match n:
		1: return [Rect2(0, 0, 1, 1)]
		2: return [Rect2(0, 0, 0.5, 1), Rect2(0.5, 0, 0.5, 1)] if side else [Rect2(0, 0, 1, 0.5), Rect2(0, 0.5, 1, 0.5)]
	return [Rect2(0, 0, 0.5, 0.5), Rect2(0.5, 0, 0.5, 0.5), Rect2(0, 0.5, 0.5, 0.5), Rect2(0.5, 0.5, 0.5, 0.5)].slice(0, n)
func close() -> void:
	for k: Node in karts + cams + boxes: k.queue_free()
	karts.clear()
	cams.clear()
	boxes.clear()
	seen.clear()
	if race:
		race.queue_free()
		race = null
	if ghost:
		ghost.queue_free()
		ghost = null
	get_viewport().disable_3d = host_3d
	fx.clear()
# who: like in race.gd, with a look for each. watch: which seats have a picture; empty: a camera that wanders.
func open(track: String, who: Array, how: Dictionary, watch: int) -> void:
	close()
	race = Race.new()
	add_child(race)
	race.set_up(track, who, how)
	race.said.connect(hear)
	if built != track:
		world.build(race.road)
		built = track
	for i in who.size():
		var k := Kart.new()
		add_child(k)
		k.dress(who[i].look, who[i].kart)
		karts.append(k)
	for i in maxi(1, watch):
		var c: Variant = race.racers.filter(func (r: RefCounted) -> bool: return r.seat == i) if watch > 0 else [race.racers[0]]
		seen.append(c[0])
	var many := seen.size()
	for i in many:
		var cam := Cam.new()
		cams.append(cam)
		if many == 1:
			add_child(cam)
			cam.make_current()
		else:
			var box := SubViewportContainer.new()
			box.stretch = true
			box.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var v := SubViewport.new()
			v.world_3d = get_viewport().find_world_3d()
			v.msaa_3d = smooth
			v.scaling_3d_scale = scale_
			v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			v.audio_listener_enable_3d = false
			box.add_child(v)
			v.add_child(cam)
			stage.add_child(box)
			stage.move_child(box, i)
			boxes.append(box)
			cam.make_current()
	if many > 1: get_viewport().disable_3d = true
	fit()
	quality()
	for i in many: cams[i].start(seen[i])
	tape = PackedFloat32Array()
	taped = 0.0
	draw(0.001)
func quality() -> void:
	world.sun.shadow_enabled = not low and seen.size() < 3
	for b: Node in boxes:
		b.get_child(0).msaa_3d = smooth
		b.get_child(0).scaling_3d_scale = scale_
func fit() -> void:
	if boxes.is_empty(): return
	var all := parts(boxes.size(), beside)
	var s: Vector2 = get_viewport().get_visible_rect().size
	for i in boxes.size():
		var g := 2.0
		boxes[i].position = all[i].position * s + Vector2(g if all[i].position.x > 0.0 else 0.0, g if all[i].position.y > 0.0 else 0.0)
		boxes[i].size = all[i].size * s - Vector2(g if all[i].size.x < 1.0 else 0.0, g if all[i].size.y < 1.0 else 0.0)
func ghost_from(data: PackedFloat32Array, look: Dictionary, kart: int) -> void:
	if data.size() < 16: return
	ghost_data = data
	ghost = Kart.new()
	add_child(ghost)
	ghost.dress(look, kart)
	ghost_c = Racer.new()
	ghost_c.road = race.road
	ghost_c.kart = kart
	ghost_step(0.01)
func ghost_step(dt: float) -> void:
	var t: float = maxf(0.0, race.time) * 10.0
	var i := mini(int(t), ghost_data.size() / 4 - 2)
	var u := clampf(t - i, 0.0, 1.0)
	var a := i * 4
	var s0 := ghost_data[a]
	ghost_c.s = race.road.lap(s0 + race.road.gap(s0, ghost_data[a + 4]) * u)
	ghost_c.d = lerpf(ghost_data[a + 1], ghost_data[a + 5], u)
	var yaw := lerp_angle(ghost_data[a + 3], ghost_data[a + 7], u)
	ghost_c.steer = clampf(wrapf(yaw - ghost_c.yaw, -PI, PI) * 12.0, -1.0, 1.0)
	ghost_c.yaw = yaw
	ghost_c.v = 20.0
	ghost_c.p = race.road.at(ghost_c.s, ghost_c.d)
	ghost_c.p.y = lerpf(ghost_data[a + 2], ghost_data[a + 6], u)
	ghost.follow(ghost_c, dt, race.clock)
	ghost.ghostly(0.5)
	ghost.visible = i < ghost_data.size() / 4 - 2 and ghost_c.p.distance_to(seen[0].p) > 1.5
# Ten times a second, for the ghost.
func record(c: RefCounted) -> void:
	while race.time >= taped and c.done <= 0.0 and tape.size() < 24000:
		tape.append_array([c.s, c.d, c.p.y, c.yaw + c.lean])
		taped += 0.1
func step(dt: float, wish: Dictionary) -> void:
	# Fast karts and thin things: never more than a sixtieth at a time.
	var n := maxi(1, ceili(dt / 0.0175))
	for i in n:
		race.step(dt / n, wish)
		for k: int in wish: # a press counts once
			wish[k] = wish[k].duplicate()
			wish[k].hopped = false
			wish[k].use = false
func draw(dt: float, looks: Array = []) -> void:
	if race == null: return
	for i in karts.size():
		karts[i].follow(race.racers[i], dt, race.clock)
		fx.trail(race.racers[i], dt)
	if ghost: ghost_step(dt)
	fx.step(dt, race)
	world.show_race(race, dt)
	var wide := 0.86 if seen.size() == 2 and not beside else 1.0
	for i in seen.size(): cams[i].follow(seen[i], dt, looks[i] if i < looks.size() else false, wide)
	if world.dome and not cams.is_empty(): world.dome.position = Vector3.ZERO
func cam_of(c: RefCounted) -> Camera3D:
	var i := seen.find(c)
	return cams[i] if i >= 0 else null
func hear(c: Variant, what: String, more: Variant) -> void:
	var cam: Variant = cam_of(c) if c else null
	match what:
		"box": fx.puff(race.road.at(more.s, more.d, 1.1), 14, Color("ffb21a"), 0.3, 5.0, 0.6, 4.0, 9.0)
		"coin": fx.puff(race.road.at(more.s, more.d, 0.8), 6, Color("ffb21a"), 0.14, 2.5, 0.4, 3.0, 4.0, true)
		"hurt":
			fx.cloud(c.p + Vector3.UP * 0.5, 12, Color("d6cddf"), 0.8, 0.9, 0.5, 3.0)
			for i in more.lost: fx.puff(c.p + Vector3.UP, 2, Color("ffb21a"), 0.22, 4.0, 0.9, 6.0, 14.0, true)
			if cam: cam.shake(1.0)
		"burst":
			var at: Vector3 = race.road.at(more.s, more.d, 0.8)
			fx.puff(at, 60, Color("ff6a14"), 0.42, 11.0, 0.9, 6.0, 6.0, true)
			for q: RefCounted in seen: if q.p.distance_to(at) < 30.0: cam_of(q).shake(1.2)
		"broke": fx.puff(race.road.at(more.s, more.d, 0.6), 16, {yarn = Color("2a2438"), plane = Color("ff5a14"), marbles = Color("cfd6e6")}.get(more.kind, Color("ffb21a")), 0.24, 5.0, 0.6, 4.0, 9.0)
		"popped": fx.puff(c.p + Vector3.UP * 0.6, 20, Color("f4f7ff"), 0.20, 5.0, 0.4, 2.5, 2.0, true)
		"land":
			if more > 4.5: fx.cloud(c.p + Vector3.UP * 0.12, 7, Color("c9c0d2"), 0.55, 0.6, 0.36, 2.4, c.ahead() * c.v * 0.45)
		"wall":
			fx.puff(c.p + Vector3.UP * 0.4, 7, Color("ffe08a"), 0.2, 3.5, 0.4, 2.0, 5.0)
			if cam: cam.shake(clampf(more / 24.0, 0.2, 0.8))
		"knock": fx.puff(more.at + Vector3.UP * 0.5, 5, Color("ffe07a"), 0.16, 3.5, 0.3, 2.0, 3.0, true)
		"started", "drift1", "drift2", "drift3", "fizz", "pad", "slipped", "tricked":
			fx.puff(c.p + Vector3.UP * 0.4, 12, Color("ffb02e") if not what in ["drift1", "drift3"] else fx.TIER[1 if what == "drift1" else 3], 0.28, 4.0, 0.4, 2.0, 2.0, true, c.ahead() * c.v * 0.5)
			if cam: cam.shake(0.25)
		"back": fx.puff(c.p + Vector3.UP * 0.3, 12, Color("bfeaff"), 0.3, 3.0, 0.5, 2.0, 1.0)
		"used":
			if more == "wash": for r: RefCounted in race.racers: if r.gone > c.gone: fx.puff(r.p + Vector3.UP, 14, Color("b45aff"), 0.4, 2.6, 0.9, 2.5, -1.0)
	heard.emit(c, what, more)
