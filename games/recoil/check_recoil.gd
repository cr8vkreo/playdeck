extends SceneTree
# Does every weapon load and fire as written, does the body move as fast and climb as high as it should, can the
# course be finished, do the menus lead where they say. PART=hands|body|course|menus|keys|knife
const Pads := preload("pads.gd")
const Arsenal := preload("arsenal.gd")
const Yard := preload("yard.gd")
var bad := 0
var g: Node3D
var man: Node3D
const DT := 1.0 / 60.0
func ok(b: bool, what: String) -> void: if not b: bad += 1; print("WRONG  ", what)
func _initialize() -> void: go()
func go() -> void:
	g = load("res://Ring.tscn").instantiate(); root.add_child(g); await process_frame; g.set_process(false); man = g.man; g.sounds.loud = 0.0; var part := OS.get_environment("PART")
	if part in ["", "hands"]: await hands()
	if part in ["", "body"]: await body()
	if part in ["", "course"]: await course()
	if part in ["", "menus"]: await menus()
	if part in ["", "keys"]: await keys()
	if part in ["", "knife"]: await knife()
	print("RECOIL ", part, " ", "ALL GOOD" if bad == 0 else "%d WRONG" % bad); quit(1 if bad else 0)
func wish(d := {}) -> Dictionary: var o := Pads.blank(); o.merge(d, true); return o
func one(d := {}) -> void: g.sounds.later.clear(); g.play(DT, wish(d)); await process_frame
func run(t: float, d := {}, first := {}) -> void:
	for i in int(round(t / DT)):
		var q := d.duplicate()
		if i == 0: q.merge(first, true)
		await one(q)
