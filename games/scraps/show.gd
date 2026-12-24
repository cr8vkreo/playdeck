extends Node3D
signal cued_(k: String, at: Vector2, more: Variant)
# Draws a level that stage.gd plays.
const Make := preload("make.gd"); const Props := preload("props.gd"); const Land := preload("land.gd"); const Scene := preload("scene.gd"); const Doll := preload("doll.gd"); const Fx := preload("fx.gd")
var stage: Variant; var foe_ups := {}; var land := Land.new(); var scene := Scene.new(); var fx := Fx.new(); var cam := Camera3D.new(); var dolls: Array = []; var shaped := {}; var sheets := {}; var lifts: Array = []; var foes := {}; var stickers: Array = []; var tufts: Array = []; var goal: Node3D; var low := false; var shake := 0.0; var clock := 0.0; var grid: MeshInstance3D; var theme := ""; var luck := RandomNumberGenerator.new(); var push := Vector2.ZERO; var built := ""; var badge: MeshInstance3D
const SPIN := {"o": 2.2, "O": 1.8, "blades": 18.0, "k": 1.6}
func _ready() -> void: add_child(land); add_child(scene); add_child(fx); add_child(cam); cam.fov = 26.0; cam.near = 1.0; cam.far = 260.0; cam.make_current()
func set_stage(s: Variant, looks: Array) -> void:
	stage = s; for d: Node in dolls: d.queue_free()
	for l: Node in lifts: l.queue_free()
	for k: Variant in foes: foes[k].queue_free()
	for k: Node in stickers: k.queue_free()
	dolls.clear(); lifts.clear(); foes.clear(); stickers.clear(); fx.bits.clear(); land.before.clear(); theme = s.data.theme; var key_ := "%s %d %d %s" % [theme, s.w, s.h, low]; if key_ != built: built = key_; scene.build(theme, s.w, s.h, low); land.dress(scene.look)
	for a: Variant in s.pals: var d := Doll.new(); add_child(d); d.dress(looks[a.seat % looks.size()]); dolls.append(d)
	for l: Dictionary in s.lifts: lifts.append(thing("lift", Vector3(l.p.x, l.p.y, 0)))
	if goal: goal.queue_free(); goal = null
	if s.goal.x >= 0.0: goal = thing("G", Vector3(s.goal.x, s.goal.y + 0.5, -0.4))
	put_stickers(); s.dirty = true; stage.cued.connect(cue)
func put_stickers() -> void:
	for k: Node in stickers: k.queue_free()
	stickers.clear(); for q: Array in stage.data.stickers: var n := thing("", Vector3(q[1], q[2], -1.3)); n.mesh = Props.sticker(q[0], q[5]); n.scale = Vector3(q[3], q[3], 1.0); n.rotation.z = q[4]; stickers.append(n)
func thing(k: String, p: Vector3) -> MeshInstance3D:
	var n := MeshInstance3D.new(); if k != "": n.mesh = Props.get_(k)
	n.material_override = Make.stuff(); n.position = p; add_child(n); return n
# All cells of one kind are drawn at once.
func fill(k: String, where: Array) -> void:
	if where.is_empty() and sheets.has(k): sheets[k].visible = false; return
	if not sheets.has(k): var n := MultiMeshInstance3D.new(); n.multimesh = MultiMesh.new(); n.multimesh.transform_format = MultiMesh.TRANSFORM_3D; n.multimesh.use_custom_data = true; n.multimesh.use_colors = true; n.multimesh.mesh = Props.get_(k.get_slice("|", 0)); var s := Make.stuff(); s.set_shader_parameter("spin", SPIN.get(k.get_slice("|", 0), 0.0)); n.material_override = s; add_child(n); sheets[k] = n
	sheets[k].visible = true; var m: MultiMesh = sheets[k].multimesh; m.instance_count = where.size(); for i in where.size(): m.set_instance_transform(i, Transform3D(Basis.IDENTITY, where[i])); m.set_instance_custom_data(i, Color(where[i].x * 0.35, 0, 0)); m.set_instance_color(i, Color.WHITE)
