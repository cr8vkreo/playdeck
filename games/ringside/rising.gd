extends RefCounted

# Getting up from the canvas. A pose here is what the bones do, not where the
# joints are: a place for the hips, a turn for the trunk, and a direction for
# every limb. Poses mix without anything getting shorter on the way, and the
# lengths are the boxer's own. The way up from the back is a real one (see
# tools/ringside/rising.gd), from the front it is built from hands and knees.
const PAIRS := [[3,4],[4,5],[6,7],[7,8],[9,10],[10,11],[12,13],[13,14]]
const LONG := [0.329,0.329,0.431,0.431,0.329,0.329,0.431,0.431]
const FLOOR := [0.17,0.15,0.13,0.10,0.075,0.09,0.11,0.075,0.076,0.10,0.075,0.09,0.11,0.075,0.076]
static var clip:=[]
var front:=false
var ready_:=false
var way:=0.0               # where the head lies, seen from above
var start:=Vector3.ZERO
var toes:=[Vector3.RIGHT,Vector3.RIGHT]
var up_for:=0.0            # how much of the way is done, 0 to 1

static func frame(up:Vector3,across:Vector3) -> Basis:
	var y:=up.normalized()
	var x:=y.cross(across)
	if x.length_squared()<0.00001: x=y.cross(Vector3.RIGHT if absf(y.x)<0.8 else Vector3.BACK)
	x=x.normalized()
	return Basis(x,y,x.cross(y))

# From the fifteen points to a pose.
static func read(p:PackedVector3Array) -> Dictionary:
	var trunk:=frame(p[1]-p[0],p[9]-p[3])
	var back:=trunk.inverse()
	var o:={hip=p[0],trunk=trunk.get_rotation_quaternion(),chest=back*(p[1]-p[0]),head=back*(p[2]-p[1]),arms=[back*(p[3]-p[1]),back*(p[9]-p[1])],legs=[back*(p[6]-p[0]),back*(p[12]-p[0])],bones=[],long=[]}
	for q in PAIRS:
		var v:=p[q[1]]-p[q[0]]
		o.long.append(maxf(v.length(),0.05))
		o.bones.append(v.normalized() if v.length()>0.001 else Vector3.DOWN)
	return o

static func sweep(a:Vector3,b:Vector3,t:float) -> Vector3:
	if a.dot(b)<-0.98: a=(a+Vector3(0.05,0.08,0.05)).normalized()
	return a.slerp(b,t).normalized()

static func mix(a:Dictionary,b:Dictionary,t:float) -> Dictionary:
	if t<=0.0: return a
	if t>=1.0: return b
	var o:={hip=a.hip.lerp(b.hip,t),trunk=a.trunk.slerp(b.trunk,t),chest=a.chest.lerp(b.chest,t),head=a.head.lerp(b.head,t),arms=[],legs=[],bones=[],long=[]}
	for i in 2:
		o.arms.append(a.arms[i].lerp(b.arms[i],t))
		o.legs.append(a.legs[i].lerp(b.legs[i],t))
	for i in 8:
		o.bones.append(sweep(a.bones[i],b.bones[i],t))
		o.long.append(lerpf(a.long[i],b.long[i],t))
	return o

static func turned(a:Dictionary,by:Basis,move:Vector3) -> Dictionary:
	var o:=a.duplicate()
	o.hip=by*a.hip+move
	o.trunk=by.get_rotation_quaternion()*a.trunk
	o.bones=a.bones.map(func(v): return by*v)
	return o

static func points(a:Dictionary) -> PackedVector3Array:
	var p:=PackedVector3Array()
	p.resize(15)
	var trunk:=Basis(a.trunk)
	p[0]=a.hip
	p[1]=p[0]+trunk*a.chest
	p[2]=p[1]+trunk*a.head
	for i in 2:
		p[3+6*i]=p[1]+trunk*a.arms[i]
		p[6+6*i]=p[0]+trunk*a.legs[i]
	for i in 8: p[PAIRS[i][1]]=p[PAIRS[i][0]]+a.bones[i]*a.long[i]
	return p

