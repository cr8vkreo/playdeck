extends RefCounted
# A plain man until people/<name>/body.glb is there: own proportions, own simple shapes, Godot's humanoid skeleton with all fingers. One mesh, one skin.
const CLOTH := Color("2f4a73"); const MAIL := Color("70757c"); const STEEL := Color("aab0b8"); const SKIN := Color("c79c7c"); const LEATHER := Color("4e3a2a"); const DARK := Color("33302e"); const HAIR := Color("3a2a1e"); const WOOD := Color("9c7a4c"); const STRAW := Color("c9ac62")
const AT := {Hips = [0, 1.02, 0], Spine = [0, 0.10, 0], Chest = [0, 0.10, 0], UpperChest = [0, 0.11, 0], Neck = [0, 0.16, -0.01], Head = [0, 0.09, 0.01],
	Shoulder = [0.045, 0.105, 0], UpperArm = [0.125, 0, -0.015], LowerArm = [0.285, 0, 0], Hand = [0.265, 0, 0], UpperLeg = [0.092, -0.05, 0], LowerLeg = [0, -0.44, 0], Foot = [0, -0.445, 0], Toes = [0, -0.075, 0.14]}
const SIDES := 10

static func make(tall: float, look: String) -> Node3D:
	var top := Node3D.new(); var k := Skeleton3D.new(); top.add_child(k); var p := SkeletonProfileHumanoid.new(); var size := tall / 1.8; var world := {}
	for i in p.bone_size: k.add_bone(p.get_bone_name(i))
	for i in p.bone_size:
		var n := String(p.get_bone_name(i)); var up := p.get_bone_parent(i); if up != &"": k.set_bone_parent(i, k.find_bone(up))
		var side := -1.0 if n.begins_with("Right") else 1.0; var plain := n.trim_prefix("Left").trim_prefix("Right"); var turned := p.get_reference_pose(i).basis; var at := p.get_reference_pose(i).origin
		var base: Transform3D = world.get(String(up), Transform3D())
		if AT.has(plain): var a: Array = AT[plain]; at = base.basis.inverse() * (Vector3(a[0] * side, a[1], a[2]) * size)
		else: at *= 0.85 * size
		var rest := Transform3D(turned, at); k.set_bone_rest(i, rest); world[n] = base * rest
	k.reset_bone_poses(); var t := SurfaceTool.new(); t.begin(Mesh.PRIMITIVE_TRIANGLES); var man := look != "straw"; var high := look == "ithrane"; var bronze := Color("2a2420"); var tint: Color = {ithrane = bronze, soldier = Color("7a3b30"), knight = Color("2f5a55")}.get(look, CLOTH); var c := {trunk = tint if man else STRAW, chest = bronze.lightened(0.12) if high else STEEL if man else STRAW, arm = (tint.darkened(0.2) if look in ["soldier", "knight", "ithrane"] else MAIL) if man else STRAW, skin = Color("cfc8ba") if high else SKIN if man else WOOD, leg = DARK if man else WOOD, boot = bronze if high else LEATHER}
	var put := func(bone: String, a: Vector3, b: Vector3, r1: float, r2: float, flat: float, color: Color) -> void: limb(t, k.find_bone(bone), world[bone].origin + a * size, world[bone].origin + b * size, r1 * size, r2 * size, flat, color)
	put.call("Hips", Vector3(0, -0.06, 0), Vector3(0, 0.09, 0), 0.150, 0.130, 0.72, c.leg); put.call("Spine", Vector3(0, 0.0, 0), Vector3(0, 0.12, 0), 0.140, 0.150, 0.72, c.trunk)
	put.call("Chest", Vector3(0, 0.03, 0), Vector3(0, 0.12, 0), 0.165, 0.178, 0.72, c.chest); put.call("UpperChest", Vector3(0, 0, 0), Vector3(0, 0.11, 0), 0.175, 0.14, 0.68, c.chest)
	put.call("Neck", Vector3(0, -0.02, 0), Vector3(0, 0.09, 0.01), 0.058, 0.052, 1.0, c.skin); put.call("Head", Vector3(0, 0.06, 0.015), Vector3(0, 0.15, 0.01), 0.085, 0.098, 1.12, c.skin)
	if high: for i in 6: var x := (i - 2.5) * 0.045; put.call("Head", Vector3(x, 0.17, 0.02), Vector3(x * 2.2, 0.44 + 0.07 * (i % 2), -0.03), 0.020, 0.006, 1.0, bronze)          # a crown of horns
	elif man: put.call("Head", Vector3(0, 0.12, -0.045), Vector3(0, 0.20, -0.028), 0.086, 0.090, 1.0, HAIR)
	if look in ["soldier", "knight"]: put.call("Head", Vector3(0, 0.12, 0.0), Vector3(0, 0.19, -0.01), 0.112, 0.105, 1.05, STEEL.darkened(0.25))
	put.call("Head", Vector3(0, 0.085, 0.10), Vector3(0, 0.12, 0.10), 0.018, 0.012, 1.3, c.skin)
	for s: String in ["Left", "Right"]:
		var x := 1.0 if s == "Left" else -1.0
		put.call(s + "Shoulder", Vector3(0.05 * x, 0, 0), Vector3(0.12 * x, -0.005, -0.01), 0.07, 0.085, 1.0, c.chest); put.call(s + "UpperArm", Vector3(0.0, 0, 0), Vector3(0.27 * x, 0, 0), 0.066, 0.05, 1.0, c.arm)
		put.call(s + "LowerArm", Vector3(0.0, 0, 0), Vector3(0.20 * x, 0, 0), 0.05, 0.046, 1.0, c.boot if man else c.arm); put.call(s + "Hand", Vector3(0.0, 0, 0), Vector3(0.085 * x, -0.004, 0.0), 0.034, 0.042, 1.0, c.skin)
		for f: String in ["Thumb", "Index", "Middle", "Ring", "Little"]:
			var joints := ["Metacarpal", "Proximal", "Distal"] if f == "Thumb" else ["Proximal", "Intermediate", "Distal"]
			for j in 3:
				var from: Vector3 = world[s + f + joints[j]].origin; var to: Vector3 = world[s + f + joints[j + 1]].origin if j < 2 else from + (from - world[s + f + joints[1]].origin) * 0.9
				limb(t, k.find_bone(s + f + joints[j]), from, to, 0.012 * size, 0.011 * size, 1.0, c.skin, 5)
		put.call(s + "UpperLeg", Vector3(0, -0.02, 0), Vector3(0, -0.42, 0), 0.092, 0.062, 1.0, c.leg); put.call(s + "LowerLeg", Vector3(0, 0, 0), Vector3(0, -0.24, -0.01), 0.062, 0.062, 1.0, c.boot); put.call(s + "LowerLeg", Vector3(0, -0.24, -0.01), Vector3(0, -0.42, 0), 0.062, 0.046, 1.0, c.boot)
		put.call(s + "Foot", Vector3(0, -0.045, -0.03), Vector3(0, -0.05, 0.12), 0.042, 0.042, 1.0, c.boot); put.call(s + "Toes", Vector3(0, 0.022, 0), Vector3(0, 0.02, 0.06), 0.042, 0.036, 1.0, c.boot)
	t.index(); var m := MeshInstance3D.new(); m.mesh = t.commit(); k.add_child(m); m.skin = k.create_skin_from_rest_transforms(); m.skeleton = NodePath("..")
	var paint := StandardMaterial3D.new(); paint.vertex_color_use_as_albedo = true; paint.vertex_color_is_srgb = true; paint.roughness = 0.8; m.material_override = paint; m.extra_cull_margin = 2.0; return top
