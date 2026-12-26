extends Control
# Everything around a fight. Before the first bell both fighters walk out and
# are announced, the round card goes round the ring and they touch gloves.
# Between rounds the card comes back. The winner gets a moment at the end.
#
# The part before the bell is counted by the ring (show_ticks). Whatever it
# does to a fighter depends on that count alone, so online both sides agree.
const R=preload("roster.gd")
const U=preload("ui.gd")
const W=preload("wardrobe.gd")
const Model=preload("model.gd")
const Fighter=preload("fighter.gd")
const GOLD:=U.GOLD
const PALE:=U.PALE
enum {IDLE,INTRO,OUTRO}
const WALK:=300         # on the way to the ring
const SHOT:=880         # the whole introduction of one fighter
const GIRL:=230         # the round card
const TOUCH:=190        # touching gloves
const TOTAL:=SHOT*2+GIRL+TOUCH
const FINISH:=390
const PACE:=1.18        # metres a second on the walk
const HALL:=Vector3(0,0,60)  # the walkout stands well away from the ring
# A few punches for the camera: [tick, punch, modifiers].
const MOVES:=[
	[[50,0,0],[68,0,0],[86,1,0],[180,2,0],[204,3,0]],
	[[50,2,0],[76,3,4],[170,0,0],[188,1,0]],
	[[46,0,0],[64,1,0],[84,2,0],[108,5,0],[190,4,4]],
	[[58,5,4],[102,2,0],[176,0,0],[194,3,4]]]
# Four of them share the card (looks.gd CREW). Their heights, against six feet.
const HEIGHTS:=[0.900,0.885,0.875,0.905]
var scene
var stage:=IDLE
var shot:=0
var t:=0
var done:=false      # the finish scene has been shown
var winner:=0
var forced:=false    # tests turn the scenes on without a screen
var hall:Node3D
var hall_ink:=[]
var sign_text:Label3D
var hostess:Fighter
var board:Node3D
var number:Label3D
var card_round:=0

func _ready():
	scene=get_parent().get_parent()
	mouse_filter=MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_FULL_RECT)
	hide()

func clear():
	stage=IDLE
	done=false
	t=0
	card_round=0
	hide()
	if lamp: lamp.hide()
	if hall: hall.hide()
	if hostess: hostess.hide()
	for f in [scene.a,scene.b]:
		f.visible=true
		f.cheer=0.0
		f.get_child(0).relax()

# Built while the fight card is up, so that nothing stalls later.
func prepare():
	if DisplayServer.get_name()=="headless": return
	if not hall: build_hall()
	if not hostess: build_hostess()

# ---- The walkout -----------------------------------------------------------

func neon(node:MeshInstance3D):
	var mat:=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	node.material_override=mat
	hall_ink.append(mat)

func flat(node:MeshInstance3D,ink:String):
	var mat:=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color=Color(ink)
	node.material_override=mat

# A warm light that travels with the camera, so that faces read in every
# venue while the cards are up.
var lamp:OmniLight3D
func shine(power:float):
	if not lamp:
		lamp=OmniLight3D.new()
		lamp.light_color=Color("ffdcb8")
		lamp.omni_range=9.0
		lamp.omni_attenuation=0.7
		lamp.shadow_enabled=false
		scene.add_child(lamp)
	lamp.visible=true
	lamp.light_energy=power
	lamp.global_position=scene.cam.global_position+Vector3(0,0.9,0)+scene.cam.global_basis.x*0.7

