extends RefCounted
# Godot's AnimationTree for one human, put together here because every figure needs its own copy. Advanced by hand once a tick (figure.gd).
#   kit k or l: legs (BlendSpace2D: metres a second to the left and to the front) > pace > carry (Blend2: at speed the arms carry the weapon) > guard (Blend2, arms only)
#   > whole (Transition: kit k, kit l or one of three single clips) > over (Blend2, arms only: a blow in the air, changing weapons, drawing the bow; one of two single clips) > out
# Two kits, so that another weapon is blended in: the one not seen gets the new clips. Three places for single clips, for the same reason.
const SINGLES := ["a", "b", "c"]; const KITS := ["k", "l"]; const UPPER := ["u", "v"]
# Where a walking clip stands in the blend space: its own speed, measured from its hips (anim/MEASURED.md). So feet do not slide and nothing is stretched.
const LEGS := {          # <weapon>_aim: with the bow raised
	bow = {idle = Vector2(0, 0), walk = Vector2(0, 1.11), walk_back = Vector2(0, -0.91), walk_left = Vector2(1.43, 0), walk_right = Vector2(-1.53, 0), run = Vector2(0, 3.48), run_back = Vector2(0, -2.78), run_left = Vector2(3.09, 0), run_right = Vector2(-3.11, 0), sprint = Vector2(0, 5.65)},
	bow_aim = {aim = Vector2(0, 0), aim_walk = Vector2(0, 1.11), aim_back = Vector2(0, -0.91), aim_left = Vector2(1.43, 0), aim_right = Vector2(-1.41, 0)},
	great = {idle = Vector2(0, 0), walk = Vector2(0, 1.11), walk_back = Vector2(0, -1.03), walk_left = Vector2(1.18, 0), walk_right = Vector2(-1.27, 0), run = Vector2(0, 4.37), run_back = Vector2(0, -2.64), run_left = Vector2(2.40, 0), run_right = Vector2(-3.16, 0), sprint = Vector2(0, 5.65)},
	ithrane = {idle = Vector2(0, 0), walk = Vector2(0, 1.11), walk_back = Vector2(0, -1.03), walk_left = Vector2(1.18, 0), walk_right = Vector2(-1.27, 0), run = Vector2(0, 4.37), run_back = Vector2(0, -2.64), run_left = Vector2(2.40, 0), run_right = Vector2(-3.16, 0)},          # the great sword's, without a sprint
	base = {idle = Vector2(0, 0), walk = Vector2(0, 1.05), walk_back = Vector2(0, -0.95), walk_left = Vector2(0.97, 0), walk_right = Vector2(-1.09, 0), run = Vector2(0, 3.93), run_back = Vector2(0, -3.25), run_left = Vector2(3.51, 0), run_right = Vector2(-3.95, 0), sprint = Vector2(0, 5.65)}}
const CARRY := {bow = ["run", 3.6, 5.2], great = ["run", 4.36, 4.6], ithrane = ["run", 4.36, 4.6], base = ["run_arms", 1.6, 3.0]}          # whose arms, from which speed on
const ARMS := ["Spine", "Chest", "UpperChest", "Neck", "Head", "Shoulder", "UpperArm", "LowerArm", "Hand", "Thumb", "Index", "Middle", "Ring", "Little"]

static func full(player: AnimationPlayer, lib: String, clip: String) -> String:          # the weapon's own clip wins over the common one
	for n: String in [lib + "/" + clip, "base/" + clip]: if player.has_animation(n): return n
	return ""
static func own(table: Dictionary, lib: String) -> Variant: return table.get(lib, table.base)
static func make(player: AnimationPlayer, lib: String, skeleton: Skeleton3D, path: String) -> AnimationNodeBlendTree:
	var root := AnimationNodeBlendTree.new(); var arms := []
	for i in skeleton.get_bone_count(): if ARMS.any(func(a: String) -> bool: return a in skeleton.get_bone_name(i)): arms.append(NodePath(path + ":" + skeleton.get_bone_name(i)))
	var whole := AnimationNodeTransition.new(); whole.input_count = KITS.size() + SINGLES.size(); root.add_node("whole", whole); var idle := full(player, lib, "idle")
	for i in KITS.size():
		var k: String = KITS[i]; var space := AnimationNodeBlendSpace2D.new(); space.min_space = Vector2(-5, -5); space.max_space = Vector2(5, 7); space.sync_mode = AnimationNodeBlendSpace2D.SYNC_MODE_CYCLIC_MUTABLE
		root.add_node(k + "_legs", space); root.add_node(k + "_pace", AnimationNodeTimeScale.new()); root.add_node(k + "_carry_clip", leaf(idle)); root.add_node(k + "_carry", layer(arms)); root.add_node(k + "_guard_clip", leaf(idle)); root.add_node(k + "_guard", layer(arms))
		root.connect_node(k + "_pace", 0, k + "_legs"); root.connect_node(k + "_carry", 0, k + "_pace"); root.connect_node(k + "_carry", 1, k + "_carry_clip"); root.connect_node(k + "_guard", 0, k + "_carry"); root.connect_node(k + "_guard", 1, k + "_guard_clip")
		whole.set("input_%d/name" % i, k); whole.set_input_reset(i, false); root.connect_node("whole", i, k + "_guard"); wear(root, player, lib, k)
	for i in SINGLES.size():
		var n: String = SINGLES[i]; var at := KITS.size() + i; whole.set("input_%d/name" % at, n); whole.set_input_reset(at, false)
		root.add_node(n + "_clip", leaf(idle)); root.add_node(n, AnimationNodeTimeSeek.new()); root.connect_node(n, 0, n + "_clip"); root.connect_node("whole", at, n)
	var arm := AnimationNodeTransition.new(); arm.input_count = 2; root.add_node("arms", arm)
	for i in 2: var n: String = UPPER[i]; arm.set("input_%d/name" % i, n); arm.set_input_reset(i, false); root.add_node(n + "_clip", leaf(idle)); root.add_node(n, AnimationNodeTimeSeek.new()); root.connect_node(n, 0, n + "_clip"); root.connect_node("arms", i, n)
	root.add_node("over", layer(arms)); root.connect_node("over", 0, "whole"); root.connect_node("over", 1, "arms"); root.connect_node("output", 0, "over")
	return root
# Gives one kit the clips of a weapon.
static func wear(root: AnimationNodeBlendTree, player: AnimationPlayer, lib: String, kit: String, set_ := "") -> void:
	var space := root.get_node(kit + "_legs") as AnimationNodeBlendSpace2D; var speeds: Dictionary = own(LEGS, set_ if set_ != "" else lib)
	while space.get_blend_point_count() > 0: space.remove_blend_point(0)
	for k: String in speeds: space.add_blend_point(leaf(full(player, lib, k)), speeds[k], -1, k)
	(root.get_node(kit + "_carry_clip") as AnimationNodeAnimation).animation = full(player, lib, own(CARRY, lib)[0]); (root.get_node(kit + "_guard_clip") as AnimationNodeAnimation).animation = full(player, lib, "guard" if full(player, lib, "guard") != "" else "idle")
static func leaf(clip: String) -> AnimationNodeAnimation: var a := AnimationNodeAnimation.new(); a.animation = clip; return a
static func layer(paths: Array) -> AnimationNodeBlend2:
	var b := AnimationNodeBlend2.new(); b.filter_enabled = true
	for p: NodePath in paths: b.set_filter_path(p, true)
	return b
