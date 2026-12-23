extends Control

const E=preload("edition.gd")
const Edges=preload("edges.gd")
const U=preload("ui.gd")
const P=preload("portraits.gd")
var scene
var trailing := [100.0,100.0]
var view_note := 0
var detail_note:=0
var pad_note:=0
var pad_text:=""

func _ready():
	scene = get_parent().get_parent()
	mouse_filter = MOUSE_FILTER_IGNORE

# Bare knuckle: wounds to each arm and the ribs, and focus.
func bare_status(f,x:float,i:int,k:float,lean:float):
	var levels:=[f.wounds[0],f.ribs,f.wounds[1]]
	var tones:=[Color(1,1,1,0.13*k),Color(Color("e08a2c"),k),Color(Color("e0302c"),k)]
	var glow:Color=U.GOLD if f.focus<1.0 else U.GOLD.lerp(Color.WHITE,0.5+0.5*sin(scene.frame*0.3))
	bar(x,62,8,1.0,i,Color(0,0,0,0.6*k),lean)
	bar(x,62,8,f.focus,i,Color(glow,k),lean)
	for n in 3:
		var at:=x+n*92 if i==0 else x+LONG-(3-n)*92
		U.slab(self,Rect2(at,78,84,20),tones[levels[n]],lean*0.6)
		U.text(self,at,94,["LEFT ARM","RIBS","RIGHT ARM"][n],14,Color(1,1,1,(1.0 if levels[n] else 0.55)*k),U.bold(),HORIZONTAL_ALIGNMENT_CENTER,86)
	U.text(self,x+(300 if i==0 else 0),94,"FOCUS",14,Color(glow,k),U.wide(),HORIZONTAL_ALIGNMENT_RIGHT if i==0 else HORIZONTAL_ALIGNMENT_LEFT,LONG-300)

# The referee's count, and a balance dial for every player who is down.
func count_card():
	var ink:=Color(U.NIGHT,0.9)
	var gold:=U.GOLD
	var dim:=U.PALE
	var downed:=[]
	var number:=0
	for i in 2:
		var f=[scene.a,scene.b][i]
		if f.buckled:
			downed.append(i)
			if not f.got_up: number=maxi(number,f.count())
	if downed.is_empty(): return
	var who:String=scene.corner_name(downed[0])+" IS DOWN" if downed.size()==1 else "DOUBLE KNOCKDOWN"
	U.veil(self,Rect2(0,0,1280,240),Color(0,0,0,0.6),Color(0,0,0,0))
	U.title(self,0,70,who,46,Color.WHITE,1280,HORIZONTAL_ALIGNMENT_CENTER)
	U.slab(self,Rect2(600,84,80,4),gold,0.4)
	var climbing:=true
	for i in downed: climbing=climbing and [scene.a,scene.b][i].got_up>0
	if climbing: U.title(self,0,210,"UP!",120,gold,1280,HORIZONTAL_ALIGNMENT_CENTER)
	elif number>0:
		var beat:float=float((scene.a.down_age-scene.Fighter.FALL_TICKS)%scene.Fighter.BEAT)/scene.Fighter.BEAT
		var tall:=int(lerpf(150,112,smoothstep(0,0.3,beat)))
		U.title(self,0,236,str(number),tall,U.RED if number>=8 else Color.WHITE,1280,HORIZONTAL_ALIGNMENT_CENTER)
	for i in downed:
		var f=[scene.a,scene.b][i]
		var human:bool=i==0 or scene.mode==2
		if f.got_up: continue
		if human: balance_dial(f,Vector2(1072 if (i==0)==(downed.size()==1) else 208,540),i,ink,gold,dim)
		elif downed.size()==1:
			draw_rect(Rect2(440,700,400,40),ink)
			draw_rect(Rect2(456,724,368,6),U.LINE)
			draw_rect(Rect2(456,724,368*f.rise,6),gold)
			U.text(self,440,718,scene.corner_name(i)+" is trying to get up",17,dim,null,HORIZONTAL_ALIGNMENT_CENTER,400)

