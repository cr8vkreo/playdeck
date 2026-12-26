extends "hud.gd"
# Choosing fighters: a wall of portraits, a hand for everybody who plays and a
# coin for every seat. Put your coin on whoever you want to be. Then the stage.
# Drawn on a 1280 x 800 sheet that is fitted to the screen.
const Moves = preload("moves.gd")
const World = preload("world.gd")
const SHEET := Vector2(1280, 800)
const TYPES := ["PLAYER", "COMPUTER", "OFF"]
const BACK := {kite = "e8501f", brick = "4a5a86", sable = "5b3fd0", juno = "d8489a", pepper = "c8302a", mako = "2f6f8e", wren = "2f8f5e", pip = "d8a01e"}
const EYES := {kite = 150.0, brick = 166.0, sable = 150.0, juno = 150.0, pepper = 165.0, mako = 170.0, wren = 146.0, pip = 158.0}      # how far down their picture
const SPEED := 760.0
var training := false
var phase := "fighters"      # fighters, stage, rules
var hands: Array = []        # {seat, p, hold, was, grip}
var coins: Array = []        # {p, at, by}  by: the hand that holds it, or -1
var pops := [1.0, 1.0, 1.0, 1.0]
var spots: Array = []        # [Rect2, Callable, hint] under the hands
var ready_for := 0.0
var word := ""
var word_age := 0.0
var flash := 0.0
var chosen := ""

func seats() -> Array: return ring.set_.seats
func many() -> int: return 2 if training else 4
func kind(i: int) -> int: return [0, 1][i] if training else int(seats()[i].type)
func live(i: int) -> bool: return i < many() and kind(i) != 2

func open(train: bool, placed := false):
	training = train
	phase = "fighters"
	chosen = ""
	flash = 0.0
	word = ""
	coins = []
	for i in 4: coins.append({p = home(i), at = home(i), by = -1})
	hands = []
	sit()
	if not placed:
		for h in hands: take(h, h.seat)

# A hand for everybody who plays by hand.
func sit():
	var before := {}
	for h in hands: before[h.seat] = h
	hands = []
	var n := 0
	for i in many():
		if kind(i) == 0: n += 1
	ring.pads.people = maxi(1, n)
	for i in many():
		if kind(i) != 0: continue
		var h: Dictionary = before.get(i, {seat = i, p = Vector2(200 + i * 290, 452), hold = -1, was = -1, grip = 0.0})
		hands.append(h)
	for c in coins.size():
		if coins[c].by >= 0:
			coins[c].by = -1
			for k in hands.size():
				if hands[k].hold == c: coins[c].by = k

func works(h: int) -> bool: return h < hands.size() and (ring.pads.device(h) >= 0 or ring.pads.keys(h))

# Whose hand the keyboard and the mouse move.
func typist() -> int:
	for h in hands.size():
		if ring.pads.keys(h): return h
	return 0

# ---- Where things are --------------------------------------------------------
func per_row() -> int:
	var n := Moves.ORDER.size()
	return n if n <= 5 else ceili(n / 2.0) if n <= 14 else ceili(n / 3.0)

func tile(i: int) -> Rect2:
	var n := Moves.ORDER.size()
	var per := per_row()
	var lines := ceili(n / float(per))
	var gap := 10.0
	var w := minf(272.0, (1180.0 - gap * (per - 1)) / per)
	var h := (346.0 - gap * (lines - 1)) / lines
	var line_ := int(i / float(per))
	var here := mini(per, n - line_ * per)
	return Rect2(640.0 - (here * (w + gap) - gap) / 2.0 + (i % per) * (w + gap), 78.0 + line_ * (h + gap), w, h)

func home(i: int) -> Vector2:
	var r := tile(maxi(0, Moves.ORDER.find(seats()[i].who)))
	return Vector2(lerpf(r.position.x + 34, r.end.x - 34, i / 3.0), r.end.y - 62)

func card_of(i: int) -> Rect2:
	var n := many()
	return Rect2(640.0 - (n * 296.0 - 12.0) / 2.0 + i * 296.0, 492, 284, 292)

func stage_tile(i: int, n: int) -> Rect2:
	var per := mini(n, 3) if n <= 6 else 4
	var w := (1120.0 - 20.0 * (per - 1)) / per
	var h := minf(w * 0.58, 250.0)
	var lines := ceili(n / float(per))
	return Rect2(80.0 + (i % per) * (w + 20.0), 420.0 - lines * (h + 20.0) / 2.0 + int(i / float(per)) * (h + 20.0), w, h)

