extends Node3D
const DARK = Color("121521")
const WHITE = Color("fff5dc")
var parts := {}
var materials := {}

func piece(key,p:Vector3,size:Vector3,color:Color,box=false):
	if not parts.has(key):
		var m := MeshInstance3D.new()
		if box: m.mesh = BoxMesh.new()
		else:
			var ball := SphereMesh.new()
			ball.radial_segments = 12
			ball.rings = 7
			m.mesh = ball
		if not materials.has(color):
			var mat := StandardMaterial3D.new()
			mat.albedo_color = color
			mat.roughness = 0.55
			materials[color] = mat
		m.material_override = materials[color]
		add_child(m)
		parts[key] = m
	var obj = parts[key]
	obj.position = p
	obj.scale = size
	return obj

# Feet stay anchored in world space until the next step. The foot in the
# direction of travel opens the stance, then its partner restores the base.
var soles := [Vector3.ZERO,Vector3.ZERO]
var swinging := -1
var progress := 0.0
var origin := Vector3.ZERO
var landing := Vector3.ZERO
var initialized := false
var face_pivot:Node3D

var joints:=PackedVector3Array()
var fall
var foot_yaw:=[0.0,0.0]
var heel:=[0.0,0.0]
var sway:=0.0
var spring:=Vector3.ZERO
var drift:=Vector3.ZERO
var kit_meshes:={}
var rig:={}
var blue:=false
var shadow_nodes:=[]
# Speed smear behind the punching glove. Cosmetic only.
var smear:MeshInstance3D
var smear_mat:=ShaderMaterial.new()
var last_glove:=[Vector3.ZERO,Vector3.ZERO]

func prepare(is_blue:bool):
	smear=MeshInstance3D.new()
	var tube:=SphereMesh.new()
	tube.radial_segments=8
	tube.rings=6
	smear.mesh=tube
	smear_mat.shader=preload("smear.gdshader")
	smear.material_override=smear_mat
	smear.visible=false
	add_child(smear)
	blue=is_blue
	outfit=-2 if blue else 0
	joints.resize(15)
	face_pivot=Node3D.new()
	add_child(face_pivot)
	# The pieces are joints only: flesh.gd hangs the body on them. The gloves and
	# whatever is on the head are rigid, so they are drawn right here.
	for key in ["head","body","hip","neck"]: add_piece(key,face_pivot if key=="head" else self)
	for i in 2:
		for key in ["arm","fore","leg","shin","boot","glove"]: add_piece(key+str(i),self)
	flesh=preload("flesh.gd").new()
	flesh.model=self
	add_child(flesh)
	put_on(body_for(-1 if blue else 0,false))
	for i in 5:
		var shadow:=MeshInstance3D.new()
		shadow.mesh=PlaneMesh.new()
		shadow.mesh.size=Vector2.ONE
		var mat:=ShaderMaterial.new()
		mat.shader=preload("contact.gdshader")
		shadow.material_override=mat
		add_child(shadow)
		shadow_nodes.append(shadow)

var outfit=0
# Built bodies are kept, so flipping through the roster is instant after the
# first time. Shared by both corners and the portraits.
static var shelf:={}
static func body_for(look:int,alt:bool,data=null) -> Dictionary:
	var tag=str(look)+str(alt)+(str(data) if data!=null else "")
	if not shelf.has(tag):
		if shelf.size()>=30: shelf.erase(shelf.keys()[0])
		shelf[tag]=preload("flesh.gd").build(preload("looks.gd").spec(look,data,alt))
	return shelf[tag]

static func forget(look:int,data):
	for alt in [false,true]: shelf.erase(str(look)+str(alt)+str(data))

# look -1 is Brass, 0 and up the others. alt swaps the kit colour for a mirror
# match. data is a wardrobe look and replaces the numbered one.
func dress(look:int,alt:=false,data=null):
	var wanted=str(look)+str(alt)+(str(data) if data!=null else "")
	if str(outfit)==wanted: return
	outfit=wanted
	blue=look<0 or data!=null
	put_on(body_for(look,alt,data))

func put_on(kit:Dictionary):
	kit_meshes=kit
	robot=kit.robot
	flesh.wear(kit)
	rig.head.mesh=kit.hair
	for i in 2: rig["glove"+str(i)].mesh=kit["glove"+str(i)]
	shown_wear=Vector2(-1,-1)

