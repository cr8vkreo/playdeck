extends Node
# Small pictures of everything, taken once by a camera in a room of its own.
const Make := preload("make.gd"); const Props := preload("props.gd"); const Doll := preload("doll.gd"); const Tiles := preload("tiles.gd")
class Puppet:
	var p := Vector2.ZERO; var v := Vector2.ZERO; var state := "free"; var ground := true; var face := 1.0; var since := 9.0; var safe := 0.0; var power := 0; var turned := 0.0; var slide := 0; var hover := 0.0; var low := false; var squash := 0.0; var carry: Variant = null; var cool := 0.0; var stun := 0.0
const COLS := 12; const ROWS := 7; const PX := 112
var box := SubViewport.new(); var where := {}; var dolls: Array = []; var tex: Texture2D
func _ready() -> void:
	box.size = Vector2i(COLS * PX, ROWS * PX); box.own_world_3d = true; box.transparent_bg = true; box.msaa_3d = Viewport.MSAA_4X; box.render_target_update_mode = SubViewport.UPDATE_ONCE; add_child(box)
	var c := Camera3D.new(); c.projection = Camera3D.PROJECTION_ORTHOGONAL; c.size = ROWS; c.position = Vector3(COLS * 0.5, -ROWS * 0.5, 20); c.far = 60.0; box.add_child(c); var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-42, -30, 0); sun.light_energy = 1.0; box.add_child(sun)
	var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color(0, 0, 0, 0); e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color("dfe9ff"); e.environment.ambient_light_energy = 0.5; box.add_child(e)
	for k: String in Tiles.ALL: put(k, of(k), 0.36 if not k in ["3", "o", "f"] else 0.2)
	for i in Tiles.STICKERS.size(): put("st%d" % i, Props.sticker(i, [2, 1, 1, 5, 2, 2, 4, 2, 7, 5, 2, 3, 4, 6, 8, 8][i]), 0.0)
	put("bomb", Props.get_("bomb"), 0.0); put("star", Props.sticker(0, 2), 0.0)
	put("yarn_", Props.get_("yarn"), 0.0); put("spool", Props.get_("spool"), 0.3)
	for i in 4 + Doll.KINDS.size() + Doll.HATS.size():
		var n := where.size(); var d := Doll.new(); box.add_child(d); var l := {kind = 0, tone = 9, hat = 0}
		if i >= 4 and i < 8: l = {kind = i - 4, tone = [0, 1, 2, 3][i - 4], hat = 0}
		elif i >= 8: l = {kind = 2, tone = 8, hat = i - 8}
		where["seat%d" % i if i < 4 else "kind%d" % (i - 4) if i < 8 else "hat%d" % (i - 8)] = n; dolls.append(d); set_doll(i, l, n)
	tex = box.get_texture()
func set_doll(i: int, l: Dictionary, n: int) -> void:
	var d: Node3D = dolls[i]; d.dress(l); var p := Puppet.new(); d.follow(p, 0.5); d.hips.rotation.y = 0.35; d.scale = Vector3.ONE * (0.82 if i < 8 else 0.76); d.position = Vector3(n % COLS + 0.5, -(n / COLS) - 0.92, 0)
func seat(i: int, l: Dictionary) -> void: if i < dolls.size(): set_doll(i, l, where["seat%d" % i]); box.render_target_update_mode = SubViewport.UPDATE_ONCE
static func of(k: String) -> Mesh:
	match k:
		"#", "=", "w":
			if not Props.kept.has("i" + k):
				var b := Make.new(); b.add(Make.block(Vector3(0.96, 0.96, 0.96), 0.14, 3), Transform3D.IDENTITY, {"#": Color("9a6646"), "=": Color("d9a970"), "w": Color("b9824f")}[k], 0 if k == "#" else 3); if k == "#": b.add(Make.block(Vector3(1.0, 0.3, 1.0), 0.12, 3), Make.at(Vector3(0, 0.36, 0)), Color("6cc04a"), 0)
				Props.kept["i" + k] = b.done()
			return Props.kept["i" + k]
	return Props.get_({"r": "r_on", "b": "b_on", "x": "x_r", "H": "slide_h", "V": "slide_v", "c": "flag1", "P": "start", "1": "peg", "2": "hop", "3": "moth", "4": "cushion", "5": "roller", "I": "iron"}.get(k, k))
func put(key: String, mesh: Mesh, turn: float) -> void:
	var n := where.size(); where[key] = n; var a := mesh.get_aabb(); var u := Transform3D(Basis.from_euler(Vector3(0.22 if turn > 0.0 else 0.0, -turn, 0)), Vector3.ZERO) * a; var s := 0.86 / maxf(maxf(u.size.x, u.size.y), 0.3); var m := MeshInstance3D.new(); m.mesh = mesh; m.material_override = Make.stuff(); box.add_child(m); var b := Basis.from_euler(Vector3(0.22 if turn > 0.0 else 0.0, -turn, 0)).scaled(Vector3.ONE * s); m.transform = Transform3D(b, Vector3(n % COLS + 0.5, -(n / COLS) - 0.5, 0) - b * a.get_center())
func rect(key: String) -> Rect2:
	var n: int = where.get(key, 0); return Rect2((n % COLS) * PX, (n / COLS) * PX, PX, PX)
