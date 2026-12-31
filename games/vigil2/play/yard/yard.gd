extends Node3D
# The first yard, 36 x 36 m, from plain boxes: a ledge of 1.0 m, one of 2.0 m, stairs to both, a gap of 3.0 m in the high one, a block of 3.0 m, four pillars.
# At the start stands a low stone with four marks (Stone_<who>): it calls soldier, knight, both, nobody or endless foes.
# An arena is a scene with empties Start, Foe_<kind>_<n> and, if foes are called there, Stone_<who>; ring.gd knows nothing else about it.
const SHADER := preload("yard.gdshader")
const STONE := Color("7d7a70"); const WALL := Color("66645f"); const LEDGE := Color("8f8568"); const PILLAR := Color("6f7377")
# middle x, z; size x, z; from height, to height; colour
const BOXES := [[0, 0, 36, 36, -1, 0, STONE], [0, -18.5, 38, 1, -1, 5, WALL], [0, 18.5, 38, 1, -1, 5, WALL], [-18.5, 0, 1, 36, -1, 5, WALL], [18.5, 0, 1, 36, -1, 5, WALL],
	[-8.5, -15.5, 11, 5, 0, 2, LEDGE], [5, -15.5, 10, 5, 0, 2, LEDGE], [-16, -15.5, 4, 5, 0, 3, LEDGE], [14.5, 4, 7, 8, 0, 1, LEDGE],
	[-8, -5, 1.2, 1.2, 0, 5, PILLAR], [8, -5, 1.2, 1.2, 0, 5, PILLAR], [-8, 8, 1.2, 1.2, 0, 5, PILLAR], [8, 11.5, 1.2, 1.2, 0, 5, PILLAR], [5.1, 6.5, 6.2, 0.5, 0, 0.7, PILLAR]]
# foot x, z; direction the stairs climb x, z; width; height
const STAIRS := [[13.2, -15.5, -1, 0, 3.0, 2.0], [14.5, -1.6, 0, 1, 3.0, 1.0]]
const STEP_UP := 0.2; const STEP_IN := 0.32
func _ready() -> void:
	for b: Array in BOXES: box(Vector3(b[0], (b[4] + b[5]) / 2.0, b[1]), Vector3(b[2], b[5] - b[4], b[3]), b[6], true)
	for s: Array in STAIRS:
		var n := roundi(s[5] / STEP_UP); var way := Vector3(s[2], 0, s[3]); var side := Vector3(s[3], 0, s[2]).abs(); var foot := Vector3(s[0], 0, s[1])
		for i in n: var high := (i + 1) * STEP_UP; box(foot + way * (i + 0.5) * STEP_IN + Vector3.UP * high / 2, way.abs() * STEP_IN + side * s[4] + Vector3.UP * high, LEDGE.lightened(0.08 * (i % 2)), false)
		var long := n * STEP_IN; var b := StaticBody3D.new(); add_child(b); var c := CollisionShape3D.new(); var shape := ConvexPolygonShape3D.new(); var pts := PackedVector3Array()          # a ramp to walk on
		for x: float in [-0.5, 0.5]: for q: Array in [[-STEP_IN * 0.5, 0.0], [long, 0.0], [long, s[5]], [long - STEP_IN * 0.5, s[5]]]: pts.append(foot + way * q[0] + side * x * s[4] + Vector3.UP * q[1])
		shape.points = pts; c.shape = shape; b.add_child(c)
	for m in find_children("Stone_*", "Marker3D"):
		box(m.position + Vector3(0, 0.71, -0.7), Vector3(1.0, 0.04, 0.4), LEDGE, false); var l := Label3D.new(); l.text = String(m.name).trim_prefix("Stone_"); l.font_size = 64; l.pixel_size = 0.004; l.position = m.position + Vector3(0, 0.95, -0.6); l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.outline_size = 16; m.set_meta("label", l); add_child(l)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-42, 38, 0); sun.light_color = Color("ffe9cf"); sun.light_energy = 1.25; sun.shadow_enabled = true; sun.directional_shadow_max_distance = 45; add_child(sun)
	var w := WorldEnvironment.new(); var e := Environment.new(); w.environment = e; var sky := Sky.new(); var m := ProceduralSkyMaterial.new(); m.sky_top_color = Color("5d7896"); m.sky_horizon_color = Color("b9c2c4"); m.ground_horizon_color = Color("a8a99f"); m.ground_bottom_color = Color("6d6a60"); sky.sky_material = m; sky.radiance_size = Sky.RADIANCE_SIZE_128
	e.background_mode = Environment.BG_SKY; e.sky = sky; e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.ambient_light_energy = 0.9; e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; add_child(w)
func box(at: Vector3, size: Vector3, color: Color, solid: bool) -> void:
	var i := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = size; i.mesh = b; i.position = at; var m := ShaderMaterial.new(); m.shader = SHADER; m.set_shader_parameter("color", color); i.material_override = m; add_child(i)
	if solid: var s := StaticBody3D.new(); var c := CollisionShape3D.new(); var q := BoxShape3D.new(); q.size = size; c.shape = q; s.add_child(c); i.add_child(s)