func stages() -> Array: return World.STAGES.keys() + ["random"]

func over(p: Vector2) -> int:
	for i in Moves.ORDER.size():
		if tile(i).grow(4).has_point(p): return i
	return -1

func paper(p: Vector2) -> Vector2:
	var k := fit()
	return (p - (size - SHEET * k) / 2.0) / k

func fit() -> float: return minf(size.x / SHEET.x, size.y / SHEET.y)

# ---- What a press does --------------------------------------------------------
func take(h: Dictionary, c: int):
	h.hold = c
	coins[c].by = hands.find(h)
	ready_for = 0.0

func put(h: Dictionary, who: int):
	var c: int = h.hold
	h.hold = -1
	coins[c].by = -1
	var r := tile(who).grow(-24)
	coins[c].at = h.p.clamp(r.position, r.end)
	coins[c].p = h.p
	give(c, who)
	# In training the same hand picks for the other one next.
	if training and c == 0 and hands.size() == 1 and not has_met:
		has_met = true
		take(h, 1)

var has_met := false

func give(c: int, who: int):
	var id: String = Moves.ORDER[who]
	seats()[c].who = id
	pops[c] = 0.0
	ring.sounds.play("tap", 0.0, 0.9)
	var v: Array = ring.sounds.VOICE[id]
	ring.sounds.play(v[0] + "_e" + str(ring.luck.randi_range(1, 3)), -5.0, v[1])
	ring.keep_save()

func press(n: int):
	if n >= hands.size() or chosen != "": return
	var h: Dictionary = hands[n]
	if phase == "fighters":
		var on := over(h.p)
		if h.hold >= 0:
			if on >= 0: return put(h, on)
		else:
			# The nearest coin that is ours to move.
			var best := -1
			for i in many():
				if not live(i) or coins[i].by >= 0 or coins[i].p.distance_to(h.p) > 32.0: continue
				if kind(i) == 0 and i != h.seat and works(hand_of(i)): continue
				if best < 0 or coins[i].p.distance_to(h.p) < coins[best].p.distance_to(h.p): best = i
			if best >= 0:
				take(h, best)
				return ring.sounds.pick()
			if on >= 0:
				# No need to go and fetch it.
				take(h, h.seat)
				return put(h, on)
	for s in spots:
		if s[0].has_point(h.p):
			s[1].call()
			return
	if phase == "rules": phase = "fighters"

func hand_of(seat: int) -> int:
	for k in hands.size():
		if hands[k].seat == seat: return k
	return -1

func undo(n: int):
	if chosen != "": return
	ring.sounds.pick()
	if phase != "fighters":
		phase = "fighters"
		return
	if n >= hands.size(): return leave()
	var h: Dictionary = hands[n]
	if h.hold >= 0 and h.hold != h.seat:
		coins[h.hold].by = -1
		h.hold = -1
	elif h.hold < 0: take(h, h.seat)
	else: leave()

func leave():
	ring.keep_save()
	ring.to_menu("main")

func dress_up(n: int):
	if n >= hands.size() or phase != "fighters": return
	recolour(hands[n].hold if hands[n].hold >= 0 else hands[n].seat)

func recolour(i: int, to := -1):
	seats()[i].coat = posmod(coat(i) + 1 if to < 0 else to, 4)
	# Not the same as somebody else.
	for k in 4:
		if ring.coats_of(seats().slice(0, many()), kind)[i] == seats()[i].coat: break
		seats()[i].coat = posmod(seats()[i].coat + 1, 4)
	pops[i] = 0.4
	ring.sounds.play("swish", -9.0, 1.5)

func coat(i: int) -> int: return ring.coats_of(seats().slice(0, many()), kind)[i]

func turn_type(i: int):
	seats()[i].type = (int(seats()[i].type) + 1) % 3
	settle(i)

func settle(i: int):
	for h in hands:
		if h.hold == i: h.hold = -1
	coins[i].by = -1
	coins[i].at = home(i)
	coins[i].p = home(i)
	pops[i] = 0.0
	sit()
	ring.sounds.pick()
	ring.keep_save()