# The boxer's own size for a pose that was made on somebody else.
static func fit(a:Dictionary,own:Dictionary) -> Dictionary:
	a.chest=a.chest.normalized()*own.chest.length()
	a.head=a.head.normalized()*own.head.length()
	for i in 2:
		a.arms[i]=a.arms[i].normalized()*own.arms[i].length()
		a.legs[i]=a.legs[i].normalized()*own.legs[i].length()
	a.long=own.long.duplicate()
	return a

static func load_clip():
	for row in JSON.parse_string(FileAccess.get_file_as_string("res://rising.json")).poses:
		var p:=PackedVector3Array()
		for i in 15: p.append(Vector3(row[i*3],row[i*3+1],row[i*3+2]))
		var o:=read(p)
		o.toes=[]
		for i in 2: o.toes.append((Vector3(row[45+i*3],row[46+i*3],row[47+i*3])-p[8+6*i]).normalized())
		clip.append(o)

static func at(t:float) -> Dictionary:
	var k:=clampf(t*30.0,0.0,clip.size()-1.001)
	var i:=int(k)
	var o:=mix(clip[i],clip[i+1],k-i)
	o.toes=[sweep(clip[i].toes[0],clip[i+1].toes[0],k-i),sweep(clip[i].toes[1],clip[i+1].toes[1],k-i)]
	return o

# Somebody on their front: hands beside the ribs, then hands and knees.
static func made(hip:Vector3,pitch:float,head:float,arms:Array,legs:Array) -> Dictionary:
	var trunk:=Basis(Vector3.BACK,pitch)
	var o:={hip=hip,trunk=trunk.get_rotation_quaternion(),chest=Vector3(0,0.46,0),head=Vector3(0.10,0.30,0).rotated(Vector3.BACK,head),arms=[Vector3(0,0.03,-0.22),Vector3(0,0.03,0.22)],legs=[Vector3(0,0,-0.10),Vector3(0,0,0.10)],bones=[],long=LONG.duplicate(),toes=[]}
	for s in [-1.0,1.0]:
		for v in arms+legs: o.bones.append((v*Vector3(1,1,s)).normalized())
	return o
static func prone() -> Dictionary:
	var o:=made(Vector3(0,0.15,0),-PI/2+0.03,0.25,[Vector3(-0.55,-0.10,0.75),Vector3(0.95,-0.18,-0.25)],[Vector3(-1,-0.04,0.10),Vector3(-1,-0.05,0.05)])
	o.toes=[Vector3(-0.5,-0.85,0).normalized(),Vector3(-0.5,-0.85,0).normalized()]
	return o
static func pushed() -> Dictionary:      # on the hands, the hips still down
	var o:=made(Vector3(0,0.19,0),-PI/2+0.52,0.05,[Vector3(-0.30,-0.80,0.45),Vector3(0.45,-0.85,-0.20)],[Vector3(-1,-0.10,0.12),Vector3(-1,-0.10,0.05)])
	o.toes=[Vector3(-0.4,-0.9,0).normalized(),Vector3(-0.4,-0.9,0).normalized()]
	return o
static func crawl() -> Dictionary:
	var o:=made(Vector3(0,0.49,0),-PI/2+0.20,-0.15,[Vector3(-0.10,-1,0.18),Vector3(0.12,-1,-0.06)],[Vector3(0.10,-1,0.08),Vector3(-1,-0.02,0.04)])
	o.toes=[Vector3(-0.35,-0.94,0).normalized(),Vector3(-0.35,-0.94,0).normalized()]
	return o
