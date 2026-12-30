extends Node3D
# One fighter as it is seen. Godot's AnimationPlayer shows the clips of anim/*.tres, but the time in them comes from the simulation: the contact pose
# (marker "hit") stands exactly on the first active tick, and in hitstop nothing moves. A clip is looked up as <fighter>/<state>, then base/<state>.
const Sim := preload("sim.gd")
const Fighter := preload("fighter.gd")
const TICK := 1.0 / 60.0
const SIDE := 0.44 * PI      # how far it is turned to the side: a little less than a quarter, so that the chest is seen
const TURN := 0.30           # part of the way it turns in each tick
const LEAP := 0.7            # metres in one tick: more is a new place, not a movement
const SMOOTH := {idle = 6, walk = 5, back = 5, crouch = 3, squat = 2, jump = 4, jump2 = 3, land = 2, dash = 3, backdash = 3, airdash = 2, block = 3, block_crouch = 3, block_air = 3, down = 4, rise = 4, roll = 3, recover = 4, tired = 10, lose = 8, win = 8, thrown = 2, spin = 2}          # ticks from the last pose to this one
const LOOPS := ["idle", "walk", "back", "crouch", "dash", "tired", "airdash"]
# How far the foot on the floor goes back in one tick of the clip, mm (measured). The clip is played so fast that the foot stands still on the stage.
const STRIDE := {"thunder/walk": 27.7, "thunder/back": 27.7, "thunder/dash": 50.5, "ninja/walk": 36.9, "ninja/back": 32.5, "ninja/dash": 57.8}
const QUICKEST := 2.3        # no clip faster than this: legs would only flicker
const INSTEAD := {finisher = "win", finished = "tired", burst = "win"}          # until there is a clip (anim/WANTED.txt)
const SHAKE := [0.015, 0.025, 0.045, 0.05, 0.07]          # metres, by the strength of the blow
const FLASH := 0.5
const WHITE := [2, 2, 3, 3, 4]          # ticks
static var scenes := {}      # what was read from body.glb, once for each fighter
var id := ""; var body: Node3D; var bones: Skeleton3D; var play := AnimationPlayer.new(); var paint: ShaderMaterial; var stand_in := false
var clip := ""; var state := ""; var move := ""; var last := -1; var total := 1; var hurt := "hit_high"; var again := false; var spin := -1; var hits := 0
var before := Vector3.ZERO; var now := Vector3.ZERO; var white := 0; var yaw := 0.0; var beat := 0; var clock := 0.0

func build(id_: String, coat := 0) -> void:
	id = id_; var path := "res://fighters/%s/body.glb" % id
	if not scenes.has(id) and FileAccess.file_exists(path):          # read while the game runs: packages carry no imported files
		var doc := GLTFDocument.new(); var st := GLTFState.new()
		if doc.append_from_buffer(FileAccess.get_file_as_bytes(path), "", st) == OK:
			var made := doc.generate_scene(st)
			if made and not made.find_children("*", "Skeleton3D", true, false).is_empty(): var p := PackedScene.new(); own(made, made); p.pack(made); scenes[id] = p; made.free()
	stand_in = not scenes.has(id); body = puppet() if stand_in else scenes[id].instantiate()
	bones = body.find_children("*", "Skeleton3D", true, false)[0]; bones.name = "GeneralSkeleton"; bones.owner = body; bones.unique_name_in_owner = true; add_child(body)
	var want := SkeletonProfileHumanoid.new()
	for i in want.bone_size: if want.is_required(i) and bones.find_bone(want.get_bone_name(i)) < 0: push_warning("SKELETON: %s has no bone %s" % [id, want.get_bone_name(i)])
	if bones.find_bone("Hips") >= 0: bones.motion_scale = bones.get_bone_global_rest(bones.find_bone("Hips")).origin.y
	var file := "res://fighters/%s/dress.gd" % id
	if not stand_in and ResourceLoader.exists(file):
		var dress: Script = load(file); dress.call("dress", body)
		if coat > 0: dress.call("coat", body, coat)
		if body.has_meta("material"): paint = body.get_meta("material") as ShaderMaterial
	body.add_child(play); play.root_node = NodePath(".."); play.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for lib: String in ["base", id]: if ResourceLoader.exists("res://anim/%s.tres" % lib): play.add_animation_library(lib, load("res://anim/%s.tres" % lib))
static func own(n: Node, top: Node) -> void: for c in n.get_children(): c.owner = top; own(c, top)
# A figure of capsules on Godot's own humanoid skeleton, when there is no body.glb
func puppet() -> Node3D:
	var top := Node3D.new(); var k := Skeleton3D.new(); top.add_child(k); var p := SkeletonProfileHumanoid.new(); var tall: float = Sim.file(id).height / 1700.0
	for i in p.bone_size: k.add_bone(p.get_bone_name(i))
	for i in p.bone_size:
		if p.get_bone_parent(i) != &"": k.set_bone_parent(i, k.find_bone(p.get_bone_parent(i)))
		var rest := p.get_reference_pose(i); rest.origin *= tall; k.set_bone_rest(i, rest)
	k.reset_bone_poses(); var skin := StandardMaterial3D.new(); skin.albedo_color = Color("7f8fb8") if id == "thunder" else Color("c8743c")
	for i in p.bone_size:
		var up := k.get_bone_parent(i); var to := k.get_bone_rest(i).origin
		if up < 0 or to.length() < 0.03: continue
		var hold := BoneAttachment3D.new(); k.add_child(hold); hold.bone_name = k.get_bone_name(up); var m := MeshInstance3D.new(); var c := CapsuleMesh.new()
		c.radius = clampf(to.length() * 0.22, 0.012, 0.09); c.height = maxf(to.length(), c.radius * 2.0); m.mesh = c; m.material_override = skin; m.position = to / 2; m.quaternion = Quaternion(Vector3.UP, to.normalized()); hold.add_child(m)
	return top

