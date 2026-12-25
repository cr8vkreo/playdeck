extends Node3D
# The drivers. Eight kinds and Knox, any colour, something on the head. They sit in a kart; ride() moves them.
const Make := preload("make.gd")
const KINDS := [["pom", "Pom", "A ball of wool that never sits still"], ["spool", "Spool", "Always at the end of a thread"], ["tuck", "Tuck", "A cushion with a plan"], ["fold", "Fold", "Paper, but tough"], ["rivet", "Rivet", "Tin all the way through. Wind before use"], ["patch", "Patch", "Mended so often that nothing is scary"], ["dot", "Dot", "Counts every spot before a race"], ["hoppo", "Hoppo", "Full of beans. Really"], ["knox", "Knox", "Horns of gold. Never brakes first"]]
const KNOX := 8
const Knox := preload("knox.gd")
# What each of them likes to wear.
const OWN := [0, 1, 2, 8, 7, 4, 6, 3, 9]
const TONES := ["ff7a2b", "3fa7f0", "ff5d8f", "58c04c", "ffc53d", "7a5cff", "e5484d", "35c2a5", "f3ede0", "2c2936"]
const HATS := [["none", "Nothing"], ["party", "Party hat"], ["crown", "Crown"], ["cap", "Cap"], ["beanie", "Beanie"], ["flower", "Flower"], ["thimble", "Thimble"], ["phones", "Headphones"], ["bow", "Bow"], ["top", "Top hat"], ["leaf", "Sprout"], ["horns", "Horns"]]
var look := {kind = 0, tone = 0, hat = 0}
var knox: Node3D
var seated := false; var fine := true      # in a kart; close to the eye
var hips: Node3D; var body: Node3D; var head: Node3D; var feet: Array = []; var mitts: Array = []; var eyes: Array = []; var skin: Array = []; var arms: Array = []
var phase := 0.0; var yaw := 0.8; var clock := 0.0; var blink := 2.0; var tilt := 0.0; var stretch := 1.0; var speed := 0.0; var roll := 0.0; var drag := Vector3.ZERO; var fur: Array = []; var glance := 0.0
func piece(mesh: Mesh, on: Node3D) -> MeshInstance3D: var m := MeshInstance3D.new(); m.mesh = mesh; var s := Make.stuff(); m.material_override = s; skin.append(s); on.add_child(m); return m
static func at(x: float, y: float, z: float, s := Vector3.ONE, turn := Vector3.ZERO) -> Transform3D: return Make.at(Vector3(x, y, z), s, turn)
func dress(l: Dictionary) -> void:
	look = l.duplicate(); for c in get_children(): c.queue_free()
	skin.clear(); feet.clear(); mitts.clear(); eyes.clear(); fur.clear(); hips = Node3D.new(); body = Node3D.new(); head = Node3D.new(); add_child(hips); hips.add_child(body); body.add_child(head)
	knox = null
	if look.kind == KNOX:
		knox = Knox.new(); knox.seated = seated; knox.build(fine, not HATS[look.hat][0] in ["none", "phones", "bow", "flower"]); hips.add_child(knox); knox.scale = Vector3.ONE * (0.86 if seated else 0.80); for m: ShaderMaterial in knox.mats: skin.append(m)
		head.get_parent().remove_child(head); knox.top.add_child(head); var what: String = HATS[look.hat][0]
		head.position = {bow = Vector3(0.0, 0.53, 0.17), flower = Vector3(-0.31, 0.50, 0.04)}.get(what, Vector3(0, 0.50, -0.02)); head.scale = Vector3.ONE * {crown = 1.15, party = 1.0, thimble = 1.1}.get(what, 1.12)
		if what != "phones": hat(Make.new(), look.hat); return
		var b := Make.new(); head.position = Vector3(0, 0.17, 0.0); head.scale = Vector3.ONE               # over the horns, a cup on each ear
		for i in 14: var a := (i + 0.5) / 14.0 * PI; b.add(Make.rod(0.022, 0.022, 0.12, 8), at(cos(a) * 0.36, sin(a) * 0.52, -0.02, Vector3.ONE, Vector3(0, 0, atan2(0.52 * cos(a), -0.36 * sin(a)) - PI * 0.5)), Color("20202b"), 1)
		for s: int in [-1, 1]: b.add(Make.rod(0.115, 0.115, 0.10, 18), at(s * 0.36, -0.02, 0.04, Vector3.ONE, Vector3(0, 0, PI / 2)), Color("35c2a5"), 1); b.add(Make.ball(0.10, 14), at(s * 0.32, -0.02, 0.04, Vector3(0.6, 1, 1)), Color("20202b"), 0)
		piece(b.done(), head); return
	var c := Color(TONES[look.tone]); var dark := c.darkened(0.35); var b := Make.new(); var front := 0.33; var top := 0.36; var eyes_y := 0.08; var eyes_x := 0.115; var big := 1.0; var bead := Color("17171f")
	match look.kind:
		0:
			var core := Make.new(); core.add(Make.ball(0.27, 24), at(0, 0, 0), Color.BLACK, 0)
			for i in 13:
				var shell := MeshInstance3D.new(); var q := Make.new(); q.add(Make.ball(0.27, 24), at(0, 0, 0), Color(i / 12.0, 0, 0), 0); shell.mesh = q.done(); var m := ShaderMaterial.new(); m.shader = preload("fur.gdshader"); m.set_shader_parameter("noise", Make.noise()); m.set_shader_parameter("wool", c); shell.material_override = m; shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if i == 4 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; body.add_child(shell); fur.append(m)
			front = 0.455; top = 0.38
		1: b.add(Make.rod(0.36, 0.36, 0.11, 26), at(0, 0.27, 0), Color("d9a566"), 3); b.add(Make.hoop(0.28, 0.38, 26), at(0, 0.27, 0, Vector3(1, 0.8, 1)), Color("c68e4e"), 3); b.add(Make.rod(0.36, 0.36, 0.11, 26), at(0, -0.29, 0), Color("d9a566"), 3); b.add(Make.rod(0.29, 0.29, 0.5, 26), at(0, 0, 0), c, 5); b.add(Make.ball(0.31, 22), at(0, 0, 0, Vector3(1, 0.85, 1)), c, 5); front = 0.31; top = 0.33; eyes_y = 0.03
		2:
			b.add(Make.ball(0.40, 24), at(0, 0, 0, Vector3(0.92, 0.86, 0.68)), c, 0); for sx: int in [-1, 1]: for sy: int in [-1, 1]: b.add(Make.ball(0.17, 14), at(sx * 0.25, sy * 0.23, 0, Vector3(1.1, 1.1, 0.8)), c, 0); b.add(Make.ball(0.07, 10), at(sx * 0.38, sy * 0.35, 0), Color("ffd98a"), 5); b.add(Make.rod(0.035, 0.07, 0.12, 8), at(sx * 0.43, sy * 0.40, 0, Vector3.ONE, Vector3(0, 0, -sx * sy * 0.8 + (PI if sy < 0 else 0.0))), Color("ffd98a"), 5)
			b.add(Make.hoop(0.37, 0.405, 30), at(0, 0, 0, Vector3(1, 1, 0.92), Vector3(PI / 2, 0, 0)), dark, 5); b.add(Make.block(Vector3(0.17, 0.17, 0.03), 0.01, 1), at(-0.17, -0.16, 0.225, Vector3.ONE, Vector3(0.35, -0.25, 0.2)), c.lerp(Color("ffd98a"), 0.6), 0); front = 0.26; top = 0.33
		3:
			# Folded: flat faces, sharp creases.
			var pts := [Vector3(0, 0.40, 0), Vector3(-0.36, 0.12, 0.10), Vector3(0.36, 0.12, 0.10), Vector3(0, -0.02, 0.36), Vector3(-0.27, -0.34, 0.08), Vector3(0.27, -0.34, 0.08), Vector3(0, -0.34, 0.24), Vector3(0, 0.06, -0.32), Vector3(0, -0.34, -0.26)]
			for f: Array in [[0, 1, 3], [0, 3, 2], [1, 4, 3], [3, 5, 2], [3, 4, 6], [3, 6, 5], [0, 7, 1], [0, 2, 7], [7, 8, 4], [7, 5, 8], [7, 4, 1], [7, 2, 5], [4, 8, 6], [6, 8, 5]]: sheet(b, pts, f, c)
			for s: int in [-1, 1]: sheet(b, [Vector3(s * 0.05, 0.32, 0.02), Vector3(s * 0.33, 0.16, 0.05), Vector3(s * 0.36, 0.58, 0.0), Vector3(s * 0.2, 0.26, -0.10)], [0, 1, 2], c); sheet(b, [Vector3(s * 0.05, 0.32, 0.02), Vector3(s * 0.33, 0.16, 0.05), Vector3(s * 0.36, 0.58, 0.0), Vector3(s * 0.2, 0.26, -0.10)], [0, 3, 2], dark); sheet(b, [Vector3(s * 0.05, 0.32, 0.02), Vector3(s * 0.33, 0.16, 0.05), Vector3(s * 0.36, 0.58, 0.0), Vector3(s * 0.2, 0.26, -0.10)], [1, 3, 2], dark)
			front = 0.25; top = 0.34; eyes_y = 0.10
		4:
			b.add(Make.block(Vector3(0.62, 0.50, 0.50), 0.07), at(0, 0.02, 0), c, 2); b.add(Make.block(Vector3(0.44, 0.24, 0.06), 0.03, 2), at(0, 0.07, 0.25), Color("22303a"), 1); b.add(Make.block(Vector3(0.50, 0.20, 0.42), 0.05), at(0, -0.31, 0), c.darkened(0.25), 2)
			for sx: int in [-1, 1]: b.add(Make.rod(0.09, 0.09, 0.08, 14), at(sx * 0.34, 0.05, 0, Vector3.ONE, Vector3(0, 0, PI / 2)), Color("ffc53d"), 2); for sy: int in [-1, 1]: b.add(Make.ball(0.028, 8), at(sx * 0.26, 0.03 + sy * 0.19, 0.25), Color("fff1d6"), 2)
			b.add(Make.rod(0.03, 0.03, 0.24, 8), at(0, -0.02, -0.34, Vector3.ONE, Vector3(PI / 2, 0, 0)), Color("ffc53d"), 2); for sx: int in [-1, 1]: b.add(Make.hoop(0.05, 0.11, 16), at(sx * 0.10, -0.02, -0.46, Vector3.ONE, Vector3(PI / 2, 0, 0)), Color("ffc53d"), 2)
			front = 0.285; top = 0.27; eyes_y = 0.09; bead = Color("9ff3ff")
		5:
			var pale := c.lerp(Color("fff1d6"), 0.62); b.add(Make.ball(0.37, 24), at(0, 0.07, 0, Vector3(1.03, 0.95, 0.92)), c, 0); b.add(Make.ball(0.30, 20), at(0, -0.24, 0, Vector3(1, 0.8, 0.9)), c, 0); b.add(Make.ball(0.17, 16), at(0, -0.03, 0.27, Vector3(1.05, 0.78, 0.7)), pale, 0); b.add(Make.ball(0.048, 10), at(0, 0.04, 0.385, Vector3(1.25, 0.85, 0.7)), Color("3a2418"), 1)
			for sx: int in [-1, 1]: b.add(Make.ball(0.135, 14), at(sx * 0.28, 0.34, -0.02, Vector3(1, 1, 0.6)), c, 0); b.add(Make.ball(0.085, 12), at(sx * 0.28, 0.335, 0.05, Vector3(1, 1, 0.5)), pale, 0)
			b.add(Make.block(Vector3(0.15, 0.13, 0.03), 0.01, 1), at(-0.20, 0.22, 0.27, Vector3.ONE, Vector3(-0.5, -0.5, 0.25)), Color("3fa7f0"), 0); front = 0.335; top = 0.36; eyes_y = 0.14
		6:
			b.add(Make.ball(0.34, 22), at(0, 0.0, 0.05, Vector3(1.0, 0.95, 0.85)), Color("2a2a34"), 0); for sx: int in [-1, 1]: b.add(Make.ball(0.40, 22), at(sx * 0.045, 0.03, -0.10, Vector3(0.95, 1.0, 0.85), Vector3(0, sx * 0.12, 0)), c, 1)
			for q: Vector3 in [Vector3(0.26, 0.22, -0.20), Vector3(-0.26, 0.22, -0.20), Vector3(0.33, -0.05, -0.22), Vector3(-0.33, -0.05, -0.22), Vector3(0.17, 0.02, -0.41), Vector3(-0.17, 0.02, -0.41), Vector3(0.13, 0.31, -0.30), Vector3(-0.13, 0.31, -0.30)]: b.add(Make.ball(0.075, 10), at(q.x, q.y, q.z, Vector3(1, 1, 1)), Color("1d1d26"), 1)
			for sx: int in [-1, 1]: b.add(Make.rod(0.016, 0.012, 0.2, 6), at(sx * 0.12, 0.40, 0.12, Vector3.ONE, Vector3(0.25, 0, -sx * 0.4)), Color("2a2a34"), 5); b.add(Make.ball(0.045, 10), at(sx * 0.165, 0.50, 0.145), c, 1)
			b.add(Make.ball(0.245, 20), at(0, 0.03, 0.17, Vector3(1.1, 0.95, 0.75)), Color("f7dcc0"), 0); front = 0.34; top = 0.36; eyes_y = 0.09
		7:
			b.add(Make.ball(0.40, 24), at(0, -0.08, 0, Vector3(1.02, 0.80, 0.86)), c, 0); b.add(Make.ball(0.33, 20), at(0, -0.14, 0.09, Vector3(0.98, 0.72, 0.85)), c.lerp(Color("fff1d6"), 0.7), 0)
			for sx: int in [-1, 1]: b.add(Make.ball(0.15, 16), at(sx * 0.19, 0.24, 0.10), c, 0); b.add(Make.ball(0.125, 16), at(sx * 0.19, 0.25, 0.145), Color("fffaf0"), 1)
			front = 0.265; top = 0.24; eyes_y = 0.25; eyes_x = 0.19; big = 1.15
	if b.v.size() > 0: piece(b.done(), body)
	# A face: two beads, a stitch for a mouth.
	for s: int in [-1, 1]:
		var e := Node3D.new(); e.position = Vector3(s * eyes_x, eyes_y, front - (0.045 if look.kind == 3 else 0.02)); body.add_child(e); var q := Make.new(); q.add(Make.ball(0.062, 16), at(0, 0, 0, Vector3(0.95, 1.25, 0.6) * big), bead, 4 if look.kind == 4 else 1); q.add(Make.ball(0.02, 8), at(0.016, 0.034, 0.035), Color.WHITE, 4); q.add(Make.ball(0.010, 8), at(-0.018, -0.02, 0.035), Color(0.8, 0.85, 1), 4); piece(q.done(), e); eyes.append(e)
	var mouth := Make.new(); for i in 5: var a := -0.9 + i * 0.45; mouth.add(Make.pill(0.011, 0.04), at(sin(a) * 0.05, -cos(a) * 0.035, 0, Vector3.ONE, Vector3(0, 0, a + PI / 2)), Color("2b1a1a"), 5)
	var mo := piece(mouth.done(), body); mo.position = Vector3(0, eyes_y - 0.075, front + (0.008 if look.kind != 3 else 0.035)); if look.kind == 5: mo.position = Vector3(0, -0.04, 0.392)
	if look.kind == 7: mo.position = Vector3(0, 0.0, 0.345); mo.scale = Vector3(2.4, 1.3, 1)
	var shoe := Color("fff1d6") if c.v < 0.45 or look.kind == 3 else dark
	for s: int in [-1, 1]: var q := Make.new(); q.add(Make.ball(0.12, 14), at(0, 0.02, 0.05, Vector3(0.85, 0.72, 1.3)), shoe, 0); q.add(Make.hoop(0.075, 0.11, 14), at(0, 0.075, 0.0), shoe.lightened(0.2), 0); feet.append(piece(q.done(), hips))
	for s: int in [-1, 1]: var q := Make.new(); q.add(Make.ball(0.092, 14), at(0, 0, 0), shoe, 0); q.add(Make.ball(0.04, 10), at(0, 0.03, 0.08), shoe, 0); mitts.append(piece(q.done(), hips))
	head.position = Vector3(0, top, 0); hat(Make.new(), look.hat)
