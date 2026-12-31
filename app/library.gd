extends Control
# CR8V Station: a side-scrolling console home screen and its pages. How it
# looks (theme, colours, background) is in look.gd.
const Signs := preload("signs.gd")
const Keep = preload("keep.gd")
const Rows = preload("rows.gd")
const Look = preload("look.gd")
const Picture = preload("picture.gd")
const Trophies = preload("trophies.gd")
const KEEPS = preload("keeps.png")
const CLOSET = preload("closet.png")
const Wardrobe = preload("wardrobe.gd")
const Persona = preload("persona.gd")
const Booth = preload("booth.gd")
const TEXT = Color("f3f6fa")
var MINT: Color:
	get: return Look.accent
var INK: Color:
	get: return Look.ink
var PANEL: Color:
	get: return Look.panel
var CARD: Color:
	get: return Look.card
var MUTED: Color:
	get: return Look.muted
var LINE: Color:
	get: return Look.line
const FILMS = {"runback": preload("play_runback.ogv"), "post": preload("play_post.ogv"), "lantern": preload("play_lantern.ogv"), "vigil": preload("play_vigil.ogv"), "wheelies": preload("play_wheelies.ogv"), "redline": preload("play_redline.ogv"), "scraps": preload("play_scraps.ogv"), "recoil": preload("play_recoil.ogv"), "clash": preload("play_clash.ogv"), "brutal": preload("play_brutal.ogv"), "hoops": preload("play_hoops.ogv"), "ringside": preload("play_two.ogv")}
const ART = {"runback": preload("cover_runback.jpg"), "post": preload("cover_post.jpg"), "lantern": preload("cover_lantern.jpg"), "vigil": preload("cover_vigil.jpg"), "wheelies": preload("cover_wheelies.jpg"), "redline": preload("cover_redline.jpg"), "scraps": preload("cover_scraps.jpg"), "recoil": preload("cover_recoil.jpg"), "clash": preload("cover_clash.jpg"), "brutal": preload("cover_brutal.jpg"), "hoops": preload("cover_hoops.jpg"), "ringside": preload("cover_two.jpg")}
const TINTS = {"runback": Color("ff8a1e"), "post": Color("7a4dff"), "lantern": Color("ff5a2a"), "vigil": Color("e0a04a"), "wheelies": Color("6a4dff"), "redline": Color("ff2f3a"), "scraps": Color("ff5d5d"), "recoil": Color("ffc21a"), "clash": Color("35c8ff"), "brutal": Color("ffb21a"), "hoops": Color("ff6a22"), "ringside": Color("ff3fae")}   # the colour of each game
const SUBS = {"runback": "A four track heist", "post": "Eight gold records in one giant bedroom", "lantern": "One street, five lanterns, one long night", "vigil": "One night, one lamp, three who will not rest", "wheelies": "Four tracks, ten dirty tricks, no brakes", "redline": "Run until they stop you", "scraps": "Four friends and a sewing box", "recoil": "One small town, five weapons", "ringside": "After Dark", "clash": "Eight fighters, no mercy", "brutal": "Two worlds, one roof", "hoops": "Street ball, lights out"}
const HOMES = {"station": "home.gd", "ribbon": "home_ribbon.gd", "edge": "home_edge.gd"}
const ICON = preload("icon.png")
const Matches = preload("matches.gd")
var vault = preload("vault.gd").new()
var wifi = preload("wifi.gd").new()
var releases = preload("releases.gd").new()
var studio = preload("studio.gd").new()
var cases = preload("cases.gd").new()        # what each game shows of itself
var store = preload("store.gd").new(self)
const Profile = preload("profile.gd")
var profile = Profile.new(self)
var door_edit: LineEdit
var comebacks = 0
var duel = preload("duel.gd").new()
var friends = preload("friends.gd").new()
var party = preload("party.gd").new()
var table = preload("table.gd").new()
var gallery = preload("gallery.gd").new()
var crowd = preload("crowd.gd").new()
var guide = preload("guide.gd").new()
var quick = preload("quick.gd").new()
var account = preload("account.gd").new()   # an email and password, for who wants one
var typer = preload("typer.gd").new()       # letters for a controller
var relay = preload("relay.gd").new()   # hides players' addresses from each other
var quick_game := ""         # asked about, see quick_play
var lock = preload("lock.gd").new()
const Lock = preload("lock.gd")
const Backup = preload("backup.gd")
const Over = preload("over.gd")
var came_for := ""           # this program was started for one game, see over.gd
var safe_word := ""          # what the backup page has to say
var restore_from := ""       # a backup that was picked and waits for a yes
var strip = preload("strip.gd").new()
var feedback = preload("feedback.gd").new()
var tell_edit: TextEdit
var plan := ""               # the game to start once somebody has joined
var lineup := []             # who plays it: peer ids, the host's choice
var lobby_game := ""         # the game shown on the party page
var asked_table := 0         # the last table we were asked about
var clips = preload("clips.gd").new()
var player = preload("clip_player.gd").new()
var clip_page_at := 0
var clip_out := ""           # the clip being taken elsewhere
var clip_word := ""
var clip_copy: Thread
var clip_new := 0
var ears = preload("ears.gd").new()
var party_bar = preload("party_bar.gd").new()
var alias_edit: LineEdit
var code_edit: LineEdit
var nick_draft := ""
var code_draft := ""
var friend_page = 0
var progress_label: Label
const DEFAULT_LAN = "Play offline or connect to a host on the same Wi-Fi."
var playing = false
var game                     # null until the game is on screen
var overlay
var pad
var tab = 0
var selected = "ringside"
var page = 0
var update_page = 0
var details = false
var host_index = 0
var ui = Control.new()
var ip: LineEdit
var pin: LineEdit
var font = FontVariation.new()
var title_font = FontVariation.new()
var focus_target
var note = ""
var low = OS.has_feature("mobile")
var last_ip = ""
var last_code = ""
var confirm_id = ""
var picker: FileDialog
var inbox := ""
var next_scan := 0
var stamps := {}
const SMALL := 4 * 1024 * 1024
var taking := ""             # a game that is being copied in from a file

var click := AudioStreamPlayer.new()
var tap: AudioStreamWAV
var go: AudioStreamWAV
var started_at := 0
var splash: Control
var backdrop = preload("backdrop.gd").new()
var home
var emblem = preload("emblem.gd").new()
var steps := {}              # menu sounds of each theme
var held_spot := Vector2.INF # keeps the cursor on a button while it redraws
var invite = preload("invite.gd").new()
var chat = preload("chat.gd").new()
var cheer = preload("cheer.gd").new()   # the banner for a trophy
var trophies = Trophies.new()
var trophy_who = ""          # a friend on the Trophies page, or us
var trophy_game = ""
var booth = Booth.new()      # takes the pictures of avatars
var persona_look = []        # the avatar on the table
var persona_page = 0
var persona_touched = false  # looking at it changes nothing
var persona_turn = 0.0
var persona_live             # the one that stands there in the editor
var trophy_page_at = 0
var adder = preload("adder.gd").new()   # a friend's code, over anything
var moving = preload("moving.gd").new() # the same account on another device
var moving_drawn := ""
var straight = false         # open the game's online pages as soon as they are ready
var parked = -1              # game process mode while messages are open
var slide: Tween
var party_page_at := 0
var voice_rings := []        # pictures on the party page that move with a voice
var travel := 0.0        # pushes the background along on page changes
var drift := 0.0
var clock_label: Label


func _ready():
	var matches = Matches.repair()
	if "--check-matches" in OS.get_cmdline_user_args():
		print("Matches ready" if matches else "Matches unavailable")
		# Nothing is in the tree yet, so nothing would free it: closing with all
		# of it left over crashes now and then, and takes the answer with it.
		for p in get_property_list():
			if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and get(p.name) is Node and not get(p.name).is_inside_tree(): get(p.name).free()
		get_tree().quit(0 if matches else 1)
		return
	pad_buttons()
	font.base_font = ThemeDB.fallback_font
	font.variation_embolden = 0.68
	title_font.base_font = ThemeDB.fallback_font
	title_font.variation_embolden = 1.08
	title_font.variation_transform = Transform2D(Vector2(0.88, 0), Vector2(-0.1, 1), Vector2.ZERO)
	add_child(booth)
	Picture.booth = booth
	add_child(emblem)
	add_child(backdrop)
	DisplayServer.window_set_title("CR8V Launcher")
	add_child(ui)
	ui.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(invite)
	invite.picked.connect(invite_picked)
	add_child(wifi)
	wifi.setup(vault)
	trophies.setup(vault)
	friends.trophies = trophies.told
	trophies.out_now = func (game_): return releases.shelf.has(game_)
	friends.card = profile.card
	Look.setup(wifi.config)
	preload("badge.gd").wear(wifi.config)
	emblem.paint()
	make_home()
	add_child(duel)
	duel.closed.connect(match_closed)
	add_child(gallery)
	add_child(crowd)
	var top = CanvasLayer.new()
	top.layer = 120
	add_child(top)
	party_bar.party = party
	top.add_child(player)
	player.closed.connect(refresh)
	top.add_child(party_bar)
	top.add_child(chat)
	top.add_child(cheer)
	chat.lines = chat_lines
	top.add_child(strip)
	strip.items_for = strip_items
	strip.level_for = loudness
	top.add_child(guide)
	guide.rows_for = guide_rows
	guide.top_for = func (): return {name = friends.nickname, pic = friends.pic, line = my_line(), on = friends.online}
	guide.level_for = loudness
	guide.closed.connect(func ():
		if playing: pad.quiet = chat.showing
		else: refresh())
	top.add_child(adder)
	adder.send = add_by_code
	adder.closed.connect(func ():
		if playing: pad.quiet = chat.showing
		else: refresh())
	var front = CanvasLayer.new()
	front.layer = 127
	add_child(front)
	front.add_child(lock)
	lock.opened.connect(func (): refresh())
	lock.chosen.connect(func (word):
		safe_word = word
		refresh())
	chat.sent.connect(chat_sent)
	chat.opened.connect(chat_opened)
	chat.closed.connect(chat_closed)
	add_child(friends)
	friends.message_in.connect(message_in)
	friends.setup(wifi.config)
	add_child(feedback)
	feedback.setup(wifi.config, friends)
	feedback.changed.connect(on_change)
	feedback.reader.connect(func (id):
		if not free_to_ask(): return feedback.wondered.erase(id)
		asked_reader = id
		ask("reader", friends.peers[id].name, "makes games too.  May they read all feedback in your box?", 0.0, ["Let them read it", "No"]))
	feedback.came.connect(func (who, about, text):
		chat.toast(who + "   ·   " + about, text)
		sound(tap))
	nick_draft = friends.nickname
	friends.changed.connect(friend_change)
	add_child(party)
	add_child(clips)
	clips.setup(wifi.config, func (): Keep.save(wifi.config))
	clips.saved.connect(clip_saved)
	clips.failed.connect(func (why): chat.toast("Clips", why))
	clips.changed.connect(on_change)
	ears.wants = launcher_button
	ears.clipping = func (): return playing and clips.running
	ears.long_press.connect(clip_now)
	add_child(ears)
	party.setup(friends)
	add_child(table)
	gallery.setup_with(party, duel)
	crowd.party = party
	table.catalog = party_games
	table.setup(party, duel, gallery, crowd)
	table.called.connect(table_called)
	table.ready_now.connect(seats_ready)
	table.troubled.connect(func (why): chat.toast("Party", why))
	party.knocked.connect(knocked)
	relay.setup(wifi.config, vault)
	add_child(account)
	account.setup(wifi.config, vault)
	account.busy_now = func (): return playing or party.live() or table.on() or lock.visible or tab in [5, 11, 17]
	account.changed.connect(account_change)
	account.arrived.connect(account_arrived)
	account.named.connect(friends.rename_player)
	front.add_child(typer)
	for one in [friends.wires, quick.wires, duel.link, moving]: one.relay = relay
	add_child(moving)
	moving.version = releases.installed
	moving.prepare = func ():
		friends.save()
		friends.save_chats()
	moving.changed.connect(moving_change)
	add_child(quick)
	quick.setup(friends, party)
	for peer in wifi.config.get_value("quick", "avoid", []): quick.avoid[peer] = true
	quick.changed.connect(quick_change)
	quick.met.connect(quick_met)
	party.voice.volume = wifi.config.get_value("party", "volume", 1.0)
	party.voice.muted = wifi.config.get_value("party", "muted", OS.get_name() == "Android")
	party.busy = func (): return invite.visible
	party.changed.connect(party_change)
	party.asked.connect(party_asked)
	party.said.connect(party_said)
	party.news.connect(func (who, text): if tab != 6 or playing: chat.toast(who, text))
	party.ended.connect(func (reason):
		# Quick play switches it off for that party only.
		party.voice.muted = wifi.config.get_value("party", "muted", OS.get_name() == "Android")
		if reason != "": chat.toast("Party", reason))
	selected = wifi.config.get_value("display", "last", "ringside")
	add_child(studio)
	studio.setup(wifi.config, vault)
	studio.changed.connect(func (): if not playing and tab in [0, 9]: refresh())
	releases.studio = studio
	releases.relay = relay
	releases.account = account
	add_child(releases)
	releases.setup(wifi.config, vault)
	releases.changed.connect(on_change)
	releases.read.connect(store.news)
	releases.arrived.connect(func (d): if not (tab == 13 and not playing): chat.toast(studio.title_of(d), "Installed and ready to play."))
	add_child(cases)
	cases.setup(self)
	cases.arrived.connect(case_came)
	last_ip = wifi.address
	last_code = wifi.code
	wifi.changed.connect(wifi_change)
	get_window().files_dropped.connect(dropped)
	inbox = wifi.config.get_value("host", "inbox", "")
	low = wifi.config.get_value("display", "low", low)
	Engine.max_fps = 60
	get_viewport().size_changed.connect(fit)
	var way = Over.take()
	if not way.is_empty() and (not vault.installed.has(way.game) or not studio.shows(vault.installed[way.game])): way = {}
	if way.is_empty(): fit_monitor()
	else:
		# The window is where the one before it was.
		get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		get_window().min_size = Vector2i(640, 400)
		fit()
	steps = {station = tone(2300.0, 0.035, 160.0), ribbon = tone(1250.0, 0.07, 60.0), edge = tone(420.0, 0.09, 45.0, 1.35)}
	go = tone(660.0, 0.26, 9.0, 1.5)
	tap = steps[Look.theme]
	click.volume_db = -17
	add_child(click)
	get_viewport().gui_focus_changed.connect(func (_c): sound(tap))
	refresh()
	if not way.is_empty():
		select(way.game)
		if str(way.get("share", "")) != "": wifi.share(str(way.share))
		if way.get("play") == true:
			came_for = way.game
			launch()
		return
	if Lock.there(): lock.ask("open", friends.nickname, friends.pic)
	if "--check-home" in OS.get_cmdline_user_args(): check_home()
	if DisplayServer.get_name() != "headless":
		if wifi.config.get_value("look", "intro", true): intro()

# For the publisher (tests/finished.sh): the finished program, the way players
# get it, must read every script of its own and put games on the home screen.
# The engine players have is stricter than the one it is made with.
func check_home():
	var bad := []
	var many := 0
	for file in DirAccess.get_files_at("res://"):
		if not file.trim_suffix(".remap").get_extension() in ["gd", "gdc"]: continue
		var one = load("res://" + file.trim_suffix(".remap").get_basename() + ".gd")
		many += 1
		if one == null or not one.can_instantiate(): bad.append(file)
	await get_tree().create_timer(1.0).timeout
	var shown = home.tiles.filter(func (g): return str(g.key) != "").size() if home.visible else 0
	print("Home ready: %d games, %d scripts" % [shown, many] if bad.is_empty() and shown > 0 and many > 40 else "Home broken: %d games, %s" % [shown, bad])
	get_tree().quit(0 if bad.is_empty() and shown > 0 and many > 40 else 1)

# The start-up: the chosen one, or the next of them each time.
func intro():
	var boot = preload("boot.gd").new()
	var all = boot.KINDS.keys()
	var want = wifi.config.get_value("look", "startup", "")
	if not want in all:
		var last = int(wifi.config.get_value("look", "startup_last", -1))
		want = all[(last + 1) % all.size()]
		wifi.config.set_value("look", "startup_last", (last + 1) % all.size())
		Keep.save(wifi.config)
	boot.kind = want
	boot.emblem = emblem
	put_up(boot)

func startup_word() -> String:
	if not wifi.config.get_value("look", "intro", true): return "Off"
	return preload("boot.gd").KINDS.get(wifi.config.get_value("look", "startup", ""), "Mix them")

func startup_now() -> String:
	return wifi.config.get_value("look", "startup", "") if wifi.config.get_value("look", "intro", true) else "off"

func set_startup(next: String):
	wifi.config.set_value("look", "intro", next != "off")
	wifi.config.set_value("look", "startup", "" if next == "off" else next)
	Keep.save(wifi.config)
	refresh()
	if startup_live and startup_live.kind != "": startup_live.hear()

# ---- The start-up screens, each with a picture and a preview of the one that
# is highlighted. Nothing here takes over the screen.
const STARTUPS := [["", "Mix them", "A different one each time you open the station."], ["still", "Just the logo", "The logo and its trademark, fading in on black."], ["landing", "Landing", "Light gathers and the logo lands in the middle."], ["trace", "Light beam", "A beam of light draws the logo as it passes."],
	["shards", "Shards", "The logo comes together out of a hundred pieces."], ["depth", "Deep space", "Out of the stars and rings, all the way to you."], ["retro", "Old television", "A picture tube warms up and finds its colours."], ["off", "None", "Straight to your games."]]
var startup_live                 # the preview that is running
var startup_room: Control
var startup_words: Label
var startup_name: Label

func startup_page():
	button(45, 100, 150, 46, "‹  Back", change.bind(5), false, true)
	heading(205, 90, 640, 65, "START-UP SCREEN", 42)
	var now = startup_now()
	startup_live = null
	startup_room = Control.new()
	startup_room.position = Vector2(605, 180)
	startup_room.size = Vector2(630, 394)
	startup_room.clip_contents = true
	startup_room.mouse_filter = MOUSE_FILTER_IGNORE
	panel(599, 174, 642, 406, Color.WHITE, 8)
	ui.add_child(startup_room)
	startup_name = label(605, 592, 630, 40, "", 26, TEXT, true)
	startup_words = label(605, 630, 630, 34, "", 18, MUTED)
	label(605, 676, 630, 50, "Move over one to see it here. Press it to keep it.", 16, MUTED, false, true)
	for i in STARTUPS.size():
		var q = STARTUPS[i]
		var x = 45 + (i % 2) * 272
		var y = 174 + int(i / 2) * 148
		panel(x, y, 260, 106, Color.BLACK, 12)
		if not q[0] in ["", "off"]:
			var room = Control.new()
			room.position = Vector2(x + 45, y)
			room.size = Vector2(170, 106)
			room.clip_contents = true
			room.mouse_filter = MOUSE_FILTER_IGNORE
			ui.add_child(room)
			var one = small_boot(q[0], 170.0)
			one.frozen = {landing = 0.80, trace = 0.68, shards = 0.72, depth = 0.9, retro = 0.72}.get(q[0], 3.0)
			room.add_child(one)
		else: mark("clips" if q[0] == "" else "power", x + 108, y + 31, 44, Color.WHITE)
		var b = pick_button(x, y, 260, 106, now == q[0], set_startup.bind(q[0]), func (_on): pass)
		b.focus_entered.connect(show_startup.bind(i))
		b.mouse_entered.connect(show_startup.bind(i))
		label(x + 4, y + 106, 250, 30, q[1], 17, TEXT, true)
		if now == q[0]: focus_target = b

func small_boot(kind: String, wide: float):
	var one = preload("boot.gd").new()
	one.small = true
	one.quiet = muted()
	one.kind = kind
	one.size = Vector2(1280, 800)
	one.scale = Vector2.ONE * wide / 1280.0
	return one

func show_startup(i: int):
	var q = STARTUPS[i]
	startup_name.text = q[1]
	startup_words.text = q[2]
	if startup_room.has_meta("now") and startup_room.get_meta("now") == i: return
	startup_room.set_meta("now", i)
	for n in startup_room.get_children(): n.queue_free()
	startup_live = null
	var dark = ColorRect.new()
	dark.color = Color.BLACK if q[0] != "landing" else Look.deep
	dark.size = startup_room.size
	dark.mouse_filter = MOUSE_FILTER_IGNORE
	startup_room.add_child(dark)
	if q[0] == "off": return
	startup_live = small_boot("still" if q[0] == "" else q[0], startup_room.size.x)
	startup_live.mixed = q[0] == ""
	startup_room.add_child(startup_live)

# Back from a game: its last picture turns into its case.
func come_back(shot):
	var way = preload("comeback.gd").new()
	way.shot = shot
	comebacks += 1
	way.blinds = comebacks % 2 == 0
	var face = home.faces.get(home.current().get("face", "")) if not way.blinds and home.current().get("key", "") == selected else null
	if face: way.cover = ImageTexture.create_from_image(face.get_texture().get_image())
	put_up(way)

func put_up(boot):
	boot.quiet = muted()
	home.waiting = true
	home.entrance = 0.0
	boot.done.connect(func (): home.enter())
	add_child(boot)

func muted() -> bool:
	return not wifi.config.get_value("look", "sounds", true)

# The home screen belongs to the theme, so changing it makes a new one.
func make_home():
	var old = home
	home = load("res://" + HOMES[Look.theme]).new()
	home.emblem = emblem.get_texture()
	home.activated.connect(home_activate)
	home.option_chosen.connect(home_option)
	home.options_for = home_options
	home.settings_for = settings_buttons
	home.columns_for = columns
	add_child(home)
	move_child(home, backdrop.get_index() + 1)
	if old:
		home.visible = old.visible
		old.queue_free()

func apply_look():
	Look.mix()
	Look.store(wifi.config)
	emblem.paint()
	tap = steps[Look.theme]
	if home.get_script().resource_path != "res://" + HOMES[Look.theme]: make_home()
	home.paint()
	refresh()

# ---- Screen ----------------------------------------------------------------
# Pages are laid out on a 1280 x 800 stage that is scaled to the monitor and
# centred; the background and home screen fill whatever shape is left.
const STAGE := Vector2(1280, 800)

func fit():
	ui.position = stage_origin()
	ui.size = STAGE

func stage_origin() -> Vector2:
	return ((get_viewport_rect().size - STAGE) / 2.0).max(Vector2.ZERO)

func desktop() -> bool:
	return DisplayServer.get_name() != "headless" and not OS.has_feature("mobile") and not OS.has_feature("web")

# Fill the monitor the window is on, or take most of it when windowed.
func fit_monitor():
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	if desktop():
		var window = get_window()
		if wifi.config.get_value("display", "fullscreen", true):
			window.mode = Window.MODE_FULLSCREEN
		else:
			window.mode = Window.MODE_WINDOWED
			var room = DisplayServer.screen_get_usable_rect(window.current_screen)
			window.min_size = Vector2i(640, 400)
			window.size = Vector2i(Vector2(room.size) * 0.85)
			window.position = room.position + (room.size - window.size) / 2
	fit()

func toggle_fullscreen():
	wifi.config.set_value("display", "fullscreen", not wifi.config.get_value("display", "fullscreen", true))
	Keep.save(wifi.config)
	var aspect = get_window().content_scale_aspect
	fit_monitor()
	get_window().content_scale_aspect = aspect
	refresh()

# Godot only knows Enter and Escape for these: add the pad's bottom button
# (Cross, A) and right button (Circle, B). In code, not project.godot, so a
# launcher that updated itself has them too.
static func pad_buttons():
	for pair in [["ui_accept", JOY_BUTTON_A], ["ui_cancel", JOY_BUTTON_B]]:
		var press = InputEventJoypadButton.new()
		press.device = -1
		press.button_index = pair[1]
		if not InputMap.action_has_event(pair[0], press): InputMap.action_add_event(pair[0], press)

