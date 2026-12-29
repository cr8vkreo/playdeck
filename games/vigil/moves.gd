extends RefCounted
# Every number of the fight. First how you move, then every blow.
const Clips := preload("res://motion/moves.gd")
# ---- How you go. Metres a second, and metres a second more each second.
const GO := {
	walk = 1.9, run = 4.2, sprint = 6.2,
	side = 3.4, back = 3.0,                # with your eyes on a foe
	guard = 2.1, drink = 1.3,
	gentle = 0.55,                         # up to this far the stick only walks
	start = 17.0, stop = 21.0, pivot = 28.0,          # 0.25 s to a full run, 0.20 s to a stand
	turn = 10.0, turn_eyes = 12.0,         # radians a second
	about = 0.35,                          # of the speed while you still look the other way
	lean = 0.007, lean_turn = 0.010, lean_most = 0.13,          # how the trunk shows it
}
# ---- Breath. `again`: how long after the last effort it comes back, `dry`: when there was none left.
const BREATH := {back = 45.0, guarded = 16.0, again = 0.45, dry = 1.0, sprint = 11.0, roll = 16, backstep = 9}
const MEMORY := 0.35                     # a press is kept this long, the newest wins
const PARRY := 0.20                      # a shield raised this late throws the blow back
const COUNTER := 0.60                    # after a blocked blow, a heavy one within this is the strong answer
const SHIELD_UP := 0.10                  # but not in the first moment, while the arm still shakes
const GRACE := {hit = 0.40, up = 0.30}   # nothing can hurt you again so soon after a blow, and after getting up
const HELD := {hit = 0.055, big = 0.085, block = 0.05, deep = 0.12, hurt = 0.06}          # both stop when a blow lands
# ---- The blows.
# parts: [clip, from, to, how long it takes]. One whole clip at its own speed looks best.
# hits: [from, to] in seconds: when the blade cuts. go: [from, to, metres forward].
# dmg, poise (how much it shakes), knock (1 stumble, 2 knocked down), cost (stamina).
# out: from when you may roll away. next: from when the next blow may follow. walk: from when you may
# walk or raise the shield (left out: with `out`). hold_at, hold: where a heavy one waits, how long at most.
# aim: [from, to]: the weapon points straight ahead. does: [when, what, ...].
static var YOU := {
	sword_l1 = {parts = [["cut_right", 0.0, 1.10, 1.10]], hits = [[0.28, 0.44]], go = [[0.08, 0.34, 0.6]], dmg = 1.0, poise = 18, cost = 14, out = 0.46, next = 0.50, walk = 0.62, held = 0.05},
	sword_l2 = {parts = [["cut_left", 0.0, 1.06, 1.06]], hits = [[0.28, 0.44]], go = [[0.08, 0.34, 0.6]], dmg = 1.05, poise = 18, cost = 14, out = 0.46, next = 0.50, walk = 0.62, held = 0.05},
	sword_l3 = {parts = [["cut_down", 0.0, 1.20, 1.20]], hits = [[0.38, 0.54]], go = [[0.14, 0.46, 0.9]], dmg = 1.6, poise = 32, cost = 14, out = 0.62, next = 0.72, walk = 0.80, held = 0.07},
	sword_h = {parts = [["sword_attack", 0.0, 1.50, 1.50]], hits = [[0.50, 0.68]], go = [[0.36, 0.60, 1.1]], hold_at = 0.36, hold = 0.60, dmg = 2.0, poise = 42, cost = 25, out = 0.80, next = 0.88, walk = 0.95, held = 0.10},
	sword_run = {parts = [["cut_thrust", 0.06, 1.13, 1.07]], hits = [[0.24, 0.46]], go = [[0.0, 0.40, 2.4]], dmg = 1.35, poise = 28, cost = 18, out = 0.58, next = 0.64, walk = 0.72, held = 0.07},
	sword_roll = {parts = [["cut_low", 0.06, 1.20, 1.14]], hits = [[0.22, 0.42]], go = [[0.0, 0.32, 0.9]], dmg = 1.0, poise = 18, cost = 14, out = 0.46, next = 0.50, walk = 0.62, held = 0.05},
	sword_counter = {parts = [["cut_up", 0.04, 1.10, 1.06]], hits = [[0.24, 0.42]], go = [[0.04, 0.32, 0.8]], dmg = 1.7, poise = 60, cost = 20, out = 0.58, next = 0.64, walk = 0.75, held = 0.10},
	great_l1 = {parts = [["great_diag", 0.0, 0.533, 0.36], ["great_diag", 0.533, 0.733, 0.16], ["great_diag", 0.733, 1.533, 0.62]], hits = [[0.35, 0.54]], go = [[0.22, 0.50, 1.0]], dmg = 1.75, poise = 45, cost = 26, next = 0.74, out = 0.80, tough = [0.2, 0.55]},
	great_l2 = {parts = [["great_back", 0.05, 0.367, 0.30], ["great_back", 0.367, 0.533, 0.16], ["great_back", 0.533, 1.4, 0.58]], hits = [[0.29, 0.48]], go = [[0.18, 0.44, 1.0]], dmg = 1.8, poise = 45, cost = 26, next = 0.70, out = 0.76, tough = [0.15, 0.5]},
	great_l3 = {parts = [["great_over", 0.05, 0.633, 0.48], ["great_over", 0.633, 0.80, 0.14], ["great_over", 0.80, 1.733, 0.78]], hits = [[0.47, 0.65]], go = [[0.32, 0.60, 1.3]], dmg = 2.4, poise = 70, cost = 32, next = 1.08, out = 1.05, tough = [0.25, 0.65], does = [[0.61, "thud", 0.6]]},
	great_h = {parts = [["great_over", 0.0, 0.60, 0.62], ["great_over", 0.60, 0.80, 0.16], ["great_over", 0.80, 1.733, 0.72]], hits = [[0.61, 0.81]], go = [[0.52, 0.78, 1.4]], hold = 0.60, dmg = 2.8, poise = 90, cost = 38, next = 1.18, out = 1.15, tough = [0.3, 0.85], does = [[0.77, "thud", 0.8]]},
	great_run = {parts = [["great_thrust", 0.0, 0.433, 0.24], ["great_thrust", 0.433, 0.60, 0.14], ["great_thrust", 0.60, 1.267, 0.62]], hits = [[0.20, 0.46]], go = [[0.0, 0.44, 3.2]], dmg = 2.1, poise = 60, cost = 28, next = 0.85, out = 0.85, tough = [0.1, 0.5]},
	spear_l1 = {parts = [["cut_poke", 0.0, 0.167, 0.12], ["cut_poke", 0.167, 0.30, 0.10], ["cut_poke", 0.30, 0.80, 0.36]], hits = [[0.11, 0.28]], go = [[0.05, 0.24, 0.8]], aim = [0.0, 0.44], dmg = 0.92, poise = 14, cost = 14, next = 0.36, out = 0.38},
	spear_l2 = {parts = [["cut_thrust", 0.08, 0.367, 0.16], ["cut_thrust", 0.367, 0.50, 0.11], ["cut_thrust", 0.50, 1.133, 0.40]], hits = [[0.15, 0.34]], go = [[0.06, 0.28, 0.9]], aim = [0.0, 0.50], dmg = 0.98, poise = 16, cost = 14, next = 0.42, out = 0.42},
	spear_l3 = {parts = [["cut_right", 0.0, 0.30, 0.20], ["cut_right", 0.30, 0.57, 0.20], ["cut_right", 0.57, 1.1, 0.44]], hits = [[0.20, 0.41]], go = [[0.08, 0.34, 0.8]], dmg = 1.3, poise = 26, cost = 20, next = 0.58, out = 0.60},
	spear_h = {parts = [["cut_thrust", 0.0, 0.333, 0.42], ["cut_thrust", 0.333, 0.467, 0.12], ["cut_thrust", 0.467, 0.60, 0.14], ["cut_thrust", 0.60, 1.133, 0.36]], hits = [[0.42, 0.62]], go = [[0.38, 0.62, 2.4]], aim = [0.05, 0.75], hold = 0.38, dmg = 1.8, poise = 36, cost = 26, next = 0.82, out = 0.84},
	spear_run = {parts = [["cut_thrust", 0.10, 0.367, 0.12], ["cut_thrust", 0.367, 0.50, 0.14], ["cut_thrust", 0.50, 0.60, 0.16], ["cut_thrust", 0.60, 1.133, 0.36]], hits = [[0.08, 0.44]], go = [[0.0, 0.42, 3.8]], aim = [0.0, 0.6], dmg = 1.4, poise = 28, cost = 20, next = 0.62, out = 0.62},
	stab = {parts = [["stab_back_a", 0.0, 1.9, 1.75]], hits = [], dmg = 4.6, poise = 0, cost = 0, next = 1.30, out = 1.20, safe = true, does = [[0.40, "pierce"]]},
	riposte = {parts = [["cut_thrust", 0.0, 0.367, 0.26], ["cut_thrust", 0.367, 0.467, 0.10], ["cut_thrust", 0.467, 0.60, 0.40], ["cut_thrust", 0.60, 1.133, 0.32]], hits = [], dmg = 3.4, poise = 0, cost = 0, next = 1.0, out = 0.95, safe = true, does = [[0.34, "pierce"]]},
	riposte_great = {parts = [["great_thrust", 0.0, 0.433, 0.26], ["great_thrust", 0.433, 0.533, 0.10], ["great_thrust", 0.533, 0.633, 0.40], ["great_thrust", 0.633, 1.267, 0.34]], hits = [], dmg = 3.4, poise = 0, cost = 0, next = 1.0, out = 0.95, safe = true, does = [[0.34, "pierce"]]},
	riposte_spear = {parts = [["cut_thrust", 0.0, 0.367, 0.26], ["cut_thrust", 0.367, 0.467, 0.10], ["cut_thrust", 0.467, 0.60, 0.40], ["cut_thrust", 0.60, 1.133, 0.32]], hits = [], aim = [0.02, 0.9], dmg = 3.4, poise = 0, cost = 0, next = 1.0, out = 0.95, safe = true, does = [[0.34, "pierce"]]},
}
# Where the one who stabs stands, seen from the back he is behind; from the pair in the library.
const BEHIND := Vector3(0, 0, 0.80)
# safe: when nothing hits you. blow, next, leave: from when a blow, a new roll, a step may follow.
static var ROLL := {parts = [["roll_forward", 0.06, 1.05, 0.62], ["roll_forward", 1.05, 1.35, 0.14]], safe = [0.0, 0.45], far = 4.3, time = 0.76, blow = 0.58, next = 0.68}
static var STEP := {parts = [["cut_idle", 0.0, 0.4, 0.40]], safe = [0.0, 0.25], far = 1.9, time = 0.40, blow = 0.32, next = 0.36}
static var STEP_BIG := {parts = [["great_idle", 0.0, 0.4, 0.40]], safe = [0.0, 0.25], far = 1.9, time = 0.40, blow = 0.32, next = 0.36}
# What foes can do. near, far: from which distance it is used. turn: how fast they
# follow you while they wind up. parry: false for what a shield cannot send back.
static var FOE := {
	husk_swipe = {parts = [["claw", 0.0, 0.50, 0.72], ["claw", 0.50, 0.80, 0.24], ["claw", 0.80, 1.8, 0.75]], hits = [[0.74, 0.94]], go = [[0.6, 0.92, 1.0]], dmg = 17, near = 0.0, far = 2.2, turn = 3.0},
	husk_chop = {parts = [["cut_down", 0.0, 0.367, 0.80], ["cut_down", 0.367, 0.533, 0.22], ["cut_down", 0.533, 1.2, 0.95]], hits = [[0.82, 1.04]], go = [[0.68, 1.00, 2.0]], dmg = 24, near = 1.5, far = 3.6, turn = 2.2},
	husk_flurry = {parts = [["claw", 0.2, 0.50, 0.50], ["claw", 0.50, 0.80, 0.22], ["claw", 0.80, 0.45, 0.34], ["claw", 0.50, 0.80, 0.22], ["claw", 0.80, 1.8, 0.8]], hits = [[0.52, 0.72], [1.08, 1.28]], go = [[0.4, 0.7, 0.9], [0.95, 1.26, 0.9]], dmg = 14, near = 0.0, far = 2.0, turn = 3.0},
	sold_cut = {parts = [["cut_right", 0.0, 0.30, 0.55], ["cut_right", 0.30, 0.57, 0.24], ["cut_right", 0.57, 1.1, 0.70]], hits = [[0.56, 0.80]], go = [[0.42, 0.76, 1.2]], dmg = 20, near = 0.0, far = 2.8, turn = 3.0},
	sold_two = {parts = [["cut_right", 0.0, 0.30, 0.52], ["cut_right", 0.30, 0.57, 0.24], ["cut_right", 0.57, 0.68, 0.10], ["cut_left", 0.0, 0.30, 0.32], ["cut_left", 0.30, 0.53, 0.22], ["cut_left", 0.53, 1.06, 0.75]], hits = [[0.53, 0.77], [1.19, 1.41]], go = [[0.4, 0.74, 1.2], [1.0, 1.36, 1.1]], dmg = 18, near = 0.0, far = 2.8, turn = 2.6},
	sold_over = {parts = [["cut_down", 0.0, 0.367, 0.85], ["cut_down", 0.367, 0.533, 0.20], ["cut_down", 0.533, 1.2, 0.97]], hits = [[0.87, 1.06]], go = [[0.74, 1.02, 1.8]], dmg = 30, near = 1.0, far = 3.6, turn = 2.0},
	sold_bash = {parts = [["shield_dash", 0.0, 0.10, 0.50], ["shield_dash", 0.10, 0.55, 0.34], ["shield_dash", 0.55, 1.1, 0.6]], hits = [[0.52, 0.80]], go = [[0.48, 0.80, 2.6]], bash = 1.1, dmg = 14, knock = 1, near = 1.4, far = 4.0, turn = 2.0, drain = 34},
	knight_sweep = {parts = [["great_diag", 0.0, 0.533, 0.95], ["great_diag", 0.533, 0.733, 0.25], ["great_diag", 0.733, 1.533, 0.85]], hits = [[0.96, 1.22]], go = [[0.76, 1.16, 1.6]], dmg = 33, knock = 1, near = 0.0, far = 3.6, turn = 2.2},
	knight_three = {parts = [["great_diag", 0.0, 0.533, 0.80], ["great_diag", 0.533, 0.733, 0.25], ["great_diag", 0.733, 0.90, 0.14], ["great_back", 0.0, 0.367, 0.44], ["great_back", 0.367, 0.533, 0.24], ["great_back", 0.533, 0.70, 0.12], ["great_over", 0.0, 0.633, 0.78], ["great_over", 0.633, 0.80, 0.18], ["great_over", 0.80, 1.733, 1.10]], hits = [[0.81, 1.07], [1.64, 1.89], [2.78, 2.98]], go = [[0.62, 1.02, 1.4], [1.45, 1.84, 1.4], [2.5, 2.92, 1.6]], dmg = 30, knock = 1, near = 0.0, far = 3.6, turn = 1.8, does = [[2.94, "thud", 0.8]]},
	knight_chop = {parts = [["great_over", 0.0, 0.60, 1.10], ["great_over", 0.60, 0.80, 0.22], ["great_over", 0.80, 1.733, 1.10]], hits = [[1.12, 1.34]], go = [[0.95, 1.30, 2.0]], dmg = 44, knock = 2, near = 1.0, far = 4.2, turn = 2.0, parry = false, does = [[1.30, "thud", 1.0]]},
	# Bellward: heavy, and everything rings.
	# metres: `go` and `near` are real metres, whatever his size. turns: [from, to, how fast he follows you].
	# reach_you: [when, how far it goes by itself, how close he wants to be, shortest steps]: a run whose steps fit the way to you.
	# open: from here on he only stands there. dmgs, parries: one for each cut. one: a cut and its wave are one blow.
	bw_side = {parts = [["great_diag", 0.0, 0.533, 0.95], ["great_diag", 0.533, 0.733, 0.25], ["great_diag", 0.733, 1.533, 1.50]], hits = [[0.95, 1.20]], go = [[0.72, 1.16, 1.6]], dmg = 25, knock = 1, near = 0.0, far = 3.5, metres = true, turns = [[0.0, 0.70, 2.0], [2.30, 2.70, 2.0]], open = 1.20},
	bw_two = {parts = [["great_back", 0.0, 0.367, 0.85], ["great_back", 0.367, 0.533, 0.25], ["great_back", 0.533, 0.75, 0.20], ["great_diag", 0.15, 0.533, 0.45], ["great_diag", 0.533, 0.733, 0.25], ["great_diag", 0.733, 1.533, 1.60]], hits = [[0.85, 1.10], [1.75, 2.00]], go = [[0.62, 1.06, 1.4], [1.52, 1.96, 1.4]], dmg = 18, dmgs = [22, 25], knock = 1, near = 0.0, far = 3.5, metres = true, turns = [[0.0, 0.60, 2.0], [1.10, 1.50, 1.5], [3.20, 3.60, 2.0]], open = 2.00},
	bw_slam = {parts = [["great_over", 0.0, 0.633, 1.20], ["great_over", 0.633, 0.80, 0.18], ["great_over", 0.80, 1.733, 2.20]], hits = [[1.20, 1.38]], go = [[0.95, 1.34, 1.5]], dmg = 34, drain = 25, knock = 2, near = 0.5, far = 4.0, metres = true, turns = [[0.0, 0.95, 2.0], [3.18, 3.58, 2.0]], open = 1.38, parry = false, one = true, rests = 8.0, does = [[1.33, "wave", 5.0, 18.0]]},
	bw_leap = {parts = [["jump_ninja_start", 0.0, 0.5, 0.80], ["great_over", 0.15, 0.633, 0.68], ["great_over", 0.633, 0.80, 0.18], ["great_over", 0.80, 1.733, 2.20]], hits = [[1.48, 1.66]], leap = [0.80, 1.60, 3.0], short = 1.4, dmg = 32, drain = 25, knock = 2, near = 5.0, far = 11.0, metres = true, turns = [[0.0, 0.80, 2.0], [3.46, 3.86, 2.0]], open = 1.66, parry = false, one = true, rests = 8.0, does = [[1.61, "wave", 6.0, 18.0]]},
	bw_rush = {parts = [["shield_dash", 0.0, 0.10, 0.85], ["sprint", 0.0, 0.633, 0.66], ["great_diag", 0.35, 0.533, 0.14], ["great_diag", 0.533, 0.733, 0.22], ["great_diag", 0.733, 1.533, 2.00]], hits = [[1.65, 1.87]], go = [[0.85, 1.76, 8.0]], dmg = 28, drain = 15, knock = 2, near = 6.0, far = 13.0, metres = true, turns = [[0.0, 0.85, 2.0], [0.85, 1.40, 0.8], [3.47, 3.87, 2.0]], open = 1.87, rests = 8.0, reach_you = [0.85, 7.4, 1.2, 0.55], does = [[0.45, "scrape"], [0.70, "scrape"], [1.84, "thud", 0.9]]},
	bw_toll = {parts = [["cast_start", 0.0, 0.53, 0.70], ["cast_hold", 0.0, 0.60, 0.60], ["cast_shoot", 0.0, 0.5, 0.40], ["cast_hold", 0.0, 0.40, 0.40], ["cast_shoot", 0.0, 0.5, 0.50], ["cast_hold", 0.0, 1.07, 1.07], ["cast_end", 0.0, 0.43, 0.43]], hits = [], dmg = 18, near = 3.0, far = 9.0, metres = true, turns = [[0.0, 1.05, 1.0], [3.70, 4.10, 2.0]], open = 2.10, parry = false, one_hand = [0.35, 2.60], rests = 14.0, does = [[0.30, "glow"], [1.30, "toll", 9.0, 22.0], [2.10, "toll", 9.0, 22.0]]},
	bw_three = {parts = [["great_diag", 0.0, 0.533, 0.85], ["great_diag", 0.533, 0.733, 0.25], ["great_diag", 0.733, 0.95, 0.20], ["great_back", 0.05, 0.367, 0.42], ["great_back", 0.367, 0.533, 0.25], ["great_back", 0.533, 0.75, 0.20], ["great_over", 0.10, 0.60, 0.55], ["great_over", 0.60, 0.633, 0.25], ["great_over", 0.633, 0.80, 0.20], ["great_over", 0.80, 1.733, 2.00]], hits = [[0.85, 1.10], [1.72, 1.97], [2.97, 3.17]], go = [[0.62, 1.06, 1.3], [1.50, 1.93, 1.3], [2.72, 3.12, 1.2]], dmg = 18, dmgs = [22, 22, 28], parries = [true, true, false], knock = 1, near = 0.0, far = 3.5, metres = true, turns = [[0.0, 0.60, 2.0], [1.10, 1.47, 1.5], [1.97, 2.72, 1.5], [4.77, 5.17, 2.0]], open = 3.17, does = [[2.57, "glint"], [3.13, "thud", 0.7]]},
	bw_drag = {parts = [["great_low", 0.0, 0.60, 0.95], ["great_low", 0.60, 0.867, 0.30], ["great_low", 0.867, 2.60, 1.70]], hits = [[0.95, 1.25]], go = [[0.70, 1.20, 2.2]], dmg = 25, knock = 1, near = 0.0, far = 3.5, metres = true, turns = [[0.0, 0.70, 2.0], [2.55, 2.95, 2.0]], open = 1.25, parry = false, scrape = [0.25, 0.95]},
	bw_rouse = {parts = [["fix_kneel", 0.0, 0.7, 0.70], ["fix_kneel", 0.7, 1.4, 0.90], ["fix_kneel", 4.4, 5.2, 1.00]], hits = [], dmg = 0, near = 0.0, far = 99.0, metres = true, turns = [], open = 0.0, firm = true, does = [[0.50, "glow"], [1.05, "rouse"]]},
	# Maren: quick, wet, never where you just looked.
	mar_cut = {parts = [["cut_right", 0.0, 0.30, 0.52], ["cut_right", 0.30, 0.57, 0.21], ["cut_right", 0.57, 1.1, 0.46]], hits = [[0.53, 0.74]], go = [[0.38, 0.70, 2.0]], dmg = 24, near = 0.0, far = 4.0, turn = 4.0},
	mar_three = {parts = [["cut_right", 0.0, 0.30, 0.50], ["cut_right", 0.30, 0.57, 0.20], ["cut_left", 0.06, 0.30, 0.26], ["cut_left", 0.30, 0.53, 0.20], ["cut_thrust", 0.0, 0.367, 0.44], ["cut_thrust", 0.367, 0.50, 0.14], ["cut_thrust", 0.50, 0.60, 0.10], ["cut_thrust", 0.60, 1.133, 0.66]], hits = [[0.50, 0.71], [0.96, 1.17], [1.59, 1.82]], go = [[0.36, 0.68, 1.7], [0.82, 1.12, 1.5], [1.45, 1.78, 2.4]], dmg = 21, near = 0.0, far = 4.0, turn = 3.4},
	mar_dash = {parts = [["cut_thrust", 0.0, 0.333, 0.70], ["cut_thrust", 0.333, 0.467, 0.09], ["cut_thrust", 0.467, 0.56, 0.41], ["cut_thrust", 0.56, 1.133, 0.65]], hits = [[0.72, 1.12]], go = [[0.70, 1.10, 9.0]], dmg = 30, knock = 1, near = 4.0, far = 13.0, turn = 5.0, does = [[0.1, "gleam"]]},
	mar_spin = {parts = [["sword_heavy_combo", 0.0, 0.07, 0.62], ["sword_heavy_combo", 0.07, 0.65, 0.32], ["sword_heavy_combo", 0.65, 1.00, 0.18], ["sword_heavy_combo", 1.00, 1.36, 0.26], ["sword_heavy_combo", 1.36, 1.75, 0.60]], hits = [[0.68, 0.94], [1.10, 1.38]], go = [[0.5, 0.9, 1.4], [1.0, 1.36, 1.8]], dmg = 25, near = 0.0, far = 3.6, turn = 2.4, does = [[1.30, "wave", 5.0, 14.0]]},
	mar_wave = {parts = [["cut_left", 0.0, 0.30, 0.72], ["cut_left", 0.30, 0.53, 0.22], ["cut_left", 0.53, 1.06, 0.64]], hits = [], dmg = 26, near = 5.0, far = 18.0, turn = 5.0, does = [[0.1, "gleam"], [0.82, "cut", 0.0]]},
	mar_waves = {parts = [["cut_left", 0.0, 0.30, 0.66], ["cut_left", 0.30, 0.53, 0.22], ["cut_right", 0.05, 0.30, 0.28], ["cut_right", 0.30, 0.57, 0.22], ["cut_up", 0.0, 0.30, 0.38], ["cut_up", 0.30, 0.53, 0.20], ["cut_up", 0.53, 1.06, 0.75]], hits = [], dmg = 24, near = 4.0, far = 18.0, turn = 5.0, does = [[0.1, "gleam"], [0.76, "cut", 0.0], [1.26, "cut", 0.0], [1.86, "cut", 0.32], [1.86, "cut", -0.32]]},
	mar_back = {parts = [["cut_idle", 0.0, 0.5, 0.50]], hits = [], go = [[0.0, 0.36, -2.6, "hop"]], dmg = 0, near = 0.0, far = 2.6, turn = 6.0, safe = true},
	mar_mist = {parts = [["cast_start", 0.0, 0.53, 0.45], ["cast_hold", 0.0, 0.5, 0.85], ["cut_down", 0.10, 0.367, 0.44], ["cut_down", 0.367, 0.533, 0.18], ["cut_down", 0.533, 1.2, 0.85]], hits = [[1.75, 1.94]], go = [[1.62, 1.90, 1.6]], dmg = 36, knock = 1, near = 0.0, far = 18.0, turn = 7.0, does = [[0.40, "vanish"], [1.10, "appear"], [1.90, "wave", 4.5, 12.0]]},
	# The first keeper: late blows and long fire.
	king_cut = {parts = [["great_diag", 0.0, 0.533, 0.85], ["great_diag", 0.533, 0.733, 0.25], ["great_diag", 0.733, 1.533, 0.70]], hits = [[0.86, 1.12]], go = [[0.66, 1.06, 2.0]], dmg = 34, knock = 1, near = 0.0, far = 4.6, turn = 2.8},
	king_three = {parts = [["great_diag", 0.0, 0.533, 0.68], ["great_diag", 0.533, 0.733, 0.25], ["great_diag", 0.733, 0.90, 0.12], ["great_back", 0.0, 0.367, 0.38], ["great_back", 0.367, 0.533, 0.22], ["great_back", 0.533, 0.70, 0.12], ["great_over", 0.0, 0.633, 0.95], ["great_over", 0.633, 0.80, 0.18], ["great_over", 0.80, 1.733, 0.95]], hits = [[0.69, 0.95], [1.44, 1.67], [2.73, 2.92]], go = [[0.50, 0.90, 1.8], [1.26, 1.62, 1.8], [2.5, 2.88, 2.4]], dmg = 32, knock = 1, near = 0.0, far = 4.6, turn = 2.2, does = [[2.89, "line", 9.0]]},
	king_late = {parts = [["great_over", 0.0, 0.55, 0.70], ["great_over", 0.55, 0.60, 0.62], ["great_over", 0.60, 0.80, 0.18], ["great_over", 0.80, 1.733, 0.95]], hits = [[1.34, 1.52]], go = [[1.20, 1.48, 3.0]], dmg = 44, knock = 2, near = 0.0, far = 5.5, turn = 3.2, does = [[1.50, "line", 8.0]]},
	king_thrust = {parts = [["great_thrust", 0.0, 0.433, 0.78], ["great_thrust", 0.433, 0.60, 0.16], ["great_thrust", 0.60, 0.70, 0.12], ["great_thrust", 0.70, 1.267, 0.68]], hits = [[0.78, 1.04]], go = [[0.76, 1.02, 5.0]], dmg = 36, knock = 1, near = 2.5, far = 7.5, turn = 3.4},
	king_leap = {parts = [["jump_ninja_start", 0.0, 0.5, 0.60], ["great_over", 0.15, 0.60, 0.62], ["great_over", 0.60, 0.80, 0.18], ["great_over", 0.80, 1.733, 1.10]], hits = [[1.22, 1.42]], leap = [0.48, 1.36, 4.2], dmg = 50, knock = 2, near = 5.0, far = 15.0, turn = 4.0, parry = false, does = [[1.38, "fire", 8.0, 28.0]]},
	king_lamps = {parts = [["cast_start", 0.0, 0.53, 0.60], ["cast_hold", 0.0, 1.2, 1.30], ["cast_end", 0.0, 0.43, 0.60]], hits = [], dmg = 20, near = 3.0, far = 20.0, turn = 3.0, does = [[0.55, "ember", -0.9], [0.80, "ember", -0.3], [1.05, "ember", 0.3], [1.30, "ember", 0.9], [1.55, "ember", 0.0]]},
	king_ring = {parts = [["fix_kneel", 0.0, 0.7, 0.70], ["fix_kneel", 0.7, 1.4, 0.90], ["fix_kneel", 4.4, 5.2, 0.80]], hits = [], dmg = 30, near = 0.0, far = 6.0, turn = 1.0, parry = false, does = [[0.6, "glow"], [1.20, "fire", 6.0, 26.0], [1.60, "fire", 10.0, 26.0]]},
}
# clip words: idle, walk and run say how they stand and go.
static var KIND := {
	husk = {name = "Husk", hp = 62, poise = 16, size = 1.0, right = "axe", left = "", walk = 1.15, run = 3.1, idle = "idle_undead", walks = ["walk_undead_stiff", "walk_undead", "jog_soft"], sees = 9.0, light = 45, moves = [["husk_swipe", 3], ["husk_chop", 3], ["husk_flurry", 2]], rest = [0.7, 1.9]},
	soldier = {name = "Garrison", hp = 100, poise = 34, size = 1.0, right = "rust", left = "plank", walk = 1.4, run = 3.6, idle = "cut_idle", carry = "cut_idle", sees = 11.0, light = 110, guard = 0.55, moves = [["sold_cut", 3], ["sold_two", 3], ["sold_over", 2], ["sold_bash", 2]], rest = [0.8, 2.2]},
	knight = {name = "Tide Knight", hp = 230, poise = 80, size = 1.14, right = "great", left = "", walk = 1.4, run = 3.3, idle = "great_idle", carry = "great_idle", sees = 12.0, light = 320, tough = true, moves = [["knight_sweep", 3], ["knight_three", 2], ["knight_chop", 3]], rest = [0.9, 2.0]},
	# second: at how much health the second half begins. hurry, pace: how much shorter he rests and quicker he moves then.
	# mend: [after how long his stance comes back, how much a second]. thrown: what a parry takes from it. down, pierced: how long he stays there.
	# first, then: blows in a fixed order, at the start of each half. far_ones: never two of these in a row.
	bellward = {name = "Bellward", under = "Who Rang Too Late", hp = 1150, poise = 240, size = 1.55, right = "bell", left = "", walk = 1.7, run = 4.0, idle = "great_idle", carry = "great_idle", light = 1500, tough = true,
		moves = [["bw_side", 3], ["bw_two", 3], ["bw_slam", 2], ["bw_leap", 3], ["bw_rush", 3]], more = [["bw_side", 2], ["bw_two", 2], ["bw_slam", 2], ["bw_leap", 2], ["bw_rush", 2], ["bw_toll", 2], ["bw_three", 3], ["bw_drag", 3]],
		first = ["bw_side", "bw_slam", "bw_two"], then = ["bw_toll", "bw_drag", "bw_three"], far_ones = ["bw_leap", "bw_rush", "bw_toll"],
		rest = [0.5, 1.3], least = 1.0, gap = [2.5, 3.5], circle = 1.7, near = 2.3, step_back = 1.2, bored = 4.0, bored_at = 5.0, wait_up = 0.60,
		second = 0.50, hurry = 1.0, pace = 0.0, mend = [6.0, 20.0], thrown = 80.0, down = 3.0, pierced = 1.90, turn = "bw_rouse"},
	maren = {name = "Maren", under = "Choir of the Drowned", hp = 1100, poise = 95, size = 1.18, right = "tide", left = "", walk = 2.0, run = 5.0, idle = "cut_idle", carry = "cut_idle", light = 2600, tough = true, moves = [["mar_cut", 2], ["mar_three", 3], ["mar_dash", 4], ["mar_spin", 2], ["mar_wave", 3], ["mar_back", 2]], more = [["mar_three", 3], ["mar_dash", 4], ["mar_spin", 3], ["mar_waves", 4], ["mar_back", 1], ["mar_mist", 4]], rest = [0.45, 1.3], turn = "mar_mist"},
	king = {name = "Osric", under = "First Keeper of the Lamp", hp = 1500, poise = 140, size = 1.42, right = "ember", left = "", walk = 1.8, run = 4.6, idle = "great_idle", carry = "great_idle", light = 5000, tough = true, moves = [["king_cut", 3], ["king_three", 3], ["king_late", 3], ["king_thrust", 3], ["king_leap", 3]], more = [["king_three", 3], ["king_late", 3], ["king_thrust", 2], ["king_leap", 4], ["king_lamps", 4], ["king_ring", 3]], rest = [0.5, 1.4], turn = "king_ring"},
}
const ARMS := {
	sword = {name = "Sword and Shield", words = "Quick cuts, and a shield that turns blows aside", dmg = 25.0, left = "shield", guard = 0.82, low = 0.10, high = 0.98, idle = "sword_idle"},
	great = {name = "Greatsword", words = "Slow and heavy. Breaks a stance and does not flinch", dmg = 27.0, left = "", guard = 0.55, low = 0.15, high = 1.42, idle = "sword_idle"},
	spear = {name = "Lamplighter's Spear", words = "Reaches far, behind a raised shield", dmg = 23.0, left = "shield", guard = 0.76, low = 0.30, high = 1.42, idle = "sword_idle"},
}
const ORDER := ["sword", "great", "spear"]
static func length(m: Dictionary) -> float:
	var t := 0.0
	for p: Array in m.parts: t += p[3]
	return t
