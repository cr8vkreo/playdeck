extends Node3D
# What is on Ithrane beside body and glaive: six wings, two rings with eyes, a light between them, its shadow on the floor before it lands. Plain boxes and hoops until people/ithrane/ has the real ones:
#   wings.glb: clips folded, veil, open, beat, glide, torn for the bones Wing1L_a ... of body.glb; ring_outer.glb, ring_inner.glb: their shader value "eyelid", 0 shut, 1 wide.
const HERE := "res://people/ithrane/"; const BLEND := 0.25
const RINGS := [{file = "ring_outer", across = 3.0, eyes = 12, turns = 12.0}, {file = "ring_inner", across = 2.2, eyes = 8, turns = -18.0}]; const BAND := 0.16; const BEHIND := 0.35; const EYELID := 0.35; const FLASH := 3.0; const GLOW := 1.6
const ASH := Color("8d877c"); const EMBER := Color("ff7a2a"); const GOLD := Color("8e6b32")
# The plain wings: bone, where they grow (to the left, up, to the front, metres), length, width; for each pose [out from upright, forwards] in degrees, and round the body.
const WINGS := [["UpperChest", Vector3(0.20, 0.25, -0.28), 2.9, 0.62], ["UpperChest", Vector3(0.42, 0.30, 0.0), 1.7, 0.50], ["Spine", Vector3(0.18, 0.05, -0.24), 1.1, 0.32]]
const FOLDED := Vector3(0, -0.75, 0.62)          # where the second pair is when it is crossed before breast and face
const POSES := {
	folded = [[28, -12, 0], [-30, 4, 12], [120, -50, 0]], veil = [[28, -12, 0], [-30, 4, 12], [120, -50, 0]], open = [[72, -18, 0], [95, -25, 0], [110, -60, 0]],
	beat = [[80, 55, 0], [95, 50, 0], [100, 20, 0]], glide = [[82, -40, 0], [100, -45, 0], [115, -70, 0]], torn = [[72, -18, 0], [95, -25, 0], [110, -60, 0]]}
var who: Node3D; var plain: Array = []; var real: AnimationPlayer; var shown := ""; var halo := Node3D.new(); var rings: Array = []; var chest: BoneAttachment3D; var lid := EYELID; var lid_to := EYELID; var disc: MeshInstance3D; var light := OmniLight3D.new(); var was: Array = []; var speed := 6.0; var back_at := Vector3.ZERO

func build(w: Node3D) -> void:
	who = w; var k: Skeleton3D = who.figure.bones; chest = BoneAttachment3D.new(); k.add_child(chest); chest.bone_name = "UpperChest"; top_level = true; add_child(halo)
	if k.find_bone("Wing1L_a") >= 0 and ResourceLoader.exists(HERE + "wings.glb"): wings_of_the_artist(k)
	else: plain_wings(k)
	for r: Dictionary in RINGS: rings.append(hoop(r))
	light.omni_range = 7.0; light.light_energy = GLOW; light.light_color = EMBER; light.shadow_enabled = false; halo.add_child(light); disc = shadow(); add_child(disc); who.figure.also = tick; who.events.sign.connect(func(x: Node3D, on: bool) -> void: if x == who: lid = 1.3 if on else lid; lid_to = 1.0 if on else 0.0); again()
func again() -> void: lid = EYELID; lid_to = EYELID; wings("veil", 0.0)
func shake() -> void: speed = 14.0; wings("open", 0.1)
func wings_of_the_artist(k: Skeleton3D) -> void:
	var from: Variant = load(HERE + "wings.glb"); real = AnimationPlayer.new(); k.owner.add_child(real); real.root_node = NodePath(".."); real.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	if from is AnimationLibrary: real.add_animation_library("", from); return
	var n: Node = (from as PackedScene).instantiate(); for p: AnimationPlayer in n.find_children("*", "AnimationPlayer", true, false): for l: StringName in p.get_animation_library_list(): if not real.has_animation_library(l): real.add_animation_library(l, p.get_animation_library(l))
	n.free()
func plain_wings(k: Skeleton3D) -> void:
	for i in WINGS.size():
		for side: float in [1.0, -1.0]:
			var w: Array = WINGS[i]; var a := BoneAttachment3D.new(); k.add_child(a); a.bone_name = w[0]; var hinge := Node3D.new(); add_child(hinge); var m := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(w[3], w[2], 0.05); m.mesh = b; m.position = Vector3(0, w[2] / 2, 0)
			var p := StandardMaterial3D.new(); p.albedo_color = ASH if i != 1 else ASH.lightened(0.15); p.roughness = 0.9; m.material_override = p; hinge.add_child(m); plain.append({at = a, node = hinge, i = i, side = side, now = Vector3.ZERO, last = Vector3.ZERO})
