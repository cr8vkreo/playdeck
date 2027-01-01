extends SceneTree
# Films what the player does, as one picture of many moments, to be judged by eye. Not part of the game.
#   godot --path . --fixed-fps 60 -s check_look.gd -- OUT.jpg ORDERS [from=0.0] [every=0.05] [count=24] [columns=8] [view=side|front|back|game] [near=1.0] [at=x,y,z] [straw=no]
# ORDERS: second:what, separated by commas. what: light heavy jump roll, hold / let (heavy), draw / loose (light held and let go), look/x/y (turn the camera, degrees), way/x/z (stick, in the world; 0/0 = let go), sprint, walk, guard, open, lock, axe, great,
#   foe/cut (a blow of the foe, by name), fall (he falls open), hit/small|large|down, die.
# foe=soldier|knight|ithrane: he stands before the player instead of the straw men and does nothing by himself (mind=yes: he fights); hud=yes: with the bars; call/endless: as at the stone; of=foe: the camera follows him; apart=1.9; with=axe or bow: the player's weapon.
#   check_look.gd -- C:/tmp/a.jpg 0.1:light,0.6:light,1.1:light
const Pain := preload("res://play/pain.gd")
const TILE := Vector2i(300, 300)
var ring: Node; var them: Node3D; var them_ground := 0.0; var opt := {from = "0.0", every = "0.05", count = "24", columns = "8", view = "side", near = "1.0", at = "", straw = "yes", size = "300", foe = "", mind = "", of = "", apart = "1.9", with = "", hud = ""}
func _initialize() -> void: run.call_deferred()
func run() -> void:
	var a := OS.get_cmdline_user_args(); var out := a[0]; var orders := []
	for o: String in a[1].split(","): orders.append([float(o.get_slice(":", 0)), o.get_slice(":", 1)])
	for o in a.slice(2): opt[o.get_slice("=", 0)] = o.get_slice("=", 1)
	var tile := Vector2i(int(opt.size), int(opt.size)); root.size = tile * 2; ring = load("res://Ring.tscn").instantiate(); ring.from = ring.YARD; ring.begin_with = "nobody"; root.add_child(ring); root.msaa_3d = Viewport.MSAA_4X
	ring.hands.orders = null; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; var p: Node3D = ring.player; var cam: Camera3D = ring.eye
	if opt.at != "": var v: PackedStringArray = opt.at.split("/"); p.position = Vector3(float(v[0]), float(v[1]), float(v[2])); p.apex = p.position.y
	else: p.position = Vector3(0, 0, 3.6) if opt.straw == "yes" else Vector3(4, 0, 6)
	if opt.foe != "":
		ring.stone.call_up(opt.foe); them = ring.foes.filter(func(x: Node) -> bool: return x.sort == opt.foe)[0]; them.fresh(p.position + Vector3(0, 0, -float(opt.apart)), 0.0); them.orders.foe = p; if opt.mind == "": them.mind.target = null
	if opt.with != "": p.orders.press(opt.with)
	var seen: Node3D = them if opt.of == "foe" else p
	if opt.hud == "": for l: Node in ring.find_children("*", "CanvasLayer", true, false) + ring.find_children("*", "Label3D", true, false): l.visible = false
	if opt.view != "game": cam = Camera3D.new(); cam.fov = 30; root.add_child(cam); cam.make_current()
	for i in 40: await physics_frame
	var t := 0.0; var shots: Array[Image] = []; var from := float(opt.from); var every := float(opt.every); var n := 0; var home := p.position
	while shots.size() < int(opt.count):
		for o: Array in orders:
			if o[0] >= t - 0.0001 and o[0] < t + 1.0 / 60 - 0.0001: give(p, o[1])
		await process_frame
		if opt.view != "game":
			var way: Vector3 = {side = Vector3(1, 0.12, -0.25), front = Vector3(0.3, 0.15, -1), back = Vector3(0.25, 0.3, 1)}[opt.view]; var big_: float = seen.tall / 1.8; var mid: Vector3 = seen.figure.position * Vector3(1, 0, 1) + Vector3.UP * (1.1 * big_ + them_ground); cam.position = mid + way.normalized() * 8.5 * big_ / float(opt.near); cam.look_at(mid)
		if t >= from - 0.0001 + n * every:
			n += 1; await RenderingServer.frame_post_draw; var i := root.get_texture().get_image(); i.resize(tile.x, tile.y, Image.INTERPOLATE_BILINEAR); i.convert(Image.FORMAT_RGB8); shots.append(i)
		t += 1.0 / 60
	var c := int(opt.columns); var big := Image.create(tile.x * c, tile.y * ceili(shots.size() / float(c)), false, Image.FORMAT_RGB8)
	for i in shots.size(): big.blit_rect(shots[i], Rect2i(Vector2i.ZERO, tile - Vector2i(2, 2)), Vector2i(i % c, i / c) * tile)
	big.save_jpg(out, 0.88); print(out, "  ", shots.size(), " pictures, went ", (p.position - home).snappedf(0.01)); quit()
func give(p: Node3D, what: String) -> void:
	match what.get_slice("/", 0):
		"way": p.orders.way = Vector3(float(what.get_slice("/", 1)), 0, float(what.get_slice("/", 2)))
		"hold": p.orders.press("heavy"); p.orders.heavy = true
		"let": p.orders.heavy = false
		"draw": p.orders.press("light"); p.orders.light = true
		"loose": p.orders.light = false
		"look": ring.eye.look_by(Vector2(float(what.get_slice("/", 1)), float(what.get_slice("/", 2))))
		"sprint": p.orders.sprint = true
		"walk": p.orders.sprint = false
		"guard": p.orders.guard = true
		"open": p.orders.guard = false
		"lock": p.orders.foe = them if them else ring.foes[0]; if opt.view == "game": ring.eye.take(p.orders.foe)
		"foe": them.orders.press(what.get_slice("/", 1))
		"fall": Pain.give_way(them, {by = p, direction = p.forward()}, "open")
		"hit": Pain.receive(p, {by = them if them else ring.foes[0], damage = 5.0, stance = 5.0, strength = what.get_slice("/", 1), place = p.position + Vector3.UP, direction = Vector3(-1, 0, 0.3), seconds = 0.06})
		"die": p.health = 1.0; give(p, "hit/large")
		"stop": p.stop = 6
		"call": ring.stone.call_up(what.get_slice("/", 1))
		"weak": them.health = 1.0          # the next blow or arrow is his last
		_: p.orders.press(what)
