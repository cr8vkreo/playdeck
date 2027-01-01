extends Node3D
# How a fighter looks: body, weapon, AnimationTree and the modifiers of the skeleton. The rules (fighter.gd) say what and when, once a tick; between two
# ticks every picture shows a place in between, so it is smooth at 144 pictures a second and the rules do not know about it.
const Tree_ := preload("tree.gd")
const Puppet := preload("plain/puppet.gd")
const PlainArms := preload("plain/arms.gd")
const Between := preload("bones/between.gd")
const Flinch := preload("bones/flinch.gd")
const Feet := preload("bones/feet.gd")
const Keep := preload("bones/keep.gd")
const Aim := preload("bones/aim.gd")
const Cord := preload("bones/string.gd")
# The grip in the right hand: where the middle of the grip is, where the blade points, where its edge is. Measured, anim/MEASURED.md.
const PALM := Vector3(0.0, 0.085, 0.03); const BLADE := Vector3(0.86, 0.5, -0.05); const EDGE := Vector3(-0.35, 0.55, -0.76)
const BOW_UP := Vector3(-0.94, 0.14, -0.30); const BOW_AHEAD := Vector3(0.26, 0.93, -0.26)          # the bow in the left hand: its upper limb, where it shoots
const DRAW := {nocked = 0.60, full = 1.03, loose = 0.17, again = 0.22, fast = 1.35}          # seconds of the clips draw and loose; after the loosing the next arrow comes; speed of that
const MOUTH := Vector3(0.08, 0.02, 0.17)          # the wrist, seen from the bone of the head, when he drinks
const TO_MOUTH := Quaternion(-0.732924, 0.487606, 0.468909, -0.072026)          # and how the hand is turned then
const SLIP := 0.10          # metres the left hand may slide up the grip when the arm is too short
const RATE := {small = 1.6, large = 1.25, down = 1.25, rise = 1.95, dead = 1.35, open = 1.0}
const LEAN := 7.0; const LOOK := {chest = 25.0, head = 60.0}
const BACK := {blow = 0.20, roll = 0.14, air = 0.10, land = 0.18, hurt = 0.20, rise = 0.25, open = 0.45, away = 0.0}          # seconds until he walks or stands again
const ONE_HAND := ["roll", "backstep", "down", "rise", "small", "large", "open", "death", "change"]
static var libs := {}

var who: Node3D; var body: Node3D; var bones: Skeleton3D; var player := AnimationPlayer.new(); var tree := AnimationTree.new(); var graph: AnimationNodeBlendTree
var kit := "k"; var lib := "base"; var hold: BoneAttachment3D; var arm: Node3D; var mount: Transform3D; var in_body: Transform3D; var grip := []          # weapon; hand to weapon; body to skeleton; [Base, Tip] on the weapon
var between: Between; var flinch: Flinch; var feet: Feet; var aim: Aim; var cord: Cord; var tip := Vector3.INF; var set_now := ""; var set_t := 9.0; var pins := {}; var chest: LookAtModifier3D; var head: LookAtModifier3D; var hand_ik: TwoBoneIK3D; var hand_at := Marker3D.new(); var elbow := Marker3D.new(); var eyes := Marker3D.new()
var slots := [{}, {}, {}]; var slot := -1; var upper := {}; var uppers := [{}, {}]; var up_slot := 0; var shown := "k"; var over := 0.0; var was_state := "ground"; var place_now := Vector2.ZERO; var hand_much := 1.0; var slip := 0.0; var lifted := 0.0; var drank := false; var short := 0.0          # the flask hand; metres that are missing to the grip even so
var last := Transform3D(); var now := Transform3D(); var lean := Vector2.ZERO; var lean_last := Vector2.ZERO; var yaw_last := 0.0; var pace_last := 0.0; var tremble := 0.0; var tremble_way := Vector3.RIGHT; var guard := 0.0; var fresh := true; var sunk := 0.0          # metres into the ground, a body that goes away
var flask: Node3D; var ids := {}; var also := Callable()          # also: what else is moved with each tick before the pose is kept (wings)

