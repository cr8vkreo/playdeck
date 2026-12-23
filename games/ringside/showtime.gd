extends Control
# The two scenes around a fight: each fighter is introduced before the bout,
# and the winner gets a moment after it. Any button moves on.
const R=preload("roster.gd")
const U=preload("ui.gd")
const GOLD:=U.GOLD
const PALE:=U.PALE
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

func _ready():
	scene=get_parent().get_parent()
	mouse_filter=MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_FULL_RECT)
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

func bars():
	var h:=54.0*smoothstep(0,20,t)
	draw_rect(Rect2(0,0,1280,h),Color.BLACK)
	draw_rect(Rect2(0,800-h,1280,h),Color.BLACK)
	if t>18: U.text(self,0,779,"Press any button to skip",17,PALE,null,HORIZONTAL_ALIGNMENT_CENTER,1280)

func _draw():
	if stage==INTRO: draw_intro()
	elif stage==OUTRO: draw_outro()

func shade(on_left:bool,k:float,far:=470.0,near:=240.0):
	var dark:=Color(U.NIGHT,0.9*k)
	var clear_ink:=Color(U.NIGHT,0)
	U.scrim(self,Rect2(0 if on_left else 1280-far,0,far,800),dark,dark)
	U.scrim(self,Rect2(far if on_left else 1280-far-near,0,near,800),dark if on_left else clear_ink,clear_ink if on_left else dark)

func draw_intro():
	var data:=R.card(ids[shot])
	var ink:=Color(data.ink)
	var corner:=U.BLUE if shot==0 else U.RED
	var slide:=ease(clampf((t-6)/26.0,0,1),0.25)
	# Blue reads from the left, Red from the right.
	var x:=70.0-(1.0-slide)*160 if shot==0 else 730.0+(1.0-slide)*160
	shade(shot==0,slide)
	# The name again, huge and faint, sliding across behind everything.
	U.text(self,(40.0 if shot==0 else 560.0)-t*0.35,250,data.name,210,Color(1,1,1,0.05*slide),U.display())
	U.slab(self,Rect2(x,150,150*slide,30),corner,0.3)
	U.text(self,x+4,172,"BLUE CORNER" if shot==0 else "RED CORNER",17,U.NIGHT,U.bold(),HORIZONTAL_ALIGNMENT_CENTER,150)
	U.title(self,x-4,288,data.name,124,Color.WHITE,480)
	U.text(self,x,324,data.full,26,ink.lightened(0.3),U.display())
	U.text(self,x,354,data.style+"   /   "+data.home,20,PALE)
	U.paragraph(self,x,404,480,data.bio,24,Color(1,1,1,clampf((t-34)/24.0,0,1)),4)
	for k in 4:
		var y:=566.0+k*38
		U.text(self,x,y,R.STAT_NAMES[k],17,PALE,U.bold())
		U.pips(self,x+150,y-13,data.pips[k]*clampf((t-60-k*10)/34.0,0,1),ink.lightened(0.12),54,13)
	bars()

func headline() -> String:
	var loser=scene.b if winner==0 else scene.a
	if loser.out_cold: return "COUNTED OUT"
	if scene.bare: return (scene.a if winner==0 else scene.b).finish
	return "KNOCKOUT" if scene.circuit.knockout else "WIN ON POINTS"

func draw_outro():
	var id:int=scene.who[winner]
	var corner:=U.BLUE if winner==0 else U.RED
	var slide:=ease(clampf((t-14)/26.0,0,1),0.25)
	shade(true,slide,380,280)
	var x:=70.0-(1.0-slide)*160
	U.slab(self,Rect2(x+6,270,90*slide,5),corner,0.4)
	U.text(self,x,318,headline(),30,Color(GOLD,slide),U.wide())
	U.title(self,x-4,424,scene.names[winner],120,Color(1,1,1,slide),470)
	U.title(self,x-4,506,"WINS",84,Color(corner.lightened(0.2),slide))
	var clock:String=scene.Circuit.clock(scene.circuit.elapsed-scene.E.ROUND*(scene.round_no-1) if not scene.bare else scene.circuit.elapsed)
	U.text(self,x,548,"%s   /   %s"%["BARE KNUCKLE" if scene.bare else "ROUND %d"%scene.round_no,clock],20,Color(PALE,slide),U.bold())
	if t>70: U.paragraph(self,x,598,400,"“"+R.card(id).words+"”",25,Color(1,1,1,clampf((t-70)/20.0,0,1)),3)
	bars()
