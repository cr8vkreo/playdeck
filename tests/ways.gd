extends SceneTree
# Does the choice go the way the stick goes? Every page of a game's menu, every thing on it, all four ways, with a
# controller's cross: what lies to the right is reached with right, what lies below with down. And every page that
# has a way to tell us something does so. GAME=name, PAGES="main pause ..." (a * in front: with a game running)
const WAYS := {JOY_BUTTON_DPAD_LEFT: Vector2.LEFT, JOY_BUTTON_DPAD_RIGHT: Vector2.RIGHT, JOY_BUTTON_DPAD_UP: Vector2.UP, JOY_BUTTON_DPAD_DOWN: Vector2.DOWN}
var g: Node
var bad := 0
var seen := 0
var told := 0
func wait(n: int) -> void: for i in n: await process_frame
func button(b: int) -> void:
	for down: bool in [true, false]:
		var e := InputEventJoypadButton.new(); e.device = 0; e.button_index = b as JoyButton; e.pressed = down; Input.parse_input_event(e); await wait(2)
# Where each row lies: as drawn, or as the menu says.
func lie() -> Array:
	var all: Array = []; all.resize(g.menu.rows.size())
	var w: float = 1728.0
	if "w" in g.hud: w = g.hud.w
	elif "W" in g.hud: w = g.hud.W
	if g.menu.has_method("rects"): return g.menu.rects(w)
	if "hits" in g.hud:
		for h: Array in g.hud.hits:
			if h.size() < 2 or not h[1] is int or h[1] >= all.size() or h[1] < 0 or all[h[1]] != null: continue
			var r: Variant = h[0]
			if r is PackedVector2Array:
				var box := Rect2(r[0], Vector2.ZERO); for p: Vector2 in r: box = box.expand(p)
				r = box
			all[h[1]] = r
	if not all.any(func (r: Variant) -> bool: return r != null) and g.menu.has_method("places"): return g.menu.places(w)
	return all
func shared(a0: float, a1: float, b0: float, b1: float) -> float: return (minf(a1, b1) - maxf(a0, b0)) / maxf(1.0, minf(a1 - a0, b1 - b0))
# A controller nobody plays with may go; when the one in hand goes, the game waits.
func unplug() -> void:
	var was: String = g.mode; Input.joy_connection_changed.emit(7, false); await wait(2)
	if g.mode != was: print("WRONG  paused for a controller nobody held"); bad += 1
	var e := InputEventJoypadMotion.new(); e.device = 3; e.axis = JOY_AXIS_RIGHT_Y; e.axis_value = 0.7; Input.parse_input_event(e); await wait(1); e = e.duplicate(); e.axis_value = 0.0; Input.parse_input_event(e); await wait(2)
	Input.joy_connection_changed.emit(3, false); await wait(2)
	if g.mode != "pause": print("WRONG  no pause without the controller, mode ", g.mode); bad += 1; g.pause()
func _initialize() -> void: go.call_deferred()
func go() -> void:
	Engine.max_fps = 0
	g = load("res://Ring.tscn").instantiate(); g.launcher = {home = func () -> void: pass, feedback = func () -> void: told += 1}; root.add_child(g); await wait(12)
	if g.mode == "title": g.to_menu("main"); await wait(30)
	for p: String in OS.get_environment("PAGES").split(" ", false):
		var live := p.begins_with("*"); p = p.trim_prefix("*")
		if live and g.mode != "pause":
			var x := Expression.new(); x.parse(OS.get_environment("SETUP"), ["g"]); x.execute([g]); await wait(40); await unplug()
		g.menu.open(p); g.menu.at = 0; await wait(20)
		var l := lie(); seen += 1
		if l.size() == 0 or l[0] == null: print("WRONG  ", p, ": nothing lies anywhere"); bad += 1; continue
		var n := 0
		for i in l.size():
			if l[i] == null or i >= g.menu.rows.size(): continue
			for b: int in WAYS:
				var v: Vector2 = WAYS[b]; if v.x != 0 and g.menu.rows[i].get("turns", false): continue
				var a: Rect2 = l[i]; var next := -1; var low := 1e9
				for j in l.size():
					if j == i or l[j] == null or j >= g.menu.rows.size() or g.menu.rows[j].get("head", false): continue
					var q: Rect2 = l[j]; var far := (q.get_center() - a.get_center()).dot(v)
					var with := shared(a.position.y, a.end.y, q.position.y, q.end.y) if v.x != 0 else shared(a.position.x, a.end.x, q.position.x, q.end.x)
					var past := (q.position.x - a.get_center().x) * v.x if v.x > 0 else (a.get_center().x - q.end.x) if v.x < 0 else (q.position.y - a.get_center().y) if v.y > 0 else a.get_center().y - q.end.y
					if far > 5.0 and past > 0.0 and with > 0.5 and far < low: low = far; next = j
				if next < 0: continue
				g.menu.at = i; if "side" in g.menu and i > 0: g.menu.side = i
				await wait(1); await button(b); n += 1
				var at: int = g.menu.at
				if at >= l.size() or l[at] == null or at == i or ((l[at] as Rect2).get_center() - a.get_center()).dot(v) <= 0.0:
					bad += 1; print("WRONG  %s: %s from %s goes to %s, not to %s" % [p, {Vector2.LEFT: "left", Vector2.RIGHT: "right", Vector2.UP: "up", Vector2.DOWN: "down"}[v], g.menu.rows[i].get("name", i), g.menu.rows[at].get("name", at), g.menu.rows[next].get("name", next)])
				if g.menu.name() != p: g.menu.open(p); await wait(2)
		print("       %s: %d things, %d ways tried" % [p, l.size(), n])
		if live and g.menu.rows.any(func (r: Dictionary) -> bool: return r.key == "resume"):
			var k := -1; for i in g.menu.rows.size(): if g.menu.rows[i].key == "feedback": k = i
			if k < 0: bad += 1; print("WRONG  ", p, ": no feedback button"); continue
			told = 0; g.menu.at = k; await wait(1); await button(JOY_BUTTON_A)
			if told != 1 or g.mode != "pause": bad += 1; print("WRONG  ", p, ": the feedback button did not do it (%d, %s)" % [told, g.mode])
	print("WAYS ", OS.get_environment("GAME"), " ", "ALL GOOD" if bad == 0 else "%d WRONG" % bad, ", %d pages" % seen); quit(1 if bad else 0)
