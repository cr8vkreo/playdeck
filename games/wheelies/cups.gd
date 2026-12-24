extends RefCounted
# Trophies. The game says what happened, this counts it and remembers what was
# won, in a file of its own. trophies.json has the names. CR8V Station shows
# them, keeps the date and opens avatar pieces with them.
const FILE := "user://wheelies_trophies.cfg"
var ring: Node
var got: Array = []
var sums := {}               # things that add up over all games
var sets := {}               # different things done: levels, moves, drivers
var ids: Array = []

func wake(r: Node) -> void:
	ring = r
	var rows: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://trophies.json"))
	ids = rows.map(func (t: Dictionary) -> String: return t.id)
	var f := ConfigFile.new()
	if f.load(FILE) == OK:
		var had: Variant = f.get_value("trophies", "got", [])
		if had is Array: got = had.filter(func (id: Variant) -> bool: return id is String and id in ids)
		var s: Variant = f.get_value("trophies", "sums", {})
		if s is Dictionary: for k: Variant in s: if k is String and s[k] is int and s[k] >= 0: sums[k] = s[k]
		var m: Variant = f.get_value("trophies", "sets", {})
		if m is Dictionary: for k: Variant in m: if k is String and m[k] is Array: sets[k] = m[k].filter(func (v: Variant) -> bool: return v is String).slice(0, 60)
	tell()

func keep() -> void:
	var f := ConfigFile.new()
	f.set_value("trophies", "got", got)
	f.set_value("trophies", "sums", sums)
	f.set_value("trophies", "sets", sets)
	f.save(FILE)

func tell() -> void:
	if not got.is_empty() and ring.launcher.has("trophies"): ring.launcher.trophies.call(got.duplicate())

func has(id: String) -> bool: return id in got

func win(id: String) -> void:
	if id in got or not id in ids: return
	got.append(id)
	if got.size() == ids.size() - 1 and not "everything" in got: got.append("everything")
	keep()
	tell()

# Adds up. Gives the total.
func add(what: String, n := 1) -> int:
	sums[what] = sums.get(what, 0) + n
	return sums[what]

# One of a set. Gives how many different ones there are now.
func one_of(what: String, which: String) -> int:
	if not sets.has(what): sets[what] = []
	if not which in sets[what]: sets[what].append(which)
	return sets[what].size()
# Adds up, and wins the trophy when there are enough.
func count(what: String, n: int, id: String, enough: int) -> void: if add(what, n) >= enough: win(id)
