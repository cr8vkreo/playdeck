extends Control
# Every page outside the fight. State and input first, drawing after it.
# While a page is drawn it lists what can be clicked or tapped in `spots`.
const E=preload("edition.gd")
const Edges=preload("edges.gd")
const U=preload("ui.gd")
const C=preload("circuit.gd")
const R=preload("roster.gd")
const V=preload("venue.gd")
const P=preload("portraits.gd")
const GOLD := U.GOLD
const PALE := U.PALE
const NIGHT := U.NIGHT
const ROWS = [
	["Move / quick step","Left stick / flick or double tap","WASD / double tap","Arrows / double tap"],
	["Step jab","Tap twice toward or away + Cross","A or D twice + J","Left or right twice + 1"],
	["Straight / hook","Cross, Triangle / Square, Circle","J, K / U, I","1, 2 / 4, 5"],
	["Uppercuts","Square + Cross / Triangle + Circle","N / M","7 / 8"],
	["Power / feint","Hold %s + punch / tap %s alone","Hold / tap Ctrl","Hold / tap +"],
	["Load / feint a hook","Hold the stick mid shape / let go","","" ],
	["Taunt","D-pad down, left, right","1, 2, 3",""],
	["Body punch","L1 + punch, centered or forward","Shift + punch","3 + punch"],
	["Slip or lean","L1 + left stick","Shift + WASD","3 + arrows"],
	["Weave","Quarter circle toward opponent","Q or E","6 + up / down"],
	["Guard / low","R1 / R1 + right stick down","Space / add Shift","0 / add 3"] if E.FIRST else ["Reactive guard","Hold R1 for head and body","Hold Space","Hold 0"],
	["Guarded lean","R1 + L1 + left stick","Space + V + WASD","0 + 6 + arrows"],
	["Hook / uppercut catch","R1 + right stick left, right / up","Space + Q, E / Z","0 + Divide, Multiply / -"] if E.FIRST else ["Pump block","Tap R1 just before impact","Tap Space early","Tap 0 early"],
	["Push / break clinch","%s at close range","H","Decimal point"],
	["Clinch","L2 + R2 together","H + Ctrl","Decimal point + plus"],
	["Pause / rematch","Options / Share","Esc / R","Esc / R"]
]
const LEAVE := "EXIT GAME"
const LISTS := ["","settings","meet","lobbies","invite","stranger"]   # pages that are a list of rows
const STORY := 3
const ONLINE := 4
# Pages: "" is the main or pause menu.
var page:=""
var help := false
var rules:=0
var bare := false
var choice := 0
var sparring := 0            # open sparring or the defense drill
var chapter:=0
var roster_mode:=0           # the bout it leads to, STORY or ONLINE
var roster_side:=0           # whose pick is active
var cursor:=[0,1]
var notice := ""
var stick_ready := true
var scene
var guide=preload("stick_guide.gd").new()
var locker=preload("locker.gd").new()
var net=preload("lounge.gd").new()
var meet=preload("meet.gd").new()
var spots:=[]
var age:=0.0                 # seconds since this page opened
var bar_y:=0.0               # the selection bar, sliding to its row
var pulse:=0.0
var sure:=false              # leaving a bout has to be pressed twice
var spin:=0.0                # seconds left of a random pick going round
var spin_at:=0
var spin_step:=0.0
static var views:Texture2D   # one picture per arena

func _ready():
	scene=get_parent().get_parent()
	net.menu=self
	net.scene=scene
	meet.menu=self
	meet.scene=scene
	add_child(locker)
	add_child(guide)
	mouse_filter=MOUSE_FILTER_IGNORE
	scene.faces.ready_shot.connect(queue_redraw)
	if not views and FileAccess.file_exists("res://tex/venues.jpg"):
		var image:=Image.new()
		if image.load_jpg_from_buffer(FileAccess.get_file_as_bytes("res://tex/venues.jpg"))==OK: views=ImageTexture.create_from_image(image)

func turn_to(next:String):
	page=next
	age=0.0
	pulse=0.0
	bar_y=-1.0
	sure=false
	spin=0.0
	queue_redraw()

func _process(delta:float):
	if not visible: return
	age+=delta
	pulse=maxf(0,pulse-delta*4.0)
	if spin>0.0: whirl(delta)
	meet.advance(delta)
	var goal:=float(row_y(choice)) if page in LISTS else 0.0
	var moving:=absf(bar_y-goal)>0.4
	if bar_y<0: bar_y=goal
	bar_y=lerpf(bar_y,goal,1.0-exp(-delta*26.0))
	if age<0.7 or moving or pulse>0 or page=="wait" or page in meet.PAGES: queue_redraw()

# 0 to 1 as the page arrives, a little later for each part.
func arrive(late:=0.0) -> float:
	return ease(clampf((age-late)/0.34,0,1),0.28)

func tick(volume:=-14):
	scene.fx.play_clip("tap" if scene.fx.has_clip("tap") else "tick",volume,1.0)

# ---- Main, pause and settings ----------------------------------------------

func open(in_game:bool):
	scene.paused=in_game
	scene.overlay.hide()
	choice=0
	help=false
	notice=""
	locker.hide()
	show()
	turn_to("")

func resume():
	scene.reset_sticks()
	scene.paused=false
	notice=""
	hide()
	scene.overlay.show()
	scene.overlay.queue_redraw()

func speed_row() -> Array:
	return ["pace","GAME SPEED","%d%%"%scene.circuit.speed,"100% is full speed. Lower it to slow the whole fight down for both fighters. Online always runs at 100%."]

# Each row: what it is, what it says, the setting it shows (or null) and help.
func rows() -> Array:
	var c=scene.circuit
	if page in meet.PAGES: return meet.rows(page)
	if page=="settings":
		var power:="L2" if scene.left_power else "R2"
		var out:=[
			speed_row(),
			["punch","PUNCH CONTROL",null,"Draw it: half circles for hooks and uppercuts. Flicks: one push each. Try them on the dial."],
			["triggers","POWER TRIGGER",power,"Which trigger loads a power punch. The other one pushes."]]
		if E.FIRST: out.append(["high","R1 + STICK UP","HIGH GUARD" if c.high_up else "STRAIGHT","Raise the high guard, or throw a straight punch from behind the guard."])
		return out+[
			["music","MUSIC","ON" if c.music else "OFF","Punch sounds stay on."],
			["picture","PICTURE",scene.perf.label(),"AUTO keeps the fight smooth. CINEMATIC looks best. PERFORMANCE is the lightest on your device."],
			["look","LOOK",["CLEAN","OLD CONSOLE","VHS TAPE"][c.look],"Just for fun: play it like a fight from your childhood."],
			["help","CONTROLS",null,"Every move for the controller and both sides of the keyboard."],
			["back","BACK",null,""]]
	var leave:=[["leave",LEAVE,null,"Close Ringside and go back to your games."]] if scene.launcher else []
	if scene.paused:
		return [["resume","RESUME",null,"Back to the fight."],["restart","RESTART",null,"Start this bout again."],speed_row(),["help","CONTROLS",null,"Every move for the controller and both sides of the keyboard."],
			["settings","SETTINGS",null,"Speed, punch control, triggers, music and picture."]]+([["messages","MESSAGES",null,"Talk to your friends."]] if scene.launcher else [])+[["main","MAIN MENU",null,"Leave this bout."]]+leave
	var friend:=[["online","WATCH" if net.watching() else "ONLINE",net.friend(),("Watch %s." if net.watching() else "Fight %s. Pick fighters, rules and arena together.")%net.friend()]] if net.room else []
	if meet.there(): friend.append(["meet","PARTY AND FRIENDS" if net.room else "ONLINE",null,"Quick play, lobbies, and your friends. Add new people here too."])
	return friend+[
		["story","LAST BELL","%d / 6"%c.cleared,"Story. Six fights to save the gym that raised you. Take any fighter you like."],
		["cpu","FIGHT",null,"You against the computer. Pick both fighters and the arena."],
		["versus","VERSUS",null,"Two players, one screen. One controller plays red, two controllers play both corners, or share the keyboard."],
		["rules","RULES",E.RULES[rules],["Three rounds of boxing. Win on clean punches or finish early with a knockout.","Street fight, no gloves. One clean opening ends it.","Street fight, no gloves. Everybody can get up once. Cuts and broken ribs stay with you."][rules]],
		["feel","PACE",E.FEEL[c.feel],["Real boxing. Hands need a moment after a burst, so set your punches up.","Boxing pace, but nobody ever gets tired.","Anything goes. Punches as fast as you can throw them."][c.feel]],
		["spar","SPARRING",["OPEN","DEFENSE DRILL"][sparring],["Work on your combinations. Your sticks and buttons show on screen.","Hooks and uppercuts come at you one at a time. Learn to catch them."][sparring]],
		["create","CREATE A FIGHTER",null,"Build your own: face, hair, kit, gloves and fight style. Then take them anywhere, online too."],
		["record","FIGHT RECORD",null,"Your solo record, fastest knockout and Last Bell bonuses."],
		["settings","SETTINGS",null,"Speed, punch control, triggers, music and picture."]]+leave

