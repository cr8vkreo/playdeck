extends Control

const E=preload("edition.gd")
var scene
var trailing := [100.0,100.0]
var view_note := 0
var detail_note:=0
var pad_note:=0
var pad_text:=""

func _ready():
	scene = get_parent().get_parent()
	mouse_filter = MOUSE_FILTER_IGNORE

func caption(x,y,w,value,size,color=Color.WHITE,alignment=HORIZONTAL_ALIGNMENT_CENTER):
	draw_string(ThemeDB.fallback_font,Vector2(x,y),value,alignment,w,size,color)

# Bare knuckle row: wound chips for each arm and the ribs, plus focus.
func bare_status(f,x:int,i:int):
	var labels:=["L ARM","RIBS","R ARM"]
	var levels:=[f.wounds[0],f.ribs,f.wounds[1]]
	var chips:=x+24+(0 if i==0 else 212)
	var meter:=x+24+(208 if i==0 else 0)
	var tones:=[Color("2b3a50"),Color("e08a2c"),Color("e0302c")]
	for k in 3:
		var cx:=chips+k*66
		draw_rect(Rect2(cx,708,60,16),tones[levels[k]])
		caption(cx,721,60,labels[k],11,Color.WHITE if levels[k] else Color("8c9ab0"))
	draw_rect(Rect2(meter,712,196,9),Color("283548"))
	var w:float=196.0*f.focus
	var glow:=Color("ffe9a8") if f.focus>=1.0 else Color("c99a3a")
	if f.focus>=1.0: glow=glow.lerp(Color.WHITE,0.5+0.5*sin(scene.frame*0.3))
	draw_rect(Rect2(meter+i*(196-w),712,w,9),glow)
	caption(meter,721,196,"FOCUS",11,Color.WHITE)

func update_bars():
	for i in 2:
		var fighter = scene.a if i==0 else scene.b
		trailing[i]=move_toward(trailing[i],fighter.hp,0.29)
	view_note-=1
	detail_note-=1
	pad_note-=1
	queue_redraw()