# Another controller was picked up.
func join() -> bool:
	if training or phase != "fighters": return false
	for want in [2, 1]:
		for i in range(1, 4):
			if int(seats()[i].type) == want:
				seats()[i].type = 0
				settle(i)
				take(hands[hand_of(i)], i)
				tell("PLAYER %d IS IN" % (i + 1))
				return true
	return false

func tell(s: String):
	word = s
	word_age = 0.0

func set_level(i: int, n: int):
	seats()[i].level = n
	if training: ring.set_.level = n
	ring.sounds.pick()
	ring.keep_save()

func set_rule(key: String, v: int):
	ring.set_[key] = v
	ring.sounds.pick()
	ring.keep_save()

func ready() -> bool:
	var n := 0
	for i in many():
		if not live(i): continue
		n += 1
		if coins[i].by >= 0: return false
	return n >= 2

func start():
	if chosen != "": return
	if phase == "stage": return
	if phase == "rules": phase = "fighters"; return
	if not ready():
		var n := 0
		for i in many(): n += int(live(i))
		tell("TWO AT LEAST" if n < 2 else "PUT YOUR COIN ON A FIGHTER")
		ring.sounds.play("tap", -4.0, 0.7)
		return
	phase = "stage"
	ring.sounds.play("cross", -5.0, 1.2)

func go(stage: String):
	chosen = stage
	flash = 1.0
	ring.sounds.play("heavy", -2.0, 1.0)

# ---- Every frame -------------------------------------------------------------
func tick():
	t += 1.0 / 60.0
	word_age += 1.0 / 60.0
	queue_redraw()
	if chosen != "":
		flash -= 1.0 / 26.0
		if flash <= 0.0:
			var to: String = chosen if chosen != "random" else World.STAGES.keys()[ring.luck.randi_range(0, World.STAGES.size() - 1)]
			chosen = ""
			ring.set_.stage = to
			ring.keep_save()
			ring.begin(training)
		return
	for i in 4: pops[i] = minf(1.0, pops[i] + 0.09)
	ready_for = ready_for + 1.0 / 60.0 if ready() else 0.0
	for n in hands.size():
		if not works(n): continue
		var h: Dictionary = hands[n]
		var pad: Dictionary = ring.pads.read(n)
		var s: Vector2 = pad.stick + pad.c
		var d: int = ring.pads.device(n)
		if d >= 0: s += Vector2(float(Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_RIGHT)) - float(Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_LEFT)), float(Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_UP)) - float(Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_DOWN)))
		s = s.limit_length(1.0)
		h.p = (h.p + Vector2(s.x, -s.y) * s.length() * SPEED / 60.0).clamp(Vector2(8, 8), SHEET - Vector2(20, 30))
		var held: int = pad.held
		var fresh: int = held & ~int(h.was) if h.was >= 0 else 0
		h.was = held
		h.grip = lerpf(h.grip, 1.0 if h.hold >= 0 else 0.0, 0.3)
		if fresh & F.A: press(n)
		elif fresh & F.B: undo(n)
		elif fresh & F.JUMP: dress_up(n)
		if ring.mode != "select" or n >= hands.size(): return
	for c in coins:
		if c.by >= 0 and c.by < hands.size(): c.p = hands[c.by].p + Vector2(-3, -6)
		else: c.p = c.p.lerp(c.at, 0.35)

# Keys and the mouse, told by ring.gd. True when it was for us.
func handle(e: InputEvent):
	var me := typist()
	if e is InputEventMouseMotion or e is InputEventMouseButton or e is InputEventScreenTouch:
		if e is InputEventScreenTouch and Input.is_emulating_mouse_from_touch(): return
		if me >= hands.size(): return
		hands[me].p = paper(get_global_transform_with_canvas().affine_inverse() * e.position if e is InputEventScreenTouch else get_local_mouse_position()).clamp(Vector2(8, 8), SHEET - Vector2(20, 30))
		if e is InputEventMouseMotion or not e.is_pressed(): return
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_RIGHT: undo(me)
		elif not e is InputEventMouseButton or e.button_index == MOUSE_BUTTON_LEFT: press(me)
		return
	if not e.is_pressed() or e.is_echo(): return
	if e is InputEventJoypadButton:
		var at: int = ring.Pads.all().find(e.device)
		if at >= hands.size() and e.button_index in [JOY_BUTTON_A, JOY_BUTTON_START]: join(); return
		if e.button_index == JOY_BUTTON_START: start()
	elif e is InputEventKey:
		if e.keycode in [KEY_ENTER, KEY_KP_ENTER]:
			if phase == "fighters" and ready() and ready_for > 0.15: start()
			else: press(me)
		elif e.keycode in [KEY_ESCAPE, KEY_BACKSPACE]: undo(me)

