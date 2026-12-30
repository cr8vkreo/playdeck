extends RefCounted
# Trophies, for every game. A game has a trophies.json with rows of
#   {"id", "name", "how", "tier": bronze / silver / gold / crown, "gives"}
# and calls launcher.trophies with the ids it has given out so far. Everything
# else is here: what is new, the date, the points, and what friends may see.
# Everything is kept under a game's everyday id. A beta from the feed counts as
# long as there is no finished game; copies to edit never do: they could hand
# out anything.
const Keep = preload("keep.gd")
const Persona = preload("persona.gd")
const FILE := "user://trophies.cfg"
const WORTH := {bronze = 10, silver = 25, gold = 60, crown = 150}
const METAL := {bronze = Color("d58a57"), silver = Color("cfd9e4"), gold = Color("ffc94a"), crown = Color("8fe6ff")}
const RANK := ["crown", "gold", "silver", "bronze"]
var vault
var won := {}                # game -> {trophy: day}
var lists := {}              # tag of a game -> its trophies
var known := {}              # game -> its trophies as last seen, for when it is not installed
var out_now := func (_game): return false   # is the finished game in the store?

func setup(v):
	vault = v
	var cfg := ConfigFile.new()
	if not Keep.open(cfg, FILE) or not cfg.has_section("won"): return
	for game in cfg.get_section_keys("won"):
		var row = cfg.get_value("won", game)
		if not row is Dictionary: continue
		won[game] = {}
		for id in row:
			if fine(id) and row[id] is int: won[game][id] = row[id]
	known = {}
	if cfg.has_section("known"):
		for game in cfg.get_section_keys("known"):
			var rows := read(str(cfg.get_value("known", game)))
			if won.has(game) and not rows.is_empty(): known[game] = rows

func save():
	var cfg := ConfigFile.new()
	for game in won: cfg.set_value("won", game, won[game])
	for game in known: cfg.set_value("known", game, JSON.stringify(known[game]))
	Keep.save(cfg, FILE)

static func fine(id) -> bool:
	return id is String and id.length() <= 32 and id.is_valid_ascii_identifier()

# The everyday id of whatever is installed.
func base_of(id: String) -> String:
	var d = vault.installed.get(id, {})
	return str(d.base) if d.has("beta") and d.has("base") else id

func counts(id: String) -> bool:
	if not vault.installed.has(id) or vault.local.has(id) or vault.installed[id].has("local"): return false
	if not vault.installed[id].has("beta"): return true
	return not vault.installed.has(base_of(id)) and not out_now.call(base_of(id))

# The installed copy that speaks for a game: the finished one, or its beta.
func copy_of(game: String) -> String:
	if vault.installed.has(game): return game
	for id in vault.installed:
		if vault.installed[id].has("beta") and base_of(id) == game and counts(id): return id
	return ""

func title_of(game: String) -> String:
	var id := copy_of(game)
	return vault.installed[id].title if id != "" else game.capitalize()

func has(game: String, id: String) -> bool: return won.get(game, {}).has(id)

# Everything a trophy brings: something in the game, something for the avatar.
static func brings(game: String, t: Dictionary) -> String:
	var piece: String = Persona.gift(game, t.id)
	return "  ·  ".join([t.gives, piece].filter(func (q): return q != ""))

# What a game offers, read from its package without starting it.
func list_of(name_: String) -> Array:
	var game := copy_of(name_)
	if game == "": return known.get(name_, [])
	var tag: String = vault.tag_of(game)
	if lists.has(tag): return lists[tag]
	var text := ""
	if vault.local.has(game): text = FileAccess.get_file_as_string(vault.local[game].folder.path_join("trophies.json")) if FileAccess.file_exists(vault.local[game].folder.path_join("trophies.json")) else ""
	elif FileAccess.file_exists(vault.zip_of(game)) or vault.unpack_deck(game):
		var name: String = vault.folder_of(game) + "trophies.json"
		for pack in [vault.zip_of(game)] + ([vault.base_path(vault.installed[game])] if vault.two_part(vault.installed[game]) else []):
			var zip := ZIPReader.new()
			if text != "" or zip.open(pack) != OK: continue
			if zip.file_exists(name): text = zip.read_file(name).get_string_from_utf8()
			zip.close()
	lists[tag] = read(text)
	return lists[tag]

static func read(text: String) -> Array:
	var out := []
	var rows = JSON.parse_string(text) if text != "" else null
	if not rows is Array: return out
	for r in rows:
		if not r is Dictionary or not fine(r.get("id")) or not r.get("tier") in WORTH or out.size() >= 60: continue
		out.append({id = r.id, tier = r.tier, name = str(r.get("name", r.id)).left(40), how = str(r.get("how", "")).left(120), gives = str(r.get("gives", "")).left(40)})
	return out

