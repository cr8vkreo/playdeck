extends SceneTree
# Not part of the game: brings FBX clips in with Godot's own importer (BoneMap, SkeletonProfileHumanoid) and saves
# them as AnimationLibrary (.res). Runs in a project of its own outside the repository, see CLIPS.txt for the steps. Taken over from Brutal;
# new here: the flags travel and at=, and the middle instead of the first picture for walking clips.
#   godot --headless --path IMPORT -s importer.gd -- setup CLIPS.txt CLIPS_FOLDER    copies the FBX, writes the import settings
#   godot --headless --path IMPORT --import
#   godot --headless --path IMPORT -s importer.gd -- body ID OUT_FOLDER              a fighter of the artist, bodies/ID.glb or .fbx (SKELETON.txt)
#   godot --headless --path IMPORT -s importer.gd -- save CLIPS.txt OUT_FOLDER       writes one .res for each library
# CLIPS.txt says itself what its lines mean.
const FIST := "Melee/Great_Sword/great_sword_kick.fbx"
const SMOOTH := 0.20          # seconds to each side in which the sway of the hips is evened out
const FINGERS := ["Thumb", "Index", "Middle", "Ring", "Little"]
const QUIET := ["Hips", "Spine", "Chest", "UpperChest", "Neck", "Head", "LeftShoulder", "RightShoulder", "LeftFoot", "RightFoot", "LeftToes", "RightToes"]

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() < 3: print("setup or save, CLIPS.txt, folder"); quit(1); return
	if a[0] == "setup": setup(rows(a[1]), a[2])
	elif a[0] == "body": body(a[1], a[2])
	elif a[0] == "bodies": bodies()
	else: save(rows(a[1]), a[2])
	quit()

static func rows(path: String) -> Array:
	var out: Array = []
	for l: String in FileAccess.get_file_as_string(path).split("\n"):
		if l.strip_edges() == "" or l.begins_with("#"): continue
		var p := Array(l.split("|")).map(func(x: String) -> String: return x.strip_edges())
		var n: PackedStringArray = p[0].split("/")
		out.append({lib = n[0], clip = n[1], file = p[1], from = float(p[2]), hit = float(p[3]), to = float(p[4]), flags = p[5].split(" ", false) if p.size() > 5 else PackedStringArray()})
	return out

static func flat(file: String) -> String: return file.replace("/", "_").to_lower()

static func bone_map(boxing: bool, same := false) -> BoneMap:
	var m := BoneMap.new(); m.profile = SkeletonProfileHumanoid.new()
	var pre := "" if boxing else "mixamorig_"
	if same:
		for i in m.profile.bone_size: m.set_skeleton_bone_name(m.profile.get_bone_name(i), m.profile.get_bone_name(i))
		return m
	var put := func(k: String, v: String) -> void: m.set_skeleton_bone_name(k, pre + v)
	put.call("Hips", "Hips"); put.call("Spine", "ToSpine" if boxing else "Spine"); put.call("Chest", "Spine" if boxing else "Spine1"); put.call("UpperChest", "Spine1" if boxing else "Spine2")
	put.call("Neck", "Neck"); put.call("Head", "Head")
	for s: String in ["Left", "Right"]:
		for r: Array in [["Shoulder", "Shoulder"], ["UpperArm", "Arm"], ["LowerArm", "ForeArm"], ["Hand", "Hand"], ["UpperLeg", "UpLeg"], ["LowerLeg", "Leg"], ["Foot", "Foot"], ["Toes", "ToeBase"]]: put.call(s + r[0], s + r[1])
		if boxing: continue
		for f: String in FINGERS:
			var joints := ["Metacarpal", "Proximal", "Distal"] if f == "Thumb" else ["Proximal", "Intermediate", "Distal"]
			for i in 3: put.call(s + f + joints[i], "%sHand%s%d" % [s, "Pinky" if f == "Little" else f, i + 1])
	return m

func setup(list: Array, from: String) -> void:
	DirAccess.make_dir_absolute("res://raw")
	print("map ", ResourceSaver.save(bone_map(false), "res://mixamo.tres"), ResourceSaver.save(bone_map(true), "res://boxing.tres"), ResourceSaver.save(bone_map(false, true), "res://same.tres"))
	var done := {}
	for r: Dictionary in list:
		var f := flat(r.file)
		if done.has(f): continue
		done[f] = true
		if not FileAccess.file_exists("res://raw/" + f):
			var e := DirAccess.copy_absolute(from.path_join(r.file), ProjectSettings.globalize_path("res://raw/" + f))
			if e != OK: print("MISSING ", r.file)
		settings("res://raw/" + f, "Boxing/" in r.file and not "long_takes" in r.file, true)
	bodies()

