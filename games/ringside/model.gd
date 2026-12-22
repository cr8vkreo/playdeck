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
# Realistic body: a skinned CC0 MakeHuman mesh (body/*.res) on a flat
# skeleton whose bones copy the rigid rig pieces each frame.
const SKINS=["skin_african","skin_caucasian","skin_asian","skin_african","skin_caucasian_older","skin_caucasian","skin_african_older"]
var skeleton:Skeleton3D
var body:MeshInstance3D
var realistic:=false
var neck_reach:=0.3
# Girth per skeleton bone (lateral, depth): a fighter's thickness on the CC0 base.
# The chest bone follows the torso piece like the waist, only broader.
const GIRTH=[Vector2(1.06,1.06),Vector2(1.08,1.06),Vector2(1.45,1.35),Vector2(1,1),Vector2(1.45,1.45),Vector2(1.28,1.28),Vector2(1.14,1.14),Vector2(1.12,1.12),Vector2(1,1),Vector2(1.45,1.45),Vector2(1.28,1.28),Vector2(1.14,1.14),Vector2(1.12,1.12),Vector2(1,1),Vector2(1.36,1.2)]
var girth:=1.0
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
	skeleton=Skeleton3D.new()
	for name in bone_nodes(): skeleton.add_bone(name)
	add_child(skeleton)
	body=MeshInstance3D.new()
	skeleton.add_child(body)
	body.skeleton=NodePath("..")
	kit_meshes=build_kit(-1 if blue else 0,false)
	joints.resize(15)
	face_pivot=Node3D.new()
	add_child(face_pivot)
	for key in ["head","body","hip","neck"]:
		add_mesh(key,key,face_pivot if key=="head" else self)
	for i in 2:
		for key in ["arm","fore","leg","shin","boot","glove"]:
			add_mesh(key+str(i),key,self)
		var side:=1 if i else -1
		for mark in ["bruise","cut"]:
			var cut:bool=mark=="cut"
			var m=piece(mark+str(i),Vector3(0.106,0.036 if cut else -0.026,side*0.065),Vector3.ONE,Color("aa1719") if cut else Color("66333b"))
			m.reparent(face_pivot,false)
			m.rotation.y=-side*0.72
	piece("blood",Vector3(0.14,-0.068,0),Vector3(0.012,0.042,0.016),Color("aa1719")).reparent(face_pivot,false)
	for i in 5:
		var shadow:=MeshInstance3D.new()
		shadow.mesh=PlaneMesh.new()
		shadow.mesh.size=Vector2.ONE
		var mat:=ShaderMaterial.new()
		mat.shader=preload("contact.gdshader")
		shadow.material_override=mat
		add_child(shadow)
		shadow_nodes.append(shadow)

var outfit:=0
# look -1 is Brass, 0-5 the rivals. alt swaps the kit colour for a mirror match.
func dress(look:int,alt:=false):
	var wanted:=look*2+int(alt)
	if wanted==outfit: return
	outfit=wanted
	blue=look<0
	kit_meshes=build_kit(look,alt)
	for key in ["head","body","hip","neck"]: rig[key].mesh=kit_meshes[key]
	for i in 2:
		for key in ["arm","fore","leg","shin","boot","glove"]:
			rig[key+str(i)].mesh=kit_meshes[key]

func bone_nodes() -> Array:
	return ["hip","body","neck","head","arm0","fore0","leg0","shin0","boot0","arm1","fore1","leg1","shin1","boot1","chest"]

func build_kit(look:int,alt:bool) -> Dictionary:
	var path:="res://body/body_brass.res" if look<0 else "res://body/body_%d.res"%look
	realistic=ResourceLoader.exists(path)
	var sculpt=preload("sculpt.gd").new()
	var kit:Dictionary=sculpt.build(look<0,maxi(look,0),alt,realistic)
	if realistic: wear_body(load(path),look,sculpt.skin)
	elif body: body.mesh=null
	return kit