# The games that have any, by name.
func games() -> Array:
	var out := []
	for id in vault.installed:
		if counts(id) and not base_of(id) in out and not list_of(base_of(id)).is_empty(): out.append(base_of(id))
	out.sort_custom(func (a, b): return vault.installed[copy_of(a)].title > vault.installed[copy_of(b)].title if vault.installed[copy_of(a)].has("beta") == vault.installed[copy_of(b)].has("beta") else not vault.installed[copy_of(a)].has("beta"))
	return out

# A game says what it has given out so far. Gives the trophies that are new.
func take(id_: String, ids) -> Array:
	var fresh := []
	if not ids is Array or not counts(id_): return fresh
	var game := base_of(id_)
	var mine: Dictionary = won.get(game, {})
	for t in list_of(game):
		if t.id in ids and not mine.has(t.id):
			fresh.append(t)
			mine[t.id] = int(Time.get_unix_time_from_system() / 86400.0)
	if fresh.is_empty(): return []
	won[game] = mine
	known[game] = list_of(game)
	save()
	return fresh

# What friends get: ids only. They look up the words in their own copy.
func told() -> Dictionary:
	var out := {}
	for game in won: out[game] = won[game].keys()
	return out

# The same from a friend, checked: it may hold anything.
static func clean(v) -> Dictionary:
	var out := {}
	if not v is Dictionary: return out
	for game in v:
		if out.size() >= 40 or not fine(game) or not v[game] is Array: continue
		var ids := []
		for id in v[game].slice(0, 60):
			if fine(id) and not id in ids: ids.append(id)
		out[game] = ids
	return out

func points(whose: Dictionary) -> int:
	var sum := 0
	for game in whose:
		for t in list_of(game):
			if t.id in whose[game]: sum += WORTH[t.tier]
	return sum

# Every level takes a little more than the one before.
static func level(p: int) -> int:
	return int(sqrt(1.0 + p / 12.5))

static func needed(l: int) -> int:
	return ceili((pow(l, 2) - 1.0) * 12.5)

func tally(whose: Dictionary) -> Dictionary:
	var out := {crown = 0, gold = 0, silver = 0, bronze = 0}
	for game in whose:
		for t in list_of(game):
			if t.id in whose[game]: out[t.tier] += 1
	return out

# ---- The cup ---------------------------------------------------------------
static func cup(on: CanvasItem, c: Vector2, r: float, tier: String, a := 1.0, there := true):
	var ink: Color = METAL.get(tier, Color.WHITE) if there else Color(1, 1, 1, 0.20)
	var dark := ink.darkened(0.38) if there else Color(1, 1, 1, 0.12)
	ink.a *= a
	dark.a *= a
	var at := func (x, y): return c + Vector2(x, y) * r
	for side in [-1.0, 1.0]:
		on.draw_arc(at.call(0.50 * side, -0.42), r * 0.27, -PI/2 if side > 0 else PI/2, PI/2 if side > 0 else PI*1.5, 16, dark, r * 0.12, true)
	var bowl := PackedVector2Array([at.call(-0.52, -0.86), at.call(0.52, -0.86)])
	for i in 11:
		var t := i / 10.0
		bowl.append(at.call(lerpf(0.52, 0.10, pow(t, 1.8)) , lerpf(-0.60, 0.20, t)))
	for i in 11:
		var t := 1.0 - i / 10.0
		bowl.append(at.call(-lerpf(0.52, 0.10, pow(t, 1.8)), lerpf(-0.60, 0.20, t)))
	on.draw_colored_polygon(bowl, ink)
	on.draw_colored_polygon(PackedVector2Array([at.call(-0.10, 0.18), at.call(0.10, 0.18), at.call(0.14, 0.52), at.call(-0.14, 0.52)]), dark)
	on.draw_colored_polygon(PackedVector2Array([at.call(-0.36, 0.50), at.call(0.36, 0.50), at.call(0.46, 0.84), at.call(-0.46, 0.84)]), ink)
	if there:
		on.draw_line(at.call(-0.32, -0.70), at.call(-0.22, -0.22), Color(1, 1, 1, 0.55 * a), r * 0.10, true)
		if tier == "crown":
			on.draw_colored_polygon(PackedVector2Array([at.call(-0.24, -0.28), at.call(-0.28, -0.62), at.call(-0.10, -0.46), at.call(0, -0.70), at.call(0.10, -0.46), at.call(0.28, -0.62), at.call(0.24, -0.28)]), Color(dark, a))
