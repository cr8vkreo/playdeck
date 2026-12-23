extends Control

const E=preload("edition.gd")
const GOLD = Color("ffbc54") if E.FIRST else Color("65ede4")
var rules:=0
var slide:=0.0
var slide_tween:Tween
const PALE = Color("acbdd1")
const NIGHT = Color("1d1110") if E.FIRST else Color("090e16")
const ROWS = [
	["Move / quick step","Left stick / flick or double tap","WASD / double tap","Arrows / double tap"],
	["Step jab","Tap twice toward or away + Cross","A or D twice + J","Left or right twice + 1"],
	["Straight / hook","Cross, Triangle / Square, Circle","J, K / U, I","1, 2 / 4, 5"],
	["Uppercuts","Square + Cross / Triangle + Circle","N / M","7 / 8"],
	["Power / feint","Hold %s + punch / tap %s alone","Hold / tap Ctrl","Hold / tap +"],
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
const C=preload("circuit.gd")
const R=preload("roster.gd")
# Roster page: which bout it leads to, whose pick is active and the cursors.
var roster_mode:=0
var roster_side:=0
var cursor:=[0,1]
var page:=""
const LEAVE := "BACK TO CR8V GAMES"
var chapter:=0
var guide=preload("stick_guide.gd").new()
var scene
var choice := 1
var bare := false
var help := false
var notice := ""
var sparring := 0            # open sparring or the defense drill
var stick_ready := true
var bold := FontVariation.new()
var poster := FontVariation.new()

func _ready():
	scene=get_parent().get_parent()
	add_child(guide)
	mouse_filter=MOUSE_FILTER_IGNORE
	bold.base_font=ThemeDB.fallback_font
	bold.variation_embolden=0.62
	poster.base_font=ThemeDB.fallback_font
	poster.variation_embolden=1.25
	poster.variation_transform=Transform2D(Vector2(0.88,0),Vector2(0.13,1),Vector2.ZERO)

func open(in_game:bool):
	page=""
	scene.paused=in_game
	scene.overlay.hide()
	choice=0 if in_game else 1
	help=false
	notice=""
	show()
	queue_redraw()

func resume():
	scene.reset_sticks()
	scene.paused=false
	notice=""
	hide()
	scene.overlay.show()
	scene.overlay.queue_redraw()

func items() -> Array:
	var pace:="PACE    %d%%"%scene.circuit.speed
	var tune:="MUSIC    "+("ON" if scene.circuit.music else "OFF")
	var picture:String="PICTURE    "+scene.perf.label()
	if scene.paused: return ["RESUME","RESTART","CONTROLS","MAIN MENU",pace,"PUNCH CONTROL",tune,picture]+(["MESSAGES",LEAVE] if scene.launcher else [])
	return [E.RULES[rules],"PLAYER VS CPU","PLAYER VS PLAYER","LAST BELL    /    STORY","SPARRING    "+["OPEN","DEFENSE DRILL"][sparring],pace,"FIGHT RECORD","CONTROLS","PUNCH CONTROL",tune,picture]+([LEAVE] if scene.launcher else [])

# The rows close up a little when the launcher adds its own.
func gap() -> int:
	return 49 if items().size()<11 else (45 if items().size()<12 else 42)

func change_rules(delta:=1):
	rules=posmod(rules+delta,3)
	bare=rules!=0
	scene.bare=bare
	scene.set_intensity(scene.intensity)
	for f in [scene.a,scene.b]: f.bare=bare
	scene.fx.play_clip("guard",-21,1.38)
	queue_redraw()

func choose():
	if help:
		help=false
	elif scene.paused:
		match choice:
			0: resume()
			1: scene.reset()
			2: help=true
			3: scene.main_menu()
			4: adjust(1)
			5: guide.open()
			6: toggle_music()
			7: scene.perf.cycle()
			8: scene.launcher.messages.call()
			9: scene.launcher.home.call()
	else:
		match choice:
			0: change_rules()
			1: roster(0)
			2: roster(2)
			3: story(mini(scene.circuit.cleared,5))
			4: scene.start_match([1,scene.DRILL][sparring],false)
			5: adjust(1)
			6: page="record"
			7: help=true
			8: guide.open()
			9: toggle_music()
			10: scene.perf.cycle()
			11: scene.launcher.home.call()
	queue_redraw()

func toggle_music():
	scene.circuit.music=1-scene.circuit.music
	scene.circuit.store_record()
	scene.fx.set_music(true)

func roster(which:int):
	page="roster"
	roster_mode=which
	roster_side=0
	cursor=scene.circuit.picks.duplicate()
	for i in 2:
		if R.locked(cursor[i],scene.circuit): cursor[i]=i
	scene.circuit.picks=cursor.duplicate()
	scene.dress_roster()
	scene.fx.play_clip("guard",-20,1.2)
	queue_redraw()

func roster_move(delta:int):
	var old:int=cursor[roster_side]
	cursor[roster_side]=R.step(old,delta,scene.circuit)
	if slide_tween: slide_tween.kill()
	slide=clampf(slide+posmod(cursor[roster_side]-old+7,R.COUNT)-7,-2,2)
	slide_tween=create_tween()
	slide_tween.tween_method(scroll_strip,slide,0.0,0.29).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	scene.circuit.picks=cursor.duplicate()
	scene.dress_roster()
	scene.fx.play_clip("tap" if scene.fx.has_clip("tap") else "tick",-12,1.0)
	queue_redraw()

func scroll_strip(v:float):
	slide=v
	queue_redraw()

func roster_confirm():
	scene.fx.play_clip("pick_rec" if scene.fx.has_clip("pick_rec") else "pick",-10,1.0)
	if roster_side==0:
		roster_side=1
		queue_redraw()
		return
	scene.circuit.picks=cursor.duplicate()
	scene.circuit.selected=R.rival(cursor[1])
	scene.circuit.store_record()
	scene.fx.bell(1)
	scene.start_match(roster_mode,bare)

func roster_back():
	if roster_side==1:
		roster_side=0
		queue_redraw()
	else: scene.main_menu()

func story(id:int):
	page="story"
	chapter=id
	scene.paused=false
	scene.bare=false
	for f in [scene.a,scene.b]:
		f.bare=false
		f.position.x=-0.88 if f==scene.a else 0.49
	scene.dress(id)
	scene.present()
	queue_redraw()

func scorecard():
	scene.circuit.finalize(scene)
	scene.replay.skip()
	scene.paused=true
	scene.overlay.hide()
	help=false
	page="result"
	show()
	queue_redraw()

func advance_page():
	var c=scene.circuit
	match page:
		"record": scene.main_menu()
		"story": scene.start_match(0,false,chapter)
		"roster": roster_confirm()
		"result":
			if c.chapter>=0 and c.result==1:
				var next:int=c.chapter+1
				scene.main_menu()
				if next<6: story(next)
				else: page="record"
			else: scene.reset()
	queue_redraw()

func adjust(delta:int):
	var c=scene.circuit
	if page=="story":
		story(posmod(chapter+delta,mini(6,c.cleared+1)))
		return
	if page=="roster":
		roster_move(delta)
		return
	if page!="": return
	if choice==(7 if scene.paused else 10):
		scene.perf.set_quality(posmod(scene.perf.quality+delta,3))
		queue_redraw()
		return
	if not scene.paused and choice==4:
		sparring=1-sparring
		scene.fx.play_clip("shoe",-18,1.2)
		queue_redraw()
		return
	if (scene.paused and choice==4) or (not scene.paused and choice==5):
		c.speed=C.SPEEDS[posmod(C.SPEEDS.find(c.speed)+delta,4)]
		for f in [scene.a,scene.b]:
			f.jab_delay=5 if c.speed<=75 else (2 if c.speed<100 else 0)
	elif not scene.paused:
		change_rules(delta)
		return
	else: return
	c.store_record()
	scene.fx.play_clip("shoe",-18,1.2)
	queue_redraw()

func navigate(delta:int):
	choice=posmod(choice+delta,items().size())
	scene.fx.play_clip("tap" if scene.fx.has_clip("tap") else "tick",-14,1.0)
	queue_redraw()

func switch_triggers():
	scene.left_power=not scene.left_power
	scene.reset_sticks()
	queue_redraw()

func handle(e):
	if guide.visible:
		guide.handle(e)
		return
	if e is InputEventMouseMotion or e is InputEventMouseButton:
		var click:bool = e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT
		if page!="":
			if click:
				if e.position.y<100 and e.position.x>970: scene.main_menu()
				elif page=="roster" and e.position.y>=612 and e.position.y<=716:
					var tile:=posmod(cursor[roster_side]+floori((e.position.x-RX)/RW-slide)-3,R.COUNT)
					if not R.locked(tile,scene.circuit):
						if tile==cursor[roster_side]: roster_confirm()
						else:
							cursor[roster_side]=tile
							roster_move(0)
				elif page=="story" and e.position.y<195 and e.position.x<685:
					var id:=clampi(int((e.position.x-53)/102),0,5)
					if id<=scene.circuit.cleared: story(id)
				elif e.position.y>635: advance_page()
			return
		if help:
			if click and e.position.y>670 and e.position.y<716: toggle_up()
			elif click and Rect2(415,25,462,65).has_point(e.position): switch_triggers()
			elif click: choose()
			return
		for i in items().size():
			if Rect2(54,187+i*gap(),448,gap()-5).has_point(e.position):
				choice=i
				queue_redraw()
				if click:
					if e.position.x<110 and choice in ([4,7] if scene.paused else [0,4,5,10]): adjust(-1)
					elif e.position.x>445 and not scene.paused and choice==4: adjust(1)
					else: choose()
		return
	if e is InputEventJoypadMotion:
		if page=="roster" and e.axis==JOY_AXIS_LEFT_X:
			if absf(e.axis_value)<0.35: stick_ready=true
			elif stick_ready and absf(e.axis_value)>0.69:
				stick_ready=false
				roster_move(signi(roundi(e.axis_value)))
			return
		if e.axis!=JOY_AXIS_LEFT_Y or help or page!="": return
		if absf(e.axis_value)<0.35: stick_ready=true
		elif stick_ready and absf(e.axis_value)>0.69:
			stick_ready=false
			navigate(signi(roundi(e.axis_value)))
		return
	if not e.is_pressed() or (e is InputEventKey and e.echo): return
	var key:int=e.keycode if e is InputEventKey else -1
	var button:int=e.button_index if e is InputEventJoypadButton else -1
	if page=="roster" and (key in [KEY_ESCAPE,KEY_BACKSPACE] or button in [JOY_BUTTON_B,JOY_BUTTON_START]):
		roster_back()
		return
	if page!="":
		if key==KEY_ESCAPE or button in [JOY_BUTTON_B,JOY_BUTTON_START]: scene.main_menu()
		elif key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE] or button==JOY_BUTTON_A: advance_page()
		elif key in [KEY_LEFT,KEY_A] or button==JOY_BUTTON_DPAD_LEFT: adjust(-1)
		elif key in [KEY_RIGHT,KEY_D] or button==JOY_BUTTON_DPAD_RIGHT: adjust(1)
		elif page=="result" and (key==KEY_R or button==JOY_BUTTON_BACK): scene.reset()
		return
	if help and (key==KEY_H or button==JOY_BUTTON_Y):
		toggle_up()
		return
	if help and (key in [KEY_LEFT,KEY_RIGHT] or button in [JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT]):
		switch_triggers()
		return
	if key==KEY_ESCAPE or button in [JOY_BUTTON_B,JOY_BUTTON_START]:
		if help: choose()
		elif scene.paused: resume()
		return
	if key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE] or button==JOY_BUTTON_A:
		choose()
	elif not help:
		if key in [KEY_UP,KEY_W] or button==JOY_BUTTON_DPAD_UP: navigate(-1)
		if key in [KEY_DOWN,KEY_S] or button==JOY_BUTTON_DPAD_DOWN: navigate(1)
		if key in [KEY_LEFT,KEY_A] or button==JOY_BUTTON_DPAD_LEFT: adjust(-1)
		if key in [KEY_RIGHT,KEY_D] or button==JOY_BUTTON_DPAD_RIGHT: adjust(1)