func hands() -> void:
	man.role = "own"
	for id: String in Arsenal.ORDER:
		var it: Dictionary = Arsenal.ALL[id]; man.slots = [id, "pistol" if id != "pistol" else "smg"]; g.to_line(); man.yaw = 0.0; man.pitch = 0.9
		for c: String in Arsenal.CLIPS[id]: var last := -1.0; for key: Array in Arsenal.CLIPS[id][c].gun: ok(key[0] > last, "%s %s has moments out of order" % [id, c]); last = key[0]
		await run(0.7 + it.draw); ok(man.view.clip == "", id + " is still being drawn after a second"); var n := 0; var t := 0.0
		while man.ammo[id] > 0 and t < 20.0: await one({fire = true, fired = n % 2 == 0}); n += 1; t += DT
		ok(man.ammo[id] == 0, id + " never ran dry"); ok(man.shots == int(it.mag), "%s fired %d of %d" % [id, man.shots, it.mag]); var want: float = 60.0 / it.rate * (it.mag - 1); if it.auto: ok(absf(t - want) < 0.12, "%s emptied in %.2f s, should be %.2f" % [id, t, want])
		else: ok(t < want * 1.6 + 0.4, "%s was slow to empty: %.2f s" % [id, t])
		t = 0.0; while (man.ammo[id] < int(it.mag) or man.view.clip != "") and t < 9.0: await one(); t += DT
		ok(man.ammo[id] == int(it.mag), id + " did not fill up by itself"); ok(not man.view.empty, id + " is still held open"); print("%-8s empty and ready again in %.2f s" % [id, t]); var from_dry := t
		for i in 3: await run(maxf(0.9, 60.0 / it.rate + 0.7) if id in ["shotgun", "sniper"] else 0.2, {}, {fire = true, fired = true})
		ok(man.ammo[id] == int(it.mag) - 3, "%s has %d after three" % [id, man.ammo[id]]); await run(0.5); await one({reloaded = true}); t = 0.0; while man.view.clip != "" and t < 9.0: await one(); t += DT
		ok(man.ammo[id] == int(it.mag), id + " did not fill up when asked"); ok(t < from_dry or id == "sniper", id + " is not quicker with rounds left"); await run(0.1, {}, {show = true}); ok(man.view.clip == "inspect", id + " cannot be looked over"); await run(0.1, {}, {fire = true, fired = true}); ok(man.shots == int(it.mag) + 4, id + " did not fire out of the inspection"); await run(1.3)
		await one({swapped = true}); await run(1.5); ok(man.hand == 1, id + " could not be put away"); await one({slot = 0}); await run(1.9); ok(man.hand == 0 and man.view.clip == "", id + " did not come back"); await run(0.3, {aim = true}); await run(it.ads, {aim = true}); ok(man.ads == 1.0, id + " does not come up to the eye")
	# aimed shots land where the dot is
	for q: Array in [["rifle", 0, 3], ["sniper", 5, 1], ["pistol", 0, 3], ["smg", 1, 5], ["shotgun", 0, 2]]:
		man.slots = [q[0], "pistol" if q[0] != "pistol" else "smg"]; g.to_line(); await run(1.8, {aim = true, run = true}); var t: Node3D = g.yard.range_[q[1]]; var n := 0
		while t.up and n < 200: point(t.middle()); await one({aim = true, run = true, fire = true, fired = n % 3 == 0}); n += 1
		ok(not t.up, q[0] + " could not bring a target down"); ok(man.shots <= q[2], "%s needed %d shots at %.0f m" % [q[0], man.shots, man.position.distance_to(t.position)]); await run(3.4); ok(t.up and t.live, "the target did not come back up")
	g.to_line(); await run(1.0); var pap: Node3D = null
	for t: Node3D in g.yard.range_: if t.kind == "paper": pap = t; break
	man.give("rifle"); await run(1.0, {aim = true}); for i in 4: point(pap.middle()); await run(0.5, {aim = true}, {fire = true, fired = true})
	ok(pap.score.size() == 4 and pap.score[0] == 10, "paper scored " + str(pap.score))
	for i in 6:
		var pl: Node3D = g.yard.range_.filter(func (t: Node3D) -> bool: return t.kind == "plate")[i]; point(pl.middle()); await run(0.35, {aim = true}, {fire = true, fired = true}); ok(not pl.up, "plate %d stands" % i)
	ok(g.set_.plates > 1.0 and g.set_.plates < 3.0, "the plates were timed as %.2f" % g.set_.plates); await run(3.6); ok(g.yard.range_.all(func (t: Node3D) -> bool: return t.kind != "plate" or t.up), "the plates did not come back")
	# off the wall
	man.slots = ["rifle", "pistol"]; g.to_line(); await run(0.8); man.position = Vector3(1.7, 0, 5.4); point(g.yard.shelf.sniper); await run(0.1); ok(g.near == "sniper" or g.near == "", "near is " + g.near); man.position = Vector3(2.75, 0, 5.4); await run(0.05); point(g.yard.shelf.sniper); await one(); await one({reloaded = true}); ok(man.id() == "sniper", "the wall did not hand over the sniper, near " + g.near)