func wear_body(mesh:ArrayMesh,look:int,skin_color:Color):
	var rest:PackedVector3Array=mesh.get_meta("rest")
	neck_reach=rest[1].distance_to(rest[2])*1.12
	var skin:=Skin.new()
	var transforms:=rest_transforms(rest)
	for b in transforms.size(): skin.add_named_bind(bone_nodes()[b],transforms[b].affine_inverse())
	var tex:Texture2D=load("res://body/"+SKINS[look+1]+".res")
	var average:Color=tex.get_meta("average",Color(0.6,0.45,0.35))
	var flesh:=StandardMaterial3D.new()
	flesh.albedo_texture=tex
	flesh.albedo_color=Color(clampf(skin_color.r/average.r,0.3,1.6),clampf(skin_color.g/average.g,0.3,1.6),clampf(skin_color.b/average.b,0.3,1.6))
	flesh.roughness=0.58
	flesh.metallic_specular=0.42
	flesh.rim_enabled=true
	flesh.rim=0.22
	flesh.rim_tint=0.6
	var eyes:=StandardMaterial3D.new()
	eyes.albedo_texture=load("res://body/eyes.res")
	eyes.roughness=0.2
	var brows:=StandardMaterial3D.new()
	brows.albedo_texture=load("res://body/brows.res")
	brows.albedo_color=Color(0.16,0.11,0.1)
	brows.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	brows.alpha_scissor_threshold=0.4
	brows.cull_mode=BaseMaterial3D.CULL_DISABLED
	body.mesh=mesh
	body.skin=skin
	for i in mesh.get_surface_count(): body.set_surface_override_material(i,[flesh,eyes,brows][mini(i,2)])

# The same placement pose() gives the rig pieces, from the body's rest joints.
func rest_transforms(j:PackedVector3Array) -> Array:
	var shoulders:=j[9]-j[3]
	var pelvis:=j[12]-j[6]
	var out:=[Transform3D(frame(j[1]-j[0],pelvis),j[0]),placed(j[0],j[1],shoulders),placed(j[1],j[2],shoulders),Transform3D(Basis(),j[2])]
	for i in 2:
		var idx:=3+i*6
		out+=[placed(j[idx+1],j[idx],shoulders),placed(j[idx+2],j[idx+1],shoulders),placed(j[idx+4],j[idx+3],pelvis),placed(j[idx+5],j[idx+4],pelvis),Transform3D(Basis(),j[idx+5])]
	out.append(out[1])
	return out

func placed(a:Vector3,b:Vector3,across:Vector3) -> Transform3D:
	var basis3:=frame(b-a,across)
	basis3.y*=(b-a).length()
	return Transform3D(basis3,a)

func skin_pose():
	if not realistic: return
	var names:=bone_nodes()
	for b in names.size():
		var node:Node3D=face_pivot if b==3 else rig["body" if b==14 else names[b]]
		var t:Transform3D=node.transform
		var g:Vector2=GIRTH[b]
		if b!=3 and b!=8 and b!=13: g=Vector2.ONE+(g-Vector2.ONE)*girth
		t.basis.x*=g.y
		t.basis.z*=g.x
		skeleton.set_bone_pose_position(b,t.origin)
		skeleton.set_bone_pose_rotation(b,t.basis.get_rotation_quaternion())
		skeleton.set_bone_pose_scale(b,t.basis.get_scale())

func add_mesh(id,key,parent):
	var node:=MeshInstance3D.new()
	node.mesh=kit_meshes[key]
	parent.add_child(node)
	rig[id]=node

func stance(f,i:int) -> Vector3:
	var side := 1 if i else -1
	return f.to_global(Vector3(-side*0.254,0.076,side*0.167))

func plant(f):
	fall=null
	swinging=-1
	progress=0
	sway=0
	drift=Vector3.ZERO
	spring=Vector3.ZERO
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
	fall.launch(f,joints)
	f.impulse=Vector3.ZERO
	f.velocity=Vector3.ZERO
	swinging=-1

