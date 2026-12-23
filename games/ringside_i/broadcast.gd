extends Camera3D

var focus := Vector3.ZERO
var range_m := 3.8
var bias := 0.0
var elevation := 1.62
var finish_mix:=0.0
var headroom:=0.0
var lens:=35.0
var ringside := true
var zoom := 0.0
var drive:=0.0
var swing:=0.0

func reset():
	focus = Vector3.ZERO
	range_m = 3.8
	elevation = 1.62
	bias = 0
	zoom = 0
	drive=0
	swing=0
	finish_mix=0
	headroom=0

# A hit pause: the picture punches in and rattles while the bodies hold.
var punch:=0.0

func shake(left:int):
	if not ringside or left<3: return
	var side:=1.0 if left%2 else -1.0
	h_offset=0.006*side*minf(left,8)
	v_offset=0.004*(1.0 if left%4<2 else -1.0)*minf(left,8)

func follow(a,b,axis:Vector3,fx):
	h_offset=0
	v_offset=0
	punch=lerpf(punch,fx.weight if ringside else 0.0,0.5 if fx.weight>punch else 0.12)
	fov=lens-3.2*punch
	var mid:Vector3 = (a.position+b.position)*0.5
	var target:=mid
	var falling:=false
	var lift:=0.0
	for f in [a,b]:
		var doll=f.get_child(0).fall
		if doll:
			falling=true
			lift=maxf(lift,clampf(doll.points[2].y-1.51,0,0.36))
			var point:Vector3=doll.points[0].lerp(doll.points[1],0.57)
			target=target.lerp(Vector3(point.x,0,point.z),0.55)
	# Rise with an uppercut, then ease down as the shoulders fall.
	headroom=lerpf(headroom,lift,0.38 if lift>headroom else 0.12)
	finish_mix=move_toward(finish_mix,1 if falling else 0,0.035)
	var gap:float = a.position.distance_to(b.position)
	var rush:Vector3 = (a.velocity+b.velocity)*0.5
	var exchange:float = a.extension()-b.extension()
	var pressure:float = clampf(rush.dot(axis)+exchange*0.46,-1,1)
	var close := clampf((1.9-gap)/1.0,0,1)
	var normal := axis.cross(Vector3.UP)
	var aim := mid
	# Broadcast framing like the console game: further back and a little
	# higher, both fighters head to toe, steady through exchanges.
	var distance := maxf(4.45,2.0+gap*1.3)
	var height := 1.78
	zoom = lerpf(zoom,1 if ringside and (a.opening>0 or b.opening>0) else 0,0.117 if a.opening>0 or b.opening>0 else 0.063)
	if ringside:
		# Start low during the load and track the reaction, easing out
		# after contact. Keep the lens steady through a jab series.
		var blow:=0.0
		var turn:=0.0
		if not falling:
			for f in [a,b]:
				var hit:float=f.impact*f.reaction()
				blow=maxf(blow,maxf(hit,f.load_up()*0.48))
				turn+=hit*(1.0 if f==b else -1.0)
		drive=lerpf(drive,blow,0.23 if blow>drive else 0.054)
		swing=lerpf(swing,turn,0.115)
		distance-=0.14*drive*close
		height-=0.06*drive
		aim+=axis*swing*0.11
		aim += normal*(a.lean.z-b.lean.z)*0.18
		# Drift toward the open shoulder at pocket range, ease back
		# when a boxer circles out. No additional camera on low settings.
		var guard:float=a.guard_pose-b.guard_pose
		distance -= 0.26*close
		pressure+=close*(0.53*guard+0.39*(a.lean.z+b.lean.z))
		if not falling:
			var threat:=smoothstep(0,28,maxi(a.rocked,b.rocked))
			distance-=0.135*threat*close
			height-=0.10*threat
			aim+=axis*0.12*threat*signf(b.rocked-a.rocked)
		height -= close*0.18
		aim += rush*0.064 + axis*exchange*0.032
	if falling:
		aim=target
		distance=lerpf(distance,4.2 if ringside else 4.75,finish_mix)+headroom
		height=lerpf(height,2.24,finish_mix)
	bias = lerpf(bias,pressure*0.53+swing*0.46 if ringside else 0.0,0.041)
	elevation = lerpf(elevation,height,0.058)
	range_m = lerpf(range_m,distance,0.055 if distance<range_m else 0.14)
	focus = focus.lerp(aim,0.17)
	var framing := 0.80+0.04*close if ringside else 0.75
	framing=lerpf(framing,0.66,finish_mix)+headroom*0.84
	var offset:Vector3 = fx.jolt if ringside else Vector3.ZERO
	var kick:float = fx.kick if ringside else 0
	position = focus+normal*(range_m-kick*0.13-zoom*0.26)+Vector3.UP*elevation-axis*(0.35+bias+zoom*0.36)-offset*0.4
	look_at(focus+Vector3.UP*(framing+zoom*0.092+(drive*0.079 if ringside else 0.0))+offset*0.56)
	if ringside: rotate_object_local(Vector3.BACK,fx.roll)
