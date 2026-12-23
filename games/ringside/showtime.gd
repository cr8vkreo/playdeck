extends Control
# The two scenes around a fight: each fighter is introduced before the bout,
# and the winner gets a moment after it. Any button moves on.
const R=preload("roster.gd")
const GOLD:=Color("ffca64")
const PALE:=Color("c3cfdf")
enum {IDLE,INTRO,OUTRO}
const SHOT:=330      # ticks per introduction
const FINISH:=390
# A few punches for the camera: [tick, punch, modifiers].
const MOVES:=[
	[[70,0,0],[88,0,0],[106,1,0]],
	[[70,2,0],[96,3,4]],
	[[66,0,0],[84,1,0],[104,2,0],[128,5,0]],
	[[78,5,4],[122,2,0]]]
var scene
var stage:=IDLE
var shot:=0
var t:=0
var ids:=[0,1]
var done:=false      # the finish scene has been shown
var winner:=0
var forced:=false    # tests turn the scenes on without a screen
var bold:=FontVariation.new()
var poster:=FontVariation.new()

func _ready():
	scene=get_parent().get_parent()
	mouse_filter=MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_FULL_RECT)
	bold.base_font=ThemeDB.fallback_font
	bold.variation_embolden=0.62
	poster.base_font=ThemeDB.fallback_font
	poster.variation_embolden=1.25
	poster.variation_transform=Transform2D(Vector2(0.88,0),Vector2(0.13,1),Vector2.ZERO)
	hide()

func clear():
	stage=IDLE
	done=false
	t=0
	hide()
	for f in [scene.a,scene.b]: f.visible=true

# ---- Introductions ---------------------------------------------------------

func introduce(blue:int,red:int):
	# Starts on the next fight tick. An online match never gets there: it
	# drives the ring itself and clears this first.
	ids=[blue,red]
	stage=INTRO
	shot=-1

func cut(next:int):
	shot=next
	t=0
	scene.overlay.hide()
	for i in 2:
		var f=[scene.a,scene.b][i]
		f.reset_state()
		f.position=Vector3(-0.55 if i==0 else 0.55,0,0)
		f.rotation.y=0.0 if i==0 else PI
		f.get_child(0).plant(f)
		f.visible=i==shot
	scene.fx.play_clip("swish" if scene.fx.has_clip("swish") else "air",-12,0.8)
	scene.fade(0.4)

func skip():
	if t<18: return
	if stage==INTRO:
		if shot==0: cut(1)
		else: finish_intro()
	elif stage==OUTRO: finish_outro()

func finish_intro():
	clear()
	scene.reset()
	scene.present()
	scene.open_card()

# ---- After the fight -------------------------------------------------------

func celebrate():
	stage=OUTRO
	t=0
	winner=0 if scene.circuit.result>0 else 1
	scene.overlay.hide()
	show()
	scene.fade(0.5)

# Not for draws, drills or test runs without a screen.
func wanted() -> bool:
	return stage==IDLE and not done and scene.mode in [0,2] and scene.circuit.result!=0 and (forced or DisplayServer.get_name()!="headless")

func finish_outro():
	stage=IDLE
	done=true
	hide()

# One physics tick of whichever scene is running.
func advance():
	if stage==INTRO and shot<0:
		show()
		cut(0)
	t+=1
	if stage==INTRO: play_intro()
	else: play_outro()
	queue_redraw()

func play_intro():
	var f=[scene.a,scene.b][shot]
	var foe=[scene.b,scene.a][shot]
	var attack:=-1
	var flags:=0
	for move in MOVES[ids[shot]%4]:
		if move[0]==t:
			attack=move[1]
			flags=move[2]
	f.step(foe,Vector3.ZERO,attack,flags)
	f.gas=100
	f.cheer=smoothstep(178,205,t)*(1.0-smoothstep(300,325,t))
	scene.present()
	var k:=t/float(SHOT)
	var side:=1.0 if shot==0 else -1.0
	frame_up(f,lerpf(0.98,0.42,smoothstep(0,1,k))*side,lerpf(2.6,2.35,k)+1.15*f.cheer,lerpf(1.0,1.4,k),1.17+0.12*f.cheer,(0.52+0.22*f.cheer)*side)
	if t>=SHOT: skip()

func play_outro():
	var f=[scene.a,scene.b][winner]
	f.breath+=0.075
	f.reaction_age+=1
	f.guard_pose=move_toward(f.guard_pose,0.0,0.05)
	f.cover=move_toward(f.cover,0.0,0.05)
	f.cheer=smoothstep(12,50,t)
	scene.present()
	var k:=t/float(FINISH)
	frame_up(f,lerpf(-1.3,-0.8,smoothstep(0,1,k)),lerpf(4.5,5.0,k),lerpf(1.3,1.9,k),1.0,0.25,4.7)
	if t>=FINISH: finish_outro()

# Films one fighter from the front. aside leaves room for the text.
func frame_up(f,angle:float,distance:float,height:float,aim:float,aside:float,edge:=2.95):
	var facing:Vector3=f.basis.x.rotated(Vector3.UP,angle)
	var spot:Vector3=f.position
	var eye:=spot+facing*distance
	# Beyond the ropes the near side of the ring is hidden, see cull().
	eye.x=clampf(eye.x,-edge,edge)
	eye.z=clampf(eye.z,-edge,edge)
	eye.y=height
	var right:=(spot-eye).cross(Vector3.UP).normalized()
	scene.cam.global_position=eye
	scene.cam.look_at(Vector3(spot.x,aim,spot.z)-right*aside)
	scene.cull()

