extends RefCounted
# The night on Lantern Row: where you walk, who stands in the way, what is said.
#   fights   line: walk past it and it begins   wait: comes when only this many are left (1 = none before)
#   scenes   beats: the camera goes from/to looking at look/look2, `say` is [who, words],
#            `do` is [when, who, what, ...] and `cast` puts people there for the scene
const NIGHT := 3                    # the endless night is played on the first street
const CHAPTERS := [
	{name = "The Row", under = "Rain, and somebody took the light", place = "row", tune = "walk", start = [0.0, 1.0], things = [["pipe", 2.4, -13.2], ["staff", -2.2, -24.0], ["bat", 2.3, -44.6], ["pipe", -2.6, -57.4]],
		open = [
			{long = 5.2, hide = ["ren"], from = [0.0, 4.9, 0.8], to = [0.0, 3.3, -0.4], look = [0.0, 3.4, -14.0], look2 = [0.0, 1.9, -8.0], fov = 52.0, say = ["", "Five old lanterns have lit this street for ninety years."],
				cast = {mo = {who = "mo", at = [0.0, -0.6], turn = 0.0, paint = {coat = "5b6470", sash = "8a7a55"}}, vane = {who = "vane", at = [0.0, -1.95], turn = 180.0}, one = {who = "suit", at = [-1.3, -2.9], turn = 180.0, clip = "fold_arms"}, two = {who = "stripe", at = [1.35, -2.8], turn = 180.0}}},
			{long = 4.2, from = [2.5, 1.55, 0.2], to = [2.2, 1.5, -0.2], look = [0.0, 1.38, -1.3], fov = 42.0, say = ["MO", "They belong to the street. I cannot sell them."], do = [[0.2, "mo", "play", "no"]]},
			{long = 4.0, from = [-0.9, 1.62, -0.1], to = [-0.75, 1.6, -0.25], look = [0.05, 1.56, -1.95], fov = 36.0, say = ["MR. VANE", "Nobody asked you to sell, old man. The Ledger collects."], do = [[0.1, "vane", "play", "talk"]]},
			{long = 2.6, from = [2.7, 1.25, -1.0], to = [2.6, 1.0, -0.8], look = [0.0, 1.2, -1.1], look2 = [0.0, 0.7, -0.2], fov = 46.0, do = [[0.35, "vane", "hits", "mo", "brawl_hook_whole"]]},
			{long = 3.6, from = [0.7, 0.35, 1.7], to = [0.5, 0.4, 1.8], look = [0.0, 1.0, -3.0], fov = 46.0, say = ["MR. VANE", "Take them all. Leave the hooks."], do = [[0.3, "vane", "walk", [0.0, -14.0]], [0.5, "one", "walk", [-1.2, -14.0]], [0.4, "two", "walk", [1.2, -14.0]]]},
			{long = 6.4, from = [2.4, 1.3, 1.9], to = [1.9, 1.35, 1.3], look = [0.0, 0.9, 0.3], fov = 46.0, say = ["MO", "Do not hate them, Ren. Just bring the light home."], drop = ["vane", "one", "two"], bring = ["ren"], do = [[0.0, "ren", "pair", "mo", "help_up"]]}],
		fights = [
			{line = -3.2, rest = [0.0, -16.2], foes = [{kind = "tee", at = [-1.2, -8.4], pose = "talk", turn = 60.0}, {kind = "stripe", at = [0.5, -8.9], pose = "fold_arms", turn = -120.0}, {kind = "tee", at = [0.0, -15.0], wait = 1}]},
			{line = -20.6, rest = [0.0, -35.6], foes = [{kind = "vest", at = [1.2, -26.4], pose = "lean_rail", turn = 200.0}, {kind = "tee", at = [-1.4, -27.4], pose = "phone", turn = 150.0}, {kind = "stripe", at = [0.4, -33.6], wait = 2}, {kind = "tee", at = [-1.0, -34.6], thing = "pipe", wait = 1}]},
			{line = -39.4, rest = [0.0, -51.8], foes = [{kind = "boiler", at = [0.0, -45.6], pose = "fold_arms"}, {kind = "stripe", at = [-2.0, -47.0], pose = "idle"}, {kind = "vest", at = [1.4, -51.0], wait = 2, thing = "bat"}]},
			{line = -56.4, rest = [0.0, -60.0], boss = true, foes = [{kind = "hask", at = [0.0, -62.6]}], open = [
				{long = 3.6, from = [1.5, 0.9, -59.4], to = [0.9, 1.1, -60.0], look = [0.0, 1.5, -62.6], fov = 40.0, say = ["BUTCHER HASK", "Mo's boy. You should have stayed under his roof."]},
				{long = 2.8, from = [-2.4, 1.7, -65.0], to = [-1.9, 1.7, -64.4], look = [0.0, 1.3, -57.0], fov = 44.0, say = ["BUTCHER HASK", "I cut everything to size here."]}]}],
		close = [{long = 5.0, from = [1.6, 0.8, 1.6], to = [1.3, 0.7, 1.3], near = "boss", look = [0.0, 0.4, 0.0], fov = 42.0, say = ["BUTCHER HASK", "Enough... Pell has them now. The dye house, by the canal."]}]},
	{name = "The Dye House", under = "Every colour but light", place = "dye", tune = "walk", start = [0.0, 1.0], things = [["staff", -2.6, -11.6], ["pipe", 2.4, -22.0], ["bat", -2.4, -29.2], ["staff", 2.8, -38.0]],
		open = [
			{long = 4.6, from = [0.0, 2.4, 2.9], to = [0.0, 3.0, 1.4], look = [0.0, 3.4, -8.0], look2 = [0.0, 1.6, -14.0], fov = 54.0, say = ["", "Behind the canal the Pells have dyed cloth since before the street had a name."]},
			{long = 3.2, from = [1.6, 1.5, -1.4], to = [1.4, 1.5, -1.2], look = [0.0, 1.5, 1.0], fov = 38.0, say = ["REN", "One lantern smells of indigo. This way."]}],
		fights = [
			{line = -2.6, rest = [0.0, -14.6], foes = [{kind = "vest", at = [-1.5, -7.2], pose = "fold_arms"}, {kind = "stripe", at = [1.6, -8.4], pose = "phone", turn = 150.0}, {kind = "tee", at = [-0.6, -14.0], wait = 2}, {kind = "stripe", at = [0.9, -14.6], thing = "staff", wait = 1}]},
			{line = -18.6, rest = [0.0, -33.8], foes = [{kind = "suit", at = [0.0, -24.6], pose = "fold_arms"}, {kind = "vest", at = [2.0, -26.0]}, {kind = "boiler", at = [0.0, -33.0], wait = 2}, {kind = "tee", at = [-1.6, -33.6], wait = 1, thing = "pipe"}, {kind = "tee", at = [1.6, -33.6], wait = 1}]},
			{line = -40.0, rest = [0.0, -45.0], boss = true, foes = [{kind = "pell", at = [0.0, -48.4]}], open = [
				{long = 3.8, from = [0.0, 1.2, -43.6], to = [0.0, 1.4, -44.8], look = [0.0, 1.45, -48.4], fov = 40.0, say = ["SISTER PELL", "You are dripping on forty years of work."]},
				{long = 3.2, from = [1.5, 1.6, -47.1], to = [1.2, 1.6, -47.3], look = [0.0, 1.5, -48.4], fov = 38.0, say = ["SISTER PELL", "Come then. I will wring you out."]}]}],
		close = [{long = 5.2, from = [1.6, 0.8, 1.6], to = [1.3, 0.7, 1.3], near = "boss", look = [0.0, 0.4, 0.0], fov = 42.0, say = ["SISTER PELL", "Vane keeps them on his roof. He likes to look down on the street."]}]},
	{name = "The Ledger", under = "He wrote down every name", place = "ledger", tune = "walk", start = [0.0, 1.6], things = [["pipe", 1.8, -9.2], ["bat", 2.4, -24.4], ["staff", -2.0, -34.6], ["pipe", 3.0, -45.2]],
		open = [
			{long = 4.4, from = [-2.2, 2.6, 2.6], to = [-1.4, 2.3, 1.0], look = [0.6, 1.4, -10.0], fov = 54.0, say = ["", "Third floor. Every debt on the Row is kept here in red ink."]},
			{long = 2.8, from = [1.3, 1.5, -0.6], to = [1.1, 1.5, -0.4], look = [0.0, 1.5, 1.6], fov = 38.0, say = ["REN", "Not after tonight."]}],
		fights = [
			{line = -1.4, rest = [0.0, -18.6], foes = [{kind = "suit", at = [-0.8, -6.8], pose = "talk", turn = 90.0}, {kind = "suit", at = [0.7, -7.4], pose = "fold_arms", turn = -90.0}, {kind = "stripe", at = [0.0, -18.0], wait = 2}, {kind = "boiler", at = [0.8, -18.6], wait = 1}]},
			{line = -22.6, rest = [0.0, -36.0], foes = [{kind = "suit", at = [0.0, -28.4], thing = "bat"}, {kind = "vest", at = [1.8, -30.0], pose = "fold_arms"}, {kind = "suit", at = [-1.0, -35.6], wait = 2}, {kind = "stripe", at = [1.2, -35.8], wait = 1, thing = "staff"}, {kind = "boiler", at = [0.0, -36.0], wait = 1}]},
			{line = -42.6, rest = [0.0, -46.4], boss = true, foes = [{kind = "vane", at = [0.0, -52.0], turn = 0.0}], open = [
				{long = 3.8, from = [1.9, 1.3, -48.0], to = [1.3, 1.3, -48.6], look = [0.0, 1.8, -54.0], fov = 46.0, say = ["MR. VANE", "Five lanterns and one old man. And still you climb my stairs."], do = [[1.8, "boss", "turn", 180.0]]},
				{long = 2.6, from = [-1.3, 1.6, -44.8], to = [-1.1, 1.6, -44.6], look = [0.0, 1.55, -42.6], fov = 38.0, say = ["REN", "They were never yours to count."]},
				{long = 2.6, from = [0.9, 1.6, -50.4], to = [0.75, 1.6, -50.6], look = [0.0, 1.62, -52.0], fov = 34.0, say = ["MR. VANE", "Everything is mine to count."]}]}],
		close = [{long = 4.4, from = [1.6, 0.8, 1.6], to = [1.3, 0.7, 1.3], near = "boss", look = [0.0, 0.4, 0.0], fov = 42.0, say = ["MR. VANE", "The book says... you still owe..."]}, {long = 4.2, from = [0.0, 1.2, -56.4], to = [0.0, 1.7, -58.4], look = [0.0, 2.3, -61.4], fov = 50.0, say = ["REN", "Then close the book."]}]},
	{name = "The Long Night", under = "They keep coming. How long do you stand?", place = "row", tune = "row", start = [0.0, -4.0], things = [["pipe", 2.4, -13.2], ["staff", -2.3, -9.0], ["bat", 2.2, -2.0]], fights = [], endless = true},
]
const END := [
	{long = 5.6, place = "row", hide = ["ren"], from = [0.0, 1.2, 2.6], to = [0.0, 2.2, 2.0], look = [0.0, 4.2, -9.0], look2 = [0.0, 1.8, -7.0], fov = 54.0, say = ["", "By morning all five hung over the Row again."], cast = {mo = {who = "mo", at = [-0.55, -1.6], turn = 0.0, paint = {coat = "5b6470", sash = "8a7a55"}}, a = {who = "ren", at = [0.6, -1.5], turn = 0.0}}},
	{long = 4.2, from = [1.6, 1.5, -3.8], to = [1.3, 1.5, -3.5], look = [0.0, 1.45, -1.5], fov = 40.0, say = ["MO", "A little to the left. No. My left."], do = [[0.4, "mo", "play", "talk"]]},
	{long = 5.2, from = [0.0, 1.7, 2.4], to = [0.0, 3.4, 3.0], look = [0.0, 1.8, -6.0], look2 = [0.0, 3.6, -12.0], fov = 50.0, say = ["MO", "There. Now the street can see its own feet."]}]
const GIFTS := {iron = ["IRON BONES", "A fifth more health"], feather = ["FEATHER STEP", "Your step away carries you further"], eye = ["OPEN EYE", "More time to turn a blow aside"], mirror = ["STILL WATER", "A blow you turn aside hurts the one who gave it"], ember = ["EMBER", "You burn half as long again after a fall"]}
# Who comes in the endless night. Wave n of them, always a little more than before.
const TIDES := [["tee", "tee"], ["stripe", "tee"], ["vest", "tee", "tee"], ["stripe", "stripe", "vest"], ["boiler", "tee"], ["suit", "stripe", "vest"], ["boiler", "vest", "stripe"], ["suit", "suit", "boiler"]]