func build_hall():
	hall=Node3D.new()
	hall.position=HALL
	scene.add_child(hall)
	var set_piece:=Model.new()
	hall.add_child(set_piece)
	var dark:=Color("0b0d14")
	set_piece.piece("floor",Vector3(0,-0.06,-2),Vector3(3.4,0.12,18),Color("12151e"),true)
	flat(set_piece.piece("ground",Vector3(0,-0.75,-2),Vector3(30,0.1,24),dark,true),"05060a")
	flat(set_piece.piece("wall",Vector3(0,3.2,3.4),Vector3(26,9,0.3),dark,true),"0a0d16")
	flat(set_piece.piece("mouth",Vector3(0,1.35,3.2),Vector3(2.5,2.75,0.12),dark,true),"020204")
	for s in [-1,1]:
		set_piece.piece("rail%d"%s,Vector3(s*1.95,0.42,-3),Vector3(0.12,0.98,15),Color("1a1e2a"),true)
		neon(set_piece.piece("edge%d"%s,Vector3(s*1.68,0.012,-2),Vector3(0.045,0.02,18),Color.BLACK,true))
		neon(set_piece.piece("top%d"%s,Vector3(s*1.95,0.93,-3),Vector3(0.14,0.035,15),Color.WHITE,true))
		neon(set_piece.piece("post%d"%s,Vector3(s*1.36,1.42,3.1),Vector3(0.1,2.95,0.1),Color.RED,true))
		for k in 3: neon(set_piece.piece("bar%d%d"%[s,k],Vector3(s*(3.0+k*1.5),2.6+0.5*k,3.15),Vector3(0.09,3.4+0.9*k,0.08),Color.BLUE,true))
		var stand:=Model.new()
		hall.add_child(stand)
		stand.rotation.y=-s*PI/2
		stand.position=Vector3(-s*3.1,-0.55,-3)
		var fans:=preload("fans.gd").new()
		var rng:=RandomNumberGenerator.new()
		rng.seed=20+s
		fans.rows(rng,4,-5.3,0.2,7.4,0.28,Color(0.50,0.52,0.62))
		stand.add_child(fans.node())
	neon(set_piece.piece("lintel",Vector3(0,2.9,3.1),Vector3(2.82,0.1,0.1),Color.GREEN,true))
	for i in 5: neon(set_piece.piece("strip%d"%i,Vector3(0,0.008,1.6-i*2.2),Vector3(3.1,0.012,0.05),Color.CYAN,true))
	flat(set_piece.piece("screen",Vector3(0,3.62,3.0),Vector3(5.6,1.15,0.12),dark,true),"03040a")
	neon(set_piece.piece("under",Vector3(0,3.03,2.98),Vector3(5.6,0.05,0.1),dark,true))
	neon(set_piece.piece("over",Vector3(0,4.21,2.98),Vector3(5.6,0.05,0.1),dark,true))
	sign_text=Label3D.new()
	sign_text.font=U.display()
	sign_text.font_size=190
	sign_text.pixel_size=0.006
	sign_text.outline_size=0
	sign_text.position=Vector3(0,3.62,2.92)
	sign_text.rotation.y=PI
	hall.add_child(sign_text)
	hall.hide()

func light_hall(index:int):
	if not hall: return
	var ink:=Color(R.card(index).ink)
	for mat in hall_ink: mat.albedo_color=ink.lightened(0.18)
	sign_text.text=scene.names[shot]
	sign_text.modulate=ink.lightened(0.45)
	sign_text.font_size=mini(140,1300/maxi(6,scene.names[shot].length()))

# ---- The round card --------------------------------------------------------

func build_hostess():
	hostess=Fighter.new()
	scene.add_child(hostess)
	hostess.pose_id=2
	var model:=Model.new()
	hostess.add_child(model)
	model.prepare(true)
	board=Node3D.new()
	hostess.add_child(board)
	var stock:=Model.new()
	board.add_child(stock)
	stock.piece("edge",Vector3.ZERO,Vector3(0.024,0.52,0.70),Color("e8b83f"),true)
	stock.piece("card",Vector3.ZERO,Vector3(0.03,0.48,0.66),Color("f5f2ea"),true)
	for s in [-1,1]:
		var label:=Label3D.new()
		label.font=U.display()
		label.pixel_size=0.0016
		label.outline_size=0
		label.modulate=Color("10131c")
		label.position=Vector3(s*0.019,0,0)
		label.rotation.y=s*PI/2
		label.name="side%d"%s
		board.add_child(label)
	hostess.hide()