# Settings that step left and right.
func steps(id:String) -> bool:
	return id in ["look","feel","pace","triggers","high","music","picture","rules","spar"]

func top() -> int:
	return 226

# Leaving the game is the button in the corner, not a line in the list.
func listed() -> int:
	var all:=rows()
	return all.size()-int(all[-1][0]=="leave")

func gap() -> int:
	return [52,48,44][clampi(listed()-8,0,2)]

func row_y(i:int) -> int:
	return top()+i*gap()

func change_rules(delta:=1):
	rules=posmod(rules+delta,3)
	bare=rules!=0
	scene.bare=bare
	scene.set_intensity(scene.intensity)
	for f in [scene.a,scene.b]: f.bare=bare
	scene.light_up()
	scene.fx.play_clip("guard",-21,1.38)
	queue_redraw()

func choose():
	if help:
		help=false
		turn_to(page)
		return
	pulse=1.0
	match rows()[choice][0]:
		"resume": resume()
		"restart": scene.reset()
		"help":
			help=true
			age=0.0
		"settings":
			choice=0
			turn_to("settings")
		_ when page in meet.PAGES and rows()[choice][0]!="online": meet.press(rows()[choice][0])
		"meet": meet.open()
		"back": leave_settings()
		"main": scene.main_menu()
		"messages": scene.launcher.messages.call()
		"leave": go_home()
		"online": net.enter()
		"story": roster(STORY)
		"cpu": roster(0)
		"versus": roster(2)
		"spar": scene.start_match([1,scene.DRILL][sparring],false)
		"create":
			locker.back_to=Callable()
			locker.open()
		"record": turn_to("record")
		"punch": guide.open()
		_: adjust(1)
	queue_redraw()

# Out of the game altogether. In the middle of a bout it asks first.
func go_home():
	if not scene.launcher: return
	choice=rows().size()-1
	if scene.paused and not sure:
		sure=true
		scene.fx.play_clip("guard",-14,0.9)
		queue_redraw()
		return
	scene.launcher.home.call()

func leave_settings():
	turn_to("")
	for i in rows().size():
		if rows()[i][0]=="settings": choice=i

func adjust(delta:int):
	var c=scene.circuit
	match page:
		"story":
			story(posmod(chapter+delta,mini(6,c.cleared+1)))
			return
		"roster":
			roster_move(delta)
			return
		"arena":
			arena_move(delta)
			return
		"","settings": pass
		_: return
	var id:String=rows()[choice][0]
	if not steps(id): return
	match id:
		"pace":
			c.speed=C.SPEEDS[posmod(C.SPEEDS.find(c.speed)+delta,C.SPEEDS.size())]
			for f in [scene.a,scene.b]: f.jab_delay=5 if c.speed<=80 else (2 if c.speed<100 else 0)
		"triggers": swap_triggers()
		"high":
			toggle_up()
		"music":
			c.music=1-c.music
			scene.fx.set_music(true)
		"picture": scene.perf.set_quality(posmod(scene.perf.quality+delta,3))
		"rules":
			change_rules(delta)
			return
		"spar": sparring=1-sparring
		"look":
			c.look=posmod(c.look+delta,3)
			scene.set_look()
		"feel": c.feel=posmod(c.feel+delta,3)
	c.store_record()
	scene.fx.play_clip("step",-15,1.2)
	queue_redraw()

func toggle_up():
	if not E.FIRST: return
	scene.circuit.high_up=1-scene.circuit.high_up
	scene.circuit.store_record()
	scene.reset_sticks()
	queue_redraw()

func navigate(delta:int):
	choice=posmod(choice+delta,rows().size())
	sure=false
	tick()
	queue_redraw()

# ---- Fighter select --------------------------------------------------------

func roster(which:int):
	roster_mode=which
	roster_side=0
	cursor=scene.circuit.picks.duplicate()
	for i in 2:
		if R.locked(cursor[i],scene.circuit): cursor[i]=i
	scene.paused=false
	if which==STORY:
		cursor[0]=scene.circuit.hero
		scene.bare=false
	else: scene.circuit.picks=cursor.duplicate()
	scene.faces.want_all()
	turn_to("roster")
	dress_up()
	scene.fx.play_clip("guard",-20,1.2)

func dress_up():
	if online():
		# The other corner is empty until they are here.
		scene.circuit.picks=cursor.duplicate()
		scene.dress_roster()
		for i in 2:
			var f=[scene.a,scene.b][i]
			f.position=Vector3([-0.52,0.52][i],0,0)
			f.rotation.y=[-0.62,PI+0.62][i]
			f.visible=net.here(i)
			f.get_child(0).plant(f)
		scene.faces.want(cursor)
		queue_redraw()
		return
	if roster_mode==STORY:
		scene.circuit.hero=cursor[0]
		scene.dress(mini(scene.circuit.cleared,5))
	else:
		scene.circuit.picks=cursor.duplicate()
		scene.dress_roster()
	for i in 2:
		var f=[scene.a,scene.b][i]
		f.position=Vector3([-0.52,0.52][i],0,0)
		f.rotation.y=[-0.62,PI+0.62][i]
		f.visible=roster_mode!=STORY or i==0
		f.get_child(0).plant(f)
	queue_redraw()

func online() -> bool:
	return net.inside

func roster_move(delta:int):
	cursor[roster_side]=R.step(cursor[roster_side],delta,scene.circuit)
	age=maxf(age,0.2)
	pulse=1.0
	dress_up()
	tick(-12)

# Up and down between the rows of the grid.
func roster_row(way:=1):
	cursor[roster_side]=R.walk(cursor[roster_side],Vector2i(0,way),R.locked.bind(scene.circuit))
	roster_move(0)

# Straight from here into the locker room and back, with somebody new.
func make_one():
	if page!="roster" or online(): return
	var index:=R.sign_up()
	if index<0: return
	var side:=roster_side
	var mode:=roster_mode
	locker.back_to=func(who:int):
		roster(mode)
		if mode!=STORY and side==1: roster_side=1
		if R.exists(who): cursor[roster_side]=who
		roster_move(0)
	locker.open(index)

func roster_confirm():
	if online(): return net.confirm()
	scene.fx.play_clip("pick_rec" if scene.fx.has_clip("pick_rec") else "pick",-10,1.0)
	pulse=1.0
	if roster_mode==STORY:
		scene.circuit.hero=cursor[0]
		scene.circuit.store_record()
		story(mini(scene.circuit.cleared,5))
		return
	if roster_side==0:
		roster_side=1
		queue_redraw()
		return
	scene.circuit.picks=cursor.duplicate()
	scene.circuit.hero=cursor[0]
	scene.circuit.selected=R.rival(cursor[1])
	scene.circuit.store_record()
	if bare: ring_bell()
	else: arena()

func roster_back():
	if roster_side==1:
		roster_side=0
		queue_redraw()
	else: scene.main_menu()

# ---- Waiting ---------------------------------------------------------------

# The launcher takes us to the fighter select as soon as the connection is
# there. Nothing is asked of the network from here, see app/library.gd.
func wait(on:bool):
	if on==(page=="wait" and not online()): return
	if on:
		if online() or scene.in_bout(): return
		scene.main_menu()
		turn_to("wait")
		empty_ring(scene.circuit.arena)
	else: scene.main_menu()