func animate(f):
	var t:float=f.extension()
	var wind:float=f.load_up()
	var reaction:float=f.reaction()
	var hand:=1 if f.kind%2 else -1
	# Hooks and power shots turn the hips and shoulders further through.
	var turn:float=0.74+(0.26 if f.kind in [2,3,8,9] else 0.0)+(0.12 if f.power else 0.0)
	var yaw:float=hand*(t*turn-wind*0.44)-f.twist*reaction
	var rise:float=f.drive_up()
	yaw+=hand*(t*f.form*0.095+f.handoff()*0.22)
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
	hip+=Vector3(f.lean.x*0.38,f.lean.y*0.63,f.lean.z*0.38)
	hip+=Vector3(0.046,-0.051,0)*f.follow_through()
	hip+=f.stagger()*0.68+f.hop_pose()*0.76
	hip.x-=0.062*reaction*f.impact
	if f.folded: hip.y-=0.13*reaction*f.impact
	if f.body: hip.y-=t*0.092
	var h:Vector3=f.head()
	var chest:Vector3=h-Vector3(0.095,0.30,0)-f.recoil*reaction*0.44+spring*0.58
	chest.z+=sway*0.45-f.lean.z*0.28
	chest.y-=f.lean.y*0.16
	joints[0]=hip
	joints[1]=chest
	joints[2]=h
	for i in 2:
		var s:=1 if i else -1
		var base:=3+6*i
		var foot:Vector3=f.to_local(soles[i])
		var pivot:float=(0.49 if i==1 else 0.27)*t if hand==s else 0.0
		pivot+=maxf(0,-s*f.lean.z)*0.59
		if hand==s: pivot+=0.19*rise
		if i==swinging: pivot+=0.19*sin(PI*progress)
		heel[i]=lerpf(heel[i],pivot,0.53)
		foot+=Vector3(0.108*(1-cos(heel[i])),0.117*sin(heel[i]),0)
		var thigh:=hip+Vector3(0,0,s*0.105).rotated(Vector3.UP,yaw*0.43)
		var bend:=sqrt(maxf(0.001,0.186-thigh.distance_squared_to(foot)*0.25))
		var knee:=foot.lerp(thigh,0.49)+Vector3(1,0,s*0.39).slide(foot.direction_to(thigh)).normalized()*bend
		var g:Vector3=f.glove(i)
		if not f.guard and (f.tick<0 or f.kind%2!=i): g+=spring*0.96
		var shoulder:=chest+Vector3(0,0.033,s*(0.215 if blue else 0.234)).rotated(Vector3.UP,yaw)
		if f.kind%2==i:
			shoulder.x+=t*0.064
			shoulder.y+=0.086*rise
		var lift:float=0.24
		if f.kind%2==i: lift+=t*(2.6 if f.kind in [2,3] else (1.5 if f.kind>=6 else 0.0))
		var fold:=Vector3(-0.38,-1,s*lift).slide(shoulder.direction_to(g)).normalized()
		var elbow:=shoulder.lerp(g,0.48)+fold*sqrt(maxf(0,0.108-shoulder.distance_squared_to(g)*0.25))
		elbow=elbow.lerp(chest+Vector3(0.085,-0.255,s*0.225),f.arm_cover(i)*0.65*(1.0-t if f.kind%2==i else 1.0))
		joints[base]=shoulder
		joints[base+1]=elbow
		joints[base+2]=g
		joints[base+3]=thigh
		joints[base+4]=knee
		joints[base+5]=foot