# ---- The picture ---------------------------------------------------------------
func _draw():
	if not ring or ring.mode != "select": return
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	spots = []
	backdrop()
	var k := fit()
	draw_set_transform((size - SHEET * k) / 2.0, 0.0, Vector2.ONE * k)
	bar()
	if phase == "stage": stages_()
	else:
		for i in Moves.ORDER.size(): portrait(i)
		for i in many(): seat_card(i)
		ready_band()
		if phase == "rules": rules()
		else:
			for i in range(many() - 1, -1, -1):
				if live(i) and coins[i].by < 0: coin(i)
	if word != "" and word_age < 1.6:
		var a := 1.0 - smoothstep(1.1, 1.6, word_age)
		var f := Kit.big()
		var w := f.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x
		round_box(Rect2(640 - w / 2 - 34, 214, w + 68, 66), Color(INK, 0.92 * a), 16)
		text(Vector2(640 - w / 2, 262), word, 40, Color(HOT, a), f)
	for n in range(hands.size() - 1, -1, -1):
		if not works(n): continue
		if hands[n].hold >= 0 and phase == "fighters": coin(hands[n].hold)
		hand(hands[n], n)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if chosen != "": draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, clampf(1.0 - absf(flash - 0.35) * 2.6, 0, 1)))

func backdrop():
	shade_(Rect2(Vector2.ZERO, size), Color("26307c"), Color("0c0e26"))
	# Slow stripes and a grid of dots, so it is never quite still.
	for i in 9:
		var x := fposmod(i * 220.0 + t * 26.0, size.x + 640.0) - 420.0
		draw_colored_polygon(PackedVector2Array([Vector2(x + 260, 0), Vector2(x + 350, 0), Vector2(x + 90, size.y), Vector2(x, size.y)]), Color(0.42, 0.52, 1.0, 0.055))

func bar():
	plate(Rect2(-20, 12, 620, 50), Color(INK, 0.85), 26)
	plate(Rect2(-20, 62, 598, 4), HOT, 2)
	text(Vector2(40, 52), "CHOOSE THE STAGE" if phase == "stage" else "TRAINING:  CHOOSE TWO" if training else "CHOOSE YOUR FIGHTER", 40, PAPER, Kit.big())
	var s: Dictionary = ring.set_
	if phase != "stage" and not training:
		knob(Rect2(824, 16, 300, 44), "%d STOCK%s   ·   %s" % [s.stocks, "" if s.stocks == 1 else "S", "%d MIN" % s.minutes if s.minutes else "NO LIMIT"], func (): phase = "rules" if phase != "rules" else "fighters"; ring.sounds.pick(), phase == "rules")
	knob(Rect2(1138, 16, 112, 44), "BACK", func ():
		if phase == "fighters": leave()
		else: phase = "fighters"; ring.sounds.pick())

func pointed(r: Rect2) -> bool:
	for n in hands.size():
		if works(n) and r.has_point(hands[n].p): return true
	return false