var robot:=false
var flesh

func add_piece(id:String,parent:Node3D):
	var node:=MeshInstance3D.new()
	parent.add_child(node)
	rig[id]=node

func stance(f,i:int) -> Vector3:
	var side := 1 if i else -1
	return f.to_global(Vector3(side*(0.254 if f.style_id==8 else -0.254),0.076,side*0.167)*f.tall)

func plant(f):
	fall=null
	swinging=-1
	progress=0
	sway=0
	drift=Vector3.ZERO
	spring=Vector3.ZERO
	raised=0.0
	relax()
	for i in 2:
		soles[i]=stance(f,i)
		foot_yaw[i]=f.rotation.y+(-0.67 if i else 0.13)
		heel[i]=0.0
	initialized=true

func feet(f):
	if not initialized: plant(f)
	if fall: return
	var travel:Vector3=(f.velocity+f.impulse).limit_length(2.38 if f.hop>=0 else 1.86)
	var speed:=travel.length()
	if swinging<0:
		var worst:=0.112
		for i in 2:
			var delta:Vector3=stance(f,i)-soles[i]
			var lead:float=(stance(f,i)-f.position).dot(travel)
			var score:=delta.length()+lead*0.14
			if score>worst:
				swinging=i
				worst=score
		if swinging>=0:
			progress=0
			origin=soles[swinging]
			landing=stance(f,swinging)+travel*0.152
	if swinging>=0:
		progress=minf(1,progress+0.087+speed*0.034)
		if progress<0.68: landing=landing.lerp(stance(f,swinging)+travel*0.118,0.2)
		var arc:=sin(PI*progress)
		var side:=1 if swinging else -1
		var step:Vector3=origin.lerp(landing,smoothstep(0,1,progress))
		step+=f.basis*Vector3(0,arc*((0.076 if f.hop>=0 else 0.037)+speed*0.011),side*0.024*arc)
		soles[swinging]=step
		foot_yaw[swinging]=lerp_angle(foot_yaw[swinging],f.rotation.y+(-0.67 if swinging else 0.13),0.42)
		sway=lerpf(sway,-side*arc*0.045,0.28)
		if progress>=1: swinging=-1
	else: sway*=0.71

func frame(up:Vector3,across:Vector3) -> Basis:
	var y:=up.normalized()
	var x:=y.cross(across)
	if x.length_squared()<0.00001: x=y.cross(Vector3.RIGHT if absf(y.x)<0.8 else Vector3.BACK)
	x=x.normalized()
	return Basis(x,y,x.cross(y))

func bone(id,a:Vector3,b:Vector3,across:=Vector3.BACK,length_scale:=1.0):
	var d:=b-a
	if d.length_squared()<0.0001: return
	var basis3:=frame(d,across)
	basis3.y*=d.length()*length_scale
	rig[id].transform=Transform3D(basis3,a)

func launch(f):
	fall=preload("fall.gd").new()
	fall.launch(f,Transform3D(Basis.from_scale(Vector3.ONE*f.tall))*joints)
	raised=0.0
	swinging=-1
	if f.buckled: return   # a knockdown keeps sliding with the fight's own rules
	f.impulse=Vector3.ZERO
	f.velocity=Vector3.ZERO

# Puts the feet back under a fighter who is about to stand.
func square(f):
	swinging=-1
	for i in 2:
		soles[i]=stance(f,i)
		foot_yaw[i]=f.rotation.y+(-0.67 if i else 0.13)
		heel[i]=0.0

# How far a downed fighter has pushed up from the canvas, 0 to 1.
var raised:=0.0
func rise_goal(f) -> float:
	if not f.buckled or f.out_cold: return 0.0
	if f.got_up: return 1.0
	return 0.86*smoothstep(0.04,0.95,f.rise)