func build(who_: Node3D) -> void:
	who = who_; top_level = true; var file := "res://people/%s/body.glb" % who.body
	body = (load(file) as PackedScene).instantiate() if who.body != "" and ResourceLoader.exists(file) else Puppet.make(who.tall, who.body); add_child(body)
	bones = body.find_children("*", "Skeleton3D", true, false)[0]; bones.name = "GeneralSkeleton"; bones.owner = body; bones.unique_name_in_owner = true
	for b: String in ["Hips", "Neck", "Head", "RightHand", "LeftHand", "LeftUpperLeg", "RightUpperLeg", "LeftLowerLeg", "RightLowerLeg", "LeftFoot", "RightFoot", "LeftToes", "RightToes", "LeftLowerArm", "RightLowerArm", "LeftUpperArm", "RightUpperArm", "Spine", "Chest", "UpperChest"]:
		ids[b] = bones.find_bone(b); if ids[b] < 0: push_warning("SKELETON: %s has no bone %s" % [who.body, b])
	bones.motion_scale = bones.get_bone_global_rest(ids.Hips).origin.y; var up: Node3D = bones
	while up != body: in_body = up.transform * in_body; up = up.get_parent()
	in_body = body.transform * in_body
	for old in body.find_children("*", "AnimationPlayer", true, false): old.queue_free()
	arms(); animation(); modifiers(); now = Transform3D(Basis(Vector3.UP, who.yaw), who.position); last = now; transform = now; yaw_last = who.yaw
func arms() -> void:
	if hold == null: hold = BoneAttachment3D.new(); bones.add_child(hold)
	hold.bone_name = "LeftHand" if who.table().get("hand", "") == "left" else "RightHand"
	if arm: arm.queue_free(); arm = null
	grip = []; lib = who.table().get("library", "base")
	if who.weapon == "": return
	var w: Dictionary = who.table(); arm = (load(w.scene) as PackedScene).instantiate() if ResourceLoader.exists(w.scene) else PlainArms.make(w.plain)
	var y := BLADE.normalized(); var x := (EDGE - y * EDGE.dot(y)).normalized()
	if hold.bone_name == "LeftHand": var z := BOW_AHEAD.normalized(); y = (BOW_UP - z * BOW_UP.dot(z)).normalized(); x = y.cross(z)
	mount = Transform3D(Basis(x, y, x.cross(y)), PALM * (who.tall / 1.8))
	mount = mount.scaled_local(Vector3.ONE * (who.tall / 1.8)); hold.add_child(arm); arm.transform = mount          # a larger man, a larger weapon
	if cord: cord.gone(); tip = Vector3.INF
	if who.bow.has() and cord: cord.build(self)
	for n: String in ["Base", "Tip", "Grip2"]: var e := arm.find_child(n, true, false) as Node3D; grip.append(place_in(e, arm) if e else Vector3.UP * {Base = 0.2, Tip = 1.4, Grip2 = -0.2}[n])
func bottle() -> Node3D:          # plain: glass and a cork, in the left hand
	var a := BoneAttachment3D.new(); bones.add_child(a); a.bone_name = "LeftHand"; var n := Node3D.new(); a.add_child(n); n.position = PALM + Vector3(0, 0, 0.02); for p: Array in [[0.034, 0.10, 0.0, Color("c8642a")], [0.014, 0.05, 0.07, Color("6b4a2c")]]: var m := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = p[0]; c.bottom_radius = p[0]; c.height = p[1]; c.radial_segments = 12; m.mesh = c; m.position = Vector3(p[2], 0, 0); m.rotation.z = -PI / 2; var q := StandardMaterial3D.new(); q.albedo_color = p[3]; q.roughness = 0.25; m.material_override = q; n.add_child(m)
	return a
func place_in(n: Node3D, top: Node3D) -> Vector3:
	var t := n.transform; var up := n.get_parent() as Node3D
	while up and up != top: t = up.transform * t; up = up.get_parent() as Node3D
	return t.origin
func animation() -> void:
	body.add_child(player); player.root_node = NodePath(".."); library("base"); library(lib)
	graph = Tree_.make(player, lib, bones, "%GeneralSkeleton"); body.add_child(tree); tree.root_node = NodePath(".."); tree.anim_player = tree.get_path_to(player); tree.tree_root = graph
	tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL; tree.active = true
func library(l: String) -> void:
	if player.has_animation_library(l): return
	if not libs.has(l): libs[l] = load("res://anim/%s.res" % l)
	player.add_animation_library(l, libs[l])