func sheet(b: Variant, pts: Array, f: Array, c: Color) -> void:
	var p: Vector3 = pts[f[0]]; var q: Vector3 = pts[f[1]]; var r: Vector3 = pts[f[2]]; var n := (r - p).cross(q - p).normalized(); var mid := (p + q + r) / 3.0; if n.dot(mid) < 0.0: n = -n; var t := q; q = r; r = t
	var from: int = b.v.size(); for z: Vector3 in [p, q, r]: b.v.append(z); b.n.append(n); b.c.append(c.lerp(Color.WHITE, 0.10)); b.m.append(Vector2(3, 0))
	b.idx.append_array(PackedInt32Array([from, from + 1, from + 2]))
func hat(b: Variant, h: int) -> void:
	match HATS[h][0]:
		"party": b.add(Make.rod(0.16, 0.0, 0.36, 18), at(0, 0.15, 0), Color("ff5d8f"), 3); for i in 3: b.add(Make.hoop(0.115 - i * 0.045, 0.145 - i * 0.045, 16), at(0, 0.05 + i * 0.09, 0), Color("ffc53d"), 1); b.add(Make.ball(0.055, 10), at(0, 0.35, 0), Color("fff1d6"), 0)
		"crown": b.add(Make.rod(0.17, 0.19, 0.12, 20), at(0, 0.03, 0), Color("ffc53d"), 2); for i in 6: var a := i * TAU / 6; b.add(Make.rod(0.055, 0.0, 0.14, 6), at(cos(a) * 0.165, 0.15, sin(a) * 0.165), Color("ffc53d"), 2); b.add(Make.ball(0.028, 8), at(cos(a) * 0.165, 0.235, sin(a) * 0.165), Color("e5484d"), 1)
		"cap": b.add(Make.ball(0.23, 20), at(0, -0.02, 0, Vector3(1, 0.72, 1)), Color("3f7ff0"), 0); b.add(Make.ball(0.2, 16), at(0, -0.02, 0.2, Vector3(1, 0.14, 1.1)), Color("2b5bc0"), 0); b.add(Make.ball(0.035, 8), at(0, 0.145, 0), Color("ffc53d"), 1)
		"beanie": b.add(Make.ball(0.25, 20), at(0, -0.02, 0, Vector3(1, 0.88, 1)), Color("7a5cff"), 5); b.add(Make.hoop(0.19, 0.28, 22), at(0, -0.02, 0, Vector3(1, 1.1, 1)), Color("fff1d6"), 5); b.add(Make.ball(0.08, 12), at(0, 0.22, 0), Color("fff1d6"), 0)
		"flower": for i in 6: var a := i * TAU / 6; b.add(Make.ball(0.075, 10), at(0.14 + cos(a) * 0.085, 0.03 + sin(a) * 0.085, 0.13, Vector3(1, 1, 0.4)), Color("ff5d8f"), 0); b.add(Make.ball(0.055, 10), at(0.14, 0.03, 0.155), Color("ffc53d"), 0)
		"thimble": b.add(Make.rod(0.2, 0.15, 0.26, 22), at(0, 0.10, 0), Color("dfe6ef"), 2); b.add(Make.ball(0.15, 18), at(0, 0.22, 0, Vector3(1, 0.45, 1)), Color("dfe6ef"), 2); b.add(Make.hoop(0.18, 0.235, 22), at(0, -0.02, 0), Color("ffc53d"), 2)
		"phones": b.add(Make.hoop(0.33, 0.39, 26), at(0, -0.18, 0, Vector3(1, 1, 1.0), Vector3(PI / 2, 0, 0)), Color("20202b"), 1); for s: int in [-1, 1]: b.add(Make.rod(0.12, 0.12, 0.1, 18), at(s * 0.37, -0.28, 0, Vector3.ONE, Vector3(0, 0, PI / 2)), Color("35c2a5"), 1)
		"bow": for s: int in [-1, 1]: b.add(Make.ball(0.12, 14), at(s * 0.12, 0.05, 0.02, Vector3(1.05, 0.8, 0.45), Vector3(0, 0, s * 0.3)), Color("e5484d"), 0); b.add(Make.ball(0.05, 10), at(0, 0.04, 0.06), Color("b2303a"), 0)
		"top": b.add(Make.rod(0.16, 0.19, 0.3, 22), at(0, 0.16, 0), Color("2a2a38"), 0); b.add(Make.rod(0.3, 0.3, 0.03, 26), at(0, 0.02, 0), Color("2a2a38"), 0); b.add(Make.hoop(0.14, 0.19, 22), at(0, 0.07, 0, Vector3(1, 1.4, 1)), Color("e5484d"), 0)
		"leaf": b.add(Make.rod(0.018, 0.012, 0.2, 8), at(0, 0.1, 0), Color("3f9b46"), 5); for s: int in [-1, 1]: b.add(Make.ball(0.11, 12), at(s * 0.1, 0.2, 0, Vector3(1, 0.22, 0.6), Vector3(0, 0, s * 0.45)), Color("6fd05c"), 0)
		"horns": for s: int in [-1, 1]: b.add(Make.rod(0.075, 0.0, 0.26, 12), at(s * 0.19, 0.06, 0, Vector3.ONE, Vector3(0, 0, -s * 0.5)), Color("fff1d6"), 1)
	if b.v.size() > 0: piece(b.done(), head)
