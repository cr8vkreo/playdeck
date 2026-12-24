extends Node3D
# The board on the table: spaces, dice, and whoever is walking.
const Make := preload("make.gd"); const Props := preload("props.gd"); const Doll := preload("doll.gd"); const Icons := preload("icons.gd"); const Fx := preload("fx.gd")
var party: Variant; var cam := Camera3D.new(); var sun := DirectionalLight3D.new(); var dolls: Array = []; var men: Array = []; var die: MeshInstance3D; var spool: MeshInstance3D; var fx := Fx.new(); var focus := Vector3.ZERO; var far := 1.0; var clock := 0.0; var spin := Vector3.ZERO; var fixed: Array = []
static func spot(i: int) -> Vector3:
	var a := TAU * i / 28.0 + 0.6; return Vector3(cos(a) * 8.8, 0.0, sin(a) * 5.0 + sin(a * 3.0) * 0.8)
func solid(k: String, p: Vector3, turn := Vector3.ZERO, s := 1.0) -> MeshInstance3D:
	var n := MeshInstance3D.new(); n.mesh = Props.get_(k); n.material_override = Make.stuff(); n.position = p; n.rotation = turn; n.scale = Vector3.ONE * s; add_child(n); fixed.append(n); return n
func _ready() -> void:
	add_child(cam); add_child(sun); add_child(fx); cam.fov = 34.0; cam.far = 200.0; sun.rotation_degrees = Vector3(-52, -35, 0); sun.shadow_enabled = true; sun.light_color = Color("fff2d8"); sun.light_energy = 0.95; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; sun.directional_shadow_max_distance = 60.0; sun.shadow_opacity = 0.7
	var b := Make.new(); b.add(Make.block(Vector3(22.0, 0.5, 14.6), 0.24, 3), Make.at(Vector3(0, -0.28, 0)), Color("5fae55"), 0); b.add(Make.block(Vector3(22.8, 0.3, 15.4), 0.14, 2), Make.at(Vector3(0, -0.45, 0)), Color("e07a4a"), 0)
	for i in 44: for s: int in [-1, 1]: b.add(Make.pill(0.035, 0.3), Make.at(Vector3(-10.75 + i * 0.5, -0.02, s * 6.95), Vector3.ONE, Vector3(0, 0, PI / 2)), Color("fff1d6"), 5)
	for i in 28: for s: int in [-1, 1]: b.add(Make.pill(0.035, 0.3), Make.at(Vector3(s * 10.65, -0.02, -6.75 + i * 0.5), Vector3.ONE, Vector3(PI / 2, 0, 0)), Color("fff1d6"), 5)
	for i in 140: var p := spot_at(i / 5.0); var q := spot_at((i + 0.55) / 5.0); if i % 5 in [1, 2, 3]: b.add(Make.block(Vector3(p.distance_to(q), 0.04, 0.12), 0.01, 1), Make.at((p + q) * 0.5 + Vector3(0, -0.01, 0), Vector3.ONE, Vector3(0, atan2(-(q.z - p.z), q.x - p.x), 0)), Color("fff1d6"), 0)
	# A pond of blue felt and a hill in the middle.
	b.add(Make.ball(1.0, 24), Make.at(Vector3(-2.6, -0.02, 0.7), Vector3(2.4, 0.06, 1.2)), Color("4fb4e8"), 0); b.add(Make.ball(1.0, 24), Make.at(Vector3(3.0, -0.1, -0.6), Vector3(2.2, 0.75, 1.3)), Color("78c25c"), 0)
	for q: Array in [[3.0, -0.6, 0.62], [4.3, 0.1, 0.4], [-4.9, -1.2, 0.0], [0.4, -2.0, 0.0], [0.2, 1.9, 0.0], [-0.9, -0.9, 0.0]]: b.add(Make.rod(0.09, 0.07, 0.6, 8), Make.at(Vector3(q[0], q[2] + 0.25, q[1])), Color("9c6b45"), 3); for r in 3: b.add(Make.rod(0.5 - r * 0.13, 0.06, 0.5, 12), Make.at(Vector3(q[0], q[2] + 0.65 + r * 0.33, q[1])), Color("3f9b4c").lightened(r * 0.1), 0)
	var m := MeshInstance3D.new(); m.mesh = b.done(); m.material_override = Make.stuff(); add_child(m)
	b = Make.new(); for i in 9: b.add(Make.block(Vector3(70, 0.6, 5.9), 0.06, 1), Make.at(Vector3((i % 3) * 3.0, -0.95, -26.0 + i * 6.0)), Color("b98352").lightened(0.05 * (i % 3)), 3)
	m = MeshInstance3D.new(); m.mesh = b.done(); m.material_override = Make.stuff(); add_child(m)
	for i in 28: solid("space" + "+-+?+-+>+?-+!+-+?+-+>+-?++-!"[i], spot(i))
	solid("pencil", Vector3(-3.0, -0.35, -9.6), Vector3(0, 0, PI / 2 + 0.06)); solid("cushion", Vector3(13.6, 0.35, -5.0), Vector3(0, -0.5, 0), 2.4); solid("G", Vector3(-14.0, 0.1, -4.6), Vector3(0, 0.4, 0), 1.3); solid("O", Vector3(13.4, -0.58, 4.4), Vector3(PI / 2, 0, 0.4), 2.6); solid("o", Vector3(-13.6, -0.58, 4.8), Vector3(PI / 2, 0, 1.0), 3.4); solid("yarn", Vector3(-12.6, 0.4, 1.0), Vector3(0.4, 0, 0.3), 5.0); solid("die", Vector3(12.9, 0.1, 0.6), Vector3(0, 0.6, 0), 1.5)
	die = solid("die", Vector3.ZERO); spool = solid("spool", Vector3.ZERO, Vector3.ZERO, 1.25)