func _unhandled_key_input(e):
	if e.is_pressed() and not e.is_echo() and desktop() and (e.keycode == KEY_F11 or (e.keycode == KEY_ENTER and e.alt_pressed)):
		toggle_fullscreen()
		get_viewport().set_input_as_handled()

# A panel across the whole screen, past the edges of the stage.
func curtain(y, h, col):
	var o = stage_origin()
	return panel(-o.x, y if y > 0 else -o.y, STAGE.x + o.x * 2, h + o.y * (2 if h >= STAGE.y else 1), col, 0)

func tone(freq: float, seconds: float, decay: float, step := 1.0) -> AudioStreamWAV:
	var rate := 22050
	var count := int(rate * seconds)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		var t := float(i) / rate
		var f := freq * (step if t > seconds * 0.3 else 1.0)
		var v := sin(TAU * f * t) * exp(-t * decay) * minf(1, t * 800) * minf(1, (count - i) / 120.0)
		data.encode_s16(i * 2, int(20000 * v))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav

func sound(stream):
	if playing or DisplayServer.get_name() == "headless" or muted(): return
	click.stream = stream
	click.play()


func stats(id) -> Dictionary:
	return wifi.config.get_value("stats", id, {"last": 0, "seconds": 0, "plays": 0})


func wifi_change():
	if not playing and wifi.peer == null and releases.auto and not releases.offers.is_empty():
		releases.call_deferred("install_next")
	on_change()

func friend_change():
	if playing: return
	if not friends.incoming.is_empty() and free_to_ask(): ask("friend", friends.incoming.values()[0].name, "wants to be friends", 0.0)
	on_change()

func typing() -> bool:
	var owner_now = get_viewport().gui_get_focus_owner()
	return owner_now is LineEdit or owner_now is TextEdit

func on_change():
	if playing: return
	if guide.showing: guide.update()
	if typing() or chat.showing or guide.showing or adder.visible: return
	call_deferred("refresh")

# A game's own cover and words are here now. The chosen button stays chosen.
func case_came(ids):
	if tab == 13 and not playing: return store.redraw(ids)
	if not tab in [0, 1, 6, 14, 15]: return
	var at = get_viewport().gui_get_focus_owner()
	if at is Button and at.get_parent() == ui: held_spot = at.position
	on_change()

# What a game shows: from its own case, else from the tables above, else from
# another version of it.
func shown(id, what: String, table: Dictionary, or_else):
	var case = cases.own(str(id))
	if case.has(what): return case[what]
	var base = base_of(id)
	return table[base] if table.has(base) else cases.kin(base).get(what, or_else)

func cover_of(id, or_else = ICON): return shown(id, "cover", ART, or_else)
func film_of(id): return shown(id, "film", FILMS, null)
func tint_of(id) -> Color: return shown(id, "tint", TINTS, Look.accent)
func sub_of(id) -> String: return shown(id, "sub", SUBS, "")
# For the back of the case. Nothing when flipside.gd has the lines.
func told_of(id) -> Array:
	var mine = cases.own(str(id)).get("told", [])
	return mine if not mine.is_empty() or store.Flipside.TOLD.has(base_of(id)) else cases.kin(base_of(id)).get("told", [])

func _exit_tree(): vault.stop()

func _notification(what):
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if lock.visible: lock.press("del")
		elif playing: leave()
		elif tab or details: change(0)
		else: home.ask_exit()
	# The window was closed, perhaps in the middle of a game.
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_all()
		clips.stop()
		party.leave()

# Settings, friends, messages, play time and the open game's own progress.
func save_all():
	if not wifi.vault: return
	if playing and game:
		count_time()
		if "circuit" in game and game.circuit and game.circuit.has_method("store_record"): game.circuit.store_record()
	friends.save()
	friends.save_chats()

# Leaving on purpose: save, fade out, close.
# ---- A new launcher that waits ---------------------------------------------
# A downloaded version opens with the next start. Somebody who never closes the
# launcher would keep the old one, so it offers the restart where it is seen
# and does it alone once nobody is using it.
const REST := 45000           # ms without a touch, on the home screen, alone
var touched_at := 0
var told_update := ""

func restart_word() -> String: return "Close to update" if OS.get_name() == "Android" else "Restart to update"

func use_update():
	# Android starts no second copy of itself; opening it again is enough.
	if OS.get_name() == "Android": shut_down()
	else:
		save_all()
		clips.stop()
		quick.stop()
		party.leave()
		releases.restart()

func resting(now: int) -> bool:
	return moving.stage == "" and taking == "" and releases.restart_ready and not releases.busy and not playing and tab == 0 and not details and not party.live() and not table.on() and not quick.on and wifi.peer == null and not lock.visible and not chat.showing and not guide.showing and not adder.visible and not invite.visible and not account.syncing and now - touched_at > REST

func watch_update():
	var now := Time.get_ticks_msec()
	if releases.restart_ready and told_update != releases.launcher.get("version", "") and not playing and not lock.visible:
		told_update = releases.launcher.get("version", "")
		touched_at = now
		chat.toast("CR8V Station " + told_update, "New version ready. " + restart_word() + ".")
		if tab in [0, 1]: refresh()
	if OS.get_name() != "Android" and get_window().has_focus() and resting(now): use_update()

func shut_down():
	save_all()
	clips.stop()
	quick.stop()
	party.leave()
	if DisplayServer.get_name() == "headless":
		get_tree().quit()
		return
	sound(tone(520.0, 0.5, 6.0, 0.66))
	var last = CanvasLayer.new()
	last.layer = 125
	add_child(last)
	var dark = ColorRect.new()
	dark.color = Color(Look.dark.darkened(0.6), 0)
	dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	last.add_child(dark)
	var bye = Label.new()
	bye.text = "See you next time."
	bye.add_theme_font_size_override("font_size", 26)
	bye.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bye.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bye.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bye.modulate.a = 0
	last.add_child(bye)
	var fade = create_tween()
	fade.tween_property(dark, "color:a", 1.0, 0.45)
	fade.parallel().tween_property(bye, "modulate:a", 1.0, 0.35)
	fade.tween_interval(0.7)
	fade.tween_property(bye, "modulate:a", 0.0, 0.25)
	account.last_call()
	fade.tween_callback(func ():
		# The last changes may still be on their way to the account.
		var until := Time.get_ticks_msec() + 2500
		while account.syncing and Time.get_ticks_msec() < until: await get_tree().process_frame
		get_tree().quit())

# The launcher's own buttons, before the game gets them.
func launcher_button(e) -> bool:
	if e is InputEventJoypadButton: chat.by_pad = true
	elif e is InputEventKey or e is InputEventMouseButton: chat.by_pad = false
	if lock.visible: return lock.handle(e)
	if player.visible: return player.handle(e)
	if adder.visible: return adder.handle(e)
	if typer.visible: return typer.handle(e)
	if e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_A and typing():
		var field = get_viewport().gui_get_focus_owner()
		if field.is_visible_in_tree() and field.editable:
			typer.open(field)
			return true
	if guide.showing:
		if e is InputEventMouse or e is InputEventScreenTouch or e is InputEventScreenDrag: return false
		if e is InputEventKey and e.keycode in [KEY_F8, KEY_F9]: pass
		else:
			guide.handle(e)
			return true
	if playing and strip.handle(e): return true
	if not e.is_pressed() or e.is_echo(): return false
	if e is InputEventKey and e.keycode == KEY_F9 and party.live():
		mute_mic()
		return true
	# The extra button: a microphone on one kind of pad, Share on the other.
	if e is InputEventJoypadButton and e.button_index == JOY_BUTTON_MISC1:
		if mic_button(e.device):
			if party.live(): mute_mic()
			return party.live()
		if playing and clips.running:
			clip_now()
			return true
	if playing and clips.running and e is InputEventKey and e.keycode == KEY_F8:
		clip_now()
		return true
	var tab_key: bool = e is InputEventKey and e.keycode == KEY_TAB
	var share: bool = e is InputEventJoypadButton and e.button_index == JOY_BUTTON_BACK
	if not tab_key and not share or invite.visible or typing() and not chat.showing: return false
	if not playing:
		if chat.showing or tab_key and not e.shift_pressed: return false
		open_guide()
		return true
	if chat.showing:
		chat.hide_panel()
		return true
	if share and not (party.live() or not party.pending.is_empty() or not party.knocks.is_empty()): return false
	if strip.showing: strip.close()
	else: strip.open()
	return true

static func mic_button(device: int) -> bool:
	var pad_name = Input.get_joy_name(device)
	return "DualSense" in pad_name or "PS5" in pad_name

func _input(e):
	Signs.meet(e)
	if not e is InputEventJoypadMotion or absf(e.axis_value) > 0.3: touched_at = Time.get_ticks_msec()
	if lock.visible: return
	if chat.showing:
		if e.is_action_pressed("ui_cancel") or (e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_BACK) or (e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_TAB):
			chat.hide_panel()
			get_viewport().set_input_as_handled()
		return
	if guide.showing or adder.visible: return
	if chat.tapped(e) and not invite.visible:
		open_chat()
		get_viewport().set_input_as_handled()
		return
	if playing or not e.is_pressed() or (e is InputEventKey and e.echo): return
	if invite.visible:
		invite.handle(e)
		if not e is InputEventMouse: get_viewport().set_input_as_handled()
		return
	if typing():
		if e.is_action_pressed("ui_cancel"):
			get_viewport().gui_release_focus()
			refresh()
			get_viewport().set_input_as_handled()
		return

	if tab == 0 and details:
		if e.is_action_pressed("ui_cancel") or e.is_action_pressed("ui_accept"):
			show_info()
			get_viewport().set_input_as_handled()
		return
	if tab == 12 and e.is_action_pressed("ui_cancel") and not account.stage in ["start", "in", "pick"]:
		account.back()
		get_viewport().set_input_as_handled()
		return
	if tab == 13 and store.handle(e):
		get_viewport().set_input_as_handled()
		return
	if tab == 14 and e.is_action_pressed("ui_cancel"):
		profile.back()
		get_viewport().set_input_as_handled()
		return
	if tab == 0:
		if home.handle(e): get_viewport().set_input_as_handled()
		return
	if e.is_action_pressed("ui_cancel"): change(5 if tab == 16 else 0)

func box(c: Color, r := 13, edge := Color.TRANSPARENT, w := 0):
	var b = StyleBoxFlat.new()
	b.bg_color = c
	b.set_corner_radius_all(r)
	b.set_border_width_all(w)
	b.border_color = edge
	return b

func panel(x, y, w, h, col, r := 13):
	var p = Panel.new()
	p.mouse_filter = MOUSE_FILTER_IGNORE
	p.position = Vector2(x, y)
	p.size = Vector2(w, h)
	var style = box(col, r)
	if col.a > 0.5 and col.a < 0.99 or col == PANEL:
		style.shadow_color = Color(Look.dark, 0.2)
		style.shadow_size = 18
		style.shadow_offset = Vector2(0, 6)
	p.add_theme_stylebox_override("panel", style)
	ui.add_child(p)
	return p

func label(x, y, w, h, s, sz, col = TEXT, bold = false, wrap = false):
	var l = Label.new()
	l.mouse_filter = MOUSE_FILTER_IGNORE
	l.position = Vector2(x, y)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_color", col)
	l.add_theme_font_size_override("font_size", sz)
	if bold: l.add_theme_font_override("font", font)
	if wrap: l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.clip_text = true
	l.text = s
	l.size = Vector2(w, h)
	ui.add_child(l)
	return l

func button(x, y, w, h, s, fn, accent = false, subtle = false):
	var b = Button.new()
	b.position = Vector2(x, y)
	b.custom_minimum_size = Vector2(w, h)
	b.size = Vector2(w, h)
	b.text = s
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", font)
	b.add_theme_font_size_override("font_size", 19)
	var r = mini(int(h / 2), 30)
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var c = Color(1, 1, 1, 0.95) if accent else (Color.TRANSPARENT if subtle else Color(1, 1, 1, 0.12))
		if state == "hover" or state == "pressed": c = Color.WHITE if accent else Color(1, 1, 1, 0.22)
		if state == "disabled": c = Color(1, 1, 1, 0.35) if accent else Color(1, 1, 1, 0.06)
		var style = box(c, r) if state != "focus" else box(Color.TRANSPARENT, r, Color.WHITE, 3)
		if state == "focus": style.expand_margin_left = 4; style.expand_margin_right = 4; style.expand_margin_top = 4; style.expand_margin_bottom = 4
		b.add_theme_stylebox_override(state, style)
	for role in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(role, INK if accent else TEXT)
	b.add_theme_color_override("font_disabled_color", Color(Look.ink, 0.7) if accent else MUTED)
	b.pressed.connect(fn)
	ui.add_child(b)
	return b

func image_at(tex, x, y, w, h):
	var img = TextureRect.new()
	img.position = Vector2(x, y)
	img.size = Vector2(w, h)
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	img.mouse_filter = MOUSE_FILTER_IGNORE
	img.texture = tex
	ui.add_child(img)
	return img

func art(tex, x, y, w, h, r := 18.0):
	var img = image_at(tex, x, y, w, h)
	img.material = ShaderMaterial.new()
	img.material.shader = preload("round.gdshader")
	img.material.set_shader_parameter("size", Vector2(w, h))
	img.material.set_shader_parameter("radius", r)
	return img

func mark(id, x, y, sz, col = MUTED):
	var icon = preload("mark.gd").new(id, col)
	icon.position = Vector2(x, y)
	icon.size = Vector2(sz, sz)
	ui.add_child(icon)

func gradient(x, y, w, h, colours, points, vertical = false):
	var tex = GradientTexture2D.new()
	tex.gradient = Gradient.new()
	tex.gradient.colors = PackedColorArray(colours)
	tex.gradient.offsets = PackedFloat32Array(points)
	tex.width = 2 if vertical else 256
	tex.height = 256 if vertical else 2
	tex.fill_to = Vector2.DOWN if vertical else Vector2.RIGHT
	var shade = image_at(tex, x, y, w, h)
	shade.stretch_mode = TextureRect.STRETCH_SCALE

func heading(x, y, w, h, s, sz):
	var l = label(x, y, w, h, s, sz)
	l.add_theme_font_override("font", preload("Display.ttf"))
	return l

func link(x, y, w, h, fn):
	var hit = button(x, y, w, h, "", fn, false, true)
	hit.add_theme_stylebox_override("hover", box(Color(1, 1, 1, 0.08), 12))
	hit.add_theme_stylebox_override("pressed", box(Color(1, 1, 1, 0.16), 12))
	hit.add_theme_stylebox_override("focus", box(Color.TRANSPARENT, 12, Color.WHITE, 3))
	return hit

func badge(x, y, s, col = MINT):
	return label(x, y, 300, 23, s, 14, col, true)

func refresh():
	if playing: return
	cases.look()
	for offers in [wifi.pending, releases.offers]:
		for id in offers.keys():
			if not vault.newer(offers[id]): offers.erase(id)
	if is_instance_valid(ip):
		last_ip = ip.text
		last_code = pin.text
		ip = null
		pin = null
	if is_instance_valid(alias_edit): nick_draft = alias_edit.text
	if is_instance_valid(code_edit): code_draft = code_edit.text
	if is_instance_valid(tell_edit): feedback.draft.text = tell_edit.text
	tell_edit = null
	code_edit = null
	alias_edit = null
	door_edit = null
	progress_label = null
	voice_rings.clear()
	for n in ui.get_children():
		ui.remove_child(n)
		n.queue_free()
	focus_target = null
	clock_label = null
	home.visible = tab == 0
	home.light = low
	backdrop.light = low
	backdrop.show()
	if tab != 0:
		curtain(0, 80, Color(Look.dark, 0.4))
		image_at(emblem.get_texture(), 28, 0, 114, 80)
		var back = button(930, 18, 130, 44, "◯  Home", change.bind(0), false, true)
		face_at(1092, 40, 19, friends.pic, friends.nickname)
		var mine = link(1066, 14, 52, 52, open_guide)
		mine.add_theme_stylebox_override("focus", box(Color.TRANSPARENT, 26, Color.WHITE, 3))
		back.add_theme_font_size_override("font_size", 16)
		clock_label = label(1130, 18, 116, 44, home.clock_text(), 22, TEXT, true)
		clock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	match tab:
		0: library()
		1: updates()
		2: network()
		3: friends_page()
		5: personalize()
		6: party_page()
		7: clips_page()
		8: safe_page()
		9: studio_page()
		10: trophies_page()
		11: persona_editor()
		12: account_page()
		13: store.page()
		14: profile.page()
		15: feedback_page()
		16: startup_page()
		17: moving_page()
	if held_spot != Vector2.INF:
		for n in ui.get_children():
			if n is Button and n.position.is_equal_approx(held_spot): focus_target = n
		held_spot = Vector2.INF
	if tab == 13: Rows.tie(Rows.of(ui))
	elif tab != 0: Rows.mend(Rows.of(ui))
	if focus_target and not focus_target.disabled: focus_target.grab_focus()

func change(id):
	if tab == 11 and id != 11: persona_done()
	if tab == 14 and id != 14: profile.finish()
	if tab == 12 and id != 12: account.left()
	if tab == 17 and id != 17: moving.stop()
	if tab == 15 and id != 15: feedback.word = ""
	if id == 13 and tab != 13: store.open = ""
	tab = id
	note = ""
	details = false
	confirm_id = ""
	refresh()
	slide_in()

# Pages glide in from the side; going home flies the cases back in.
func slide_in():
	if playing: return
	if slide: slide.kill()
	var o = stage_origin()
	ui.modulate.a = 1.0
	ui.position = o
	if tab == 0:
		home.enter()
		return
	travel += 2.0
	ui.modulate.a = 0.0
	ui.position = o + Vector2(260, 0)
	slide = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	slide.tween_property(ui, "position", o, 0.42)
	slide.tween_property(ui, "modulate:a", 1.0, 0.3)

func select(id):
	selected = id
	home.select_key("games", id)
	wifi.config.set_value("display", "last", id)
	Keep.save(wifi.config)
	details = false
	note = ""
	refresh()

func favorite():
	var favorites = wifi.config.get_value("display", "favorites", [])
	if selected in favorites: favorites.erase(selected)
	else: favorites.append(selected)
	wifi.config.set_value("display", "favorites", favorites)
	Keep.save(wifi.config)
	page = 0
	refresh()

func library():
	var favorites = wifi.config.get_value("display", "favorites", [])
	var ids = shown_games()
	ids.sort_custom(func (a, b):
		if (a in favorites) != (b in favorites): return a in favorites
		return vault.installed[a].title.naturalnocasecmp_to(vault.installed[b].title) < 0)
	if not ids.is_empty() and not selected in ids: selected = ids[0]
	var list = []
	for id in ids:
		var d = vault.installed[id]
		var pending = wifi.pending.has(id) or releases.offers.has(id)
		var newest = releases.offers.get(id, wifi.pending.get(id, {}))
		var base = base_of(id)
		var beta = d.has("beta")
		var sub = sub_of(id)
		if beta: sub = "Your changed copy" if d.has("local") else "Beta   ·   v" + str(d.version)
		var st = stats(id)
		var mins = int(st.seconds / 60)
		var played = ("%dh %02dm" % [mins / 60, mins % 60]) if mins >= 60 else (("%d min" % mins) if mins else ("< 1 min" if st.plays else "Not played"))
		var buttons = [["play", "Play"]]
		if party_games().has(id): buttons.append(["together", "Play with party" if party.live() else "Play with friends"])
		if releases.restart_ready: buttons.append(["restart", restart_word()])
		# What the case says about updates, in a ribbon over its corner.
		var ribbon = "UPDATED" if id in wifi.config.get_value("display", "fresh", []) else ""
		if pending: ribbon = "UPDATING" if releases.busy and releases.stage == "game" and releases.current == id else "UPDATE"
		if ribbon == "UPDATE": buttons.append(["update", "Update now"])
		list.append({cat = "games", key = id, title = d.title, tag = d.genre + ("   ·   ★ Favorite" if id in favorites else ""), sub = sub, base = base, film = film_of(id), cover = cover_of(id), titled = cover_of(id) != ICON, ink = tint_of(id), told = told_of(id), badge = "BETA" if beta else "", ribbon = ribbon,
			buttons = buttons, news = "     •     ".join([({UPDATING = "UPDATING NOW", UPDATE = "UPDATE READY   v" + str(newest.get("version", ""))}[ribbon] if pending else "INSTALLED   v" + d.version + "   build " + str(d.build)), "WHAT'S NEW   " + d.notes, "PLAY TIME   " + played, d.players])})
	var fresh = store.unseen()
	if list.is_empty():
		list.append({cat = "store", key = "page", title = "Store", sub = "Pick your first game.", icon = "store", buttons = [["open", "Open the store"]]})
	home.badges = {store = fresh, updates = wifi.pending.merged(releases.offers).size() + int(releases.latest != "" or releases.restart_ready), party = party.size() + int(not party.pending.is_empty()), clips = clip_new, friends = friends.incoming.size() + friends.unread.values().reduce(func (a, b): return a + b, 0)}
	var first_time = home.tiles.is_empty()
	home.set_tiles(list)
	if first_time and selected in ids: home.select_key("games", selected)
	home.profile = friends.nickname
	home.flips = wifi.config.get_value("look", "flips", true)
	home.picture = friends.pic
	home.online = friends.active()
	var status = note if note != "" else ""
	if releases.busy: status = releases.info
	home.status = status
	get_viewport().gui_release_focus()
	if details and vault.installed.has(selected):
		var d = vault.installed[selected]
		curtain(0, 800, Color(Look.dark, 0.66))
		panel(223, 146, 834, 510, Color(Look.deep.lightened(0.06), 0.98), 24)
		label(266, 176, 734, 64, d.title + "   /   Controls", 31, TEXT, true)
		label(266, 244, 740, 192, d.controls, 21, TEXT, false, true)
		label(266, 439, 734, 89, Signs.word("To come back here, pause and choose Back to CR8V Station, or press F10. On a controller, holding Options works too. Tab, or Share, opens the quick bar for your party; F9 mutes your microphone. Touch controls appear during fights on mobile without a controller."), 17, MUTED, false, true)
		focus_target = button(266, 553, 174, 58, "Done", show_info, true)

func settings_buttons():
	var list = [["look", "Personalize"]]
	if account.exists(): list.append(["account", "Account" + (": " + account.name_ if account.inside() and account.name_ != "" else "")])
	list.append(["feedback", "Feedback and ideas" + (": %d new" % feedback.waiting() if feedback.collects and feedback.waiting() else "")])
	list += [["move", "My account on another device"], ["safe", "Backup and PIN"], ["developer", "Developer"], ["graphics", "Graphics: " + ("Low" if low else "Auto")], ["version", "Version " + releases.installed + "   ·   " + ("Update ready" if releases.latest != "" or releases.restart_ready else "Up to date")]]
	if relay.exists(): list.append(["hide", "Hide my IP address: " + ("On" if relay.wanted() else "Off")])
	if desktop():
		list.append(["screen", "Screen: " + ("Full" if wifi.config.get_value("display", "fullscreen", true) else "Window")])
		list.append(["exit", "Exit"])
	return list

func home_options(cat_key, item_key):
	if cat_key != "games" or not vault.installed.has(item_key): return []
	var favorites = wifi.config.get_value("display", "favorites", [])
	var list = [["play", "Play"]]
	if releases.restart_ready: list.append(["restart", restart_word()])
	if party_games().has(item_key): list.append(["together", "Play with party" if party.live() else "Play with friends"])
	list.append(["controls", "Controls"])
	list.append(["favorite", "Remove from favorites" if item_key in favorites else "Add to favorites"])
	list.append(["feedback", "Report or suggest"])
	list.append(["updates", "Updates and version"])
	return list

func home_activate(cat_key, item_key):
	match cat_key:
		"games":
			pick(item_key)
			launch()
		"profile": open_guide()
		"store": change(13)
		"updates": change(1)
		"friends": change(3)
		"party": change(6)
		"clips": change(7)
		"trophies": open_trophies()
		"wifi": change(2)
		"look": change(5)