func balance_dial(f,c:Vector2,corner:int,ink:Color,gold:Color,dim:Color):
	var size_px:=104.0
	var safe:float=f.CIRCLE[f.difficulty()]*size_px
	var inside:bool=f.tip.length()<f.CIRCLE[f.difficulty()]
	var waiting:bool=f.down_age<f.FALL_TICKS
	draw_circle(c,size_px+22,ink)
	draw_arc(c,size_px+13,0,TAU,72,U.LINE,10,true)
	if f.rise>0: draw_arc(c,size_px+13,-PI/2,-PI/2+TAU*f.rise,72,gold,10,true)
	draw_circle(c,size_px,Color("33161c"))
	draw_circle(c,safe,Color("2f8f5b") if inside else Color("235c42"))
	draw_arc(c,safe,0,TAU,48,Color("8dffbd"),2,true)
	draw_line(c-Vector2(size_px,0),c+Vector2(size_px,0),Color(1,1,1,0.1))
	draw_line(c-Vector2(0,size_px),c+Vector2(0,size_px),Color(1,1,1,0.1))
	var dot:Vector2=c+f.tip*(size_px-10)
	draw_line(c,dot,Color(1,1,1,0.35),3,true)
	draw_circle(dot,13,Color.WHITE if inside else Color("ff6a5c"))
	var words:="GET READY" if waiting else ("HOLD IT THERE" if inside else "PUSH THE OTHER WAY")
	draw_rect(Rect2(c.x-190,c.y+136,380,64),ink)
	U.text(self,c.x-190,c.y+163,words,25,gold if inside or waiting else Color("ff8d7f"),U.display(),HORIZONTAL_ALIGNMENT_CENTER,380)
	var keys:="Stick" if scene.pads.size()>0 else ("WASD" if corner==0 else "Arrows")
	U.text(self,c.x-190,c.y+187,keys+" keeps the dot in the green.   Knockdown %d"%f.falls,16,dim,null,HORIZONTAL_ALIGNMENT_CENTER,380)

func update_bars():
	for i in 2:
		var fighter = scene.a if i==0 else scene.b
		trailing[i]=move_toward(trailing[i],fighter.hp,0.29)
	view_note-=1
	detail_note-=1
	pad_note-=1
	queue_redraw()

func _draw():
	var pad:bool = scene.pads.size()>0
	if scene.show_ticks>0: return
	if scene.rest_ticks>0: return draw_rest(pad)
	if scene.count_ticks>0: return count_card()
	if scene.replay.playing: return draw_replay()
	if scene.finished() and scene.ending<118 and (scene.bare or minf(scene.a.hp,scene.b.hp)<=0):
		letterbox(smoothstep(0,15,scene.ending)*27.0)
		return
	var near:float=scene.close.mix
	if scene.ending<12:
		if E.FIRST: draw_bars(1.0-near)
		else: draw_low(1.0-near)
	if near>0: draw_stun(near)
	draw_controls(pad,1.0-near)
	if near<0.4: draw_words(pad)

func letterbox(h:float):
	draw_rect(Rect2(0,0,1280,h),Color.BLACK)
	draw_rect(Rect2(0,800-h,1280,h),Color.BLACK)

func draw_replay():
	letterbox(64)
	draw_circle(Vector2(68,33),7,U.RED)
	U.text(self,86,42,"REPLAY",26,Color.WHITE,U.display())
	U.text(self,0,774,"Press any button to skip",17,U.PALE,null,HORIZONTAL_ALIGNMENT_CENTER,1280)

func draw_rest(pad:bool):
	var score:Array=scene.round_scores.back()
	var girl:int=scene.scenes.GIRL
	if scene.rest_ticks<=girl:
		scene.scenes.board_words(self,"ROUND %d"%(scene.round_no+1),"NEXT BELL IN %d"%ceili(scene.rest_ticks/60.0),girl-scene.rest_ticks,girl)
		return
	draw_rect(Rect2(0,0,1280,800),Color(U.NIGHT,0.72))
	U.scrim(self,Rect2(0,196,640,386),Color(U.NIGHT,0.2),Color(U.NIGHT,0.96))
	U.scrim(self,Rect2(640,196,640,386),Color(U.NIGHT,0.96),Color(U.NIGHT,0.2))
	U.slab(self,Rect2(590,214,100,4),U.GOLD,0.4)
	U.text(self,0,258,"END OF ROUND %d"%scene.round_no,24,U.GOLD,U.wide(),HORIZONTAL_ALIGNMENT_CENTER,1280)
	for i in 2:
		var x:=120 if i==0 else 760
		var on:bool=score[i]>=score[1-i]
		U.title(self,x,330,scene.corner_name(i),46,Color.WHITE,400,HORIZONTAL_ALIGNMENT_CENTER)
		U.title(self,x,478,str(score[i]),150,(U.BLUE if i==0 else U.RED) if on else U.DIM,400,HORIZONTAL_ALIGNMENT_CENTER)
	for i in 2:
		var said:=corner_talk(i)
		U.text(self,120 if i==0 else 760,506,said,U.fit(said,400,17,U.medium()),U.PALE,U.medium(),HORIZONTAL_ALIGNMENT_CENTER,400)
	U.text(self,0,424,"VS",30,U.PALE,U.display(),HORIZONTAL_ALIGNMENT_CENTER,1280)
	U.text(self,0,524,"TOTAL   %d – %d"%scene.cards,22,Color.WHITE,U.wide(),HORIZONTAL_ALIGNMENT_CENTER,1280)
	U.text(self,0,560,"Next bell in %d     %s to continue"%[ceili(scene.rest_ticks/60.0),"Cross" if pad else "Enter"],19,U.PALE,null,HORIZONTAL_ALIGNMENT_CENTER,1280)