func knob(r: Rect2, s: String, fn: Callable, on := false, px := 20):
	var hot := pointed(r)
	round_box(r, HOT if on else PAPER if hot else Color(INK, 0.85), int(r.size.y / 2.0))
	text(Vector2(r.position.x, r.position.y + r.size.y * 0.5 + px * 0.36), s, px, INK if on or hot else PAPER, Kit.bold(), HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	spots.append([r, fn])

func face_in(r: Rect2, id: String, coat_: int, part: Rect2, tone := Color.WHITE):
	var pic: Texture2D = ring.faces.of(id, coat_)
	if pic: draw_texture_rect_region(pic, r, part, tone)

func portrait(i: int):
	var id: String = Moves.ORDER[i]
	var r := tile(i)
	var hot := false
	for n in hands.size(): hot = hot or works(n) and phase == "fighters" and over(hands[n].p) == i
	var on: Array = []
	for k in many():
		if live(k) and coins[k].by < 0 and seats()[k].who == id: on.append(k)
	var c := Color(BACK.get(id, "4a5a86"))
	if hot: r = r.grow(4)
	round_box(r.grow(4), HOT if hot else Color(SEATS[on[0]], 0.95) if on.size() else Color(PAPER, 0.28), 14)
	round_box(r, c.darkened(0.45), 11)
	draw_colored_polygon(PackedVector2Array([r.position + Vector2(r.size.x * 0.46, 1), Vector2(r.end.x - 9, r.position.y + 1), Vector2(r.end.x - 1, r.position.y + 9), Vector2(r.end.x - 1, r.end.y - 9), Vector2(r.end.x - 9, r.end.y - 1), r.position + Vector2(r.size.x * 0.20, r.size.y - 1)]), Color(c, 0.9))
	# The head and shoulders, whatever the shape of the tile.
	var w := 360.0
	var h := w * r.size.y / r.size.x
	if h > 420.0: h = 420.0; w = h * r.size.x / r.size.y
	face_in(r.grow(-1), id, 0, Rect2(180 - w * 0.5, maxf(0.0, EYES.get(id, 160.0) - h * 0.47), w, h), Color.WHITE if hot or on.size() else Color(0.92, 0.92, 0.96))
	shade_(Rect2(r.position.x + 2, r.end.y - 52, r.size.x - 4, 44), Color(INK, 0.0), Color(INK, 0.85))
	draw_rect(Rect2(r.position.x + 2, r.end.y - 10, r.size.x - 4, 4), Color(INK, 0.85))
	text(Vector2(r.position.x + 12, r.end.y - 12), Moves.of(id).name, 30, PAPER, Kit.big(), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 20, 7)

func coin(i: int):
	var c: Dictionary = coins[i]
	var held: bool = c.by >= 0
	var p: Vector2 = c.p
	var r := 25.0
	var tone: Color = SEATS[i] if kind(i) == 0 else Color("a9b0c6").lerp(SEATS[i], 0.35)
	draw_circle(p + (Vector2(5, 9) if held else Vector2(2, 3)), r, Color(0, 0, 0, 0.4), true, -1.0, true)
	draw_circle(p + Vector2(0, 2.5), r, tone.darkened(0.5), true, -1.0, true)
	draw_circle(p, r, tone, true, -1.0, true)
	draw_arc(p, r - 4.5, 0, TAU, 32, Color(1, 1, 1, 0.65), 2.0, true)
	text(p + Vector2(-r, 7), ("P%d" % (i + 1)) if kind(i) == 0 else "CPU", 20 if kind(i) == 0 else 17, INK, Kit.big(), HORIZONTAL_ALIGNMENT_CENTER, r * 2.0)

# A glove. The tip of the finger is where it points.
func hand(h: Dictionary, n: int):
	var p: Vector2 = h.p
	var g: float = h.grip
	var fingers := [[Vector2(0, 0), Vector2(17, 27)], [Vector2(15, 4).lerp(Vector2(20, 9), 1.0 - g), Vector2(27, 25)], [Vector2(27, 10).lerp(Vector2(31, 16), 1.0 - g), Vector2(36, 28)], [Vector2(-3, 27).lerp(Vector2(-8, 10), g), Vector2(16, 39)]]
	var wrist := [Vector2(27, 36), Vector2(36, 53)]
	for step_ in 2:
		var c := INK if step_ == 0 else PAPER
		var more := 7.0 if step_ == 0 else 0.0
		for f in fingers:
			draw_line(p + f[0] + Vector2(3, 5), p + f[1], c, 12.0 + more, true)
			draw_circle(p + f[0] + Vector2(3, 5), 6.0 + more * 0.5, c, true, -1.0, true)
		draw_circle(p + wrist[0], 16.0 + more * 0.5, c, true, -1.0, true)
	draw_line(p + Vector2(28, 51), p + Vector2(47, 42), INK, 19, true)
	draw_line(p + Vector2(30, 50), p + Vector2(45, 43), SEATS[h.seat], 12, true)
	draw_line(p + Vector2(21, 26), p + Vector2(23, 32), Color(INK, 0.35), 2.0, true)
	draw_line(p + Vector2(30, 27), p + Vector2(32, 32), Color(INK, 0.35), 2.0, true)
	if hands.size() > 1: text(p + Vector2(40, 72), "P%d" % (h.seat + 1), 17, SEATS[h.seat], Kit.big(), HORIZONTAL_ALIGNMENT_LEFT, -1, 6)

func seat_card(i: int):
	var r := card_of(i)
	var q: Dictionary = seats()[i]
	var c: Color = SEATS[i]
	var on := live(i)
	var human := kind(i) == 0
	round_box(r.grow(3), Color(c, 0.9 if on else 0.18), 16)
	round_box(r, INK.lerp(c, 0.20 if on else 0.03), 13)
	if on:
		draw_colored_polygon(PackedVector2Array([Vector2(r.position.x + 1, r.position.y + 190), Vector2(r.end.x - 1, r.position.y + 96), Vector2(r.end.x - 1, r.end.y - 62), Vector2(r.position.x + 1, r.end.y - 62)]), Color(c, 0.6 if human else 0.32))
		var id: String = q.who
		var here := true
		# While a coin is in the hand the card shows who is under it.
		if coins[i].by >= 0:
			var at := over(hands[coins[i].by].p)
			here = at >= 0
			if here: id = Moves.ORDER[at]
		if here:
			var k := 1.0 - pow(1.0 - pops[i], 3.0)
			var box := Rect2(r.position.x + 34 + (1.0 - k) * 46.0, r.position.y + 6, 216, 230)
			face_in(box, id, coat(i), Rect2(0, 4, 360, 383), Color(1, 1, 1, (0.35 + 0.65 * k) * (0.55 if coins[i].by >= 0 else 1.0)))
			draw_rect(Rect2(r.position.x, r.end.y - 92, r.size.x, 40), Color(INK, 0.9))
			text(Vector2(r.position.x, r.end.y - 61), Moves.of(id).name, 36, PAPER, Kit.big(), HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
		else: text(Vector2(r.position.x, r.position.y + 146), "?", 110, Color(PAPER, 0.25), Kit.big(), HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	else: text(Vector2(r.position.x, r.position.y + 170), "+", 120, Color(PAPER, 0.16), Kit.big(), HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	if training:
		plate(Rect2(r.position + Vector2(0, 12), Vector2(116, 32)), Color(c, 0.95), 10)
		text(r.position + Vector2(14, 35), ["YOU", "DUMMY"][i], 21, INK, Kit.big())
	else:
		var tag_ := Rect2(r.position + Vector2(8, 10), Vector2(132, 34))
		knob(tag_, "PLAYER %d" % (i + 1) if human else TYPES[kind(i)], turn_type.bind(i), false, 18)
		if not on: spots.append([r, turn_type.bind(i)])
	if not on: return
	var shown: String = Moves.ORDER[over(hands[coins[i].by].p)] if coins[i].by >= 0 and over(hands[coins[i].by].p) >= 0 else q.who
	# The four colours.
	for k in 4:
		var p := Vector2(r.end.x - 24, r.position.y + 60 + k * 32)
		var two: Array = ring.Body.COATS[shown][k]
		if coat(i) == k: draw_circle(p, 14.5, PAPER, true, -1.0, true)
		draw_circle(p, 11.5, INK, true, -1.0, true)
		draw_circle(p, 10.0, Color(two[0]), true, -1.0, true)
		draw_arc(p, 5.0, -0.6, PI - 0.6, 16, Color(two[1]), 9.0, true)
		spots.append([Rect2(p - Vector2(16, 16), Vector2(32, 32)), recolour.bind(i, k)])
	if human and not training: text(Vector2(r.position.x, r.end.y - 20), "READY" if coins[i].by < 0 else "PICK A FIGHTER", 22, HOT if coins[i].by < 0 else Color(PAPER, 0.55 + 0.35 * sin(t * 5.0)), Kit.big(), HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	elif human: text(Vector2(r.position.x, r.end.y - 20), Moves.of(q.who).line, 17, Color(PAPER, 0.8), Kit.bold(), HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
	else:
		var level := int(q.get("level", ring.set_.level))
		text(r.position + Vector2(14, r.size.y - 20), "LEVEL", 17, Color(PAPER, 0.75), Kit.big())
		for n in range(1, 10):
			var b := Rect2(r.position.x + 68 + (n - 1) * 22.6, r.end.y - 40, 20, 26)
			round_box(b, HOT if n <= level else Color(PAPER, 0.16), 5)
			text(Vector2(b.position.x, b.position.y + 19), str(n), 15, INK if n <= level else Color(PAPER, 0.6), Kit.big(), HORIZONTAL_ALIGNMENT_CENTER, 20)
			spots.append([b.grow_individual(1.3, 6, 1.3, 8), set_level.bind(i, n)])

func ready_band():
	var on := ready() and phase == "fighters"
	if not on:
		text(Vector2(0, 470), Signs.say("A  put down or pick up a coin        X  colours        B  take your coin back"), 18, Color(PAPER, 0.62), Kit.bold(), HORIZONTAL_ALIGNMENT_CENTER, 1280)
		return
	var k := 1.0 - pow(1.0 - clampf(ready_for / 0.22, 0, 1), 3.0)
	var r := Rect2(640 - 420 * k, 434, 840 * k, 50)
	var hot := pointed(r)
	plate(r, HOT if not hot else PAPER, 22)
	if k > 0.9:
		text(Vector2(300, 473), "READY TO CLASH", 40, INK, Kit.big(), HORIZONTAL_ALIGNMENT_LEFT)
		text(Vector2(640, 468), "Options  or  Enter", 24, Color(INK, 0.55 + 0.45 * sin(t * 5.0)), Kit.bold(), HORIZONTAL_ALIGNMENT_RIGHT, 380)
	spots.append([r, start])

func rules():
	draw_rect(Rect2(-600, 70, 2480, 900), Color(INK, 0.72))
	var r := Rect2(280, 200, 720, 330)
	round_box(r.grow(4), HOT, 20)
	round_box(r, INK, 17)
	spots = spots.slice(0, 2)
	var s: Dictionary = ring.set_
	text(Vector2(320, 256), "RULES", 40, PAPER, Kit.big())
	text(Vector2(322, 304), "STOCKS", 20, HOT, Kit.big())
	for n in range(1, 11): knob(Rect2(320 + (n - 1) * 64, 316, 56, 44), str(n), set_rule.bind("stocks", n), s.stocks == n, 22)
	text(Vector2(322, 396), "MINUTES", 20, HOT, Kit.big())
	for n in 11: knob(Rect2(320 + n * 58.2, 408, 51, 44), str(n) if n else "∞", set_rule.bind("minutes", n), s.minutes == n, 22)
	text(Vector2(322, 500), "Everything else is under SETTINGS in the first menu.", 17, Color(PAPER, 0.6), Kit.plain())

func stages_():
	var all := stages()
	for i in all.size():
		var id: String = all[i]
		var r := stage_tile(i, all.size())
		var hot := pointed(r) or chosen == id
		if hot: r = r.grow(6)
		round_box(r.grow(5), HOT if hot else Color(PAPER, 0.3), 16)
		draw_rect(r, INK)
		var pic := Kit.picture("stage_" + id) if id != "random" else null
		if pic:
			var cut := pic.get_width() * r.size.y / r.size.x
			draw_texture_rect_region(pic, r, Rect2(0, (pic.get_height() - cut) * 0.5, pic.get_width(), cut), Color.WHITE if hot else Color(0.72, 0.72, 0.8))
		else:
			shade_(r, Color("5b3fd0"), Color("241f3d"))
			text(Vector2(r.position.x, r.get_center().y + 44), "?", 150, Color(PAPER, 0.85), Kit.big(), HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
		draw_rect(Rect2(r.position.x, r.end.y - 44, r.size.x, 44), Color(INK, 0.88))
		text(Vector2(r.position.x, r.end.y - 12), World.STAGES[id].name if id != "random" else "ANY STAGE", 30, PAPER, Kit.big(), HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
		if hot: text(Vector2(0, 640), World.STAGES[id].line if id != "random" else "Let the coin decide", 22, PAPER, Kit.bold(), HORIZONTAL_ALIGNMENT_CENTER, 1280)
		spots.append([r, go.bind(id)])
	# Who is going there.
	var who: Array = []
	for i in many():
		if live(i): who.append(i)
	for k in who.size():
		var p := Vector2(640 + (k - (who.size() - 1) / 2.0) * 120.0, 716)
		round_box(Rect2(p - Vector2(50, 50), Vector2(100, 100)), Color(SEATS[who[k]], 0.9), 14)
		face_in(Rect2(p - Vector2(47, 47), Vector2(94, 94)), seats()[who[k]].who, coat(who[k]), Rect2(30, 10, 300, 300))