# Getting up, the way people do: roll onto the front, push up onto hands and
# knees, bring one foot through to a knee, then stand (the fighter's `knee`
# takes it from there). `kneeling` is where the last step has to end.
func climb(lying:PackedVector3Array,kneeling:PackedVector3Array,r:float) -> PackedVector3Array:
	var out:=PackedVector3Array()
	out.resize(lying.size())
	var spine:=(lying[1]-lying[0]).normalized()
	var way:=(spine*Vector3(1,0,1)).normalized()
	if way.length()<0.5: way=Vector3.RIGHT
	var right:=way.cross(Vector3.UP)
	var across:=(lying[9]-lying[3]).slide(spine)
	var over:float=across.signed_angle_to(right.slide(spine),spine) if across.length()>0.02 else 0.0
	var a:=smoothstep(0.0,0.30,r)
	var b:=smoothstep(0.22,0.56,r)
	var c:=smoothstep(0.54,1.0,r)
	var seat:=lying[0]*Vector3(1,0,1)
	var turned:=Basis(way,Vector3.UP,right).get_rotation_quaternion().slerp(Quaternion.IDENTITY,c)
	var spot:=(seat+way*0.22).lerp(Vector3(0.02,0,0),c)
	for i in lying.size():
		var p:=lying[0]+(lying[i]-lying[0]).rotated(spine,over*a)
		p.y=maxf(0.075,p.y+0.10*sin(PI*a))
		p=p.lerp(spot+turned*CRAWL[i],b)
		out[i]=p.lerp(kneeling[i],c)
	# The lead leg swings through instead of dragging.
	out[8].y+=0.09*sin(PI*c)
	out[7].y+=0.07*sin(PI*c)
	return out

# Hands and knees, facing +X.
const CRAWL:=[Vector3(-0.25,0.44,0),Vector3(0.21,0.54,0),Vector3(0.46,0.63,0),
	Vector3(0.21,0.55,-0.21),Vector3(0.29,0.32,-0.25),Vector3(0.39,0.095,-0.2),Vector3(-0.25,0.42,-0.105),Vector3(-0.21,0.085,-0.13),Vector3(-0.60,0.085,-0.13),
	Vector3(0.21,0.55,0.21),Vector3(0.29,0.32,0.25),Vector3(0.39,0.095,0.2),Vector3(-0.25,0.42,0.105),Vector3(-0.21,0.085,0.13),Vector3(-0.60,0.085,0.13)]

# ---- Outside the fight -----------------------------------------------------
# Walking, touching gloves and carrying the round card, 0 to 1 each. Set by
# showtime.gd and never read by the rules.
var walk:=0.0
var gait:=0.0
var touch:=0.0
var touch_at:=Vector3.ZERO
var carry:=0.0

func relax():
	walk=0.0
	touch=0.0
	carry=0.0

func bend(from:Vector3,to:Vector3,way:Vector3,limb:float,part:=0.5) -> Vector3:
	var d:=from.direction_to(to)
	return from.lerp(to,part)+way.slide(d).normalized()*sqrt(maxf(0.0004,limb-from.distance_squared_to(to)*0.25))

func stroll(f):
	var hip:=Vector3(0.01,0.862+0.016*cos(gait*2.0),(0.022+0.016*carry)*sin(gait))
	var chest:=hip+Vector3(0.045,0.462,-0.01*sin(gait))
	joints[0]=joints[0].lerp(hip,walk)
	joints[1]=joints[1].lerp(chest,walk)
	joints[2]=joints[2].lerp(chest+Vector3(0.062,0.302,0),walk)
	for i in 2:
		var s:=1 if i else -1
		var base:=3+6*i
		var p:=gait+(PI if i else 0.0)
		var foot:=Vector3(0.30*sin(p),0.076+0.10*maxf(0,cos(p)),s*(0.088-0.034*carry))
		var thigh:=hip+Vector3(0.025*sin(p),0,s*0.098)
		var shoulder:=chest+Vector3(-0.045*sin(p),0.033,s*(0.215 if blue else 0.234))
		var g:=shoulder+Vector3(0.10-0.20*sin(p),-0.50+0.05*absf(sin(p)),s*0.075)
		if f.cheer>0: g=g.lerp(salute(f,i,s),f.cheer)
		if carry>0: g=g.lerp(Vector3(chest.x+0.05,1.93,s*0.27),carry)
		joints[base]=joints[base].lerp(shoulder,walk)
		joints[base+1]=joints[base+1].lerp(bend(shoulder,g,Vector3(-0.8,-0.25,s*(0.35+carry)),0.082),walk)
		joints[base+2]=joints[base+2].lerp(g,walk)
		joints[base+3]=joints[base+3].lerp(thigh,walk)
		joints[base+4]=joints[base+4].lerp(bend(thigh,foot,Vector3(1,0,s*0.08),0.172),walk)
		joints[base+5]=joints[base+5].lerp(foot,walk)
		heel[i]=lerpf(heel[i],0.55*maxf(0,-sin(p))*maxf(0,cos(p+0.7)),walk)

