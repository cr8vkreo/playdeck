extends RefCounted
# What is yours: the money, the cars, what has been fitted to each of them, and who you have beaten.
const Racer := preload("racer.gd"); const Car := preload("car.gd")
const ALL := ["vesper", "mako", "bruiser", "wasp", "halo", "kite", "regent", "ronin", "heron", "kaito", "mammoth", "cassius", "lumen", "comet", "baron", "rogue", "onyx"]
const YOURS := ["vesper", "mako", "bruiser", "wasp", "halo", "kite", "regent"]          # everybody has these; four belong to somebody until you beat them, the rest are for sale
const PRICES := {ronin = 9000, heron = 12000, kaito = 18000, mammoth = 16000, cassius = 28000, lumen = 60000}
# what, name, the three steps, what they cost, which bar of the car it moves
const PARTS := [
	["engine", "ENGINE", ["Exhaust and air filter", "Sharper cams, new map", "Forged, bigger turbo"], [2500, 6500, 15000], "More power on every straight"],
	["gears", "GEARBOX", ["Short shifter", "Close ratios", "Racing box"], [2000, 5000, 11000], "Higher top speed, quicker shifts"],
	["tyres", "TYRES", ["Sport", "Semi slicks", "Slicks with grooves"], [2200, 6000, 13000], "More grip in every bend"],
	["brakes", "BRAKES", ["Better pads", "Bigger discs", "Carbon discs"], [1600, 4200, 9500], "You can brake later"],
	["weight", "WEIGHT", ["Empty the boot", "Thin seats and glass", "Carbon panels"], [2400, 6200, 14000], "Livelier in everything it does"],
	["nitro", "NITRO", ["Bigger bottle", "Two bottles", "Cold spray"], [1500, 4000, 9000], "It burns for longer"],
	["body", "ROLL CAGE", ["Front bar", "Half cage", "Full cage"], [1800, 4600, 10000], "The car takes more in the run"]]
# who, what they drive, where, how good, how far their own car is built, and how they talk
const RIVALS := [
	{id = "juno", name = "JUNO", car = "comet", paint = 1, livery = 0, mark = 11, track = "coast", skill = 0.915, step = 0, prize = 5000, says = "Old car, old road. I know every stone of it"},
	{id = "rafe", name = "RAFE", car = "baron", paint = 9, livery = 1, mark = 0, track = "canyon", skill = 0.940, step = 1, prize = 8000, says = "Four doors. You will only ever see the back two"},
	{id = "kira", name = "KIRA", car = "rogue", paint = 5, livery = 2, mark = 9, track = "neon", skill = 0.935, step = 2, prize = 12000, says = "Rain, tight corners, my city. Good luck"},
	{id = "ezra", name = "EZRA", car = "onyx", paint = 11, livery = 0, mark = 0, track = "coast", skill = 0.945, step = 3, prize = 25000, says = "Nobody has seen this car from the front for long"}]
var cash := 3000; var cars: Array = YOURS.duplicate(); var fitted := {}; var beaten: Array = []; var got: Array = []          # got = what the last drive paid, line by line
func has(id: String) -> bool: return id in cars
func step(id: String, part: String) -> int: return fitted.get(id, {}).get(part, 0)
static func part(id: String) -> Array:
	for p: Array in PARTS: if p[0] == id: return p
	return []
func price(id: String, p: String) -> int: var n := step(id, p); return -1 if n >= 3 else part(p)[3][n]
func buy(id: String, p: String) -> bool:
	var c := price(id, p); if c < 0 or c > cash or not has(id): return false
	cash -= c; if not fitted.has(id): fitted[id] = {}
	fitted[id][p] = step(id, p) + 1; return true
func buy_car(id: String) -> bool:
	if has(id) or not PRICES.has(id) or cash < PRICES[id]: return false
	cash -= PRICES[id]; cars.append(id); return true
func level(id: String) -> float:
	var n := 0; for p: Array in PARTS: n += step(id, p[0])
	return n / float(PARTS.size())
