extends RefCounted
# Every blow there is: which movement, where in it to begin, how fast, what it does.
#   from   frame it starts at (you) ; foes start at 0 and wind up slowly
#   does   flinch, stagger, spin, sweep, down, lift: what it does to somebody who is not ready
const ALL := {
	jab = {clip = "brawl_jab", from = 3.0, rate = 1.35, hurt = 5.0, tip = 5.0, does = "flinch", push = 0.18, slow = "brawl"},
	cross = {clip = "brawl_cross", from = 3.0, rate = 1.3, hurt = 7.0, tip = 7.0, does = "flinch", push = 0.28},
	hook = {clip = "brawl_hook_left", from = 2.0, rate = 1.25, hurt = 8.0, tip = 8.0, does = "flinch", push = 0.25},
	hook_r = {clip = "brawl_hook_whole", from = 2.0, rate = 1.15, hurt = 9.0, tip = 9.0, does = "stagger", push = 0.4},
	upper = {clip = "brawl_upper", from = 2.0, rate = 1.15, hurt = 12.0, tip = 14.0, does = "stagger", push = 0.7, big = true},
	upper_l = {clip = "brawl_upper_left", from = 2.0, rate = 1.15, hurt = 10.0, tip = 11.0, does = "stagger", push = 0.5},
	body = {clip = "brawl_body", from = 2.0, rate = 1.2, hurt = 9.0, tip = 12.0, does = "stagger", push = 0.3},
	brawl_jab = {clip = "brawl_jab", from = 3.0, rate = 1.2, hurt = 6.0, tip = 6.0, does = "flinch", push = 0.2},
	brawl_cross = {clip = "brawl_cross", from = 3.0, rate = 1.2, hurt = 8.0, tip = 8.0, does = "flinch", push = 0.35},
	long_jab = {clip = "brawl_jab", from = 1.0, rate = 1.05, hurt = 6.0, tip = 7.0, does = "flinch", push = 0.3},
	straight = {clip = "brawl_cross", from = 1.0, rate = 1.05, hurt = 9.0, tip = 9.0, does = "stagger", push = 0.4},
	front = {clip = "brawl_front", from = 2.0, rate = 1.15, hurt = 12.0, tip = 15.0, does = "stagger", push = 1.3, big = true, kick = true},
	round = {clip = "brawl_mid", from = 2.0, rate = 1.2, hurt = 14.0, tip = 14.0, does = "spin", push = 0.6, big = true, kick = true},
	side = {clip = "brawl_side", from = 3.0, rate = 1.15, hurt = 15.0, tip = 20.0, does = "down", push = 2.2, big = true, kick = true},
	lunge = {clip = "karate_lunge", from = 3.0, rate = 1.1, hurt = 14.0, tip = 18.0, does = "stagger", push = 1.0, big = true},
	high = {clip = "brawl_high", from = 2.0, rate = 1.15, hurt = 16.0, tip = 16.0, does = "down", push = 0.8, big = true, kick = true},
	mid = {clip = "kick_mid_left", from = 8.0, rate = 1.25, hurt = 12.0, tip = 13.0, does = "stagger", push = 0.6, kick = true},
	mid_l = {clip = "kick_front_left", from = 7.0, rate = 1.25, hurt = 12.0, tip = 13.0, does = "stagger", push = 0.7, kick = true},
	low = {clip = "brawl_low", from = 3.0, rate = 1.25, hurt = 7.0, tip = 12.0, does = "sweep", push = 0.1, kick = true, low = true},
	low_l = {clip = "kick_low_left", from = 3.0, rate = 1.15, hurt = 6.0, tip = 10.0, does = "flinch", push = 0.1, kick = true, low = true},
	body_l = {clip = "brawl_body_left", from = 2.0, rate = 1.2, hurt = 9.0, tip = 12.0, does = "stagger", push = 0.25},
	elbow = {clip = "brawl_elbow", from = 1.0, rate = 1.15, hurt = 13.0, tip = 17.0, does = "spin", push = 0.5, big = true},
	knee = {clip = "brawl_knee", from = 2.0, rate = 1.15, hurt = 13.0, tip = 20.0, does = "stagger", push = 0.6, big = true, kick = true},
	fly = {clip = "kick_jump_2", from = 8.0, rate = 1.3, hurt = 18.0, tip = 22.0, does = "down", push = 2.4, big = true, kick = true},
	fly_run = {clip = "kick_jump_run", from = 17.0, rate = 1.3, hurt = 18.0, tip = 22.0, does = "down", push = 2.4, big = true, kick = true},
	# the first one at somebody at your side, behind you or further off, when the stick picks them
	swat = {clip = "brawl_hook_left", from = 2.0, rate = 1.3, hurt = 6.0, tip = 7.0, does = "flinch", push = 0.3},
	snap = {clip = "kick_mid_left", from = 9.0, rate = 1.35, hurt = 7.0, tip = 8.0, does = "flinch", push = 0.6, kick = true},
	whirl = {clip = "brawl_elbow", from = 2.0, rate = 1.25, hurt = 7.0, tip = 9.0, does = "stagger", push = 0.5},
	heel = {clip = "brawl_side", from = 4.0, rate = 1.25, hurt = 8.0, tip = 10.0, does = "stagger", push = 1.2, kick = true},
	reach = {clip = "karate_lunge", from = 5.0, rate = 1.25, hurt = 7.0, tip = 8.0, does = "flinch", push = 0.4, big = true},
	leap = {clip = "kick_jump_run", from = 17.0, rate = 1.35, hurt = 9.0, tip = 11.0, does = "stagger", push = 1.2, big = true, kick = true},
	palm = {clip = "karate_lunge", from = 4.0, rate = 1.0, hurt = 34.0, tip = 45.0, does = "down", push = 4.5, big = true, fire = true},
	# with something in the hand
	swing = {clip = "sword_a_whole", from = 0.0, rate = 1.05, hurt = 13.0, tip = 13.0, does = "stagger", push = 0.5, hold = true},
	swing_b = {clip = "sword_b_whole", from = 0.0, rate = 1.05, hurt = 13.0, tip = 13.0, does = "stagger", push = 0.5, hold = true},
	smash = {clip = "sword_attack", from = 8.0, rate = 1.2, hurt = 18.0, tip = 20.0, does = "down", push = 0.5, big = true, hold = true},
	poke = {clip = "cut_thrust", from = 6.0, rate = 1.2, hurt = 14.0, tip = 12.0, does = "stagger", push = 0.5, hold = true},
	great = {clip = "great_diag", from = 9.0, rate = 1.25, hurt = 20.0, tip = 22.0, does = "down", push = 1.2, big = true, hold = true},
	great_b = {clip = "great_back", from = 5.0, rate = 1.2, hurt = 17.0, tip = 18.0, does = "stagger", push = 0.9, big = true, hold = true},
	over = {clip = "great_over", from = 11.0, rate = 1.25, hurt = 24.0, tip = 28.0, does = "down", push = 0.4, big = true, hold = true},
	thrust = {clip = "spear_thrust", from = 4.0, rate = 1.2, hurt = 11.0, tip = 12.0, does = "stagger", push = 0.8, hold = true},
	sweep = {clip = "spear_sweep", from = 5.0, rate = 1.2, hurt = 13.0, tip = 16.0, does = "stagger", push = 0.7, big = true, hold = true},
}
# What follows what when you press. l = light, h = heavy; a chain is what you pressed so far.
const CHAIN := {
	l = "jab", ll = "cross", lll = "hook", llll = "upper",
	h = "round", hh = "mid_l", hhh = "high",
	lh = "low", llh = "body", lllh = "side", hl = "elbow", hll = "upper_l", hhl = "lunge", lhl = "upper_l", lhh = "high", llhl = "knee", llhh = "front",
}
const NAMED := [["l l l l", "Four hands", "jab, cross, hook, uppercut"], ["l h", "Cut the grass", "jab, then a low kick that takes the legs"], ["l l h", "Hollow drum", "two hands high, one to the body"], ["l l l h", "Shut the door", "a side kick that sends them away"], ["h h h", "Three gates", "round kick, front kick, high kick"], ["h l l", "Turning mill", "round kick, elbow, uppercut"], ["l l h l", "Close quarters", "two hands, one to the body, then the knee"], ["ahead h", "Step in", "a long punch from outside their reach"], ["back h", "Off my step", "a kick to the stomach that makes room"], ["run h", "Swallow", "a flying kick"]]
# With something in the hand: one-handed things, long things
const ARMED := {one = {l = "swing", ll = "swing_b", lll = "smash", h = "smash", lh = "smash", llh = "poke", hl = "swing_b", hh = "poke"}, two = {l = "great_b", ll = "great", lll = "over", h = "great", lh = "over", llh = "over", hl = "great_b", hh = "over"}, staff = {l = "thrust", ll = "sweep", lll = "great", h = "sweep", lh = "over", llh = "over", hl = "thrust", hh = "over"}}
const THINGS := {pipe = {way = "one", long = [0.10, 0.62], lasts = 9, name = "Steel pipe"}, bat = {way = "two", long = [0.14, 0.68], lasts = 7, name = "Wooden bat"}, staff = {way = "staff", long = [0.12, 0.96], lasts = 14, name = "Staff"}, chef = {way = "one", long = [0.04, 0.27], lasts = 8, name = "Kitchen knife"}, cleaver = {way = "one", long = [0.04, 0.26], lasts = 99, name = "Cleaver"}, chopper = {way = "one", long = [0.04, 0.27], lasts = 8, name = "Vegetable cleaver"}}