func label(x,y,value,size_px,color=Color.WHITE,font=ThemeDB.fallback_font):
	draw_string(font,Vector2(x,y),value,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px,color)

func toggle_up():
	if not E.FIRST: return
	scene.circuit.high_up=1-scene.circuit.high_up
	scene.circuit.store_record()
	scene.reset_sticks()
	queue_redraw()

func controls():
	var power:="L2" if scene.left_power else "R2"
	var push:="R2" if scene.left_power else "L2"
	draw_rect(Rect2(0,0,1280,800),Color("070f1dfc"))
	label(58,77,"CONTROLS",51,Color.WHITE,poster)
	draw_rect(Rect2(415,25,462,65),Color("233249"))
	draw_string(bold,Vector2(415,55),"<     "+power+" POWER    /    "+push+" PUSH     >",HORIZONTAL_ALIGNMENT_CENTER,462,20,GOLD)
	draw_string(bold,Vector2(415,78),"D-pad left or right to swap triggers",HORIZONTAL_ALIGNMENT_CENTER,462,14,PALE)
	label(952,65,"CIRCLE   /   ESC     BACK",17,GOLD,bold)
	var cols:=[68,323,750,995]
	for i in 4: label(cols[i],128,["ACTION","PLAYSTATION","KEYBOARD","RED NUMPAD"][i],16,GOLD,bold)
	for i in ROWS.size():
		var y:=166+i*37
		if i%2==0: draw_rect(Rect2(55,y-26,1170,36),Color("172438"))
		for j in 4:
			var item:String=ROWS[i][j]
			if j==1 and i==4: item=item%[power,power]
			if j==1 and i==11: item=item%push
			label(cols[j],y,item,17,Color.WHITE if j<2 else PALE)
	label(68,699,"R1 alone blocks.    R1 + right stick up     <   %s   >       Triangle / H to change     •     Face buttons punch from guard."%("HIGH GUARD" if scene.circuit.high_up else "STRAIGHT") if E.FIRST else "While holding R1, punch with the right stick or face buttons. Release R1 between shots to reset your block.",17,GOLD)
	label(68,732,"One pad controls Red in local play. Two pads control Blue and Red. On Xbox, use LB / RB for L1 / R1 and LT / RT for L2 / R2.",16,PALE)
	label(68,764,"R1 + right stick down-left or down-right covers one side of the body. Lean with L1 and the left stick." if E.FIRST else "A fresh block takes less stamina. Slip or roll a punch at the last moment for a counter window.",16,PALE)