func cells() -> void:
	land.rebuild(stage); var all := {}; shaped.clear(); for k: String in sheets: all[k] = []
	for y in stage.h:
		for x in stage.w:
			var c: int = stage.at(x, y); if c == 46 or Land.KINDS.has(c) or c == 71: continue
			var k := char(c); match k:
				"r": k = "r_on" if stage.red else "r_off"
				"b": k = "b_off" if stage.red else "b_on"
				"x": k = "x_r" if stage.red else "x_b"
				"c": k = "flag1" if stage.spot.x >= x and stage.spot != stage.start else "flag0"
				"f": all["blades|%d" % (x / 24)] = all.get("blades|%d" % (x / 24), []) + [Vector3(x + 0.5, y + 0.55, 0)]
			k += "|%d" % (x / 24)       # a strip of the level at a time, so that what is far away costs nothing
			if not all.has(k): all[k] = []
			shaped[Vector2i(x, y)] = [k, all[k].size()]; all[k].append(Vector3(x + 0.5, y + 0.5, 0))
	for k: String in all: fill(k, all[k])
	grow()
# Flowers, tufts and pebbles where there is room for them.
func grow() -> void:
	var b := Make.new(); var g: Color = scene.look.grass
	match theme:
		"snow": for i in 3: b.add(Make.ball(0.16 - i * 0.03, 10), Make.at(Vector3(-0.12 + i * 0.13, 0.06, 0), Vector3(1, 0.8, 1)), Color.WHITE, 0)
		"canyon": for i in 4: b.add(Make.rod(0.03, 0.0, 0.4 + 0.1 * (i % 2), 5), Make.at(Vector3(-0.12 + i * 0.08, 0.2, 0), Vector3.ONE, Vector3(0, 0, 0.35 - i * 0.24)), g.darkened(0.12), 0)
		_: for i in 5: b.add(Make.ball(0.06, 7), Make.at(Vector3(-0.14 + i * 0.07, 0.15 + 0.05 * (i % 2), 0.02 * (i % 3)), Vector3(0.55, 3.2, 0.5), Vector3(0, 0, 0.4 - i * 0.2)), g.lightened(0.05 + 0.05 * (i % 2)), 0)
	for n: Node in tufts: n.queue_free()
	tufts.clear(); var mesh: ArrayMesh = b.done(); var strips := {}
	for y in stage.h - 1: for x in stage.w:
		if stage.at(x, y) != 35 or stage.at(x, y + 1) != 46: continue
		var r := fposmod(sin(x * 12.9898 + y * 78.233) * 43758.5453, 1.0); var c: int = x / 24; if not strips.has(c): strips[c] = []
		if r < 0.55: strips[c].append([Vector3(x + 0.2 + r, y + 1.0, -0.75 - r * 1.1), 0.7 + r * 0.9, r])
		if r < 0.22: strips[c].append([Vector3(x + 0.8 - r, y + 1.0, 0.30), 0.55 + r, r])
	for c: int in strips: if strips[c].size() > 0: tufts.append(sheet(mesh, strips[c], 0.35))
# Many of one mesh: [where, how big, own number].
func sheet(mesh: Mesh, where: Array, sway: float) -> MultiMeshInstance3D:
	var n := MultiMeshInstance3D.new(); var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_custom_data = true; m.use_colors = true; m.mesh = mesh; m.instance_count = where.size(); for i in where.size(): m.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * where[i][1]), where[i][0])); m.set_instance_custom_data(i, Color(where[i][2], 0, 0)); m.set_instance_color(i, Color.WHITE)
	var s := Make.stuff(); s.set_shader_parameter("sway", sway); n.multimesh = m; n.material_override = s; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n); return n
func step(dt: float) -> void:
	if stage == null: return
	clock += dt; shake = maxf(0.0, shake - dt * 2.6)
	if stage.dirty: stage.dirty = false; cells()
	for i in dolls.size(): dolls[i].follow(stage.pals[i], dt)
	for i in lifts.size(): lifts[i].position = Vector3(stage.lifts[i].p.x, stage.lifts[i].p.y, 0)
	for c: Vector2i in stage.bumped: nudge(c, Vector3(0, sin(clampf(stage.bumped[c] / 0.2, 0.0, 1.0) * PI) * 0.28, 0))
	for c: Vector2i in stage.crumbs: if stage.at(c.x, c.y) == 67: nudge(c, Vector3(sin(clock * 70.0 + c.x) * 0.04, -0.03, 0))
	if goal: goal.rotation.y = clock * 0.5 + (clampf(stage.since, 0.0, 1.0) * 9.0 if stage.state == "won" else 0.0)
	badges(dt); enemies(dt); fx.step(dt); look(dt); scene.step(dt, cam.position)