func animate(f):
	var t:float=f.extension()
	var wind:float=f.load_up()
	var reaction:float=f.reaction()
	var hand:=1 if f.kind%2 else -1
	var limb:float=f.arm/f.tall
	# Hooks and power shots turn the hips and shoulders further through.
	var turn:float=0.74+(0.26 if f.kind in [2,3,8,9] else 0.0)+(0.12 if f.power else 0.0)
	var hooking:bool=f.shot() in [2,3] and (f.tick>=0 or f.cock>0.0)
	if hooking: turn+=0.16
	var yaw:float=hand*(t*turn-wind*(0.92 if hooking else 0.44))-f.twist*reaction
	var rise:float=f.drive_up()
	yaw+=hand*t*f.form*0.095+f.carry_hand*f.handoff()*f.carry_reach*0.8
	if f.block_style()==f.SHELL: yaw-=0.45*f.guard_pose*(1.0-t)
	yaw-=(f.shield_side*0.19+f.rib_side*0.24)*(1.0-t)
	if f.style_id==8: yaw+=0.22*(1.0-t)
	if f.fake: yaw+=0.32*f.gesture()
	yaw+=hand*f.follow_through()*0.32-f.lean.z*1.48
	# Damped follow on the torso and free hand. The head and striking
	# glove stay on the combat simulation's exact contact paths.
	if f.reaction_age==0: drift+=f.recoil*0.14
	drift=(drift-spring*0.116)*0.76
	spring=(spring+drift).limit_length(0.078)
	var hip:=Vector3(0.056*t-0.05*wind,0.839+0.014*cos(f.phase*2)*f.stride-wind*0.047,sway-hand*(0.05*t-0.03*wind))
	hip.y+=0.049*rise-(0.066*wind if f.kind in [4,5] else 0.0)
	hip.x+=0.032*rise
	if hooking: hip+=Vector3(0.0,-0.058*wind-0.035*t,-hand*0.05*wind+hand*0.045*t)
	hip+=Vector3(f.lean.x*0.38,f.lean.y*0.63,f.lean.z*0.38)
	hip+=Vector3(0.046,-0.051,0)*f.follow_through()
	hip+=f.foot_load()*0.84
	hip+=f.stagger()*0.68+f.hop_pose()*0.76
	hip.x-=0.062*reaction*f.impact
	if f.folded: hip.y-=0.13*reaction*f.impact
	if f.body: hip.y-=t*0.092
	var h:Vector3=f.head()/f.tall
	var chest:Vector3=h-Vector3(0.095,0.30,0)-f.recoil*reaction*0.44+spring*0.58
	chest.z+=sway*0.45-f.lean.z*0.28
	chest.y-=f.lean.y*0.16
	if f.buckled:
		# The legs go wherever the balance goes.
		chest+=Vector3(-f.tip.y*0.07,0,f.tip.x*0.12)
		h+=Vector3(-f.tip.y*0.1,0,f.tip.x*0.19)
	# Weight over the front foot on the way up from a knee.
	var drive:float=sin(PI*f.knee)
	chest.x+=0.13*drive
	h+=Vector3(0.17,-0.05,0)*drive
	hip=hip.lerp(Vector3(-0.066,0.443,0.025),f.knee)
	chest=chest.lerp(Vector3(0.162,0.836,0.016),f.knee)
	h=h.lerp(Vector3(0.356,1.024,0.016),f.knee)
	joints[0]=hip
	joints[1]=chest
	joints[2]=h
	if f.buckled or f.knee>0: flinch=Vector3.ZERO
	else: take(f)
	hip=joints[0]
	chest=joints[1]
	for i in 2:
		var s:=1 if i else -1
		var base:=3+6*i
		var foot:Vector3=f.to_local(soles[i])/f.tall
		foot=foot.lerp(Vector3(-0.47 if i else 0.45,0.076,s*0.17),f.knee)
		var pivot:float=(0.49 if i==1 else 0.27)*t if hand==s else 0.0
		pivot+=maxf(0,-s*f.lean.z)*0.59
		if hand==s: pivot+=0.19*rise
		if i==swinging: pivot+=0.19*sin(PI*progress)
		pivot+=f.on_toes*(0.13+0.118*cos(f.bounce*2.0+s*0.75))
		heel[i]=lerpf(heel[i],pivot,0.53)
		foot+=Vector3(0.108*(1-cos(heel[i])),0.117*sin(heel[i]),0)
		var thigh:=hip+Vector3(0,0,s*0.105).rotated(Vector3.UP,yaw*0.43)
		var bend:=sqrt(maxf(0.001,0.186-thigh.distance_squared_to(foot)*0.25))
		var knee:=foot.lerp(thigh,0.49)+Vector3(1,0,s*0.39).slide(foot.direction_to(thigh)).normalized()*bend
		if i: knee=knee.lerp(Vector3(-0.054,0.075,0.174),f.knee)
		var g:Vector3=(f.glove(i)/f.tall).lerp(Vector3(0.44 if i else 0.41,0.18 if i else 0.55,s*0.19),f.knee)
		if not f.guard and (f.tick<0 or f.kind%2!=i): g+=spring*0.96
		g=favour(f,i,g)
		if ease_off>0: g=g.lerp(Vector3(0.24+0.03*s,1.0+0.012*sin(f.breath*2.0+i),s*0.27),ease_off)
		if f.cheer>0: g=g.lerp(salute(f,i,s),f.cheer)
		if touch>0: g=g.lerp((f.to_local(touch_at)+Vector3(-0.07,0,s*0.10))/f.tall,touch)
		var shoulder:=chest+Vector3(0,0.033,s*(0.215 if blue else 0.234)).rotated(Vector3.UP,yaw)
		if f.kind%2==i:
			shoulder.x+=t*(0.105 if f.kind<2 else 0.064)
			if f.kind<2: shoulder.y+=0.03*t
			shoulder.y+=0.086*rise
		var lift:float=0.24
		if f.kind%2==i: lift+=t*(2.6 if f.kind in [2,3] else (1.5 if f.kind>=6 else 0.0))
		var fold:=Vector3(-0.38,-1,s*lift).slide(shoulder.direction_to(g)).normalized()
		var elbow:=shoulder.lerp(g,0.48)+fold*sqrt(maxf(0,0.108*limb*limb-shoulder.distance_squared_to(g)*0.25))
		if f.kind%2==i and f.shot()<2 and t>0:
			# The forearm lines up behind the fist on a straight.
			var line:Vector3=((f.target/f.tall-shoulder)*Vector3(1,1,0.6)).normalized()
			elbow=elbow.lerp(g-line*0.31*limb,0.72*smoothstep(0.1,0.65,t)*smoothstep(0.34,0.56,shoulder.distance_to(g)))
		var flare:float=maxf(0,s*f.shield_side)+0.32*f.arm_kick[i]
		shoulder.y+=f.arm_cover(i)*(0.054*flare+0.018)
		if f.block_style()==f.SHELL and i==0:
			shoulder.y+=0.084*f.guard_pose*(1.0-t)
			shoulder.x+=0.049*f.guard_pose
		var tuck:=Vector3(0.119-0.083*f.low_pose,-0.254-0.057*f.low_pose,s*(0.191+0.069*flare))
		tuck.y+=0.112*flare-0.019*f.chin_pose
		if f.block_style()==f.CROSS:
			tuck=tuck.lerp(Vector3(0.16,-0.046 if i else -0.178,s*0.218),1.0-maxf(flare,f.low_pose))
		if f.block_style()==f.SHELL and i==0:
			tuck=tuck.lerp(Vector3(0.15,-0.21,-0.201),1.0-maxf(flare,f.low_pose))
		tuck.x+=0.054*maxf(0,s*f.rib_side)
		elbow=elbow.lerp(chest+tuck,f.arm_cover(i)*0.81*(1.0-f.knee)*(1.0-t if f.kind%2==i else 1.0))
		joints[base]=shoulder
		joints[base+1]=elbow
		joints[base+2]=g
		joints[base+3]=thigh
		joints[base+4]=knee
		joints[base+5]=foot