func paragraph(x:int,y:int,w:int,copy:String,sz:=21,ink:=Color.WHITE):
	var line:=""
	for word in copy.split(" "):
		var longer:=word if line=="" else line+" "+word
		if ThemeDB.fallback_font.get_string_size(longer,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x>w:
			label(x,y,line,sz,ink)
			y+=sz+9
			line=word
		else: line=longer
	label(x,y,line,sz,ink)

func action(x:int,y:int,w:int,caption:String):
	draw_rect(Rect2(x,y,w,60),GOLD)
	label(x+21,y+39,caption,21,NIGHT,bold)
	label(x+w-40,y+39,">",23,NIGHT,bold)

func brand(x:int,y:int,caption:String):
	for i in 3:
		var xx:=x+7+15*i
		draw_colored_polygon(PackedVector2Array([Vector2(xx,y-21),Vector2(xx+10,y-21),Vector2(xx+3,y),Vector2(xx-7,y)]),GOLD)
	label(x+63,y-2,caption,16,PALE,bold)

func story_card():
	var c=scene.circuit
	var accent:=Color(C.INK[chapter]).lightened(0.22)
	draw_colored_polygon(PackedVector2Array([Vector2(0,0),Vector2(730,0),Vector2(670,800),Vector2(0,800)]),NIGHT)
	brand(54,59,"R I N G S I D E     /     S T O R Y")
	label(49,132,"LAST BELL",65,Color.WHITE,poster)
	for i in 6:
		var x:=54+102*i
		var active:=chapter==i
		var unlocked:bool=i<=c.cleared
		draw_rect(Rect2(x,151,92,41),GOLD if active else Color("1a2a40"))
		label(x+13,179,"%02d"%[i+1] if unlocked else "—",18,NIGHT if active else PALE,bold)
		if i<c.cleared: label(x+56,179,"★" if c.badges&(1<<i) else "✓",18,NIGHT if active else GOLD)
	label(54,244,"CHAPTER %02d     /     "%[chapter+1]+C.PLACE[chapter],17,GOLD,bold)
	label(51,302,C.TITLE[chapter].to_upper(),42,Color.WHITE,poster)
	paragraph(55,347,590,C.STORY[chapter],21)
	draw_line(Vector2(55,500),Vector2(644,500),Color("354054"),1)
	label(55,537,"FROM YOUR CORNER",16,accent,bold)
	paragraph(55,573,585,C.TIP[chapter],20,PALE)
	label(55,648,("BONUS EARNED     /     " if c.badges&(1<<chapter) else "WIN BONUS     /     ")+C.GOAL[chapter].to_upper(),17,GOLD,bold)
	action(55,674,578,"CROSS  /  ENTER      FIGHT "+C.NAMES[chapter])
	label(56,769,"Left / Right     Revisit unlocked chapters",16,PALE)
	draw_rect(Rect2(739,578,493,156),Color("08101cee"))
	draw_rect(Rect2(739,578,6,156),accent)
	label(765,618,C.FULL[chapter],18,accent,bold)
	label(761,680,C.NAMES[chapter],58,Color.WHITE,poster)
	label(765,713,C.STYLE[chapter]+"    /    Boxing",18,PALE)

func score_sheet():
	var c=scene.circuit
	var id:int=c.rival
	var win:bool=c.result==1
	var story_win:bool=c.chapter>=0 and win
	var head:String="DRAW" if c.result==0 else (scene.corner_name(0)+" WINS" if win else scene.corner_name(1)+" WINS")
	draw_rect(Rect2(0,0,1280,800),Color("050c17e8"))
	brand(58,65,"O F F I C I A L     /     S C O R E C A R D")
	label(52,159,head,76,Color.WHITE,poster)
	var finish:String="KNOCKOUT" if c.knockout else "DECISION"
	if scene.bare: finish=scene.a.finish if win else scene.b.finish
	elif not c.knockout: finish+="    %d – %d"%scene.cards
	label(57,203,finish+"     /     "+C.clock(c.elapsed)+"     /     "+("BARE KNUCKLE" if scene.bare else "BOXING"),18,GOLD,bold)
	draw_rect(Rect2(54,239,625,470),Color("101d30"))
	label(82,285,scene.corner_name(0),22,Color("61b9ff"),bold)
	draw_string(bold,Vector2(464,285),scene.corner_name(1),HORIZONTAL_ALIGNMENT_RIGHT,182,22,Color(C.INK[id]).lightened(0.32))
	for i in 10:
		var y:=328+i*38
		if i%2==0: draw_rect(Rect2(67,y-25,598,35),Color("1a293e"))
		var stat:String=["Thrown","Accuracy"][i] if i<2 else C.STAT[i-2]
		draw_string(bold,Vector2(193,y),stat.to_upper(),HORIZONTAL_ALIGNMENT_CENTER,346,16,PALE)
		for side in 2:
			var total:int=c.thrown[side]
			var val:=str(total)
			if i==1: val=str(roundi(100.0*c.stats[side][0]/maxi(1,total)))+"%"
			elif i>1: val=str(c.stats[side][i-2])
			draw_string(bold,Vector2(81+side*442,y),val,HORIZONTAL_ALIGNMENT_RIGHT if side else HORIZONTAL_ALIGNMENT_LEFT,122,19,Color.WHITE)
	var title:String="LAST BELL    /    CHAPTER %02d"%(id+1) if c.chapter>=0 else "FROM YOUR CORNER"
	if story_win and id==5: title="CITY CHAMPION    /    THE END"
	label(734,273,title,19,GOLD,bold)
	var blurb:String=C.AFTER[id] if story_win else C.TIP[id]
	if scene.mode==2: blurb="Swap corners for a rematch or return to the menu to change the rules."
	elif win and c.chapter<0: blurb="Your win is on the record. Choose another rival in the main menu or head back into the ring."
	paragraph(734,328,464,blurb,23)
	if not scene.bare and not scene.round_scores.is_empty():
		var line:=""
		for n in scene.round_scores.size(): line+="R%d  %d–%d      "%[n+1,scene.round_scores[n][0],scene.round_scores[n][1]]
		label(734,468,line,17,GOLD,bold)
	if c.chapter>=0:
		label(734,528,"BONUS EARNED" if c.medal else "OPTIONAL BONUS",17,GOLD,bold)
		label(734,562,C.GOAL[id],21,PALE)
	var next:="REMATCH"
	if story_win: next="FIGHT RECORD" if id==5 else "NEXT CHAPTER"
	action(734,649,466,"CROSS  /  ENTER     "+next)
	label(734,751,"Share / R     Rematch",16,PALE)

const RX := 54
const RW := 168

func pips(x:int,y:int,value:int,ink:Color):
	for k in 5:
		draw_rect(Rect2(x+k*34,y,28,9),ink if k<value else Color("26354b"))

func fighter_card(side:int,x:int):
	var index:int=cursor[side]
	var ink:=Color(R.INK[index])
	var active:=roster_side==side
	var ready:=side<roster_side
	var corner:=Color("5fb6ff") if side==0 else Color("ff5f58")
	draw_rect(Rect2(x,128,372,452),Color("08111fe8"))
	draw_rect(Rect2(x,128,372,6),corner)
	if active: draw_rect(Rect2(x,128,372,452),GOLD,false,3)
	var who:="P1" if side==0 else ("P2" if roster_mode==2 else "CPU")
	label(x+24,170,("BLUE" if side==0 else "RED")+" CORNER     /     "+who,15,corner,bold)
	label(x+20,236,R.NAMES[index],60,Color.WHITE,poster)
	label(x+24,268,R.FULL[index],17,ink.lightened(0.25),bold)
	label(x+24,300,R.STYLE[index]+"     /     "+R.HOME[index],16,PALE)
	for k in 4:
		var y:=344+k*46
		label(x+24,y,R.STAT_NAMES[k],15,PALE,bold)
		pips(x+176,y-11,R.PIPS[index][k],ink.lightened(0.1))
	var type_id:int=scene.Fighter.STYLES[index]
	label(x+24,518,scene.Fighter.GUARD_NAMES[type_id]+"    /    REFLEX  "+str(scene.Fighter.REFLEX[index])+" OF 5",14,ink.lightened(0.24),bold)
	var record:=""
	if index>0 and scene.circuit.cleared>=index: record="BEATEN IN LAST BELL"
	if record!="": label(x+24,548,record,14,GOLD,bold)
	if ready:
		draw_rect(Rect2(x+232,154,118,34),GOLD)
		draw_string(bold,Vector2(x+232,178),"READY",HORIZONTAL_ALIGNMENT_CENTER,118,18,NIGHT)
	elif active:
		draw_string(bold,Vector2(x+24,548),"CHOOSING...",HORIZONTAL_ALIGNMENT_RIGHT,324,14,GOLD)

func roster_card():
	draw_rect(Rect2(0,0,1280,96),Color("060c18f0"))
	draw_rect(Rect2(0,588,1280,212),Color("060c18f2"))
	brand(54,58,"S E L E C T     F I G H T E R")
	var rule_name:String=E.RULES[rules]
	var bout:="PLAYER VS PLAYER" if roster_mode==2 else "PLAYER VS CPU"
	label(420,57,rule_name+"     /     "+bout,18,Color.WHITE,bold)
	fighter_card(0,40)
	fighter_card(1,868)
	draw_string(poster,Vector2(540,150),"VS",HORIZONTAL_ALIGNMENT_CENTER,200,54,GOLD)
	for j in range(-2,9):
		var i:=posmod(cursor[roster_side]+j-3,R.COUNT)
		var x:=roundi(RX+(j+slide)*RW)
		var ink:=Color(R.INK[i])
		var shut:=R.locked(i,scene.circuit)
		var tile:=Rect2(x+4,622,RW-8,90)
		draw_rect(tile,Color("111c2d") if shut else ink.darkened(0.72))
		draw_rect(Rect2(x+4,622,RW-8,5),Color("2b3a50") if shut else ink)
		if shut:
			draw_string(poster,Vector2(x+4,676),"?",HORIZONTAL_ALIGNMENT_CENTER,RW-8,36,Color("4b5d77"))
			draw_string(bold,Vector2(x+4,702),"WIN LAST BELL",HORIZONTAL_ALIGNMENT_CENTER,RW-8,11,PALE)
		else:
			draw_string(poster,Vector2(x+4,672),R.NAMES[i],HORIZONTAL_ALIGNMENT_CENTER,RW-8,26,Color.WHITE)
			draw_string(bold,Vector2(x+4,700),R.STYLE[i].to_upper(),HORIZONTAL_ALIGNMENT_CENTER,RW-8,11,PALE)
		for side in 2:
			if cursor[side]!=i: continue
			var corner:=Color("5fb6ff") if side==0 else Color("ff5f58")
			var outline:=tile.grow(3 if side==0 else 7)
			if roster_side==side or side<roster_side: draw_rect(outline,corner,false,3)
			var tip:=Vector2(x+RW*0.5,614 if side==0 else 722)
			var d:=1 if side==0 else -1
			draw_colored_polygon(PackedVector2Array([tip,tip+Vector2(-9,-11*d),tip+Vector2(9,-11*d)]),corner)
			draw_string(bold,tip+Vector2(-30,-15*d+(0 if side==0 else 10)),"P1" if side==0 else ("P2" if roster_mode==2 else "CPU"),HORIZONTAL_ALIGNMENT_CENTER,60,12,corner)
	label(1100,770,"%02d   /   %02d"%[cursor[roster_side]+1,R.COUNT],18,GOLD,bold)
	label(56,770,"Left / Right     Choose          CROSS / ENTER     Confirm          CIRCLE / ESC     Back",16,PALE,bold)

func record_card():
	var c=scene.circuit
	draw_rect(Rect2(0,0,1280,800),Color("070f1df5"))
	brand(54,63,"W A R D   N I N E     /     B R A S S")
	label(49,151,"FIGHT RECORD",70,Color.WHITE,poster)
	var numbers:=[c.wins,c.losses,c.draws,c.kos,c.lifetime_hits,C.clock(c.fastest) if c.fastest else "—"]
	for i in 6:
		var x:=54+i*197
		draw_rect(Rect2(x,185,184,122),Color("18283d"))
		label(x+16,221,["WINS","LOSSES","DRAWS","KNOCKOUTS","HITS","FASTEST KO"][i],16,PALE,bold)
		label(x+15,280,str(numbers[i]),39,Color.WHITE,poster)
	label(55,363,"LAST BELL    /    %d OF 6 WON"%c.cleared,22,GOLD,bold)
	if c.cleared==6: label(933,363,"CITY CHAMPION",24,GOLD,poster)
	for i in 6:
		var y:=412+i*42
		draw_rect(Rect2(55,y-22,6,23),Color(C.INK[i]))
		label(79,y,"%02d     "%[i+1]+C.NAMES[i],19,Color.WHITE,bold)
		label(314,y,C.TITLE[i],19,PALE)
		label(633,y,"WON" if i<c.cleared else ("OPEN" if i==c.cleared else "LOCKED"),17,GOLD if i<c.cleared else PALE,bold)
		label(821,y,("★   " if c.badges&(1<<i) else "·    ")+C.GOAL[i],18,GOLD if c.badges&(1<<i) else PALE)
	action(55,675,435,"CROSS  /  ENTER      MAIN MENU")
	label(546,711,"Solo bouts only. Times use the fight clock.",18,PALE)

# A worn screen-print edge. Draw commands are cached until the menu
# changes, so the noise stays fixed while the fighters breathe.
func torn_ink():
	var random:=RandomNumberGenerator.new()
	random.seed=901
	var edge:=PackedVector2Array([Vector2(0,0)])
	for y in range(0,803,4):
		var shift:=random.randf_range(-7.0,7.0)
		var x:=570.0-0.072*y+shift
		if random.randf()<0.09: x+=random.randf_range(8,29)
		edge.append(Vector2(x,y))
	edge.append(Vector2(0,800))
	draw_colored_polygon(edge,NIGHT)
	for i in 110:
		var y:=random.randf_range(0,800)
		var x:=565.0-0.072*y
		var tint:=Color(GOLD,random.randf_range(0.11,0.55))
		var end:=Vector2(x+random.randf_range(2,41),y-random.randf_range(0,8))
		draw_line(Vector2(x-9,y+3),end,tint,random.randf_range(1,4))
	for i in 130:
		var x:=random.randf_range(1,560)
		var y:=random.randf_range(0,800)
		var span:=random.randf_range(2,81)
		draw_line(Vector2(x,y),Vector2(x+span,y-span*.27),Color(GOLD,.052),random.randf_range(1,3))

func _draw():
	if help:
		controls()
		return
	if page!="":
		match page:
			"story": story_card()
			"result": score_sheet()
			"record": record_card()
			"roster": roster_card()
		draw_rect(Rect2(976,28,258,49),Color("09111fef"))
		label(993,60,"CIRCLE  /  ESC     MENU",17,PALE,bold)
		if not scene.circuit.valid_save: label(725,787,"Save unavailable. Progress is temporary.",16,GOLD)
		return
	draw_rect(Rect2(0,0,1280,800),Color("070d1b22"))
	torn_ink()
	draw_line(Vector2(572,0),Vector2(513,800),Color(GOLD,0.5),2.0)
	if E.FIRST and not scene.paused:
		# Warm fight-poster typography and double rules for City Gloves.
		draw_rect(Rect2(54,35,448,5),GOLD)
		draw_rect(Rect2(54,45,448,2),GOLD)
		draw_string(bold,Vector2(52,118),E.TITLE,HORIZONTAL_ALIGNMENT_CENTER,450,69,Color("fff1d7"))
		draw_string(bold,Vector2(52,152),E.SUBTITLE,HORIZONTAL_ALIGNMENT_CENTER,450,16,GOLD)
		draw_rect(Rect2(54,165,448,2),GOLD)
	else:
		brand(56,57,E.SUBTITLE)
		label(51,152,"PAUSED" if scene.paused else E.TITLE,72,Color("a6372c"),poster)
		label(48,148,"PAUSED" if scene.paused else E.TITLE,72,Color("fff4db"),poster)
	var options:=items()
	var step:=gap()
	for i in options.size():
		var y:=187+i*step
		var sel:=i==choice
		var ink:=NIGHT if sel else Color.WHITE
		if sel:
			draw_colored_polygon(PackedVector2Array([Vector2(38,y+2),Vector2(517,y-2),Vector2(501,y+step-6),Vector2(31,y+step-3)]),GOLD)
			draw_line(Vector2(35,y+step-3),Vector2(510,y+step-5),Color("e43827"),3)
		else:
			draw_rect(Rect2(54,y,448,step-5),Color("492e2580") if E.FIRST else Color("1c303e80"))
			draw_line(Vector2(54,y+step-6),Vector2(502,y+step-6),Color(PALE,0.19))
		if i in ([4,7] if scene.paused else [0,4,5,10]):
			label(72,y+29,"<",21,ink,bold)
			draw_string(bold,Vector2(109,y+30),options[i],HORIZONTAL_ALIGNMENT_CENTER,332,20,ink)
			label(461,y+29,">",21,ink,bold)
		else:
			label(74,y+30,options[i],20,ink,bold)
			if i==3 and not scene.paused:
				draw_rect(Rect2(54,y,5,step-5),GOLD)
				label(418,y+29,"%d / 6"%scene.circuit.cleared,17,NIGHT if sel else GOLD,bold)
			elif sel: label(462,y+30,">",22,ink,bold)
	label(56,711,"Arrows / D-pad    Select or change setting",16,PALE)
	label(56,751,"CROSS / ENTER    OK",16,GOLD,bold)
	if notice!="":
		draw_rect(Rect2(548,40,685,52),Color("480c14ed"))
		draw_string(bold,Vector2(548,73),notice,HORIZONTAL_ALIGNMENT_CENTER,685,17,Color.WHITE)
	var id:int=scene.circuit.selected
	var pair:Array
	if scene.paused:
		pair=["IN YOUR CORNER","Change pace here, or use Punch Control to try a different right-stick layout."]
	else:
		pair=[
			[E.RULES[rules],["Three 3-minute rounds. Win on clean punches and knockdowns or finish early with a knockout.","Street fight. Catch an open chin, punish a windup or land a sharp two-shot combination to win.","Street fight. Each fighter can survive one knockdown. Cuts open faster. Arm and rib injuries stay with you."][rules]],
			[E.RULES[rules]+"    /    VS CPU",("Trace punches with the right stick. Choose high or low guard manually." if E.FIRST else "Tap R1 with each punch to protect your arms. Fire back with the right stick while holding guard.") if not bare else ("First fighter down loses. No clock, no health bar." if rules==1 else "One recovery each. The second fall ends the fight.")],
			["LOCAL PLAY","One controller plays Red. With two, the first plays Blue. You can also share the keyboard."],
			["LAST BELL    /    SIX FIGHTS","Save the gym that raised you. Follow Brass from his first qualifier to the city title."],
			["OPEN SPARRING","Work on your combinations. Your sticks, buttons and every punch you throw show on screen. No clock, nobody loses."] if sparring==0 else ["DEFENSE DRILL","D-pad right or G for hooks. D-pad left or B for uppercuts. Your sticks and buttons show on screen."],
			["FIGHT PACE","100% is full speed and the most responsive. Lower it for practice or slower, cinematic fights."],
			["FIGHT RECORD","See your solo record, fastest knockout, chapter wins and optional bonuses."],
			["CONTROLS","See both players’ controls and swap the power and push triggers."],
			["PUNCH CONTROL","Classic uses three wide lanes. Full Spectrum adds angled punches. Total Control traces arcs. Practice on the dial."],
			["SOUNDTRACK","Toggle the music in the menus. Punch sounds stay on."],
			["PICTURE QUALITY","AUTO keeps the fight smooth. CINEMATIC is the best look. PERFORMANCE is the lightest on your device."],
			["CR8V GAMES","Leave Ringside and go back to your games."]
		][choice]
	draw_rect(Rect2(555,613,675,142),Color(NIGHT,0.95))
	if not scene.paused:
		draw_rect(Rect2(555,573,298,37),GOLD)
		label(571,599,"01    /    MANUAL DEFENSE" if E.FIRST else "02    /    REACTIVE DEFENSE",17,NIGHT,bold)
	draw_rect(Rect2(555,613,5,142),GOLD)
	label(580,654,pair[0],21,GOLD,bold)
	paragraph(580,694,620,pair[1],19)