func hoop(r: Dictionary) -> Dictionary:
	var n := Node3D.new(); halo.add_child(n); var file: String = HERE + r.file + ".glb"
	if ResourceLoader.exists(file):
		n.add_child((load(file) as PackedScene).instantiate()); var skins := []
		for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false): for i in m.get_surface_override_material_count():
			var s := m.get_active_material(i) as ShaderMaterial; if s == null: continue
			s = s.duplicate(); m.set_surface_override_material(i, s); var h: Variant = s.get_shader_parameter("heat"); skins.append([s, float(h) if h != null else 2.0])
		return {node = n, turns = r.turns, eyes = [], skins = skins}
	var m := MeshInstance3D.new(); var t := TorusMesh.new(); t.outer_radius = r.across / 2; t.inner_radius = r.across / 2 - BAND; t.rings = 48; t.ring_segments = 6; m.mesh = t; m.rotation.x = PI / 2; m.scale.y = 0.35; var p := StandardMaterial3D.new(); p.albedo_color = GOLD; p.metallic = 0.7; p.roughness = 0.45; m.material_override = p; n.add_child(m); var eyes := []; var g := StandardMaterial3D.new(); g.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; g.albedo_color = Color("ffe2a8")
	for i in int(r.eyes): var e := MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = 0.10; s.height = 0.20; s.radial_segments = 12; s.rings = 6; e.mesh = s; e.material_override = g; var at: float = TAU * i / float(r.eyes); e.position = Vector3(cos(at), sin(at), 0) * (r.across / 2 - BAND / 2); e.rotation.z = at + PI / 2; n.add_child(e); eyes.append(e)
	return {node = n, turns = r.turns, eyes = eyes, skins = []}
func shadow() -> MeshInstance3D:
	var m := MeshInstance3D.new(); var q := PlaneMesh.new(); q.size = Vector2(3.4, 3.4); m.mesh = q; var p := StandardMaterial3D.new(); p.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; p.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; var g := GradientTexture2D.new(); g.fill = GradientTexture2D.FILL_RADIAL; g.fill_from = Vector2(0.5, 0.5); g.fill_to = Vector2(0.5, 1.0); var c := Gradient.new(); c.set_color(0, Color(0, 0, 0, 0.8)); c.set_color(1, Color(0, 0, 0, 0.0)); g.gradient = c; p.albedo_texture = g; m.material_override = p; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.visible = false; return m
func wings(pose: String, blend := BLEND) -> void:
	if pose == shown: return
	shown = pose; speed = 1.0 / maxf(blend, 0.001)
	if real and real.has_animation(pose): real.play(pose, blend)

# Once a tick, before the pose is kept.
func tick(dt: float) -> void:
	var s: String = who.state; var b: String = who.blow_id
	if s == "come": wings("open" if who.t < who.ENTRANCE.lands + 0.3 else "veil", 0.25)
	elif b == "beat": wings("veil" if who.t < who.blow.windup * 0.85 else "beat", 0.45 if who.t < who.blow.windup * 0.85 else 0.07)
	elif b == "descent": wings("open" if who.t < who.blow.windup else "glide", 0.20)
	elif who.veiled() or s == "open" or s == "dead": wings("veil", 0.35)
	else: wings("open" if s == "blow" else "folded", 0.35)
	if real: real.advance(dt)
	for w: Dictionary in plain: var to: Array = POSES[shown][w.i]; w.last = w.now; w.now = w.now.lerp(Vector3(to[0], to[1], to[2]), 1.0 - exp(-dt * speed * 3.0)) if not who.figure.fresh else Vector3(to[0], to[1], to[2])
	if b == "" or not who.blow.has("sign"): lid_to = EYELID
func _process(dt: float) -> void:
	visible = who.figure.visible or who.state == "come"; halo.visible = who.figure.visible; if who.state == "away": visible = false; return
	var f := Engine.get_physics_interpolation_fraction(); var turned: Basis = who.figure.global_basis; lid = move_toward(lid, lid_to, dt / (0.05 if lid_to >= 1.0 else 0.12))
	for w: Dictionary in plain:
		var d: Array = WINGS[w.i]; var now: Vector3 = (w.last as Vector3).lerp(w.now, f); var spin := Basis(Vector3.UP, deg_to_rad(now.z) * -w.side) * Basis(Vector3.RIGHT, deg_to_rad(now.y)) * Basis(Vector3.FORWARD, deg_to_rad(now.x) * w.side); var from: Vector3 = d[1]
		w.node.global_transform = Transform3D(turned * spin, w.at.global_position + turned * Vector3(from.x * w.side, from.y, from.z) + turned * FOLDED * (clampf(-now.x / 42.0, 0.0, 1.0) if w.i == 1 else 0.0)); w.node.visible = who.figure.visible
	halo.global_transform = Transform3D(turned, chest.global_position + turned * Vector3(0, 0.25, -BEHIND - 0.15))
	var wide := clampf((lid - EYELID) / (1.0 - EYELID), 0.0, 1.0)          # the sign must be seen from 6 metres: shut = the rings go dark, open = they flash white, and their light with them
	light.light_energy = GLOW * (1.0 + (FLASH - 1.0) * wide) * clampf(lid / EYELID, 0.0, 1.0); light.light_color = EMBER.lerp(Color("ffe2a8"), wide)
	for r: Dictionary in rings:
		r.node.rotation.z += deg_to_rad(r.turns) * dt
		for e: MeshInstance3D in r.eyes: e.scale = Vector3(1.0, clampf(lid, 0.04, 1.3), 0.6)
		for s: Array in r.skins: s[0].set_shader_parameter("eyelid", clampf(lid, 0.0, 1.0)); s[0].set_shader_parameter("heat", s[1] * (lerpf(1.0, FLASH, wide) if wide > 0.0 else lerpf(0.0, 1.0, clampf(lid / EYELID, 0.0, 1.0)))); s[0].set_shader_parameter("phase", wide)
	var falls: bool = who.state == "come" and who.t < who.ENTRANCE.lands; disc.visible = falls or who.flying
	if disc.visible: disc.global_transform = Transform3D(Basis().scaled(Vector3.ONE * (smoothstep(0.0, 1.0, who.t / who.ENTRANCE.lands) if falls else smoothstep(0.45, 0.85, who.t) + 0.01)), (who.home if falls else who.goal) + Vector3.UP * 0.04)