# Where a move is in its clips after t seconds: [clip, time in it, how fast that runs].
static func at(m: Dictionary, t: float) -> Array:
	for p: Array in m.parts:
		if t <= p[3]: return [p[0], lerpf(p[1], p[2], t / p[3]), (p[2] - p[1]) / p[3]]
		t -= p[3]
	var z: Array = m.parts[-1]
	return [z[0], z[2], 0.0]
# ---- Newer movements. Whatever is in motion/moves.txt takes the place of what stands above; nothing waits for it.
static var SIDES: Array = []             # legs that really go sideways and backwards
# own: the steps are in the movement itself, and it takes the body along.
static var LATER := {
	sword_l1 = {parts = [["ds_cut_1", 0.0, 1.10, 1.10]], own = true, hits = [[0.235, 0.36]], dmg = 1.0, poise = 18, cost = 14, out = 0.42, next = 0.46, walk = 0.60, held = 0.05},
	sword_l2 = {parts = [["ds_cut_2", 0.0, 1.10, 1.10]], own = true, hits = [[0.225, 0.36]], dmg = 1.05, poise = 18, cost = 14, out = 0.42, next = 0.46, walk = 0.60, held = 0.05},
	sword_l3 = {parts = [["ds_cut_3", 0.0, 1.50, 1.50]], own = true, hits = [[0.35, 0.48]], dmg = 1.6, poise = 32, cost = 14, out = 0.62, next = 0.72, walk = 0.80, held = 0.07},
	sword_h = {parts = [["ds_heavy", 0.0, 1.50, 1.50]], own = true, hits = [[0.55, 0.69]], hold_at = 0.40, hold = 0.60, dmg = 2.0, poise = 42, cost = 25, out = 0.80, next = 0.88, walk = 0.95, held = 0.10},
	sword_run = {parts = [["ds_run_cut", 0.0, 1.26, 1.26]], own = true, hits = [[0.265, 0.40]], dmg = 1.35, poise = 28, cost = 18, out = 0.58, next = 0.64, walk = 0.72, held = 0.07},
	sword_roll = {parts = [["ds_roll_cut", 0.0, 1.10, 1.10]], own = true, hits = [[0.19, 0.32]], dmg = 1.0, poise = 18, cost = 14, out = 0.44, next = 0.48, walk = 0.60, held = 0.05},
	sword_counter = {parts = [["ds_counter", 0.0, 1.40, 1.40]], own = true, hits = [[0.285, 0.42]], dmg = 1.7, poise = 60, cost = 20, out = 0.58, next = 0.64, walk = 0.75, held = 0.10},
}
# Bellward's own, each one whole clip as long as the blow: only the pictures change, never the times.
const HIS := ["bw_side", "bw_two", "bw_slam", "bw_leap", "bw_rush", "bw_toll", "bw_three", "bw_drag", "bw_rouse"]
static func fit() -> void:
	SIDES = ["ds_jog_left", "ds_jog_right", "ds_jog_back"].filter(func (c: String) -> bool: return Clips.has(c))
	if SIDES.size() < 3: SIDES = []
	else: SIDES += ["walk_left", "walk_right", "walk_back"].filter(func (c: String) -> bool: return Clips.has(c))
	for n: String in LATER: if there(LATER[n]): YOU[n] = LATER[n]
	if Clips.has("ds_roll"): ROLL.merge({parts = [["ds_roll", 0.0, 0.76, 0.76]], own = true}, true)
	if Clips.has("ds_backstep"): STEP.merge({parts = [["ds_backstep", 0.0, 0.63, 0.63]], own = true, time = 0.62, leave = 0.40}, true)
	for n: String in HIS:
		if not Clips.has(n): continue
		var long := length(FOE[n])
		FOE[n].parts = [[n, 0.0, minf(long, Clips.length(n)), minf(long, Clips.length(n))]]
		if Clips.length(n) < long: FOE[n].parts.append([n, Clips.length(n), Clips.length(n), long - Clips.length(n)])          # a shorter one holds its end
		FOE[n].erase("go")                             # he steps in it himself
		FOE[n].own = true
	KIND.bellward.idle = either("bw_idle", "great_idle")
	KIND.bellward.carry = KIND.bellward.idle
	if Clips.has("bw_walk"): KIND.bellward.walks = ["bw_walk", "jog"]
static func there(m: Dictionary) -> bool: return m.parts.all(func (p: Array) -> bool: return Clips.has(p[0]))
static func either(a: String, b: String) -> String: return a if Clips.has(a) else b
