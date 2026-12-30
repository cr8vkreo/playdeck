extends RefCounted
# One fighter in the simulation: only numbers and words, whole numbers everywhere, millimetres and ticks.
# FIELDS is everything that belongs to the state of a fight. What is not in it never decides anything.
const FIELDS := ["x", "y", "vx", "vy", "px", "face", "hp", "red", "meter", "wins", "state", "air", "frame", "move", "struck", "counted", "touched", "landed", "armor_used", "stop",
	"stun", "slide", "hard", "slip", "level", "low", "inv", "safe", "lag", "djumps", "adashes", "dash_dir", "leap", "strain", "combo", "combo_damage", "scale", "uses", "wall_used", "ground_used", "otg_used",
	"bounce", "bounce_vx", "bounce_vy", "bounce_from", "bounce_dir", "held", "breakable", "follow", "by_auto", "auto_at", "counter", "rage", "bursts", "spent", "old", "age", "raw", "at", "tap", "tap_age", "pair", "dirs"]
const BUTTONS := 6           # L M H S T D, see Sim
const NEVER := 99

var who := 0                 # side 0 or 1
var id := ""
var d := {}                  # the fighter's file
var moves := {}
var order: Array = []        # move ids that have an input, the most special first
var auto := false            # auto combo on L

var x := 0; var y := 0; var vx := 0; var vy := 0; var px := 0; var face := 1
var hp := 0; var red := 0; var meter := 0; var wins := 0
var state := "idle"; var air := false; var frame := 0
var move := ""; var struck := 0; var counted := false; var touched := false; var landed := false; var armor_used := 0
var stop := 0                # hitstop left
var stun := 0; var slide := 0; var hard := false; var slip := false; var level := 0; var low := false
var inv := 0; var safe := 0; var lag := 0
var djumps := 0; var adashes := 0; var dash_dir := 1; var leap := ""
var strain := 0; var combo := 0; var combo_damage := 0; var scale := 100; var uses := {}
var wall_used := 0; var ground_used := 0; var otg_used := 0
var bounce := ""; var bounce_vx := 0; var bounce_vy := 0; var bounce_from := 0; var bounce_dir := 1
var held := false; var breakable := 0; var follow := ""
var by_auto := false; var auto_at := -1; var counter := false
var rage := 0; var bursts := 0; var spent := false
# what the hands did
var old := 0
var age := PackedInt32Array([99, 99, 99, 99, 99, 99, 99])          # ticks since a press: the six buttons, then up
var raw := PackedInt32Array([99, 99, 99, 99, 99, 99, 99])          # the same, but not used up by a move
var at := PackedInt32Array([5, 5, 5, 5, 5, 5, 5])                  # the direction at that press, 1 to 9 as on a number pad, 6 = right
var tap := 0; var tap_age := 99; var pair := false
var dirs := PackedInt32Array()                                     # the last directions, newest at the end

func dump() -> Array:
	var out := []; out.resize(FIELDS.size())
	for i in FIELDS.size():
		var v: Variant = get(FIELDS[i])
		out[i] = v.duplicate() if v is Dictionary or v is PackedInt32Array else v
	return out
func undump(from: Array) -> void:
	for i in FIELDS.size():
		var v: Variant = from[i]
		set(FIELDS[i], v.duplicate() if v is Dictionary or v is PackedInt32Array else v)

func m() -> Dictionary: return moves[move] if move != "" else {}
func able() -> bool: return state in ["idle", "walk", "back", "crouch", "jump"]
func reeling() -> bool: return state in ["hit", "airhit", "thrown", "down"]
func grounded() -> bool: return not air
func body() -> Array: return d.body.air if air else d.body.crouch if state == "crouch" or low and state in ["move", "block", "hit"] else d.body.stand
func boxes() -> Array:       # where it can be hit
	if state == "down": return d.hurt.down
	if state == "move":
		for h: Dictionary in m().hurt: if h.from <= frame and frame <= h.to: return h.boxes
	if air: return d.hurt.air
	if state == "hit": return d.hurt.reel
	return d.hurt.crouch if state == "crouch" or low else d.hurt.stand
func safe_from(kind: String, from_air: bool) -> bool:          # invincible?
	if inv > 0 or slip or state in ["rise", "roll", "recover"]: return true
	if state == "move":
		for v: Dictionary in m().invincible:
			if v.from <= frame and frame <= v.to and (v.what == "all" or v.what == "air" and from_air or v.what == "throw" and kind.begins_with("grab") or v.what == "strike" and not kind.begins_with("grab")): return true
	return false