func home_option(cat_key, item_key, option):
	if cat_key == "games": pick(item_key)
	match option:
		"play": launch()
		"together": bring_party(item_key)
		"controls": show_info()
		"update":
			if releases.offers.has(item_key): releases.want(releases.offers[item_key])
			else: change(1)
		"favorite": favorite()
		"updates": change(1)
		"feedback": open_feedback(base_of(item_key) if cat_key == "games" else "")
		"check": releases.check()
		"restart": use_update()
		"graphics":
			toggle_low()
			back_to_settings(option)
		"screen":
			toggle_fullscreen()
			back_to_settings(option)
		"hide":
			wifi.config.set_value("relay", "hide", not relay.wanted())
			Keep.save(wifi.config)
			back_to_settings(option)
		"look": change(5)
		"safe": change(8)
		"move": change(17)
		"account": change(12)
		"developer": change(9)
		"version": change(1)
		"exit": home.ask_exit.call_deferred()
		"quit": shut_down()

# Switches flipped in the settings menu leave it open on the same row.
func back_to_settings(option):
	if Look.theme != "station": return
	var keys = settings_buttons().map(func (x): return x[0])
	home.open_settings(keys.find(option))

# The lists of the Ribbon and Edge themes (home_columns.gd).
func columns() -> Array:
	var games = []
	for i in home.tiles.size():
		var tile = home.tiles[i]
		if tile.cat != "games":
			games.append({title = tile.title, sub = tile.sub, act = home_activate.bind(tile.cat, tile.key)})
			continue
		games.append({title = tile.title, sub = (tile.get("ribbon", "").capitalize() + "   ·   " if tile.get("ribbon", "") != "" else "") + (tile.sub if tile.sub != "" else tile.tag), tile = i})
	games.append({title = "Store", sub = "%d new" % store.unseen() if store.unseen() else "Every game", act = change.bind(13)})
	var settings = []
	var subs = {look = "Theme, colours, picture and name", graphics = "Low is easier on small devices", version = "See what is new", screen = "F11 switches too", feedback = "A problem, an idea, what you think", account = account.line(), safe = "Yours to keep, on any drive", developer = "Beta builds and copies to edit"}
	for s in settings_buttons(): settings.append({title = s[1], sub = subs.get(s[0], ""), act = home_option.bind("settings", "", s[0])})
	settings[0].pic = friends.pic
	settings.push_front({title = "Trophies", sub = "Yours and your friends’", act = open_trophies})
	settings.push_front({title = "Clips", sub = "Watch, copy and set up your clips", act = change.bind(7)})
	var together = [{title = ("Party   ·   %d in" % party.size()) if party.live() else "Party", sub = "Talk, and play together", act = change.bind(6)}]
	if table.on() and table.obstacle() == "": together.push_front({title = "Go to " + party.table.title, sub = seat_word(), act = go_in})
	for g in party_games(): together.append({title = "Play " + party_games()[g].title + " together", sub = "Takes your whole party in" if party.live() else "Pick who to invite", act = bring_party.bind(g)})
	var people = [{title = "Your profile", sub = profile.mine().line if profile.mine().line != "" else "Status, bio, what you play", pic = friends.pic, act = profile.open}, {title = "Friend code and requests", sub = "Add someone, answer requests", act = change.bind(3)}]
	var ids = friends.peers.keys()
	ids.sort_custom(func (a, b): return int(friends.seen.has(a)) > int(friends.seen.has(b)))
	for id in ids:
		var on = friends.seen.has(id)
		var busy = friends.seen[id].game if on else ""
		var word = ("Playing " + busy if busy != "" else "Online") if on else friend_line(id)
		var new = friends.unread.get(id, 0)
		if on and friends.seen[id].party > 1: word += ", in a party"
		people.append({title = friends.peers[id].name, sub = word + ("   ·   %d new" % new if new else ""), pic = friends.picture_of(id), act = open_guide.bind("friend:" + id)})
		if on and not party.has_friend(id): together.append({title = "Invite " + friends.peers[id].name, sub = word, pic = friends.picture_of(id), act = party.invite.bind(id)})
	var news = [{title = "Updates", sub = "Games and launcher versions", act = change.bind(1)}, {title = "Check now", sub = releases.info, act = releases.check},
		{title = "Automatic updates: " + ("On" if releases.auto else "Off"), sub = "Games install by themselves", act = func (): releases.set_auto(not releases.auto)},
		{title = "Wi-Fi sharing", sub = "Pass games to another device nearby", act = change.bind(2)}]
	return [{key = "station", label = "Station", icon = "settings", items = settings}, {key = "games", label = "Games", icon = "games", items = games},
		{key = "party", label = "Together", icon = "play", items = together}, {key = "friends", label = "Friends", icon = "friends", items = people}, {key = "updates", label = "Updates", icon = "download", items = news}]

# Highlighting a game on the home screen makes it the selected game.
func pick(id):
	if not vault.installed.has(id): return
	selected = id
	wifi.config.set_value("display", "last", id)
	Keep.save(wifi.config)

func show_info():
	details = not details
	refresh()

func toggle_low():
	low = not low
	wifi.config.set_value("display", "low", low)
	Keep.save(wifi.config)
	refresh()

func flip(update, pages):
	if update: update_page = (update_page + 1) % pages
	else: page = (page + 1) % pages
	refresh()

func system_name():
	return "Ubuntu / Linux" if OS.get_name() == "Linux" else OS.get_name()

func updates():
	heading(45, 95, 450, 65, "UPDATES", 42)
	focus_target = button(969, 104, 266, 52, "Checking…" if releases.busy else "Check for updates", releases.check, true)
	focus_target.disabled = releases.busy or releases.restart_ready
	panel(45, 177, 1190, 148, PANEL, 9)
	mark("download", 76, 206, 42, Color.WHITE)
	label(142, 187, 770, 36, "Launcher   ·   v" + releases.installed + ("   →   v" + releases.latest if releases.latest != "" and not releases.restart_ready else ""), 23, TEXT, true)
	var about = str(releases.launcher.get("notes", "")) if releases.latest != "" else "Up to date   /   " + system_name() + "   /   " + releases.REPO
	label(143, 221, 770, 56, about, 16, MUTED, false, true)
	progress_label = label(73, 280, 1127, 38, releases.info, 17, MINT)
	if releases.restart_ready:
		focus_target = button(930, 201, 279, 58, restart_word(), use_update, true)
	elif releases.latest != "":
		var word = "Install" if releases.light or OS.get_name() in ["Android", "Linux"] else "Download"
		button(930, 201, 279, 58, word + " v" + releases.latest, releases.download_launcher, true).disabled = releases.busy
	elif releases.checked != "":
		label(924, 204, 281, 51, "Last checked   " + releases.checked, 17, MUTED).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	else:
		label(930, 204, 276, 51, "Checks every 10 minutes", 17, MUTED).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	label(45, 335, 508, 58, "Games", 24, TEXT, true)
	button(887, 338, 348, 50, "Automatic updates   ·   " + ("On" if releases.auto else "Off"), func (): releases.set_auto(not releases.auto))
	var recent = wifi.config.get_value("display", "fresh", [])
	var ids = releases.offers.keys()
	for id in wifi.pending:
		if not ids.has(id): ids.append(id)
	for id in recent:
		if not ids.has(id) and vault.installed.has(id): ids.append(id)
	for id in vault.installed:
		if not ids.has(id): ids.append(id)
	ids = ids.filter(func (id): return not vault.local.has(id) and not id in removed() and (not vault.installed.has(id) or studio.shows(vault.installed[id])))
	var pages = maxi(1, ceili(ids.size() / 3.0))
	update_page = clampi(update_page, 0, pages - 1)
	if ids.is_empty(): label(45, 426, 1170, 79, "Check for updates to find games, or import a signed .deck file.", 20, MUTED)
	for i in mini(3, ids.size() - update_page * 3):
		var id = ids[update_page * 3 + i]
		var cur = vault.installed.get(id)
		var net = releases.offers.get(id)
		var lan = wifi.pending.get(id)
		var online = net != null and (lan == null or net.build >= lan.build)
		var d = net if online else (lan if lan != null else cur)
		var y = 401 + i * 88
		panel(45, y, 1190, 80, PANEL, 6)
		image_at(cover_of(id), 57, y + 9, 105, 62)
		label(183, y + 5, 400, 38, d.title, 20, TEXT, true)
		if id in recent: badge(330, y + 14, "UPDATED", MINT)
		var version = "Installed   v" + cur.version + "   ·   Build " + str(cur.build) if cur else "New game"
		if d.has("beta"): version = version.replace("Installed", "Beta")
		label(184, y + 40, 408, 29, version, 15, MUTED)
		if online or lan:
			label(591, y + 12, 339, 54, ("GitHub" if online else "Wi-Fi") + "   /   v" + d.version + "   ·   " + String.humanize_size(vault.cost(d)), 17, MINT)
			var fn = releases.get_game.bind(id) if online else wifi.check.bind(id)
			button(976, y + 14, 232, 52, "Update" if cur else "Install", fn, true).disabled = releases.busy or wifi.peer != null
		else:
			label(593, y + 14, 330, 52, "Up to date", 17, MUTED)
			if cur.path.begins_with("user://"):
				button(976, y + 14, 232, 52, ("Confirm removal" if confirm_id == id else ("Undo update" if id in ART else "Remove build")), undo.bind(id))
			else: label(1038, y + 13, 159, 51, "Bundled", 17, MUTED)
	label(47, 665, 1188, 44, wifi.status if wifi.status != DEFAULT_LAN else "The launcher and each game update separately. Updates install by themselves, new games wait in the store, and the launcher asks first.", 16, MUTED)
	if not OS.has_feature("mobile"):
		button(45, 721, 203, 53, "Import .deck", browse)
		button(263, 721, 207, 53, "Stop watching" if inbox != "" else "Watch folder", watch_folder)
	button(487, 721, 225, 53, "Check Wi-Fi host" if wifi.address != "" else "Wi-Fi sharing", check_feed)
	if inbox != "": label(732, 718, 256, 59, inbox.get_file(), 16, MUTED)
	if pages > 1: button(1001, 720, 234, 53, "Page %d of %d" % [update_page + 1, pages], flip.bind(true, pages))

# ---- Playing together ------------------------------------------------------
# The party page is the lobby: who is here, what is on, who plays. The host
# decides and everybody lands in the game together (table.gd).

# Games several people can play, by the version that brought it.
func party_games() -> Dictionary:
	var out = {}
	for id in shown_games():
		var d = vault.installed[id]
		if d.has("local"): continue
		var s = d.get("seats")
		if s is Dictionary and s.get("least") is float and s.get("most") is float and s.most >= 2:
			out[id] = {build = d.sha256, title = d.title, least = clampi(int(s.least), 1, 10), most = clampi(int(s.most), 2, 10), watch = s.get("watch") == true}
		elif int(d.build) >= {ringside = 46}.get(id, 1 << 40):
			out[id] = {build = d.sha256, title = d.title, least = 2, most = 2, watch = false}
	return out

func seats_word(info) -> String:
	if info.most == 2: return "Two play" + (", the rest watch live" if info.watch else "")
	return "%d to %d players" % [info.least, info.most] + (", the rest watch live" if info.watch else "")

func seat_word() -> String:
	if not table.on(): return ""
	if party.table.most == 2: return ("You play " + party.name_of(table.other()) if table.part == "play" else "You watch " + table.versus())
	return "You play" if table.part == "play" else "You watch"

# "Play with friends" on a game, or from any menu.
func bring_party(id):
	if not party_games().has(id): return
	guide.close()
	pick(id)
	lobby_game = id
	if not party.live() or (party.host() and party.members.is_empty()):
		plan = id
		if tab != 6 and not playing: change(6)
		return
	if not party.host(): return ask_host(id)
	begin_table(id)

func ask_host(id):
	party.say("Let’s play %s?" % party_games()[id].title)
	chat.toast("Party", "Asked %s, who picks the game." % party.name_of(party.boss))

# The players the host has in mind, kept valid while people come and go.
func fill_lineup(id):
	var info = party_games().get(id, {})
	if info.is_empty(): return
	var able = table.able(id)
	lineup = lineup.filter(func (p): return p in able)
	for p in able:
		if lineup.size() < info.most and not p in lineup and (lineup.size() < info.least or info.most > 2): lineup.append(p)
	while lineup.size() > info.most: lineup.pop_back()

func toggle_player(peer):
	if peer in lineup: lineup.erase(peer)
	else:
		lineup.append(peer)
		var most = party_games()[lobby_game].most
		# A new one takes the place of whoever was picked last.
		if lineup.size() > most: lineup.remove_at(lineup.size() - 2)

func begin_table(id):
	fill_lineup(id)
	plan = ""
	if (wifi.peer and wifi.wanted != "") or releases.stage in ["game", "launcher"]: return chat.toast("Party", "Finishing an update. Try again in a moment.")
	var why = table.start(id, lineup)
	if why != "":
		chat.toast("Party", why)
		return
	go_in()

# Chosen before anybody was here: off we go with the first who joins.
func start_plan():
	if plan == "" or not party.host() or table.on(): return
	var info = party_games().get(plan, {})
	if info.is_empty() or info.most > 2 or table.able(plan).size() < info.least: return
	begin_table.call_deferred(plan)
	plan = ""

func go_in():
	var why = table.obstacle()
	if why != "":
		chat.toast("Party", why)
		if table.on(): releases.check()
		return
	if invite.visible and invite.kind == "table": invite.close()
	guide.close()
	straight = true
	table.staying = false
	if playing:
		if selected == party.table.game:
			seats_ready()
			show_waiting()
		else:
			# Out of the other game first. finish_game comes back here.
			leave()
		return
	selected = party.table.game
	launch()

# Before the fighter select there is a page of the game's own for whoever does
# not lead: the connection is made while it shows, and only for this match.
func show_waiting():
	if not playing or not is_instance_valid(game) or not game.has_method("waiting"): return
	game.waiting(straight and table.same_game() and not table_leads() and table.obstacle() == "" and not table.room().together())

func table_leads() -> bool:
	return table.on() and party.table.seats[0] == friends.me

func wait_info() -> Dictionary:
	if not table.on(): return {}
	var out = {host = party.name_of(party.table.seats[0]), boss = party.table.seats[0] == party.boss, others = []}
	for peer in party.members: out.others.append({name = party.members[peer].name, line = member_line(peer), ready = party.members[peer].doing in ["play", "watch"]})
	return out

func stay_out():
	straight = false

func table_called():
	if invite.visible and invite.kind == "table": invite.close()
	if guide.showing: guide.update()
	if table.on():
		var fresh = party.table.n != asked_table
		asked_table = party.table.n
		if fresh and not party.host(): call_to_game()
		elif table.same_game() and playing: straight = true
	elif not playing: on_change()
	if not playing: on_change()
	else:
		if not table.on(): straight = false
		show_waiting()

func call_to_game():
	var from = party.name_of(party.boss)
	var why = table.obstacle()
	if why != "": return chat.toast(from + " picked " + party.table.title, why)
	if playing and selected == party.table.game:
		# Already here: straight to the fighter select, unless a bout is on.
		straight = true
		seats_ready()
		show_waiting()
	elif playing: chat.toast(from + " takes the party to " + party.table.title, "Press %s to go along." % ("Tab" if Input.get_connected_joypads().is_empty() else Signs.word("Share")))
	elif not invite.visible and not chat.showing:
		ask("table", party.table.title, from + " takes everybody in   ·   " + seat_word().replace("You ", "you "), 10.0, ["Go now", "Stay here"], true)
	else: chat.toast(from + " takes the party to " + party.table.title, "Open the Party page to go along.")

# The open game has its connection: on to its own pages.
func seats_ready():
	if not playing or not is_instance_valid(game) or not straight or not table.same_game() or not table.room().together(): return
	if not game.has_method("lobby"):
		straight = false
		return
	if game.has_method("in_bout") and game.in_bout() and not table.in_fight():
		straight = false
		told("is ready. Finish here, then pick ONLINE in the main menu.")
		return
	straight = false
	game.lobby()

func told(text):
	chat.toast(duel.peer_name if table.part == "play" and duel.peer_name != "" else "Party", text)

func match_closed(reason):
	if reason != "" and table.on(): chat.toast("Match", reason)
	if not playing:
		on_change()
		releases.install_next()

# ---- Questions -------------------------------------------------------------

func free_to_ask() -> bool: return not playing and not invite.visible and not chat.showing and not typing()

func ask(kind, who, line, seconds := 30.0, names := ["Accept", "Decline"], by_itself := false):
	get_viewport().gui_release_focus()
	guide.close()
	invite.open(kind, who, line, seconds, names, by_itself)
	sound(go)
	get_window().request_attention()

func quick_key() -> String: return "Press Tab to answer." if Input.get_connected_joypads().is_empty() else Signs.word("Press Share to answer.")

func party_asked(v):
	# During a game nothing covers the picture: a notice, and the quick bar.
	if free_to_ask(): return ask("party", v.name, "%d in it   ·   your microphone turns on" % v.count)
	chat.toast(v.name, "invites you to a party. " + (quick_key() if playing else "Open the menu on your picture to answer."))
	sound(tap)

func knocked(friend):
	var who = party.knocks[friend].name
	if free_to_ask(): return ask("knock", who, "wants to join your party" if party.live() else "wants to play with you   ·   starts a party", 45.0, ["Let in", "Not now"])
	chat.toast(who, "wants to join you. " + (quick_key() if playing else "Open the menu on your picture to answer."))
	sound(tap)

func answer_party(yes):
	party.answer(yes)
	if yes: chat.toast("Party", "Joining…   F9 mutes your microphone.")

func invite_picked(yes):
	var kind = invite.kind
	invite.close()
	match kind:
		"party":
			answer_party(yes)
			if yes and tab != 6: change(6)
		"friend":
			if not friends.incoming.is_empty(): friends.answer(friends.incoming.keys()[0], yes)
		"knock":
			if not party.knocks.is_empty(): party.let_in(party.knocks.keys()[0], yes)
		"reader":
			if friends.peers.has(asked_reader): feedback.let_read(asked_reader, yes)
		"over":
			if yes:
				go_over(true)
				return
		"table":
			if yes: go_in()
			else:
				table.staying = true
				party.hello_all()
	if not playing: refresh()

# ---- The menu on the profile picture ---------------------------------------

func open_guide(where = ""):
	if invite.visible or player.visible: return
	get_viewport().gui_release_focus()
	strip.close()
	guide.under = 16.0 if playing else 78.0
	if playing:
		pad.quiet = true
		pad.release_all()
	guide.open(where)
	sound(tap)

func open_messages():
	if party.live(): open_chat("party")
	else: open_chat()

func loudness(peer) -> float:
	return party.voice.level * float(party.voice.talking) if peer == "me" else party.level(peer)

func my_line() -> String:
	if not friends.wanted: return "Offline"
	if not friends.online: return "Connecting…"
	if quick.on: return "Quick play: looking…"
	return "Online   ·   " + friends.tag_of(friends.me) if not party.live() else ("Hosting a party of %d" % party.size() if party.host() else "In %s’s party" % party.name_of(party.boss))

func member_line(peer) -> String:
	var m = party.members[peer]
	if not m.heard: return "Connecting…"
	if party.hushed(peer): return "Silenced by you"
	match m.doing:
		"play": return "In " + party.table.get("title", m.game)
		"watch": return "Watching " + party.table.get("title", m.game)
		"stay": return "Staying in the launcher"
	return "Playing " + m.game if m.game != "" else "In CR8V Station"

func friend_line(f) -> String:
	if not friends.seen.has(f):
		var last = friends.last_of(f)
		return "Last online " + Profile.ago(last) if last > 0 else "Offline"
	var s = friends.seen[f]
	var where = "Playing " + s.game if s.game != "" else "Online"
	return where + ("   ·   party of %d" % s.party if s.party > 1 else "")

func guide_rows(page_now) -> Array:
	if page_now == "seats": return seat_rows()
	if page_now.begins_with("peer:"): return member_rows(page_now.substr(5))
	if page_now.begins_with("friend:"): return friend_rows(page_now.substr(7))
	var out = []
	if not party.pending.is_empty():
		out.append({head = party.pending.name.to_upper() + " WANTS YOU IN THEIR PARTY"})
		out.append({title = "Join party", sub = "Your microphone turns on", icon = "party", act = answer_party.bind(true)})
		out.append({title = "Not now", icon = "back", act = answer_party.bind(false), quiet = true})
	for f in party.knocks: out.append({title = party.knocks[f].name, sub = "Wants to join you", pic = friends.picture_of(f), tip = "Let in", act = party.let_in.bind(f, true)})
	for f in friends.incoming: out.append({title = friends.incoming[f].name, sub = "Wants to be friends", pic = "", tip = "Accept", act = friends.answer.bind(f, true)})
	if table.on() and not (playing and table.same_game()):
		out.append({head = "NOW PLAYING"})
		out.append({title = "Go to " + party.table.title, sub = seat_word(), icon = "play", act = go_in})
	if party.live():
		out.append({head = "PARTY    /    %d OF %d" % [party.size(), party.MOST]})
		out.append({title = "Microphone", sub = party.voice.trouble if party.voice.trouble != "" else "F9 switches it too", icon = "mic_off" if party.voice.muted else "mic", tip = "Off" if party.voice.muted or party.voice.trouble != "" else "On", act = mute_mic})
		for peer in party.members:
			var m = party.members[peer]
			var signs = []
			if m.muted or party.hushed(peer): signs.append("mic_off")
			if peer == party.boss: signs.append("crown")
			out.append({title = m.name, sub = member_line(peer), pic = m.pic, peer = peer, signs = signs, into = "peer:" + peer})
		out.append({title = "Party chat", icon = "chat", act = func ():
			guide.close()
			open_chat("party")})
		if not playing and tab != 6: out.append({title = "Party page", sub = "Pick a game, pick who plays", icon = "games", act = func ():
			guide.close()
			change(6)})
		if party.host() and table.on() and party.table.most < party.size(): out.append({title = "Change who plays", sub = "Now " + table.versus(), icon = "friends", into = "seats"})
		if party.host() and table.on(): out.append({title = "Stop " + party.table.title, sub = "For the whole party", icon = "leave", act = table.end})
		out.append({title = "Leave party", icon = "leave", act = party.leave})
	var on = friends.peers.keys().filter(func (f): return friends.seen.has(f) and not party.has_friend(f))
	var off = friends.peers.keys().filter(func (f): return not friends.seen.has(f))
	for list in [on, off]: list.sort_custom(func (a, b): return friends.peers[a].name.naturalnocasecmp_to(friends.peers[b].name) < 0)
	out.append({head = "FRIENDS    /    %d ONLINE" % friends.seen.size()})
	for f in on: out.append({title = friends.peers[f].name, sub = "Invited…" if party.invites.has(f) else friend_line(f), pic = friends.picture_of(f), dot = Color("3dffa0"), signs = ["chat"] if friends.unread.has(f) else [], into = "friend:" + f})
	for f in off: out.append({title = friends.peers[f].name, sub = friend_line(f), pic = friends.picture_of(f), quiet = true, signs = ["chat"] if friends.unread.has(f) else [], into = "friend:" + f})
	if friends.wanted and friends.peers.is_empty(): out.append({title = "Nobody here yet", sub = "Your code: " + friends.shown_code(), icon = "friends", act = to_page.bind(3)})
	out.append({title = "Add a friend", sub = "With their friend code", icon = "add", act = open_adder})
	if not playing:
		out.append({head = "YOU"})
		out.append({title = "Your profile", sub = profile.mine().line if profile.mine().line != "" else "Status, bio, what you play", icon = "friends", act = profile.open})
		out.append({title = "Name, picture and theme", icon = "star", act = to_page.bind(5)})
		out.append({title = "Avatar", sub = "Your own character" if own_avatar() != "" else "Make a character that is you", icon = "star", act = to_page.bind(11)})
		out.append({title = "Trophies", sub = trophy_line(""), icon = "trophy", act = open_trophies})
		if account.exists(): out.append({title = "Account", sub = account.line(), icon = "friends", act = to_page.bind(12)})
		out.append({title = "My account on another device", sub = "Bring it here, or take it along", icon = "download", act = to_page.bind(17)})
		out.append({title = "Backup and PIN", icon = "settings", act = to_page.bind(8)})
		if studio.allowed(): out.append({title = "Developer", icon = "download", act = to_page.bind(9)})
		if Lock.there(): out.append({title = "Lock now", icon = "power", act = lock_now})
		out.append({title = "Settings", icon = "settings", act = func ():
			guide.close()
			if tab != 0: change(0)
			home.open_settings.call_deferred()})
		out.append({title = "Go offline" if friends.wanted else "Go online", icon = "wifi", act = go_offline if friends.wanted else friends.enable})
		out.append({title = "Exit", icon = "power", act = func ():
			guide.close()
			if tab != 0: change(0)
			home.ask_exit.call_deferred()})
	return out

