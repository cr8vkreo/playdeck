extends RefCounted
# What comes out of the boxes. The further back, the more it helps.
const ALL := {
	fizz = ["Hot Cola", "Shaken up. A burst of speed, also off the road"],
	fizz3 = ["Triple Cola", "Three bursts, one after the other"],
	yarn = ["Eight Ball", "Rolls straight on and bounces off the sides. Hold back to throw it behind you"],
	plane = ["Flying Record", "Thrown flat and hard. Finds the one in front of you"],
	marbles = ["Loose Bolts", "Left on the road for whoever follows"],
	wrap = ["Hubcap", "Takes the next hit for you"],
	gold = ["Gold Chain", "Nothing can touch you, and you are faster"],
	wash = ["Bass Drop", "So low that everybody in front of you shrinks"],
	needle = ["Birthday Rocket", "One of Fuse's. Flies to whoever leads"],
	buttons = ["Two Caps", "Each cap makes you a little faster, up to ten"],
}
const ORDER := ["fizz", "fizz3", "yarn", "plane", "marbles", "wrap", "gold", "wash", "needle", "buttons"]
# Chances for the first, the middle and the last.
const ODDS := {
	buttons = [30, 3, 0], marbles = [28, 14, 0], wrap = [20, 14, 4], yarn = [18, 22, 6], plane = [2, 22, 12], fizz = [2, 16, 18],
	fizz3 = [0, 6, 26], gold = [0, 1, 18], wash = [0, 1, 9], needle = [0, 2, 7],
}
static func pick(place: int, many: int, luck: RandomNumberGenerator, behind: float) -> String:
	var u := (place - 1.0) / maxf(1.0, many - 1.0)
	if place > 1: u = clampf(u * 0.75 + clampf(behind / 220.0, 0.0, 1.0) * 0.4, 0.1, 1.0)
	var sum := 0.0
	var w := {}
	for id: String in ORDER:
		var o: Array = ODDS[id]
		w[id] = lerpf(o[0], o[1], u * 2.0) if u < 0.5 else lerpf(o[1], o[2], u * 2.0 - 1.0)
		sum += w[id]
	var r := luck.randf() * sum
	for id: String in ORDER:
		r -= w[id]
		if r <= 0.0: return id
	return "fizz"