# One lap past the camera with the card up. k runs in ticks.
func carry(k:int,round_no:int):
	if DisplayServer.get_name()=="headless" or scene.fx.silenced: return
	prepare()
	if card_round!=round_no:
		card_round=round_no
		var who:int=(scene.a.style_id+scene.b.style_id+round_no)%4
		hostess.get_child(0).dress(-2,false,who)
		hostess.tall=HEIGHTS[who]
		hostess.reset_state()
		hostess.breath=0.0
		hostess.bare=true
		for label in board.get_children():
			if label is Label3D:
				label.text="ROUND\n%d"%round_no
				label.font_size=128
	var model=hostess.get_child(0)
	var far:=k/60.0*0.86
	hostess.position=Vector3(-1.72+far,0,1.05)
	hostess.rotation.y=-0.42
	hostess.show()
	if k<=1: model.plant(hostess)
	model.walk=1.0
	model.carry=1.0
	model.gait=far*PI/0.6
	model.pose(hostess)
	board.position=Vector3(0.02,2.21+0.014*cos(model.gait*2.0),0)*hostess.tall
	board.rotation=Vector3(0,-0.62,0.04*sin(model.gait))
	var at:=hostess.position
	scene.cam.fov=36
	scene.cam.global_position=Vector3(lerpf(at.x,0.2,0.4)+0.7,1.35,4.95)
	scene.cam.look_at(Vector3(lerpf(at.x,0.1,0.3),1.25,0.6))
	shine(1.0)
	scene.cull()

# The last seconds of the rest, called by the ring after it drew the fighters.
func between(k:int):
	carry(k,scene.round_no+1)
	if k==20: scene.fx.say("round%d"%(scene.round_no+1))

func corners():
	for i in 2:
		var f=[scene.a,scene.b][i]
		var s:=-1.0 if i==0 else 1.0
		f.position=Vector3(s*2.1,0,-1.5)
		f.rotation.y=(0.0 if i==0 else PI)+s*0.35
		f.guard_pose=0.0
		f.cover=0.0
		f.get_child(0).plant(f)

# ---- Before the bell -------------------------------------------------------

const PARTS:=[0,WALK,SHOT,SHOT+WALK,SHOT*2,SHOT*2+GIRL]
func part_of(at:int) -> int:
	var p:=0
	while p<PARTS.size()-1 and at>=PARTS[p+1]: p+=1
	return p

# Skipping an introduction skips all of it.
func next_part(at:int) -> int:
	return [SHOT,SHOT,SHOT*2,SHOT*2,SHOT*2+GIRL,TOTAL][part_of(at)]

func since(at:int) -> int:
	return at-[0,0,SHOT,SHOT,SHOT*2,SHOT*2+GIRL][part_of(at)]

func play(at:int):
	var part:=part_of(at)
	var k:int=at-PARTS[part]
	stage=INTRO
	t=at
	shot=1 if part in [2,3] else 0
	if k==0: cut(part)
	match part:
		0,2: walk_out(k)
		1,3: tale(k)
		4: round_card(k)
		5: gloves(k)
	speak(part,k)
	visible=not scene.menu.visible
	queue_redraw()

func cut(part:int):
	shot=1 if part in [2,3] else 0
	for i in 2:
		var f=[scene.a,scene.b][i]
		f.reset_state()
		f.position=Vector3(-0.55 if i==0 else 0.55,0,0)
		f.rotation.y=0.0 if i==0 else PI
		f.visible=part>3 or i==shot
		f.get_child(0).plant(f)
	if hall: hall.visible=part in [0,2]
	if hostess: hostess.hide()
	card_round=0
	if scene.fx.silenced: return
	scene.overlay.hide()
	if part in [0,2]: light_hall(scene.who[shot])
	if part in [0,1,2,3]: scene.fx.play_clip("swish" if scene.fx.has_clip("swish") else "air",-12,0.8)
	scene.fade(0.4 if part!=5 else 0.3)

func speak(part:int,k:int):
	var id:int=scene.who[shot]
	match part:
		0,2:
			if k==14: scene.fx.say("blue" if part==0 else "red")
			if k==186: scene.fx.say("f%d"%id if id<R.CUSTOM else "custom")
			if k==40: scene.fx.cheer(0.7)
		4:
			if k==24: scene.fx.say("round1")
		5:
			if k==12: scene.fx.say("touch")