func bodies() -> void:
	if FileAccess.file_exists("res://raw/x_bot.fbx"): settings("res://raw/x_bot.fbx", false, false)
	for f in DirAccess.get_files_at("res://bodies") if DirAccess.dir_exists_absolute("res://bodies") else PackedStringArray():
		if f.get_extension() in ["fbx", "glb"]: settings("res://bodies/" + f, false, false)

# What the Advanced Import Settings window would write.
func settings(path: String, boxing: bool, clip: bool) -> void:
	var d := FBXDocument.new() if path.get_extension() == "fbx" else GLTFDocument.new(); var s: GLTFState = FBXState.new() if path.get_extension() == "fbx" else GLTFState.new()
	if d.append_from_file(path, s) != OK: print("UNREADABLE ", path); return
	var n := d.generate_scene(s); var k: Skeleton3D = n.find_children("*", "Skeleton3D", true, false)[0]; var node := "PATH:" + String(n.get_path_to(k)); var same := k.find_bone("LeftUpperArm") >= 0; n.free()
	var c := ConfigFile.new()
	c.set_value("remap", "importer", "animation_library" if clip else "scene"); c.set_value("remap", "importer_version", 1); c.set_value("remap", "type", "AnimationLibrary" if clip else "PackedScene")
	var retarget := {
		"retarget/bone_map": load("res://same.tres" if same else "res://boxing.tres" if boxing else "res://mixamo.tres"),
		"retarget/bone_renamer/rename_bones": true, "retarget/bone_renamer/unique_node/make_unique": true, "retarget/bone_renamer/unique_node/skeleton_name": "GeneralSkeleton",
		"retarget/remove_tracks/unmapped_bones": 1, "retarget/rest_fixer/overwrite_axis": true, "retarget/rest_fixer/normalize_position_tracks": true,
		"retarget/rest_fixer/fix_silhouette/enable": true, "retarget/rest_fixer/fix_silhouette/threshold": 0.0, "retarget/rest_fixer/fix_silhouette/filter": Array(QUIET, TYPE_STRING_NAME, "", null)}
	c.set_value("params", "nodes/apply_root_scale", true); c.set_value("params", "nodes/root_scale", 1.0); c.set_value("params", "meshes/generate_lods", false); c.set_value("params", "meshes/create_shadow_meshes", false)
	c.set_value("params", "animation/import", clip); c.set_value("params", "animation/fps", 30); c.set_value("params", "animation/trimming", false); c.set_value("params", "animation/remove_immutable_tracks", false)
	c.set_value("params", "_subresources", {"nodes": {node: retarget}}); c.set_value("params", "fbx/importer", 0)
	if path.get_extension() == "glb": c.set_value("params", "gltf/embedded_image_handling", 3)      # pictures stay as they are inside
	c.save(path + ".import")

func body(id: String, to: String) -> void:
	var from := "res://bodies/%s.%s" % [id, "glb" if FileAccess.file_exists("res://bodies/" + id + ".glb") else "fbx"]
	var n: Node = (load(from) as PackedScene).instantiate(); var k := n.find_child("GeneralSkeleton", true, false) as Skeleton3D
	if k == null: print("SKELETON: no bones found in ", from); return
	var p := SkeletonProfileHumanoid.new()
	for i in p.bone_size:
		var b := p.get_bone_name(i)
		if k.find_bone(b) < 0 and not String(b) in ["Root", "LeftEye", "RightEye", "Jaw"]: print("SKELETON: ", id, " has no bone ", b)
	for c in n.find_children("*", "AnimationPlayer", true, false): c.free()
	print("hips ", k.get_bone_global_rest(k.find_bone("Hips")).origin, " head ", k.get_bone_global_rest(k.find_bone("Head")).origin, " bones ", k.get_bone_count())
	var d := GLTFDocument.new(); var s := GLTFState.new(); d.image_format = "JPEG"; DirAccess.make_dir_recursive_absolute(to)
	print("read ", d.append_from_scene(n, s), " written ", d.write_to_filesystem(s, to.path_join("body.glb")), " ", FileAccess.get_file_as_bytes(to.path_join("body.glb")).size() / 1024, " KB"); n.free()

func save(list: Array, to: String) -> void:
	var libs := {}
	for r: Dictionary in list:
		var l: AnimationLibrary = load("res://raw/" + flat(r.file)) as AnimationLibrary
		if l == null: print("NOT IMPORTED ", r.file); continue
		var longest: Animation = null
		for n in l.get_animation_list(): if longest == null or l.get_animation(n).length > longest.length: longest = l.get_animation(n)
		if not libs.has(r.lib): libs[r.lib] = AnimationLibrary.new()
		(libs[r.lib] as AnimationLibrary).add_animation(r.clip, cut(longest, r))
	for k: String in libs:
		var e := ResourceSaver.save(libs[k], to.path_join(k + ".res"))
		print(k, " ", (libs[k] as AnimationLibrary).get_animation_list().size(), " clips, saved ", e, ", ", FileAccess.get_file_as_bytes(to.path_join(k + ".res")).size() / 1024, " KB")

