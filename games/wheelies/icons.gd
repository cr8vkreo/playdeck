extends Node
# Small pictures of drivers, karts, hats and items, taken once by a camera in a room of its own.
const Make := preload("make.gd")
const Props := preload("props.gd")
const Doll := preload("doll.gd")
const Kart := preload("kart.gd")
const Items := preload("items.gd")
const COLS := 8
const ROWS := 5
const PX := 144
var box := SubViewport.new()
var where := {}
var seats: Array = []
var tex: Texture2D
func _ready() -> void:
	box.size = Vector2i(COLS * PX, ROWS * PX)
	box.own_world_3d = true
	box.transparent_bg = true
	box.msaa_3d = Viewport.MSAA_4X
	box.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(box)
	var c := Camera3D.new()
	c.projection = Camera3D.PROJECTION_ORTHOGONAL
	c.size = ROWS
	c.position = Vector3(COLS * 0.5, -ROWS * 0.5, 20)
	c.far = 60.0
	box.add_child(c)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, -30, 0)
	sun.light_energy = 0.95
	box.add_child(sun)
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_COLOR
	e.environment.background_color = Color(0, 0, 0, 0)
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color("dfe9ff")
	e.environment.ambient_light_energy = 0.55
	box.add_child(e)
	for i in 9: doll("who%d" % i, {kind = i, tone = Doll.OWN[i], hat = 0}, 0.80)
	for i in 4: seats.append(doll("seat%d" % i, {kind = i, tone = i, hat = 0}, 0.80))
	for i in 4: kart(i)
	for i in Doll.HATS.size(): doll("hat%d" % i, {kind = 5, tone = 8, hat = i}, 0.74)
	for id: String in Items.ORDER: item(id)
	where["coin"] = where.size()
	var m := mesh(Props.mesh("coin", Color("ffc53d")), where["coin"], 0.0)
	m.rotation.y = 0.25
	tex = box.get_texture()
func spot(n: int, y := -0.5) -> Vector3: return Vector3(n % COLS + 0.5, -(n / COLS) + y, 0)
func doll(key: String, look: Dictionary, size: float) -> Node3D:
	var n := where.size()
	where[key] = n
	var d := Doll.new()
	box.add_child(d)
	d.dress(look)
	d.ride(null, 0.5)
	d.rotation.y = 0.30
	d.scale = Vector3.ONE * size
	bust(d, n, size)
	return d
# Knox is tall: his head and shoulders say who he is.
func bust(d: Node3D, n: int, size: float) -> void:
	var big: bool = d.look.kind == Doll.KNOX
	d.scale = Vector3.ONE * size * (1.5 if big else 1.0)
	d.position = spot(n, -0.93) - (Vector3(0, 0.90, 0) if big else Vector3.ZERO)
	if big: for m: ShaderMaterial in d.knox.mats: m.set_shader_parameter("below", spot(n, -0.985).y)
func seat(i: int, look: Dictionary) -> void:
	seats[i].dress(look)
	bust(seats[i], where["seat%d" % i], 0.80)
	seats[i].ride(null, 0.5)
	box.render_target_update_mode = SubViewport.UPDATE_ONCE
func kart(i: int) -> void:
	var n := where.size()
	where["kart%d" % i] = n
	var k := Kart.new()
	box.add_child(k)
	k.dress({kind = 0, tone = [0, 1, 7, 4][i], hat = 0}, i)
	k.doll.visible = false
	k.shell.visible = false
	k.blob.visible = false
	k.transform = Transform3D(Basis.from_euler(Vector3(0.38, 0.75, 0)) * Basis.from_scale(Vector3.ONE * 0.40), spot(n, -0.60))
func mesh(m: Mesh, n: int, turn: float) -> MeshInstance3D:
	var a := m.get_aabb()
	var b := Basis.from_euler(Vector3(0.25 if turn != 0.0 else 0.0, turn, 0))
	var u := Transform3D(b, Vector3.ZERO) * a
	var s := 0.84 / maxf(u.size.x, u.size.y)
	var o := MeshInstance3D.new()
	o.mesh = m
	o.material_override = Make.stuff()
	o.transform = Transform3D(b.scaled(Vector3.ONE * s), spot(n) - u.get_center() * s)
	box.add_child(o)
	return o
func item(id: String) -> void:
	where[id] = where.size()
	if id == "plane":
		var o := mesh(Props.mesh(id), where[id], 0.0)
		o.transform = Transform3D(Basis.from_euler(Vector3(0.95, 2.45, 0.35)).scaled(Vector3.ONE * 0.60), spot(where[id]))
		return
	mesh(Props.mesh(id, Color("ff5d8f")), where[id], {yarn = 0.5, marbles = 0.6, plane = 2.3, needle = 1.1, gold = 0.0, wash = -0.45, fizz = -0.2, fizz3 = -0.2}.get(id, 0.0))
func rect(key: String) -> Rect2:
	var n: int = where.get(key, 0)
	return Rect2((n % COLS) * PX, (n / COLS) * PX, PX, PX)