func point(at: Vector3) -> void: var d: Vector3 = at - man.cam.global_position; man.yaw = atan2(-d.x, -d.z); man.pitch = asin(clampf(d.normalized().y, -1, 1)); man.punch = Vector2.ZERO; man.bank = Vector2.ZERO
func body() -> void:
	man.role = "own"
	man.slots = ["rifle", "pistol"]; g.to_line(); man.position = Vector3(-1.9, 0, -3); await run(0.6); var f := Vector2(0, 1)
	await run(0.8, {move = f}); ok(absf(man.flat().length() - 4.37) < 0.1, "walks at %.2f" % man.flat().length()); await run(0.8, {move = f, run = true}); ok(absf(man.flat().length() - 6.37) < 0.1, "runs at %.2f" % man.flat().length()); ok(man.view.run > 0.95, "the weapon stays up on the run")
	await run(0.8, {move = f, run = true}, {dashed = true}); ok(man.flat().length() > 7.3, "goes flat out at %.2f" % man.flat().length()); await run(2.4, {move = f, run = true}); ok(man.flat().length() < 6.6, "never tires"); var z: float = man.position.z
	man.position = Vector3(-1.9, 0, -4); await run(0.6, {move = f, run = true}); z = man.position.z; await one({move = f, run = true, crouched = true, crouch = true}); ok(man.slide > 0.0, "does not slide"); await run(0.9, {move = f}); var long: float = z - man.position.z; ok(long > 4.2 and long < 7.5, "slid %.1f m" % long); ok(not man.low, "stays down after a slide"); man.position = Vector3(-1.9, 0, -4); man.set_.stand_up = false; await run(0.6, {move = f, run = true}); await one({move = f, run = true, crouched = true, crouch = true}); await run(1.2, {move = f}); ok(man.low, "stands up though told to stay low"); man.set_.stand_up = true; await one({move = f, crouched = true}); await run(0.3, {})
	await run(0.8); var top := 0.0; await one({jumped = true, jump = true}); for i in 60: top = maxf(top, man.position.y); await one()
	ok(top > 0.92 and top < 1.1, "jumped %.2f m" % top); ok(man.is_on_floor(), "did not come down"); await one({crouched = true}); await run(0.6); ok(man.low and man.eye < 1.1, "does not crouch"); await run(0.7, {move = f}); ok(absf(man.flat().length() - 2.37) < 0.1, "creeps at %.2f" % man.flat().length()); await one({crouched = true}); await run(0.5); ok(not man.low, "stays down")
	# over the bags, over the low wall of the course, under its bar
	man.put(Vector3(-4.2, 0, -0.4), 0.0); await run(0.2); await run(0.9, {move = f}, {jumped = true, jump = true}); ok(man.position.z < -1.6 and man.position.y < 0.1, "did not get over the bags: %s" % man.position)
	man.put(g.yard.at_(8.4, 31.0), -PI / 2); await run(0.3); await run(1.1, {move = f}, {jumped = true, jump = true}); ok(man.position.x > g.yard.at_(9.8, 0).x, "did not get over the wall: %s" % (man.position - Yard.GATE))
	man.put(g.yard.at_(13.4, 30.0), -PI / 2); await run(0.8, {move = f}); ok(man.position.x < g.yard.at_(14.6, 0).x, "walked through the bar upright"); await run(0.2, {}, {crouched = true}); await run(0.9, {move = f}); ok(man.position.x > g.yard.at_(14.7, 0).x, "could not get under the bar: %s" % (man.position - Yard.GATE)); await one({crouched = true}); await run(0.4); ok(not man.low, "cannot stand up on the other side")
	man.put(Vector3(-4.2, 0, -0.4), 0.0); man.set_.assist = true; await run(0.1); ok(man.assist(DT, Vector2.ZERO) == Vector2.ZERO, "the aim moves by itself")
	# the stick turns at the speed it says
	var y0: float = man.yaw; man.set_.assist = false; await run(0.5, {look = Vector2(0.5, 0), pad = true}); ok(man.yaw != y0, "the stick does not turn"); man.pitch = 0.0; await run(3.0, {look = Vector2(0, 1), pad = true}); ok(man.pitch < 1.5 and man.pitch > 1.3, "looks up to %.2f" % man.pitch)
	man.pitch = 0.3; for i in 14: await one({fire = true, fired = i == 0})
	var high: float = man.pitch; await run(1.2); ok(high > 0.32, "no recoil"); ok(man.pitch < high - 0.01, "recoil never settles")