static func spot_at(f: float) -> Vector3:
	var a := TAU * f / 28.0 + 0.6; return Vector3(cos(a) * 8.8, 0.0, sin(a) * 5.0 + sin(a * 3.0) * 0.8)
func set_party(p: Variant, looks: Array) -> void:
	party = p; for d: Node in dolls: d.queue_free()
	dolls.clear(); men.clear(); for i in p.men.size(): var d := Doll.new(); add_child(d); d.dress(looks[i]); d.scale = Vector3.ONE * 1.25; dolls.append(d); men.append(Icons.Puppet.new())
func cue(k: String, more: Variant) -> void:
	match k:
		"plus": burst(more[0], Color("ffc53d"), 10)
		"minus": if more[1] != 0: burst(more[0], Color("e5484d"), 8)
		"spool": burst(more, Color("ffe27a"), 40)
		"present": burst(more, Color("ff5d8f"), 16)
func burst(i: int, c: Color, n: int) -> void:
	var p: Vector3 = dolls[i].position
	for q in n: var a := randf() * TAU; if fx.bits.size() < fx.MOST: fx.bits.append({p = p + Vector3(0, 1.2, 0), v = Vector3(cos(a) * 3.0, randf_range(3.0, 7.0), sin(a) * 3.0), s = randf_range(0.12, 0.26), t = 0.0, l = randf_range(0.6, 1.2), c = c, g = 12.0, r = a, w = 6.0, f = true})
func step(dt: float) -> void:
	clock += dt; var busy: bool = party.state in ["roll", "rolled", "walk", "land", "offer", "bought"]
	for i in dolls.size():
		var m: Dictionary = party.men[i]; var u := clampf(m.hopped / 0.26, 0.0, 1.0); var a := spot(m.from); var b := spot(m.at); var p := a.lerp(b, u * u * (3.0 - 2.0 * u)); p.y = sin(u * PI) * 0.9 + 0.1
		# Several on one space stand in a small ring.
		if u >= 1.0 and not (i == party.now and busy):
			var same := range(party.men.size()).filter(func (o: int) -> bool: return party.men[o].at == m.at and not (o == party.now and busy)); if same.size() > 1 or busy and party.men[party.now].at == m.at: var r: float = 0.62; var w := TAU * i / 4.0 + 0.7; p += Vector3(cos(w) * r, 0, sin(w) * r)
		var q: Variant = men[i]; q.ground = u >= 1.0; q.v = Vector2(0.0, 3.0 if u < 0.5 else -3.0) if u < 1.0 else Vector2.ZERO; q.since += dt; q.squash = 1.0 - (m.hopped - 0.26) * 5.0 if u >= 1.0 and m.hopped < 0.46 else 0.0
		var win: bool = party.state == "end" and party.rank()[0] == i or party.state == "bought" and party.now == i or party.state == "prize" and i in party.prizes[0][1]; if win and q.state != "won": q.state = "won"; q.since = 0.0
		if not win: q.state = "free"
		dolls[i].follow(q, dt); var old: Vector3 = dolls[i].get_meta("at", p); p = old.lerp(p, 1.0 - exp(-16.0 * dt)) if old.distance_to(p) < 3.0 else p; dolls[i].set_meta("at", p); dolls[i].position = p + Vector3(0, absf(sin(clock * 7.0)) * 0.25 if win else 0.0, 0)
		var d := b - a; var want := atan2(d.x, d.z) if u < 1.0 else 0.0; dolls[i].rotation.y = lerp_angle(dolls[i].rotation.y, want - (0.92 if not win else 0.0), 1.0 - exp(-9.0 * dt))
	spool.position = spot(party.spool) + Vector3(0, 1.15 + 0.1 * sin(clock * 2.0), 0); spool.rotation.y = clock * 1.4; spool.visible = party.state != "bought" or party.t > 0.6
	var man: Vector3 = dolls[party.now].position; die.visible = party.state in ["roll", "rolled"]; die.position = man + Vector3(0, 2.75 + 0.08 * sin(clock * 5.0), 0)
	if party.state == "roll": spin += Vector3(7.0, 11.0, 5.0) * dt; die.basis = Basis.from_euler(spin)
	elif party.state == "rolled": var face: Vector3 = [Vector3.BACK, Vector3.UP, Vector3.RIGHT, Vector3.LEFT, Vector3.DOWN, Vector3.FORWARD][party.die - 1]; var to := Vector3(0, 0.62, 0.78); var ax := face.cross(to); var goal := Basis(ax.normalized(), face.angle_to(to)) if ax.length() > 0.01 else Basis.IDENTITY; die.basis = Basis(die.basis.get_rotation_quaternion().slerp(goal.get_rotation_quaternion(), 1.0 - exp(-14.0 * dt))); die.scale = Vector3.ONE * (1.0 + 0.3 * maxf(0.0, 1.0 - party.t * 4.0))
	var near: float = 1.0 if busy else 0.0; far = lerpf(far, near, 1.0 - exp(-3.0 * dt)); focus = focus.lerp(man if busy else Vector3(0, 0, 0.6), 1.0 - exp(-4.0 * dt)); var back := lerpf(26.0, 14.5, far); cam.position = focus + Vector3(sin(clock * 0.15) * 0.6, back * 0.78, back * 0.72); cam.look_at(focus + Vector3(0, 0.6 * far, 0)); fx.step(dt)
