extends Control
# The back of a game case: the game playing on top, what it is below. The home
# screen turns the case over when one stays chosen for a moment. The picture
# only runs while it can be seen. Laid out for 360 x 500, like case.gd.
const Look = preload("look.gd")
const SIZE := Vector2(360, 500)
const TOLD := {
	"runback": ["BETA", ["Record yourself, then work beside yourself", "Four tracks, four of you, one heist", "Everything lands on the beat of one song", "Throw the guard, kill the lasers, turn two wheels at once", "Watch the whole job back, cut like a film"]],
	"post": ["BETA", ["Go anywhere, any order you like", "Triple jump, roll, long jump, wall kick", "Climb drawers, quilts and curtains", "Ride the train, bowl with your horns", "Every record adds to the music"]],
	"lantern": ["BETA", ["Stick fighting: flick at whoever you want to hit", "Cover late and turn the blow aside", "Break their balance, then throw them", "Pipes, bats, stools: whatever lies near", "Three chapters, then the night that does not end"]],
	"vigil": ["BETA", ["Sword and shield, greatsword or spear", "Raise the shield late and throw the blow back", "Roll through a swing, mind your breath", "Three great foes, each with a second half", "Gentle, steady or cruel"]],
	"wheelies": ["BETA", ["Eight drivers, each with a story and a rival", "One to four on the same screen", "Hold a drift: blue, orange, then violet", "Ten things to throw, drop and drink", "Win the Cup and see how their story ends"]],
	"clash": ["BETA", ["Eight heroes, gangsters and warriors, each with their own tricks", "Two stages: a flat one, and one with three ledges", "Dash, wavedash, tech and edge play, no L-cancel to learn", "Up to four, by hand or against the computer", "Training with frames, boxes and what every hit did"]],
	"redline": ["STREET LEGAL", ["An endless run that gets harder and harder", "Five roads: coast, canyon, harbour, snow and steelworks", "Beat your rivals, win their cars, build them up", "Run from the police, or be the police", "A mountain pass to drift on, alone or in tandem"]],
	"scraps": ["BETA", ["One to four on the same screen", "Carry your friends, throw your friends", "Build levels and send them as a code", "A board game with six small games", "Four characters, ten colours, twelve hats"]],
	"recoil": ["BETA", ["A small town to fight over, with bots", "Teams or everybody for themselves", "Five weapons, each with its own kick", "Run, slide and climb over walls", "A range and a course to practise on"]],
	"brutal": ["BETA", ["A storm giant against a quick fire ninja", "Launch, juggle, slam and bounce them", "Tap light for a whole combo, or build your own", "Supers, and an outbreak to break free", "Training shows the hit boxes and five combos each"]],
	"hoops": ["BETA", ["17 dribble moves on the right stick", "Let go at the top: a green never misses", "One on one, two on two, three on three", "Fill your bar and turn the lights out", "Camera behind the ball, set your way"]],
	"ringside": ["AFTER DARK", ["Twenty-two fighters, each with an edge of their own", "Boxing and bare knuckle, nine arenas", "The right stick is your hands: flick, hook, uppercut", "Quick play, lobbies and friends online", "Make your own fighter"]]}
var tile := {}
var film := VideoStreamPlayer.new()
var display := FontVariation.new()
var bold := FontVariation.new()

func _init(info: Dictionary, stream: VideoStream):
	tile = info
	size = SIZE
	display.base_font = preload("Display.ttf")
	display.spacing_glyph = 1
	bold.base_font = ThemeDB.fallback_font
	bold.variation_embolden = 0.5
	film.stream = stream
	film.loop = true
	film.volume = 0.0
	film.expand = true
	film.position = Vector2(12, 58)
	film.size = Vector2(326, 204)
	film.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(film)

func roll(on: bool):
	if on:
		if not film.is_playing(): film.play()
		film.paused = false
	elif film.is_playing(): film.paused = true

func shade(r: Rect2, top: Color, low: Color):
	draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray([top, top, low, low]))

func _draw():
	var ink: Color = tile.get("ink", Look.accent)
	var shell := StyleBoxFlat.new()
	shell.bg_color = Color("0b0d13")
	shell.set_corner_radius_all(9)
	draw_style_box(shell, Rect2(Vector2.ZERO, SIZE))
	# Seen from behind, the hinge is on the other side.
	for k in 14: draw_rect(Rect2(343 + k, 4, 1.2, 492), Color(1, 1, 1, 0.03 + 0.22*exp(-pow((k/13.0 - 0.6)*4.4, 2.0))))
	draw_rect(Rect2(341, 4, 1.6, 492), Color(0, 0, 0, 0.8))
	shade(Rect2(6, 6, 334, 488), Color("171b27"), Color("06070b"))
	shade(Rect2(6, 6, 334, 46), Color("2b2f3a"), Color("0d0f15"))
	draw_rect(Rect2(6, 49, 334, 3), ink)
	draw_rect(Rect2(10, 56, 330, 208), Color(1, 1, 1, 0.22))
	# The game's own lines, or ours for the games that were here before they had any.
	var told: Array = TOLD.get(tile.get("base", ""), [tile.get("badge", ""), []])
	if not tile.get("told", []).is_empty(): told = [tile.get("badge", ""), tile.told]
	var name := str(tile.title).to_upper()
	var px := 25
	while px > 14 and display.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > 200: px -= 1
	draw_string(display, Vector2(18, 37), name, HORIZONTAL_ALIGNMENT_LEFT, 210, px, Color.WHITE)
	var w := display.get_string_size(told[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 18.0
	var badge := StyleBoxFlat.new()
	badge.bg_color = ink
	badge.set_corner_radius_all(9)
	if told[0] != "": draw_style_box(badge, Rect2(330 - w, 20, w, 20))
	draw_string(display, Vector2(330 - w, 35), told[0], HORIZONTAL_ALIGNMENT_CENTER, w, 13, Color("0b0d13") if ink.get_luminance() > 0.45 else Color.WHITE)
	var y := 292.0
	for line in told[1]:
		draw_rect(Rect2(20, y - 9, 8, 8), ink)
		draw_multiline_string(bold, Vector2(38, y), line, HORIZONTAL_ALIGNMENT_LEFT, 292, 15, 2, Color(1, 1, 1, 0.94))
		y += 29.0 if bold.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x < 292 else 45.0
	var logo: Texture2D = preload("logo_white.png")
	draw_texture_rect(logo, Rect2(18, 462, 40, 40.0*logo.get_height()/logo.get_width()), false, Color(1, 1, 1, 0.8))
	draw_string(display, Vector2(130, 482), "CR8V GAMES", HORIZONTAL_ALIGNMENT_RIGHT, 200, 16, Color(1, 1, 1, 0.7))
	draw_polygon(PackedVector2Array([Vector2(340, 6), Vector2(210, 6), Vector2(340, 250)]), PackedColorArray([Color(1, 1, 1, 0.10), Color(1, 1, 1, 0.02), Color(1, 1, 1, 0.0)]))