func stand(set_: String, blend: float) -> void:          # other clips for the same legs: the bow raised or not
	if set_ == set_now or set_t < blend: return
	set_t = 0.0; set_now = set_; var old := kit; kit = "l" if kit == "k" else "k"; Tree_.wear(graph, player, lib, kit, set_)
	if shown == old: shown = ""; change(kit, blend)
func rearm() -> void:          # another weapon in the hand: new clips for the kit that is not seen, then over to it
	arms(); library(lib); set_now = lib; set_t = 0.0; var old := kit; kit = "l" if kit == "k" else "k"; Tree_.wear(graph, player, lib, kit)
	if shown == old: shown = ""; change(kit, 0.25)
func modifiers() -> void:          # they run after the animation, from top to bottom, once in every picture
	between = Between.new(); bones.add_child(between); flinch = Flinch.new(); bones.add_child(flinch)
	for m: Marker3D in [eyes, hand_at, elbow]: m.top_level = true; add_child(m)
	aim = Aim.new(); bones.add_child(aim); aim.build(bones)
	chest = look("UpperChest", LOOK.chest); head = look("Head", LOOK.head)
	if who.weapon != "":
		hand_ik = TwoBoneIK3D.new(); hand_ik.name = "HandIK"; bones.add_child(hand_ik); hand_ik.setting_count = 1; limb(hand_ik, 0, "LeftUpperArm", "LeftLowerArm", "LeftHand", hand_at, elbow)
		var k := Keep.new(); k.watch(hand_ik, [ids.LeftHand]); bones.add_child(k); bones.move_child(k, hand_ik.get_index()); k.reach = reach_grip; var k2 := Keep.new(); k2.partner = k; bones.add_child(k2)
	feet = Feet.new(); feet.build(self); bones.add_child(feet); feet.after()
	if who.weapon != "": cord = Cord.new(); bones.add_child(cord); if who.bow.has(): cord.build(self)
func look(bone: String, most: float) -> LookAtModifier3D:
	var l := LookAtModifier3D.new(); l.name = "Look" + bone; bones.add_child(l); l.bone_name = bone; l.forward_axis = SkeletonModifier3D.BONE_AXIS_PLUS_Z; l.primary_rotation_axis = Vector3.AXIS_Y; l.use_secondary_rotation = bone == "Head"
	l.target_node = l.get_path_to(eyes); l.use_angle_limitation = true; l.symmetry_limitation = true; l.primary_limit_angle = deg_to_rad(most * 2); l.secondary_limit_angle = deg_to_rad(50); l.duration = 0.25; l.influence = 0.0; return l
static func limb(ik: TwoBoneIK3D, i: int, root: String, middle: String, end: String, target: Node3D, pole: Node3D) -> void:
	ik.set_root_bone_name(i, root); ik.set_middle_bone_name(i, middle); ik.set_end_bone_name(i, end); ik.set_target_node(i, ik.get_path_to(target)); ik.set_pole_node(i, ik.get_path_to(pole)); ik.set_pole_direction(i, SkeletonModifier3D.SECONDARY_DIRECTION_MINUS_Z)          # the front of a shin and the outside of an elbow are -Z in the humanoid profile

# ---- What the rules ask for
func line(clip: String) -> PackedFloat32Array:
	var n := name_of(clip); return player.get_animation(n).get_meta("way", PackedFloat32Array()) if n != "" else PackedFloat32Array()
func name_of(clip: String) -> String: return Tree_.full(player, lib, clip)
func begin(clip: String, blend: float, only_arms := false) -> void:
	var n := name_of(clip)
	if n == "": push_warning("CLIP: none for " + clip); return
	var s := {clip = clip, at = 0.0, rate = 1.0, long = player.get_animation(n).length}
	if only_arms:          # the two take turns, so that one goes over into the other
		var from: String = upper.get("clip", ""); up_slot = 1 - up_slot; upper = s; uppers[up_slot] = s; (graph.get_node(Tree_.UPPER[up_slot] + "_clip") as AnimationNodeAnimation).animation = n; (graph.get_node("arms") as AnimationNodeTransition).xfade_time = 0.12 if over > 0.05 and from != "" else 0.0; tree.set("parameters/arms/transition_request", Tree_.UPPER[up_slot]); return
	upper = {}; slot = (slot + 1) % 3; slots[slot] = s; (graph.get_node(Tree_.SINGLES[slot] + "_clip") as AnimationNodeAnimation).animation = n; change(Tree_.SINGLES[slot], blend)