# ---- Drawing ---------------------------------------------------------------

func label(x,y,s,size_px,color=Color.WHITE,font=ThemeDB.fallback_font,align=HORIZONTAL_ALIGNMENT_LEFT,w=-1):
	draw_string(font,Vector2(x,y),s,align,w,size_px,color)

func bars():
	var h:=54.0*smoothstep(0,20,t)
	draw_rect(Rect2(0,0,1280,h),Color.BLACK)
	draw_rect(Rect2(0,800-h,1280,h),Color.BLACK)
	if t>18: label(0,782,"PRESS ANY BUTTON TO SKIP",14,Color("8c9ab0"),bold,HORIZONTAL_ALIGNMENT_CENTER,1280)

func _draw():
	if stage==INTRO: draw_intro()
	elif stage==OUTRO: draw_outro()

func draw_intro():
	var id:int=ids[shot]
	var ink:=Color(R.INK[id])
	var corner:=Color("50b3ff") if shot==0 else Color("ff5f58")
	var slide:=ease(clampf((t-6)/26.0,0,1),0.3)
	# Blue reads from the left, Red from the right.
	var x:=70.0-(1.0-slide)*160 if shot==0 else 730.0+(1.0-slide)*160
	var w:=490.0
	var dark:=Color(0.02,0.04,0.08,0.86*slide)
	var clear_ink:=Color(dark,0)
	if shot==0: draw_polygon(PackedVector2Array([Vector2(0,0),Vector2(470,0),Vector2(690,0),Vector2(690,800),Vector2(470,800),Vector2(0,800)]),PackedColorArray([dark,dark,clear_ink,clear_ink,dark,dark]))
	else: draw_polygon(PackedVector2Array([Vector2(1280,0),Vector2(810,0),Vector2(590,0),Vector2(590,800),Vector2(810,800),Vector2(1280,800)]),PackedColorArray([dark,dark,clear_ink,clear_ink,dark,dark]))
	draw_rect(Rect2(x,150,64*slide,6),corner)
	label(x,180,"BLUE CORNER" if shot==0 else "RED CORNER",18,corner,bold)
	label(x-4,276,R.NAMES[id],92,Color.WHITE,poster)
	label(x,314,R.FULL[id],22,ink.lightened(0.3),bold)
	label(x,345,R.STYLE[id]+"     /     "+R.HOME[id],17,PALE)
	var show_bio:=clampf((t-34)/24.0,0,1)
	draw_multiline_string(ThemeDB.fallback_font,Vector2(x,392),R.BIO[id],HORIZONTAL_ALIGNMENT_LEFT,w,21,5,Color(1,1,1,show_bio))
	for k in 4:
		var y:=560.0+k*38
		label(x,y,R.STAT_NAMES[k],15,PALE,bold)
		for n in 5:
			var fill:=clampf((t-60-k*10-n*5)/8.0,0,1)
			var lit:bool=n<R.PIPS[id][k]
			draw_rect(Rect2(x+170+n*58,y-13,50,12),Color("26354b"))
			if lit: draw_rect(Rect2(x+170+n*58,y-13,50*fill,12),ink.lightened(0.12))
	bars()

func headline() -> String:
	var loser=scene.b if winner==0 else scene.a
	if loser.out_cold: return "COUNTED OUT"
	if scene.bare: return (scene.a if winner==0 else scene.b).finish
	return "KNOCKOUT" if scene.circuit.knockout else "WIN ON POINTS"

func draw_outro():
	var id:int=0 if scene.names[winner]==R.NAMES[0] else maxi(0,R.NAMES.find(scene.names[winner]))
	var corner:=Color("50b3ff") if winner==0 else Color("ff5f58")
	var slide:=ease(clampf((t-14)/26.0,0,1),0.3)
	var clear_ink:=Color(0.02,0.04,0.08,0)
	var dark:=Color(0.02,0.04,0.08,0.9*slide)
	draw_polygon(PackedVector2Array([Vector2(0,0),Vector2(380,0),Vector2(640,0),Vector2(640,800),Vector2(380,800),Vector2(0,800)]),PackedColorArray([dark,dark,clear_ink,clear_ink,dark,dark]))
	var x:=70.0-(1.0-slide)*160
	draw_rect(Rect2(x,286,64*slide,6),corner)
	label(x,328,headline(),24,Color(GOLD,slide),bold)
	label(x-4,424,scene.names[winner],92,Color(1,1,1,slide),poster)
	label(x-4,500,"WINS",64,Color(corner.lightened(0.3),slide),poster)
	var clock:String=scene.Circuit.clock(scene.circuit.elapsed-scene.E.ROUND*(scene.round_no-1) if not scene.bare else scene.circuit.elapsed)
	label(x,544,"%s     /     %s"%["BARE KNUCKLE" if scene.bare else "ROUND %d"%scene.round_no,clock],18,Color(PALE,slide),bold)
	if t>70: draw_multiline_string(ThemeDB.fallback_font,Vector2(x,592),"“"+R.WORDS[id]+"”",HORIZONTAL_ALIGNMENT_LEFT,380,23,3,Color(1,1,1,clampf((t-70)/20.0,0,1)))
	bars()
