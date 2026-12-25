extends RefCounted
# Four ways to go in, and your own: which two weapons, and the one thing this class does better than the rest.
const ORDER := ["assault", "runner", "breacher", "marksman", "own"]
const ALL := {
	assault = {name = "ASSAULT", one = "rifle", two = "pistol", skill = "FAST HANDS", text = "Reloads a fifth quicker. Good at every distance, best at none.", perk = {load = 1.22}},
	runner = {name = "RUNNER", one = "smg", two = "pistol", skill = "LIGHT FEET", text = "Runs faster, sprints longer, and nobody hears it coming.", perk = {run = 1.07, wind = 1.6, hush = 1.0}},
	breacher = {name = "BREACHER", one = "shotgun", two = "pistol", skill = "HEAVY PLATE", text = "Takes a quarter more before going down. Made for doors.", perk = {hp = 125.0}},
	marksman = {name = "MARKSMAN", one = "sniper", two = "smg", skill = "SHARP EYES", text = "Holds a breath twice as long. Whoever you hit shows on the map.", perk = {breath = 2.0, tag = 5.0}},
	own = {name = "YOUR OWN", one = "", two = "", skill = "QUICK DRAW", text = "Any two weapons you like. They come up faster.", perk = {draw = 1.35}}}
static func perk(role: String, what: String, plain: float) -> float: return ALL[role].perk.get(what, plain) if ALL.has(role) else plain