func change(to: String, blend: float) -> void:
	if to == shown: return
	shown = to; (graph.get_node("whole") as AnimationNodeTransition).xfade_time = blend; tree.set("parameters/whole/transition_request", to)
func legs(blend: float) -> void: change(kit, blend); upper = {}
func walks() -> bool: return shown == kit
func dip(fell: float) -> void: feet.dip(clampf(0.04 + fell * 0.05, 0.0, 0.22))
func hit(h: Dictionary) -> void: tremble = who.feel.react.tremble; tremble_way = (h.direction * Vector3(1, 0, 1)).normalized(); flinch.jerk(h.direction.rotated(Vector3.UP, -who.yaw), deg_to_rad(who.feel.react.flinch), who.feel.react.flinch_time)

# ---- Once a tick, after the rules
func again() -> void:
	for b: String in pins: for n: Node in pins[b].get_children(): n.queue_free()          # pulled out
	sunk = 0.0; fresh = true; was_state = "away"          # stands there at once, without getting up out of what was before
func still() -> void: last = now; between.still(); lean_last = lean
func tick(dt: float) -> void:
	last = now; now = Transform3D(Basis(Vector3.UP, who.yaw), who.position); if fresh or last.origin.distance_to(now.origin) > 1.5: last = now; transform = now          # at once, or the feet would hold on to the old place
	tremble = 0.0; pose(dt); lean_last = lean; var turning := angle_difference(yaw_last, who.yaw) / dt; yaw_last = who.yaw; if not who.swap.is_empty() or upper.get("clip", "") == "change": change_weapon()
	var faster: float = (who.pace - pace_last) / dt; pace_last = who.pace; var walks: bool = who.state == "ground"
	var goal := Vector2(clampf(-turning * who.pace * 0.006, -1, 1), clampf(faster * 0.012, -0.8, 0.8)) * deg_to_rad(LEAN) if walks else Vector2.ZERO; lean = lean.lerp(goal, 1.0 - exp(-dt / 0.07))
	for i in 3:
		if slots[i].is_empty(): continue
		if i != slot or walks(): slots[i].at = minf(slots[i].at + slots[i].rate * dt, slots[i].long)
		tree.set("parameters/%s/seek_request" % Tree_.SINGLES[i], slots[i].at)
	set_t += dt; archery(dt)
	for i in 2: if not uppers[i].is_empty(): tree.set("parameters/%s/seek_request" % Tree_.UPPER[i], uppers[i].at)
	over = move_toward(over, 0.0 if upper.is_empty() else 1.0, dt / (0.18 if upper.is_empty() else 0.06 if not who.bow.raised() else 0.10)); tree.set("parameters/over/blend_amount", over)
	guard = move_toward(guard, 1.0 if who.guard_t > 0.0 else 0.0, dt / 0.08); var c: Array = Tree_.own(Tree_.CARRY, lib)
	for k: String in Tree_.KITS: tree.set("parameters/%s_guard/blend_amount" % k, guard); tree.set("parameters/%s_carry/blend_amount" % k, smoothstep(c[1], c[2], place_now.length() if c[1] < 4.0 else place_now.y) if who.weapon != "" else 0.0)
	tree.advance(dt); stoop(); lay(); if also.is_valid(): also.call(dt)
	between.keep(bones, fresh); fresh = false; attention(dt)
# The trunk bends forward with a blow, in with the wind-up and out with the rest. In the tick, not as a modifier: the blade that is seen is the one that hits.
func stoop() -> void:
	if who.state != "blow" or not who.blow.has("stoop"): return
	var b: Dictionary = who.blow; var x: float = who.since(); var cut: float = b.windup + b.active; var much: float = deg_to_rad(b.stoop) / 3 * smoothstep(0.0, b.windup * 0.6, x) * (1.0 - smoothstep(cut + b.recovery * 0.3, cut + b.recovery - b.get("ease", 0.20), x)); if much < 0.001: return
	for n: String in ["Spine", "Chest", "UpperChest"]: turn_bone(ids[n], Basis(Vector3.RIGHT, much) * bones.get_bone_global_pose(ids[n]).basis)
