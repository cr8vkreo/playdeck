extends RefCounted

# World-space particles. Pelvis, sternum, skull, then shoulder, elbow,
# fist, hip socket, knee and ankle for each side. Metres, 60 Hz.
const RADIUS=[0.17,0.174,0.146,0.107,0.074,0.094,0.11,0.085,0.078,0.107,0.074,0.094,0.11,0.085,0.078]
const MOBILITY=[0.38,0.35,0.83,0.7,1.3,1.42,0.65,0.96,1.3,0.7,1.3,1.42,0.65,0.96,1.3]
var points:=PackedVector3Array()
var previous:=PackedVector3Array()
var links:Array[Vector4]=[]
var braces:Array[Vector4]=[]
var floor_ticks:=0
var landed:=false
var thud:=0.0
var rope:=false
var street:=false
# Slow motion: the picture between two steps of the fall.
var shown:=PackedVector3Array()
var from:=PackedVector3Array()
var carry:=0.0
# How the legs go. Read from the punch, so both sides of a match see the same.
enum { THROWN, SPUN, PLANK, FACE, CRUMPLE, SIT, FOLD }
var style:=THROWN
static var only:=-1        # for checks and pictures
var way:=Vector3.ZERO      # where the punch pushed
var turn:=Vector3.ZERO     # sideways across that
var age:=0

# Which one fits: hooks spin, straights drop people flat or on their face,
# uppercuts lift or sit them down, body shots fold them.
static func pick(f) -> int:
	if only>=0: return only
	if f.hit_at>=3: return [FOLD,FACE,FOLD][f.hit_mix]
	var hard:bool=f.impact>=0.8
	match f.hit_way:
		1: return [SPUN,FACE if hard else CRUMPLE,THROWN][f.hit_mix]
		2: return [THROWN,PLANK,SIT][f.hit_mix]
	return [PLANK if hard else SIT,FACE,CRUMPLE][f.hit_mix]

# Moves the fall on by part of a step.
func creep(rate:float):
	carry+=rate
	var hit:=0.0
	while carry>=1.0:
		carry-=1.0
		advance()
		hit=maxf(hit,thud)
	thud=hit
	if from.size()!=points.size(): return
	for i in points.size(): shown[i]=from[i].lerp(points[i],carry)

func link(i:int,j:int,stiff:=1.0):
	links.append(Vector4(i,j,points[i].distance_to(points[j]),stiff))

func brace(i:int,j:int,stiff:float):
	braces.append(Vector4(i,j,points[i].distance_to(points[j]),stiff))

func launch(f, pose:PackedVector3Array):
	street=f.bare
	points=f.global_transform*pose
	previous=points.duplicate()
	shown=points.duplicate()
	from=points.duplicate()
	var push:Vector3=f.impulse.normalized()
	var energy:float=clampf(f.impact,0.25,1.32)
	var spin:Vector3=push.cross(Vector3.UP)
	style=pick(f)
	way=push
	turn=spin*(1.0 if f.twist+f.recoil.z>=0 else -1.0)
	var fling:float=[1.0,0.62,0.50,0.16,0.22,0.42,0.12][style]
	var hop:float=[1.0,0.8,0.35,0.25,0.0,0.15,0.0][style]
	var whirl:float=[1.0,2.3,0.25,0.5,0.7,0.2,0.3][style]
	# Apply much more velocity above the belt. The trailing feet create
	# angular momentum and the hook gives the shoulders opposing velocities.
	for i in points.size():
		var h:=clampf(points[i].y/1.6,0,1)
		var drive:float=(0.32+2.55*h*h)*(0.75+energy)
		var lift:float=(0.21+energy*0.56+f.launch_lift)*(0.6+0.67*h)
		var vel:Vector3=push*drive*fling+Vector3.UP*lift*hop
		var radial:=points[i]-points[0]
		vel+=Vector3.UP.cross(radial)*f.twist*3.55*whirl
		if style==SPUN: vel+=Vector3.UP.cross(radial)*signf(f.twist+0.001)*1.6
		if i in [5,11]: vel=vel*0.64+spin*(1 if i==5 else -1)*0.83+Vector3.UP*0.58
		if i in [8,14]: vel=vel*0.19-push*0.28
		previous[i]-=vel/60.0
	link(0,1)
	link(1,2)
	link(0,2,0.79)
	link(3,9)
	link(6,12)
	link(3,12,0.57)
	link(9,6,0.57)
	for base in [3,9]:
		link(base,1)
		link(base,0)
		link(base,2,0.56)
		link(base,base+1)
		link(base+1,base+2)
		link(base+3,0)
		link(base+3,1,0.8)
		link(base+3,base+4)
		link(base+4,base+5)
		# Weak cross-links keep the elbow bend, hands near the trunk
		# and thighs in line through launch. Let them yield on landing.
		brace(base,base+2,0.062)
		brace(base+1,0,0.075)
		brace(base+2,1,0.019)
		brace(base+3,base+5,0.086)
		brace(base+4,1,0.028)
	brace(7,13,0.058)
	brace(8,14,0.038)
	if style==PLANK:
		# Out on the feet: stiff from the neck to the heels until the canvas.
		for i in [6,12]: brace(1,i+1,0.5)
		for i in [7,13]: brace(0,i+1,0.5)
		brace(2,6,0.4)
		brace(2,12,0.4)

