extends Node
# The moment a fighter is stunned: time slows down, the camera goes in on the
# head that was hit, and comes back out before the exchange starts again.
# How slow and for how long is part of the fight, see ring.stun_beat(). This
# only draws it, every screen frame, so slow motion stays smooth although the
# fight itself moves on far fewer steps. Nothing here can change a fight.
var scene
var mix:=0.0
var clock:=0.0
var base:=Transform3D.IDENTITY
var lens:=35.0
var victim
var foe
var from:=[]
var to:=[]
var gliding:=false
# A knockdown or knockout: in on the punch itself, then back out with the fall.
var hit:=false
var spot:=Vector3.ZERO
var line:=Vector3.RIGHT
var flank:=Vector3.BACK
var straight:=Basis.IDENTITY
var turned:=Basis.IDENTITY

func _ready():
	scene=get_parent()

func nodes(model) -> Array:
	var out:=[model.face_pivot]
	for key in model.rig:
		if key!="head": out.append(model.rig[key])
	return out

func shot() -> Array:
	var all:=[]
	for f in [scene.a,scene.b]:
		all.append(f.global_transform)
		for n in nodes(f.get_child(0)): all.append(n.transform)
	return all

# Called by the ring after every fight tick it draws.
func mark():
	base=scene.cam.transform
	lens=scene.cam.fov
	if scene.rate<0.72 and scene.active and not scene.replay.playing:
		from=to if gliding else []
		to=shot()
		if from.is_empty(): from=to
		gliding=true
	else: gliding=false

func showing() -> bool:
	return mix>0.0

func calm() -> bool:
	return scene.menu.visible or scene.count_ticks>0 or scene.rest_ticks>0 or scene.ending>0 or scene.replay.playing or scene.show_ticks>0 or scene.scenes.stage!=0 or scene.card.holding()

func knock(down,up):
	if DisplayServer.get_name()=="headless" or scene.fx.silenced or not scene.cam.ringside: return
	hit=true
	victim=down
	foe=up
	clock=0.0
	mix=0.0
	spot=up.to_global(up.glove(up.kind%2))
	line=scene.axis
	flank=scene.axis.cross(Vector3.UP).normalized()

func follow_knock(delta:float):
	if scene.menu.visible or scene.replay.playing or scene.scenes.stage!=0 or not (victim.buckled or scene.finished()):
		hit=false
		if mix>0.0:
			mix=0.0
			scene.cam.transform=base
			scene.cam.fov=lens
		return
	clock+=delta
	var steps:=minf(delta*60.0,4.0)
	mix=move_toward(mix,1.0 if clock<0.55 else 0.0,steps*(0.17 if clock<0.55 else 0.032))
	var w:=smoothstep(0,1,mix)
	if mix<=0.0:
		hit=false
		scene.cam.transform=base
		scene.cam.fov=lens
		return
	# Follow the head down.
	var model=victim.get_child(0)
	spot=spot.lerp(model.face_pivot.global_position,1.0-exp(-delta*9.0))
	var push:=smoothstep(0.0,0.9,clock)
	var eye:=spot+flank*lerpf(1.62,1.24,push)+line*lerpf(-0.30,0.12,push)*(1.0 if victim==scene.b else -1.0)+Vector3.UP*lerpf(-0.10,-0.02,push)
	eye.y=maxf(eye.y,0.32)
	var near:=Transform3D(Basis.IDENTITY,eye).looking_at(spot)
	near.basis=near.basis.rotated(near.basis.z,0.07*(1.0 if victim==scene.b else -1.0))
	scene.cam.transform=Transform3D(Basis(base.basis.get_rotation_quaternion().slerp(near.basis.get_rotation_quaternion(),w)),base.origin.lerp(eye,w))
	scene.cam.fov=lerpf(lens,33.0,w)
	scene.cull()
	scene.overlay.queue_redraw()

func _process(delta:float):
	if DisplayServer.get_name()=="headless": return
	if hit: return follow_knock(delta)
	if calm():
		mix=0.0
		gliding=false
		return
	if gliding: glide(1.0 if scene.freeze>0 else clampf(scene.pace_credit/100.0,0,1))
	var on:bool=scene.stun_beat() and scene.cam.ringside
	if on and mix==0.0:
		clock=0.0
		victim=scene.a if scene.a.rocked>scene.b.rocked else scene.b
		foe=scene.b if victim==scene.a else scene.a
	var steps:=minf(delta*60.0,4.0)
	mix=move_toward(mix,1.0 if on else 0.0,steps*(0.105 if on else 0.05))
	clock+=delta
	if mix<=0.0:
		if on==false and victim:
			victim=null
			scene.cam.transform=base
			scene.cam.fov=lens
		return
	film()
	scene.overlay.queue_redraw()

func film():
	var w:=smoothstep(0,1,mix)
	var head:Vector3=victim.get_child(0).face_pivot.global_position
	var way:Vector3=head.direction_to(foe.get_child(0).face_pivot.global_position)
	way.y=0
	way=way.normalized()
	var side:Vector3=scene.axis.cross(Vector3.UP).normalized()
	# Swings round to the front, so the face is seen however the head turned.
	var round_by:=smoothstep(0.1,0.9,clock)
	var eye:=head+side*lerpf(1.08,0.86,round_by)+way*lerpf(0.42,0.8,round_by)+Vector3.UP*(0.05+0.03*clock)
	var aim:=head+way*lerpf(0.16,0.03,round_by)-Vector3.UP*0.045
	var close:=Transform3D(Basis.IDENTITY,eye).looking_at(aim)
	close.basis=close.basis.rotated(close.basis.z,-0.05*signf(way.dot(scene.axis)))
	scene.cam.transform=Transform3D(Basis(base.basis.get_rotation_quaternion().slerp(close.basis.get_rotation_quaternion(),w)),base.origin.lerp(eye,w))
	scene.cam.fov=lerpf(lens,34.0,w)
	show_face(eye,w)
	scene.cull()

# A hard hook spins the head away from the camera. For the picture only, turn
# it back far enough that the face can be read.
func show_face(eye:Vector3,w:float):
	var pivot:Node3D=victim.get_child(0).face_pivot
	if pivot.global_basis!=turned: straight=pivot.global_basis
	var front:=straight.x*Vector3(1,0,1)
	var see:=(eye-pivot.global_position)*Vector3(1,0,1)
	var off:=front.signed_angle_to(see,Vector3.UP)
	var fix:=signf(off)*maxf(0,absf(off)-0.75)
	pivot.global_basis=straight.rotated(Vector3.UP,fix*w)
	turned=pivot.global_basis

func glide(k:float):
	var n:=0
	for f in [scene.a,scene.b]:
		var model=f.get_child(0)
		if model.fall or from.size()!=to.size(): return
		model.global_transform=mid(from[n],to[n],k)
		n+=1
		for node in nodes(model):
			node.transform=mid(from[n],to[n],k)
			n+=1

func mid(p:Transform3D,q:Transform3D,k:float) -> Transform3D:
	return Transform3D(p.basis.x.lerp(q.basis.x,k),p.basis.y.lerp(q.basis.y,k),p.basis.z.lerp(q.basis.z,k),p.origin.lerp(q.origin,k))
