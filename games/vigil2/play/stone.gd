extends Node
# The stone that calls foes: one mark for each choice (empties Stone_<who> in the arena). Standing at a mark, Use calls. Without such marks all foes of the arena are there.
const CALLS := {soldier = ["soldier"], knight = ["knight"], both = ["soldier", "knight"], nobody = ["straw"], ithrane = ["ithrane"], endless = []}; const FIRST := "endless"          # endless: waves.gd sends them; this is what runs when one enters
const NEAR := 1.1; const ITHRANE := Vector3(-3.9, 0, 7.2)
signal near_mark(who: String)          # "" when he goes away: for the hint on screen
var ring: Node; var marks: Array = []; var called := ""; var at: Node3D = null
func begin(r: Node) -> void:
	ring = r; marks = r.arena.find_children("Stone_*", "Node3D", true, false); r.hands.use.connect(use); if marks.is_empty(): return
	if marks.all(func(m: Node3D) -> bool: return name_of(m) != "endless"):          # the arena has no mark for it yet: beside the first one
		var m := Marker3D.new(); m.name = "Stone_endless"; marks[0].get_parent().add_child(m); m.global_transform = marks[0].global_transform; if marks.size() > 1: m.global_position += marks[0].global_position - marks[1].global_position
		marks.push_front(m)
	if marks.all(func(m: Node3D) -> bool: return name_of(m) != "ithrane"):          # nor for the boss: left of where he begins
		var m := Marker3D.new(); m.name = "Stone_ithrane"; marks[0].get_parent().add_child(m); m.global_position = ITHRANE; marks.append(m); var l := Label3D.new(); l.text = "Ithrane"; l.font_size = 64; l.pixel_size = 0.004; l.position = Vector3(0, 1.0, -0.6); l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.outline_size = 16; l.visibility_range_end = 9.0; m.add_child(l); m.set_meta("label", l)
	call_up(ring.begin_with)
func _physics_process(_dt: float) -> void:
	var best: Node3D = null
	for m: Node3D in marks: if m.global_position.distance_to(ring.player.position) < (best.global_position.distance_to(ring.player.position) if best else NEAR): best = m
	if best == at: return
	at = best; near_mark.emit(name_of(at) if at else "")
	for m: Node3D in marks: if m.has_meta("label"): m.get_meta("label").modulate = Color("ffd98a") if m == at else Color.WHITE
func name_of(m: Node3D) -> String: return String(m.name).trim_prefix("Stone_")
func use() -> void: if at and ring.player.alive(): call_up(name_of(at))
func call_up(what: String, once_more := false) -> void:          # once_more: the player fell and comes back
	called = what; ring.player.flask.fill(); ring.player.bow.arrows = maxi(ring.player.bow.arrows, int(ring.player.feel.bow.start))
	for f: Node3D in ring.foes:
		if marks.is_empty() or f.sort in CALLS.get(what, []) and not f.spare: f.call_back(once_more)
		else: f.away()
	if what == "endless": ring.waves.start()
	else: ring.waves.stop()
	if ring.eye.foe and not ring.eye.foe.alive(): ring.eye.loose()