func empty_ring(id:int):
	for f in [scene.a,scene.b]: f.visible=false
	scene.set_venue(id)
	queue_redraw()

func draw_wait():
	var k:=arrive()
	var info:Dictionary=scene.launcher.party.call() if scene.launcher.has("party") else {}
	var who:String=info.get("host",net.who(0) if online() else "")
	draw_rect(Rect2(0,0,1280,800),Color(NIGHT,0.62))
	U.scrim(self,Rect2(0,0,820,800),Color(NIGHT,0.9),Color(NIGHT,0))
	U.text(self,60,196,"ONLINE",19,GOLD,U.wide())
	U.title(self,54-(1.0-k)*60,292,"WAITING ON HOST" if info.get("boss",true) else "WAITING ON "+who.to_upper(),96,Color(1,1,1,k),1120)
	# Three lamps running along, so it is clear that nothing hangs.
	var beat:=Time.get_ticks_msec()/260.0
	for i in 8:
		var on:=maxf(0.0,1.0-absf(fposmod(beat-i+4.0,8.0)-4.0)*0.6)
		draw_rect(Rect2(60+i*46,322,38,6),Color(GOLD,0.16+0.84*on))
	U.text(self,60,372,("%s picks the match. The fighter select opens by itself."%who.to_upper()) if who!="" else "The fighter select opens by itself.",23,Color(PALE,k))
	var y:=436.0
	for m in info.get("others",[]).slice(0,7):
		draw_circle(Vector2(69,y-7),6,Color("3dffa0") if m.ready else Color(1,1,1,0.28))
		var end:=60.0+28+U.width(m.name,23,U.bold())
		U.text(self,88,y,m.name,23,Color.WHITE,U.bold())
		U.text(self,maxf(330,end+30),y,m.line,20,Color(PALE,0.9))
		y+=38
	online_footer([["back","Main menu"]])

func ring_bell():
	scene.fx.bell(1)
	scene.start_match(roster_mode,bare)

# ---- Arena select ----------------------------------------------------------

func arena():
	turn_to("arena")
	scene.a.visible=false
	scene.b.visible=false
	scene.set_venue(scene.circuit.arena)

func arena_move(delta:int):
	scene.circuit.arena=posmod(scene.circuit.arena+delta,V.NAMES.size())
	scene.set_venue(scene.circuit.arena)
	age=0.12
	tick(-12)
	queue_redraw()

func arena_confirm():
	if online(): return net.confirm()
	scene.circuit.store_record()
	scene.fx.play_clip("pick_rec" if scene.fx.has_clip("pick_rec") else "pick",-10,1.0)
	ring_bell()

# ---- Story, scorecard ------------------------------------------------------

func story(id:int):
	chapter=id
	scene.paused=false
	scene.bare=false
	for f in [scene.a,scene.b]:
		f.bare=false
		f.visible=true
		f.position=Vector3(-0.88 if f==scene.a else 0.49,0,0)
		f.rotation.y=0.0 if f==scene.a else PI
		f.get_child(0).plant(f)
	scene.dress(id)
	scene.set_venue(id)
	scene.faces.want([scene.circuit.hero,1,2,3,4,5,6])
	turn_to("story")
	scene.present()

func scorecard():
	scene.circuit.finalize(scene)
	scene.replay.skip()
	scene.paused=true
	scene.overlay.hide()
	scene.faces.want(scene.who)
	help=false
	show()
	turn_to("result")

func advance_page():
	var c=scene.circuit
	match page:
		"record": scene.main_menu()
		"story": scene.start_match(0,false,chapter)
		"roster": roster_confirm()
		"arena": arena_confirm()
		"result":
			if net.kept: net.enter()
			elif c.chapter>=0 and c.result==1:
				var next:int=c.chapter+1
				scene.main_menu()
				if next<6: story(next)
				else: turn_to("record")
			else: scene.reset()
	queue_redraw()

func back():
	if online() and page in ["roster","arena","wait"]: return net.back()
	if page=="wait":
		scene.main_menu()
		if scene.launcher.has("stay"): scene.launcher.stay.call()
		return
	if page=="result" and net.kept: return net.enter()
	if page in meet.PAGES: return meet.back()
	match page:
		"settings": leave_settings()
		"roster": roster_back()
		"arena":
			turn_to("roster")
			dress_up()
		"story": roster(STORY)
		_: scene.main_menu()

# ---- Input -----------------------------------------------------------------

func spot(r:Rect2,act:Callable,hover:=Callable()):
	spots.append([r,act,hover])

func tap_row(i:int,way:int):
	choice=i
	if way: adjust(way)
	else: choose()

func point_at(i:int):
	if choice==i: return
	choice=i
	sure=false
	tick(-20)
	queue_redraw()

# ---- Random picks ----------------------------------------------------------

# Who, or where, it may land on: anybody open, not the one already there.
func lots() -> Array:
	if page=="arena": return range(V.NAMES.size()).filter(func(i): return i!=scene.circuit.arena)
	return R.line().filter(func(i): return not R.locked(i,scene.circuit) and i not in cursor and not (online() and i==net.CHAMPION))

func can_roll() -> bool:
	if page=="arena": return not online() or net.creator()
	return page=="roster" and not (online() and (net.lock or net.watching()))

func random_pick():
	if spin>0.0 or not can_roll(): return
	spin=0.85
	spin_step=0.0
	pulse=1.0
	whirl(0.0)

# Runs round the pictures, slower and slower, and settles on one.
func whirl(delta:float):
	var all:=lots()
	if all.is_empty() or not can_roll():
		spin=0.0
		return
	spin-=delta
	spin_step-=delta
	if spin_step<=0.0:
		var was:=spin_at
		while spin_at==was and all.size()>1: spin_at=all.pick_random()
		if all.size()==1: spin_at=all[0]
		spin_step=lerpf(0.17,0.05,clampf(spin/0.85,0,1))
		tick(-16)
	if spin<=0.0:
		spin=0.0
		pulse=1.0
		scene.fx.play_clip("pick_rec" if scene.fx.has_clip("pick_rec") else "pick",-13,1.12)
		if online():
			if page=="arena": net.move(Vector2i(spin_at-net.arena,0))
			else: net.choose(spin_at)
		elif page=="arena": arena_move(spin_at-scene.circuit.arena)
		else:
			cursor[roster_side]=spin_at
			roster_move(0)
	queue_redraw()

# The button itself, in the middle above the pictures.
func random_button(y:float,words:String,right:=0.0):
	if not can_roll(): return
	var w:=U.width(words,21,U.display())+92
	var r:=Rect2(right-w if right>0.0 else 640-w/2,y,w,40)
	U.slab_fade(self,r,GOLD if spin>0.0 else Color(0.16,0.2,0.28,0.95),U.HOT if spin>0.0 else Color(0.1,0.13,0.19,0.95),0.3)
	U.slab_line(self,r,Color(GOLD,0.9),2.0,0.3)
	var ink:=NIGHT if spin>0.0 else Color.WHITE
	U.prompt(self,r.position.x+22,y+27,"alt","",ink)
	U.text(self,r.position.x+(62 if U.on_pad() else 58),y+28,words,21,ink,U.display())
	spot(r,random_pick)

func tap_tile(i:int):
	if online():
		if net.pick==i: net.confirm()
		else: net.choose(i)
		return
	if cursor[roster_side]==i: roster_confirm()
	else:
		cursor[roster_side]=i
		roster_move(0)

func tap_arena(i:int):
	if online():
		if net.arena==i: net.confirm()
		else: net.move(Vector2i(i-net.arena,0))
		return
	if scene.circuit.arena==i: arena_confirm()
	else: arena_move(i-scene.circuit.arena)

func swap_triggers():
	scene.left_power=not scene.left_power
	scene.reset_sticks()
	queue_redraw()