# A long blade that would go through the floor lies on it: the right hand turns up, the left one follows by itself. blow.floor: how deep it may cut in, metres.
func lay() -> void:
	if who.state != "blow" or not who.blow.has("floor"): return
	for i in 2:
		var b := blade(); var low: float = who.position.y - who.blow.floor; var d: Vector3 = b[2] - b[0]; var long := d.length(); if b[2].y >= low: return
		var y: float = (low - b[0].y) / long; var out: Vector3 = (d * Vector3(1, 0, 1)).normalized() * sqrt(1.0 - y * y) + Vector3.UP * y; var k := (now * in_body).basis.orthonormalized(); if not out.is_normalized(): return          # it points straight down
		turn_bone(ids.RightHand, k.inverse() * Basis(Quaternion(d.normalized(), out)) * k * bones.get_bone_global_pose(ids.RightHand).basis)
# Turns a bone and nothing else: the clips have no tracks for size, so a size written here would stay and grow from tick to tick.
func turn_bone(id: int, goal: Basis) -> void: bones.set_bone_pose_rotation(id, (bones.get_bone_global_pose(bones.get_bone_parent(id)).basis.orthonormalized().inverse() * goal.orthonormalized()).get_rotation_quaternion())
func to(at: float, dt: float) -> void: var s: Dictionary = slots[slot]; s.rate = clampf((at - s.at) / dt, 0.0, 2.5); s.at = clampf(at, 0.0, s.long)
func pose(dt: float) -> void:
	var s: String = who.state
	match s:
		"ground":
			if was_state != "ground" and not walks(): legs(BACK.get(was_state, 0.2))
			if was_state != "ground" and who.swap.is_empty(): upper = {}
		"air": air(dt)
		"land": if was_state != "land": begin("land", 0.05); slots[slot].at = 0.0
		"roll": to(lerpf(who.roll.clip_from, who.roll.clip_to, minf(1.0, who.t / who.roll.all)), dt)
		"blow":
			if who.blow.get("upper", false):
				if who.fall_t < 0.0: air(dt)
				elif not walks(): change(kit, 0.12)
				upper.at = who.clip_time()
			elif who.t < who.all_of() + who.held - who.blow.get("ease", 0.20): to(who.clip_time(), dt)
			else: legs(who.blow.get("ease", 0.20))
		"rise" when who.kneels: if was_state != "rise": legs(who.react.time * 0.8)
		"hurt", "down", "rise", "dead" when not (s == "dead" and who.kneels): to(who.t * RATE.get(who.react.strength, 1.0), dt)
		"open", "come", "kneel", "dead": to(fmod(who.t, slots[slot].long - 0.1), dt)
	if s == "land": to(who.t * 1.4, dt)
	was_state = s
	var v: Vector3 = who.velocity.rotated(Vector3.UP, -who.yaw); var at: Vector2 = Vector2(v.x, v.z) * (1.8 / who.tall) if s == "ground" or s == "blow" and walks() else Vector2.ZERO; var much := 1.0; var L: Dictionary = Tree_.own(Tree_.LEGS, set_now if Tree_.LEGS.has(set_now) else lib); var F: String = "run" if L.has("run") else "aim"
	if at.length() > 0.01:
		var x: float = L[F + "_left"].x if at.x > 0 else -L[F + "_right"].x; var ahead: float = L.run.y if L.has("run") else L.aim_walk.y; var y: float = (L.sprint.y if L.has("sprint") and absf(at.x) < 0.2 and at.y > ahead else ahead) if at.y > 0 else -L[F + "_back"].y
		much = maxf(1.0, absf(at.x) / x + absf(at.y) / y); at /= much
	place_now = at
	for k: String in Tree_.KITS: tree.set("parameters/%s_legs/blend_position" % k, at); tree.set("parameters/%s_pace/scale" % k, much)
func air(dt: float) -> void:
	if was_state != "air" and not (was_state == "blow" and who.state == "blow") or not slots[slot].get("clip", "").begins_with("jump"): begin("jump_run" if who.take_off > 2.5 else "jump", 0.06); if who.state == "blow": upper = {clip = who.blow.anim, at = 0.0}; 
	var long: float = slots[slot].long; var j: Dictionary = who.feel.jump; var up: float = clampf(who.speed_up / j.speed, -1.2, 1.0)
	to(long * (0.15 + 0.35 * (1.0 - up) if up > 0 else minf(0.92, 0.5 - 0.42 * up)), dt)
