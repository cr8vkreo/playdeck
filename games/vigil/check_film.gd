extends SceneTree
# A movement of the game as one sheet of pictures, seen from the side. Needs a real picture, so not --headless.
#   MOVE = sword_l1, bell_two ...; or roll, step, chain (three quick cuts), run, stop, turn, left, right, back (locked on),
#          back_left ..., guard, heal, idle, foe_walk, foe_idle
#   BOSS = bellward maren king    PHASE = 1 2    ARM = sword great spear    N = 15 pictures    EVERY = seconds between them (0: fits)
#   SIDE = 1 -1 (from the other side), 0 (from ahead)    NEAR = 1.0 (smaller: closer)    LAMP = 0 (only the light of the game)    OUT = sheet.png
const Hands := preload("check_human.gd")
const W := 420
const H := 420
var view := SubViewport.new()
var eye := Camera3D.new()
var words := Label.new()
func _initialize() -> void:
	root.set_flag(Window.FLAG_NO_FOCUS, true)
	go.call_deferred()
func go() -> void:
	seed(3)
	var ring: Node = load("res://Ring.tscn").instantiate()
	ring.launcher = {}
	root.add_child(ring)
	ring.set_process(false)                                # the hours pass only when this says so; no menu, no mouse caught
	ring.set_process_input(false)
	for c: Node in root.find_children("*", "CanvasLayer", true, false): c.visible = false
	root.disable_3d = true
	ring.sounds.volume(0.0, 0.0)
	AudioServer.set_bus_mute(0, true)
	var play: Node = ring.play
	var y: Node3D = play.you
	var name := Hands.env("MOVE", "sword_l1")
	var id := Hands.env("BOSS", "bellward")
	var many := int(Hands.env("N", "15"))
	view.size = Vector2i(W, H)
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.world_3d = root.world_3d
	root.add_child(view)
	view.add_child(eye)
	eye.fov = 34.0
	eye.current = true
	words.position = Vector2(8, 4)
	words.add_theme_font_size_override("font_size", 18)
	words.add_theme_constant_override("outline_size", 6)
	words.add_theme_color_override("font_outline_color", Color.BLACK)
	view.add_child(words)
	ring.set_.shake = false
	play.fight(id)
	play.luck.seed = 4
	play.hush = 0.0
	var foe: Node3D = play.boss
	foe.awake = true
	var m: Vector3 = play.v(play.arena.mid)
	y.equip(Hands.env("ARM", "sword"))
	var his: bool = foe.Moves.FOE.has(name) or name.begins_with("foe")
	var hero: Node3D = foe if his else y
	var other: Node3D = y if his else foe
	var ahead := Vector3(0, 0, -1)
	hero.position = m - ahead * (2.0 if his else 0.0)
	other.position = m + ahead * (4.5 if his else 12.0)
	if his and foe.Moves.FOE.has(name): other.position = hero.position + ahead * clampf((float(foe.Moves.FOE[name].near) + float(foe.Moves.FOE[name].far)) * 0.5, 3.0, 8.0)
	hero.yaw = hero.turned(ahead)
	other.yaw = hero.turned(-ahead)
	foe.phase = int(Hands.env("PHASE", "1"))
	play.cam.snap()
	var size: float = hero.size
	if Hands.env("LAMP", "1") != "0":
		for q: Array in [[Vector3(5, 4, 1), 2.4], [Vector3(-5, 5, -3), 1.4]]:
			var l := OmniLight3D.new()
			l.omni_range = 16.0
			l.light_energy = q[1]
			l.position = hero.position + q[0]
			play.add_child(l)
			lamps.append([l, q[0]])
	var o := Hands.none()
	var rest: Vector3 = other.position
	var calm := func() -> void:
		foe.wait = 99.0
		if not name.begins_with("foe"):
			if hero == y: foe.position = rest; foe.vel = Vector3.ZERO
		if his: y.state = "kneel"
		y.hp = y.hp_max
	for i in 30:
		calm.call()
		y.wish = o.duplicate()
		play.tick(1.0 / 60.0, Vector2.ZERO)
	# begin
	var long := 1.2
	var w := name.split("_")
	var way := Vector2.ZERO
	var dirs := {ahead = Vector2(0, 1), back = Vector2(0, -1), left = Vector2(-1, 0), right = Vector2(1, 0)}
	if dirs.has(w[0]):
		for q: String in w: way += dirs.get(q, Vector2.ZERO)
		y.lock = foe
		o.move = way.normalized()
	var before: Callable = func(_i: int) -> void: pass
	if foe.Moves.FOE.has(name): foe.attack(name); long = foe.Moves.length(foe.move)
	elif y.Moves.YOU.has(name):
		y.begin(name)
		long = y.Moves.length(y.move)
	else:
		match w[0]:
			"roll": o.move = Vector2(0, 1); before = func(i: int) -> void: o.roll = i == 0; o.move = Vector2(0, 1) if i < 5 else Vector2.ZERO
			"step": before = func(i: int) -> void: o.roll = i == 0
			"chain": long = 2.3; before = func(i: int) -> void: o.light = i % 20 == 0 and i < 62
			"run": o.move = Vector2(0, 1); long = 1.0
			"stop": long = 1.1; before = func(i: int) -> void: o.move = Vector2(0, 1) if i < 25 else Vector2.ZERO
			"turn": long = 1.2; before = func(i: int) -> void: o.move = Vector2(0, 1) if i < 25 else Vector2(0, -1)
			"guard": o.guard = true; o.move = Vector2(0, 1)
			"heal": y.hp = 10.0; long = 1.3; before = func(i: int) -> void: o.heal = i == 0; y.hp = minf(y.hp, 20.0) if i < 2 else y.hp
	var every := float(Hands.env("EVERY", "0"))
	if every <= 0.0: every = maxf(1.0 / 60.0, snappedf(long / (many - 1), 1.0 / 60.0))
	var gap := maxi(1, roundi(every * 60.0))
	var sheet := Image.create_empty(W * mini(5, many), H * ceili(many / 5.0), false, Image.FORMAT_RGB8)
	var from: Vector3 = hero.position
	var side := float(Hands.env("SIDE", "1"))
	var n := 0
	var t0: float = play.time
	for i in many * gap:
		if i % gap == 0:
			var c: Vector3 = hero.position + Vector3(0, 1.1 * size, 0) + ahead * 0.35 * size
			for l: Array in lamps: l[0].position = hero.position + l[1]
			var away := 6.6 * size * float(Hands.env("NEAR", "1.0"))
			eye.look_at_from_position(c + (Vector3(side, 0.10, 0) if side != 0.0 else Vector3(0.15, 0.10, -1)).normalized() * away, c)
			play.world.clear(0.0)
			var on: bool = Hands.cutting(hero) if hero.state == "act" else false
			words.text = "%.2f s  %s\nspeed x%.2f   %.2f m%s" % [play.time - t0, hero.fig.clip, hero.fig.rate, from.distance_to(hero.position), "   CUTS" if on else "   cannot be hit" if hero == y and y.safe and not his else ""]
			words.modulate = Color(1.0, 0.45, 0.35) if on else Color(0.6, 1.0, 0.7) if hero == y and y.safe and not his else Color.WHITE
			await process_frame
			await RenderingServer.frame_post_draw
			var im := view.get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(im, Rect2i(0, 0, W, H), Vector2i((n % 5) * W, (n / 5) * H))
			n += 1
		calm.call()
		before.call(i)
		y.wish = o.duplicate()
		play.tick(1.0 / 60.0, Vector2.ZERO)
	var out := Hands.env("OUT", "sheet.png")
	sheet.save_png(out)
	print("FILM ", name, " ", n, " pictures, one every ", snappedf(gap / 60.0, 0.001), " s: ", out)
	quit()
var lamps: Array = []
