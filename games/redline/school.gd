extends RefCounted
# The driving school: six short tests, three medals each. A test is lost when you hit something or do not stop where you should.
const TESTS := [
	{id = "stop", name = "STOPPING", hint = "Full gas, then stop inside the box", track = "canyon", car = "vesper", from = 3830.0, run = 400.0, box = 24.0, times = [16.2, 15.3, 14.9]},
	{id = "bend", name = "ONE BEND", hint = "Brake in a straight line, turn in late, gas on the way out", track = "coast", car = "vesper", from = 740.0, run = 380.0, box = 0.0, times = [14.4, 13.3, 12.6]},
	{id = "pair", name = "RIGHT, LEFT", hint = "Give up the first bend a little to win the second", track = "canyon", car = "wasp", from = 1200.0, run = 540.0, box = 0.0, times = [20.2, 18.8, 17.8]},
	{id = "rain", name = "WET ROAD", hint = "Everything later, everything softer", track = "neon", car = "mako", from = 740.0, run = 460.0, box = 0.0, times = [20.3, 18.9, 17.8]},
	{id = "tail", name = "520 HORSES", hint = "The back wheels spin when you are greedy", track = "coast", car = "bruiser", from = 3240.0, run = 620.0, box = 0.0, times = [23.2, 21.6, 20.4]},
	{id = "long", name = "THE LAST KILOMETRE", hint = "Everything at once", track = "canyon", car = "halo", from = 2900.0, run = 960.0, box = 0.0, times = [32.0, 29.9, 28.2]}]
const MEDALS := ["", "BRONZE", "SILVER", "GOLD"]
const COLOURS := ["6b7684", "c98548", "d5dde6", "ffc02e"]
static func medal(i: int, t: float) -> int:
	if t <= 0.0: return 0
	for q in 3: if t <= TESTS[i].times[2 - q]: return 3 - q
	return 0