# Hands down between rounds of a menu, so faces can be seen. 0 in a fight.
var ease_off:=0.0

# ---- Taking one ------------------------------------------------------------
# Where it landed, with what, and one of three ways to take it. Picture only:
# the head the next punch looks for stays where the fight says it is.
var flinch:=Vector3.ZERO     # roll, yaw, pitch of the head
func take(f):
	var r:float=f.reaction()*f.impact
	var side:=1.0 if f.hit_at in [f.HEAD_LEFT,f.RIBS_LEFT] else -1.0
	if f.hit_at==f.CHIN: side=1.0 if f.hit_mix%2 else -1.0
	var goal:=Vector3.ZERO
	var dip:=0.0
	var tip:=Vector3.ZERO
	if not f.defended() and r>0.0:
		if f.hit_at>=f.RIBS_RIGHT:
			match f.hit_mix:
				0: tip=Vector3(0.05,-0.05,0)
				1: tip=Vector3(0.0,-0.03,-side*0.10)
				2:
					tip=Vector3(-0.06,-0.02,side*0.05)
					dip=0.05
			goal=Vector3(-side*0.35*float(f.hit_mix==1),0,-0.25)
		else:
			match f.hit_way*3+f.hit_mix:
				0: goal=Vector3(0,0,0.42)
				1: goal=Vector3(side*0.38,side*0.3,0.22)
				2:
					goal=Vector3(0,side*0.15,-0.38)
					dip=0.03
				3: goal=Vector3(side*0.12,-side*0.75,0.05)
				4:
					goal=Vector3(side*0.62,-side*0.25,0)
					tip=Vector3(0,0,side*0.05)
				5:
					goal=Vector3(side*0.2,-side*0.45,-0.3)
					dip=0.07
				6: goal=Vector3(0,0,0.62)
				7: goal=Vector3(side*0.45,side*0.35,0.4)
				8:
					goal=Vector3(0,0,0.45)
					dip=-0.035
			if f.hit_way: tip+=Vector3(-0.02,0,side*0.03)
	flinch=flinch.lerp(goal*r,0.6 if goal!=Vector3.ZERO else 0.16)
	if r>0.0:
		joints[1]+=tip*r
		joints[2]+=tip*r*0.6
		for i in 3: joints[i].y-=dip*r*[1.0,0.9,0.6][i]
	# Afterwards: a hand goes to the ribs, or they shake it off.
	var late:=smoothstep(9,18,f.reaction_age)*(1.0-smoothstep(34,52,f.reaction_age))
	if f.tick<0 and not f.guard and f.reaction_length>14 and not f.defended() and f.hit_at<f.RIBS_RIGHT and f.rocked==0:
		flinch.y=lerpf(flinch.y,0.30*sin(f.reaction_age*0.55)*late,0.4)