func handle(e):
	if guide.visible:
		guide.handle(e)
		return
	if locker.visible:
		locker.handle(e)
		return
	if e is InputEventMouseMotion or e is InputEventMouseButton:
		var click:bool = e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT
		if page=="roster" and e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			scroll_grid(1 if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1)
			return
		for i in range(spots.size()-1,-1,-1):
			if not spots[i][0].has_point(e.position): continue
			if click: spots[i][1].call()
			elif spots[i][2].is_valid(): spots[i][2].call()
			break
		return
	if e is InputEventJoypadMotion:
		if e.axis not in [JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y]: return
		if absf(e.axis_value)<0.35:
			if maxf(absf(Input.get_joy_axis(e.device,JOY_AXIS_LEFT_X)),absf(Input.get_joy_axis(e.device,JOY_AXIS_LEFT_Y)))<0.42: stick_ready=true
		elif stick_ready and absf(e.axis_value)>0.69:
			stick_ready=false
			var way:=signi(roundi(e.axis_value))
			if e.axis==JOY_AXIS_LEFT_X: move(Vector2i(way,0))
			else: move(Vector2i(0,way))
		return
	if not e.is_pressed() or (e is InputEventKey and e.echo): return
	var key:int=e.keycode if e is InputEventKey else -1
	var button:int=e.button_index if e is InputEventJoypadButton else -1
	if help:
		if key==KEY_H or button==JOY_BUTTON_Y: toggle_up()
		elif key in [KEY_LEFT,KEY_RIGHT] or button in [JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT]:
			swap_triggers()
		elif key in [KEY_ESCAPE,KEY_BACKSPACE,KEY_ENTER,KEY_KP_ENTER,KEY_SPACE] or button in [JOY_BUTTON_A,JOY_BUTTON_B,JOY_BUTTON_START]: choose()
		return
	if key in [KEY_ESCAPE,KEY_BACKSPACE] or button in [JOY_BUTTON_B,JOY_BUTTON_START]:
		if page!="": back()
		elif scene.paused: resume()
	elif key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE] or button==JOY_BUTTON_A:
		if page in LISTS: choose()
		else: advance_page()
	elif page in ["roster","arena"] and (key==KEY_X or button==JOY_BUTTON_X): random_pick()
	elif page=="roster" and (key==KEY_Y or button==JOY_BUTTON_Y): make_one()
	elif page=="meet" and (key==KEY_X or button==JOY_BUTTON_X): meet.answer(false)
	elif page=="" and (key==KEY_Y or button==JOY_BUTTON_Y): go_home()
	elif page=="result" and not net.kept and (key==KEY_R or button==JOY_BUTTON_BACK): scene.reset()
	elif key in [KEY_LEFT,KEY_A] or button==JOY_BUTTON_DPAD_LEFT: move(Vector2i.LEFT)
	elif key in [KEY_RIGHT,KEY_D] or button==JOY_BUTTON_DPAD_RIGHT: move(Vector2i.RIGHT)
	elif key in [KEY_UP,KEY_W] or button==JOY_BUTTON_DPAD_UP: move(Vector2i.UP)
	elif key in [KEY_DOWN,KEY_S] or button==JOY_BUTTON_DPAD_DOWN: move(Vector2i.DOWN)

func move(way:Vector2i):
	if help or spin>0.0: return
	if online() and page in ["roster","arena"]: return net.move(way)
	if way.x!=0: adjust(way.x)
	elif page in LISTS: navigate(way.y)
	elif page=="roster": roster_row(way.y)

# ---- Drawing ---------------------------------------------------------------

func _draw():
	spots.clear()
	if locker.visible: return
	if help: controls()
	else:
		match page:
			"story": draw_story()
			"result": draw_result()
			"record": draw_record()
			"roster": draw_roster()
			"arena": draw_arena()
			"wait": draw_wait()
			_: draw_list()
	if not scene.circuit.valid_save: U.text(self,56,28,"Save unavailable. Progress is temporary.",16,GOLD)

func heading(x:float,y:float,small:String,big:String,px:=64,w:=-1.0):
	draw_rect(Rect2(x,y-px-21,34,4),GOLD)
	U.text(self,x+46,y-px-13,small,17,GOLD,U.wide())
	U.title(self,x-2,y,big,px,Color.WHITE,w)

func footer(prompts:Array):
	U.footer(self,prompts)

func draw_list():
	var k:=arrive()
	var shift:=(1.0-k)*-70.0
	U.scrim(self,Rect2(0,0,400,800),Color(NIGHT,0.93*k),Color(NIGHT,0.84*k))
	U.scrim(self,Rect2(400,0,420,800),Color(NIGHT,0.84*k),Color(NIGHT,0.0))
	var all:=rows()
	if page=="settings": heading(56+shift,164,"RINGSIDE","SETTINGS",78)
	elif page in meet.PAGES: heading(56+shift,164,"RINGSIDE",meet.title(),78)
	elif scene.paused: heading(56+shift,164,E.TITLE,"PAUSED",78)
	else:
		var numeral:="I" if E.FIRST else "II"
		U.text(self,60+shift,58,"CITY GLOVES" if E.FIRST else "AFTER DARK",20,GOLD,U.wide())
		U.title(self,50+shift,154,"RINGSIDE",112)
		var at:=62+shift+U.width("RINGSIDE",112,U.display())
		U.title(self,at,154,numeral,112,GOLD)
		U.slab(self,Rect2(58+shift,174,96*k,5),GOLD,0.4)
	var h:=gap()-8
	for i in listed():
		var y:=float(row_y(i))
		var sel:=i==choice
		var late:=arrive(0.03*i)
		var x:=56.0+(1.0-late)*-60.0
		if sel:
			var yy:=bar_y if bar_y>=0 else y
			U.slab_fade(self,Rect2(38,yy,470+10*pulse,h),GOLD,Color(U.HOT,0.92),0.3)
			U.slab(self,Rect2(26,yy,5,h),Color.WHITE,0.3)
		var ink:=NIGHT if sel else Color(1,1,1,0.92*late)
		var px:=33 if sel else 30
		U.text(self,x+(10 if sel else 4),y+h*0.5+11,all[i][1],px,ink,U.display())
		if all[i][2]!=null:
			var value:=str(all[i][2])
			var tone:=NIGHT if sel else Color(GOLD,late)
			if steps(all[i][0]):
				var w:=maxf(116,U.width(value,21,U.bold())+48)
				var left:=490-w
				U.text(self,left,y+h*0.5+8,value,21,tone,U.bold(),HORIZONTAL_ALIGNMENT_CENTER,w)
				U.chevron(self,Vector2(left+8,y+h*0.5),-1,tone,6)
				U.chevron(self,Vector2(left+w-8,y+h*0.5),1,tone,6)
			else: U.text(self,360,y+h*0.5+8,value,21,tone,U.bold(),HORIZONTAL_ALIGNMENT_RIGHT,122)
		spot(Rect2(38,y,480,gap()),tap_row.bind(i,0),point_at.bind(i))
		if all[i][2]!=null and steps(all[i][0]): spot(Rect2(330,y,90,gap()),tap_row.bind(i,-1),point_at.bind(i))
	var say:String=all[choice][3]
	if say!="": U.paragraph(self,60,row_y(listed())+30,430,say,19,Color(PALE,k),2)
	var prompts:=[["ok","Select"],["move","Move"]]
	if page=="meet" and all[choice][0].begins_with("ask"): prompts.insert(1,["alt","Decline"])
	if page!="": prompts.append(["back","Back"])
	elif scene.paused: prompts.append(["back","Resume"])
	footer(prompts)
	if listed()<all.size(): exit_button(all.size()-1,k)
	if page in meet.PAGES: meet.draw(k)
	elif not scene.paused: name_plate(k)
	if notice!="":
		U.slab(self,Rect2(560,34,660,50),Color("7d1420e8"))
		U.text(self,560,67,notice,18,Color.WHITE,U.bold(),HORIZONTAL_ALIGNMENT_CENTER,672)