# The car as it stands there now; and as it would be with one more step of something.
func spec(id: String, more := "") -> Dictionary:
	var w := {}; for p: Array in PARTS: w[p[0]] = mini(3, step(id, p[0]) + int(p[0] == more))
	return tuned(id, w)
static func tuned(id: String, w: Dictionary) -> Dictionary:
	var s: Dictionary = Racer.SPECS[id].duplicate(); s.hp *= [1.0, 1.06, 1.13, 1.22][w.get("engine", 0)]; var g: int = w.get("gears", 0); s.top *= [1.0, 1.015, 1.03, 1.05][g]; s.quick = [1.0, 0.8, 0.65, 0.5][g]; s.grip += [0.0, 0.02, 0.045, 0.075][w.get("tyres", 0)]; s.stop = [1.0, 1.05, 1.10, 1.16][w.get("brakes", 0)]; s.kg *= [1.0, 0.97, 0.94, 0.90][w.get("weight", 0)]; s.tank = [1.0, 1.18, 1.38, 1.65][w.get("nitro", 0)]; s.hard = [1.0, 1.15, 1.32, 1.55][w.get("body", 0)]; return s
static func same(id: String, n: int) -> Dictionary:
	var w := {}; for p: Array in PARTS: w[p[0]] = clampi(n, 0, 3)
	return tuned(id, w)
func open_(i: int) -> bool: return i == 0 or RIVALS[i - 1].id in beaten
# The colour a car stands there in until it is yours.
static func fresh(id: String) -> Dictionary:
	for r: Dictionary in RIVALS: if r.car == id: return {car = id, paint = r.paint, livery = r.livery, mark = r.mark}
	return {car = id, paint = {kite = 9, regent = 11, ronin = 5, heron = 2, kaito = 1, mammoth = 9, cassius = 4, lumen = 5}.get(id, 0), livery = 0, mark = 9}
static func owner_of(car: String) -> Dictionary:
	for r: Dictionary in RIVALS: if r.car == car: return r
	return {}
func pay(what: String, n: int) -> void: if n > 0: got.append([what, n]); cash = mini(cash + n, 9999999)
func paid() -> int:
	var n := 0; for q: Array in got: n += q[1]
	return n
func beat(i: int) -> bool:          # true the first time: the keys are yours
	var r: Dictionary = RIVALS[i]; pay("Beat " + r.name.capitalize(), r.prize if not r.id in beaten else r.prize / 3); if r.id in beaten: return false
	beaten.append(r.id); if not has(r.car): cars.append(r.car)
	return true
func keep(f: ConfigFile) -> void: f.set_value("garage", "cash", cash); f.set_value("garage", "cars", cars); f.set_value("garage", "fitted", fitted); f.set_value("garage", "beaten", beaten)
func read(f: ConfigFile) -> void:
	var c: Variant = f.get_value("garage", "cash", cash); if c is int: cash = clampi(c, 0, 9999999)
	var b: Variant = f.get_value("garage", "beaten", []); if b is Array:
		for r: Dictionary in RIVALS:
			if not r.id in b or r.id in beaten: continue
			beaten.append(r.id); if not has(r.car): cars.append(r.car)
	var o: Variant = f.get_value("garage", "cars", []); if o is Array:
		for id: String in PRICES: if id in o and not has(id): cars.append(id)
	var w: Variant = f.get_value("garage", "fitted", {}); if not w is Dictionary: return
	for id: Variant in w:
		if not id is String or not id in cars or not w[id] is Dictionary: continue
		for p: Array in PARTS: var n: Variant = w[id].get(p[0], 0); if n is int and n > 0: fitted.get_or_add(id, {})[p[0]] = clampi(n, 0, 3)
static func money(n: int) -> String:
	var s := str(absi(n)); var o := ""
	for i in s.length(): o += s[i] + ("," if i < s.length() - 1 and (s.length() - 1 - i) % 3 == 0 else "")
	return "$" + o
