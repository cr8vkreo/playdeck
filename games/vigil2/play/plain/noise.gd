extends Node
# Plain sounds from sfx/, until sfx/sounds.gd listens itself. Never the same twice running, pitch a little different each time.
const SETS := {swing = ["swing_big1", "swing_big2", "swing_big3"], cloth = ["hit1", "hit2", "hit3"], steel = ["hit_armour1", "hit_armour2", "hit_armour3"], stone = ["clank1", "clank2", "clank3"], step = ["step1", "step2", "step3", "step4", "step5"], roll = ["roll"], block = ["block1", "block2", "block3"], down = ["slam"]}
var voices: Array = []; var next := 0; var last := {}; var sounds := {}
func _ready() -> void:
	for i in 12: var v := AudioStreamPlayer3D.new(); v.unit_size = 8.0; add_child(v); voices.append(v)
	for k: String in SETS: for n: String in SETS[k]: if ResourceLoader.exists("res://sfx/%s.ogg" % n): sounds[n] = load("res://sfx/%s.ogg" % n)
func say(what: String, place: Vector3, loud := 0.0, pitch := 1.0) -> void:
	var list: Array = SETS[what].filter(func(n: String) -> bool: return sounds.has(n) and (n != last.get(what, "") or SETS[what].size() == 1))
	if list.is_empty(): return
	var n: String = list.pick_random(); last[what] = n; var v: AudioStreamPlayer3D = voices[next]; next = (next + 1) % voices.size(); v.stream = sounds[n]; v.volume_db = loud; v.pitch_scale = pitch * randf_range(0.94, 1.06); v.global_position = place; v.play()