func walk_out(k:int):
	var f=[scene.a,scene.b][shot]
	var model=f.get_child(0)
	var far:=k/60.0*PACE
	f.position=HALL+Vector3(0,0,1.4-far)
	f.rotation.y=PI/2
	f.breath=k*0.04
	f.cheer=smoothstep(120,150,k)*(1.0-smoothstep(200,235,k))
	model.walk=1.0
	model.gait=far*PI/0.6
	scene.present()
	model.square(f)
	if not hall: return
	var u:=k/float(WALK)
	var side:=1.0 if shot==0 else -1.0
	var at:Vector3=f.position
	scene.cam.fov=40
	scene.cam.global_position=at+Vector3(side*lerpf(0.9,0.2,smoothstep(0,1,u)),lerpf(0.62,1.45,smoothstep(0,0.9,u)),-lerpf(4.5,3.1,u))
	scene.cam.look_at(at+Vector3(side*lerpf(0.55,0.5,u),lerpf(1.62,1.22,u),0))
	shine(0.95)
	scene.arena.hide()
	scene.venue.hide()
	scene.street.hide()

func tale(k:int):
	var f=[scene.a,scene.b][shot]
	var foe=[scene.b,scene.a][shot]
	scene.venue.show()
	var attack:=-1
	var flags:=0
	for move in MOVES[scene.who[shot]%4]:
		if move[0]==k:
			attack=move[1]
			flags=move[2]
	f.step(foe,Vector3.ZERO,attack,flags)
	f.gas=100
	f.cheer=smoothstep(300,330,k)*(1.0-smoothstep(440,470,k))
	scene.present()
	var u:=k/float(SHOT-WALK)
	var side:=1.0 if shot==0 else -1.0
	frame_up(f,lerpf(0.98,0.36,smoothstep(0,1,u))*side,(lerpf(2.6,2.35,u)+1.15*f.cheer)*lerpf(1.0,f.tall,0.7),lerpf(1.0,1.4,u),(1.17+0.12*f.cheer)*f.tall,(0.56+0.22*f.cheer)*side)
	shine(1.15)

func round_card(k:int):
	if k==0: corners()
	for f in [scene.a,scene.b]: f.breath+=0.05
	scene.present()
	scene.axis=Vector3.RIGHT
	carry(k,1)

# Out to the middle, both gloves out, and back to your own side.
func gloves(k:int):
	var near:float=0.545*(scene.a.tall+scene.b.tall)*0.5
	var off:float=lerpf(1.12,near,smoothstep(0,78,k))+(0.69-near)*smoothstep(128,TOUCH-14,k)
	var reach:=smoothstep(66,86,k)*(1.0-smoothstep(112,130,k))
	for i in 2:
		var f=[scene.a,scene.b][i]
		f.position=Vector3(off*(-1 if i==0 else 1),0,0)
		f.rotation.y=0.0 if i==0 else PI
		if k==0: f.get_child(0).plant(f)
		f.breath+=0.06
		f.guard_pose=smoothstep(120,TOUCH-20,k)*0.9
		f.cover=f.guard_pose
		var model=f.get_child(0)
		model.touch=reach
		model.touch_at=Vector3(0,1.30*(scene.a.tall+scene.b.tall)*0.5+0.02*sin(k*0.5)*reach,0)
	scene.axis=Vector3.RIGHT
	scene.present()
	if k==88:
		scene.fx.play_clip("tap" if scene.fx.has_clip("tap") else "guard",-5,0.85)
		scene.fx.play_clip("guard",-13,1.1)
	var u:=smoothstep(0,1,k/float(TOUCH))
	scene.cam.fov=scene.cam.lens
	scene.cam.global_position=Vector3(lerpf(-0.85,-0.38,u),lerpf(1.5,1.74,u),lerpf(3.4,4.2,smoothstep(0.45,1,u)))
	shine(0.7*(1.0-smoothstep(TOUCH-40,TOUCH,k)))
	scene.cam.look_at(Vector3(lerpf(0.0,-0.02,u),lerpf(1.22,0.98,smoothstep(0.45,1,u)),0))
	scene.cull()

func skip():
	if stage==OUTRO and t>=18: finish_outro()

