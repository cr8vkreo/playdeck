extends Node3D
# The ones you play. Four kinds, any colour, something on the head. All movement comes from what pal.gd is doing.
const Make := preload("make.gd"); const Props := preload("props.gd")
const KINDS := [["pom", "Pom", "A ball of wool that never sits still"], ["spool", "Spool", "Always at the end of a thread"], ["tuck", "Tuck", "A cushion with a plan"], ["fold", "Fold", "Paper, but tough"]]
const TONES := ["ff7a2b", "3fa7f0", "ff5d8f", "58c04c", "ffc53d", "7a5cff", "e5484d", "35c2a5", "f3ede0", "3a3d4d"]
const HATS := [["none", "Nothing"], ["party", "Party hat"], ["crown", "Crown"], ["cap", "Cap"], ["beanie", "Beanie"], ["flower", "Flower"], ["thimble", "Thimble"], ["phones", "Headphones"], ["bow", "Bow"], ["top", "Top hat"], ["leaf", "Sprout"], ["horns", "Horns"]]
var look := {kind = 0, tone = 0, hat = 0}
var hips: Node3D; var body: Node3D; var head: Node3D; var feet: Array = []; var mitts: Array = []; var eyes: Array = []; var skin: Array = []; var balloon: MeshInstance3D; var ribbon: MeshInstance3D; var badge: MeshInstance3D
var phase := 0.0; var yaw := 0.8; var clock := 0.0; var blink := 2.0; var tilt := 0.0; var stretch := 1.0; var speed := 0.0; var roll := 0.0; var drag := Vector3.ZERO; var fur: Array = []; var last := Vector2.ZERO
static var mats := {}
func piece(mesh: Mesh, on: Node3D) -> MeshInstance3D: var m := MeshInstance3D.new(); m.mesh = mesh; var s := Make.stuff(); m.material_override = s; skin.append(s); on.add_child(m); return m
static func at(x: float, y: float, z: float, s := Vector3.ONE, turn := Vector3.ZERO) -> Transform3D: return Make.at(Vector3(x, y, z), s, turn)
func dress(l: Dictionary) -> void:
	look = l.duplicate(); for c in get_children(): c.queue_free()
	skin.clear(); feet.clear(); mitts.clear(); eyes.clear(); fur.clear(); hips = Node3D.new(); body = Node3D.new(); head = Node3D.new(); add_child(hips); hips.add_child(body); body.add_child(head)
	var c := Color(TONES[look.tone]); var dark := c.darkened(0.35); var b := Make.new(); var front := 0.33; var top := 0.36; var eyes_y := 0.08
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
	if b.v.size() > 0: piece(b.done(), body)
	# A face: two beads, a stitch for a mouth.
	for s: int in [-1, 1]:
		var e := Node3D.new(); e.position = Vector3(s * 0.115, eyes_y, front - (0.045 if look.kind == 3 else 0.02)); body.add_child(e); var q := Make.new(); q.add(Make.ball(0.062, 16), at(0, 0, 0, Vector3(0.95, 1.25, 0.6)), Color("17171f"), 1); q.add(Make.ball(0.02, 8), at(0.016, 0.034, 0.035), Color.WHITE, 4); q.add(Make.ball(0.010, 8), at(-0.018, -0.02, 0.035), Color(0.8, 0.85, 1), 4); piece(q.done(), e); eyes.append(e)
	var mouth := Make.new(); for i in 5: var a := -0.9 + i * 0.45; mouth.add(Make.pill(0.011, 0.04), at(sin(a) * 0.05, -cos(a) * 0.035, 0, Vector3.ONE, Vector3(0, 0, a + PI / 2)), Color("2b1a1a"), 5)
	var mo := piece(mouth.done(), body); mo.position = Vector3(0, eyes_y - 0.075, front + (0.008 if look.kind != 3 else 0.035))
	var shoe := Color("fff1d6") if c.v < 0.45 or look.kind == 3 else dark
	for s: int in [-1, 1]: var q := Make.new(); q.add(Make.ball(0.12, 14), at(0, 0.02, 0.05, Vector3(0.85, 0.72, 1.3)), shoe, 0); q.add(Make.hoop(0.075, 0.11, 14), at(0, 0.075, 0.0), shoe.lightened(0.2), 0); feet.append(piece(q.done(), hips))
	for s: int in [-1, 1]: var q := Make.new(); q.add(Make.ball(0.092, 14), at(0, 0, 0), shoe, 0); q.add(Make.ball(0.04, 10), at(0, 0.03, 0.08), shoe, 0); mitts.append(piece(q.done(), hips))
	head.position = Vector3(0, top, 0); hat(Make.new(), look.hat)
	var q := Make.new(); q.add(Make.ball(0.78, 26), at(0, 0, 0, Vector3(1, 1.08, 1)), c, 1); balloon = MeshInstance3D.new(); balloon.mesh = q.done(); var m := StandardMaterial3D.new(); m.albedo_color = Color(c.lightened(0.4), 0.30); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.roughness = 0.08; m.rim_enabled = true; m.rim = 0.9; m.cull_mode = BaseMaterial3D.CULL_BACK; balloon.material_override = m; balloon.position.y = 0.45; balloon.visible = false; balloon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(balloon)
	q = Make.new(); q.add(Make.block(Vector3(0.2, 0.2, 0.04), 0.015, 1), at(0, 0, 0, Vector3.ONE, Vector3(0, 0, 0.15)), Color("4fc3a1"), 0); for i in 4: var a := i * PI / 2 + 0.15; q.add(Make.pill(0.011, 0.07), at(cos(a) * 0.09, sin(a) * 0.09, 0.02, Vector3.ONE, Vector3(0, 0, a + PI / 2)), Color("fff1d6"), 5)
	badge = piece(q.done(), body); badge.position = Vector3(0.17, -0.12, front * 0.86); badge.visible = false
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
# ---- from the body in the level to the picture
func follow(a: Variant, dt: float) -> void:
	clock += dt; var p: Vector2 = a.p; position = Vector3(p.x, p.y, 0.0); var s: String = a.state; var away := s == "gone"; visible = not (a.safe > 0.0 and s == "free" and a.power == 0 and fmod(a.safe, 0.16) < 0.06)
	speed = lerpf(speed, a.v.x, 1.0 - exp(-18.0 * dt)); var g: bool = a.ground or s == "held"; var run := absf(speed); phase += speed * a.face * dt * 2.7 if g else 0.0
	var want: float = a.face * 0.92; if s == "won" and a.since > 0.3: want = 0.0
	if a.slide != 0: want = -a.slide * 1.1
	yaw = lerp_angle(yaw, want, 1.0 - exp(-16.0 * dt)); roll = 0.0; var lean := clampf(-speed * a.face * 0.022, -0.22, 0.22); if a.turned > 0.0: lean = 0.34
	if s == "pound" and a.since < 0.16: roll = a.since / 0.16 * TAU
	if a.hover > 0.0: yaw += (0.3 - a.hover) / 0.3 * TAU
	if away: roll = a.since * 9.0
	hips.rotation = Vector3(roll, yaw, 0.0); tilt = lerpf(tilt, lean, 1.0 - exp(-14.0 * dt)); body.rotation = Vector3(-tilt, 0, 0)
	var tall := 1.0 + clampf(a.v.y * 0.011, -0.05, 0.16) if not g else 1.0; if a.low: tall = 0.62
	tall *= 1.0 - 0.38 * sin(minf(1.0, a.squash) * PI * 0.5) * (1.0 if a.squash > 0.0 else 0.0); if g and run < 0.4 and s != "held": tall *= 1.0 + 0.018 * sin(clock * 3.2)
	stretch = lerpf(stretch, tall, 1.0 - exp(-24.0 * dt)); body.scale = Vector3(1.0 / sqrt(stretch), stretch, 1.0 / sqrt(stretch)); var bob := absf(sin(phase)) * 0.055 * clampf(run / 4.0, 0.0, 1.0) if g else 0.0; body.position.y = 0.11 + 0.38 * stretch + bob
	var stride := clampf(run / 6.0, 0.0, 1.0)
	for i in 2:
		var o := -1.0 if i == 0 else 1.0; var f: MeshInstance3D = feet[i]; var m: MeshInstance3D = mitts[i]; var u := phase + i * PI; var fp := Vector3(o * 0.13, 0.05, 0.0); var fr := 0.0; var mp := Vector3(o * 0.40, 0.40 + bob, 0.05)
		if g:
			fp += Vector3(0, maxf(0.0, cos(u)) * 0.17 * stride, sin(u) * 0.24 * stride); fr = -sin(u - 0.6) * 0.5 * stride; mp += Vector3(-o * 0.05 * stride, 0.05 * stride, -sin(u) * 0.24 * stride)
			if run < 0.4: mp.y += 0.015 * sin(clock * 3.2 + i)
		else:
			fp += Vector3(o * 0.02, 0.10 if a.v.y > 0.0 else 0.0, (0.10 if i == 0 else -0.10)); fr = 0.35 if a.v.y > 0.0 else -0.2; mp += Vector3(o * 0.04, (0.30 if i == 0 else 0.12) if a.v.y > 0.0 else 0.30 + 0.05 * sin(clock * 26.0 + i * 2.0), 0.02)
		if s == "pound": fp = Vector3(o * 0.13, 0.12, 0.16); mp = Vector3(o * 0.34, 0.25, 0.1)
		if a.hover > 0.0: mp = Vector3(o * 0.55, 0.45, 0.0)
		if a.slide != 0: mp = Vector3(o * 0.2, 0.62, -0.26); fp = Vector3(o * 0.12, 0.08, -0.16)
		if a.carry: mp = Vector3(o * 0.27, 0.95, 0.03)
		if a.cool > 0.16: mp = Vector3(o * 0.2, 0.45, 0.42) if i == 1 else mp
		if s == "held": mp = Vector3(o * 0.42, 0.62 + 0.08 * sin(clock * 14.0 + i * PI), 0.05)
		if s == "won": mp = Vector3(o * 0.36, 0.85 + 0.06 * sin(clock * 10.0 + i), 0.05)
		if s == "bubble": fp = Vector3(o * 0.13, 0.03 + 0.05 * sin(clock * 5.0 + i * 2.0), 0.03); mp = Vector3(o * 0.36, 0.5 + 0.06 * sin(clock * 4.0 + i), 0.12)
		if a.stun > 0.0: mp = Vector3(o * 0.44, 0.55 + 0.1 * sin(clock * 30.0 + i * PI), 0.1)
		f.position = f.position.lerp(fp, 1.0 - exp(-30.0 * dt)); f.rotation.x = fr; m.position = m.position.lerp(mp, 1.0 - exp(-24.0 * dt))
	blink -= dt; if blink < 0.0: blink = 1.4 + fmod(clock * 7.3, 2.6)
	var open := 0.12 if blink < 0.10 or a.stun > 0.0 or s == "pound" else 1.0; for e: Node3D in eyes: e.scale.y = open
	balloon.visible = s == "bubble"; if s == "bubble": balloon.scale = Vector3.ONE * minf(1.0, a.since * 4.0) * (1.0 + 0.02 * sin(clock * 5.0))
	badge.visible = a.power > 0; head.rotation.z = -clampf(speed * 0.012, -0.12, 0.12)
	if not fur.is_empty(): drag = drag.lerp(Vector3(0, clampf(-a.v.y * 0.05, -0.8, 0.8), clampf(-absf(speed) * 0.09, -0.8, 0.0)), 1.0 - exp(-10.0 * dt)); for m: ShaderMaterial in fur: m.set_shader_parameter("pull", drag)
