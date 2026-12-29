extends RefCounted
# Knows a skeleton by the names of its bones, whoever made it: Mixamo, Godot's
# humanoid, Unreal and our own, Blender's Rigify, 3ds Max's Biped, the motion
# captures of Carnegie Mellon (lShin, rShldr) and Ohio State. Back comes
# our name -> theirs, for the 22 bones of the body and the 30 of the fingers.
const CORE := {
	"hips": "pelvis", "hip": "pelvis", "pelvis": "pelvis", "bip01": "pelvis", "bip001": "pelvis",
	"neck": "neck_01", "neck1": "neck_01", "neck01": "neck_01", "head": "Head",
	"shoulder": "clavicle", "clavicle": "clavicle", "collar": "clavicle",
	"arm": "upperarm", "upperarm": "upperarm", "shldr": "upperarm", "forearm": "lowerarm", "lowerarm": "lowerarm", "hand": "hand", "wrist": "hand",
	"upleg": "thigh", "upperleg": "thigh", "thigh": "thigh", "leg": "calf", "lowerleg": "calf", "calf": "calf", "shin": "calf",
	"foot": "foot", "ankle": "foot", "toebase": "ball", "toes": "ball", "toe": "ball", "toe0": "ball", "ball": "ball"}
const FINGERS := ["thumb", "index", "middle", "ring", "pinky"]
const PARTS := {"metacarpal": 1, "proximal": 1, "intermediate": 2, "distal": 3}
static func finger(f: int, k: int, s: String) -> String: return "%s_%02d_%s" % [FINGERS[f], k, s]
# One name: [what it is, "l" / "r" / ""]
static func read(raw: String) -> Array:
	var n := raw
	for cut in [":", "mixamorig_", "mixamorig"]: if cut in n: n = n.get_slice(cut, n.get_slice_count(cut) - 1)
	if n.begins_with("mixamorig"): n = n.substr(9).lstrip("0123456789_")
	n = n.lstrip("0123456789_")
	var low := n.to_lower()
	var side := ""
	if n.length() > 1 and n[0] in ["l", "r"] and n[1] != n[1].to_lower():      # lShin, rForeArm
		side = n[0]
		low = low.substr(1)
	for s: String in ["l", "r"] if side == "" else []:
		var word: String = {l = "left", r = "right"}[s]
		if low.begins_with(word):
			side = s
			low = low.substr(word.length())
			break
		var hit := false
		for mark: String in [" ", "_", ".", "-"]:
			if low.ends_with(mark + s) or low.ends_with(mark + word):
				low = low.substr(0, low.rfind(mark))
				hit = true
			elif mark + s + mark in low:
				low = low.replace(mark + s + mark, " ")
				hit = true
			if hit: break
		if hit:
			side = s
			break
	for pre in ["bip01 ", "bip001 ", "bip01_", "bip001_", "def-", "def_", "org-"]: if low.begins_with(pre): low = low.substr(pre.length())
	return [low.replace(" ", "").replace("_", "").replace(".", "").replace("-", ""), side]
static func know(bones: Skeleton3D) -> Dictionary:
	var out := {}
	var back := []
	for i in bones.get_bone_count():
		var raw := bones.get_bone_name(i)
		var r := read(raw)
		var n: String = r[0]
		var s: String = r[1]
		if s == "":
			if n.begins_with("spine") or n in ["chest", "upperchest", "abdomen"]: back.append(raw)
			elif CORE.has(n) and CORE[n] in ["pelvis", "neck_01", "Head"] and not out.has(CORE[n]): out[CORE[n]] = raw     # the first is the one nearest the root
			continue
		if CORE.has(n) and n != "hip":        # LeftHip is no pelvis
			var k: String = CORE[n] + "_" + s
			if not out.has(k): out[k] = raw
			continue
		n = n.trim_prefix("hand").trim_prefix("f")
		if n.begins_with("inger"):            # Biped: Finger0, Finger01, Finger02, Finger1 ...
			var d := n.trim_prefix("inger")
			if d.is_valid_int() and d.length() <= 2 and int(d[0]) < 5: out[finger(int(d[0]), int(d[1]) + 1 if d.length() > 1 else 1, s)] = raw
			continue
		n = n.replace("little", "pinky")
		if n.begins_with("mid") and not n.begins_with("middle"): n = "middle" + n.substr(3)
		for f in 5:
			if not n.begins_with(FINGERS[f]): continue
			var d := n.trim_prefix(FINGERS[f])
			var k := int(d) if d.is_valid_int() else int(PARTS.get(d, 0))
			if f == 0 and d in ["proximal", "distal"]: k += 1 if d == "proximal" else 0       # Godot: metacarpal, proximal, distal
			if f > 0 and d == "metacarpal": k = 0
			if k >= 1 and k <= 3: out[finger(f, k, s)] = raw
	# The back: one to many bones become up to three.
	if back.size() == 1: out["spine_02"] = back[0]
	elif back.size() == 2:
		out["spine_01"] = back[0]
		out["spine_03"] = back[1]
	elif back.size() > 2:
		out["spine_01"] = back[0]
		out["spine_02"] = back[back.size() / 2]
		out["spine_03"] = back[-1]
	return out
