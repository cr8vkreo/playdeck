extends RefCounted
# Every blow in Vigil, as numbers.
# parts: [clip, from, to, how long it takes]. A slow first part is the warning.
# hits: [from, to] in seconds: when the blade cuts. go: [from, to, metres forward].
# dmg, poise (how much it shakes), knock (1 stumble, 2 knocked down), cost (stamina).
# next: from when the next blow may follow. out: from when you may roll away.
# aim: [from, to]: the weapon points straight ahead. does: [when, what, ...].
const YOU := {
	sword_l1 = {parts = [["cut_right", 0.0, 0.30, 0.16], ["cut_right", 0.30, 0.57, 0.17], ["cut_right", 0.57, 1.1, 0.42]], hits = [[0.16, 0.34]], go = [[0.07, 0.30, 0.75]], dmg = 1.0, poise = 18, cost = 15, next = 0.40, out = 0.42},
	sword_l2 = {parts = [["cut_left", 0.04, 0.30, 0.15], ["cut_left", 0.30, 0.53, 0.16], ["cut_left", 0.53, 1.06, 0.42]], hits = [[0.15, 0.32]], go = [[0.07, 0.29, 0.75]], dmg = 1.05, poise = 18, cost = 15, next = 0.39, out = 0.41},
	sword_l3 = {parts = [["cut_down", 0.05, 0.367, 0.24], ["cut_down", 0.367, 0.533, 0.12], ["cut_down", 0.533, 1.2, 0.50]], hits = [[0.23, 0.38]], go = [[0.10, 0.34, 1.0]], dmg = 1.6, poise = 32, cost = 20, next = 0.60, out = 0.60},
	sword_h = {parts = [["sword_attack", 0.0, 0.33, 0.44], ["sword_attack", 0.33, 0.60, 0.20], ["sword_attack", 0.60, 1.25, 0.52]], hits = [[0.48, 0.64]], go = [[0.40, 0.62, 1.1]], hold = 0.42, dmg = 1.9, poise = 42, cost = 28, next = 0.86, out = 0.90},
	sword_run = {parts = [["cut_thrust", 0.12, 0.367, 0.12], ["cut_thrust", 0.367, 0.50, 0.12], ["cut_thrust", 0.50, 0.60, 0.16], ["cut_thrust", 0.60, 1.13, 0.40]], hits = [[0.10, 0.40]], go = [[0.0, 0.36, 3.0]], dmg = 1.35, poise = 28, cost = 20, next = 0.58, out = 0.60},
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
const ROLL := {parts = [["roll_forward", 0.06, 1.05, 0.62], ["roll_forward", 1.05, 1.35, 0.14]], safe = [0.03, 0.42], far = 4.3, time = 0.76}
const STEP := {parts = [["cut_idle", 0.0, 0.4, 0.40]], safe = [0.02, 0.26], far = 1.9, time = 0.40}
const STEP_BIG := {parts = [["great_idle", 0.0, 0.4, 0.40]], safe = [0.02, 0.26], far = 1.9, time = 0.40}
# What foes can do. near, far: from which distance it is used. turn: how fast they
# follow you while they wind up. parry: false for what a shield cannot send back.
const FOE := {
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
	bell_side = {parts = [["great_diag", 0.0, 0.533, 1.02], ["great_diag", 0.533, 0.733, 0.28], ["great_diag", 0.733, 1.533, 0.86]], hits = [[1.03, 1.32]], go = [[0.84, 1.26, 1.8]], dmg = 34, knock = 1, near = 0.0, far = 4.4, turn = 2.0},
	bell_two = {parts = [["great_diag", 0.0, 0.533, 0.92], ["great_diag", 0.533, 0.733, 0.28], ["great_diag", 0.733, 0.90, 0.16], ["great_back", 0.0, 0.367, 0.52], ["great_back", 0.367, 0.533, 0.26], ["great_back", 0.533, 1.4, 1.10]], hits = [[0.93, 1.22], [1.89, 2.16]], go = [[0.72, 1.14, 1.7], [1.7, 2.1, 1.8]], dmg = 32, knock = 1, near = 0.0, far = 4.4, turn = 1.8},
	bell_slam = {parts = [["great_over", 0.0, 0.60, 1.25], ["great_over", 0.60, 0.80, 0.22], ["great_over", 0.80, 1.733, 1.35]], hits = [[1.27, 1.49]], go = [[1.08, 1.44, 2.2]], dmg = 46, knock = 2, near = 1.0, far = 5.0, turn = 1.9, parry = false, does = [[1.46, "wave", 7.5, 22.0]]},
	bell_leap = {parts = [["jump_ninja_start", 0.0, 0.5, 0.75], ["great_over", 0.15, 0.60, 0.60], ["great_over", 0.60, 0.80, 0.20], ["great_over", 0.80, 1.733, 1.30]], hits = [[1.36, 1.56]], leap = [0.60, 1.50, 3.4], dmg = 50, knock = 2, near = 5.0, far = 14.0, turn = 3.0, parry = false, does = [[1.52, "wave", 9.0, 26.0]]},
	bell_toll = {parts = [["cast_start", 0.0, 0.53, 0.9], ["cast_hold", 0.0, 0.8, 0.9], ["cast_shoot", 0.0, 0.5, 0.35], ["cast_end", 0.0, 0.43, 0.9]], hits = [], dmg = 0, near = 0.0, far = 16.0, turn = 1.0, does = [[0.6, "glow"], [1.86, "toll", 12.0, 30.0], [2.35, "toll", 14.0, 30.0]]},
	bell_rush = {parts = [["shield_dash", 0.0, 0.10, 0.80], ["sprint", 0.0, 0.63, 0.72], ["great_diag", 0.30, 0.533, 0.14], ["great_diag", 0.533, 0.733, 0.18], ["great_diag", 0.733, 1.533, 1.05]], hits = [[1.64, 1.85]], go = [[0.78, 1.76, 8.5]], dmg = 40, knock = 2, near = 6.0, far = 15.0, turn = 1.8, does = [[1.82, "thud", 0.9]]},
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
const KIND := {
	husk = {name = "Husk", hp = 62, poise = 16, size = 1.0, right = "axe", left = "", walk = 1.15, run = 3.1, idle = "idle_undead", walks = ["walk_undead_stiff", "walk_undead", "jog_soft"], sees = 9.0, light = 45, moves = [["husk_swipe", 3], ["husk_chop", 3], ["husk_flurry", 2]], rest = [0.7, 1.9]},
	soldier = {name = "Garrison", hp = 100, poise = 34, size = 1.0, right = "rust", left = "plank", walk = 1.4, run = 3.6, idle = "cut_idle", carry = "cut_idle", sees = 11.0, light = 110, guard = 0.55, moves = [["sold_cut", 3], ["sold_two", 3], ["sold_over", 2], ["sold_bash", 2]], rest = [0.8, 2.2]},
	knight = {name = "Tide Knight", hp = 230, poise = 80, size = 1.14, right = "great", left = "", walk = 1.4, run = 3.3, idle = "great_idle", carry = "great_idle", sees = 12.0, light = 320, tough = true, moves = [["knight_sweep", 3], ["knight_three", 2], ["knight_chop", 3]], rest = [0.9, 2.0]},
	bellward = {name = "Bellward", under = "Who Rang Too Late", hp = 1150, poise = 130, size = 1.55, right = "bell", left = "", walk = 1.7, run = 4.0, idle = "great_idle", carry = "great_idle", light = 1500, tough = true, moves = [["bell_side", 3], ["bell_two", 3], ["bell_slam", 3], ["bell_leap", 4], ["bell_rush", 3]], more = [["bell_side", 2], ["bell_two", 3], ["bell_slam", 3], ["bell_leap", 4], ["bell_rush", 3], ["bell_toll", 3]], rest = [0.7, 1.6], turn = "bell_toll"},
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
