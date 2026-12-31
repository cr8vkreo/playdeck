extends RefCounted
# How much the picture costs: 0 low, 1 medium, 2 high. High is exactly what ring.gd and the arena set themselves. Only Godot's own settings of the window, the air and the sun, changed while it
# runs; no file is touched, and back() returns everything: the window belongs to the launcher, and the air stays in memory when the game is left.
const GRASS := "res://world/grass/grass.tscn"
const WINDOW := ["msaa_3d", "screen_space_aa", "scaling_3d_mode", "scaling_3d_scale"]; const AIR := ["ssao_enabled", "glow_enabled"]; const SUN := ["directional_shadow_max_distance"]
const STEPS := [{msaa_3d = Viewport.MSAA_DISABLED, screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA, scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR, scaling_3d_scale = 0.75, ssao_enabled = false, glow_enabled = false, directional_shadow_max_distance = 35.0, visible = false},
	{msaa_3d = Viewport.MSAA_2X, ssao_enabled = false}, {}]
var first: Array = []          # [thing, name of the setting, as it was]
func begin(ring: Node) -> void:
	keep(ring.get_viewport(), WINDOW)
	for w: WorldEnvironment in ring.arena.find_children("*", "WorldEnvironment", true, false): if w.environment: keep(w.environment, AIR)
	for s: DirectionalLight3D in ring.arena.find_children("*", "DirectionalLight3D", true, false): keep(s, SUN)
	for g: Node in ring.arena.find_children("*", "Node3D", true, false): if g.scene_file_path == GRASS: keep(g, ["visible"])
func keep(what: Object, names: Array) -> void: for n: String in names: first.append([what, n, what.get(n)])
func apply(step: int) -> void: for f: Array in first: if is_instance_valid(f[0]): var v: Variant = STEPS[step].get(f[1], f[2]); if f[0].get(f[1]) != v: f[0].set(f[1], v)
func back() -> void: apply(2)
