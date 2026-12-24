extends RefCounted
# The closet: finished pieces, each with its own colours. Nobody dyes a shirt
# here, you pick another one. A piece is a set of choices in the rows of
# persona.gd, so the short word for an avatar stays what it was.
# New pieces can go anywhere; take their picture with tools/art/closet.gd.
const P = preload("persona.gd")
const PIC := 104             # of one picture on closet.png
const WIDE := 12             # pictures to a row there

# [heading, rows of persona.gd that a piece sets, pieces: [name, values]]
const RACKS := {
	tops = ["TOPS", [P.TOP, P.TOP_INK, P.TRIM], [
		["White tee", [0, 0, 3]], ["Black tee", [0, 1, 1]], ["Red tee", [0, 4, 4]], ["Sky tee", [0, 10, 0]], ["Olive ringer tee", [0, 8, 6]],
		["Sailor stripes", [7, 0, 12]], ["Bumblebee stripes", [7, 6, 1]], ["Red stripes", [7, 0, 4]],
		["White tank", [3, 0, 3]], ["Black tank", [3, 1, 4]],
		["Uptown jersey", [8, 4, 0]], ["Harbor jersey", [8, 11, 6]], ["Night jersey", [8, 1, 14]], ["Mint jersey", [8, 0, 9]],
		["Blue hoodie", [1, 11, 0]], ["Black hoodie", [1, 1, 0]], ["Grey hoodie", [1, 3, 0]], ["Pink hoodie", [1, 15, 0]], ["Forest hoodie", [1, 8, 17]], ["Sunset hoodie", [1, 5, 0]],
		["Red letterman", [2, 4, 0]], ["Violet letterman", [2, 12, 6]], ["Black letterman", [2, 1, 3]],
		["Black track jacket", [9, 1, 0]], ["Green track jacket", [9, 8, 0]], ["Violet track jacket", [9, 13, 6]],
		["Lumber flannel", [10, 4, 1]], ["Blue flannel", [10, 11, 0]], ["Denim jacket", [11, 11, 0]], ["Black denim jacket", [11, 2, 0]],
		["Leather jacket", [12, 1, 0]], ["Brown leather jacket", [12, 16, 0]], ["Black turtleneck", [13, 1, 1]], ["Cream turtleneck", [13, 17, 17]],
		["Island shirt", [14, 9, 14]], ["Orange puffer", [6, 5, 5]], ["Black puffer", [6, 1, 1]],
		["Black suit", [4, 1, 4]], ["Violet suit", [4, 12, 6]], ["Champ’s robe", [5, 1, 6]]]],
	legs = ["BOTTOMS", [P.LEGS, P.LEGS_INK], [
		["Black joggers", [0, 1]], ["Grey joggers", [0, 3]], ["Blue jeans", [1, 11]], ["Black jeans", [1, 1]], ["White jeans", [1, 0]], ["Khakis", [1, 17]],
		["Olive cargos", [4, 8]], ["Sand cargos", [4, 17]], ["Black cargos", [4, 1]], ["Black track pants", [5, 1]], ["Red track pants", [5, 4]],
		["Blue ball shorts", [6, 11]], ["Red ball shorts", [6, 4]], ["Black ball shorts", [6, 1]], ["Khaki shorts", [2, 17]], ["Denim shorts", [2, 11]],
		["Black skirt", [3, 1]], ["Pink skirt", [3, 14]], ["Denim skirt", [3, 11]], ["White skirt", [3, 0]]]],
	shoes = ["SHOES", [P.SHOES, P.SHOES_INK], [
		["White lows", [0, 0]], ["Black lows", [0, 1]], ["Red lows", [0, 4]], ["Blue lows", [0, 11]], ["Pink lows", [0, 14]],
		["Black highs", [1, 1]], ["Red highs", [1, 4]], ["Royal highs", [1, 11]], ["Gold highs", [1, 6]],
		["Night runners", [4, 1]], ["Lime runners", [4, 7]], ["Orange runners", [4, 5]], ["Violet runners", [4, 13]],
		["Wheat boots", [2, 17]], ["Black boots", [2, 1]], ["Black slides", [3, 1]], ["Blue slides", [3, 11]], ["Black dress shoes", [5, 1]], ["Brown dress shoes", [5, 16]]]],
	hats = ["HEADWEAR", [P.HAT, P.HAT_INK], [
		["Nothing", [0, 4]], ["Red cap", [1, 4]], ["Black cap", [1, 1]], ["White cap", [1, 0]], ["Star cap", [10, 1]], ["Blue star cap", [10, 11]], ["Backwards cap", [2, 1]], ["Royal backwards cap", [2, 11]],
		["Black beanie", [3, 1]], ["Orange beanie", [3, 5]], ["Teal beanie", [3, 9]], ["Sand bucket hat", [4, 17]], ["Black bucket hat", [4, 1]], ["Cowboy hat", [11, 16]],
		["Red headphones", [5, 4]], ["White headphones", [5, 0]], ["White headband", [6, 0]], ["Red headband", [6, 4]], ["Black durag", [7, 1]], ["Blue durag", [7, 11]], ["Violet durag", [7, 13]],
		["Crown", [8, 6]], ["Halo", [9, 6]]]],
	eyewear = ["EYEWEAR", [P.GLASSES], [
		["Nothing", [0]], ["Shades", [1]], ["Round glasses", [2]], ["Clear frames", [6]], ["Aviators", [5]], ["Visor", [3]], ["Star shades", [4]]]],
	extra = ["ONE MORE THING", [P.EXTRA], [
		["Nothing", [0]], ["Gold chain", [1]], ["Boxing gloves", [2]], ["Controller", [3]], ["Backpack", [4]], ["Gold gloves", [6]], ["Diamond chain", [5]]]]}
const ORDER := ["tops", "legs", "shoes", "hats", "eyewear", "extra"]

static func rows(rack: String) -> Array: return RACKS[rack][1]
static func pieces(rack: String) -> Array: return RACKS[rack][2]

static func wearing(look: Array, rack: String, i: int) -> bool:
	var r := rows(rack)
	var v: Array = pieces(rack)[i][1]
	# Without a hat its colour says nothing.
	if v[0] == 0 and rack == "hats": return look[r[0]] == 0
	for q in r.size():
		if look[r[q]] != v[q]: return false
	return true

static func put_on(look: Array, rack: String, i: int):
	var r := rows(rack)
	for q in r.size(): look[r[q]] = pieces(rack)[i][1][q]

# The trophy level that opens a piece.
static func level(rack: String, i: int) -> int: return P.opens(rows(rack)[0], pieces(rack)[i][1][0])

# Where its picture is.
static func picture(rack: String, i: int) -> Rect2:
	var n := i
	for r in ORDER:
		if r == rack: break
		n += pieces(r).size()
	return Rect2((n % WIDE) * PIC, int(n / float(WIDE)) * PIC, PIC, PIC)

static func any(look: Array, points: int):
	for rack in ORDER:
		var open := range(pieces(rack).size()).filter(func (i): return level(rack, i) <= points)
		put_on(look, rack, open.pick_random())
	if randf() < 0.45: put_on(look, "hats", 0)
	if randf() < 0.6: put_on(look, "eyewear", 0)
	if randf() < 0.5: put_on(look, "extra", 0)