static func halfway() -> Dictionary:     # the left foot comes through
	var o:=made(Vector3(0.02,0.50,0),-0.88,-0.20,[Vector3(0.15,-1,0.22),Vector3(0.35,-0.94,-0.10)],[Vector3(0.10,-1,0.08),Vector3(-1,-0.02,0.04)])
	o.bones[2]=Vector3(0.80,-0.05,-0.22).normalized()
	o.bones[3]=Vector3(-0.22,-1.0,0.03).normalized()
	o.toes=[Vector3(1,-0.03,-0.12).normalized(),Vector3(-0.35,-0.94,0).normalized()]
	return o

static func soft(a:float,b:float,x:float) -> float:
	var t:=clampf((x-a)/(b-a),0.0,1.0)
	return t*t*t*(t*(t*6.0-15.0)+10.0)

# Bends a limb so its end is at a place, the middle going the way it went.
static func reach(p:PackedVector3Array,at_:int,to:Vector3,pole:Vector3):
	var a:=p[at_]
	var l1:=a.distance_to(p[at_+1])
	var l2:=p[at_+1].distance_to(p[at_+2])
	var way_:=to-a
	var d:=clampf(way_.length(),absf(l1-l2)+0.01,(l1+l2)*0.995)
	way_=way_.normalized()
	var out:=(p[at_+1]-a).slide(way_)
	out+=pole.slide(way_)*0.09
	var along:=(l1*l1-l2*l2+d*d)/(2.0*d)
	p[at_+1]=a+way_*along+out.normalized()*sqrt(maxf(0.0,l1*l1-along*along))
	p[at_+2]=a+way_*d

func begin(p:PackedVector3Array):
	if clip.is_empty(): load_clip()
	ready_=true
	var trunk:=frame(p[1]-p[0],p[9]-p[3])
	front=trunk.x.y<-0.30                       # the chest looks at the canvas
	var head:=(p[1]-p[0])*Vector3(1,0,1)
	if head.length()<0.12: head=(p[1]-p[7].lerp(p[13],0.5))*Vector3(1,0,1)
	if front: way=atan2(-head.z,head.x)          # they will face where the head is
	else: way=atan2(head.z,-head.x)              # or where the feet are
	start=p[0]*Vector3(1,0,1)

# No limb turns faster than a tired one can, whatever is asked of it.
var held:=[]
var body:=Quaternion.IDENTITY
func settle(o:Dictionary):
	if held.size()==8:
		var off:float=body.angle_to(o.trunk)
		if off>0.055: o.trunk=body.slerp(o.trunk,0.055/off)
		for i in 8:
			var to:Vector3=o.bones[i]
			var gap:float=held[i].angle_to(to)
			var most:float=0.085 if i%4<2 else 0.075
			if gap>most:
				var axis:Vector3=held[i].cross(to)
				if axis.length()<0.05: axis=held[i].cross(Vector3.UP if absf(held[i].y)<0.9 else Vector3.RIGHT)
				o.bones[i]=held[i].rotated(axis.normalized(),most)
	held=o.bones.duplicate()
	body=o.trunk