# The knife: from behind it ends it without a sound, from the front it needs to reach, and a press a little early still counts.
func knife() -> void:
	man.role = "own"; man.slots = ["rifle", "pistol"]; g.set_.many = 2; g.to_fight(); g.war.count_in = 0.0; var b: Node3D = null
	for x: Node3D in g.war.bots: if b == null and x.team == 1: b = x
	for x: Node3D in g.war.bots: if x != b: x.gone(); x.back_in = 999.0
	for how: Array in [["behind", PI, 1.4, true], ["in front", 0.0, 2.0, true], ["far away", 0.0, 6.0, false]]:
		b.put(Vector3(0, 0.0, 2.0), how[1]); b.safe = 0.0; b.path.clear(); b.wait = 9.0; b.stay = 9.0; man.put(Vector3(0, 0.02, 2.0 - float(how[2])), PI); g.war.me.live = true; g.war.me.safe = 99.0; b.yaw = 0.0 if how[0] != "behind" else PI; b.rotation.y = b.yaw; var kills: int = g.war.me.kills; var t := 0.0; var clip := ""
		for k in 4: man.step(DT, wish()); await process_frame
		var first := true
		while t < 1.4:
			b.wait = 9.0; b.stay = 9.0; b.foe = null; man.step(DT, wish({hit = first})); g.war.step(DT); g.fx.step(DT); first = false; t += DT
			if man.view.clip in ["slash", "stab", "takedown"]: clip = man.view.clip
			if int(t * 60.0) % 6 == 0: await process_frame
			if OS.get_environment("TALK") != "" and int(t * 60.0) % 5 == 0: print("%s %.2f %s man %s b %s hp %.0f d %.2f" % [how[0], t, man.view.clip, man.position, b.position, b.hp, man.position.distance_to(b.position)])
		ok(clip == {"behind": "takedown", "in front": "stab", "far away": "slash"}[how[0]], "the knife %s became %s" % [how[0], clip]); ok((g.war.me.kills > kills) == how[3], "the knife %s: down %s" % [how[0], g.war.me.kills > kills]); if how[3]: ok(not b.live, "still stands after the knife " + how[0])
		await run(1.6)
	man.view.stop(); man.view.play("draw", 1.0); await run(0.1, {}, {hit = true}); await run(0.25); ok(man.view.clip == "slash" or man.view.clip == "stab", "a knife press while drawing was lost: " + man.view.clip); g.to_menu()
const WAY := [[3.0, -2.4], [3.0, 5.0], [4.0, 7.6], [7.4, 7.7], [8.4, 9.2], [10.6, 13.4], [15.4, 13.2], [18.6, 13.6], [19.9, 15.0], [19.9, 18.2], [16.4, 19.2], [15.4, 21.4], [15.2, 24.5], [12.8, 24.6], [11.4, 22.8], [8.6, 22.6], [3.0, 23.0], [2.7, 25.4], [2.7, 29.4], [7.8, 31.0], [11.4, 31.0], [13.4, 30.0], [16.2, 30.0], [18.4, 30.2], [22.8, 32.0]]
func course() -> void:
	man.slots = ["rifle", "pistol"]; g.set_.best = 0.0; g.to_gate(); await run(0.7); var i := 1; var t := 0.0; var stuck := 0.0; var was: Vector3 = man.position; var calm := 0
	while g.run.state in ["off", "on"] and t < 110.0:
		var u: float = man.position.x - Yard.GATE.x; var v: float = Yard.GATE.z - man.position.z; var to := Vector2(WAY[i][0] - u, WAY[i][1] - v); if to.length() < 0.55 and i < WAY.size() - 1: i += 1
		var foe: Node3D = null; var far := 40.0
		for q: Node3D in g.yard.cast:
			if q.kind != "foe" or not q.live or q.a < -0.4: continue
			var d: Vector3 = q.middle() - man.cam.global_position; if d.length() < far and g.yard.trace(man.cam.global_position, d.normalized(), d.length() - 0.2, true).kind == "": foe = q; far = d.length()
		var o := {}; if foe: point(foe.middle()); calm += 1; o = {aim = true, fire = calm > 12, fired = calm % 8 == 0}
		else:
			calm = 0; man.yaw = lerp_angle(man.yaw, atan2(-to.x, to.y), 0.3); man.pitch = lerpf(man.pitch, 0.0, 0.2); o = {move = Vector2(0, 1), run = true}; if i in [20, 21] and stuck > 0.15: o.jumped = true; o.jump = true
			if i == 22 and not man.low: o.crouched = true
			if i in [22, 23]: o.run = false; o.crouch = true
		await one(o); t += DT; stuck = stuck + DT if man.position.distance_to(was) < 0.01 and foe == null else 0.0; was = man.position
		if stuck > 3.0: ok(false, "stuck at u %.1f v %.1f on the way to %d" % [u, v, i]); break
	ok(g.run.state in ["done", "shown"], "the course was not finished, last point %d" % i); ok(g.run.down == g.foes, "%d of %d went down" % [g.run.down, g.foes]); ok(g.run.wrong == 0, "hit %d wrong ones" % g.run.wrong)
	if g.run.has("total"): print("course in %.2f s, %s, %d of %d shots" % [g.run.total, g.run.rank, g.run.hits, g.run.shots])
	for q: Node3D in g.yard.cast: if q.kind == "foe" and not q.get_meta("done", false): ok(false, "group %d never came up" % q.group)
	await run(1.4); ok(g.mode == "over" and g.menu.name() == "over", "no result page"); ok(g.set_.best > 0.0, "no best time"); g.to_gate(); await run(0.4); ok(g.run.state == "off" and g.yard.cast.all(func (q: Node3D) -> bool: return not q.up), "the course did not set itself up again")
	# a wrong one, and leaving through the gate
	await run(1.0, {move = Vector2(0, 1), run = true}); ok(g.run.state == "on", "the gate did not start the clock"); g.raise_group(1); await run(0.4); var c: Node3D = g.yard.cast.filter(func (q: Node3D) -> bool: return q.kind == "friend")[0]; g.man.land({target = c, d = 5.0, head = false, kind = "wood", spot = Vector2(0, 1.2), front = true, at = c.position, normal = Vector3.BACK}, Vector3.FORWARD, man.gun()); ok(g.run.wrong == 1 and not c.live, "hitting the wrong one does not count"); man.yaw = PI; await run(1.6, {move = Vector2(0, 1), run = true}); ok(g.run.state == "off", "walking out does not stop the clock")