# What a small game hangs over somebody's head.
func badges(_dt: float) -> void:
	var on: bool = stage.rule != null and stage.rule.bomb >= 0 and stage.rule.id in ["hot", "king"] and stage.pals[stage.rule.bomb].alive(); if on and badge == null: badge = thing("", Vector3.ZERO)
	if badge: badge.visible = on
	if on: badge.mesh = Props.get_("bomb" if stage.rule.id == "hot" else "spool"); var a: Variant = stage.pals[stage.rule.bomb]; badge.position = Vector3(a.p.x, a.p.y + 1.55 + 0.05 * sin(clock * 6.0), 0.1); var big: float = 1.0 + (0.18 * absf(sin(clock * (4.0 + 26.0 / maxf(0.6, stage.rule.fuse)))) if stage.rule.id == "hot" else 0.0); badge.scale = Vector3.ONE * big; badge.rotation.y = 0.0 if stage.rule.id == "hot" else clock * 2.0
func nudge(c: Vector2i, by: Vector3) -> void: if shaped.has(c): var q: Array = shaped[c]; if q[1] < sheets[q[0]].multimesh.instance_count: sheets[q[0]].multimesh.set_instance_transform(q[1], Transform3D(Basis.IDENTITY, Vector3(c.x + 0.5, c.y + 0.5, 0) + by))
func enemies(_dt: float) -> void:
	var here := {}
	for f: Variant in stage.foes:
		here[f] = true
		if not foes.has(f):
			var k: String = {button = "o"}.get(f.kind, f.kind); var n := thing(k, Vector3.ZERO); foes[f] = n
			if f.kind == "moth": for s: int in [-1, 1]: var wing := MeshInstance3D.new(); wing.mesh = Props.get_("wing"); wing.material_override = Make.stuff(); wing.name = "wing%d" % (s + 1); n.add_child(wing)
		var n: MeshInstance3D = foes[f]; var up: float = {peg = 0.40, hop = 0.36, moth = 0.3, cushion = 0.36, roller = 0.62, iron = 0.0, yarn = 0.17, patch = 0.3, button = 0.26, cutter = 0.5}.get(f.kind, 0.3); n.position = Vector3(f.p.x, f.p.y + up, 0); n.rotation = Vector3.ZERO; n.scale = Vector3.ONE
		match f.kind:
			"peg": n.rotation = Vector3(0, f.dir * 0.75, sin(f.clock * 11.0) * 0.16)
			"hop": var s := clampf(1.0 + f.v.y * 0.02, 0.8, 1.25) if not f.ground else 1.0 - 0.16 * smoothstep(0.7, 1.1, f.clock); n.scale = Vector3(1.0 / sqrt(s), s, 1.0 / sqrt(s)); n.position.y = f.p.y + 0.36 * s; n.rotation.y = f.dir * 0.6
			"moth": n.rotation.y = f.dir * 0.5; for s: int in [-1, 1]: var wing: Node3D = n.get_node("wing%d" % (s + 1)); wing.position = Vector3(-0.02, 0.05, -0.03 * s); wing.rotation = Vector3(0, (PI if s < 0 else 0.0) + s * sin(f.clock * 24.0) * 0.85, 0)
			"cushion": n.rotation = Vector3(0, f.dir * 0.5, sin(f.clock * 6.0) * 0.07)
			"roller", "cutter": n.rotation.z = -f.p.x / 0.62
			"yarn": n.rotation.z = -f.dir * f.clock * 16.0
			"patch": n.rotation = Vector3(0, sin(f.clock * 3.0) * 0.5, 0)
			"iron": n.rotation.z = sin(f.clock * 2.0) * 0.04 if f.phase == "wait" else 0.0; n.material_override.set_shader_parameter("flash", Color(1, 1, 1, 0.7 if f.safe > 0.0 and fmod(f.safe, 0.2) < 0.1 else 0.0)); if f.phase == "stuck" and fmod(f.clock, 0.12) < _dt: fx.puff(f.p + Vector2(luck.randf_range(-1.3, 1.3), 0.2), 2, Color(1, 1, 1), 0.3, 1.0, 0.7, 2.5)
		if f.dead > 0.0:
			if f.phase == "flat": n.scale = Vector3(1.35, 0.16, 1.35); n.position.y = f.p.y + 0.08
			else: n.rotation.z = f.dead * 11.0
	for f: Variant in foes.keys(): if not here.has(f): foes[f].queue_free(); foes.erase(f)