# Holds the elbow in over ribs that hurt.
func favour(f,i:int,g:Vector3) -> Vector3:
	if f.guard or f.tick>=0 or f.cock_kind>=0 or f.taunt>0 or fall: return g
	var pain:float=smoothstep(0.55,1.1,f.sore[f.RIBS_RIGHT if i else f.RIBS_LEFT])
	if f.hit_at==(f.RIBS_RIGHT if i else f.RIBS_LEFT) and not f.defended(): pain=maxf(pain,(1.0-smoothstep(20,55,f.reaction_age))*smoothstep(0.3,0.7,f.impact))
	return g.lerp(joints[1]+Vector3(0.15,-0.17,(1 if i else -1)*0.12),0.62*pain*(1.0-f.guard_pose))

# Winners and introductions: each fighter has one of three ways to salute.
func salute(f,i:int,s:int) -> Vector3:
	var beat:=0.045*sin(f.breath*4.0+i*0.6)
	match f.pose_id:
		0: return Vector3(0.06,1.93+beat,s*0.31)
		1: return Vector3(0.09,1.99+beat,s*0.2) if i else Vector3(0.23,1.16,-0.2)
	return Vector3(0.12,1.62+beat*0.6,s*0.66)

func pose(f):
	scale=Vector3.ONE*f.tall
	if f.buckled and f.down_age>0 and not fall: launch(f)
	var up:=1.0
	if fall:
		var lying:PackedVector3Array=(f.global_transform*Transform3D(Basis.from_scale(Vector3.ONE*f.tall))).affine_inverse()*fall.shown
		raised=move_toward(raised,rise_goal(f),0.02)
		up=smoothstep(0.5,1,raised)
		if raised>0.0:
			animate(f)
			joints=climb(lying,joints,raised)
		else: joints=lying
	else: animate(f)
	if walk>0: stroll(f)
	var hip:=joints[0]
	var chest:=joints[1]
	var shoulders:=joints[9]-joints[3]
	var pelvis:=joints[12]-joints[6]
	var upper:=frame(chest-hip,shoulders)
	var lower:=frame(chest-hip,pelvis)
	var head:=joints[2]
	bone("body",hip,chest,shoulders)
	bone("neck",chest,head,shoulders)
	rig.hip.transform=Transform3D(lower,hip)
	var tilt:float=-0.14+f.lean.y*0.42+f.reaction()*(-0.46 if f.folded else 0.49)*f.impact
	tilt-=0.55*f.knee+0.14*f.guard_pose*(1.0-walk)
	tilt=lerpf(tilt,-0.05,walk)
	var look:=Basis.from_euler(Vector3(0,-f.twist*f.reaction()+f.lean.z*0.58,tilt))
	if fall: flinch=Vector3.ZERO
	look=look*Basis.from_euler(flinch)
	if fall: look=(upper*Basis(Vector3.BACK,0.11)).orthonormalized().slerp(look,up)
	face_pivot.transform=Transform3D(look,head)
	show_wear(f)
	show_mood(f)
	for i in 2:
		var k:=str(i)
		var idx:=3+i*6
		var shoulder:=joints[idx]
		var elbow:=joints[idx+1]
		var g:=joints[idx+2]
		var thigh:=joints[idx+3]
		var knee:=joints[idx+4]
		var foot:=joints[idx+5]
		bone("arm"+k,elbow,shoulder,shoulders)
		bone("fore"+k,g,elbow,shoulders)
		bone("leg"+k,knee,thigh,pelvis)
		bone("shin"+k,foot,knee,pelvis)
		var boot:=Basis(Vector3.UP,lerp_angle(foot_yaw[i]-f.rotation.y,-0.1 if i else 0.1,walk)+heel[i]*(0.9 if i else -1.0)*(1.0-walk))*Basis(Vector3.BACK,-heel[i])
		if fall: boot=(frame(knee-foot,pelvis)*Basis(Vector3.UP,(-0.53 if i else 0.53))).orthonormalized().slerp(boot.orthonormalized(),up)
		rig["boot"+k].transform=Transform3D(boot,foot)
		var glove=rig["glove"+k]
		glove.mesh=kit_meshes[("fist" if f.bare else "glove")+k]
		glove.transform=Transform3D(wrist(f,i,g-elbow,shoulder-g,upper),g)
		if f.tick>=0 and f.kind%2==i and not fall: update_smear(f,g)
		last_glove[i]=g
	if f.tick<0 or fall:
		smear.visible=false
	for i in 5:
		var pt:=joints[[0,8,14,1,2][i]]
		var shadow=shadow_nodes[i]
		shadow.position=Vector3(pt.x,0.009+0.0003*i,pt.z)
		var size:=1.16 if i==0 else (0.46 if i<=2 else 0.73)
		shadow.visible=i<3 or fall!=null
		shadow.scale=Vector3(size,1,size*0.76)