# Portrait, name, health and stamina along the top, the clock in the middle.
func draw_bars(k:float):
	if k<=0: return
	draw_set_transform(Vector2(0,-40*(1.0-k)))
	U.veil(self,Rect2(0,0,1280,150),Color(0,0,0,0.62*k),Color(0,0,0,0))
	var mode:String=["VS CPU","SPARRING","VERSUS","DEFENSE"][scene.mode]
	if scene.circuit.chapter>=0: mode="LAST BELL  %d"%(scene.circuit.chapter+1)
	if not scene.bare and scene.mode in [0,2]: mode="ROUND %d OF 3"%scene.round_no
	U.slab(self,Rect2(566,20,138,62),Color(U.NIGHT,0.9*k),0.16)
	U.slab(self,Rect2(566+8.7,20,138,4),Color(U.GOLD,k),0.16)
	var seconds:=ceili((scene.E.ROUND*scene.round_no-scene.frame)/60.0)
	var face:="OPEN" if scene.mode in [1,scene.DRILL] else "%d:%02d"%[seconds/60,seconds%60]
	if scene.bare: face="GRIT" if scene.grit else "FLASH"
	var late:bool=not scene.bare and scene.mode in [0,2] and seconds<=10
	U.text(self,566,68,face,46 if face.length()<5 else 38,Color(U.RED if late else Color.WHITE,k),U.display(),HORIZONTAL_ALIGNMENT_CENTER,144)
	U.text(self,540,102,mode,15,Color(U.PALE,k),U.wide(),HORIZONTAL_ALIGNMENT_CENTER,200)
	for i in 2: draw_side(i,k)
	draw_set_transform(Vector2.ZERO)