# A round limb from a to b, thicker or thinner, with round ends. flat: how deep it is compared with its width.
static func limb(t: SurfaceTool, bone: int, a: Vector3, b: Vector3, r1: float, r2: float, flat: float, color: Color, sides := SIDES) -> void:
	var y := (b - a).normalized(); var x := (Vector3.RIGHT if absf(y.x) < 0.7 else Vector3.UP).slide(y).normalized(); var z := x.cross(y); var rings := []
	for i in 4: var q := (i / 3.0) * PI / 2; rings.append([a - y * r1 * cos(q) * 0.7, r1 * sin(q), -cos(q), sin(q)])
	for i in 4: var q := (1.0 - i / 3.0) * PI / 2; rings.append([b + y * r2 * cos(q) * 0.7, r2 * sin(q), cos(q), sin(q)])
	var spot := func(i: int, j: int) -> void:
		var r: Array = rings[i]; var q := TAU * j / sides; var out := x * cos(q) + z * sin(q) * flat; t.set_bones(PackedInt32Array([bone, 0, 0, 0])); t.set_weights(PackedFloat32Array([1, 0, 0, 0])); t.set_color(color); t.set_normal((out * r[3] + y * r[2]).normalized()); t.add_vertex(r[0] + out * r[1])
	for i in rings.size() - 1:
		for j in sides: for c: Array in [[i, j], [i + 1, j + 1], [i + 1, j], [i, j], [i, j + 1], [i + 1, j + 1]]: spot.call(c[0], c[1])
