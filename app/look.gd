extends RefCounted
# How the launcher looks: theme (the layout of the home screen), colour,
# moving background and the emblem's metal. One copy, read by every page.
# Everything is worked out from two hues, so a new colour is one line.
const Keep = preload("keep.gd")
const THEMES := [
	["station", "Station", "Cases on a moving belt"],
	["ribbon", "Ribbon", "Icons across, lists down"],
	["edge", "Edge", "Pages that slide like panels"]]
# name, main hue, strength, second hue, brightness
const COLOURS := [
	["Station blue", 0.611, 1.0, 0.545, 1.0],
	["Midnight", 0.655, 0.85, 0.60, 0.55],
	["Aqua", 0.505, 1.0, 0.45, 0.82],
	["Green", 0.375, 0.95, 0.30, 0.50],
	["Violet", 0.735, 0.85, 0.85, 0.95],
	["Neon pink", 0.875, 0.88, 0.55, 0.88],
	["Red", 0.985, 0.95, 0.04, 0.85],
	["Sunset", 0.035, 0.95, 0.90, 0.95],
	["Gold", 0.095, 0.92, 0.125, 0.78],
	["Graphite", 0.60, 0.10, 0.58, 0.62],
	["Around the clock", -1.0, 0.9, 0.0, 0.9]]
const SCENES := ["Theme’s own", "Silk", "Ribbon", "Rings", "Lights", "Grid"]
const METALS := ["Chrome", "Gold", "Logo colours"]

static var theme := "station"
static var colour := 0
static var scene := 0
static var metal := 0

static var top := Color(0, 0.2, 0.6)
static var low := Color(0, 0.11, 0.42)
static var glow := Color(0.06, 0.42, 0.52)
static var sheet := Color(0.1, 0.36, 0.55)
static var accent := Color("7fd6ff")     # small headings, bars
static var ink := Color("003a9e")        # writing on white
static var deep := Color(0, 0.13, 0.42)  # solid panels
static var panel := Color(0, 0.07, 0.28, 0.55)
static var card := Color("0b2f78")
static var line := Color("3f74c4")
static var muted := Color("b7d0f2")
static var dark := Color(0, 0.03, 0.15)  # shade over the page

static func setup(cfg: ConfigFile):
	theme = str(cfg.get_value("look", "theme", "station"))
	if not THEMES.any(func (x): return x[0] == theme): theme = "station"
	colour = clampi(int(cfg.get_value("look", "colour", 0)), 0, COLOURS.size() - 1)
	scene = clampi(int(cfg.get_value("look", "scene", 0)), 0, SCENES.size() - 1)
	metal = clampi(int(cfg.get_value("look", "metal", 0)), 0, METALS.size() - 1)
	mix()

static func store(cfg: ConfigFile):
	for k in [["theme", theme], ["colour", colour], ["scene", scene], ["metal", metal]]: cfg.set_value("look", k[0], k[1])
	Keep.save(cfg)

static func hues(i: int) -> Array:
	var c: Array = COLOURS[i]
	if c[1] >= 0.0: return [c[1], c[2], c[3], c[4]]
	# Blue at midnight, pink at dawn, aqua by day, orange at sunset.
	var now := Time.get_time_dict_from_system()
	var h: float = float(now.hour) + now.minute/60.0
	var stops := [[0.0, 0.66], [5.0, 0.70], [7.0, 0.90], [9.0, 0.56], [13.0, 0.51], [17.0, 0.56], [19.0, 1.03], [21.0, 0.78], [24.0, 0.66]]
	for k in stops.size() - 1:
		if h <= stops[k + 1][0]:
			var hue := lerpf(stops[k][1], stops[k + 1][1], (h - stops[k][0])/(stops[k + 1][0] - stops[k][0]))
			return [fposmod(hue, 1.0), c[2], fposmod(hue - 0.07, 1.0), c[4]]
	return [0.6, c[2], 0.55, c[4]]

# The two ends of a colour, for its swatch.
static func swatch(i: int) -> Array:
	var h := hues(i)
	return [Color.from_hsv(h[2], h[1]*0.75, minf(1.0, 0.95*h[3] + 0.08)), Color.from_hsv(h[0], h[1], 0.55*h[3])]

static func mix():
	var h := hues(colour)
	var a: float = h[0]
	var s: float = h[1]
	var b: float = h[2]
	var v: float = h[3]
	top = Color.from_hsv(a, s, 0.60*v)
	low = Color.from_hsv(a + 0.012, s, 0.40*v)
	glow = Color.from_hsv(b, s*0.88, 0.52*lerpf(1.0, v, 0.75))
	sheet = Color.from_hsv(b + 0.02, s*0.80, 0.55*lerpf(1.0, v, 0.6))
	accent = Color.from_hsv(b, s*0.5, 1.0)
	ink = Color.from_hsv(a, s, 0.58*lerpf(1.0, v, 0.6))
	deep = Color.from_hsv(a, s, 0.40*v)
	panel = Color(Color.from_hsv(a, s, 0.26*v), 0.55)
	card = Color.from_hsv(a, s*0.9, 0.46*v)
	line = Color.from_hsv(a, s*0.68, 0.76)
	muted = Color.from_hsv(a, s*0.22, 0.95)
	dark = Color.from_hsv(a, s, 0.13)

# The background: chosen, or the one that belongs to the theme.
static func pattern() -> int:
	return scene - 1 if scene > 0 else {"station": 0, "ribbon": 1, "edge": 2}[theme]