func constrain(i:int,j:int,dist:float,k:float):
	var line:=points[j]-points[i]
	var length:=line.length()
	if length<0.0001: return
	var fix:Vector3=line*((length-dist)*k/(length*(MOBILITY[i]+MOBILITY[j])))
	points[i]+=fix*MOBILITY[i]
	points[j]-=fix*MOBILITY[j]

# What the body still does by itself on the way down, in metres a second
# added per tick.
func buckle():
	var push:=func(list:Array,dv:Vector3):
		for i in list: previous[i]-=dv/60.0
	match style:
		FACE:
			# Stops dead, then tips over the front foot.
			if age<30: push.call([1,2,3,9],-way*0.21)
			if age<30: push.call([0,6,12],-way*0.03)
			if age<16: push.call([4,5,10,11],Vector3.DOWN*0.10)
		CRUMPLE:
			# The knees go and everything else follows them down.
			if age<14: push.call([7,13],-way*0.16+Vector3.DOWN*0.10)
			if age>12 and age<30: push.call([1,2,3,9],turn*0.10+way*0.02)
		SIT:
			if age<16: push.call([0,6,12],way*0.13+Vector3.DOWN*0.09)
			if age<16: push.call([1,2],-way*0.06)
			if age>=22: push.call([1,2,3,9],way*0.10)
		FOLD:
			# Bent over the glove, then down over the shoulder.
			if age<22: push.call([1,2,3,9],-way*0.10+Vector3.DOWN*0.05)
			if age<22: push.call([0],way*0.05)
			if age>10 and age<34: push.call([2,9 if turn.dot(points[9]-points[3])>0 else 3],turn*0.12)

func advance():
	thud=0
	from=points.duplicate()
	shown=points.duplicate()
	if landed: floor_ticks+=1
	if floor_ticks>48: return
	var brace_weight:=lerpf(1,0.075,smoothstep(0,12,floor_ticks))
	var core:Vector3=points[1]-previous[1]
	age+=1
	if not landed: buckle()
	for i in points.size():
		var v:Vector3=(points[i]-previous[i])*(0.994 if not landed else 0.93)
		if i in [4,5,7,8,10,11,13,14]:
			v=v.lerp(core,0.029 if not landed else 0.083)
		previous[i]=points[i]
		points[i]+=v-Vector3.UP*(11.5/3600.0)
	for iteration in 6:
		for b in braces: constrain(int(b.x),int(b.y),b.z,b.w*brace_weight)
		for bone in links: constrain(int(bone.x),int(bone.y),bone.z,bone.w)
		# Stop knees crossing, wrists cutting through ribs, and limbs
		# folding back onto themselves.
		for base in [3,9]:
			if points[base+1].distance_squared_to(points[1])<0.058:
				constrain(base+1,1,0.242,0.7)
			if points[base+2].distance_squared_to(points[1])<0.067:
				constrain(base+2,1,0.26,0.74)
			if points[base+5].distance_squared_to(points[base+3])<0.115:
				constrain(base+5,base+3,0.34,0.78)
			if points[base+2].distance_squared_to(points[base])<0.048:
				constrain(base+2,base,0.22,0.7)
		if points[8].distance_squared_to(points[14])>0.85: constrain(8,14,0.92,0.6)
		if points[7].distance_squared_to(points[13])<0.04: constrain(7,13,0.2,0.8)
		for i in points.size():
			var p:=points[i]
			var radius:float=RADIUS[i]
			var v:=p-previous[i]
			if p.y<radius:
				p.y=radius
				if v.y<0:
					if i<3 and not landed and v.y< (-0.043 if style==THROWN else -0.02):
						thud=maxf(thud,-v.y*60)
					previous[i]=p-Vector3(v.x*0.72,-v.y*0.073,v.z*0.72)
			var limit:=(4.82 if street else 3.17)-radius
			for axis in [0,2]:
				if absf(p[axis])>limit:
					rope=not street
					p[axis]=signf(p[axis])*limit
					previous[i][axis]=p[axis]+v[axis]*0.19
			points[i]=p
	# Slid down softly, against the ropes for one.
	if not landed and age>58: thud=maxf(thud,0.9)
	if thud>0: landed=true
	shown=points.duplicate()