func flash(a: float) -> void: for m: ShaderMaterial in skin + fur: m.set_shader_parameter("flash", Color(1, 1, 1, a))
# ---- in the seat
# c: a racer, or nothing for standing about. joy: 0 calm, 1 cheering, -1 sorry.
func ride(c: Variant, dt: float, joy := 0.0) -> void:
	if knox: knox.ride(c, dt, joy); return
	clock += dt
	var turn: float = c.steer if c else 0.0
	var slide: float = c.drift if c else 0
	var out: float = c.spin if c else 0.0
	var up: float = clampf(c.vy * 0.03, -0.12, 0.2) if c and c.air else 0.0
	tilt = lerpf(tilt, -turn * 0.16 - slide * 0.22, 1.0 - exp(-9.0 * dt)); glance = lerpf(glance, -turn * 0.35 - slide * 0.3, 1.0 - exp(-9.0 * dt))
	stretch = lerpf(stretch, 1.0 + up + (0.03 * sin(clock * 3.0 + yaw) if c == null else 0.012 * sin(clock * 37.0)), 1.0 - exp(-18.0 * dt))
	body.position.y = 0.46 + (absf(sin(clock * 7.0)) * 0.10 if joy > 0.0 else 0.0)
	body.rotation = Vector3((-0.10 if c and c.boost > 0.0 else 0.04) + (0.22 if joy < 0.0 else 0.0), glance + (sin(clock * 21.0) * 0.5 if out > 0.0 else 0.0), tilt)
	body.scale = Vector3(1.0 / sqrt(stretch), stretch, 1.0 / sqrt(stretch))
	for i in 2:
		var o := -1.0 if i == 0 else 1.0
		var hand := Vector3(o * 0.20, 0.36 - o * turn * 0.10, 0.44)
		if c == null: hand = Vector3(o * 0.42, 0.36 + 0.02 * sin(clock * 3.0 + i), 0.08)
		if joy > 0.0: hand = Vector3(o * 0.40, 0.86 + 0.09 * sin(clock * 11.0 + i * 2.0), 0.06)
		if out > 0.0: hand = Vector3(o * 0.46, 0.66 + 0.10 * sin(clock * 30.0 + i * PI), 0.1)
		if c and c.trick: hand = Vector3(o * 0.45, 0.92, 0.0)
		mitts[i].position = mitts[i].position.lerp(hand, 1.0 - exp(-22.0 * dt)); feet[i].position = Vector3(o * 0.14, 0.05, 0.34 if c else 0.05)
	blink -= dt; if blink < 0.0: blink = 1.4 + fmod(clock * 7.3, 2.6)
	for e: Node3D in eyes: e.scale.y = 0.12 if blink < 0.10 or out > 0.0 else 1.0
	if not fur.is_empty(): drag = drag.lerp(Vector3(-turn * 0.3, -up * 2.0, -clampf((c.v if c else 0.0) * 0.03, 0.0, 0.8)), 1.0 - exp(-10.0 * dt)); for m: ShaderMaterial in fur: m.set_shader_parameter("pull", drag)
