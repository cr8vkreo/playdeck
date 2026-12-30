extends Node3D
# Bellbreak Roof. How to use it is written in README.txt. Everything that moves follows  clock  (seconds).
const ART := preload("stage.gdshader")
const SKY := preload("sky.gdshader")
const RAIN := preload("rain.gdshader")
const INK := preload("ink.gdshader")
const NAME := "Bellbreak Roof"

var running := true
var clock := 0.0
var strike := 0.0
var wait := 4.0
var rng := RandomNumberGenerator.new()
var mats: Array[ShaderMaterial] = []      # all that know "dim" and "strike" or "clock"
var bobbing: Array[Node3D] = []
var hanging: Array[Node3D] = []
var homes := {}

func _ready() -> void:
	rng.seed = 7
	var doc := GLTFDocument.new(); var state := GLTFState.new()
	var file: String = (get_script() as Script).resource_path.get_base_dir().path_join("stage.glb")
	if doc.append_from_buffer(FileAccess.get_file_as_bytes(file), "", state) != OK: push_error("no stage"); return
	var world: Node = doc.generate_scene(state); add_child(world)
	for m: MeshInstance3D in world.find_children("*", "MeshInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var a := cloth(ART); m.material_override = a
		if m.name in ["City", "Temple"]: a.next_pass = ShaderMaterial.new(); (a.next_pass as ShaderMaterial).shader = INK
		if m.name.begins_with("Debris"): bobbing.append(m)
		if m.name.begins_with("Lantern"): hanging.append(m)
		homes[m] = m.position
	var q := QuadMesh.new(); q.size = Vector2(190, 62)
	plate(q, cloth(SKY), Vector3(0, 16, -62)); plate(drops(260), cloth(RAIN), Vector3.ZERO)
	step(0.0)

func cloth(s: Shader) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = s; mats.append(m); return m

func plate(mesh: Mesh, m: Material, at: Vector3) -> void:
	var i := MeshInstance3D.new(); i.mesh = mesh; i.material_override = m; i.position = at
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; i.custom_aabb = AABB(Vector3(-100, -40, -30), Vector3(200, 80, 60)); add_child(i)

func drops(count: int) -> ArrayMesh:
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in count:
		s.set_color(Color(rng.randf(), rng.randf(), rng.randf()))
		for k: Vector2 in [Vector2(-1, 0), Vector2(1, 0), Vector2(1, 1), Vector2(-1, 0), Vector2(1, 1), Vector2(-1, 1)]: s.set_uv(k); s.add_vertex(Vector3(k.x, k.y, 0))
	return s.commit()

func _process(delta: float) -> void:
	if running: step(delta)

func step(delta: float) -> void:
	clock += delta; wait -= delta; strike = maxf(0.0, strike - delta * 3.2)
	if wait <= 0.0: wait = rng.randf_range(3.5, 9.0); strike = rng.randf_range(0.4, 0.9)
	for m in mats: m.set_shader_parameter("strike", strike); m.set_shader_parameter("clock", clock)
	for i in bobbing.size():
		var b := bobbing[i]
		b.position = (homes[b] as Vector3) + Vector3(0.12 * sin(clock * 0.31 + i), 0.22 * sin(clock * 0.5 + i * 1.7), 0)
		b.rotation = Vector3(0.05 * sin(clock * 0.4 + i), clock * 0.05 * (1 if i % 2 else -1), 0.07 * sin(clock * 0.37 + i * 2.0))
	for i in hanging.size(): hanging[i].rotation.z = 0.10 * sin(clock * 1.7 + i * 0.9) + 0.05 * sin(clock * 2.9 + i)

func lightning(power := 1.0) -> void: strike = maxf(strike, power)

func dim(amount: float) -> void:
	for m in mats: m.set_shader_parameter("dim", amount)