# Top right, always in the same place: the way out of the game.
func exit_button(i:int,k:float):
	var on:=choice==i
	var words:="PRESS AGAIN TO EXIT" if sure else LEAVE
	var w:=U.width(words,23,U.display())+128
	var r:=Rect2(1240-w+(1.0-k)*60,28,w,50)
	var red:=Color("e2323c")
	U.slab_fade(self,r,red if on else Color(0.10,0.13,0.19,0.96*k),Color("a5121f") if on else Color(0.06,0.08,0.12,0.96*k),0.0)
	draw_rect(r,Color(1,1,1,0.9*k) if on else Color(red,0.95*k),false,2.5)
	var c:=r.position+Vector2(28,25)
	draw_arc(c,10,-PI*0.5+0.62,PI*1.5-0.62,28,Color(1,1,1,k),3.0,true)
	draw_line(c+Vector2(0,-13),c+Vector2(0,-2),Color(1,1,1,k),3.0,true)
	U.text(self,r.position.x+50,r.position.y+34,words,23,Color(1,1,1,k),U.display())
	U.prompt(self,r.end.x-48,r.position.y+32,"top","")
	if sure: U.text(self,r.end.x-420,r.end.y+24,"This bout will not count.",17,Color(1,1,1,0.9),U.medium(),HORIZONTAL_ALIGNMENT_RIGHT,420)
	spot(r,go_home,point_at.bind(i))

# Who is standing there, and how things are going.
func name_plate(k:float):
	var c=scene.circuit
	var card:=R.card(c.hero)
	var right:=1224.0+(1.0-k)*60.0
	var tone:=Color(card.ink).lightened(0.2)
	U.veil(self,Rect2(0,470,1280,330),Color(NIGHT,0.0),Color(NIGHT,0.95*k))
	U.title(self,right-460,664,card.name,86,Color(1,1,1,k),460,HORIZONTAL_ALIGNMENT_RIGHT)
	U.text(self,right-460,694,card.full+"   /   "+card.style,19,Color(tone,k),U.bold(),HORIZONTAL_ALIGNMENT_RIGHT,458)
	U.text(self,right-460,720,V.NAMES[maxi(0,scene.venue.id)],16,Color(PALE,k),U.wide(),HORIZONTAL_ALIGNMENT_RIGHT,458)
	var line:="%d W     %d L     %d KO"%[c.wins,c.losses,c.kos]
	if c.cleared==6: line="CITY CHAMPION          "+line
	U.text(self,right-460,110 if scene.launcher else 58,line,19,Color(1,1,1,0.8*k),U.wide(),HORIZONTAL_ALIGNMENT_RIGHT,458)

func portrait(index:int,r:Rect2,flip:=false,tint:=Color.WHITE):
	var shot:=P.of(index)
	if not shot:
		U.title(self,r.position.x,r.position.y+r.size.y*0.66,R.card(index).name.left(1),int(r.size.y*0.5),Color(tint,0.35*tint.a),r.size.x,HORIZONTAL_ALIGNMENT_CENTER)
		return
	# Fill the frame from the head down.
	var aspect:=r.size.x/r.size.y
	var full:=Vector2(P.SIZE)
	var src:=Rect2(0,0,full.x,full.x/aspect) if full.x/aspect<=full.y else Rect2((full.x-full.y*aspect)/2,0,full.y*aspect,full.y)
	if flip: draw_set_transform(Vector2(r.position.x*2+r.size.x,0),0,Vector2(-1,1))
	draw_texture_rect_region(shot,r,src,tint)
	if flip: draw_set_transform(Vector2.ZERO)

const TILE:=Vector2(112,98)
func draw_roster():
	var k:=arrive()
	U.veil(self,Rect2(0,0,1280,120),Color(NIGHT,0.9),Color(NIGHT,0))
	U.veil(self,Rect2(0,420,1280,90),Color(NIGHT,0),Color(NIGHT,0.93))
	draw_rect(Rect2(0,510,1280,290),Color(NIGHT,0.93))
	var solo:=roster_mode==STORY
	var far:=online()
	if far: return draw_online(k)
	U.text(self,56,50,"LAST BELL" if solo else ("VERSUS" if roster_mode==2 else "FIGHT"),19,GOLD,U.wide())
	var ask:="WHO FIGHTS FOR WARD NINE?" if solo else ("CHOOSE YOUR FIGHTER" if roster_side==0 else ("PLAYER 2, CHOOSE" if roster_mode==2 else "CHOOSE THE OPPONENT"))
	U.text(self,0,52,ask,26,Color.WHITE,U.display(),HORIZONTAL_ALIGNMENT_CENTER,1280)
	if not solo: U.text(self,820,50,E.RULES[rules],19,PALE,U.wide(),HORIZONTAL_ALIGNMENT_RIGHT,404)
	fighter_side(0,k)
	if solo: bio_side(k)
	else: fighter_side(1,k)
	draw_grid(solo)
	random_button(462,"RANDOM OPPONENT" if roster_side==1 and roster_mode==0 else "RANDOM FIGHTER")
	footer([["move","Choose"],["ok","Confirm"],["alt","Random"],["top","New fighter"],["back","Back"]])

# Two rows are on the screen, the rest of the roster is above and below. The
# row of the active pick is always one of them.
var grid_top:=0
var grid_for:=-1
func scroll_grid(way:int):
	grid_top=clampi(grid_top+way,0,maxi(0,ceili(R.line().size()/float(R.ROW))-2))
	queue_redraw()

func draw_grid(solo:=false):
	var far:=online()
	var all:=R.line()
	var rows:=ceili(all.size()/float(R.ROW))
	var lead:int=spin_at if spin>0.0 else cursor[roster_side]
	if R.SEAT<=lead and lead<=R.SEAT+1: lead=cursor[1-roster_side]
	if lead!=grid_for:
		grid_for=lead
		var on:int=maxi(0,all.find(lead))/R.ROW
		grid_top=clampi(grid_top,on-1,on)
	grid_top=clampi(grid_top,0,maxi(0,rows-2))
	if rows>2:
		var rail:=Rect2(1231,512,5,200)
		draw_rect(rail,Color(1,1,1,0.12))
		draw_rect(Rect2(rail.position+Vector2(0,200.0*grid_top/rows),Vector2(5,400.0/rows)),GOLD)
		for way in [-1,1]:
			if grid_top+way<0 or grid_top+way>rows-2: continue
			var y:=498.0 if way<0 else 729.0
			draw_colored_polygon(PackedVector2Array([Vector2(1226,y-4*way),Vector2(1241,y-4*way),Vector2(1233.5,y+5*way)]),GOLD)
			spot(Rect2(1212,y-16,44,34),scroll_grid.bind(way))
		U.text(self,824,776,"%d FIGHTERS"%all.size(),15,PALE,U.wide(),HORIZONTAL_ALIGNMENT_RIGHT,400)
	for n in range(grid_top*R.ROW,mini(all.size(),(grid_top+2)*R.ROW)):
		var i:int=all[n]
		var place:=n-grid_top*R.ROW
		var r:=Rect2(Vector2(64+(place%R.ROW)*116,512+(place/R.ROW)*102)+Vector2(0,(1.0-arrive(0.012*place))*30),TILE)
		var card:=R.card(i)
		var ink:=Color(card.ink)
		var shut:bool=R.locked(i,scene.circuit) or (far and i==net.CHAMPION)
		var here:bool=cursor[roster_side]==i
		U.veil(self,r,Color("10161f") if shut else ink.darkened(0.45),Color("0a0e15") if shut else ink.darkened(0.8))
		if shut:
			U.text(self,r.position.x,r.position.y+52,"LOCKED",18,Color(1,1,1,0.5),U.bold(),HORIZONTAL_ALIGNMENT_CENTER,TILE.x)
			U.text(self,r.position.x,r.position.y+72,"Not online" if far else "Win Last Bell",13,Color(1,1,1,0.4),U.medium(),HORIZONTAL_ALIGNMENT_CENTER,TILE.x)
		else:
			portrait(i,Rect2(r.position,Vector2(TILE.x,TILE.y)))
			U.veil(self,Rect2(r.position+Vector2(0,TILE.y-34),Vector2(TILE.x,34)),Color(0,0,0,0),Color(0,0,0,0.85))
			U.text(self,r.position.x,r.end.y-7,card.name,U.fit(card.name,TILE.x-10,17,U.display()),Color.WHITE,U.display(),HORIZONTAL_ALIGNMENT_CENTER,TILE.x)
			if i in cursor: pass
			elif R.mine(i): U.text(self,r.position.x+6,r.position.y+17,"MINE",12,GOLD,U.bold())
			elif i>=R.SIGNED: U.text(self,r.position.x+6,r.position.y+17,"NEW",12,Color("6de3b7"),U.bold())
			spot(r,tap_tile.bind(i))
		if spin>0.0 and i==spin_at:
			draw_rect(r.grow(3),GOLD,false,4.5)
			U.text(self,r.position.x,r.position.y+60,"?",56,Color(1,1,1,0.95),U.display(),HORIZONTAL_ALIGNMENT_CENTER,TILE.x)
		if not here: draw_rect(r,Color(0,0,0,0.22))
		for side in (1 if solo else 2):
			if cursor[side]!=i or (far and not net.here(side)) or (not far and side>roster_side): continue
			var corner:=U.BLUE if side==0 else U.RED
			draw_rect(r.grow(2+3*side+3*pulse*float(side==roster_side)),corner,false,3.5)
			var word:="P1" if side==0 else ("P2" if roster_mode==2 else "CPU")
			if far: word="YOU" if side==net.side() else net.who(side).left(6)
			var wide:=maxf(36,U.width(word,13,U.bold())+12)
			var tag:=Rect2(r.position+Vector2(0 if side==0 else TILE.x-wide,-3),Vector2(wide,18))
			draw_rect(tag,corner)
			U.text(self,tag.position.x,tag.position.y+14,word,13,NIGHT,U.bold(),HORIZONTAL_ALIGNMENT_CENTER,wide)