# ---- After the fight -------------------------------------------------------

func celebrate():
	stage=OUTRO
	t=0
	winner=0 if scene.circuit.result>0 else 1
	scene.overlay.hide()
	show()
	scene.fade(0.5)
	scene.fx.say("winner")
	scene.fx.later.append([170,winner,"w"])

# Not for draws, drills or test runs without a screen.
func wanted() -> bool:
	return stage==IDLE and not done and scene.mode in [0,2] and scene.circuit.result!=0 and (forced or DisplayServer.get_name()!="headless")

func finish_outro():
	stage=IDLE
	done=true
	hide()

# One physics tick of the winner's scene.
func advance():
	t+=1
	play_outro()
	queue_redraw()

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
	shine(1.0)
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

func bars(k:int):
	var h:=54.0*smoothstep(0,20,k)
	draw_rect(Rect2(0,0,1280,h),Color.BLACK)
	draw_rect(Rect2(0,800-h,1280,h),Color.BLACK)
	if k<=18 or scene.watched: return
	var words:=asking() if scene.online_side>=0 else "Press any button to skip"
	# The launcher keeps the last strip of the screen for itself online.
	U.text(self,0,738 if scene.online_side>=0 else 779,words,17,PALE,null,HORIZONTAL_ALIGNMENT_CENTER,1280)

# Online both have to press. Who already did?
func asking() -> String:
	var key:String=U.Signs.word("Cross") if U.on_pad() else "J"
	if scene.keen[scene.online_side]: return "Waiting for the other corner to skip"
	if scene.keen[1-scene.online_side]: return "The other corner wants to skip. Press %s"%key
	return "%s to skip, when both of you press it"%key

func _draw():
	if stage==INTRO:
		match part_of(t):
			0,2: draw_walk()
			1,3: draw_tale()
			4: draw_round()
			5: draw_gloves()
	elif stage==OUTRO: draw_outro()

func shade(on_left:bool,k:float,far:=470.0,near:=240.0):
	var dark:=Color(U.NIGHT,0.9*k)
	var clear_ink:=Color(U.NIGHT,0)
	U.scrim(self,Rect2(0 if on_left else 1280-far,0,far,800),dark,dark)
	U.scrim(self,Rect2(far if on_left else 1280-far-near,0,near,800),dark if on_left else clear_ink,clear_ink if on_left else dark)

func draw_walk():
	var k:int=t-PARTS[part_of(t)]
	var data:=R.card(scene.who[shot])
	var tale_of:=R.tale(scene.who[shot])
	var ink:=Color(data.ink)
	var corner:=U.BLUE if shot==0 else U.RED
	var slide:=ease(clampf((k-26)/30.0,0,1),0.25)*(1.0-smoothstep(WALK-18,WALK,k))
	U.veil(self,Rect2(0,470,1280,276),Color(U.NIGHT,0),Color(U.NIGHT,0.92*slide))
	var left:=shot==0
	var edge:=HORIZONTAL_ALIGNMENT_LEFT if left else HORIZONTAL_ALIGNMENT_RIGHT
	var x:=70.0-(1.0-slide)*140 if left else 610.0+(1.0-slide)*140
	U.slab(self,Rect2(x if left else x+600-196,566,196*slide,30),corner,0.3)
	U.text(self,x+4 if left else x+600-192,588,"BLUE CORNER" if left else "RED CORNER",17,Color(U.NIGHT,slide),U.bold(),HORIZONTAL_ALIGNMENT_CENTER,192)
	U.title(self,x,690,data.name,112,Color(1,1,1,slide),600,edge)
	U.text(self,x,724,data.full+"   /   "+tale_of.record+"   /   "+data.home,20,Color(ink.lightened(0.4),slide),U.bold(),edge,600)
	bars(k)