# r: 0 down, 1 kneeling. lying: the points now. knee: the pose to end in.
# breath is a clock, so nobody holds still like a statue.
func pose(lying:PackedVector3Array,knee:PackedVector3Array,r:float,breath:float) -> PackedVector3Array:
	if not ready_: begin(lying)
	var last:=read(knee)
	var goal:Dictionary
	var here:Dictionary
	var end:=soft(0.74,1.0,r) if not front else soft(0.72,1.0,r)
	if front:
		var a:=fit(prone(),last)
		var b:=fit(pushed(),last)
		var c:=fit(crawl(),last)
		var d:=fit(halfway(),last)
		here=mix(mix(mix(a,b,soft(0.14,0.34,r)),c,soft(0.30,0.52,r)),d,soft(0.52,0.76,r))
		toes=[sweep(a.toes[0],d.toes[0],soft(0.52,0.76,r)),a.toes[1]]
	else:
		# To the elbow, a rest, onto the hand and the foot.
		var t:=0.42*soft(0.08,0.36,r)+0.12*soft(0.30,0.52,r)+0.53*soft(0.46,0.80,r)
		goal=at(t)
		toes=[goal.toes[0],goal.toes[1]]
		here=fit(goal,last)
	# Turn to the other boxer while the weight is on the hands.
	var spin:=lerp_angle(way,0.0,soft(0.40,0.86,r))
	var turn:=Basis(Vector3.UP,spin)
	var first:Vector3=(prone() if front else clip[0]).hip
	var go:=soft(0.34,0.90,r)
	var move:Vector3=start.lerp(Vector3(last.hip.x,0,last.hip.z),go)
	here=turned(here,turn,Vector3.ZERO)
	here.hip=Vector3(move.x,here.hip.y,move.z)+turn*Vector3((goal.hip.x-first.x)*(1.0-go) if goal else 0.0,0,0)
	var out:=mix(read(lying),here,soft(0.0,0.24,r))
	out=mix(out,last,end)
	# Breathing hard, the head heavy.
	var tired:=(1.0-end)*smoothstep(0.05,0.3,r)
	out.trunk=out.trunk*Quaternion(Vector3.BACK,0.022*sin(breath*2.6)*tired)
	out.head=out.head.rotated(Vector3.BACK,(0.05*sin(breath*1.3)-0.10)*tired)
	settle(out)
	var p:=points(out)
	# Nothing goes through the canvas, and something always rests on it.
	# The weight is on hips, knees and feet: the arms bend to reach the canvas.
	var ankle:=[0.0,0.0]
	for i in 2:
		var tip:Vector3=turn*toes[i]
		ankle[i]=0.075+0.05*maxf(0.0,-tip.y)*(1.0-end)*smoothstep(0.05,0.25,r)
	var low:=9.0
	for i in 15:
		if i in [4,5,10,11]: continue
		low=minf(low,p[i].y-(ankle[int(i==14)] if i in [8,14] else FLOOR[i]))
	# Lying, a body sinks in as deep as the fall left it, and no deeper.
	var sunk:=0.0
	for i in 15: if not i in [4,5,10,11]: sunk=minf(sunk,lying[i].y-FLOOR[i])
	var rest:=smoothstep(0.02,0.20,r)
	var lift:=maxf(-low*rest,sunk*(1.0-rest)-low)*(1.0-soft(0.90,1.0,r))
	for i in 15: p[i].y+=lift
	var trunk:=Basis(out.trunk)
	for i in 2:
		var hand:Vector3=p[5+6*i]
		var pole:Vector3=(-trunk.x+trunk.z*(0.6 if i else -0.6))*soft(0.03,0.25,r)
		var plant:float=soft(0.16,0.30,r)*(1.0-soft(0.66,0.78,r)) if front else (soft(0.18,0.32,r)*(1.0-soft(0.64,0.76,r)) if i==0 else 0.0)
		var height:float=maxf(FLOOR[5],lerpf(hand.y,FLOOR[5],plant))
		# The free arm swings through in front, not over the head.
		if not front: height=lerpf(height,minf(height,maxf(FLOOR[5],p[3+6*i].y-0.10)),soft(0.15,0.40,r))
		height=lerpf(height,maxf(hand.y,0.0),end)
		reach(p,3+6*i,Vector3(hand.x,height,hand.z),pole)
		p[4+6*i].y=maxf(p[4+6*i].y,FLOOR[4])
		var foot:Vector3=p[8+6*i]
		if foot.y<ankle[i]: reach(p,6+6*i,Vector3(foot.x,ankle[i],foot.z),trunk.x)
	for i in 2: toes[i]=sweep(turn*toes[i],Vector3(1,0,0.12*(1 if i else -1)).normalized() if i==0 else Vector3(-0.2,-0.98,0.05).normalized(),end)
	up_for=r
	return p
