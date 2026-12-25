extends SceneTree
# What the checks share: the whole game without picture or sound, in steps of 1/60 s, and a robot at the controls.
var g: Node
var p: Node
var h: Node3D
var r: Node3D
var want := Vector3.ZERO            # which way he is to go, in the room
var look := Vector2.ZERO
var held := {}
var once := {}
var bad := 0
var news := {}
func _initialize() -> void: _go.call_deferred()
func hands(_dt: float) -> Dictionary:
	var l := Basis(Vector3.UP, -p.cam.yaw) * want
	var o := {move = Vector2(l.x, -l.z).limit_length(1.0), look = look, mouse = Vector2.ZERO, held = held.duplicate(), jump = false, roll = false, hand = false, back = false}
	o.merge(once, true)
	for k: String in once: o.held[k] = true
	once = {}
	return o
func yes(ok: bool, what: String) -> void:
	print("  ok    " if ok else "  WRONG ", what)
	if not ok: bad += 1
func off(x: float, z: float) -> Vector3: return Vector3(x - h.feet.x, 0, z - h.feet.z)
func _go() -> void:
	g = load("res://Ring.tscn").instantiate()
	root.add_child(g)
	p = g.play
	h = p.hero
	r = p.room
	seed(7)
	r.luck.seed = int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 7     # the same every time
	h.told.connect(func (w: String, m: Variant) -> void:
		news[w] = int(news.get(w, 0)) + 1
		heard(w, m))
	for i in 4: await process_frame
	await go()
	print("FAILURES ", bad)
	quit(1 if bad else 0)
func heard(_w: String, _m: Variant) -> void: pass
func go() -> void: pass
func begin() -> void:
	g.pads.hands = hands
	g.menu.press()
	for i in 40: await process_frame
	await skip()
func skip() -> void:
	p.show_t = minf(p.show_t, 0.01)
	for i in 3: await frame()
func frame() -> void:
	await process_frame
	watch()
func watch() -> void: pass
func frames(n: int) -> void: for i in n: await frame()
func at(x: float, y: float, z: float, yaw := 0.0) -> void:
	want = Vector3.ZERO
	held = {}
	once = {}
	p.show_t = minf(p.show_t, 0.01)
	h.put_(Vector3(x, y, z), yaw)
	h.hearts = 4
	await frames(4)
func jump(n: int) -> void:
	held.jump = true
	once = {jump = true}
	await frames(n)
	held.erase("jump")
# Goes there; what is in the way gets climbed.
func up(x: float, y: float, z: float, secs: float, tol := 0.42) -> bool:
	var stuck := 0
	var was: Vector3 = h.feet
	for i in int(secs * 60):
		var d := off(x, z)
		if h.state == "stand" and d.length() < tol and absf(h.feet.y - y) < 0.35:
			want = Vector3.ZERO
			return true
		want = d.normalized() * clampf(d.length() * 1.6, 0.35, 1.0)
		if h.state == "hang": want = h.ahead()
		if h.state == "stand":
			stuck = stuck + 1 if h.feet.distance_to(was) < 0.02 else 0
			if y > h.feet.y + 0.3 and (stuck > 6 or d.length() < 1.4) or stuck > 20:
				stuck = 0
				await jump(24)
		elif h.state in ["pole", "cloth"]: once = {jump = true}
		was = h.feet
		await frame()
	return false
func to(x: float, z: float) -> bool: return await up(x, h.feet.y, z, 9.0) or off(x, z).length() < 0.6
