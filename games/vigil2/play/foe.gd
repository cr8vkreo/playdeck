extends "fighter.gd"
# Somebody who fights against the player: the same fighter, its orders come from a mind (mind.gd) instead of hands. Who he is stands in data/foes.json.
const Mind := preload("mind.gd")
const LIES := 5.0; const SINKS := 1.2          # seconds a fallen one lies there; the last of them he sinks into the ground
var sort := ""; var who_he_is := {}; var home := Vector3.ZERO; var home_yaw := 0.0; var mind: Mind; var spare := false          # spare: only for the endless foes
func setup(events_: Node, at: Vector3, yaw_: float, sort_: String) -> void:
	sort = sort_; who_he_is = Moves.foes[sort]; home = at; home_yaw = yaw_; build(events_, at, yaw_, who_he_is.body, sort if who_he_is.has("weapon") else "", who_he_is.size)
	health_all = who_he_is.health; health = health_all; stance_all = who_he_is.stance; turning = who_he_is.turning; steady = who_he_is.get("steady", false); unmoved = who_he_is.get("unmoved", false); kneels = who_he_is.get("kneels", false); stance_mend = who_he_is.get("stance_mend", 0.0); stance_rest = who_he_is.get("stance_wait", 0.0)
	if who_he_is.has("mind"): mind = new_mind(); mind.begin(self, who_he_is.mind)
func new_mind() -> Mind: return Mind.new()
func call_back(_once_more := false) -> void: fresh(home, home_yaw); if mind: mind.begin(self, who_he_is.mind)
func _physics_process(dt: float) -> void:
	breath = feel.breath.all
	if mind and stop == 0: mind.think(dt)
	super(dt)
	if state == "dead" and mind: figure.sunk = smoothstep(LIES - SINKS, LIES, t) * 0.33 * tall; if t >= LIES: away()