func say_notice():
	if notice=="": return
	U.slab(self,Rect2(340,72,600,40),Color("7d1420e8"))
	U.text(self,340,99,notice,18,Color.WHITE,U.bold(),HORIZONTAL_ALIGNMENT_CENTER,600)

# Both players choose at the same time, each on their own screen.
func draw_online(k:float):
	U.text(self,56,50,"WATCHING" if net.watching() else "ONLINE",19,GOLD,U.wide())
	var ask:="CHOOSE YOUR FIGHTER"
	if net.watching(): ask="THEY ARE PICKING FIGHTERS"
	elif net.lock: ask=("%s IS CHOOSING" if net.their_here else "WAITING FOR %s")%net.friend()
	U.text(self,0,52,ask,26,Color.WHITE,U.display(),HORIZONTAL_ALIGNMENT_CENTER,1280)
	U.text(self,820,50,net.tally(),19,PALE,U.wide(),HORIZONTAL_ALIGNMENT_RIGHT,404)
	for side in 2:
		if net.here(side): fighter_side(side,k)
		else: empty_side(side,k)
	draw_grid()
	random_button(462,"RANDOM FIGHTER")
	say_notice()
	online_footer([["back","Main menu"]] if net.watching() else [["back","Change fighter"]] if net.lock else [["move","Choose"],["ok","Ready"],["back","Main menu"]])

func empty_side(side:int,k:float):
	var x:=56.0 if side==0 else 824.0
	var edge:=HORIZONTAL_ALIGNMENT_LEFT if side==0 else HORIZONTAL_ALIGNMENT_RIGHT
	U.text(self,x,122,"BLUE CORNER" if side==0 else "RED CORNER",17,Color(U.BLUE if side==0 else U.RED,k),U.wide(),edge,400)
	U.title(self,x,196,net.who(side),64,Color(1,1,1,0.6*k),400,edge)
	U.text(self,x,228,"Not at the ring yet",20,Color(PALE,k),U.medium(),edge,400)

# The usual prompts, and one that opens the room's chat.
func online_footer(prompts:Array):
	var x:=U.footer(self,prompts)
	if not scene.launcher: return
	var end:=U.prompt(self,x,775,"share" if U.on_pad() else "tab","Party")
	spot(Rect2(x-10,745,end-x,50),scene.launcher.messages)

func fighter_side(side:int,k:float):
	var card:=R.card(cursor[side])
	var corner:=U.BLUE if side==0 else U.RED
	var far:=online()
	var on:=1.0 if far or side<=roster_side else 0.55
	var tag:="     READY" if not far and side<roster_side else ""
	if far:
		tag="     "+("YOU" if side==net.side() else net.who(side))
		if net.locked(side): tag+="  /  READY"
	var w:=400.0
	var x:=56.0-(1.0-k)*80 if side==0 else 1224.0-w+(1.0-k)*80
	var edge:=HORIZONTAL_ALIGNMENT_LEFT if side==0 else HORIZONTAL_ALIGNMENT_RIGHT
	var dark:=Color(NIGHT,0.86*k)
	if side==0: U.scrim(self,Rect2(0,0,470,512),dark,Color(NIGHT,0))
	else: U.scrim(self,Rect2(810,0,470,512),Color(NIGHT,0),dark)
	U.text(self,x,122,("BLUE CORNER" if side==0 else "RED CORNER")+tag,17,Color(corner,on),U.wide(),edge,w)
	U.title(self,x,196,card.name,82,Color(1,1,1,on),w,edge)
	U.text(self,x,226,card.full,20,Color(Color(card.ink).lightened(0.25),on),U.bold(),edge,w)
	U.text(self,x,252,card.style+"   /   "+card.home,17,Color(PALE,on),U.medium(),edge,w)
	var tale:=R.tale(cursor[side])
	scene.scenes.tape(self,x,268,tale.tape,k*on,Color(card.ink),w,58)
	stats(card,x if side==0 else x+w-306,344,on,28)
	# What only they can do, and in turn how to beat it, what they are good
	# at and something about them.
	var about:Array=Edges.LIST[card.edge]
	U.text(self,x,472,about[0],22,Color(GOLD,on),U.display(),edge,w)
	U.text(self,x,472,R.known_for(card),13,Color(PALE,on),U.wide(),HORIZONTAL_ALIGNMENT_RIGHT if side==0 else HORIZONTAL_ALIGNMENT_LEFT,w)
	var turn:=int(Time.get_ticks_msec()/4500)
	var said:String=[about[1],"Beat it: "+about[2],tale.facts[(turn/3)%tale.facts.size()]][turn%3]
	U.text(self,x,498,said,U.fit(said,w,17,U.medium()),Color(1,1,1,0.92*on),U.medium(),edge,w)

func stats(card:Dictionary,x:float,y:float,on:=1.0,gap:=36):
	for i in 4:
		U.text(self,x,y+i*gap+11,R.STAT_NAMES[i],16,Color(PALE,on),U.bold())
		U.pips(self,x+122,y+i*gap,card.pips[i]*arrive(0.1+0.05*i),Color(Color(card.ink).lightened(0.12),on),32,11)

func bio_side(k:float):
	var card:=R.card(cursor[0])
	var x:=842.0+(1.0-k)*80
	U.scrim(self,Rect2(700,0,580,512),Color(NIGHT,0),Color(NIGHT,0.88*k))
	U.text(self,x,122,"THE FIGHTER",17,GOLD,U.wide())
	U.paragraph(self,x,160,382,card.bio,23)
	var about:Array=Edges.LIST[card.edge]
	for i in 2:
		U.slab(self,Rect2(x,292+i*28,14,4),GOLD,0.4)
		var said:String=about[0]+": "+about[1] if i==0 else "Beat it: "+about[2]
		U.text(self,x+24,300+i*28,said,U.fit(said,372,17,U.medium()),Color(1,1,1,0.92),U.medium())
	var next:int=mini(scene.circuit.cleared,5)
	U.text(self,x,370,"NEXT OPPONENT" if scene.circuit.cleared<6 else "CITY CHAMPION",17,GOLD,U.wide())
	U.title(self,x,424,C.NAMES[next],54)
	U.text(self,x,452,"Chapter %d   /   %s"%[next+1,C.PLACE[next]],18,PALE)