# Which way a fist is turned: thumbs toward the face in a guard, palm down at
# the end of a straight, palm up under the chin on an uppercut. y runs out of
# the knuckles, x out of the palm.
func wrist(f,i:int,out:Vector3,back:Vector3,upper:Basis) -> Basis:
	var y:=out.normalized()
	var s:=1.0 if i else -1.0
	var thumb:=back.slide(y).limit_length(0.12)*4.0+upper*Vector3(-0.10,0.12,0)
	if f.kind%2==i and not fall:
		var t:float=f.extension()
		if f.shot()<2: thumb=thumb.lerp(upper*Vector3(0,0.1,-s),smoothstep(0.15,0.8,t))
		var rise:float=clampf(f.drive_up(),0,1)
		if rise>0: thumb=thumb.lerp(upper*Vector3(0.15,0,s),smoothstep(0.1,0.7,rise))
	thumb=thumb.slide(y)
	if thumb.length()<0.001: thumb=upper.y.slide(y)
	var z:=thumb.normalized()*(1.0 if i==0 else -1.0)
	return Basis(y.cross(z),y,z)

# Sweat builds up as the health and the breath go; blood once cut up.
var shown_wear:=Vector2(-1,-1)
var shown_marks:=Vector4.ZERO
var shown_ribs:=Vector4.ZERO
func show_wear(f):
	var used:float=1.0-f.hp/100.0
	var worst:float=maxf(f.bruises[0],f.bruises[1])
	var wet:=clampf(0.10+0.62*used+0.35*(1.0-f.gas/100.0)+(0.15 if f.rocked>0 else 0.0),0,1)
	var red:=clampf((0.30 if f.bleeding else 0.0)+0.85*used*used*smoothstep(0.25,0.8,used)+0.25*worst*float(f.bleeding)+(0.30 if fall and (f.hp<=0 or f.out_cold) else 0.0),0,1)
	if robot: red=0.0
	var now:=Vector2(snappedf(wet,0.02),snappedf(red,0.02))
	var hurt:=Vector4(snappedf(maxf(f.bruises[1],f.sore[f.HEAD_LEFT]*0.6),0.02),snappedf(maxf(f.bruises[0],f.sore[f.HEAD_RIGHT]*0.6),0.02),0,float(f.bleeding and not robot))
	var red_ribs:=Vector4(snappedf(f.sore[f.RIBS_LEFT],0.05),snappedf(f.sore[f.RIBS_RIGHT],0.05),0,0) if not robot else Vector4.ZERO
	if now==shown_wear and hurt==shown_marks and red_ribs==shown_ribs: return
	shown_ribs=red_ribs
	flesh.body.set_instance_shader_parameter("marks",red_ribs)
	shown_wear=now
	shown_marks=hurt
	for node in [flesh.body,flesh.face_mesh,rig.head,rig.glove0,rig.glove1]:
		node.set_instance_shader_parameter("sweat_on",now.x)
		node.set_instance_shader_parameter("gore",now.y)
	for node in [flesh.face_mesh,rig.head]: node.set_instance_shader_parameter("marks",hurt)
	rig.head.set_instance_shader_parameter("piece_of",1.0 if robot else 0.0)