func to_page(id):
	guide.close()
	change(id)

# The next two, picked without leaving the game.
func seat_rows() -> Array:
	if not party.host() or not table.on() or not party_games().has(party.table.game): return []
	guide.title = "Who plays next"
	if lobby_game != party.table.game:
		lobby_game = party.table.game
		lineup = party.table.seats.duplicate()
	fill_lineup(lobby_game)
	var out = []
	for peer in table.able(lobby_game):
		var own = peer == friends.me
		out.append({title = party.name_of(peer), sub = "Now playing" if peer in party.table.seats else "Watching", pic = friends.pic if own else party.members[peer].pic, tip = "Plays" if peer in lineup else "Watches", act = toggle_player.bind(peer)})
	var why = table.refusal(lobby_game, lineup)
	var line = " vs ".join(lineup.map(party.name_of))
	if why != "": out.append({title = "Start", sub = why, icon = "play", quiet = true})
	else: out.append({title = "Start " + line, sub = "Ends the fight that is on" if table.in_fight() else "", icon = "play", act = func ():
		guide.close()
		begin_table(lobby_game)})
	return out

func member_rows(peer) -> Array:
	if not party.members.has(peer): return []
	var m = party.members[peer]
	guide.title = m.name
	var out = [{title = "Hear them again" if party.hushed(peer) else "Silence", sub = "Only for you", icon = "volume" if party.hushed(peer) else "mic_off", act = party.hush.bind(peer)}]
	for f in friends.peers:
		if friends.peers[f].peer == peer and not playing: out.push_front({title = "Profile", sub = "Bio, trophies, what they play", icon = "friends", act = profile.open.bind(f)})
	var f = party.friend_of(peer)
	if f != "": out.append({title = "Message", icon = "chat", act = message_friend.bind(f)})
	elif party.bond(peer) != "": out.append({title = party.bond(peer), icon = "add", act = party.befriend.bind(peer), quiet = party.bond(peer) == "Friend request sent"})
	if m.get("stranger", false): out.append({title = "Never match us again", sub = "Leaves this party", icon = "leave", act = avoid.bind(peer)})
	if party.host():
		if m.speaks >= party.SPEAKS: out.append({title = "Make host", sub = "They pick the games from then on", icon = "crown", act = party.hand_over.bind(peer)})
		out.append({title = "Really remove %s?" % m.name if confirm_id == peer else "Remove from party", icon = "leave", act = func ():
			if confirm_id == peer:
				confirm_id = ""
				party.remove_member(peer)
			else: confirm_id = peer})
	return out

func friend_rows(f) -> Array:
	if not friends.peers.has(f): return []
	guide.title = friends.peers[f].name
	var out = []
	if not playing: out.append({title = "Profile", sub = friend_line(f), icon = "friends", act = profile.open.bind(f)})
	if friends.seen.has(f) and not party.has_friend(f):
		if party.invites.has(f): out.append({title = "Cancel invite", icon = "party", act = party.cancel.bind(f)})
		else: out.append({title = "Invite to party", sub = "Talk and play together", icon = "party", act = party.invite.bind(f)})
		if friends.seen[f].party > 0 or friends.seen[f].game != "":
			out.append({title = "Asked to join…" if party.asking.has(f) else "Ask to join them", sub = friend_line(f), icon = "eye", quiet = party.asking.has(f), act = party.knock.bind(f)})
	out.append({title = "Message", icon = "chat", tip = "%d new" % friends.unread[f] if friends.unread.has(f) else "", act = message_friend.bind(f)})
	if not playing: out.append({title = "Trophies", sub = trophy_line(f), icon = "trophy", act = open_trophies.bind(f)})
	if not playing: out.append({title = "Really remove %s?" % friends.peers[f].name if confirm_id == f else "Remove friend", icon = "leave", act = func ():
		if confirm_id == f:
			confirm_id = ""
			friends.remove(f)
		else: confirm_id = f})
	return out

func message_friend(f):
	guide.close()
	open_chat(f)

# ---- Avatar ----------------------------------------------------------------

func own_avatar() -> String:
	var w = wifi.config.get_value("look", "avatar", "")
	return w if not Persona.read(w).is_empty() else ""

func trophy_level() -> int: return Trophies.level(trophies.points(trophies.told()))

func persona_editor():
	if persona_look.is_empty(): persona_look = Persona.read(own_avatar()) if own_avatar() != "" else Persona.FIRST.duplicate()
	heading(45, 94, 640, 65, "AVATAR", 42)
	label(46, 158, 780, 42, "This is you, on your profile, in parties and on your friends’ screens.", 18, MUTED)
	panel(45, 262, 790, 496, PANEL, 14)
	for i in Persona.PAGES.size():
		var b = button(45 + i * 114, 208, 106, 44, Persona.PAGES[i], func ():
			persona_page = i
			held_spot = Vector2(45 + i * 114, 208)
			refresh(), i == persona_page)
		b.add_theme_font_size_override("font_size", 15)
		if i == persona_page: focus_target = b
	var lvl = trophy_level()
	var y = 274
	for row in Persona.ROWS.size():
		if Persona.ROWS[row][1] != persona_page or persona_page == 6: continue
		badge(66, y, Persona.ROWS[row][0])
		y += 25
		var x = 64
		if Persona.ROWS[row][2] is Array:
			for v in Persona.many(row):
				var said = Persona.ROWS[row][2][v]
				var need = Persona.opens(row, v)
				if need > lvl: said += "  ·  Level %d" % need
				var w = maxf(66.0, font.get_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 28.0)
				if x + w > 822:
					x = 64
					y += 40
				var b = button(x, y, w, 36, said, wear.bind(row, v, Vector2(x, y)), persona_look[row] == v)
				b.add_theme_font_size_override("font_size", 14)
				b.disabled = need > lvl
				x += w + 6
			y += 46
		else:
			for v in Persona.many(row):
				pick_button(x, y, 36, 36, persona_look[row] == v, wear.bind(row, v, Vector2(x, y)), func (on):
					on.draw_circle(Vector2(18, 18), 13, Persona.swatch(row, v), true, -1.0, true)
					on.draw_arc(Vector2(18, 18), 13, 0, TAU, 28, Color(1, 1, 1, 0.45), 1.2, true), 18)
				x += 41
			y += 44
	match persona_page:
		2: closet([["tops", 274]], 8, 92, 82)
		3: closet([["legs", 274], ["shoes", 498]], 10, 73, 84)
		4: closet([["hats", 274], ["eyewear", 532], ["extra", 632]], 10, 73, 73)
		6: keepsakes_grid()
	# The figure itself. It breathes, and turns with the right stick or a drag.
	panel(855, 94, 380, 590, PANEL, 14)
	var two = Look.swatch(persona_look[Persona.BACK])
	var floor_ = Control.new()
	floor_.mouse_filter = MOUSE_FILTER_IGNORE
	floor_.position = Vector2(863, 102)
	floor_.draw.connect(func ():
		on_gradient(floor_, Rect2(0, 0, 364, 574), two[0], two[1]))
	ui.add_child(floor_)
	var room = SubViewport.new()
	room.own_world_3d = true
	room.transparent_bg = true
	room.msaa_3d = Viewport.MSAA_4X
	room.size = Vector2i(546, 861)
	room.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var cam = Camera3D.new()
	Booth.stage(room, cam)
	persona_live = Persona.new()
	room.add_child(persona_live)
	persona_live.build(persona_look)
	persona_live.rotation.y = persona_turn
	ui.add_child(room)
	Booth.aim(cam, true)
	cam.fov = 27 if persona_page in [3, 5, 6] else 24
	if persona_page < 2: cam.look_at_from_position(Vector3(0, 1.62, 4.5), Vector3(0, 1.40, 0))
	var glass = image_at(room.get_texture(), 863, 102, 364, 574)
	glass.mouse_filter = MOUSE_FILTER_STOP
	glass.gui_input.connect(func (e):
		if e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT: persona_turn += e.relative.x * 0.012)
	button(855, 700, 184, 54, "Surprise me", hold_spot.bind(855, 700, func ():
		persona_look = Persona.shuffled(trophy_level(), trophies.has)
		persona_touched = true))
	button(1051, 700, 184, 54, "Done", func ():
		persona_touched = true
		change(5), true)

func on_gradient(on, r, a, b):
	on.draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray([a, a, b, b]))
	on.draw_set_transform(Vector2(r.get_center().x, r.end.y - 56), 0, Vector2(1, 0.22))
	on.draw_circle(Vector2.ZERO, 118, Color(0, 0, 0, 0.22), true, -1.0, true)
	on.draw_set_transform(Vector2.ZERO)

# Finished clothes, all in view. Press one to put it on.
func closet(racks, across, w, h):
	var word = []
	for q in racks:
		var rack = q[0]
		badge(66, q[1], Wardrobe.RACKS[rack][0])
		for i in Wardrobe.pieces(rack).size():
			var need = Wardrobe.level(rack, i)
			var open = need <= trophy_level()
			var x = 62 + (i % across) * (w + 4)
			var y = q[1] + 25 + int(i / across) * (h + 4)
			var at = Wardrobe.picture(rack, i)
			var side = h - 6
			var b = pick_button(x, y, w, h, Wardrobe.wearing(persona_look, rack, i), dress.bind(rack, i, Vector2(x, y)), func (on):
				on.draw_style_box(box(Color(0.80, 0.88, 1.0, 0.30 if open else 0.10), 12), Rect2(Vector2.ZERO, on.size))
				if Wardrobe.pieces(rack)[i][0] == "Nothing":
					on.draw_arc(on.size / 2, 15, 0, TAU, 40, MUTED, 2.5, true)
					on.draw_line(on.size / 2 + Vector2(-10.5, 10.5), on.size / 2 + Vector2(10.5, -10.5), MUTED, 2.5, true)
				else: on.draw_texture_rect_region(CLOSET, Rect2((w - side) / 2.0, 3 if open else 0, side, side), at, Color.WHITE if open else Color(0, 0, 0, 0.45))
				if not open: on.draw_string(font, Vector2(0, h - 6), "Level %d" % need, HORIZONTAL_ALIGNMENT_CENTER, w, 12, TEXT))
			var tell = func (): word[0].text = Wardrobe.pieces(rack)[i][0] + ("" if open else "   ·   opens at trophy level %d" % need)
			b.focus_entered.connect(tell)
			b.mouse_entered.connect(tell)
	word.append(label(66, 726, 740, 28, "", 16, TEXT, true))

func dress(rack, i, at):
	if Wardrobe.level(rack, i) > trophy_level(): return
	Wardrobe.put_on(persona_look, rack, i)
	persona_touched = true
	hold_spot(at.x, at.y, func (): pass)