# Raising, drawing and loosing: the arms play the draw clip as far as the rules are, over legs that walk side on.
func archery(dt: float) -> void:
	if cord == null: return
	var b: RefCounted = who.bow; var up: bool = b.raised()
	if b.has(): stand(lib + "_aim" if up else lib, 0.16)
	aim.much = move_toward(aim.much, 1.0 if up else 0.0, dt / 0.16); if up: aim.way = b.dir
	var c: String = upper.get("clip", "")
	if not up:
		if c in ["draw", "loose"]: upper = {}
		cord.on = false; cord.pulls = 0.0; cord.clip = 0.0; return
	var drawn: float = -1.0          # second of the draw clip, -1: the arrow is gone
	if b.loosed >= 0.0:
		var since: float = b.t - b.loosed
		if since < DRAW.again or b.shot.has("loose") or not b.up:
			if c != "loose": begin("loose", 0.0, true)
			upper.at = minf(DRAW.loose + since, upper.long)
		else: drawn = minf(DRAW.nocked, 0.2 + (since - DRAW.again) * DRAW.fast)
	elif b.shot.has("loose"): drawn = lerpf(b.shot.clip, DRAW.full, b.t / b.shot.loose)
	elif not b.shot.is_empty(): drawn = lerpf(DRAW.nocked, DRAW.full, 1.0 - pow(1.0 - clampf(b.t / b.shot.full, 0.0, 1.0), 1.6))
	else: drawn = DRAW.nocked * minf(1.0, b.up_t / b.b.raise)
	if drawn >= 0.0:
		if c != "draw": begin("draw", 0.0, true)
		upper.at = maxf(drawn, 0.0)
	aim.real = smoothstep(0.52, 0.80, drawn); aim.hold = b.loosed >= 0.0 and drawn < 0.0
	cord.on = drawn >= 0.0 and b.arrows > 0; cord.clip = drawn; cord.pulls = smoothstep(0.53, 0.62, drawn) if drawn >= 0.0 and b.arrows > 0 else 0.0
# An arrow stays in him, at the bone it hit.
func pin(n: Node3D, part: String) -> void:
	var near_ := ""; var least := INF; var place := n.global_position + n.global_basis.y * 0.7; var some: Array = {head = ["Head"], trunk = ["Hips", "UpperChest"]}.get(part, ["LeftUpperLeg", "RightUpperLeg", "LeftLowerLeg", "RightLowerLeg"])
	for b: String in some:
		if not ids.has(b): ids[b] = bones.find_bone(b)
		var d := bone(b).origin.distance_to(place); if d < least: least = d; near_ = b
	if not pins.has(near_): var h := BoneAttachment3D.new(); bones.add_child(h); h.bone_name = near_; pins[near_] = h
	var at := bone(near_).affine_inverse() * n.global_transform; n.reparent(pins[near_], false); n.transform = at
func attention(dt: float) -> void:
	var f: Node3D = who.foe(); var free: bool = who.state in ["ground", "air"] and not who.bow.raised(); var see: bool = f != null and who.state in ["ground", "air", "blow"] and not who.bow.raised()
	if f: eyes.global_position = f.global_position + Vector3.UP * f.tall * 0.8
	head.influence = move_toward(head.influence, (1.0 if free else 0.6) if see else 0.0, dt * 5); chest.influence = move_toward(chest.influence, 0.7 if see and free else 0.0, dt * 12)
	var c: String = slots[slot].get("clip", "") if slot >= 0 and not walks() else ""; if upper.get("clip", "") == "change": c = "change"
	var one: bool = who.table().get("hands", 1) == 1 and not (who.state == "blow" and who.blow.get("both", false)) or who.state == "blow" and who.blow.get("one", false)
	if who.flask.on and flask == null: flask = bottle()
	if flask: flask.visible = who.flask.on
	var goal := 1.0 if who.flask.on else 0.0 if one or ONE_HAND.any(func(o: String) -> bool: return c.begins_with(o)) else 1.0; if goal < hand_much or hand_much == 1.0 or short < 0.03: hand_much = move_toward(hand_much, goal, dt / 0.12)          # it takes hold again when it can reach
	if hand_ik: hand_ik.influence = hand_much
	lifted = move_toward(lifted, who.flask.raised(), dt * 10); drank = who.flask.on or lifted > 0.0 or drank and hand_much > 0.0 and who.state != "blow"          # struck while he drinks: the hand comes down, it does not jump
	feet.loose = who.in_air() or who.state in ["roll", "down", "rise", "open", "dead", "come", "kneel"] or who.state == "blow" and who.blow.get("loose_feet", false); feet.moving = who.state == "ground" and who.pace > 0.3