# How far the clip itself walks, as a smooth line through the hips: [x and z at each of the count pictures]
func travel(src: Animation, t: int, when: Callable, count: int, step: float) -> PackedVector2Array:
	var raw := PackedVector2Array(); var out := PackedVector2Array(); var wide := int(ceil(SMOOTH / step))
	for k in count: var p := src.position_track_interpolate(t, when.call(k)); raw.append(Vector2(p.x, p.z))
	for k in count:
		var sum := Vector2.ZERO; var all := 0.0
		for j in range(-wide, wide + 1):
			var w := 1.0 - absf(j) / (wide + 1.0); sum += raw[clampi(k + j, 0, count - 1)] * w; all += w
		out.append(sum / all)
	return out

func cut(src: Animation, r: Dictionary) -> Animation:
	var a := Animation.new(); var from: float = r.from; var to: float = r.to if r.to > 0.0 else src.length
	to = minf(to, src.length); a.length = maxf(0.05, to - from); a.loop_mode = Animation.LOOP_LINEAR if "loop" in r.flags else Animation.LOOP_NONE
	var count := maxi(2, int(round(a.length * 30.0)) + 1); var step := a.length / (count - 1); var fingers := false; var at := 0.0
	for f: String in r.flags: if f.begins_with("at="): at = float(f.substr(3))
	var part := func(k: int) -> float: return k / float(count - 1) if at == 0.0 else fposmod(k / float(count - 1) + at, 1.0)          # a loop may begin elsewhere
	var when := func(k: int) -> float: return to - k * step if "back" in r.flags else from + part.call(k) * a.length
	for t in src.get_track_count():
		var kind := src.track_get_type(t)
		var bone := String(src.track_get_path(t).get_concatenated_subnames())
		if bone == "": continue
		if "Index" in bone: fingers = true
		if kind == Animation.TYPE_POSITION_3D and bone == "Hips":
			var i := a.add_track(kind); a.track_set_path(i, src.track_get_path(t)); var keys := PackedVector3Array()
			for k in count: keys.append(src.position_track_interpolate(t, when.call(k)))
			if "drift" in r.flags:          # steady travel taken out, the middle of the sway stands over the feet
				var way := (src.position_track_interpolate(t, to) - src.position_track_interpolate(t, from)) * Vector3(1, 0, 1); var mid := Vector3.ZERO
				for k in count: keys[k] -= way * part.call(k)
				for k in count - 1: mid += keys[k] * Vector3(1, 0, 1) / (count - 1)
				for k in count: keys[k] -= mid
			if "travel" in r.flags:          # its own way taken out and written down: the game gives it back (metadata "way", metres to the front from 0)
				var way := travel(src, t, when, count, step); var line := PackedFloat32Array()
				for k in count: keys[k] -= Vector3(way[k].x, 0, way[k].y); line.append(way[k].y - way[0].y)
				a.set_meta("way", line)
			for k in count:
				if "pin" in r.flags: keys[k].x = 0.0; keys[k].z = 0.0
				if "air" in r.flags: keys[k].y = 1.0
				a.position_track_insert_key(i, k * step, keys[k])
		elif kind == Animation.TYPE_ROTATION_3D:
			var i := a.add_track(kind); a.track_set_path(i, src.track_get_path(t))
			for k in count: a.rotation_track_insert_key(i, k * step, src.rotation_track_interpolate(t, when.call(k)))
	if not fingers:                                     # a clip without fingers closes the hands
		var l: AnimationLibrary = load("res://raw/" + flat(FIST)); var f := l.get_animation(l.get_animation_list()[0])
		for t in f.get_track_count():
			var bone := String(f.track_get_path(t).get_concatenated_subnames())
			if f.track_get_type(t) != Animation.TYPE_ROTATION_3D or not FINGERS.any(func(n: String) -> bool: return n in bone): continue
			var i := a.add_track(Animation.TYPE_ROTATION_3D); a.track_set_path(i, f.track_get_path(t)); a.rotation_track_insert_key(i, 0.0, f.rotation_track_interpolate(t, 0.0))
	a.optimize(0.006, 0.006, 3)
	if r.hit > 0.0: a.add_marker("hit", clampf(r.hit - from, 0.0, a.length))
	return a
