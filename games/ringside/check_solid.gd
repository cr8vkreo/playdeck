extends SceneTree
# Nobody goes through anybody: two boxers fight, and every picture is measured joint by joint as it is drawn.
# A glove may press into what it hits; a body, a head, an arm or a leg may not stand inside another one.
# Run: bash tests/ringside.sh check_solid      SEED, ROUNDS
const REST=[Vector3.ZERO,-1,0]
# joints: hip chest head, then for each side shoulder elbow glove thigh knee foot
const LIMBS:=[[0,1,0.125,"trunk"],[1,1,0.150,"chest"],[2,2,0.105,"head"],[3,4,0.045,"upper arm"],[9,10,0.045,"upper arm"],[4,5,0.038,"forearm"],[10,11,0.038,"forearm"],[5,5,0.070,"glove"],[11,11,0.070,"glove"],[6,7,0.070,"thigh"],[12,13,0.070,"thigh"],[7,8,0.045,"shin"],[13,14,0.045,"shin"]]
var failures:=0
func _initialize():
	call_deferred("run")
func shapes(f) -> Array:
	var m=f.get_child(0)
	var t:Transform3D=m.global_transform
	var k:float=f.tall
	var out:=[]
	for l in LIMBS: out.append([t*m.joints[l[0]],t*m.joints[l[1]],l[2]*k,l[3]])
	return out
func run():
	var env:=func(n:String,d:int) -> int: return int(OS.get_environment(n)) if OS.has_environment(n) else d
	seed(env.call("SEED",3))
	var r=load("res://Ring.tscn").instantiate()
	root.add_child(r)
	await process_frame
	var looks:=0
	var said:={}
	var worst:={}
	var deep:=0
	for bout in env.call("ROUNDS",6):
		r.start_match(2,false)
		r.a.dress([bout*2,bout*2+3][0]%6) if r.a.has_method("dress") else null
		r.active=true
		var hold:=0
		var press:=-1
		var flags:=0
		var walk:=Vector3.ZERO
		for t in 1500:
			hold-=1
			press=-1
			if hold<=0:
				hold=randi_range(5,26)
				walk=Vector3(randf_range(-0.4,1.0),0,randf_range(-0.7,0.7))
				flags=r.a.BLOCK if randf()<0.3 else 0
				if randf()<0.75: press=randi_range(0,5)
			r.simulate([walk,press,flags],r.cpu())
			r.present()
			if t<700:
				for f in [r.a,r.b]:
					if f.hp<35: f.hp=100; f.vital=100
			elif t==700:          # and one goes down
				var f=[r.a,r.b][bout%2]
				f.go_down()
			if r.finished(): break
			var lying:="down " if r.a.buckled or r.b.buckled else ""
			if t<30 or t%2: continue
			looks+=1
			var A:=shapes(r.a)
			var B:=shapes(r.b)
			for x in A:
				for y in B:
					var pair:String=lying+x[3]+"/"+y[3] if x[3]<y[3] else lying+y[3]+"/"+x[3]
					var q:=Geometry3D.get_closest_points_between_segments(x[0],x[1]+Vector3(0,0.001,0),y[0],y[1]+Vector3(0,0.001,0))
					var d:float=x[2]+y[2]-q[0].distance_to(q[1])
					if d<(0.075 if "glove" in pair else 0.045): continue
					deep+=1
					said[pair]=said.get(pair,0)+1
					if d>worst.get(pair,[0.0])[0]: worst[pair]=[snappedf(d,0.01),snappedf(r.a.position.distance_to(r.b.position),0.01),"kind %d/%d tick %d/%d"%[r.a.kind,r.b.kind,r.a.tick,r.b.tick]]
	var keys:=said.keys()
	keys.sort_custom(func(p,q): return said[p]>said[q])
	for k in keys: print("solid %5d of %d  %-22s %s"%[said[k],looks,k,worst[k]])
	if looks<1200 or deep>looks*0.04:
		push_error("Bodies stand in each other: %d of %d looks"%[deep,looks])
		failures+=1
	print("Solid failures: %d"%failures)
	quit(failures)
