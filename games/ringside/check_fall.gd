extends SceneTree
var ring
var failures:=0
const REST=[Vector3.ZERO,-1,0]

func _initialize():
	call_deferred("run")

func check(ok:bool,what:String):
	if not ok:
		push_error(what)
		failures+=1

func finish(kind:int,flags:int,position:Vector3,dir:Vector3,bare:=false):
	ring.start_match(2,bare)
	ring.b.position=position
	ring.a.position=position-dir*0.9
	ring.a.rotation.y=atan2(-dir.z,dir.x)
	ring.b.rotation.y=ring.a.rotation.y+PI
	ring.axis=dir
	ring.b.falls=ring.b.MAX_FALLS
	if not bare: ring.b.hp=0.1  # One clean touch from defeat at regulation damage.
	for f in [ring.a,ring.b]: f.get_child(0).plant(f)
	for i in 30:
		ring.simulate([Vector3.ZERO,kind if i==0 else -1,flags],REST)
		ring.present()
		if ring.finished(): break
	check(ring.finished(),"Failed to land shot")
	var model=ring.b.get_child(0)
	var peak:=0.0
	var errors:=0.0
	var inside:=true
	var finite:=true
	var thuds:=0
	var in_frame:=true
	var first:=PackedVector3Array()
	for i in 235:
		ring._physics_process(0)
		if not model.fall: continue
		var d=model.fall
		# Slow motion: wait for the first step.
		if first.is_empty(): first=d.points.duplicate()
		if d.points==first: continue
		peak=maxf(peak,d.points[0].y)
		in_frame=in_frame and ring.cam.is_position_in_frustum(d.points[2]+Vector3.UP*0.16)
		if d.thud>0: thuds+=1
		for j in d.points.size():
			var p:Vector3=d.points[j]
			finite=finite and p.is_finite()
			inside=inside and p.y>=d.RADIUS[j]-0.001 and maxf(absf(p.x),absf(p.z))<=3.171
		for bone in d.links:
			var dist:float=d.points[int(bone.x)].distance_to(d.points[int(bone.y)])
			errors=maxf(errors,absf(dist-bone.z))
	var doll=model.fall
	if not doll: return Vector3.ZERO
	var travel:Vector3=doll.points[0]-position
	print("shot ",kind," flags ",flags," travel ",travel," peak ",peak," head ",doll.points[2]," rope ",doll.rope," thuds ",thuds," constraint ",errors)
	check(in_frame,"Head cropped during flight")
	check(inside and finite,"Fighter left ring or invalid pose")
	check(thuds==1,"Expected one canvas impact")
	check(errors<0.16,"Disconnected joint")
	check(doll.points[0].y<0.37,"Pelvis did not settle")
	check(ring.cam.is_position_in_frustum(doll.points[2]),"Fallen head out of shot")
	return Vector3(travel.x,peak,travel.z)

func run():
	ring=load("res://Ring.tscn").instantiate()
	root.add_child(ring)
	ring.set_reduced(true)
	check(is_equal_approx(root.scaling_3d_scale,0.74) and not ring.grade.visible,"Performance setting")
	ring.set_reduced(false)
	check(is_equal_approx(root.scaling_3d_scale,1.0) and ring.grade.visible,"Cinematic setting")
	var Fall=load("res://fall.gd")
	Fall.only=0
	var r:=Vector3.RIGHT
	var left:Vector3=finish(2,4,Vector3.ZERO,r,true)
	var right:Vector3=finish(3,4,Vector3.ZERO,r,true)
	check(left.x>0.6 and right.x>0.6 and left.z*right.z<0,"Hook directions")
	var jab:Vector3=finish(0,0,Vector3.ZERO,r)
	var cross:Vector3=finish(1,4,Vector3.ZERO,r)
	check(cross.x>jab.x and jab.x>0.0,"Power travel")
	var upper:Vector3=finish(5,4,Vector3.ZERO,r)
	check(upper.y>cross.y+0.03,"Uppercut lift")
	finish(2,1,Vector3.ZERO,Vector3.BACK)
	finish(3,4,Vector3(2.79,0,0),r)
	check(ring.b.get_child(0).fall.rope,"No rope response")
	finish(5,4,Vector3(2.77,0,2.77),Vector3(1,0,1).normalized())
	# Every other way of going down, from every kind of punch.
	for style in range(1,7):
		Fall.only=style
		print("Fall style ",style)
		for shot in [[2,4],[1,4],[5,4],[3,5],[0,0]]: finish(shot[0],shot[1],Vector3.ZERO,r)
	finish(3,4,Vector3(2.6,0,-2.4),r)
	Fall.only=-1
	ring.reset()
	var m=ring.a.get_child(0)
	check(m.fall==null and ring.b.get_child(0).fall==null,"Reset")
	var prev:Vector3=m.soles[1]
	var moved:=[false,false]
	var anchored:=true
	for i in 58:
		ring.simulate([Vector3.FORWARD,-1,0],REST)
		ring.present()
		if m.swinging>=0: moved[m.swinging]=true
		if m.swinging==0 and not m.soles[1].is_equal_approx(prev): anchored=false
		prev=m.soles[1]
	check(anchored and moved[0] and moved[1],"Planted support foot")
	print("Fall failures: ",failures)
	quit(1 if failures else 0)