# After Dark keeps everything along the bottom: a box for each corner and the
# clock between them, so the top of the picture stays clear.
const LOW:=686.0
func draw_low(k:float):
	if k<=0: return
	draw_set_transform(Vector2(0,90*(1.0-k)))
	U.veil(self,Rect2(0,610,1280,190),Color(0,0,0,0),Color(0,0,0,0.72*k))
	var ink:=Color(U.NIGHT,0.9*k)
	var mode:String=["VS CPU","SPARRING","VERSUS","DEFENSE"][scene.mode]
	if scene.circuit.chapter>=0: mode="LAST BELL  %d"%(scene.circuit.chapter+1)
	if not scene.bare and scene.mode in [0,2]: mode="ROUND %d OF 3"%scene.round_no
	var seconds:=ceili((scene.E.ROUND*scene.round_no-scene.frame)/60.0)
	var face:="OPEN" if scene.mode in [1,scene.DRILL] else "%d:%02d"%[seconds/60,seconds%60]
	if scene.bare: face="GRIT" if scene.grit else "FLASH KO"
	var late:bool=not scene.bare and scene.mode in [0,2] and seconds<=10
	draw_rect(Rect2(524,LOW,232,72),ink)
	draw_rect(Rect2(524,LOW,232,3),Color(U.GOLD,k))
	U.text(self,524,LOW+23,mode,15,Color(U.GOLD,k),U.wide(),HORIZONTAL_ALIGNMENT_CENTER,232)
	U.text(self,524,LOW+62,face,42 if face.length()<6 else 32,Color(U.RED if late else Color.WHITE,k),U.display(),HORIZONTAL_ALIGNMENT_CENTER,232)
	for i in 2:
		var f=scene.a if i==0 else scene.b
		var c:Color=U.BLUE if i==0 else U.RED
		var x:=60.0 if i==0 else 768.0
		var edge:=HORIZONTAL_ALIGNMENT_LEFT if i==0 else HORIZONTAL_ALIGNMENT_RIGHT
		var away:=HORIZONTAL_ALIGNMENT_RIGHT if i==0 else HORIZONTAL_ALIGNMENT_LEFT
		draw_rect(Rect2(x,LOW,452,72),ink)
		draw_rect(Rect2(x+444*i,LOW,8,72),Color(c,k))
		var hurt:Color=U.GOLD
		if f.rocked>0:
			hurt=Color("d31324").lerp(Color("ff9975"),0.5+0.5*cos((f.rock_total-f.rocked)*TAU/38))
			draw_rect(Rect2(x,LOW-38,452,34),Color(Color("480c14"),0.93*k))
			U.text(self,x,LOW-14,"STUNNED     WEAK GUARD" if f.guard else "STUNNED",20,Color(1,1,1,k),U.wide(),HORIZONTAL_ALIGNMENT_CENTER,452)
			part_bar(x,LOW-8,452,4,float(f.rocked)/f.rock_total,i,Color(hurt,k))
		elif f.edge>=0 and not (scene.bare and f.chain>0): edge_lamp(f,i,x,k)
		U.text(self,x+24,LOW+25,scene.corner_name(i),24,Color(1,1,1,k),U.display(),edge,404)
		U.text(self,x+24,LOW+24,status(f),16,Color(hurt,k),U.bold(),away,404)
		var dim:=Color(1,1,1,0.13*k)
		if scene.bare:
			var levels:=[f.wounds[0],f.ribs,f.wounds[1]]
			var tones:=[dim,Color(Color("e08a2c"),k),Color(Color("e0302c"),k)]
			var chips:=x+24+(0 if i==0 else 212)
			var meter:=x+24+(208 if i==0 else 0)
			for n in 3:
				draw_rect(Rect2(chips+n*66,LOW+33,60,16),tones[levels[n]])
				U.text(self,chips+n*66,LOW+46,["L ARM","RIBS","R ARM"][n],12,Color(1,1,1,(1.0 if levels[n] else 0.6)*k),U.bold(),HORIZONTAL_ALIGNMENT_CENTER,60)
			var glow:Color=U.GOLD if f.focus<1.0 else U.GOLD.lerp(Color.WHITE,0.5+0.5*sin(scene.frame*0.3))
			draw_rect(Rect2(meter,LOW+36,196,10),dim)
			part_bar(meter,LOW+36,196,10,f.focus,i,Color(glow,k))
			U.text(self,meter,LOW+46,"FOCUS",11,Color(1,1,1,0.9*k),U.bold(),HORIZONTAL_ALIGNMENT_CENTER,196)
			if f.chain>0: U.text(self,x,LOW-(50 if f.rocked>0 else 14),"%d %s     %d DAMAGE"%[f.chain,"HIT" if f.chain==1 else "HITS",f.total],22,Color(c,k),U.display(),edge,452)
		else:
			draw_rect(Rect2(x+24,LOW+34,404,14),dim)
			part_bar(x+24,LOW+34,404,14,f.vital/100.0,i,Color(c.darkened(0.6),k))
			if trailing[i]>f.hp: part_bar(x+24,LOW+34,404,14,trailing[i]/100.0,i,Color(1,1,1,0.9*k))
			var fill:=c.lerp(Color.WHITE,0.35+0.35*sin(scene.frame*0.2)) if f.hp<28 else c
			part_bar(x+24,LOW+34,404,14,f.hp/100.0,i,Color(fill,k))
			part_bar(x+24,LOW+34,404,5,f.hp/100.0,i,Color(1,1,1,0.22*k))
		sore_body(f,32.0 if i==0 else 1248.0,LOW+4,k)
		draw_rect(Rect2(x+24,LOW+54,404,8),dim)
		part_bar(x+24,LOW+54,404,8,f.gas/100.0,i,Color(hurt,k))
	draw_set_transform(Vector2.ZERO)