func draw_arena():
	var k:=arrive()
	var at:int=scene.circuit.arena
	U.veil(self,Rect2(0,0,1280,130),Color(NIGHT,0.85),Color(NIGHT,0))
	U.veil(self,Rect2(0,430,1280,150),Color(NIGHT,0),Color(NIGHT,0.9))
	draw_rect(Rect2(0,580,1280,220),Color(NIGHT,0.9))
	var far:=online()
	var mine:bool=not far or net.creator()
	U.text(self,56,50,"CHOOSE THE ARENA" if mine else net.who(0)+" CHOOSES THE ARENA",19,GOLD,U.wide())
	if far:
		U.text(self,56,84,cursor_names(),24,Color.WHITE,U.display())
		U.text(self,820,50,"RULES",16,PALE,U.wide(),HORIZONTAL_ALIGNMENT_RIGHT,404)
		U.text(self,820,84,E.RULES[rules],30,Color.WHITE,U.display(),HORIZONTAL_ALIGNMENT_RIGHT,404)
		U.text(self,820,110,E.FEEL[scene.circuit.feel]+" PACE",18,GOLD,U.wide(),HORIZONTAL_ALIGNMENT_RIGHT,404)
		if mine: spot(Rect2(940,24,300,66),net.move.bind(Vector2i(0,1)))
		say_notice()
	U.title(self,54-(1.0-k)*60,520,V.NAMES[at],88,Color(1,1,1,k))
	var line:String=V.LINES[at]
	for i in 2:
		if R.card(cursor[i]).house==at: line=R.card(cursor[i]).name.capitalize()+"'s home ring. "+line
	if far and bare: line="Bare knuckle is fought in the street, wherever you pick."
	U.text(self,58,556,line,22,Color(PALE,k))
	# As many as there are, side by side.
	var step:=1176.0/V.NAMES.size()
	var wide:=step-8
	for i in V.NAMES.size():
		var r:=Rect2(56+i*step,592+(1.0-arrive(0.02*i))*30,wide,104)
		var here:=i==at
		if views: draw_texture_rect_region(views,r,Rect2((i%4)*320+160-120*wide/104,(i/4)*240,240*wide/104,240) if wide/104<1.33 else Rect2((i%4)*320,(i/4)*240,320,240),Color.WHITE if here else Color(0.62,0.62,0.62))
		else: U.veil(self,r,Color(V.LOOKS[i][5]).darkened(0.5),Color(V.LOOKS[i][0][0]))
		U.veil(self,Rect2(r.position+Vector2(0,60),Vector2(wide,44)),Color(0,0,0,0),Color(0,0,0,0.9))
		U.text(self,r.position.x,r.end.y-9,V.NAMES[i],U.fit(V.NAMES[i],wide-10,17,U.display()),Color.WHITE,U.display(),HORIZONTAL_ALIGNMENT_CENTER,wide)
		if here: draw_rect(r.grow(2+3*pulse),GOLD,false,4)
		if spin>0.0 and i==spin_at:
			draw_rect(r.grow(3),Color.WHITE,false,4.5)
			U.text(self,r.position.x,r.position.y+66,"?",56,Color(1,1,1,0.95),U.display(),HORIZONTAL_ALIGNMENT_CENTER,wide)
		spot(r,tap_arena.bind(i))
	random_button(530,"RANDOM ARENA",1218)
	if far: online_footer(([["move","Arena, rules and pace"],["ok","Ring the bell"]] if mine else [])+[["back","Main menu" if net.watching() else "Change fighter"]])
	else: footer([["move","Choose"],["ok","Ring the bell"],["alt","Random"],["back","Back"]])

func cursor_names() -> String:
	return R.card(cursor[0]).name+"  VS  "+R.card(cursor[1]).name

func draw_story():
	var c=scene.circuit
	var k:=arrive()
	var shift:=(1.0-k)*-60
	var hero:Dictionary=R.card(c.hero)
	var accent:=Color(C.INK[chapter]).lightened(0.2)
	U.scrim(self,Rect2(0,0,560,800),Color(NIGHT,0.95),Color(NIGHT,0.9))
	U.scrim(self,Rect2(560,0,300,800),Color(NIGHT,0.9),Color(NIGHT,0))
	heading(56+shift,142,"STORY","LAST BELL",70)
	for i in 6:
		var r:=Rect2(56+i*98,166,90,62)
		var open_now:bool=i<=c.cleared
		U.veil(self,r,Color(C.INK[i]).darkened(0.45 if open_now else 0.85),Color(C.INK[i]).darkened(0.82 if open_now else 0.93))
		if open_now: portrait(i+1,r,false,Color.WHITE if i==chapter else Color(0.6,0.6,0.6))
		else: U.text(self,r.position.x,r.position.y+38,str(i+1),22,Color(1,1,1,0.35),U.display(),HORIZONTAL_ALIGNMENT_CENTER,90)
		if i<c.cleared:
			draw_rect(Rect2(r.position,Vector2(38,16)),GOLD)
			U.text(self,r.position.x,r.position.y+13,"WON",12,NIGHT,U.bold(),HORIZONTAL_ALIGNMENT_CENTER,38)
		if i==chapter: draw_rect(r.grow(2),GOLD,false,3.5)
		if open_now: spot(r,story.bind(i))
	U.text(self,58,272,"CHAPTER %d   /   %s"%[chapter+1,C.PLACE[chapter]],18,GOLD,U.wide())
	U.title(self,55+shift,328,C.TITLE[chapter].to_upper(),56,Color(1,1,1,k),570)
	U.paragraph(self,58,370,560,C.STORY[chapter].replace("Brass",hero.name.capitalize()),23)
	draw_rect(Rect2(58,536,560,1),Color(1,1,1,0.16))
	U.text(self,58,566,"FROM YOUR CORNER",16,accent,U.wide())
	U.paragraph(self,58,594,560,C.TIP[chapter],21,PALE,2)
	U.text(self,58,664,("BONUS EARNED   /   " if c.badges&(1<<chapter) else "WIN BONUS   /   ")+C.GOAL[chapter],19,GOLD,U.bold())
	var go:=Rect2(56,682,330,46)
	U.slab_fade(self,go,GOLD,U.HOT,0.3)
	U.text(self,82,715,"FIGHT "+C.NAMES[chapter],29,NIGHT,U.display())
	spot(go,advance_page)
	U.veil(self,Rect2(0,480,1280,320),Color(NIGHT,0),Color(NIGHT,0.9))
	U.title(self,764,664,C.NAMES[chapter],86,Color(1,1,1,k),460,HORIZONTAL_ALIGNMENT_RIGHT)
	U.text(self,764,694,C.FULL[chapter]+"   /   "+C.STYLE[chapter],19,accent,U.bold(),HORIZONTAL_ALIGNMENT_RIGHT,458)
	U.text(self,764,52,"YOU ARE "+hero.name,19,U.BLUE,U.wide(),HORIZONTAL_ALIGNMENT_RIGHT,458)
	footer([["ok","Fight"],["move","Chapter"],["back","Change fighter"]])

