extends RefCounted
# What a level is made of. One letter a cell, so a level is plain text.
const SOLID := 1; const SHELF := 2; const HURT := 4; const TAKE := 8; const FOE := 16; const START := 32
# letter: [name, what it does, flags, group in the maker]
const ALL := {
	"#": ["Felt ground", "Solid, with a fringe on top", SOLID, "ground"],
	"=": ["Cardboard", "Solid", SOLID, "ground"],
	"w": ["Wood", "Solid", SOLID, "ground"],
	"-": ["Shelf", "Jump up through it, hold down and jump to drop", SHELF, "ground"],
	"B": ["Stuffed block", "Breaks from below or under a pound", SOLID, "ground"],
	"C": ["Biscuit", "Crumbles soon after you step on it", SOLID, "ground"],
	"<": ["Belt left", "Carries you left", SOLID, "ground"],
	">": ["Belt right", "Carries you right", SOLID, "ground"],
	"o": ["Button", "Collect them", TAKE, "things"],
	"O": ["Gold button", "Three to a level", TAKE, "things"],
	"?": ["Present", "Buttons inside", SOLID, "things"],
	"!": ["Patch box", "A patch that takes a hit for you, then yarn to throw", SOLID, "things"],
	"s": ["Spring", "Throws you high", 0, "things"],
	"f": ["Fan", "Blows you up", SOLID, "things"],
	"H": ["Slider", "A platform that goes left and right", 0, "things"],
	"V": ["Lift", "A platform that goes up and down", 0, "things"],
	"x": ["Switch", "Swaps the red and the blue blocks", SOLID, "things"],
	"r": ["Red block", "There while the switch says red", 0, "things"],
	"b": ["Blue block", "There while the switch says blue", 0, "things"],
	"k": ["Key", "Opens a door", TAKE, "things"],
	"D": ["Door", "Needs a key", SOLID, "things"],
	"^": ["Pins", "Do not step here", HURT, "danger"],
	"v": ["Hanging pins", "Mind your head", HURT, "danger"],
	"1": ["Peg", "Walks. Jump on it", FOE, "danger"],
	"2": ["Hopper", "Jumps. Jump on it", FOE, "danger"],
	"3": ["Moth", "Flies up and down", FOE, "danger"],
	"4": ["Pincushion", "Do not jump on this one", FOE, "danger"],
	"5": ["Roller", "Rolls along, bigger than you", FOE, "danger"],
	"I": ["The Iron", "The boss. Three jumps on the handle", FOE, "danger"],
	"P": ["Start", "Everybody begins here", START, "places"],
	"c": ["Half way", "Come back here", TAKE, "places"],
	"G": ["Finish", "Reach the big bobbin", TAKE, "places"],
}
const GROUPS := [["ground", "GROUND"], ["things", "THINGS"], ["danger", "DANGER"], ["places", "PLACES"]]
const THEMES := [["meadow", "Meadow Table"], ["canyon", "Paper Canyon"], ["night", "Midnight Workshop"], ["snow", "Cotton Snow"]]
const STICKERS := ["star", "heart", "flower", "arrow", "bolt", "crown", "note", "smile", "leaf", "drop", "moon", "sun", "paw", "ring", "cross", "shroom"]
const MOST_W := 240; const MOST_H := 40; const LEAST_W := 20; const LEAST_H := 12
static var flags := PackedByteArray()
static func ready_() -> void:
	if flags.size() == 256: return
	flags.resize(256); flags.fill(0)
	for k: String in ALL: flags[k.unicode_at(0)] = ALL[k][2]
static func of(group: String) -> Array: return ALL.keys().filter(func (k: String) -> bool: return ALL[k][3] == group)

# ---- a level as it is kept: {name, by, theme, rows (top first), stickers: [[id, x, y, size, turn, colour]]}
static func blank(w := 60, h := 16) -> Dictionary:
	var rows: Array = []
	for y in h: rows.append(("#" if y >= h - 2 else ".").repeat(w))
	rows[h - 3] = ".." + "P" + ".".repeat(w - 7) + "G" + "..."
	return {name = "My level", by = "", theme = "meadow", rows = rows, stickers = []}
# Only what is a level gets in, whoever made it.
static func check(d: Variant) -> Dictionary:
	if not d is Dictionary or not d.get("rows") is Array: return {}
	var rows: Array = []; var w := -1
	if d.rows.size() < LEAST_H or d.rows.size() > MOST_H: return {}
	for r: Variant in d.rows:
		if not r is String or r.length() < LEAST_W or r.length() > MOST_W: return {}
		if w < 0: w = r.length()
		if r.length() != w: return {}
		var out := ""
		for c: String in r: out += c if ALL.has(c) else "."
		rows.append(out)
	var st: Array = []
	if d.get("stickers") is Array:
		for q: Variant in d.stickers:
			if st.size() >= 200: break
			if not q is Array or q.size() < 6 or not q.all(func (n: Variant) -> bool: return (n is float or n is int) and is_finite(n)): continue
			if q[0] < 0 or q[0] >= STICKERS.size(): continue
			st.append([int(q[0]), clampf(q[1], 0, w), clampf(q[2], 0, rows.size()), clampf(q[3], 0.4, 5.0), fposmod(q[4], TAU), clampi(int(q[5]), 0, 9)])
	var themes := THEMES.map(func (t: Array) -> String: return t[0])
	return {name = words(d.get("name"), 28, "A level"), by = words(d.get("by"), 20, ""), theme = d.get("theme") if d.get("theme") is String and d.get("theme") in themes else "meadow", rows = rows, stickers = st}
static func words(v: Variant, most: int, or_else: String) -> String:
	if not v is String: return or_else
	var out := ""
	for c: String in v: if c.unicode_at(0) >= 32 and c.unicode_at(0) != 127 and not (c.unicode_at(0) >= 0x200b and c.unicode_at(0) <= 0x206f): out += c
	out = out.strip_edges().left(most); return out if out != "" else or_else
const HEAD := "SCRAPS1."
static func to_code(d: Dictionary) -> String: return HEAD + Marshalls.raw_to_base64(JSON.stringify(d).to_utf8_buffer().compress(FileAccess.COMPRESSION_DEFLATE))
static func from_code(s: String) -> Dictionary:
	s = s.strip_edges(); if not s.begins_with(HEAD) or s.length() > 60000: return {}
	var body := s.substr(HEAD.length()); var ok := RegEx.create_from_string("^[A-Za-z0-9+/]+={0,2}$"); if ok.search(body) == null or body.length() % 4 != 0: return {}
	var raw := Marshalls.base64_to_raw(body); if raw.is_empty(): return {}
	var open := raw.decompress_dynamic(120000, FileAccess.COMPRESSION_DEFLATE); if open.is_empty(): return {}
	var j := JSON.new(); return check(j.data) if j.parse(open.get_string_from_utf8()) == OK else {}
# What is missing before it can be played.
static func trouble(d: Dictionary) -> String:
	var all: String = "".join(d.rows)
	if not "P" in all: return "It needs a start"
	if not "G" in all and not "I" in all: return "It needs a finish"
	return ""