# A piece from every game, opened by its trophies.
func keepsakes_grid():
	var words = [null, null]
	for part in 2:
		var row = [Persona.WORN, Persona.BESIDE][part]
		var top = 274 + part * 222
		badge(66, top, Persona.ROWS[row][0])
		for v in Persona.many(row):
			var keep = Persona.keep(row, v)
			var ours = keep.is_empty() or trophies.has(keep[0], keep[1])
			var step = 763.0 / Persona.many(row)
			var wide = int(step) - 6
			var x = int(62 + v * step)
			var y = top + 25
			var b = pick_button(x, y, wide, 184, persona_look[row] == v, wear.bind(row, v, Vector2(x, y)), func (on):
				on.draw_style_box(box(Color(1, 1, 1, 0.10 if ours else 0.04), 12), Rect2(Vector2.ZERO, on.size))
				if v: on.draw_texture_rect_region(KEEPS, Rect2(5, 8, wide - 10, wide - 10), Rect2((v - 1) * 144, part * 144, 144, 144), Color.WHITE if ours else Color(0, 0, 0, 0.45))
				else:
					on.draw_arc(Vector2(wide / 2.0, 54), 20, 0, TAU, 40, MUTED, 2.5, true)
					on.draw_line(Vector2(wide / 2.0 - 14, 68), Vector2(wide / 2.0 + 14, 40), MUTED, 2.5, true))
			label(x + 2, y + 97, wide - 4, 46, Persona.ROWS[row][2][v], 14, TEXT if ours else Color(TEXT, 0.7), true, true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			if v:
				if not ours: cup_at(x + 51, y + 150, 8, "gold", false)
				label(x + 2, y + 158, wide - 4, 20, game_title(keep[0]), 12, MINT if ours else MUTED, true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			var tell = func ():
				words[0].text = Persona.ROWS[row][2][v] if v else "Nothing"
				words[1].text = "" if v == 0 else ("Yours from " if ours else keep[2] + " in ") + game_title(keep[0])
			b.focus_entered.connect(tell)
			b.mouse_entered.connect(tell)
	words[0] = label(66, 720, 220, 30, "", 17, TEXT, true)
	words[1] = label(290, 720, 540, 30, "Win trophies in the games to open these.", 16, MUTED)

# What a game is called, also when it is not installed.
func game_title(base) -> String:
	if trophies.copy_of(base) != "": return studio.title_of(vault.installed[trophies.copy_of(base)])
	if releases.shelf.has(base): return releases.shelf[base].title
	for d in studio.betas.values():
		if d.base == base and studio.covers(base): return studio.title_of(d)
	return trophies.title_of(base)

func wear(row, v, at):
	if Persona.opens(row, v) > trophy_level(): return
	var keep = Persona.keep(row, v)
	if not keep.is_empty() and not trophies.has(keep[0], keep[1]):
		chat.toast(Persona.ROWS[row][2][v], keep[2] + " in " + game_title(keep[0]))
		return
	persona_look[row] = v
	persona_touched = true
	hold_spot(at.x, at.y, func (): pass)

# Kept, and sent to friends, once: on the way out.
func persona_done():
	if persona_touched and not persona_look.is_empty():
		wifi.config.set_value("look", "avatar", Persona.word(persona_look))
		friends.change_picture(own_avatar())
	persona_touched = false
	persona_look = []
	persona_live = null

# ---- Trophies --------------------------------------------------------------

func trophies_won(ids):
	if not playing: return
	var fresh = trophies.take(selected, ids)
	if fresh.is_empty(): return
	cheer.loud = not muted()
	cheer.bring(fresh, trophies.base_of(selected))
	friends.share_trophies()

func trophies_by(who) -> Dictionary:
	return trophies.told() if who == "" else friends.trophies_of(who)

func trophy_line(who) -> String:
	var whose = trophies_by(who)
	var n = trophies.tally(whose).values().reduce(func (a, b): return a + b)
	if n == 0: return "None yet"
	return "Level %d   ·   %d won" % [Trophies.level(trophies.points(whose)), n]

func open_trophies(who = ""):
	guide.close()
	trophy_who = who
	trophy_page_at = 0
	change(10)

func trophies_page():
	if trophy_who != "" and not friends.peers.has(trophy_who): trophy_who = ""
	var name_now = friends.nickname if trophy_who == "" else friends.peers[trophy_who].name
	var pic_now = friends.pic if trophy_who == "" else friends.picture_of(trophy_who)
	var whose = trophies_by(trophy_who)
	var pts = trophies.points(whose)
	var lvl = Trophies.level(pts)
	heading(45, 94, 640, 65, "TROPHIES", 42)
	label(46, 158, 1190, 42, "Won in the games, kept here. Your friends see yours, and you see theirs.", 18, MUTED)
	# People, the ones with the most points first.
	panel(45, 216, 300, 542, PANEL, 14)
	var people = friends.peers.keys()
	var worth = {}
	for f in people: worth[f] = trophies.points(friends.trophies_of(f))
	people.sort_custom(func (a, b): return worth[a] > worth[b] if worth[a] != worth[b] else friends.peers[a].name.naturalnocasecmp_to(friends.peers[b].name) < 0)
	people = [""] + people
	var stands = pic_now.begins_with("me:")
	for i in mini(4 if stands else 8, people.size()):
		var f = people[i]
		var y = 230 + i * 64
		var b = pick_button(57, y, 276, 58, f == trophy_who, func ():
			trophy_who = f
			trophy_page_at = 0
			refresh(), func (on): on.draw_style_box(box(Color(1, 1, 1, 0.05), 12), Rect2(Vector2.ZERO, on.size)))
		face_at(87, y + 29, 21, friends.pic if f == "" else friends.picture_of(f), friends.nickname if f == "" else friends.peers[f].name)
		label(118, y + 6, 206, 26, "You" if f == "" else friends.peers[f].name, 18, TEXT, true)
		label(118, y + 30, 206, 22, trophy_line(f), 14, MUTED)
		if f == trophy_who: focus_target = b
	if stands:
		var figure = Control.new()
		figure.mouse_filter = MOUSE_FILTER_IGNORE
		figure.position = Vector2(100, 482)
		figure.draw.connect(func ():
			var shot = booth.shot(pic_now, true, figure)
			if shot: figure.draw_texture_rect(shot, Rect2(0, 0, 186, 273), false))
		ui.add_child(figure)
	# Whose they are.
	panel(365, 216, 870, 118, PANEL, 14)
	face_at(424, 275, 38, pic_now, name_now)
	heading(480, 226, 330, 48, name_now.to_upper(), 30)
	label(481, 268, 330, 24, "Level %d   ·   %d points" % [lvl, pts], 16, MUTED)
	var bar = Control.new()
	bar.mouse_filter = MOUSE_FILTER_IGNORE
	bar.position = Vector2(481, 302)
	var part = float(pts - Trophies.needed(lvl)) / (Trophies.needed(lvl + 1) - Trophies.needed(lvl))
	bar.draw.connect(func ():
		bar.draw_style_box(box(Color(1, 1, 1, 0.14), 4), Rect2(0, 0, 320, 8))
		if part > 0.02: bar.draw_style_box(box(MINT, 4), Rect2(0, 0, 320 * clampf(part, 0, 1), 8)))
	ui.add_child(bar)
	var many = trophies.tally(whose)
	for i in 4:
		cup_at(858 + i * 98, 262, 25, Trophies.RANK[i], many[Trophies.RANK[i]] > 0)
		label(818 + i * 98, 294, 80, 28, str(many[Trophies.RANK[i]]), 20, TEXT, true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# One game at a time.
	var all = trophies.games()
	if all.is_empty():
		label(365, 380, 870, 60, "Update your games and they show up here.", 20, MUTED)
		return
	if not trophy_game in all: trophy_game = base_of(selected) if base_of(selected) in all else all[0]
	var list = trophies.list_of(trophy_game)
	var has = whose.get(trophy_game, [])
	var x = 365
	for g in all.slice(0, 4):
		var n = 0
		for t in trophies.list_of(g): n += int(t.id in whose.get(g, []))
		var b = button(x, 348, 206, 46, "%s   %d / %d" % [game_title(g), n, trophies.list_of(g).size()], func ():
			trophy_game = g
			trophy_page_at = 0
			refresh(), g == trophy_game)
		b.add_theme_font_size_override("font_size", 15)
		x += 216
	# What is won comes first, the best of it at the front.
	list = list.duplicate()
	var order = list.duplicate()
	list.sort_custom(func (a, b):
		if (a.id in has) != (b.id in has): return a.id in has
		if a.tier != b.tier: return Trophies.WORTH[a.tier] > Trophies.WORTH[b.tier] if a.id in has else Trophies.WORTH[a.tier] < Trophies.WORTH[b.tier]
		return order.find(a) < order.find(b))
	var pages = ceili(list.size() / 12.0)
	trophy_page_at = clampi(trophy_page_at, 0, maxi(0, pages - 1))
	for i in mini(12, list.size() - trophy_page_at * 12):
		var t = list[trophy_page_at * 12 + i]
		var got = t.id in has
		var at = Vector2(365 + (i % 3) * 292, 406 + int(i / 3) * 76)
		panel(at.x, at.y, 286, 70, Color(PANEL, 0.98 if got else 0.55), 12)
		cup_at(at.x + 31, at.y + 35, 20, t.tier, got)
		label(at.x + 62, at.y + 5, 220, 24, t.name, 16, TEXT if got else Color(TEXT, 0.72), true)
		label(at.x + 62, at.y + 26, 222, 20, t.how, 12, MUTED)
		var brings = Trophies.brings(trophy_game, t)
		if brings != "": label(at.x + 62, at.y + 44, 222, 20, ("Unlocked: " if got else "Unlocks: ") + brings, 12, MINT if got else Color(MINT, 0.75), true)
	if pages > 1: button(1085, 712, 150, 42, "More  %d / %d" % [trophy_page_at + 1, pages], hold_spot.bind(1085, 712, func ():
		trophy_page_at = (trophy_page_at + 1) % pages
		refresh())).add_theme_font_size_override("font_size", 16)

func cup_at(x, y, r, tier, there):
	var spot = Control.new()
	spot.mouse_filter = MOUSE_FILTER_IGNORE
	spot.position = Vector2(x, y)
	spot.draw.connect(func (): Trophies.cup(spot, Vector2.ZERO, r, tier, 1.0, there))
	ui.add_child(spot)

# ---- The quick bar in a game -----------------------------------------------

func strip_items() -> Array:
	var out = []
	if not party.pending.is_empty():
		out.append({icon = "party", wide = "Join " + party.pending.name, name = party.pending.name + "’s party", word = "your microphone turns on", act = answer_party.bind(true)})
		out.append({icon = "leave", wide = "No", name = "Not now", act = answer_party.bind(false)})
	for f in party.knocks:
		out.append({icon = "friends", wide = "Let in " + party.knocks[f].name, name = party.knocks[f].name + " wants to join you", act = party.let_in.bind(f, true)})
		break
	if table.on() and not table.same_game() and table.obstacle() == "": out.append({icon = "play", wide = "Go to " + party.table.title, name = seat_word(), word = "leaves this game", act = go_in})
	if party.live():
		out.append({icon = "mic_off" if party.voice.muted else "mic", bad = party.voice.muted, name = "Microphone " + ("off" if party.voice.muted else "on"), word = "press to switch", act = mute_mic})
		for peer in party.members:
			var m = party.members[peer]
			var off = party.hushed(peer)
			out.append({pic = m.pic, name = m.name, peer = peer, bad = off, word = "silenced by you, press to hear them" if off else ("their microphone is off" if m.muted else "press to silence"), act = party.hush.bind(peer)})
	out.append({icon = "chat", name = "Write", word = "party chat" if party.live() else "messages", act = func ():
		strip.close()
		open_messages()})
	out.append({icon = "flag", name = "Report or suggest", word = "about this game", act = func ():
		strip.close()
		open_tell()})
	out.append({icon = "add", name = "Add a friend", word = "with their friend code", act = open_adder})
	out.append({icon = "friends", name = "Friends and party", word = "invite, join, host", act = open_guide})
	return out

# ---- The party page --------------------------------------------------------

func party_page():
	friends.enable()
	var inside = party.live()
	var boss = not inside or party.host()
	var games_now = party_games()
	if table.on() and games_now.has(party.table.game) and lobby_game != party.table.game:
		lobby_game = party.table.game
		lineup = party.table.seats.duplicate()
	if not games_now.has(lobby_game): lobby_game = selected if games_now.has(selected) else (games_now.keys()[0] if not games_now.is_empty() else "")
	heading(45, 94, 500, 65, "PARTY", 42)
	var words = "Invite friends, talk, and take everybody into a game."
	if inside: words = "You’re the host. Pick the game and who plays." if boss else "%s is the host and picks the game." % party.name_of(party.boss)
	if inside and party.voice.trouble != "": words = party.voice.trouble + " You can still hear the others and write."
	label(46, 156, 860, 36, words, 18, MUTED)
	if lobby_game != "": fill_lineup(lobby_game)
	# Everybody, on cards. Pressing one opens what you can do.
	var all = [friends.me] + party.members.keys()
	for i in 10:
		var x = 45 + (i % 5) * 171
		var y = 204 + int(i / 5) * 190
		if i < all.size(): member_card(x, y, all[i], games_now)
		elif i < 5 or all.size() > 5:
			var free = panel(x, y, 161, 180, Color(1, 1, 1, 0.045), 16)
			free.add_theme_stylebox_override("panel", box(Color(1, 1, 1, 0.04), 16, Color(1, 1, 1, 0.16), 1))
			mark("add", x + 68, y + 66, 26, Color(1, 1, 1, 0.35))
	# Who could be here.
	var base = 592 if all.size() > 5 else 402
	panel(45, base, 845, 758 - base, PANEL, 14)
	badge(68, base + 14, "FRIENDS ONLINE")
	var ids = friends.seen.keys().filter(func (f): return friends.peers.has(f) and not party.has_friend(f))
	if ids.is_empty(): label(68, base + 46, 640, 70, "Everybody online is here already." if inside and party.members.size() > 0 else "None of your friends are online right now. Add people with their friend code.", 18, MUTED, false, true)
	var per = 4 if all.size() > 5 else 8
	var pages = maxi(1, ceili(ids.size() / float(per)))
	party_page_at = clampi(party_page_at, 0, pages - 1)
	for n in mini(per, ids.size() - party_page_at * per):
		var f = ids[party_page_at * per + n]
		var x = 62 + (n % 2) * 410
		var y = base + 44 + int(n / 2) * 60
		face_at(x + 26, y + 26, 21, friends.picture_of(f), friends.peers[f].name)
		label(x + 58, y, 200, 29, friends.peers[f].name, 18, TEXT, true)
		label(x + 58, y + 25, 214, 24, friend_line(f), 13, MUTED)
		var asked = party.invites.has(f)
		var hit = button(x + 274, y + 5, 118, 42, "Cancel" if asked else "Invite", hold_spot.bind(x + 274, y + 5, (party.cancel if asked else party.invite).bind(f)), not asked)
		if n == 0 and party.members.is_empty(): focus_target = hit
	if pages > 1: button(760, base + 8, 118, 34, "More  %d / %d" % [party_page_at + 1, pages], func ():
		party_page_at = (party_page_at + 1) % pages
		refresh()).add_theme_font_size_override("font_size", 15)
	# The last words of the party, where there is room for them.
	if all.size() <= 5 and inside and ids.size() <= 4:
		badge(68, 582, "PARTY CHAT")
		var last = party.lines.slice(-4)
		for n in last.size():
			label(68, 610 + n * 34, 130, 32, "You" if last[n].me else last[n].who, 16, MINT, true)
			label(200, 610 + n * 34, 480 if n > 1 else 670, 32, last[n].text, 17, TEXT)
		if last.is_empty(): label(68, 610, 600, 32, "Nothing written yet.", 16, MUTED)
	button(700, 700, 178, 44, "Add a friend", change.bind(3)).add_theme_font_size_override("font_size", 16)
	# What is on.
	panel(910, 98, 325, 430, PANEL, 14)
	if lobby_game != "":
		var info = games_now[lobby_game]
		art(cover_of(lobby_game), 922, 110, 301, 170, 10)
		if games_now.size() > 1 and boss and not table.on():
			for way in [-1, 1]: button(930 if way < 0 else 1171, 172, 44, 44, "‹" if way < 0 else "›", hold_spot.bind(930 if way < 0 else 1171, 172, next_game.bind(way)))
		heading(926, 288, 300, 42, info.title.to_upper(), 30)
		label(927, 326, 296, 26, seats_word(info), 15, MUTED)
		var line = ""
		if table.on(): line = table.versus() if party.table.most == 2 else "%d players" % party.table.seats.size()
		elif plan == lobby_game and party.members.is_empty(): line = "Starts when somebody joins."
		elif inside and boss and not party.members.is_empty(): line = table.refusal(lobby_game, lineup)
		if line == "" and info.most == 2 and lineup.size() == 2: line = " vs ".join(lineup.map(party.name_of))
		label(927, 352, 296, 50, line, 17, MINT, true, true)
		if table.on():
			var why = table.obstacle()
			focus_target = button(922, 408, 301, 54, "Go to the game" if why == "" else "Updates", go_in if why == "" else change.bind(1), true)
			if boss: button(922, 470, 301, 46, "Stop for everybody", table.end)
			else: label(926, 470, 296, 46, seat_word() if why == "" else why, 15, MUTED, false, true)
		elif inside and not boss: button(922, 408, 301, 54, "Ask to play this", ask_host.bind(lobby_game), true)
		else:
			var start = button(922, 408, 301, 54, "Take everybody in" if not party.members.is_empty() else "Waiting for friends" if plan == lobby_game else "Play when somebody joins", begin_table.bind(lobby_game) if not party.members.is_empty() else plan_game, true)
			if not party.members.is_empty():
				start.disabled = table.refusal(lobby_game, lineup) != ""
				focus_target = start
			elif not focus_target: focus_target = start
	else: label(934, 130, 280, 140, "None of your games can be played together yet. Look under Updates.", 18, MUTED, false, true)
	# Sound.
	panel(910, 540, 325, 218, PANEL, 14)
	var mic = button(922, 552, 301, 46, "Microphone: " + ("Off" if party.voice.muted else "On"), hold_spot.bind(922, 552, mute_mic), not party.voice.muted and inside)
	mic.disabled = not inside
	label(930, 604, 130, 42, "Friends’ volume", 15, TEXT, true)
	button(1052, 604, 44, 42, "–", hold_spot.bind(1052, 604, set_volume.bind(-0.25)))
	label(1098, 604, 78, 42, "%d%%" % roundi(party.voice.volume * 100), 17, TEXT, true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button(1179, 604, 44, 42, "+", hold_spot.bind(1179, 604, set_volume.bind(0.25)))
	button(922, 652, 301, 42, "Input: " + AudioServer.input_device.left(20), hold_spot.bind(922, 652, next_mic)).add_theme_font_size_override("font_size", 15)
	if inside:
		button(922, 702, 146, 44, "Chat", open_chat.bind("party"))
		button(1077, 702, 146, 44, "Leave", party.leave)
	else: label(930, 700, 290, 48, "Your microphone is only on while you are in a party.", 14, MUTED, false, true)

# ---- Quick play ------------------------------------------------------------

# Only from inside a game: nothing in the launcher itself offers it.
# `how`: "quick" for the first player there is, "host" for an open lobby with
# `words` on it, "look" to search the lobbies.
func quick_play(id, how = "quick", words = ""):
	guide.close()
	if quick.on:
		var same = quick.how == how
		quick.stop()
		if same: return
	var why = quick.obstacle()
	if why != "": return chat.toast("Quick play", why)
	if not party_games().has(id): return
	if not wifi.config.get_value("quick", "known", false) and not relay.hides():
		# A game with a page for this says it there and asks itself.
		if quick_game != id:
			quick_game = id
			return chat.toast("Quick play", "You play a stranger over a direct connection, so they can see your IP address. Press again to go ahead.")
		know_strangers()
		return quick_play(id, how, words)
	plan = ""
	lobby_game = id
	quick.begin(id, party_games()[id].build, party_games()[id].title, how, words)
	if how == "quick": chat.toast("Quick play", "Looking for somebody. You can play until then.")
	elif how == "host": chat.toast("Lobby", "Open. Anybody searching for a game can join.")

func know_strangers():
	wifi.config.set_value("quick", "known", true)
	Keep.save(wifi.config)

# ---- What a game shows of all this on pages of its own ---------------------

func open_adder():
	guide.close()
	strip.close()
	friends.enable()
	friends.identity()
	if playing:
		pad.quiet = true
		pad.release_all()
	adder.send = add_by_code
	adder.open(friends.shown_code())
	sound(tap)

func add_by_code(code) -> String:
	friends.request(code)
	return friends.status

# Everything a game's own online page needs, in plain values.
func net_state() -> Dictionary:
	var out = {me = friends.nickname, code = friends.shown_code() if friends.code != "" else "", online = friends.online, known = wifi.config.get_value("quick", "known", false) or relay.hides(), can = party_games().has(selected),
		how = quick.how if quick.on and quick.game == selected else "", word = quick.word, blocked = quick.obstacle(), lobbies = [], friends = [], asks = [], party = []}
	if quick.on and quick.game == selected:
		for n in quick.lobbies: out.lobbies.append({n = n, name = quick.lobbies[n].name, line = quick.lobbies[n].line})
	for f in friends.peers: out.friends.append({id = f, name = friends.peers[f].name, line = friend_line(f), on = friends.seen.has(f), asked = party.invites.has(f), inside = party.has_friend(f)})
	out.friends.sort_custom(func (a, b): return a.on and not b.on or a.on == b.on and a.name.naturalnocasecmp_to(b.name) < 0)
	if not party.pending.is_empty(): out.asks.append({kind = "party", id = "", name = party.pending.name})
	for f in party.knocks: out.asks.append({kind = "knock", id = f, name = party.knocks[f].name})
	for f in friends.incoming: out.asks.append({kind = "friend", id = f, name = friends.incoming[f].name})
	for peer in party.members: out.party.append({peer = peer, name = party.members[peer].name, bond = party.bond(peer), line = member_line(peer)})
	return out

func net_act(what, arg = null):
	match what:
		"open": friends.enable()
		"known": know_strangers()
		"quick", "look": quick_play(selected, what)
		"host": quick_play(selected, "host", str(arg))
		"again": if quick.on and quick.how == "look" and quick.phase == "look" and quick.open: quick.survey()
		"stop": quick.stop()
		"join": quick.join(int(arg))
		"invite":
			if not friends.peers.has(arg): return
			if party.invites.has(arg): return party.cancel(arg)
			# Whoever comes is taken straight into this game.
			if not table.on() and (not party.live() or party.host()):
				plan = selected
				lobby_game = selected
			party.invite(arg)
		"add": open_adder()
		"befriend": party.befriend(arg)
		"leave": party.leave()
		"yes", "no":
			var yes = what == "yes"
			match arg.kind:
				"party": answer_party(yes)
				"knock": party.let_in(arg.id, yes)
				"friend": friends.answer(arg.id, yes)

func quick_change():
	if quick.word != "" and not quick.on and not party.live(): chat.toast("Quick play", quick.word)
	if guide.showing: guide.update()
	if not playing: on_change()

func quick_met(_peer, who, first):
	chat.toast("Quick play", "Found %s. Your microphone is off." % who)
	sound(go)
	if first: plan = quick.game

func avoid(peer):
	quick.avoid[peer] = true
	wifi.config.set_value("quick", "avoid", quick.avoid.keys().slice(-200))
	Keep.save(wifi.config)
	guide.close()
	party.leave()
	chat.toast("Quick play", "You won’t be matched with them again.")

# ---- Developer -------------------------------------------------------------
# Beta builds and copies to edit. studio.gd does the work.

# The game a beta or a changed copy belongs to; any other game is its own.
func base_of(id) -> String:
	return studio.base_of(vault.installed[id]) if vault.installed.has(id) else str(id).get_slice("__", 0)

func shown_games() -> Array:
	return vault.installed.keys().filter(func (id): return studio.shows(vault.installed[id]) and not id in removed())

# Games that came with the launcher cannot be deleted from inside it, so these
# are only put away. Saves always stay.
func removed() -> Array: return wifi.config.get_value("display", "removed", [])

func bring_back(id):
	var list = removed().duplicate()
	list.erase(id)
	wifi.config.set_value("display", "removed", list)
	Keep.save(wifi.config)

func put_away(id):
	releases.unwant(id)
	while vault.installed.has(id) and vault.installed[id].path.begins_with(vault.ROOT):
		var before = vault.installed[id].build
		vault.rollback(id)
		if vault.installed.has(id) and vault.installed[id].build == before: break
	if vault.installed.has(id):
		wifi.config.set_value("display", "removed", removed() + [id])
		Keep.save(wifi.config)
	releases.offers.erase(id)
	if selected == id and not shown_games().is_empty(): selected = shown_games()[0]

# ---- What players want to say ----------------------------------------------

func open_feedback(about = ""):
	if about != "": feedback.draft.about = about
	feedback.sheet = "write"
	change(15)

func about_id(base) -> String:
	for id in [base, base + "__next"]: if vault.installed.has(id): return id
	return ""

func about_title(base) -> String:
	if base == feedback.STATION: return "CR8V Station"
	var id = about_id(base)
	return str(vault.installed[id].title) if id != "" else base.capitalize()

func about_version(base) -> String:
	var id = about_id(base)
	return str(vault.installed[id].version) if id != "" else str(releases.installed)

var asked_reader := ""        # the friend the question on screen is about

func feedback_page():
	heading(45, 94, 700, 65, "FEEDBACK", 42)
	var line = feedback.word if feedback.word != "" else "What broke, what you want, or what you think. It goes to the people who make it."
	label(46, 158, 720, 42, line, 18, MINT if feedback.word != "" else MUTED)
	var sheets = [["write", "Write"], ["mine", "Sent"]] + ([["box", "Box" + ("   %d" % feedback.waiting() if feedback.waiting() else "")]] if feedback.collects else [])
	for i in sheets.size():
		var b = button(1235 - (sheets.size() - i) * 152 + 8, 150, 144, 48, sheets[i][1], func ():
			feedback.sheet = sheets[i][0]
			feedback.page = 0
			feedback.word = ""
			refresh(), feedback.sheet == sheets[i][0])
		b.add_theme_font_size_override("font_size", 17)
	match feedback.sheet:
		"readers": feedback_readers()
		"mine": feedback_list(feedback.mine.duplicate(), false)
		"box": feedback_list(feedback.shown_box(), true)
		_: feedback_form()

# Who else may read the box: every friend at once, a press says yes or no.
func feedback_readers():
	panel(45, 216, 1190, 542, PANEL, 14)
	badge(74, 234, "WHO ELSE READS THIS BOX?")
	label(74, 262, 1130, 56, "For your own second account, or somebody who builds the games with you. They get everything in here, old and new, whenever you are both online.  On that account: be friends with this one, then turn on “I make games” on the feedback page.", 16, MUTED, false, true)
	var ids = friends.peers.keys()
	if ids.is_empty(): label(74, 340, 900, 60, "No friends yet. Add your other account under Friends first.", 20, TEXT)
	var pages = maxi(1, ceili(ids.size() / 12.0))
	feedback.page = clampi(feedback.page, 0, pages - 1)
	for i in mini(12, ids.size() - feedback.page * 12):
		var id = ids[feedback.page * 12 + i]
		var on = feedback.readers.get(id, false)
		var x = 74 + (i % 3) * 384
		var y = 334 + int(i / 3) * 86
		var b = button(x, y, 368, 74, "", func ():
			asked_reader = id
			feedback.let_read(id, not on)
			feedback.word = friends.peers[id].name + (" no longer gets new feedback." if on else " gets a copy of everything in your box.")
			refresh(), on)
		if focus_target == null or id == asked_reader: focus_target = b
		face_at(x + 40, y + 37, 24, friends.picture_of(id), friends.peers[id].name)
		label(x + 78, y + 10, 280, 28, friends.peers[id].name, 19, Look.ink if on else TEXT, true).clip_text = true
		label(x + 78, y + 38, 280, 24, feedback.reading(id), 14, Look.ink if on else MUTED).clip_text = true
	button(74, 690, 240, 48, "Back to the box", func ():
		feedback.sheet = "box"
		feedback.page = 0
		refresh())
	if pages > 1: button(1000, 690, 206, 48, "Page %d of %d" % [feedback.page + 1, pages], func ():
		feedback.page = (feedback.page + 1) % pages
		refresh())

func feedback_form():
	var draft = feedback.draft
	var abouts = [feedback.STATION]
	for id in shown_games(): if not base_of(id) in abouts: abouts.append(base_of(id))
	if not draft.about in abouts: draft.about = feedback.STATION
	panel(45, 216, 560, 542, PANEL, 14)
	badge(74, 234, "WHAT IS IT ABOUT?")
	var pages = ceili(abouts.size() / 8.0)
	feedback.page = clampi(feedback.page, 0, pages - 1)
	for i in mini(8, abouts.size() - feedback.page * 8):
		var a = abouts[feedback.page * 8 + i]
		var x = 74 + (i % 4) * 128
		var y = 266 + int(i / 4) * 216
		var on = a == draft.about
		if on: panel(x - 5, y - 5, 126, 204, Color.WHITE, 14)
		panel(x, y, 116, 146, Look.deep, 10)
		if a == feedback.STATION: image_at(preload("logo_white.png"), x + 15, y + 46, 86, 53)
		else: art(cover_of(a), x, y, 116, 146, 10.0)
		var w = label(x, y + 148, 116, 46, about_title(a), 14, Look.ink if on else TEXT, true, true)
		w.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		link(x, y, 116, 194, func ():
			draft.about = a
			refresh())
	if pages > 1: button(486, 226, 96, 34, "%d of %d" % [feedback.page + 1, pages], func ():
		feedback.page = (feedback.page + 1) % pages
		refresh())
	panel(625, 216, 610, 542, PANEL, 14)
	badge(654, 234, "WHAT IS IT?")
	var i = 0
	for k in feedback.KINDS:
		var b = button(654 + i * 186, 264, 178, 50, feedback.KINDS[k][0], func ():
			draft.kind = k
			refresh(), draft.kind == k)
		if draft.kind == k: focus_target = b
		b.add_theme_font_size_override("font_size", 16)
		i += 1
	tell_edit = TextEdit.new()
	tell_edit.position = Vector2(654, 330)
	tell_edit.size = Vector2(552, 270)
	tell_edit.placeholder_text = feedback.KINDS[draft.kind][1]
	tell_edit.text = draft.text
	tell_edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	tell_edit.set_meta("most", feedback.LONGEST)
	tell_edit.add_theme_font_size_override("font_size", 20)
	var paper = box(Color(0, 0, 0, 0.35), 14, LINE, 2)
	paper.set_content_margin_all(16)
	tell_edit.add_theme_stylebox_override("normal", paper)
	tell_edit.add_theme_stylebox_override("focus", box(Color.TRANSPARENT, 14, Color.WHITE, 3))
	tell_edit.add_theme_color_override("font_color", TEXT)
	tell_edit.add_theme_color_override("font_placeholder_color", Color("7f9fce"))
	tell_edit.add_theme_color_override("caret_color", MINT)
	ui.add_child(tell_edit)
	label(654, 612, 552, 50, "Goes along: %s v%s, launcher %s, %s. Nothing else." % [about_title(draft.about), about_version(draft.about), releases.installed, OS.get_name()], 14, MUTED, false, true)
	var who = feedback.makers()
	var to = "Goes to " + ", ".join(who.map(func (f): return friends.peers[f].name)) if not who.is_empty() else ("Goes into your own box" if feedback.collects else "Waits here until a friend who makes the games is on your list")
	label(654, 654, 552, 26, to, 15, MINT if not who.is_empty() or feedback.collects else MUTED)
	button(654, 690, 240, 52, "Send", send_feedback, true)
	button(910, 690, 296, 48, "I make games: " + ("on" if feedback.collects else "off"), func ():
		feedback.collect(not feedback.collects)
		feedback.word = "Friends’ feedback now comes to you, under Box." if feedback.collects else "Your box is closed. What is in it stays."
		refresh())

func send_feedback():
	var draft = feedback.draft
	draft.text = tell_edit.text
	if not feedback.write(draft.about, about_title(draft.about), about_version(draft.about), str(releases.installed), draft.kind, draft.text):
		feedback.word = "Write a few words first."
		return refresh()
	draft.text = ""
	tell_edit.text = ""
	feedback.word = "Thank you. " + feedback.state(feedback.mine[-1]) + "."
	sound(tap)
	refresh()

func feedback_list(list, received):
	panel(45, 216, 1190, 542, PANEL, 14)
	if not received: list.reverse()
	if list.is_empty(): label(74, 250, 900, 60, "Nothing here yet.", 20, MUTED)
	var pages = maxi(1, ceili(list.size() / 5.0))
	feedback.page = clampi(feedback.page, 0, pages - 1)
	for i in mini(5, list.size() - feedback.page * 5):
		var q = list[feedback.page * 5 + i]
		var y = 228 + i * 90
		var done = received and q.done
		panel(57, y, 1166, 82, Color(0, 0, 0, 0.16 if done else 0.28), 12)
		panel(57, y, 7, 82, feedback.TINT[q.kind], 3)
		var tone = MUTED if done else TEXT
		label(80, y + 8, 200, 24, feedback.SHORT[q.kind], 13, feedback.TINT[q.kind], true)
		label(80, y + 32, 220, 24, q.title, 16, tone, true)
		label(80, y + 54, 230, 22, "%s   ·   v%s" % [q.who, q.ver] if received else "v" + q.ver, 13, MUTED)
		var t = label(316, y + 6, 740 if received else 880, 70 if received else 48, q.text, 16, tone, false, true)
		t.clip_text = true
		t.max_lines_visible = 3 if received else 2
		t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		if received: button(1076, y + 16, 132, 50, "Open again" if q.done else "Done", func ():
			q.done = not q.done
			feedback.save()
			refresh())
		else: label(316, y + 54, 880, 22, feedback.state(q), 13, MUTED)
	if received: button(766 if not list.is_empty() else 74, 690, 218, 48, "Who else reads this", func ():
		feedback.sheet = "readers"
		feedback.page = 0
		feedback.word = ""
		refresh())
	if received and not list.is_empty():
		var tops = [""]
		for q in feedback.box: if not q.about in tops: tops.append(q.about)
		button(74, 690, 330, 52, "Copy what is open", func ():
			DisplayServer.clipboard_set(feedback.as_text())
			feedback.word = "Copied. Paste it wherever you work on the game."
			refresh(), true)
		if tops.size() > 2: button(420, 690, 330, 48, "Showing: " + ("everything" if feedback.filter == "" else about_title(feedback.filter)), func ():
			feedback.filter = tops[(tops.find(feedback.filter) + 1) % tops.size()]
			feedback.page = 0
			refresh())
	if pages > 1: button(1000, 690, 206, 48, "Page %d of %d" % [feedback.page + 1, pages], func ():
		feedback.page = (feedback.page + 1) % pages
		refresh())

func studio_page():
	heading(45, 94, 900, 65, "DEVELOPER", 42)
	var who = studio.person()
	var line = studio.word
	if line == "": line = ("Signed in as " + str(who.get("name", ""))) if not who.is_empty() else "For the people who make and test the games."
	label(46, 158, 1190, 42, line, 18, MINT if studio.word != "" else MUTED)
	if not studio.allowed(): return studio_door()
	if studio.asking != "": return studio_question()
	panel(45, 216, 700, 542, PANEL, 14)
	panel(765, 216, 470, 542, PANEL, 14)
	badge(74, 238, "BETA BUILDS")
	var list = studio.listed()
	var pages = maxi(1, ceili(list.size() / 4.0))
	studio.page = clampi(studio.page, 0, pages - 1)
	if list.is_empty(): label(74, 280, 640, 110, "Nothing to try right now. New betas show up here by themselves, next to the games everybody has.", 19, MUTED, false, true).vertical_alignment = VERTICAL_ALIGNMENT_TOP
	for i in mini(4, list.size() - studio.page * 4):
		var d = list[studio.page * 4 + i]
		var cur = vault.installed.get(d.id)
		var y = 272 + i * 100
		label(74, y, 400, 34, d.title, 21, TEXT, true)
		label(74, y + 34, 400, 48, "v" + d.version + ("   ·   " + d.notes if d.notes != "" else ""), 15, MUTED, false, true)
		if cur == null or vault.newer(d):
			var got = button(486, y + 14, 230, 52, "Update" if cur else "Install   ·   " + String.humanize_size(vault.cost(d)), studio_get.bind(d), true)
			got.disabled = releases.busy
			if focus_target == null: focus_target = got
		else:
			var play = button(486, y + 14, 112, 52, "Play", studio_play.bind(d.id), true)
			if focus_target == null: focus_target = play
			button(606, y + 14, 110, 52, "Sure?" if confirm_id == d.id else "Remove", studio_remove.bind(d.id))
	button(74, 690, 230, 48, "Checking…" if releases.busy else "Check now", releases.check).disabled = releases.busy
	if pages > 1: button(486, 690, 230, 48, "Page %d of %d" % [studio.page + 1, pages], func ():
		studio.page = (studio.page + 1) % pages
		refresh())
	badge(794, 238, "MAKE CHANGES")
	var dialog = DisplayServer.has_feature(DisplayServer.FEATURE_NATIVE_DIALOG_FILE) or not OS.has_feature("mobile")
	var games = studio.workable()
	if not studio.pick in games: studio.pick = games[0] if not games.is_empty() else ""
	if studio.pick != "":
		var g = vault.installed[studio.pick]
		var turn = button(794, 270, 412, 48, g.title + "   v" + g.version + ("   ▸" if games.size() > 1 else ""), func ():
			studio.pick = games[(games.find(studio.pick) + 1) % games.size()]
			refresh())
		turn.disabled = games.size() < 2
		var give = button(794, 328, 412, 54, "Get an editable copy…", pick_place.bind("out"), true)
		give.disabled = not dialog
		if focus_target == null: focus_target = give
	button(794, 392, 412, 54, "Open a changed copy…", pick_place.bind("folder")).disabled = not dialog
	button(794, 456, 412, 54, "Open a zip somebody sent…", pick_place.bind("zip")).disabled = not dialog
	if studio.copy != "" and not vault.local.is_empty():
		var id = vault.local.keys()[0]
		label(794, 520, 412, 30, vault.local[id].title + "   ·   " + studio.copy.get_file(), 16, MINT)
		button(794, 554, 200, 50, "Play it", studio_play.bind(id))
		button(1006, 554, 200, 50, "Save as one file…", pick_place.bind("save"))
		button(794, 614, 412, 48, "Take it off the home screen", studio.forget_copy)
	else: label(794, 520, 412, 150, "An editable copy is a normal Godot project. Change what you like, open it here, and it sits beside the real game.", 17, MUTED, false, true).vertical_alignment = VERTICAL_ALIGNMENT_TOP
	button(794, 690, 412, 48, "Turn developer access off", studio.turn.bind(false))

func studio_door():
	panel(45, 216, 700, 330, PANEL, 14)
	badge(74, 238, "DEVELOPER CODE")
	label(74, 268, 640, 70, "This page is for developers and invited testers. Type the code you were given. It stays on this device.", 19, TEXT, false, true)
	door_edit = edit(74, 350, 640, "XXXX-XXXX-XXXX", "", 64)
	door_edit.secret = true
	door_edit.text_submitted.connect(studio.enter)
	focus_target = button(74, 440, 300, 58, "Checking…" if studio.working else "Unlock", func (): studio.enter(door_edit.text), true)
	focus_target.disabled = studio.working

func studio_question():
	var d = studio.look(studio.asking)
	panel(45, 216, 860, 400, PANEL, 14)
	badge(74, 238, "OPEN THIS COPY?")
	label(74, 268, 800, 44, str(d.get("title", "")) + "   v" + str(d.get("version", "")), 26, TEXT, true)
	label(74, 312, 800, 40, studio.asking, 16, MUTED)
	label(74, 360, 800, 110, "A game is a program. This one is not checked or signed, so it could do anything on this computer that you can. Open it only if you made it or trust the person who did.", 19, TEXT, false, true)
	button(74, 500, 300, 58, "Yes, open it", studio.accept_copy)
	focus_target = button(390, 500, 300, 58, "No", func ():
		studio.asking = ""
		refresh(), true)

func studio_get(d):
	releases.offers[d.id] = d
	releases.get_game(d.id)

func studio_play(id):
	if not vault.installed.has(id): return
	select(id)
	launch()

func studio_remove(id):
	if confirm_id != id: confirm_id = id
	else:
		confirm_id = ""
		vault.rollback(id)
	refresh()

func pick_place(what):
	picker = FileDialog.new()
	picker.file_mode = {save = FileDialog.FILE_MODE_SAVE_FILE, zip = FileDialog.FILE_MODE_OPEN_FILE}.get(what, FileDialog.FILE_MODE_OPEN_DIR)
	picker.access = FileDialog.ACCESS_FILESYSTEM
	picker.title = {out = "Where should your copy go?", folder = "Choose the folder of the changed game", zip = "Choose the zip", save = "Save your changed game"}[what]
	if what in ["zip", "save"]: picker.add_filter("*.zip", "Changed game")
	if what == "save": picker.current_file = studio.copy.get_file() + ".zip"
	picker.current_dir = OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
	picker.use_native_dialog = true
	add_child(picker)
	var chosen = func (path):
		picker.queue_free()
		match what:
			"out":
				studio.say("Writing your copy…")
				var folder = await vault.apart(studio.hand_out.bind(studio.pick, path))
				if folder:
					studio.say("Your copy is in " + folder)
					OS.shell_open(folder)
			"save":
				studio.say("Saving…")
				vault.apart(studio.save_copy.bind(path))
			_:
				studio.say("Reading it…")
				vault.apart(studio.bring_in.bind(path))
	picker.file_selected.connect(chosen)
	picker.dir_selected.connect(chosen)
	picker.canceled.connect(picker.queue_free)
	picker.popup_centered_ratio(0.8)

# ---- Account ---------------------------------------------------------------

var account_drawn = []

func account_change():
	if tab == 12 and not playing:
		# A save in the background does not wipe what somebody types.
		var now = [account.stage, account.word, account.busy]
		if now == account_drawn and typing(): return
		get_viewport().gui_release_focus()
		refresh()
	elif account.stage == "pick" and not playing: chat.toast("Your account", "Another device saved something else. Open Account to choose.")

# Saves from another device are in place. The same person just reads them
# again; somebody else's things need a fresh start, like a backup.
func account_arrived(same):
	if same:
		friends.setup(wifi.config)
		nick_draft = friends.nickname
		trophies.won = {}
		trophies.setup(vault)
		Look.setup(wifi.config)
		apply_look()
		chat.toast("Your account", "Your progress from another device is here.")
		return on_change()
	party.leave()
	Keep.shut = true
	if DisplayServer.get_name() == "headless": return
	if OS.has_feature("mobile"): return account.say("Your things are here. Close CR8V Station and open it again.")
	chat.toast("Your account", "Your things are here. CR8V Station opens again now.")
	await get_tree().create_timer(2.0).timeout
	OS.set_restart_on_exit(true, OS.get_cmdline_args())
	get_tree().quit()

func field(y, name_of, hint, value, secret = false, limit = 200):
	label(74, y, 640, 26, name_of, 16, MINT, true)
	var e = edit(74, y + 28, 640, hint, value, limit)
	e.size.y = 54
	e.name = name_of
	e.secret = secret
	e.alignment = HORIZONTAL_ALIGNMENT_LEFT
	e.add_theme_font_size_override("font_size", 21)
	for look in ["normal", "focus"]:
		var s = e.get_theme_stylebox(look).duplicate()
		s.content_margin_left = 18
		e.add_theme_stylebox_override(look, s)
	e.editable = not account.busy
	return e

# Enter goes to the next field, and sends from the last one.
func in_a_row(fields, send_it):
	for i in fields.size(): fields[i].text_submitted.connect(func (_t): fields[i + 1].grab_focus() if i + 1 < fields.size() else send_it.call())
	focus_target = null
	for f in fields:
		if f.text == "" and not account.busy:
			f.grab_focus.call_deferred()
			break

func account_page():
	var a = account
	account_drawn = [a.stage, a.word, a.busy]
	heading(45, 94, 900, 65, "ACCOUNT", 42)
	var hello = "Nobody has to have one. Everything works without it." if not a.inside() else ""
	label(46, 158, 1190, 42, a.word if a.word != "" else hello, 18, MUTED if a.word == "" else MINT if a.good else Color("ff9aa2"))
	panel(45, 216, 700, 542, PANEL, 14)
	panel(765, 216, 470, 542, PANEL, 14)
	badge(794, 238, "WHAT IT IS GOOD FOR" if not a.inside() else "WHAT IS IN IT")
	label(794, 268, 412, 176, "Your name, picture, avatar, friends, trophies and game saves follow you to any computer you sign in on, and come back if this one breaks. Your name is yours: nobody else can take it. Forgot the password? You get a code by email.", 17, TEXT, false, true).vertical_alignment = VERTICAL_ALIGNMENT_TOP
	badge(794, 462, "GOOD TO KNOW")
	label(794, 492, 412, 256, "Your messages, clips and PIN never leave this device. Your email is used for codes only and never shown to other players. The saves are kept by a service called Supabase in a project of the maker of these games, who could look at them if they had to, but never at your password. Under 13? Ask a parent first.", 16, MUTED, false, true).vertical_alignment = VERTICAL_ALIGNMENT_TOP
	var go_on = func (x, y, w, said, act, main = true):
		var b = button(x, y, w, 56, said, act, main)
		b.disabled = a.busy
		return b
	match a.stage:
		"start":
			badge(74, 238, "SIGN IN")
			var mail = field(268, "Email", "you@example.com", a.typed.email)
			var pass_field = field(362, "Password", "", "", true)
			var act = func (): a.sign_in(mail.text, pass_field.text)
			go_on.call(74, 470, 310, "Sign in", act)
			go_on.call(404, 470, 310, "Forgot the password", func ():
				a.typed.email = mail.text
				a.turn("forgot"), false)
			label(74, 556, 640, 40, "New here?", 19, TEXT, true)
			go_on.call(74, 602, 310, "Make an account", func ():
				a.typed.email = mail.text
				if a.typed.name == "": a.typed.name = friends.nickname if friends.nickname != "Player" else ""
				a.turn("new"), false)
			in_a_row([mail, pass_field], act)
		"new":
			badge(74, 238, "A NEW ACCOUNT")
			var who = field(264, "Name, for everybody to see", "2 to 18 letters and numbers", a.typed.name, false, 18)
			var mail = field(354, "Email", "you@example.com", a.typed.email)
			var pass_field = field(444, "Password, 8 characters or more", "", "", true)
			var act = func (): a.sign_up(who.text, mail.text, pass_field.text)
			go_on.call(74, 556, 310, "Send me a code", act)
			go_on.call(404, 556, 310, "Back", a.back, false)
			label(74, 630, 640, 60, "Use a password you use nowhere else.", 16, MUTED, false, true)
			in_a_row([who, mail, pass_field], act)
		"code":
			badge(74, 238, "THE CODE FROM THE EMAIL")
			var code_field = field(268, "Code", "123456", "", false, 14)
			code_field.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
			var act = func (): a.give_code(code_field.text)
			go_on.call(74, 378, 310, "Go on", act)
			go_on.call(404, 378, 310, "Send a new one", a.again, false)
			go_on.call(74, 446, 310, "Back", a.back, false)
			label(74, 526, 640, 120, "It can take a minute. Look in the spam folder too. Nothing there? " + ("That email may have an account already: go back and sign in, or ask for a new password." if a.purpose == "signup" else "That email may have no account."), 17, MUTED, false, true).vertical_alignment = VERTICAL_ALIGNMENT_TOP
			in_a_row([code_field], act)
		"forgot":
			badge(74, 238, "A NEW PASSWORD")
			var mail = field(268, "The email of your account", "you@example.com", a.typed.email)
			var act = func (): a.forgot(mail.text)
			focus_target = go_on.call(74, 378, 310, "Send me a code", act)
			go_on.call(404, 378, 310, "Back", a.back, false)
			mail.text_submitted.connect(func (_t): act.call())
		"pass":
			badge(74, 238, "A NEW PASSWORD")
			var one = field(268, "New password, 8 characters or more", "", "", true)
			var two = field(362, "The same again", "", "", true)
			var act = func (): a.new_password(one.text, two.text)
			go_on.call(74, 470, 310, "Use it", act)
			in_a_row([one, two], act)
		"pick":
			badge(74, 238, "WHICH ONE SHOULD GO ON?")
			label(74, 268, 640, 100, "Your account has other saves than this device: from a %s, %s (UTC). They cannot be mixed." % [a.choice.get("device", "device"), a.choice.get("at", "")], 19, TEXT, false, true)
			focus_target = go_on.call(74, 384, 640, "Use what is in my account", a.pick.bind(true))
			label(74, 446, 640, 58, "Friends, name and saves here are replaced. A copy of them stays in the folder before_account.", 16, MUTED, false, true)
			go_on.call(74, 526, 640, "Keep what is on this device", a.pick.bind(false), false)
			label(74, 588, 640, 58, "What is in the account is replaced for good.", 16, MUTED, false, true)
		"drop":
			badge(74, 238, "DELETE THE ACCOUNT", Color("ff9aa2"))
			label(74, 262, 640, 60, "Your login, name and online saves are erased for good. What is on this device stays.", 18, TEXT, false, true)
			var pass_field = field(332, "Password", "", "", true)
			pass_field.text_submitted.connect(func (_t): a.delete(pass_field.text))
			go_on.call(74, 442, 310, "Delete for good", func (): a.delete(pass_field.text), false)
			focus_target = go_on.call(404, 442, 310, "Keep it", a.back)
		_:
			badge(74, 238, "SIGNED IN")
			face_at(118, 306, 40, friends.pic, a.name_ if a.name_ != "" else friends.nickname)
			label(180, 272, 530, 38, a.name_ if a.name_ != "" else "No name yet", 28, TEXT, true)
			label(180, 310, 530, 28, a.email + "   ·   " + a.when(), 16, MUTED)
			var who = field(364, "Name", "2 to 18 letters and numbers", a.name_ if a.name_ != "" else friends.nickname, false, 18)
			who.size.x = 420
			var act = func (): a.rename(who.text)
			who.text_submitted.connect(func (_t): act.call())
			go_on.call(514, 391, 200, "Change", act, false)
			focus_target = go_on.call(74, 482, 310, "Save now", func ():
				a.say("")
				a.sync())
			go_on.call(404, 482, 310, "Change the password", a.forgot.bind(a.email), false)
			go_on.call(74, 554, 310, "Sign out", a.sign_out, false)
			go_on.call(404, 554, 310, "Delete the account", a.turn.bind("drop"), false)
			label(74, 636, 640, 100, "It saves by itself: after every game, when something changes and when you close CR8V Station.", 16, MUTED, false, true)

# ---- The same account on another device -------------------------------------

func moving_change():
	if tab != 17 or playing or moving.stage + moving.word + moving.other == moving_drawn:
		if tab == 17 and is_instance_valid(moving_bar): moving_bar.value = moving.share()
		return
	if moving.stage in ["asked", "waiting", "given", "got"]: sound(go)
	refresh()

var moving_bar: ProgressBar

func moving_page():
	var m = moving
	moving_drawn = m.stage + m.word + m.other
	moving_bar = null
	heading(45, 94, 1190, 65, "MY ACCOUNT ON ANOTHER DEVICE", 42)
	label(46, 158, 1190, 42, "Name, friends, messages, trophies, avatar, settings and every game save, from one computer to the next.", 18, MUTED)
	var bar = func (y):
		moving_bar = ProgressBar.new()
		moving_bar.max_value = 1.0
		moving_bar.show_percentage = false
		moving_bar.position = Vector2(74, y)
		moving_bar.size = Vector2(1132, 14)
		moving_bar.add_theme_stylebox_override("background", box(Color(1, 1, 1, 0.1), 7))
		moving_bar.add_theme_stylebox_override("fill", box(MINT, 7))
		moving_bar.value = m.share()
		ui.add_child(moving_bar)
	if m.stage != "":
		panel(45, 216, 1190, 380, PANEL, 14)
		var quit_it = func (said = "Cancel", main = false):
			var b = button(74, 510, 300, 56, said, func ():
				moving.stop()
				refresh(), main)
			focus_target = b
			return b
		match m.stage:
			"give":
				badge(74, 238, "TYPE THIS ON THE OTHER DEVICE")
				label(74, 280, 1132, 110, m.shown(), 76, TEXT, true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				label(74, 400, 1132, 90, m.word if m.word != "" else "There, open CR8V Station, then Settings, My account on another device, Bring it here. Keep this page open. The code works once, for 15 minutes. Show it to nobody else.", 19, MUTED, false, true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				quit_it.call()
			"asked":
				badge(74, 238, "A %s TYPED YOUR CODE" % m.other.to_upper())
				label(74, 276, 1132, 60, "Is that you?", 40, TEXT, true)
				label(74, 344, 1132, 120, "It gets everything that makes you you in here, so whoever sits there can go online under your name. Only say yes if you just typed the code yourself.", 20, TEXT, false, true)
				focus_target = button(74, 510, 300, 56, "Yes, that is me", m.yes, true)
				button(390, 510, 300, 56, "No", m.no)
			"sending", "getting":
				badge(74, 238, "ON ITS WAY")
				label(74, 290, 1132, 60, m.word, 36, TEXT, true)
				bar.call(380)
				quit_it.call()
			"given":
				badge(74, 238, "DONE")
				label(74, 276, 1132, 60, "It is over there.", 40, TEXT, true)
				label(74, 344, 1132, 140, "Nothing was taken from this device. From now on each one keeps its own progress" + (", unless you are signed in on both." if account.exists() else ".") + " Go online with one at a time: to your friends, both are you.", 20, TEXT, false, true)
				quit_it.call("Good", true)
			"take", "waiting":
				badge(74, 238, "LOOKING" if m.stage == "take" else "FOUND YOUR %s" % m.other.to_upper())
				label(74, 290, 1132, 120, m.word, 34, TEXT, true, true)
				quit_it.call()
			"got":
				badge(74, 238, "IT IS HERE")
				label(74, 276, 1132, 60, "Put it in place?", 40, TEXT, true)
				label(74, 344, 1132, 130, m.word + " What this device has now is replaced; a copy of it stays in the folder before_restore. CR8V Station then opens again as you.", 20, TEXT, false, true)
				focus_target = button(74, 510, 300, 56, "Yes, make this mine", moved_in, true)
				button(390, 510, 300, 56, "No, leave it", func ():
					moving.stop()
					refresh())
			"failed":
				badge(74, 238, "THAT DID NOT WORK", Color("ff9aa2"))
				label(74, 290, 1132, 140, m.word, 30, TEXT, true, true)
				quit_it.call("Try again", true)
		return
	panel(45, 216, 586, 380, PANEL, 14)
	panel(649, 216, 586, 380, PANEL, 14)
	badge(74, 238, "THIS IS THE NEW DEVICE")
	label(74, 270, 528, 50, "Bring it here", 32, TEXT, true)
	label(74, 326, 528, 150, "Your old device shows a code. Type it here, say yes there, and a minute later you are you again.", 20, TEXT, false, true).vertical_alignment = VERTICAL_ALIGNMENT_TOP
	focus_target = button(74, 510, 300, 56, "Type the code", func ():
		adder.send = func (code):
			moving.take.call_deferred(code)
			adder.close()
			return ""
		adder.open_move()
		sound(tap), true)
	badge(678, 238, "THIS IS THE OLD DEVICE")
	label(678, 270, 528, 50, "Take it along", 32, TEXT, true)
	label(678, 326, 528, 150, "Shows the code for the other device. It goes straight from one to the other, encrypted, and is kept nowhere in between.", 20, TEXT, false, true).vertical_alignment = VERTICAL_ALIGNMENT_TOP
	button(678, 510, 300, 56, "Show a code", m.give)
	panel(45, 612, 1190, 146, PANEL, 14)
	badge(74, 632, "CANNOT HAVE BOTH ON AT ONCE?")
	label(74, 660, 800, 84, "Same computer with a new system, or the old one is far away: make a backup file there, put it on a flash drive or mail it to yourself, and put it back here.", 18, TEXT, false, true)
	button(906, 660, 300, 56, "Backup file", change.bind(8))

func moved_in():
	var why = moving.put_in()
	if why != "":
		moving.fail(why)
		return
	party.leave()
	if DisplayServer.get_name() == "headless": return
	if OS.has_feature("mobile"):
		moving.stage = ""
		chat.toast("Your account", "It is here. Close CR8V Station and open it again.")
		return change(0)
	OS.set_restart_on_exit(true, OS.get_cmdline_args())
	get_tree().quit()

# ---- Backup and PIN --------------------------------------------------------

func safe_page():
	heading(45, 94, 900, 65, "BACKUP AND PIN", 42)
	label(46, 158, 1190, 42, safe_word if safe_word != "" else "Both are yours alone: nothing here goes online.", 18, MINT if safe_word != "" else MUTED)
	panel(45, 216, 700, 542, PANEL, 14)
	panel(765, 216, 470, 542, PANEL, 14)
	var dialog = DisplayServer.has_feature(DisplayServer.FEATURE_NATIVE_DIALOG_FILE) or not OS.has_feature("mobile")
	badge(74, 238, "BACKUP")
	if restore_from != "":
		var b = Backup.look(restore_from)
		label(74, 268, 640, 40, restore_from.get_file(), 21, TEXT, true)
		label(74, 306, 640, 60, "Made %s. It has your settings, friends and messages, and %d game save%s." % [b.made, b.games, "" if b.games == 1 else "s"] if b.error == "" else b.error, 18, MUTED, false, true)
		if b.error == "":
			label(74, 372, 640, 60, "What you have now is replaced. A copy of it stays in the folder before_restore.", 17, MUTED, false, true)
			focus_target = button(74, 446, 300, 56, "Put everything back", restore.bind(true), true)
			button(390, 446, 300, 56, "Only my game saves", restore.bind(false)).disabled = b.games == 0
		var no = button(74, 516, 300, 52, "Cancel", func ():
			restore_from = ""
			refresh())
		if b.error != "": focus_target = no
	else:
		label(74, 268, 640, 90, "One file with your settings, friends, messages, fighters and game saves. Keep it on a flash drive or wherever you like.", 18, TEXT, false, true)
		focus_target = button(74, 368, 300, 56, "Make a backup…", pick_backup.bind(true), true)
		var back = button(390, 368, 300, 56, "Put one back…", pick_backup.bind(false))
		focus_target.disabled = not dialog
		back.disabled = not dialog
		label(74, 446, 640, 130, "Keep the file to yourself. It also holds what proves to your friends that you are you, so somebody who has it could go online under your name. Clips are not in it; copy those from the Clips page.", 17, MUTED, false, true)
		button(74, 690, 300, 48, "Show my data folder", OS.shell_open.bind(OS.get_user_data_dir())).disabled = OS.has_feature("mobile")
	badge(794, 238, "PIN")
	var on = Lock.there()
	label(794, 268, 412, 44, "On   ·   asked when CR8V Station starts" if on else "Off", 21, TEXT, true)
	var set_it = button(794, 324, 412, 56, "Change the PIN" if on else "Set a PIN", lock.ask.bind("new", friends.nickname, friends.pic) if not on else change_pin, not on)
	if on:
		button(794, 392, 412, 52, "Lock now", lock_now)
		button(794, 456, 412, 52, "Take it off", lock.ask.bind("off", friends.nickname, friends.pic))
	set_it.name = "pin"
	label(794, 526, 412, 220, "For a computer several people use: nobody gets to your friends, messages and games in the launcher without it. It stays on this device. It does not encrypt your files, so for real privacy use a separate account on the computer itself.", 17, MUTED, false, true).vertical_alignment = VERTICAL_ALIGNMENT_TOP

# The old one first, then the new one.
func change_pin():
	lock.ask("off", friends.nickname, friends.pic)
	var word = await lock.chosen
	if word != "" and not Lock.there(): lock.ask("new", friends.nickname, friends.pic)

func lock_now():
	guide.close()
	if chat.showing: chat.hide_panel()
	party.leave()
	quick.stop()
	get_viewport().gui_release_focus()
	lock.ask("open", friends.nickname, friends.pic)

func pick_backup(new):
	picker = FileDialog.new()
	picker.file_mode = FileDialog.FILE_MODE_SAVE_FILE if new else FileDialog.FILE_MODE_OPEN_FILE
	picker.access = FileDialog.ACCESS_FILESYSTEM
	picker.add_filter("*." + Backup.ENDING, "CR8V Station backups")
	picker.title = "Where should the backup go?" if new else "Choose a backup"
	picker.current_dir = OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
	if new: picker.current_file = Backup.file_name()
	picker.use_native_dialog = true
	add_child(picker)
	picker.file_selected.connect(func (path):
		picker.queue_free()
		if new: back_up(path)
		else:
			restore_from = path
			safe_word = ""
			refresh())
	picker.canceled.connect(picker.queue_free)
	picker.popup_centered_ratio(0.8)

func back_up(path):
	friends.save()
	friends.save_chats()
	var why = Backup.make(path, releases.installed)
	safe_word = "Saved and checked: " + path.get_file().trim_suffix("." + Backup.ENDING) + "." + Backup.ENDING if why == "" else why
	sound(go if why == "" else tap)
	refresh()

func restore(everything):
	var why = Backup.put_back(restore_from, everything)
	restore_from = ""
	safe_word = why if why != "" else "Your game saves are back."
	if why != "" or not everything:
		sound(go if why == "" else tap)
		return refresh()
	# Everything in memory is the old state now, so start afresh with the files.
	party.leave()
	if DisplayServer.get_name() == "headless": return
	if OS.has_feature("mobile"): safe_word = "Your backup is back. Close CR8V Station and open it again."
	else: OS.set_restart_on_exit(true, OS.get_cmdline_args())
	if OS.has_feature("mobile"): refresh()
	else: get_tree().quit()

func plan_game():
	plan = "" if plan == lobby_game else lobby_game
	refresh()

func next_game(way):
	var ids = party_games().keys()
	lobby_game = ids[posmod(ids.find(lobby_game) + way, ids.size())]
	lineup = []

func member_card(x, y, peer, games_now):
	var own = peer == friends.me
	var m = {name = friends.nickname, pic = friends.pic, muted = party.voice.muted, heard = true, speaks = party.SPEAKS} if own else party.members[peer]
	var plays = peer in (party.table.seats if table.on() else lineup)
	var pair = lobby_game != "" and games_now[lobby_game].most < maxi(party.size(), 2) + int(games_now[lobby_game].most == 2)
	var card = panel(x, y, 161, 180, Color(1, 1, 1, 0.10), 16)
	card.add_theme_stylebox_override("panel", box(Color(Look.accent, 0.20) if plays and party.members.size() > 0 else Color(1, 1, 1, 0.09), 16, Color(Look.accent, 0.8) if plays and party.members.size() > 0 else Color(1, 1, 1, 0.12), 2))
	var hit = link(x, y, 161, 136, open_guide.bind("" if own else "peer:" + peer))
	hit.add_theme_stylebox_override("focus", box(Color.TRANSPARENT, 16, Color.WHITE, 3))
	var ring = face_at(x + 80, y + 48, 33, m.pic, m.name)
	ring.draw.connect(func ():
		var v = loudness("me" if own else peer)
		if v > 0.03: ring.draw_arc(Vector2.ZERO, 36.0 + v * 4.0, 0, TAU, 40, Color("3dffa0"), 3.5, true))
	voice_rings.append(ring)
	if party.live() and peer == party.boss: mark("crown", x + 12, y + 12, 20, Color("ffd257"))
	if party.live() and (m.muted or (not own and party.hushed(peer))): mark("mic_off", x + 129, y + 12, 20, Color("ff7d86"))
	label(x + 6, y + 86, 149, 26, m.name, 17, TEXT, true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var word = ("You" if own else member_line(peer))
	if not own and lobby_game != "" and m.heard and not peer in table.able(lobby_game): word = "Needs an update"
	label(x + 6, y + 110, 149, 22, word, 13, MUTED).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if not pair or party.members.is_empty(): return
	if party.host() and not table.on():
		var b = button(x + 14, y + 138, 133, 32, "Plays" if plays else "Watches", hold_spot.bind(x + 14, y + 138, toggle_player.bind(peer)), plays)
		b.add_theme_font_size_override("font_size", 15)
		b.disabled = not peer in table.able(lobby_game)
	else: label(x + 6, y + 138, 149, 30, "Plays" if plays else "Watches", 15, MINT if plays else MUTED, true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func friends_page():
	friends.enable()
	heading(45, 94, 640, 65, "FRIENDS", 42)
	label(46, 158, 1190, 42, friends.status, 18, MUTED)
	panel(45, 216, 470, 542, PANEL, 10)
	panel(533, 216, 702, 542, PANEL, 10)
	badge(74, 238, "YOUR FRIEND CODE")
	heading(72, 264, 420, 70, friends.shown_code(), 50)
	button(74, 344, 196, 52, "Copy code", copy_friend_code)
	if friends.wanted: button(286, 344, 200, 52, "Go offline", go_offline)
	badge(74, 424, "DISPLAY NAME")
	alias_edit = edit(74, 456, 262, "Player", nick_draft, 18)
	alias_edit.text_submitted.connect(save_name)
	button(350, 458, 136, 60, "Save", save_name)
	label(74, 520, 412, 40, "Your tag   " + friends.tag_of(friends.me) + "   ·   tells you apart", 17, MINT, true)
	label(74, 554, 412, 146, "Give your code to people you know. It works from anywhere, and you both need to accept. Friends see when you’re online, when you last were and what you play. " + ("A relay sits between you, so nobody sees your IP address." if relay.hides() else "You connect directly, so people with your code can see your IP address."), 15, MUTED, false, true)
	button(74, 706, 412, 44, "Your profile", profile.open).add_theme_font_size_override("font_size", 17)
	label(563, 226, 300, 51, "Add a friend", 25, TEXT, true)
	code_edit = edit(563, 280, 400, "Their code, like ABCD 2345", code_draft, 10)
	code_edit.text_submitted.connect(send_request)
	var send = button(980, 283, 225, 60, "Send request", send_request, true)
	focus_target = send
	badge(563, 366, "YOUR FRIENDS    /    " + str(friends.seen.size()) + " ONLINE")
	var ids = friends.peers.keys()
	ids.sort_custom(func (a, b): return (friends.seen.has(a) and not friends.seen.has(b)) or (friends.seen.has(a) == friends.seen.has(b) and friends.peers[a].name.naturalnocasecmp_to(friends.peers[b].name) < 0))
	var rows = friends.incoming.keys() + ids + friends.outgoing.keys()
	const PER = 4
	var pages = maxi(1, ceili(rows.size() / float(PER)))
	friend_page = clampi(friend_page, 0, pages - 1)
	if rows.is_empty():
		label(563, 406, 620, 109, "No friends yet. Send someone your code or enter theirs. You can also add people you meet in a party.", 18, MUTED, false, true)
	var chosen = false
	for i in mini(rows.size() - friend_page * PER, PER):
		var id = rows[i + friend_page * PER]
		var y = 398 + i * 74
		if friends.incoming.has(id):
			panel(563, y + 26, 11, 11, Color("2fd98a"), 6)
			label(590, y, 250, 34, friends.incoming[id].name, 18, TEXT, true)
			label(591, y + 33, 250, 29, "Wants to be friends", 16, MINT)
			focus_target = button(866, y + 7, 160, 49, "Accept", friends.answer.bind(id, true), true)
			button(1036, y + 7, 169, 49, "Decline", friends.answer.bind(id, false))
			chosen = true
			continue
		if friends.outgoing.has(id):
			var code = friends.outgoing[id].code
			label(590, y, 400, 34, code.left(4) + " " + code.substr(4), 18, TEXT, true)
			label(591, y + 33, 430, 29, "Request sent. Waiting for them to answer.", 16, MUTED)
			button(1036, y + 7, 169, 49, "Cancel", friends.cancel.bind(id))
			continue
		var online = friends.seen.has(id)
		var title = friends.seen[id].game if online else ""
		face_at(585, y + 31, 24, friends.picture_of(id), friends.peers[id].name)
		panel(601, y + 44, 13, 13, Color("3dffa0") if online else MUTED, 7)
		label(626, y, 214, 34, friends.peers[id].name, 18, TEXT, true)
		label(627, y + 33, 214, 29, ("Playing " + title if title != "" else "Online") if online else friend_line(id), 16, MINT if online else MUTED)
		link(556, y - 2, 286, 68, profile.open.bind(id))
		var inside = party.has_friend(id)
		var waiting = party.invites.has(id)
		var challenge = button(846, y + 7, 104, 49, "In" if inside else "Cancel" if waiting else "Invite", hold_spot.bind(846, y + 7, (party.cancel if waiting else party.invite).bind(id)), true)
		challenge.disabled = not online or inside
		if online and not inside and not chosen:
			focus_target = challenge
			chosen = true
		var news = friends.unread.get(id, 0)
		button(958, y + 7, 112, 49, "Chat" + ("  " + str(news) if news else ""), open_chat.bind(id))
		button(1078, y + 7, 127, 49, "Confirm" if confirm_id == id else "Remove", remove_friend.bind(id))
	if pages > 1: button(563, 700, 262, 46, "Next   %d / %d" % [friend_page + 1, pages], next_friends.bind(pages))

# ---- Personalize -----------------------------------------------------------

func face_at(x, y, r, pic, who):
	var spot = Control.new()
	spot.mouse_filter = MOUSE_FILTER_IGNORE
	spot.position = Vector2(x, y)
	spot.draw.connect(func (): Picture.paint(spot, Vector2.ZERO, r, pic, who))
	ui.add_child(spot)
	return spot

# A button that draws its own face, ringed when it is the one in use.
func pick_button(x, y, w, h, on, fn, paint, r := 12):
	var b = link(x, y, w, h, func ():
		held_spot = Vector2(x, y)
		sound(go)
		fn.call())
	b.draw.connect(func ():
		paint.call(b)
		if on:
			var edge = box(Color.TRANSPARENT, r, Color.WHITE, 3)
			b.draw_style_box(edge, Rect2(Vector2.ZERO, b.size)))
	return b

func set_look(key, value):
	match key:
		"theme": Look.theme = value
		"colour": Look.colour = value
		"scene": Look.scene = value
		"metal":
			Look.metal = value
			emblem.flick(1)
	apply_look()

func set_picture(pic):
	friends.change_picture(pic)
	refresh()

func flip_look(key):
	wifi.config.set_value("look", key, not wifi.config.get_value("look", key, true))
	Keep.save(wifi.config)
	refresh()

func personalize():
	heading(45, 95, 640, 65, "PERSONALIZE", 42)
	# Who you are.
	panel(45, 169, 392, 590, PANEL, 14)
	face_at(118, 243, 50, friends.pic, friends.nickname)
	badge(190, 184, "YOUR NAME")
	alias_edit = edit(190, 212, 226, "Player", nick_draft, 18)
	alias_edit.size.y = 56
	alias_edit.add_theme_font_size_override("font_size", 21)
	alias_edit.text_submitted.connect(func (value):
		save_name(value)
		refresh())
	label(190, 268, 236, 30, "Your tag " + friends.tag_of(friends.me) + " tells you apart.", 14, MUTED)
	badge(66, 308, "PICTURE")
	for i in Picture.FACES + Picture.SIGNS.size():
		var pic = "f%d" % i if i < Picture.FACES else "s%d:%d" % [i - Picture.FACES, [8, 7, 1, 4, 9, 2, 6, 0][i - Picture.FACES]]
		var b = pick_button(62 + (i % 6) * 60, 336 + int(i / 6) * 60, 56, 56, friends.pic == pic, set_picture.bind(pic), func (on): Picture.paint(on, Vector2(28, 28), 23, pic, ""), 28)
		if i == 0: focus_target = b
	var me_word = own_avatar()
	button(186, 578, 126, 52, "Avatar…", change.bind(11), me_word == "").add_theme_font_size_override("font_size", 17)
	if not OS.has_feature("mobile"): button(318, 578, 104, 52, "Photo…", choose_picture).add_theme_font_size_override("font_size", 17)
	label(66, 640, 352, 58, "Your own picture is made small on this device and only sent to friends you accepted.", 15, MUTED, false, true)
	button(62, 700, 176, 46, "Sounds: " + ("On" if not muted() else "Off"), flip_look.bind("sounds")).add_theme_font_size_override("font_size", 15)
	button(246, 700, 176, 46, "Turn cases: " + ("On" if wifi.config.get_value("look", "flips", true) else "Off"), flip_look.bind("flips")).add_theme_font_size_override("font_size", 15)
	# What it looks like.
	badge(462, 169, "THEME")
	for i in Look.THEMES.size():
		var th = Look.THEMES[i]
		var x = 462 + i * 262
		pick_button(x, 199, 250, 158, Look.theme == th[0], set_look.bind("theme", th[0]), draw_theme.bind(th[0]), 14)
		label(x + 4, 360, 240, 30, th[1], 20, TEXT, true)
		label(x + 4, 386, 246, 26, th[2], 15, MUTED)
	badge(462, 424, "COLOUR    /    " + Look.COLOURS[Look.colour][0].to_upper())
	for i in Look.COLOURS.size():
		pick_button(460 + i * 70.4, 452, 62, 62, Look.colour == i, set_look.bind("colour", i), draw_swatch.bind(i), 31)
	badge(462, 530, "BACKGROUND")
	for i in Look.SCENES.size():
		var b = button(462 + i * 129.5, 560, 122, 50, Look.SCENES[i], func ():
			held_spot = Vector2(462 + i * 129.5, 560)
			set_look("scene", i), Look.scene == i)
		b.add_theme_font_size_override("font_size", 16)
	badge(462, 630, "EMBLEM")
	for i in Look.METALS.size():
		var b = button(462 + i * 160, 660, 150, 50, Look.METALS[i], func ():
			held_spot = Vector2(462 + i * 160, 660)
			set_look("metal", i), Look.metal == i)
		b.add_theme_font_size_override("font_size", 16)
	badge(962, 630, "START-UP SCREEN")
	button(962, 660, 273, 50, startup_word() + "…", change.bind(16)).add_theme_font_size_override("font_size", 16)

func draw_swatch(on, i):
	var two = Look.swatch(i)
	var ring = Picture.disc(Vector2(31, 31), 25)
	var cols = PackedColorArray()
	for p in ring: cols.append(two[0].lerp(two[1], p.y / 62.0))
	on.draw_polygon(ring, cols)
	ring.append(ring[0])
	on.draw_polyline(ring, Color(1, 1, 1, 0.5), 1.5, true)
	if Look.COLOURS[i][1] < 0.0:
		for hand in [Vector2(0, -15), Vector2(10, 5)]: on.draw_line(Vector2(31, 31), Vector2(31, 31) + hand, Color.WHITE, 3.0, true)

# A small picture of each home screen.
func draw_theme(on, id):
	var size_now = on.size
	on.draw_style_box(box(Look.low.lerp(Look.top, 0.5), 14), Rect2(Vector2.ZERO, size_now))
	var w = Color(1, 1, 1, 0.9)
	match id:
		"station":
			for q in [[36, 0.62, 0.4], [214, 0.62, 0.4], [80, 0.8, 0.65], [170, 0.8, 0.65], [125, 1.0, 1.0]]:
				var s = Vector2(56, 80) * q[1]
				on.draw_style_box(box(Look.accent.lerp(Color.WHITE, 0.3 * q[2]) * Color(1, 1, 1, q[2]), 5), Rect2(Vector2(q[0], 66) - s / 2, s))
			on.draw_rect(Rect2(85, 118, 80, 8), w)
			on.draw_style_box(box(w, 7), Rect2(98, 134, 54, 13))
		"ribbon":
			for k in 4:
				var line = PackedVector2Array()
				for i in 26: line.append(Vector2(i * 10, 92 + sin(i * 0.33 + k * 0.25) * (13 + k * 4)))
				on.draw_polyline(line, Color(Look.accent, 0.45), 2, true)
			for i in 5: on.draw_style_box(box(Color(1, 1, 1, 0.95 if i == 1 else 0.45), 5), Rect2(24 + i * 44 - (4 if i == 1 else 0), 38 - (4 if i == 1 else 0), 30 if i == 1 else 22, 30 if i == 1 else 22))
			for i in 4: on.draw_rect(Rect2(66, 82 + i * 17, [110, 84, 96, 70][i], 7), Color(1, 1, 1, [0.95, 0.6, 0.45, 0.3][i]))
		"edge":
			for i in 5:
				var x = [14, 34, 190, 209, 228][i]
				var end = [34, 190, 209, 228, 244][i]
				var tone_now = Color.WHITE.lerp(Look.accent, 0.12) if i == 1 else Look.top.lerp(Look.accent, 0.5 + 0.12 * (i % 2))
				on.draw_colored_polygon(PackedVector2Array([Vector2(x, 14), Vector2(x + 7, 50), Vector2(x + 4, 144), Vector2(end + 6, 144), Vector2(end + 6, 14)]), tone_now)
			for i in 4: on.draw_style_box(box(Look.ink if i == 0 else Color(Look.ink, 0.25), 3), Rect2(56, 46 + i * 22, 68, 16))
			on.draw_style_box(box(Look.accent.darkened(0.2), 5), Rect2(136, 42, 42, 60))

func choose_picture():
	picker = FileDialog.new()
	picker.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	picker.access = FileDialog.ACCESS_FILESYSTEM
	picker.add_filter("*.png,*.jpg,*.jpeg,*.webp,*.bmp", "Pictures")
	picker.title = "Choose your profile picture"
	picker.use_native_dialog = true
	add_child(picker)
	picker.file_selected.connect(own_picture)
	picker.canceled.connect(picker.queue_free)
	picker.file_selected.connect(func (_path): picker.queue_free())
	picker.popup_centered_ratio(0.8)

func own_picture(path: String):
	var pic = Picture.from_file(path)
	if pic == "": chat.toast("Picture", "That file could not be read as a picture.")
	else: set_picture(pic)

func copy_friend_code():
	DisplayServer.clipboard_set(friends.shown_code())
	friends.message("Code copied. Send it to a friend.")

# ---- Messages ---------------------------------------------------------------

func open_chat(id = ""):
	if invite.visible: return
	var from = []
	if party.live(): from.append({key = "party", name = "Party", note = party_names()})
	var ids = friends.peers.keys()
	ids.sort_custom(func (a, b): return friends.unread.get(a, 0) * 10 + int(friends.seen.has(a)) > friends.unread.get(b, 0) * 10 + int(friends.seen.has(b)))
	for f in ids: from.append({key = f, name = friends.peers[f].name, note = "Online" if friends.seen.has(f) else "Offline. They get it when you’re both online."})
	if id.begins_with("about:"): from.push_front({key = id, name = "About " + about_title(id.substr(6)), note = "Goes to the people who make it."})
	# Without a name: the party, then a friend.
	if id == "" and not from.is_empty(): id = from[0].key
	chat.show_panel(from, id)

# Feedback about the game that is on, written over it: from its own pause menu, or from the quick bar.
func open_tell():
	var base = base_of(selected)
	var show_it = func ():
		if not playing or invite.visible or chat.showing: return
		chat.show_panel([{key = "about:" + base, name = "Feedback: " + about_title(base), note = "Goes to the people who make it."}], "about:" + base)
	show_it.call_deferred()      # the press that asked for it is over by then

func chat_opened():
	friends.unread.erase(chat.current())
	if not playing or not is_instance_valid(game): return
	pad.quiet = true
	pad.release_all()
	duel.talking = true
	# A fight against the computer waits; an online one goes on.
	if not table.in_fight() and not game_online() and parked < 0:
		parked = game.process_mode
		game.process_mode = Node.PROCESS_MODE_DISABLED

# The open game is on its online pages, which keep listening.
func game_online() -> bool:
	return playing and is_instance_valid(game) and "menu" in game and "net" in game.menu and (game.menu.net.inside or not game.menu.net.kept.is_empty())

func chat_closed():
	duel.talking = false
	if playing and is_instance_valid(game):
		pad.quiet = false
		if parked >= 0: game.process_mode = parked
	parked = -1
	if not playing: refresh()

func chat_lines(key):
	if key == "party": return party.lines
	if key.begins_with("about:"): return feedback.lines(key.substr(6))
	return friends.chats.get(key, [])

func chat_sent(key, text):
	if key == "party": return party.say(text)
	if key.begins_with("about:"):
		var about = key.substr(6)
		feedback.write(about, about_title(about), about_version(about), str(releases.installed), chat.kind, text)
		return
	friends.say(key, text)

func message_in(id, text):
	arrived(id, friends.peers[id].name, text)

func arrived(key, who, text):
	if chat.showing and chat.current() == key:
		friends.unread.erase(key)
		chat.update()
	else:
		chat.toast(who, text)
		sound(tap)

# ---- Clips -----------------------------------------------------------------

func clip_now():
	if clips.saving: return
	sound(go)
	chat.toast("Clips", "Saving the last %s…" % span(clips.seconds))
	clips.save()

func span(n) -> String:
	return "%d seconds" % n if n < 60 else ("%d minute%s" % [n / 60, "" if n == 60 else "s"] if n % 60 == 0 else "%d min %d s" % [n / 60, n % 60])

func clip_saved(_path, long):
	clip_new += 1
	chat.toast("Clip saved", "%s. Find it under Clips on the home screen." % span(long))

func clips_page():
	clip_new = 0
	if clip_out != "" and FileAccess.file_exists(clip_out): return clip_export_page()
	clip_out = ""
	heading(45, 94, 640, 65, "CLIPS", 42)
	label(46, 158, 1190, 42, Signs.word("Something good just happen? Hold Share on the pad, or press F8, and the last %s are saved.") % span(clips.seconds), 18, MUTED)
	panel(45, 216, 760, 542, PANEL, 10)
	var all = clips.list()
	var pages = maxi(1, ceili(all.size() / 4.0))
	clip_page_at = clampi(clip_page_at, 0, pages - 1)
	badge(74, 238, "SAVED    /    %d" % all.size())
	if all.is_empty(): label(74, 280, 680, 120, "No clips yet. Open a game, and save one when something good happens.", 21, TEXT, false, true).vertical_alignment = VERTICAL_ALIGNMENT_TOP
	for n in mini(4, all.size() - clip_page_at * 4):
		var path = all[clip_page_at * 4 + n]
		var y = 266 + n * 108
		panel(66, y, 718, 100, Color(1, 1, 1, 0.05), 8)
		var small = Image.load_from_file(clips.thumb_path(path)) if FileAccess.file_exists(clips.thumb_path(path)) else null
		if small: image_at(ImageTexture.create_from_image(small), 74, y + 8, 149, 84)
		var words = path.get_file().get_basename()
		var when = words.right(19)
		label(238, y + 12, 260, 34, words.left(-20), 19, TEXT, true)
		label(238, y + 40, 260, 26, when.left(16).replace("-", ".").replace(" ", "   ") if when.length() == 19 else "", 14, MUTED)
		var f = FileAccess.open(path, FileAccess.READ)
		label(238, y + 62, 260, 26, "%s   ·   %.1f MB" % [span(roundi(clips.duration(path))), (f.get_length() if f else 0) / 1048576.0], 14, MUTED)
		var b = button(500, y + 28, 84, 44, "Play", watch.bind(path), true)
		if n == 0: focus_target = b
		button(590, y + 28, 84, 44, "Copy", take_out.bind(path))
		button(680, y + 28, 96, 44, "Sure?" if confirm_id == path else "Delete", hold_spot.bind(680, y + 28, delete_clip.bind(path)))
	if pages > 1: button(74, 704, 150, 42, "More  %d / %d" % [clip_page_at + 1, pages], func ():
		clip_page_at = (clip_page_at + 1) % pages
		refresh())
	button(604, 704, 180, 42, "Open folder", open_clips)
	# How they are made.
	panel(823, 216, 412, 542, PANEL, 10)
	badge(850, 238, "RECORDING")
	if not clips.can(): label(850, 262, 360, 60, "Clips cannot be recorded on this system yet.", 16, MUTED, false, true)
	else: button(850, 270, 358, 50, "Recording: " + ("On" if clips.on else "Off"), hold_spot.bind(850, 270, clips.set_option.bind("on", not clips.on)), clips.on)
	label(850, 340, 160, 48, "Clip length", 18, TEXT, true)
	button(850, 384, 56, 46, "–", hold_spot.bind(850, 384, clips.change_length.bind(-1)))
	label(910, 384, 238, 46, span(clips.seconds), 20, TEXT, true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button(1152, 384, 56, 46, "+", hold_spot.bind(1152, 384, clips.change_length.bind(1)))
	label(850, 432, 358, 28, "About %d MB each" % clips.weight(), 15, MUTED).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button(850, 476, 358, 46, "Picture: " + ("1080p" if clips.tall > 800 else "720p, easier on the computer"), hold_spot.bind(850, 476, clips.set_option.bind("tall", 720 if clips.tall > 800 else 1080)))
	button(850, 536, 358, 46, "Friends’ voices: " + ("In" if clips.voices else "Left out"), hold_spot.bind(850, 536, clips.set_option.bind("voices", not clips.voices)))
	var why = "Game sound is always in, your microphone never is. Ask your friends before you put their voices in a clip."
	if clips.trouble != "": why = clips.trouble
	label(850, 594, 358, 150, why + "\n\nClips stay on this device. Nothing is uploaded.", 15, MUTED, false, true).vertical_alignment = VERTICAL_ALIGNMENT_TOP
	if not focus_target and clips.can(): focus_target = button(74, 704, 200, 42, "Done", change.bind(0))

func watch(path):
	get_viewport().gui_release_focus()
	player.open(path)

func open_clips():
	DirAccess.make_dir_recursive_absolute(clips.folder())
	OS.shell_open(clips.folder())

func delete_clip(path):
	if confirm_id == path:
		confirm_id = ""
		clips.remove(path)
	else: confirm_id = path

func take_out(path):
	clip_out = path
	clip_word = ""
	refresh()

func clip_export_page():
	heading(45, 94, 900, 65, "COPY A CLIP", 42)
	label(46, 158, 1190, 42, clip_out.get_file(), 18, MUTED)
	panel(45, 216, 1190, 470, PANEL, 10)
	var working = clip_copy != null
	badge(74, 238, "FLASH DRIVES")
	var list = clips.drives()
	if list.is_empty(): label(74, 262, 520, 60, "None found. Plug one in and press Look again.", 18, MUTED)
	for i in mini(4, list.size()):
		var b = button(74, 270 + i * 58, 520, 50, "Copy to " + str(list[i][0]).left(34), copy_clip.bind(list[i][1].path_join(clip_out.get_file())), i == 0)
		b.disabled = working
		if i == 0: focus_target = b
	var again = button(74, 510, 250, 50, "Look again", refresh)
	if list.is_empty(): focus_target = again
	badge(660, 238, "ANYWHERE ELSE")
	var pick_folder = button(660, 270, 520, 50, "Choose a folder…", choose_place)
	pick_folder.disabled = working or not DisplayServer.has_feature(DisplayServer.FEATURE_NATIVE_DIALOG_FILE)
	button(660, 328, 520, 50, "Google Drive", to_drive)
	label(660, 382, 520, 110, "Opens Google Drive in your browser next to the folder with your clips: drag the clip across. CR8V Station never sees your Google account.", 15, MUTED, false, true).vertical_alignment = VERTICAL_ALIGNMENT_TOP
	button(660, 510, 520, 50, "Show the file", OS.shell_show_in_file_manager.bind(clip_out))
	label(74, 600, 1110, 60, "Copying…" if working else clip_word, 19, TEXT, true)
	button(45, 704, 250, 52, "Back to clips", func ():
		clip_out = ""
		refresh())

func to_drive():
	OS.shell_show_in_file_manager(clip_out)
	OS.shell_open("https://drive.google.com/drive/my-drive")

func choose_place():
	DisplayServer.file_dialog_show("Copy clip", OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS), clip_out.get_file(), false, DisplayServer.FILE_DIALOG_MODE_SAVE_FILE, ["*.mp4 ; Video"],
		func (ok, paths, _filter):
			if ok and not paths.is_empty(): copy_clip(paths[0]))

func copy_clip(to):
	if clip_copy or clip_out == "": return
	clip_copy = Thread.new()
	clip_copy.start(clips.copy.bind(clip_out, to))
	refresh()
	while clip_copy.is_alive(): await get_tree().process_frame
	var good = clip_copy.wait_to_finish()
	clip_copy = null
	clip_word = "Copied and checked. Eject the drive before you pull it out." if good else "That did not work. The drive may be full, or not open for writing."
	sound(go if good else tap)
	if not playing and tab == 7: refresh()

# ---- Party -----------------------------------------------------------------

func go_offline():
	quick.stop()
	party.leave()
	friends.disable()

func party_names() -> String:
	var names = party.members.values().map(func (m): return m.name + ("" if m.heard else " (connecting)"))
	return "Just you so far." if names.is_empty() else "You, " + ", ".join(names)

func party_change():
	if chat.showing:
		if chat.current() == "party" and not party.live(): chat.hide_panel()
		elif chat.current() == "party":
			chat.sources[chat.at].note = party_names()
			chat.update()
	if invite.visible and ((invite.kind == "party" and party.pending.is_empty()) or (invite.kind == "knock" and party.knocks.is_empty())): invite.close()
	if guide.showing: guide.update()
	start_plan()
	if playing: return
	# Keep the cursor where it is while people come and go.
	var at = get_viewport().gui_get_focus_owner()
	if tab == 6 and at is Button and at.get_parent() == ui and not at.disabled: held_spot = at.position
	on_change()

func party_said(who, text):
	if chat.showing and chat.current() == "party": chat.update()
	else:
		chat.toast(who + "  /  Party", text)
		sound(tap)

func mute_mic():
	party.set_muted(not party.voice.muted)
	wifi.config.set_value("party", "muted", party.voice.muted)
	Keep.save(wifi.config)
	if guide.showing or strip.showing: return
	chat.toast("Party", "Your microphone is off." if party.voice.muted else "Your microphone is on.")

func set_volume(step):
	party.voice.volume = clampf(party.voice.volume + step, 0.0, 1.75)
	wifi.config.set_value("party", "volume", party.voice.volume)
	Keep.save(wifi.config)
	refresh()

func next_mic():
	var list = party.voice.devices()
	if list.is_empty(): return
	party.voice.choose(list[(list.find(AudioServer.input_device) + 1) % list.size()])
	refresh()

# Runs something that redraws the page, and leaves the cursor where it was.
func hold_spot(x, y, fn):
	held_spot = Vector2(x, y)
	fn.call()
	if not playing: refresh()

func next_friends(pages):
	friend_page = (friend_page + 1) % pages
	refresh()

func remove_friend(id):
	if confirm_id == id:
		confirm_id = ""
		friends.remove(id)
	else:
		confirm_id = id
		refresh()

func save_name(_value = ""):
	nick_draft = alias_edit.text.strip_edges()
	alias_edit.release_focus()
	friends.rename_player(nick_draft)

func send_request(_value = ""):
	var code = code_edit.text.strip_edges()
	code_edit.clear()
	code_edit.release_focus()
	friends.request(code)

func undo(id):
	if wifi.peer or releases.busy: return
	if confirm_id != id:
		confirm_id = id
		wifi.status = "Remove this build? Your saves are kept. Bundled games return to their earlier version."
	else:
		confirm_id = ""
		vault.rollback(id)
		if not vault.installed.has(selected): selected = "ringside"
		wifi.status = "Build removed. Check for updates to reinstall."
	refresh()

func check_feed():
	if wifi.address == "": change(2)
	else: wifi.check()

func edit(x, y, w, placeholder, value, limit = 15):
	var e = LineEdit.new()
	e.position = Vector2(x, y)
	e.size = Vector2(w, 65)
	e.placeholder_text = placeholder
	e.max_length = limit
	e.text = value
	if w < 200: e.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	e.add_theme_font_size_override("font_size", 24)
	e.add_theme_stylebox_override("normal", box(Color(0, 0, 0, 0.35), 14, LINE, 2))
	e.add_theme_stylebox_override("focus", box(Color(0, 0, 0, 0.45), 14, Color.WHITE, 3))
	e.add_theme_color_override("font_color", TEXT)
	e.add_theme_color_override("font_placeholder_color", Color("7f9fce"))
	e.add_theme_color_override("caret_color", MINT)
	e.alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui.add_child(e)
	return e

func network():
	heading(45, 95, 640, 65, "WI-FI SHARING", 42)
	label(46, 158, 1190, 42, wifi.status, 18, MUTED)
	panel(44, 256, 578, 491, PANEL)
	panel(642, 256, 593, 491, PANEL)
	label(78, 279, 516, 56, "Join a library", 28, TEXT, true)
	label(78, 341, 492, 94, "Connect both devices to the same Wi-Fi.\nEnter the address and code on the host.", 20, MUTED, false, true)
	label(78, 451, 285, 36, "Host address", 18, MINT, true)
	label(412, 451, 178, 36, "Pairing code", 18, MINT, true)
	ip = edit(78, 496, 315, "192.168.1.10", last_ip)
	pin = edit(410, 496, 173, "6 digits", last_code, 6)
	focus_target = button(78, 603, 216, 63, "Connect", connect_host, true)
	if wifi.address != "": button(312, 603, 216, 63, "Forget host", forget)
	label(678, 279, 522, 56, "Share this library", 28, TEXT, true)
	label(678, 341, 510, 94, "Share only on trusted Wi-Fi. Anyone on this\nnetwork with your code can get your games.", 20, MUTED, false, true)
	var list = wifi.addresses()
	var live = wifi.server.is_listening()
	var addr = wifi.host_ip if live else (list[host_index % list.size()] if list.size() else "")
	label(678, 451, 280, 36, "This address", 18, MINT, true)
	label(991, 451, 207, 36, "Pairing code", 18, MINT, true)
	label(678, 493, 304, 66, addr if addr != "" else "No local IP", 26, TEXT, true)
	label(991, 493, 202, 66, wifi.host_code if live else "– – – – – –", 27, TEXT, true)
	button(678, 603, 235, 63, "Stop sharing" if live else "Start sharing", wifi.share.bind(addr))
	if not live and list.size() > 1: button(930, 603, 268, 63, "Switch address", switch_ip)
	label(679, 682, 520, 50, "Keep the host awake and CR8V Station open.", 17, MUTED)

func switch_ip():
	host_index += 1
	refresh()

func connect_host():
	wifi.pair(ip.text.strip_edges(), pin.text.strip_edges())
	if wifi.peer: change(1)

func forget():
	ip.text = ""
	pin.text = ""
	wifi.forget()

func watch_folder():
	if inbox != "":
		set_inbox("")
		return
	picker = FileDialog.new()
	picker.file_mode = FileDialog.FILE_MODE_OPEN_DIR
	picker.access = FileDialog.ACCESS_FILESYSTEM
	picker.title = "Choose a trusted folder for signed .deck updates"
	picker.use_native_dialog = true
	add_child(picker)
	picker.dir_selected.connect(set_inbox)
	picker.canceled.connect(picker.queue_free)
	picker.dir_selected.connect(func (_path): picker.queue_free())
	picker.popup_centered_ratio(0.8)

func set_inbox(path: String):
	inbox = path
	wifi.config.set_value("host", "inbox", path)
	Keep.save(wifi.config)
	stamps.clear()
	next_scan = 0
	wifi.notice("Watching for signed updates in " + path if path != "" else "Folder watching stopped.")

func _process(_dt):
	if is_instance_valid(clock_label): clock_label.text = home.clock_text()
	if tab == 13 and not playing: store.tick(_dt)
	sync_home()
	watch_update()
	party_bar.covered = chat.showing or invite.visible or not playing and (tab == 6 or guide.showing or not chat.toasts.is_empty())
	party_bar.small = playing
	for r in voice_rings: r.queue_redraw()
	if tab == 11 and not playing and is_instance_valid(persona_live):
		var way = Input.get_joy_axis(0, JOY_AXIS_RIGHT_X)
		if absf(way) > 0.2: persona_turn += way * _dt * 3.0
		persona_live.rotation.y = persona_turn + 0.10 * sin(Time.get_ticks_msec() * 0.0009)
		persona_live.scale = Vector3(1.0 - 0.004 * sin(Time.get_ticks_msec() * 0.0022), 1.0 + 0.008 * sin(Time.get_ticks_msec() * 0.0022), 1.0)
	if not playing and is_instance_valid(progress_label) and under_way() != "": progress_label.text = under_way()
	if table.on() or inbox == "" or playing or taking != "" or wifi.peer or releases.stage == "game" or Time.get_ticks_msec() < next_scan: return
	next_scan = Time.get_ticks_msec() + 5000
	look_in_folder()

# What comes in right now, and how much of it is here.
func under_way() -> String:
	var said = ""
	var now = 0
	var all = 0
	if taking != "":
		said = taking
		now = vault.seen
		all = vault.whole
	elif releases.busy and releases.stage != "feed":
		said = releases.info
		now = releases.get_downloaded_bytes()
		all = releases.get_body_size()
	elif wifi.peer and wifi.wanted != "":
		said = wifi.status
		now = wifi.written
		all = wifi.size
	return said + "    " + str(int(100.0 * now / all)) + "%" if all > 0 else ""

# Copies a game in from a file and checks it, while everything else goes on.
func take_in(path, d) -> bool:
	# A small one is here before the next picture.
	if d.get("size", 0) < SMALL and not vault.needs_base(d): return vault.install_path(path)
	taking = "Checking " + str(d.get("title", "the file")) + "…"
	var ready = await vault.apart(vault.stage.bind(path))
	taking = ""
	return ready != null and vault.settle(ready)

func look_in_folder():
	var dir = DirAccess.open(inbox)
	if not dir: return
	for name in dir.get_files():
		if not name.ends_with(".deck"): continue
		var path = inbox.path_join(name)
		var d = vault.inspect(path)
		if d.is_empty() or not vault.newer(d): continue
		var part = vault.beside(d, path)
		if vault.needs_base(d) and part == "": continue      # its big part may still be on the way
		# A part that is still being copied has its full size already. It is tried again when it changes.
		var stamp = [FileAccess.get_modified_time(path), FileAccess.get_modified_time(part) if part != "" else 0]
		if stamps.get(name) == stamp: continue
		stamps[name] = stamp
		if await take_in(path, d):
			wifi.pending.erase(d.id)
			wifi.notice(d.title + "  " + d.version + " installed from your folder.")
		if playing: return

func browse():
	picker = FileDialog.new()
	picker.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	picker.access = FileDialog.ACCESS_FILESYSTEM
	picker.add_filter("*.deck", "CR8V Station game")
	picker.use_native_dialog = true
	add_child(picker)
	picker.file_selected.connect(func (f): dropped([f]))
	picker.canceled.connect(picker.queue_free)
	picker.file_selected.connect(func (_path): picker.queue_free())
	picker.popup_centered_ratio(0.8)

func dropped(paths):
	if table.on() or playing or taking != "" or wifi.peer or releases.stage == "game" or paths.is_empty(): return
	change(1)
	for f in paths:
		if f.ends_with(".deck"):
			var d = vault.inspect(f)
			if await take_in(f, d):
				wifi.pending.erase(d.id)
				wifi.status = d.title + "  " + d.version + " installed. Share it on Wi-Fi."
			else: wifi.status = vault.error
	if tab == 1 and not playing: refresh()

func launch():
	if playing or not vault.installed.has(selected): return
	if (wifi.peer and wifi.wanted != "") or taking != "" or releases.stage in ["game", "launcher"]:
		note = "Installing an update. Wait for it to finish."
		refresh()
		return
	if vault.needs_base(vault.installed[selected]):
		mend()
		return
	if needs_over():
		if party.live() or table.on(): ask("over", studio.title_of(vault.installed[selected]), "needs the launcher to start again. That ends your party.", 0.0, ["Play", "Not now"])
		else: go_over(true)
		return
	sound(go)
	playing = true
	if quick.on and quick.game != selected: quick.stop()
	get_viewport().gui_release_focus()
	emblem.flick(1)
	Engine.max_fps = 60
	if DisplayServer.get_name() != "headless":
		splash = preload("launch.gd").new()
		splash.quiet = muted()
		splash.cover = cover_of(selected)
		splash.ink = tint_of(selected)
		var face = home.faces.get(home.current().get("face", ""))
		if face and home.current().key == selected: splash.case_face = ImageTexture.create_from_image(face.get_texture().get_image())
		splash.title = vault.installed[selected].title
		splash.line = sub_of(selected)
		add_child(splash)
	call_deferred("start_game")

# Whether the chosen game asks for another renderer than this program has. One
# try is enough: a card that cannot do it plays it with what Godot falls back to.
func needs_over() -> bool:
	if OS.get_name() == "Android" or DisplayServer.get_name() == "headless" or came_for == selected: return false
	var want: String = vault.installed[selected].get("renderer", "")
	if want == "" and came_for == "": return false
	return RenderingServer.get_current_rendering_method() != (want if want != "" else "gl_compatibility")

# Starts the program again: into the chosen game, or back to its tile. This one
# stays in the dark until the new one is up, so the desktop does not show.
func go_over(play: bool) -> bool:
	save_all()
	clips.stop()
	quick.stop()
	party.leave()
	playing = true
	var last = CanvasLayer.new()
	last.layer = 126
	add_child(last)
	var dark = ColorRect.new()
	dark.color = Look.dark.darkened(0.6)
	dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	last.add_child(dark)
	await get_tree().process_frame
	await get_tree().process_frame
	Keep.save(wifi.config)
	var share = wifi.host_ip if wifi.server.is_listening() else ""
	if share != "": wifi.share(share)         # stops it here, the new one goes on
	Keep.shut = true         # the new one writes from here on
	DirAccess.remove_absolute(releases.PACKS + "trial")      # it ran well enough to get here
	var id = Over.start(selected, play, vault.installed[selected].get("renderer", "") if play else "", get_window(), share)
	var t = Time.get_ticks_msec()
	while id > 0 and FileAccess.file_exists(Over.NOTE) and OS.is_process_running(id) and Time.get_ticks_msec() - t < 15000: await get_tree().process_frame
	if id > 0 and not FileAccess.file_exists(Over.NOTE):
		get_tree().quit()
		return true
	# It did not come up.
	if id > 0 and OS.is_process_running(id): OS.kill(id)
	DirAccess.remove_absolute(Over.NOTE)
	Keep.shut = false
	if share != "": wifi.share(share)
	last.queue_free()
	playing = false
	if play:
		note = studio.title_of(vault.installed[selected]) + " could not be started."
		home.enter()
		refresh()
	return false

# A game whose big part is gone or damaged gets it again.
func mend():
	note = "" if releases.mend(selected) else "A part of " + studio.title_of(vault.installed[selected]) + " is missing. It comes as soon as this device is online."
	refresh()

# Loads on threads behind the disc, and swaps once the screen is dark.
func load_slowly():
	var id = selected
	var whole = await vault.apart(vault.unpack.bind(id))
	vault.error = "Unable to open this build. Restore the previous version under Updates."
	var made = null
	if whole:
		var path = vault.mount(id)
		if path != "" and ResourceLoader.load_threaded_request(path) == OK:
			while ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS: await get_tree().process_frame
			made = vault.bring(ResourceLoader.load_threaded_get(path))
	if made:
		splash.loaded = true
		while not splash.gone: await get_tree().process_frame
	return made

func start_game():
	await get_tree().process_frame
	game = await load_slowly() if is_instance_valid(splash) else vault.open_game(selected)
	if not game and vault.damaged.is_empty(): await vault.apart(vault.recheck.bind(selected))
	if is_instance_valid(splash): splash.queue_free()
	ui.hide()
	if not game:
		vault.clear_damaged()
		vault.native.put_back()
		playing = false
		straight = false
		note = vault.error
		home.enter()
		ui.show()
		if not vault.installed.has(selected): selected = "ringside"
		if vault.needs_base(vault.installed[selected]): mend()
		else: refresh()
		return
	# The launcher must not cover the game's 3D view.
	home.hide()
	backdrop.hide()
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	# Games made with Godot's export bring their own, see native.gd.
	if vault.installed[selected].get("format", 1) != 2: Engine.max_fps = 60
	add_child(game)
	move_child(ears, -1)
	if base_of(selected) == "ringside" and low:
		game.perf.level = 5
		game.perf.ceiling = 5
		game.perf.apply()
	overlay = CanvasLayer.new()
	overlay.layer = 110
	add_child(overlay)
	pad = preload("pad.gd").new()
	pad.game = game
	pad.ring = base_of(selected) == "ringside"
	pad.with_touch = base_of(selected) in ART or vault.installed[selected].has("case")
	pad.leave.connect(leave)
	pad.duel = table
	pad.talk.connect(strip.open)
	if "launcher" in game: game.launcher = {messages = open_messages, home = leave, note = told, party = wait_info, stay = stay_out, net = net_state, act = net_act, trophies = trophies_won, feedback = open_tell}
	var fresh = wifi.config.get_value("display", "fresh", [])
	if selected in fresh:
		fresh.erase(selected)
		wifi.config.set_value("display", "fresh", fresh)
		Keep.save(wifi.config)
	overlay.add_child(pad)
	started_at = Time.get_ticks_msec()
	clips.start(vault.installed[selected].title)
	table.enter(selected, game if game.has_method("online") else null, overlay)
	show_waiting()

func leave():
	if not playing or not game or not pad.enabled: return
	strip.close()
	# Leaving a fight goes back to the fighter select; the two stay connected.
	if duel.in_fight():
		duel.stop_match("You stopped the fight.", friends.nickname + " stopped the fight.")
		return
	pad.enabled = false
	straight = false
	quick.stop()          # looking for strangers belongs to the game
	table.leave_game()
	pad.release_all()
	call_deferred("finish_game")

func finish_game():
	var shot = null
	if DisplayServer.get_name() != "headless":
		var image = get_viewport().get_texture().get_image()
		if image: shot = ImageTexture.create_from_image(image)
	clips.stop()
	guide.close()
	count_time()
	if chat.showing: chat.hide_panel()
	overlay.free()
	game.free()
	game = null
	vault.native.put_back()
	playing = false
	# With another renderer than the launcher's own, this program has done its
	# work, unless friends are in it.
	if came_for != "" and RenderingServer.get_current_rendering_method() != "gl_compatibility" and not party.live() and not table.on():
		get_tree().paused = false
		if await go_over(false): return
	touched_at = Time.get_ticks_msec()
	releases.next_check = mini(releases.next_check, touched_at + 4000)
	account.soon()
	releases.install_next()
	get_tree().paused = false
	get_viewport().scaling_3d_scale = 1
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	fit()
	ui.show()
	refresh()
	if DisplayServer.get_name() == "headless": home.enter()
	else: come_back(shot)

func count_time():
	var st := stats(selected)
	st.plays += 1
	st.seconds += int((Time.get_ticks_msec() - started_at) / 1000)
	st.last = int(Time.get_unix_time_from_system())
	wifi.config.set_value("stats", selected, st)
	started_at = Time.get_ticks_msec()
	Keep.save(wifi.config)

# Keeps the selected game, background art and download progress in step
# with the highlighted home tile.
func sync_home():
	if playing: return
	# Full frame rate while things move, half when idle to keep devices cool.
	var busy = tab == 0 and (home.lively > 0.0 or home.launching or home.waiting)
	busy = busy or tab == 13 or tab == 16 or (slide and slide.is_running()) or absf(travel - drift) > 0.01
	Engine.max_fps = 60 if busy else 30
	var step = minf(get_process_delta_time(), 0.05)
	drift = lerpf(drift, travel, 1.0 - exp(-step * 5.0))
	backdrop.scroll = home.pos + drift
	backdrop.speed = home.vel + (travel - drift) * 5.0
	if tab != 0: return
	var tile = home.current()
	if tile.get("cat", "") == "games" and vault.installed.has(tile.key): selected = tile.key
	if under_way() != "" and (releases.busy or taking != ""): home.status = under_way()