func menus() -> void:
	g.to_menu(); var seen := {}; var todo := [["main"]]
	while not todo.is_empty():
		var path: Array = todo.pop_back(); if seen.has(path[-1]): continue
		seen[path[-1]] = true; g.menu.open("main"); for p: String in path.slice(1): g.menu.go(p)
		ok(not g.menu.rows.is_empty(), "page %s is empty" % path[-1]); ok(g.menu.title().size() == 2, "page %s has no title" % path[-1])
		for i in g.menu.rows.size(): var q: Dictionary = g.menu.rows[i]; if q.get("turns", false): g.menu.at = i; var before: String = str(g.menu.rows[i].value); g.menu.turn(1); ok(str(g.menu.rows[i].value) != before or q.key in ["bob"], "%s does not change" % q.key); g.menu.turn(-1)
		for q: Dictionary in g.menu.rows: if q.key in ["role", "guide", "settings", "leave", "set", "training"]: todo.append(path + [q.key])
	ok(seen.size() == 7, "saw %d pages" % seen.size()); g.menu.open("main"); g.menu.go("role"); var been := {}
	for d: Vector2i in [Vector2i(1, 0), Vector2i(1, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(-1, 0)]: been[g.menu.at] = true; g.menu.move(d); ok(g.menu.at >= 0 and g.menu.at < 5, "off the classes")
	ok(been.size() == 5, "the classes cannot all be reached: %s" % [been.keys()])
	for q: Array in [["assault", "rifle", "pistol"], ["runner", "smg", "pistol"], ["breacher", "shotgun", "pistol"], ["marksman", "sniper", "smg"]]:
		g.menu.open("main"); g.menu.go("role"); g.menu.at = g.Roles.ORDER.find(q[0]); g.menu.press(); ok(man.role == q[0] and man.slots == [q[1], q[2]], "%s carries %s" % [q[0], man.slots]); g.to_fight(); ok(man.slots == [q[1], q[2]] and g.war.me.hp == (125.0 if q[0] == "breacher" else 100.0), "%s goes in with %s and %d" % [q[0], man.slots, g.war.me.hp]); g.to_menu()
	g.menu.open("main"); g.menu.go("role"); g.menu.at = 4; g.menu.press(); ok(g.menu.name() == "guns" and man.role == "own", "your own does not lead to the weapons"); var got := {}
	for d: Vector2i in [Vector2i(1, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, 1)]: got[g.menu.at] = true; g.menu.move(d); ok(g.menu.at >= 0 and g.menu.at < 5, "off the grid")
	ok(got.size() >= 4, "the grid does not reach everything"); g.menu.at = 3; g.menu.press(); ok(man.id() == "sniper", "choosing the sniper gave " + man.id()); g.to_line(); ok(man.id() == "sniper", "the choice was lost"); await run(0.3); g.pause(); ok(g.mode == "pause", "does not pause"); g.menu.back(); ok(g.mode == "game", "does not go on"); g.pause(); g.menu.go("guns"); g.menu.at = 0; g.menu.press(); ok(g.mode == "game" and man.id() == "rifle", "no weapon change in the pause")
	# through the scope the stick turns as fast as the scope's own setting says, and that setting leaves the other sights alone
	var turned := {}; for id: String in ["sniper", "rifle"]:
		for v: int in [50, 100, 200]:
			man.slots = [id, "pistol"]; man.hand = 0; g.to_line(); g.set_.assist = false; g.set_.scope = v; g.apply(); await run(1.8, {aim = true, aimed = true}); var y: float = man.yaw; await run(0.2, {aim = true, look = Vector2(0.9, 0), pad = true}); turned[id + str(v)] = absf(wrapf(man.yaw - y, -PI, PI))
	ok(absf(turned.sniper200 / turned.sniper100 - 2.0) < 0.15 and absf(turned.sniper50 / turned.sniper100 - 0.5) < 0.08, "the scope speed does nothing: %s" % turned); ok(absf(turned.rifle200 / turned.rifle50 - 1.0) < 0.05, "the scope speed changes the rifle: %s" % turned); g.set_.assist = true; g.set_.scope = 85; g.apply()
	g.set_.stick = 9; g.keep_save(); g.set_.stick = 3; g.keep_load(); ok(g.set_.stick == 9, "settings are not kept"); ok(not g.menu.KEYS.any(func (k: Array) -> bool: return k[0].contains("3")), "something sits on a stick click"); g.to_menu(); g.leave()

func press(k: Key, down: bool) -> void: var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = down; Input.parse_input_event(e); Input.flush_buffered_events()
func keys() -> void:                       # the real keyboard and mouse, not wishes
	g.to_line(); await process_frame; Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	for q: Array in [[KEY_SPACE, "jumped"], [KEY_C, "crouched"], [KEY_R, "reloaded"], [KEY_E, "reloaded"], [KEY_Q, "swapped"], [KEY_V, "hit"], [KEY_T, "show"]]:
		g.pads.read(DT); press(q[0], true); var o: Dictionary = g.pads.read(DT); ok(o[q[1]] == true, "key %s does not do %s" % [OS.get_keycode_string(q[0]), q[1]]); ok(g.pads.read(DT)[q[1]] == false, "%s goes off twice" % q[1]); press(q[0], false)
	press(KEY_W, true); press(KEY_SHIFT, true); var o2: Dictionary = g.pads.read(DT); ok(o2.move == Vector2(0, 1) and o2.run and not o2.dashed, "W and Shift do not run"); press(KEY_SHIFT, false); g.pads.read(DT); press(KEY_SHIFT, true); ok(g.pads.read(DT).dashed, "Shift twice does not go flat out"); press(KEY_SHIFT, false); press(KEY_W, false); press(KEY_2, true); ok(g.pads.read(DT).slot == 1, "2 does not pick the second weapon"); press(KEY_2, false)
	var m := InputEventMouseMotion.new(); m.relative = Vector2(40, -10); g.pads.mouse = m.relative; var y: float = man.yaw; await one({mouse = Vector2(40, -10)}); ok(man.yaw < y and man.pitch > 0.0, "the mouse turns the wrong way")
	press(KEY_ESCAPE, true); await process_frame; press(KEY_ESCAPE, false); ok(g.mode == "pause", "Esc does not pause"); await process_frame; press(KEY_ESCAPE, true); await process_frame; press(KEY_ESCAPE, false); ok(g.mode == "game", "Esc does not go on")
	y = man.yaw; await one({look = Vector2(1, 0), pad = true}); ok(man.yaw < y, "the stick turns the wrong way")