# ---- What the fight reports about this one
func event(e: Dictionary) -> void:
	match e.kind:
		"hit":
			again = true; spin = -1; hits += 1; white = WHITE[clampi(e.level, 0, 4)]
			hurt = ("hit_gut" if hits % 2 else "hit_heavy") if e.level >= 2 else "hit_low" if str(e.move).begins_with("c_") else "hit_high"
		"armor": white = 3
		"block": again = true
		"wall": spin = 0

# ---- One tick: which clip, and where in it
func has(name_: String) -> String:
	for full: String in [id + "/" + name_, "base/" + name_]: if play.has_animation(full): return full
	return ""
func tick(sim: Sim, f: Fighter) -> void:
	beat += 1; before = now; now = Vector3(f.x, f.y, 0) / 1000.0
	if last < 0 or before.distance_to(now) > LEAP: before = now
	if paint: paint.set_shader_parameter("flash", FLASH if white > 0 else 0.0); paint.set_shader_parameter("power", 1.0 if f.rage > 0 else 0.6 if f.state == "move" and f.m().meter_cost > 0 else 0.0)
	white = maxi(0, white - 1); var new_ := f.state != state or f.move != move or f.frame < last or again
	if new_: total = maxi(1, f.stun)
	var frozen := not new_ and (f.stop > 0 or sim.stop > 0 or sim.phase == "ko" and f.frame == last)
	state = f.state; move = f.move; last = f.frame; again = false
	var goal := SIDE * f.face; yaw = goal if new_ and state in ["move", "hit", "thrown"] or absf(yaw) < 0.01 else lerpf(yaw, goal, TURN)
	if frozen: return
	clock += TICK
	if paint: paint.set_shader_parameter("clock", clock)
	var see := pose(sim, f)
	if see[0] == "": return
	if see[0] != clip: clip = see[0]; play.play(clip, see[2] * TICK, 0.0)          # speed 0: the time is only ever set here, while Godot still blends
	play.seek(clampf(see[1], 0.0, play.get_animation(clip).length), false); play.advance(TICK)
# [clip, second in it, ticks to blend from the last one]
func pose(sim: Sim, f: Fighter) -> Array:
	var s := f.state; var t := f.frame
	if s == "move":
		var m := f.m(); var full := has(m.anim)
		if full == "": return [has("idle"), 0.0, 3]
		var a := play.get_animation(full); var hit := a.get_marker_time("hit") if a.has_marker("hit") else a.length * 0.4; var up: int = m.startup; var all: int = m.startup + m.active + m.recovery
		return [full, hit * t / maxf(1.0, up) if t < up else remap(t, up, maxi(all, up + 1), hit, a.length), clampi(up - 2, 0, 4)]
	if s == "idle" and sim.phase == "intro" and sim.round_number == 1 and has("intro") != "":
		var left: int = sim.count - sim.sys.round.fight_call_ticks
		if left > 0: return [has("intro"), play.get_animation(has("intro")).length * (1.0 - left / float(sim.sys.round.intro_ticks)), 0]
	var part := 0.0          # how much of it is over, 0 to 1
	match s:
		"hit": s = "hit_crouch" if f.low else hurt; part = 1.0 - f.stun / float(total)
		"block": s = "block_air" if f.air else "block_crouch" if f.low else "block"; part = 0.4 + 0.5 * (1.0 - f.stun / float(total))
		"jump":
			if f.leap == "jump" and f.djumps < f.d.double_jumps: s = "jump2"; part = t / 38.0
			else: part = inverse_lerp(f.d.jump_vy, -f.d.jump_vy, f.vy)
		"airhit":
			if spin >= 0: s = "spin"; spin += 1; part = fposmod(spin / 30.0, 1.0)
			else: s = "air_hit"; part = inverse_lerp(150.0, -200.0, f.vy)
		"squat": part = t / float(f.d.prejump)
		"land", "rise": part = t / float(maxi(1, f.lag))
		"roll": part = t / float(sim.sys.knockdown.roll_ticks)
		"recover": part = t / float(sim.sys.knockdown.air_recover_ticks)
		"backdash": part = t / float(f.d.back_dash_ticks)
		"down": part = t / 24.0
		"thrown": part = t / 16.0
		"win": part = t / float(Sim.WIN_POSE)
		"finisher", "finished": part = t / float(Sim.FINISHER)
	var name_ := has(s)
	if name_ == "": name_ = has(INSTEAD.get(s, "idle"))
	if name_ == "": return ["", 0.0, 0]
	var long := play.get_animation(name_).length; var plain := name_.get_slice("/", 1)
	var rate: float = minf(QUICKEST, absf(f.vx) / STRIDE[name_]) if STRIDE.has(name_) else 1.0
	return [name_, fmod((beat if s == "idle" else t) * TICK * rate, long) if plain in LOOPS else clampf(part, 0.0, 1.0) * long, 0 if s.begins_with("hit") or s == "air_hit" else SMOOTH.get(s, 4)]

# ---- Every picture: between the last two ticks (part 0 to 1)
func place(f: Fighter, part: float) -> void:
	position = before.lerp(now, part); rotation.y = yaw
	if f.stop > 0 and f.reeling(): position.x += (1 if beat % 2 else -1) * SHAKE[clampi(f.level, 0, 4)]