func _draw():
	var dim := Color("adbbce")
	var ink := Color("090f1de8")
	var gold := Color("ffca64")
	var mode = ["VS CPU","TARGET","LOCAL VS","DEFENSE"][scene.mode]
	var red:String=scene.corner_name(1)
	var blue:String=scene.corner_name(0)
	if scene.circuit.chapter>=0: mode="LAST BELL   /   %02d"%(scene.circuit.chapter+1)
	if not scene.bare and scene.mode in [0,2]: mode+="    /    RD %d OF 3"%scene.round_no
	var seconds:=ceili((scene.E.ROUND*scene.round_no-scene.frame)/60.0)
	if scene.rest_ticks>0:
		var score:Array=scene.round_scores.back()
		draw_rect(Rect2(0,0,1280,800),Color("060d1b9c"))
		draw_rect(Rect2(298,222,684,356),ink)
		draw_rect(Rect2(298,222,684,5),gold)
		caption(298,291,684,"END OF ROUND %d    /    3"%scene.round_no,22,gold)
		caption(298,350,684,blue+"                       "+red,24)
		caption(298,428,684,"%d    –    %d"%score,64)
		caption(298,481,684,"TOTAL     %d    –    %d"%scene.cards,22,gold)
		caption(298,541,684,"NEXT BELL IN %d     /     CROSS OR ENTER TO CONTINUE"%ceili(scene.rest_ticks/60.0),16,dim)
		return
	if scene.count_ticks>0:
		draw_rect(Rect2(380,57,520,76),ink)
		caption(380,105,520,"KNOCKDOWN   /   "+("LAST CHANCE" if scene.bare else "RECOVERING"),22,gold)
		return
	if scene.replay.playing:
		draw_rect(Rect2(0,0,1280,64),Color.BLACK)
		draw_rect(Rect2(0,736,1280,64),Color.BLACK)
		draw_rect(Rect2(56,22,8,26),Color("db2036"))
		caption(76,44,300,"REPLAY",24,Color.WHITE,HORIZONTAL_ALIGNMENT_LEFT)
		caption(0,776,1280,"PRESS ANY BUTTON TO SKIP",14,dim)
		return
	if scene.finished() and scene.ending<51 and (scene.bare or minf(scene.a.hp,scene.b.hp)<=0):
		var band:=smoothstep(0,15,scene.ending)*27.0
		draw_rect(Rect2(0,0,1280,band),Color.BLACK)
		draw_rect(Rect2(0,800-band,1280,band),Color.BLACK)
		return
	if scene.ending<12:
		draw_set_transform(Vector2(0,152),0,Vector2(1,0.8))
		draw_rect(Rect2(524,672,232,83),ink)
		caption(524,698,232,mode,15,gold)
		if scene.bare:
			caption(524,735,232,"GRIT" if scene.grit else "FLASH KO",22)
		else:
			caption(524,740,232,"%d:%02d" % [seconds/60,seconds%60],36)
		for i in 2:
			var f = scene.a if i==0 else scene.b
			var x := 60 if i==0 else 768
			var c := Color("50b3ff") if i==0 else Color("ff534e")
			draw_rect(Rect2(x,672,452,83),ink)
			draw_rect(Rect2(x+444*i,672,8,83),c)
			var stamina:=gold
			if f.rocked>0:
				var pulse:=0.5+0.5*cos((f.ROCK_TIME-f.rocked)*TAU/38)
				stamina=Color("d31324").lerp(Color("ff9975"),pulse)
				draw_rect(Rect2(x,629,452,41),Color("480c14ed"))
				caption(x,657,452,"STUNNED",21)
				var left:float=452.0*f.rocked/f.ROCK_TIME
				draw_rect(Rect2(x+i*(452-left),666,left,4),stamina)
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
				bare_status(f,x,i)
			caption(x+24,700,404,blue if i==0 else red,19,Color.WHITE,HORIZONTAL_ALIGNMENT_LEFT if i==0 else HORIZONTAL_ALIGNMENT_RIGHT)
			caption(x+24,699,404,info,16,gold,HORIZONTAL_ALIGNMENT_RIGHT if i==0 else HORIZONTAL_ALIGNMENT_LEFT)
			if scene.bare and f.chain>0:
				var side:=HORIZONTAL_ALIGNMENT_LEFT if i==0 else HORIZONTAL_ALIGNMENT_RIGHT
				caption(x+24,620,404,"%d %s     /     %d DAMAGE" % [f.chain,"HIT" if f.chain==1 else "HITS",f.total],18,c,side)
			for j in 2:
				if scene.bare and j==0: continue
				var y := 711+20*j
				var h := 13 if j==0 else 8
				draw_rect(Rect2(x+24,y,404,h),Color("283548"))
				if scene.bare:
					caption(x+24,749,404,"STAMINA",12,gold,HORIZONTAL_ALIGNMENT_LEFT if i==0 else HORIZONTAL_ALIGNMENT_RIGHT)
					draw_rect(Rect2(x+24,y,404,h),ink)
					var start:=x+24+(76 if i==0 else 0)
					draw_rect(Rect2(start,y,328,h),Color("283548"))
					var gas:float=3.28*f.gas
					draw_rect(Rect2(start+i*(328-gas),y,gas,h),stamina)
					continue
				var length:float = 4.04*(f.hp if j==0 else f.gas)
				if j==0:
					var trail:float=4.04*trailing[i]
					draw_rect(Rect2(x+24+i*(404-trail),y,trail,h),Color.WHITE)
				draw_rect(Rect2(x+24+i*(404-length),y,length,h),c if j==0 else stamina)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	draw_rect(Rect2(0,764,1280,36),ink)
	var pad:bool = scene.pads.size()>0
	var controls := "WASD  Move     J K  Straight     U I  Hook     N M  Upper     Shift  Lean / Body     Space  Guard     Space + Q/E  Side guard     Q E  Weave     Ctrl  Power     Esc  Menu"
	if pad: controls="LS  Move / Flick step     RS  Punch     L1  Lean / Body     R1  Block     L1 + R1  Low / Lean     %s  Power     %s  Push     L2 + R2  Clinch     Options  Pause" % (["L2","R2"] if scene.left_power else ["R2","L2"])
	if not E.FIRST:
		controls=controls.replace("Low / Lean","Cover + Lean").replace("Space + Q/E  Side guard","Tap Space  Pump")
	if scene.mode==scene.DRILL:
		controls="D-pad right   Hooks     /     D-pad left   Uppercuts     /     R1 + RS left, right or up     /     Counter with a face button" if pad else "G   Hooks     /     B   Uppercuts     /     Space + Q or E   Side guard     /     Space + X   Chin guard     /     Punch from guard"
		if not E.FIRST: controls="Tap R1 in time with each punch     /     L1 + LS to slip     /     Punch with RS from guard" if pad else "Tap Space before each impact     /     Shift + WASD to slip     /     Q or E to roll"
	if scene.ending>=22:
		controls="RINGSIDE"
		if scene.bare:
			var winner=scene.a if scene.a.finish!="" else scene.b
			controls="BARE KNUCKLE     /     %d %s     /     %d DAMAGE" % [winner.chain,"HIT" if winner.chain==1 else "HITS",winner.total]
	caption(0,788,1280,controls,14,dim)
	if scene.dragging and not scene.finished():
		draw_circle(scene.mouse_origin,92,Color("00000045"))
		draw_arc(scene.mouse_origin,92,0,TAU,48,dim,2,true)
		draw_circle(scene.mouse_origin+scene.mouse_stick*92,10,gold)
	var msg := ""
	if not scene.active: msg="MOVE TO BEGIN"
	if scene.circuit.chapter>=0 and not scene.finished() and not scene.paused:
		var id:int=scene.circuit.chapter
		var done:bool=scene.circuit.goal(id)
		draw_rect(Rect2(38,28,316,62),ink)
		caption(54,53,286,"BONUS   /   "+("COMPLETE" if done else "CHAPTER %02d"%(id+1)),14,gold,HORIZONTAL_ALIGNMENT_LEFT)
		caption(54,78,286,scene.Circuit.GOAL[id],17,Color.WHITE,HORIZONTAL_ALIGNMENT_LEFT)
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
		draw_rect(Rect2(404,62,472,4),ink)
		draw_rect(Rect2(640-236*fraction,62,472*fraction,4),gold)
		for side in 2:
			draw_rect(Rect2(1274*side,0,6,764),gold)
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
		draw_rect(Rect2(404,55,472,36),ink)
		caption(404,79,472,"CROSS   Scorecard     SHARE   Rematch" if pad else "ENTER   Scorecard     R   Rematch",16,gold)
	if msg!="":
		draw_rect(Rect2(404,16,472,39),ink)
		caption(404,42,472,msg,18,gold if ready else Color.WHITE)