func draw_result():
	var c=scene.circuit
	var id:int=c.rival
	var win:bool=c.result==1
	var story_win:bool=c.chapter>=0 and win
	var k:=arrive()
	draw_rect(Rect2(0,0,1280,800),Color(NIGHT,0.9*k))
	var best:=-1 if c.result==0 else (0 if win else 1)
	if best>=0:
		var ink:=Color(R.card(scene.who[best]).ink)
		U.scrim(self,Rect2(700,0,580,800),Color(ink,0),Color(ink,0.2*k))
		portrait(scene.who[best],Rect2(842+(1.0-k)*90,22,400,433),false,Color(1,1,1,k))
		U.veil(self,Rect2(700,340,580,116),Color(NIGHT,0),Color(NIGHT,0.95*k))
	heading(56-(1.0-k)*60,170,"OFFICIAL RESULT","DRAW" if best<0 else scene.corner_name(best)+" WINS",92,760)
	var finish:String="KNOCKOUT" if c.knockout else "DECISION"
	if scene.bare: finish=scene.a.finish if win else scene.b.finish
	elif not c.knockout: finish+="   %d – %d"%scene.cards
	U.text(self,60,206,finish+"   /   "+C.clock(c.elapsed)+"   /   "+("BARE KNUCKLE" if scene.bare else V.NAMES[maxi(0,scene.venue.id)]),21,GOLD,U.bold())
	U.text(self,60,262,scene.corner_name(0),27,U.BLUE,U.display())
	U.text(self,460,262,scene.corner_name(1),27,U.RED,U.display(),HORIZONTAL_ALIGNMENT_RIGHT,220)
	for i in 10:
		var y:=300+i*41
		var stat:String=["Thrown","Accuracy"][i] if i<2 else C.STAT[i-2]
		var v:=[0.0,0.0]
		for side in 2: v[side]=c.thrown[side] if i==0 else (100.0*c.stats[side][0]/maxi(1,c.thrown[side]) if i==1 else float(c.stats[side][i-2]))
		var most:=maxf(1,maxf(v[0],v[1]))
		var grow:=arrive(0.15+0.03*i)
		for side in 2:
			var w:float=190.0*v[side]/most*grow
			U.slab(self,Rect2(178+(190-w) if side==0 else 372.0,y+7,w,6),Color(U.BLUE if side==0 else U.RED,0.95 if v[side]>=v[1-side] else 0.42),0.4)
			U.text(self,60 if side==0 else 560,y+15,"%d%s"%[roundi(v[side]),"%" if i==1 else ""],25,Color(1,1,1,1.0 if v[side]>=v[1-side] else 0.6),U.bold(),HORIZONTAL_ALIGNMENT_LEFT if side==0 else HORIZONTAL_ALIGNMENT_RIGHT,120)
		U.text(self,170,y,stat.to_upper(),15,PALE,U.wide(),HORIZONTAL_ALIGNMENT_CENTER,400)
	var title:String="LAST BELL   /   CHAPTER %d"%(id+1) if c.chapter>=0 else "FROM YOUR CORNER"
	if story_win and id==5: title="CITY CHAMPION   /   THE END"
	U.text(self,760,478,title,18,GOLD,U.wide())
	var blurb:String=C.AFTER[id] if story_win else C.TIP[id]
	if net.kept and net.watching(): blurb="%s. Stay where you are for the next one."%net.tally()
	elif net.kept: blurb="%s. Same fighters or new ones, the next round of picks is one button away."%net.tally()
	elif scene.mode==2: blurb="Swap corners for a rematch, or go back to the menu to change fighters."
	elif win and c.chapter<0: blurb="Your win is on the record. Run it back or pick somebody new."
	U.paragraph(self,760,512,464,blurb,22)
	if not c.fresh.is_empty():
		var t:Dictionary=preload("trophies.gd").about(c.fresh[-1])
		var said:="TROPHY   /   "+String(t.name).to_upper() if c.fresh.size()==1 else "%d TROPHIES WON"%c.fresh.size()
		var gifts:Array=c.fresh.map(func(id): return preload("trophies.gd").about(id).get("gives","")).filter(func(g): return g!="")
		if not gifts.is_empty(): said+="   /   IN THE LOCKER: "+", ".join(gifts).to_upper()
		U.text(self,760,622,said,U.fit(said,464,19,U.bold()),GOLD,U.bold())
	if c.chapter>=0: U.text(self,760,650,("BONUS EARNED   /   " if c.medal else "BONUS MISSED   /   ")+C.GOAL[id],19,GOLD if c.medal else PALE,U.bold())
	elif not scene.bare and not scene.round_scores.is_empty():
		var line:=""
		for n in scene.round_scores.size(): line+="R%d  %d–%d       "%[n+1,scene.round_scores[n][0],scene.round_scores[n][1]]
		U.text(self,760,650,line,19,PALE,U.bold())
	var next:="NEXT FIGHT" if net.kept else "REMATCH"
	if story_win: next="FIGHT RECORD" if id==5 else "NEXT CHAPTER"
	var go:=Rect2(758,672,330,46)
	U.slab_fade(self,go,GOLD,U.HOT,0.3)
	U.text(self,784,705,next,29,NIGHT,U.display())
	spot(go,advance_page)
	if net.kept: online_footer([["ok","Next fight"]])
	else: footer([["ok",next.capitalize()]]+([["share","Rematch"]] if next!="REMATCH" else [])+[["back","Main menu"]])

func draw_record():
	var c=scene.circuit
	draw_rect(Rect2(0,0,1280,800),Color(NIGHT,0.93))
	heading(56,158,R.card(c.hero).name,"FIGHT RECORD",84)
	var numbers:=[c.wins,c.losses,c.draws,c.kos,c.lifetime_hits,C.clock(c.fastest) if c.fastest else "—"]
	for i in 6:
		var x:=56+i*196
		var k:=arrive(0.04*i)
		U.slab_fade(self,Rect2(x,194,176,104),Color(U.PANEL,k),Color(U.PANEL.lightened(0.05),k),0.12)
		U.title(self,x+22,262,str(numbers[i]),62,Color(1,1,1,k),150)
		U.text(self,x+20,288,["WINS","LOSSES","DRAWS","KNOCKOUTS","HITS","FASTEST KO"][i],15,Color(GOLD,k),U.wide())
	U.text(self,820,120,"TROPHIES   %d OF %d"%[c.trophies.size(),preload("trophies.gd").list().size()],21,GOLD,U.wide(),HORIZONTAL_ALIGNMENT_RIGHT,404)
	U.text(self,58,356,"LAST BELL   /   %d OF 6 WON"%c.cleared,21,GOLD,U.wide())
	if c.cleared==6: U.text(self,820,358,"CITY CHAMPION",30,GOLD,U.display(),HORIZONTAL_ALIGNMENT_RIGHT,404)
	for i in 6:
		var y:=396+i*50
		var won:bool=i<c.cleared
		draw_rect(Rect2(56,y-24,1168,42),Color(1,1,1,0.055 if i%2==0 else 0.02))
		draw_rect(Rect2(56,y-24,5,42),Color(C.INK[i]))
		U.text(self,82,y+6,C.NAMES[i],26,Color.WHITE,U.display())
		U.text(self,270,y+5,C.TITLE[i],21,PALE)
		U.text(self,560,y+5,"WON" if won else ("NEXT" if i==c.cleared else "LOCKED"),19,GOLD if won else PALE,U.bold())
		U.text(self,720,y+5,("BONUS EARNED   /   " if c.badges&(1<<i) else "BONUS   /   ")+C.GOAL[i],19,GOLD if c.badges&(1<<i) else U.DIM)
	U.text(self,820,775,"Solo bouts only. Times use the fight clock.",16,U.DIM,U.medium(),HORIZONTAL_ALIGNMENT_RIGHT,404)
	footer([["ok","Main menu"]])

func controls():
	var power:="L2" if scene.left_power else "R2"
	var push:="R2" if scene.left_power else "L2"
	draw_rect(Rect2(0,0,1280,800),Color(NIGHT,0.96))
	heading(56,112,"RINGSIDE","CONTROLS",60)
	U.text(self,620,70,power+"  POWER      "+push+"  PUSH",22,GOLD,U.bold(),HORIZONTAL_ALIGNMENT_RIGHT,604)
	U.text(self,620,96,"Left or right swaps the triggers",17,PALE,U.medium(),HORIZONTAL_ALIGNMENT_RIGHT,604)
	spot(Rect2(900,40,330,64),swap_triggers)
	var cols:=[68,330,760,1000]
	for i in 4: U.text(self,cols[i],150,["ACTION","CONTROLLER","KEYBOARD","RED ON THE NUMPAD"][i],15,GOLD,U.wide())
	for i in ROWS.size():
		var y:=182+i*33
		if i%2==0: draw_rect(Rect2(56,y-23,1168,32),Color(1,1,1,0.055))
		for j in 4:
			var item:String=ROWS[i][j]
			if j==1 and i==4: item=item%[power,power]
			if j==1 and i==13: item=item%push
			U.text(self,cols[j],y,item,20,Color.WHITE if j<2 else PALE,U.bold() if j==0 else U.medium())
	U.text(self,58,706,"R1 blocks.   R1 + right stick up:   %s   (change it in Settings).   Face buttons punch from guard."%("HIGH GUARD" if scene.circuit.high_up else "STRAIGHT") if E.FIRST else "While holding R1, punch with the right stick or face buttons. Release R1 between shots to reset your block.",19,GOLD)
	U.text(self,58,734,"One controller plays Red in Versus, two play both corners. On Xbox use LB / RB for L1 / R1 and LT / RT for L2 / R2.",18,PALE)
	spot(Rect2(0,740,400,60),choose)
	footer([["back","Back"]])
