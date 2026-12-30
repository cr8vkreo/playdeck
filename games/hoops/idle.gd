extends AnimationTree
# How they stand while nothing happens: Mixamo clips (idle.tres, an ordinary
# AnimationLibrary made for this skeleton by Godot's own importer), blended by
# this tree. It poses the skeleton; body.gd takes that pose and puts running,
# the ball and planted feet on top.
const LIB := preload("idle.tres")
const FADE := 0.30                        # seconds from one way of standing to another
const PACE := 0.08                        # nobody breathes in step: this much slower or faster
const TRUNK := ["hips", "spine", "chest", "upchest"]
const LIMBS := ["clav", "arm", "fore", "hand", "thigh", "shin", "foot", "toe"]
var skel: Skeleton3D
var kind := ""
var from := {}                            # bone: its parent, parents first
var id := {}
var turned := {}                          # how every bone is turned, he faces +z
var hip := Vector3.ZERO
var fingers := {}                         # finger bone (its number): how it is turned in the hand

func build(person, who: int) -> void:
	skel = person.skel; skel.name = "Skeleton3D"; skel.motion_scale = person.joints[0].y - person.info.ground; var chest: int = person.index.chest
	var up := skel.add_bone("upchest"); skel.set_bone_parent(up, chest); skel.set_bone_rest(up, Transform3D(Basis(), (person.joints[person.index.neck] - person.joints[chest]) * 0.4)); skel.reset_bone_pose(up)      # no skin on it: it only takes the clips' upper chest
	for k in TRUNK.size(): from[TRUNK[k]] = TRUNK[k - 1] if k > 0 else ""
	from.neck = "upchest"; from.head = "neck"
	for s: String in ["L", "R"]:
		for k in LIMBS.size(): from[LIMBS[k] + s] = "upchest" if k == 0 else "hips" if k == 4 else LIMBS[k - 1] + s
	for n: String in from: id[n] = skel.find_bone(n)
	for n: String in ["f2", "fing", "f4", "f5", "thumb"]:
		for s: String in ["L", "R", "tL", "tR"]: fingers[int(person.index[n + s])] = Quaternion.IDENTITY
	var luck := RandomNumberGenerator.new(); luck.seed = hash(person.id) + who * 7919
	var root := AnimationNodeBlendTree.new(); var which := AnimationNodeTransition.new(); var pace := AnimationNodeTimeScale.new(); which.xfade_time = FADE; root.add_node("which", which); root.add_node("pace", pace)
	var clips := {stand = "stand" if luck.randf() < 0.5 else "stand2", alert = "alert", guard = "guard"}
	for n: String in clips:
		var a := AnimationNodeAnimation.new(); a.animation = clips[n]; root.add_node(n, a); var k := which.get_input_count(); which.add_input(n); which.set_input_reset(k, false); root.connect_node("which", k, n)
	root.connect_node("pace", 0, "which"); root.connect_node("output", 0, "pace")
	add_animation_library("", LIB); tree_root = root; callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL; person.add_child(self); root_node = get_path_to(person); active = true
	set("parameters/pace/scale", 1.0 + luck.randf_range(-PACE, PACE))
	for n: String in clips: play(n, 0.0); advance(luck.randf() * LIB.get_animation(clips[n]).length + FADE)

func play(what: String, dt: float) -> void:
	if what != kind: kind = what; set("parameters/which/transition_request", what)
	advance(dt)
	for n: String in from: var q := skel.get_bone_pose_rotation(id[n]); turned[n] = turned[from[n]] * q if from[n] != "" else q
	for k: int in fingers: fingers[k] = skel.get_bone_pose_rotation(k)
	hip = skel.get_bone_pose_position(id.hips)