func look(dt: float) -> void:
	var tall: float = stage.tall_view(); var far := tall * 0.5 / tan(deg_to_rad(cam.fov * 0.5)); push = push.lerp(Vector2.ZERO, 1.0 - exp(-6.0 * dt)); var s := shake * shake * 0.35; var e: Vector2 = stage.eye + push + Vector2(sin(clock * 57.0), cos(clock * 49.0)) * s
	cam.position = Vector3(e.x, e.y + far * 0.075, far); cam.look_at(Vector3(e.x, e.y, 0.0))
func cue(k: String, at: Vector2, more: Variant) -> void:
	cued_.emit(k, at, more)
	if k == "boom": fx.puff(at, 40, Color("ffb02e"), 0.4, 11.0, 0.7); fx.puff(at, 30, Color("4a4a5c"), 0.5, 6.0, 1.1, 2.0); shake = 1.2
	var g: Color = scene.look.grass.lightened(0.25)
	match k:
		"jump": fx.puff(at, 5, g, 0.16, 2.0, 0.35, 0.3, 0.0, true)
		"land": fx.puff(at, 6, g, 0.18, 3.2, 0.35, 0.4, 0.0, true)
		"turn", "wall", "hover": fx.puff(at, 5, Color("fff6e4"), 0.17, 2.0, 0.35)
		"slam": fx.puff(at, 14, g, 0.26, 6.5, 0.45, 0.6, 0.0, true); shake = maxf(shake, 0.5 * more)
		"break": fx.puff(at, 16, Color("e07a4a"), 0.24, 5.0, 0.8, 4.0, 22.0); fx.puff(at, 6, Color.WHITE, 0.26, 2.0, 0.5); shake = maxf(shake, 0.25)
		"crumble": fx.puff(at, 12, Color("d9a05b"), 0.2, 2.5, 0.8, 0.0, 20.0)
		"button": fx.puff(at, 6, Color("ffd98a"), 0.12, 3.0, 0.4)
		"gold": fx.ring(at, Color("ffc53d"), 18, 8.0); fx.puff(at, 16, Color("ffe08a"), 0.18, 4.5, 0.8, 1.0)
		"present": fx.puff(at + Vector2(0, 0.7), 14, Color("ffc53d"), 0.16, 4.0, 0.8, 4.0, 14.0); fx.puff(at + Vector2(0, 0.7), 8, Color("ff5d8f"), 0.16, 4.0, 0.8, 4.0, 14.0)
		"squash", "flip": fx.puff(at, 9, Color("fff1d6"), 0.22, 4.0, 0.4); shake = maxf(shake, 0.16)
		"puff", "yarn", "poke": fx.puff(at, 6, Color("ffa6c1"), 0.17, 2.4, 0.35)
		"pop": fx.puff(at, 22, Color.WHITE, 0.3, 6.0, 0.6); fx.ring(at, Color("ffffff"), 14, 7.0); shake = maxf(shake, 0.45)
		"ouch": fx.puff(at, 10, Color("4fc3a1"), 0.2, 4.5, 0.6, 3.0, 16.0); shake = maxf(shake, 0.35)
		"patch", "free", "head", "bonk": fx.ring(at, Color("fff1d6"), 10, 5.0)
		"half": fx.ring(at + Vector2(0, 1), Color("35c2a5"), 16, 6.0); stage.dirty = true
		"finish": for i in 5: fx.puff(at + Vector2(i - 2.0, 2.0), 14, Color(Props.TONES[1 + i]), 0.2, 7.0, 1.8, 7.0, 11.0)
		"clang": shake = 0.8; fx.puff(at, 24, Color("ffd98a"), 0.2, 9.0, 0.6)
		"switch": shake = maxf(shake, 0.3)
		"spring": push.y -= 0.2