func pose(f):
	if fall: joints=f.global_transform.affine_inverse()*fall.points
	else: animate(f)
	var hip:=joints[0]
	var chest:=joints[1]
	var shoulders:=joints[9]-joints[3]
	var pelvis:=joints[12]-joints[6]
	var upper:=frame(chest-hip,shoulders)
	var lower:=frame(chest-hip,pelvis)
	var head:=joints[2]
	# The real neck is shorter than the rig's; keep the head on it.
	if realistic: head=chest+(head-chest).limit_length(neck_reach)
	bone("body",hip,chest,shoulders)
	bone("neck",chest,head,shoulders)
	rig.hip.transform=Transform3D(lower,hip)
	var tilt:float=-0.14+f.lean.y*0.42+f.reaction()*(-0.46 if f.folded else 0.49)*f.impact
	var look:=Basis.from_euler(Vector3(0,-f.twist*f.reaction()+f.lean.z*0.58,tilt))
	if fall: look=upper*Basis(Vector3.BACK,0.11)
	face_pivot.transform=Transform3D(look,head)
	parts.blood.visible=f.bleeding
	for i in 2:
		var k:=str(i)
		var idx:=3+i*6
		var shoulder:=joints[idx]
		var elbow:=joints[idx+1]
		var g:=joints[idx+2]
		var thigh:=joints[idx+3]
		var knee:=joints[idx+4]
		var foot:=joints[idx+5]
		var amount:float=f.bruises[i]
		parts["bruise"+k].visible=amount>0
		parts["bruise"+k].scale=Vector3(0.019,0.028,0.055)*(0.61+amount)
		parts["cut"+k].visible=amount>0.65
		parts["cut"+k].scale=Vector3(0.028,0.01,0.042)
		bone("arm"+k,elbow,shoulder,shoulders)
		bone("fore"+k,g,elbow,shoulders)
		bone("leg"+k,knee,thigh,pelvis)
		bone("shin"+k,foot,knee,pelvis)
		var boot:=Basis(Vector3.UP,foot_yaw[i]-f.rotation.y+heel[i]*(0.9 if i else -1.0))*Basis(Vector3.BACK,-heel[i])
		if fall: boot=frame(knee-foot,pelvis)*Basis(Vector3.UP,(-0.53 if i else 0.53))
		rig["boot"+k].transform=Transform3D(boot,foot)
		var glove=rig["glove"+k]
		glove.mesh=kit_meshes["fist" if f.bare else "glove"]
		var knuckles:=frame(g-elbow,shoulders)
		if i==1: knuckles*=Basis(Vector3.UP,PI)
		glove.transform=Transform3D(knuckles,g)
		if f.tick>=0 and f.kind%2==i and not fall: update_smear(f,g)
		last_glove[i]=g
	if f.tick<0 or fall:
		smear.visible=false
	skin_pose()
	for i in 5:
		var pt:=joints[[0,8,14,1,2][i]]
		var shadow=shadow_nodes[i]
		shadow.position=Vector3(pt.x,0.009+0.0003*i,pt.z)
		var size:=1.16 if i==0 else (0.46 if i<=2 else 0.73)
		shadow.visible=i<3 or fall!=null
		shadow.scale=Vector3(size,1,size*0.76)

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

func crowd(seed_value):
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value+17
	var crowd_mesh := MultiMeshInstance3D.new()
	var data := MultiMesh.new()
	data.transform_format = MultiMesh.TRANSFORM_3D
	data.use_colors = true
	var m := SphereMesh.new()
	m.radial_segments = 6
	m.rings = 3
	var mat := ShaderMaterial.new()
	mat.shader = preload("crowd.gdshader")
	m.material = mat
	data.mesh = m
	data.instance_count = 240
	for i in 120:
		var row := floori(i/30.0)
		var p := Vector3((i%30-15)*0.51+rng.randf_range(-0.07,0.07),0.62+rng.randf_range(-0.16,0.17)+row*0.34,-6-row)
		data.set_instance_transform(i*2,Transform3D(Basis.from_scale(Vector3(0.51,0.69,0.38)),p))
		data.set_instance_color(i*2,Color("090a11").lightened(rng.randf_range(0,0.044)))
		data.set_instance_transform(i*2+1,Transform3D(Basis.from_scale(Vector3(0.21,0.26,0.22)),p+Vector3.UP*0.347))
		data.set_instance_color(i*2+1,Color("161218").lightened(rng.randf_range(0,0.065)))
	crowd_mesh.multimesh = data
	add_child(crowd_mesh)
	return crowd_mesh