# The hand goes over the shoulder with one weapon and comes back with the other.
func change_weapon() -> void:
	var s: Dictionary = who.swap
	if s.has("done"): rearm(); s.erase("done")
	if s.is_empty() or s.t >= who.feel.change.all - 0.12:
		if upper.get("clip", "") == "change": upper = {}
		return
	if who.state != "ground" and upper.get("clip", "") != "change": return
	if upper.get("clip", "") != "change": begin("change", 0.1, true)
	upper.at = s.t / who.feel.change.all * upper.long

# ---- Places in the present tick, for the rules
func bone(id: String) -> Transform3D: return now * in_body * bones.get_bone_global_pose(ids[id])
func blade() -> Array: var h := bone("RightHand") * mount; return [h.origin, h * (grip[0] as Vector3), h * (grip[1] as Vector3)]
func capsules() -> Array:          # [from, to, radius, name]
	var s: float = who.tall / 1.8; var h := bone("Head"); var hips := bone("Hips").origin
	return [[h.origin + h.basis.y * 0.02 * s, h.origin + h.basis.y * 0.15 * s, 0.12 * s, "head"], [hips, bone("Neck").origin, 0.19 * s, "trunk"], [bone("LeftUpperLeg").origin, bone("LeftFoot").origin, 0.10 * s, "leg"], [bone("RightUpperLeg").origin, bone("RightFoot").origin, 0.10 * s, "leg"]]

# ---- Every picture
func _process(_dt: float) -> void:
	var f := clampf(Engine.get_physics_interpolation_fraction(), 0.0, 1.0); var l := lean_last.lerp(lean, f); transform = Transform3D(now.basis if last.basis.is_equal_approx(now.basis) else Basis(last.basis.get_rotation_quaternion().slerp(now.basis.get_rotation_quaternion(), f)), last.origin.lerp(now.origin, f) + Vector3.DOWN * sunk)
	if who.stop > 0 and tremble > 0.0: position += tremble_way * tremble * (1.0 if who.ticks % 4 < 2 else -1.0)
	body.rotation = Vector3(l.y, 0, l.x); between.part = f
# The left hand brings the flask to the mouth and comes back to the grip.
func sip(l: Transform3D) -> void:
	var s: float = who.tall / 1.8; var h := bones.global_transform * bones.get_bone_global_pose(ids.Head); var mouth := h.origin + h.basis.orthonormalized() * (MOUTH * s); var from: Vector3 = hand_at.global_position if who.table().get("hands", 1) == 2 else l.origin; var m := lifted
	hand_at.global_position = from.lerp(mouth, m)
	var turned := l.basis.get_rotation_quaternion().slerp(h.basis.get_rotation_quaternion() * TO_MOUTH, m); turn_bone(ids.LeftHand, Basis(bones.global_basis.get_rotation_quaternion().inverse() * turned))          # keep.gd remembers it
# The left hand goes to the second grip of the weapon, wherever the right one carries it (called by the modifier just before the arm is bent).
func reach_grip() -> void:
	var w := bones.global_transform; var h := w * bones.get_bone_global_pose(ids.RightHand) * mount; var l := w * bones.get_bone_global_pose(ids.LeftHand)
	var s := w * bones.get_bone_global_pose(ids.LeftUpperArm).origin; var e := w * bones.get_bone_global_pose(ids.LeftLowerArm).origin; var arm_long := (s.distance_to(e) + e.distance_to(l.origin)) * 0.997; var palm: Vector3 = l.basis.orthonormalized() * PALM * (who.tall / 1.8); slip = 0.0
	hand_at.global_position = h * (grip[2] as Vector3) - palm; hand_at.global_basis = l.basis.orthonormalized()
	while slip < SLIP and s.distance_to(hand_at.global_position) > arm_long: slip += 0.01; hand_at.global_position = h * ((grip[2] as Vector3) + Vector3.UP * slip) - palm          # arm at its end: the hand slides up the grip
	if drank: sip(l)
	short = maxf(0.0, s.distance_to(hand_at.global_position) - arm_long); var mid := (s + l.origin) / 2; elbow.global_position = e + ((e - mid).normalized() if e.distance_to(mid) > 0.02 else Vector3.DOWN) * 0.4