# The fighter's edge above the box: dim until it is there, then lit.
func edge_lamp(f,i:int,x:float,k:float):
	var said:String=Edges.LIST[f.edge][0]
	shine[i]=move_toward(shine[i],1.0 if f.lit else 0.0,0.12)
	var on:float=shine[i]
	var ink:=Color(1,1,1,0.42).lerp(U.GOLD,on)
	ink.a*=k
	var wide:float=U.wide().get_string_size(said,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x
	var at:=x+4 if i==0 else x+448-wide
	if on>0: draw_rect(Rect2(at-8,LOW-25,wide+16,21),Color(U.GOLD,0.16*on*k))
	U.text(self,at,LOW-9,said,13,ink,U.wide())
	if f.heat>0.02 and f.heat<1.0: draw_rect(Rect2(at if i==0 else at+wide*(1.0-f.heat),LOW-5,wide*f.heat,2),ink)
var shine:=[0.0,0.0]

# A small figure beside the box, facing you. It only shows up once something
# hurts, and glows where it does.
func sore_body(f,x:float,y:float,k:float):
	var worst:float=f.sore.max()
	var on:=smoothstep(0.35,0.65,worst)*k
	if on<=0: return
	var base:=Color(1,1,1,0.20*on)
	var beat:=0.75+0.25*sin(scene.frame*0.16)
	var tone:=func(n:int) -> Color:
		var v:float=clampf((f.sore[n]-0.3)/0.7,0,1)
		return base.lerp(Color(Color("ffb13b").lerp(Color("ff3524"),v),on*(beat if f.sore[n]>=1.0 else 0.9)),v)
	draw_rect(Rect2(x-7,y+17,14,5),base)
	draw_colored_polygon(PackedVector2Array([Vector2(x-1,y),Vector2(x-8,y+3),Vector2(x-9,y+11),Vector2(x-1,y+11)]),tone.call(1))
	draw_colored_polygon(PackedVector2Array([Vector2(x+1,y),Vector2(x+8,y+3),Vector2(x+9,y+11),Vector2(x+1,y+11)]),tone.call(2))
	draw_colored_polygon(PackedVector2Array([Vector2(x-8,y+12),Vector2(x+8,y+12),Vector2(x+4,y+18),Vector2(x-4,y+18)]),tone.call(0))
	draw_colored_polygon(PackedVector2Array([Vector2(x-17,y+23),Vector2(x+17,y+23),Vector2(x+14,y+36),Vector2(x-14,y+36)]),base)
	draw_colored_polygon(PackedVector2Array([Vector2(x-14,y+38),Vector2(x-1,y+38),Vector2(x-1,y+58),Vector2(x-10,y+58)]),tone.call(3))
	draw_colored_polygon(PackedVector2Array([Vector2(x+14,y+38),Vector2(x+1,y+38),Vector2(x+1,y+58),Vector2(x+10,y+58)]),tone.call(4))

# What the corner saw this round.
func corner_talk(i:int) -> String:
	var me=[scene.a,scene.b][i]
	var foe=[scene.b,scene.a][i]
	var theirs:float=foe.sore.max()
	var mine:float=me.sore.max()
	if theirs>=0.3 and theirs>=mine: return "Their %s is hurting. Go back to it."%spot_words(foe.sore.find(theirs))
	if mine>=0.3: return "They keep finding your %s. Cover it."%spot_words(me.sore.find(mine))
	if foe.edge>=0 and scene.round_no%2==1: return Edges.LIST[foe.edge][2]
	return ["Make them swing first.","Show the hook, throw the jab.","Go to the body, the head will follow."][(scene.round_no+i)%3]

func spot_words(n:int) -> String:
	return ["chin","right side of the head","left side of the head","right side","left side"][n]

func part_bar(x:float,y:float,w:float,h:float,part:float,i:int,c:Color):
	part=clampf(part,0,1)
	draw_rect(Rect2(x+(w*(1.0-part) if i else 0.0),y,w*part,h),c)

const LONG:=440.0
func draw_side(i:int,k:float):
	var f=scene.a if i==0 else scene.b
	var c:Color=U.BLUE if i==0 else U.RED
	var edge:=HORIZONTAL_ALIGNMENT_LEFT if i==0 else HORIZONTAL_ALIGNMENT_RIGHT
	var x:=112.0 if i==0 else 1280.0-112-LONG
	# The face.
	var frame:=Rect2(24 if i==0 else 1186,14,70,70)
	draw_rect(frame,Color(U.PANEL,0.9*k))
	var shot:=P.of(scene.who[i])
	if shot:
		var w:=float(P.SIZE.x)
		if i==1: draw_set_transform(Vector2(frame.position.x*2+frame.size.x,-40*(1.0-k)),0,Vector2(-1,1))
		draw_texture_rect_region(shot,frame,Rect2(w*0.13,w*0.06,w*0.74,w*0.74),Color(1,1,1,k))
		if i==1: draw_set_transform(Vector2(0,-40*(1.0-k)))
	draw_rect(frame,Color(c,k),false,2.5)
	U.text(self,x,38,scene.corner_name(i),27,Color(1,1,1,k),U.display(),edge,LONG)
	var hurt:Color=U.GOLD
	if f.rocked>0: hurt=Color("d31324").lerp(Color("ff9975"),0.5+0.5*cos((f.rock_total-f.rocked)*TAU/38))
	var say:=status(f)
	if f.rocked>0: say="STUNNED     WEAK GUARD" if f.guard else "STUNNED"
	U.text(self,x,37,say,17,Color(hurt,k),U.bold(),HORIZONTAL_ALIGNMENT_RIGHT if i==0 else HORIZONTAL_ALIGNMENT_LEFT,LONG)
	var lean:=0.4 if i==0 else -0.4
	if not scene.bare:
		bar(x,46,20,1.0,i,Color(0,0,0,0.6*k),lean)
		# What can still come back sits under what is there now.
		bar(x,46,20,f.vital/100.0,i,Color(c.darkened(0.6),k),lean)
		if trailing[i]>f.hp: bar(x,46,20,trailing[i]/100.0,i,Color(1,1,1,0.9*k),lean)
		var low:bool=f.hp<28
		var fill:=c.lerp(Color.WHITE,0.35+0.35*sin(scene.frame*0.2)) if low else c
		bar(x,46,20,f.hp/100.0,i,Color(fill,k),lean)
		bar(x,46,7,f.hp/100.0,i,Color(1,1,1,0.24*k),lean)
	var y:=71.0 if not scene.bare else 48.0
	bar(x,y,8,1.0,i,Color(0,0,0,0.6*k),lean)
	bar(x,y,8,f.gas/100.0,i,Color(hurt,k),lean)
	if f.tireless: U.text(self,x,96,"UNLIMITED STAMINA",13,Color(U.GOLD,0.9*k),U.wide(),edge,LONG)
	if f.rocked>0: bar(x,y+11,4,float(f.rocked)/f.rock_total,i,Color(hurt,k),lean)
	if scene.bare:
		bare_status(f,x,i,k,lean)
		if f.chain>0: U.text(self,x,150,"%d %s     %d DAMAGE"%[f.chain,"HIT" if f.chain==1 else "HITS",f.total],24,Color(c,k),U.display(),edge,LONG)

# Part of a bar, filled from the outer edge.
func bar(x:float,y:float,h:float,part:float,i:int,c:Color,lean:float):
	part=clampf(part,0,1)
	if part>0: U.slab(self,Rect2(x if i==0 else x+LONG*(1.0-part),y,LONG*part,h),c,lean)

# What the fighter is doing, in a word or two.
func status(f) -> String:
	var info:String = f.event if f.notice>0 else ""
	if f.guard:
		var height := "LOW" if f.low else "HIGH"
		if f.side_guard!=0: height="RIGHT" if f.side_guard>0 else "LEFT"
		if f.low and abs(f.side_guard)==1: height+=" RIBS"
		if f.side_guard==2: height="CHIN"
		if f.side_guard==3: height="HIGH"
		if not f.guard_set: height="SHIFTING"
		elif f.roll_tick: height+=" ROLL"
		elif f.parry_armed: height+=" PARRY"
		elif f.auto_cover:
			height="RIBS" if f.low else ("FRESH" if f.pump_ready() else "REACTIVE")
			if f.cover_age>94: height="FADING"
		if f.gas<9 or f.strength<12: height = "EXHAUSTED"
		var prefix := "BLOCK   /   " if info=="BLOCK" else ""
		info = prefix + height + " GUARD   %02d" % f.strength
	elif f.roll_tick>0: info="WEAVE"
	elif f.evading: info="SLIP" if absf(f.lean.z)>0.12 else "LEAN"
	elif info=="" and f.arm_effort.max()>1.95:
		info="LEFT ARM TIRED" if f.arm_effort[0]>f.arm_effort[1] else "RIGHT ARM TIRED"
	elif info=="" and f.tick<0: info="OPEN"
	if f.notice>0 and f.event=="PUMP" and f.tick<0: info="PUMP BLOCK"
	if f.hop>=0:
		var forward:float=f.hop_dir.dot(f.basis.x)
		info="STEP IN" if forward>0.6 else ("STEP BACK" if forward< -0.6 else "SIDE STEP")
		if f.roll_tick>0: info="WEAVE"
		elif f.tick>=0 and f.kind==0: info+="  /  JAB"
	if f.taunt>0: info="TAUNT"
	elif f.winded() and f.tick<0 and f.rocked==0: info="RESET YOUR HANDS"
	if f.fake: info="FEINT"
	if f.shove: info="PUSH"
	if f.tied: info="CLINCH"
	if f.notice>0 and f.event=="THROUGH GUARD": info=f.event
	if f.opening>0: info=("UPPERCUT CAUGHT" if f.caught_upper else "PARRIED") if f.event=="PARRY" and f.notice>0 else "COUNTER READY"
	elif f.tick>=0 and f.timed_counter: info="COUNTER"
	if scene.bare:
		if f.wound_time>0: info=f.wound_note
		elif f.focus>=1.0: info="FOCUSED"
		elif f.tick>=0 and f.focused: info="FOCUS STRIKE"
	return info

# Slow motion after a stun: who is hurt, and what to do about it.
func draw_stun(k:float):
	letterbox(74.0*k)
	var victim=scene.close.victim
	if not victim: return
	var i:=0 if victim==scene.a else 1
	var mine:bool=scene.mode!=2 and i==0
	var c:Color=U.RED if mine else U.GOLD
	var slide:=(1.0-k)*-120
	U.title(self,60+slide,168,"STUNNED",104,Color(1,1,1,k))
	U.slab(self,Rect2(62+slide,184,320*k,6),Color(c,k),0.4)
	var pad:bool=scene.pads.size()>0
	var say:String=scene.corner_name(i)+" is hurt. Pick your shot now."
	if mine: say="Hold %s now, then move."%("R1" if pad else "Space")
	elif scene.mode==2: say=scene.corner_name(i)+" is hurt. "+scene.corner_name(1-i)+", pick your shot."
	U.text(self,64+slide,222,say,26,Color(1,1,1,k),U.bold())
	U.text(self,64,775,"COVER UP" if mine else "GET READY",25,Color(c,k),U.display())
	# How long the moment lasts.
	var left:=clampf(float(victim.rocked-(victim.rock_total-scene.STUN_BEAT))/scene.STUN_BEAT,0,1)
	U.slab(self,Rect2(250,760,966,6),Color(1,1,1,0.15*k),0.4)
	U.slab(self,Rect2(250,760,966*left,6),Color(c,k),0.4)

# The controls, while they help: at the start of a fight and in the gym.
func draw_controls(pad:bool,k:float):
	var show_for:=1.0
	if scene.mode in [0,2] and scene.ending==0 and scene.active: show_for=1.0-smoothstep(420,520,scene.frame)
	k*=show_for
	if k<=0: return
	draw_rect(Rect2(0,764,1280,36),Color(U.NIGHT,0.86*k))
	var controls := "WASD  Move     J K  Straight     U I  Hook     N M  Upper     Shift  Lean / Body     Space  Guard     Space + Q/E  Side guard     Q E  Weave     Ctrl  Power     1 2 3  Taunt     Esc  Menu"
	if pad: controls="LS  Move / Flick step     RS  Draw punches     D-pad  Taunt     L1  Lean / Body     R1  Block     L1 + R1  Low / Lean     %s  Power     %s  Push     L2 + R2  Clinch     Options  Pause" % (["L2","R2"] if scene.left_power else ["R2","L2"])
	if not E.FIRST:
		controls=controls.replace("Low / Lean","Cover + Lean").replace("Space + Q/E  Side guard","Tap Space  Pump")
	if scene.mode==scene.DRILL:
		controls="D-pad right   Hooks     /     D-pad left   Uppercuts     /     R1 + RS left, right or up     /     Counter with a face button" if pad else "G   Hooks     /     B   Uppercuts     /     Space + Q or E   Side guard     /     Space + X   Chin guard     /     Punch from guard"
		if not E.FIRST: controls="Tap R1 in time with each punch     /     L1 + LS to slip     /     Punch with RS from guard" if pad else "Tap Space before each impact     /     Shift + WASD to slip     /     Q or E to roll"
	if scene.mode==1: controls="Your inputs run down the left, newest on top     /     Your combination runs along the bottom     /     "+("Options   Pause" if pad else "Esc   Pause")
	if scene.ending>=22:
		controls="RINGSIDE"
		if scene.bare:
			var winner=scene.a if scene.a.finish!="" else scene.b
			controls="BARE KNUCKLE     /     %d %s     /     %d DAMAGE" % [winner.chain,"HIT" if winner.chain==1 else "HITS",winner.total]
	U.text(self,0,789,controls,U.fit(controls,1240,17,U.medium()),Color(U.PALE,k),null,HORIZONTAL_ALIGNMENT_CENTER,1280)

func draw_words(pad:bool):
	var blue:String=scene.corner_name(0)
	var red:String=scene.corner_name(1)
	if scene.dragging and not scene.finished():
		draw_circle(scene.mouse_origin,92,Color("00000045"))
		draw_arc(scene.mouse_origin,92,0,TAU,48,U.PALE,2,true)
		draw_circle(scene.mouse_origin+scene.mouse_stick*92,10,U.GOLD)
	var msg := ""
	if not scene.active: msg="MOVE TO BEGIN"
	if scene.circuit.chapter>=0 and not scene.finished() and not scene.paused:
		var id:int=scene.circuit.chapter
		var done:bool=scene.circuit.goal(id)
		U.scrim(self,Rect2(0,112,330,54),Color(U.NIGHT,0.8),Color(U.NIGHT,0))
		draw_rect(Rect2(0,112,4,54),U.GOLD)
		U.text(self,24,133,"BONUS EARNED" if done else "BONUS",14,U.GOLD,U.wide())
		U.text(self,24,157,scene.Circuit.GOAL[id],20,Color.WHITE,U.bold())
	if scene.mode==scene.DRILL:
		var step:int=scene.lesson()
		var beat:int=scene.frame%scene.LESSON_TIME
		var prompts := ["HIGH GUARD     Space","LOW GUARD     Shift + Space","SLIP     Shift + W or S","WEAVE     Q or E","RIGHT GUARD     Space + E","LEFT GUARD     Space + Q","CHIN GUARD     Space + X","CHIN GUARD     Space + X"]
		if pad: prompts = ["HIGH GUARD     R1","LOW GUARD     R1 + RS down","SLIP     L1 + stick up or down","WEAVE     Quarter turn toward rival","RIGHT GUARD     R1 + RS right","LEFT GUARD     R1 + RS left","HIGH CATCH     R1 + RS up","HIGH CATCH     R1 + RS up"]
		if not E.FIRST:
			var button:="R1" if pad else "Space"
			for i in [0,1,4,5,6,7]:
				prompts[i]=["JAB","BODY","", "", "LEAD HOOK","REAR HOOK","LEFT UPPER","RIGHT UPPER"][i]+"     /     TAP "+button
		msg=prompts[step]
		if not scene.active: msg="DEFENSE DRILL     /     MOVE TO START"
		elif scene.a.tick>=0 and scene.a.timed_counter: msg="FOLLOW WITH THE OTHER HAND"
		elif scene.practice_time>0: msg=scene.practice_result
		elif beat>=scene.CUE+18: msg=""
		elif beat>=scene.CUE-(4 if step>=2 else 10): msg="NOW     /     "+msg
		elif step>=2: msg="GET READY     /     "+msg
	var fighter = scene.a if scene.a.opening>0 else scene.b
	var ready:bool = fighter.opening>0 and not scene.finished() and not scene.paused
	if ready:
		msg=("BLUE" if fighter==scene.a else "RED")+"     /     COUNTER NOW"
		if fighter.event=="PARRY" and fighter.notice>0: msg="CATCH    /    PRESS A PUNCH" if fighter.catch_ticks>0 else "PARRY    /    COUNTER NOW"
		var fraction:float = float(fighter.opening)/fighter.OPENING
		U.slab(self,Rect2(640-220*fraction,166,440*fraction,5),U.GOLD,0.4)
		U.scrim(self,Rect2(0,0,70,800),Color(U.GOLD,0.42*fraction),Color(U.GOLD,0))
		U.scrim(self,Rect2(1210,0,70,800),Color(U.GOLD,0),Color(U.GOLD,0.42*fraction))
	if view_note>0 and not ready: msg="RINGSIDE CAMERA" if scene.cam.ringside else "STEADY CAMERA"
	if pad_note>0: msg=pad_text
	if detail_note>0: msg="PICTURE     /     "+scene.perf.label()
	if scene.paused: msg="PAUSED"
	if scene.finished():
		var result:="DRAW" if scene.circuit.result==0 else (blue+" WINS" if scene.circuit.result>0 else red+" WINS")
		if scene.bare:
			if scene.a.finish!="" and scene.b.finish!="": result="DOUBLE KO"
			elif scene.a.finish!="": result=blue+" WINS     /     "+scene.a.finish
			else: result=red+" WINS     /     "+scene.b.finish
		msg=result
		U.text(self,0,196,"Cross  Scorecard        Share  Rematch" if pad else "Enter  Scorecard        R  Rematch",18,U.PALE,null,HORIZONTAL_ALIGNMENT_CENTER,1280)
	if msg!="":
		msg=msg.replace("     /     ","   /   ")
		var px:=U.fit(msg,700,25,U.display())
		var w:=U.width(msg,px,U.display())+70
		U.slab_fade(self,Rect2(640-w/2-5,120,w,40),U.GOLD if ready else Color(U.NIGHT,0.9),U.HOT if ready else Color(U.PANEL,0.9),0.26)
		U.text(self,0,149,msg,px,U.NIGHT if ready else Color.WHITE,U.display(),HORIZONTAL_ALIGNMENT_CENTER,1280)