# What the face says: angry, shouting, hurt, happy. Read by nothing.
func show_mood(f):
	var pain:=clampf(f.reaction()*(0.55+0.6*f.impact)+(0.55 if f.rocked>0 else 0.0)+(0.9 if fall else 0.0)*(1.0-0.6*raised),0,1)
	var joy:=clampf(f.cheer*1.0,0,1)*(1.0-pain)
	var push:float=clampf((f.extension()+0.5*f.load_up())*(1.0 if f.power else 0.55),0,1) if f.tick>=0 else 0.0
	if carry>0: joy=0.42
	flesh.goal=[(0.62 if walk<0.5 else 0.25)*(1.0-pain)*(1.0-joy),push*(1.0-pain)*(1.0-joy)*0.8,pain,joy]

func update_smear(f,g:Vector3):
	var hand:int=f.kind%2
	var motion:Vector3=g-last_glove[hand]
	var speed:float=motion.length()*60.0
	var outward:bool=f.tick<f.wind()
	if not outward or speed<2.2:
		smear.visible=false
		return
	var length:float=clampf(speed*0.03,0.08,0.34)*(1.25 if f.power else 1.0)
	var dir:=motion.normalized()
	var side:=dir.cross(Vector3.UP)
	if side.length()<0.1: side=dir.cross(Vector3.RIGHT)
	side=side.normalized()
	var up:=side.cross(dir).normalized()
	var width:=0.105 if f.bare else 0.15
	smear.transform=Transform3D(Basis(side*width,-dir*length,up*width),g-dir*length*0.5)
	smear_mat.set_shader_parameter("strength",clampf((speed-2.2)/4.0,0.2,1.0))
	smear.visible=true