func draw_tale():
	var k:int=t-PARTS[part_of(t)]
	var id:int=scene.who[shot]
	var data:=R.card(id)
	var tale_of:=R.tale(id)
	var ink:=Color(data.ink)
	var corner:=U.BLUE if shot==0 else U.RED
	var slide:=ease(clampf((k-6)/26.0,0,1),0.25)
	# Blue reads from the left, Red from the right.
	var x:=70.0-(1.0-slide)*160 if shot==0 else 730.0+(1.0-slide)*160
	shade(shot==0,slide)
	# The name again, huge and faint, sliding across behind everything.
	U.text(self,(40.0 if shot==0 else 560.0)-k*0.3,220,data.name,210,Color(1,1,1,0.05*slide),U.display())
	U.slab(self,Rect2(x,104,5,88),corner,0.0)
	U.title(self,x+18,176,data.name,104,Color.WHITE,460)
	U.text(self,x+20,212,data.full+"   /   "+data.style,21,ink.lightened(0.3),U.bold())
	tape(self,x,238,tale_of.tape,clampf((k-20)/40.0,0,1),ink)
	U.paragraph(self,x,352,480,data.bio,22,Color(1,1,1,clampf((k-60)/24.0,0,1)),4)
	for i in tale_of.facts.size():
		var show_fact:=clampf((k-130-i*70)/24.0,0,1)
		U.slab(self,Rect2(x,470+i*44,18*show_fact,4),GOLD,0.4)
		U.text(self,x+28,480+i*44,tale_of.facts[i],19,Color(GOLD,show_fact),U.medium())
	for i in 4:
		var y:=578.0+i*36
		U.text(self,x,y,R.STAT_NAMES[i],17,PALE,U.bold())
		U.pips(self,x+150,y-13,data.pips[i]*clampf((k-90-i*10)/34.0,0,1),ink.lightened(0.12),54,13)
	bars(k)

# Record, height, reach and weight in a row of boxes. Also on the select page.
static func tape(on:CanvasItem,x:float,y:float,cells:Array,k:float,ink:Color,wide:=480.0,tall:=64.0):
	var w:=(wide-8.0*(cells.size()-1))/cells.size()
	for i in cells.size():
		var a:=clampf(k*cells.size()-i*0.6,0,1)
		var r:=Rect2(x+i*(w+8),y,w,tall)
		on.draw_rect(r,Color(U.PANEL,0.86*a))
		on.draw_rect(Rect2(r.position,Vector2(w,3)),Color(ink,a))
		U.text(on,r.position.x,y+tall*0.34,cells[i][0],int(tall*0.2),Color(PALE,a),U.bold(),HORIZONTAL_ALIGNMENT_CENTER,w)
		U.text(on,r.position.x,y+tall*0.82,cells[i][1],U.fit(cells[i][1],w-8,int(tall*0.44),U.display()),Color(1,1,1,a),U.display(),HORIZONTAL_ALIGNMENT_CENTER,w)

func draw_round():
	var k:int=t-PARTS[4]
	banner("ROUND 1","BARE KNUCKLE" if scene.bare else "OF %d"%scene.E.ROUNDS,k,GIRL)
	bars(k)

# The same words between rounds, drawn by display.gd.
func board_words(on:CanvasItem,big:String,small:String,k:int,long:int):
	banner(big,small,k,long,on)
	var pad:=U.on_pad()
	on.draw_rect(Rect2(0,746,1280,54),Color.BLACK)
	U.text(on,0,779,"%s to continue"%(U.Signs.word("Cross") if pad else "Enter"),17,PALE,null,HORIZONTAL_ALIGNMENT_CENTER,1280)

func banner(big:String,small:String,k:int,long:int,on:CanvasItem=self):
	var a:=smoothstep(10,34,k)*(1.0-smoothstep(long-22,long,k))
	U.veil(on,Rect2(0,540,1280,206),Color(U.NIGHT,0),Color(U.NIGHT,0.9*a))
	U.title(on,70-(1.0-a)*90,716,big,108,Color(1,1,1,a))
	U.slab(on,Rect2(72,728,230*a,5),Color(GOLD,a),0.4)
	U.text(on,0,716,small,26,Color(PALE,a),U.wide(),HORIZONTAL_ALIGNMENT_RIGHT,1208)

func draw_gloves():
	var k:int=t-PARTS[5]
	banner("TOUCH GLOVES","THEN COME OUT FIGHTING",k,TOUCH-24)
	bars(k)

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
	bars(t)
