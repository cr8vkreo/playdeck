extends "sculpt.gd"
# Builds a fighter from a wardrobe look, on the same joints and with the same
# punches and reach as everybody else.
const W=preload("wardrobe.gd")
const GOLD:=Color("e8b23c")
var look:Array
var woman:=false
var trim:Color
var rng:=RandomNumberGenerator.new()
var covered:=false   # headwear hides the top of the hair

func build_look(data:Array,alt:=false) -> Dictionary:
	look=data
	woman=look[W.FRAME]==1
	blue=true
	skin=Color(W.SKINS[look[W.SKIN]])
	hair=Color(W.HAIRS[look[W.HAIR_COLOR]])
	cloth=paint(W.TRUNKS_COLOR)
	trim=paint(W.TRIM)
	# The same fighter in both corners: the second one swaps kit colours.
	if alt:
		var swap:=cloth
		cloth=trim
		trim=swap
		if cloth.is_equal_approx(trim): cloth=Color("cf2422")
	covered=look[W.HAT] in [2,3,4,5]
	rng.seed=77
	material.shader=preload("fighter.gdshader")
	material.set_shader_parameter("grain",detail_texture())
	material.set_shader_parameter("detail",1.0 if fine else 0.0)
	begin()
	make_head()
	make_body()
	make_limbs()
	return surfaces

func paint(row:int) -> Color:
	return Color(W.COLORS[look[row]])

func put(kind:float,c:Color,p:Vector3,x:float,y:float,z:float,tilt:=0.0,n:=8):
	surface_kind=kind
	detail(c,p,x,y,z,tilt,n)
	surface_kind=-1.0

func shape(kind:float,c:Color,profile:Array,at:=Vector3.ZERO,n:=14,roundness:=1.0):
	surface_kind=kind
	form(c,profile,at,n,roundness)
	surface_kind=-1.0

# A tube along a path: locs, braids, chains, scars.
func strand(kind:float,c:Color,path:Array,r0:float,r1:float,n:=6,beads:=0.0):
	for j in path.size():
		var p:Vector3=path[j]
		var along:Vector3=(path[mini(j+1,path.size()-1)]-path[maxi(j-1,0)]).normalized()
		var x:=along.cross(Vector3.BACK if absf(along.z)<0.8 else Vector3.RIGHT).normalized()
		var z:=along.cross(x)
		var r:=lerpf(r0,r1,j/float(maxi(1,path.size()-1)))*(1.0+(beads if j%2 else -beads))
		var shade:=1.0 if j%2==0 or beads==0 else 0.72
		for i in n:
			var a:=TAU*i/n
			tool.set_color(Color(c.r*shade,c.g*shade,c.b*shade,kind))
			tool.add_vertex(p+(x*cos(a)+z*sin(a))*r)
			if j>0:
				var l:=count-n+i
				var k:=count-n+(i+1)%n
				for idx in [l,l+n,k,k,l+n,k+n]: tool.add_index(idx)
		count+=n
	for i in range(1,n-1):
		for idx in [0,i,i+1]: tool.add_index(count-path.size()*n+idx)
		for idx in [0,i+1,i]: tool.add_index(count-n+idx)

# One ringlet.
func ringlet(c:Color,at:Vector3,out:Vector3,big:float,thin:float):
	var x:=out.cross(Vector3.UP if absf(out.y)<0.9 else Vector3.RIGHT).normalized()
	var y:=out.cross(x)
	var path:=[]
	for i in 11:
		var a:=TAU*i/8.5
		path.append(at+(x*cos(a)+y*sin(a))*big*(1.0-i*0.05)*Vector3.ONE+out*i*thin*0.34)
	strand(HAIR,c,path,thin,thin*0.45,6)

const FACE:=[[-0.149,0.041,0.041,0.076],[-0.13,0.083,0.065,0.045],[-0.098,0.102,0.083,0.024],[-0.052,0.119,0.096,0.004],[-0.024,0.132,0.108,-0.003],[0.006,0.121,0.102,-0.005],[0.037,0.137,0.107,-0.004],[0.08,0.126,0.105,-0.01],[0.118,0.103,0.092,-0.016],[0.144,0.065,0.058,-0.021]]
# A point on the skin of the face: height, and angle from straight ahead.
func skin_at(y:float,a:float,off:=0.0) -> Vector3:
	var j:=0
	while j<FACE.size()-2 and FACE[j+1][0]<y: j+=1
	var p:Array=FACE[j]
	var q:Array=FACE[j+1]
	var t:=clampf((y-p[0])/(q[0]-p[0]),0,1)
	var c:=cos(a)
	var s:=sin(a)
	return Vector3(lerpf(p[3],q[3],t)+(lerpf(p[1],q[1],t)+off)*signf(c)*pow(absf(c),0.79),y,(lerpf(p[2],q[2],t)*jaw_scale(y)+off)*signf(s)*pow(absf(s),0.79))

func jaw_scale(y:float) -> float:
	var wide:float=[0.9,1.0,1.17,1.1][look[W.JAW]]*(0.94 if woman else 1.0)
	return lerpf(wide,1.0,smoothstep(-0.1,-0.03,y))

# ---- Head -------------------------------------------------------------------

func make_head():
	other_kind=PLAIN
	var rows:=[]
	var shades:=[0.63,0.87,1.0,1.0,1.04,0.84,1.0,1.0,1.0,1.0]
	for j in FACE.size():
		var f:Array=FACE[j]
		rows.append([f[0],f[1],f[2]*jaw_scale(f[0]),f[3],shades[j]])
	rows.append([0.15,0.022,0.018,-0.021])
	shape(SKIN,skin,rows,Vector3.ZERO,20,0.79)
	# Nose, ears, eyes.
	var nose:=0.86 if woman else 1.0
	shape(SKIN,skin,[[-0.058,0.012*nose,0.017*nose,0.13,0.7],[-0.047,0.023*nose,0.0255*nose,0.133,0.92],[-0.033,0.0235*nose,0.0215*nose,0.1365,1.04],[-0.014,0.0165*nose,0.0145*nose,0.131,1.05],[0.01,0.0105,0.0125,0.1215],[0.03,0.006,0.013,0.1135]],Vector3.ZERO,12)
	var iris:=Color(W.EYES[look[W.EYE]])
	for s in [-1,1]:
		put(SKIN,skin,Vector3(-0.019,-0.024,s*0.105),0.023,0.039,0.02)
		put(SKIN,skin.darkened(0.28),Vector3(-0.015,-0.024,s*0.121),0.012,0.023,0.006)
		put(SKIN,skin.darkened(0.42),Vector3(0.105,0.001,s*0.048),0.017,0.016,0.032,s*0.006)
		put(PLAIN,IVORY,Vector3(0.1172,0.0,s*0.047),0.008,0.0075,0.021,s*0.004)
		put(PLAIN,iris,Vector3(0.1245,0.0,s*0.043),0.0045,0.0078,0.0085)
		put(PLAIN,INK,Vector3(0.1275,0.0,s*0.0425),0.003,0.0044,0.0045)
		# Lids. Lashes on the women.
		put(SKIN,skin.darkened(0.14),Vector3(0.1185,0.0088,s*0.047),0.0105,0.0056,0.0245,s*0.002)
		if woman: put(HAIR,INK,Vector3(0.1235,0.0052,s*0.05),0.009,0.0021,0.0255,s*0.007)
		put(SKIN,skin.darkened(0.56),Vector3(0.15,-0.048,s*0.012),0.006,0.0045,0.006)
		var brow:float=[0.006,0.0085,0.0125,0.0105][look[W.BROW]]
		put(HAIR,hair.darkened(0.25) if look[W.HAIR_COLOR]<12 else hair,Vector3(0.1165,0.0235,s*0.054),0.0165,brow,0.0385,s*(0.001 if woman else 0.0035),12)
		if look[W.BROW]==3 and s>0: put(SKIN,skin,Vector3(0.121,0.024,0.072),0.015,0.014,0.0028)
	# Mouth.
	var lip:Color=skin.lerp(Color("b0413f"),0.42 if woman else 0.26)
	put(SKIN,skin.darkened(0.55),skin_at(-0.0885,0,-0.001),0.011,0.0026,0.031,0,12)
	put(SKIN,lip.darkened(0.12),skin_at(-0.0815,0,-0.002),0.0125,0.0062,0.0295,0,12)
	put(SKIN,lip,skin_at(-0.0955,0,-0.001),0.0125,0.0078 if not woman else 0.0088,0.0265,0,12)
	marks()
	beard()
	hairdo()
	headwear()
	other_kind=PLAIN
	surface_kind=-1.0
	finish("head")
	other_kind=CLOTH

func marks():
	var amount:int=[0,34,96][look[W.FRECKLES]]
	var spot:=skin.lerp(Color("7a3a1c"),0.46)
	for n in amount:
		# Thick across the nose, thinning over the cheeks.
		var side:=rng.randf_range(-1,1)
		var a:=side*absf(side)*1.02
		var y:=-0.031+rng.randf_range(-0.03,0.024)*(1.0-0.35*absf(side))
		if absf(a)<0.18: a=signf(a+0.001)*0.18*rng.randf()
		var p:=skin_at(y,a,-0.0006)
		if absf(a)<0.18: p=Vector3(lerpf(0.1375,0.157,smoothstep(0.016,-0.03,y))-0.0006 if y>-0.044 else 0.151,y,rng.randf_range(-0.016,0.016))
		var r:=rng.randf_range(0.0011,0.0027)
		put(SKIN,spot.lightened(rng.randf()*0.1),p,r*0.55,r,r,0,8)
	match look[W.MARK]:
		1: strand(SKIN,skin.lightened(0.32),[skin_at(0.052,0.42,0.003),skin_at(0.028,0.5,0.012),skin_at(0.012,0.52,0.004)],0.0034,0.0028)
		2: strand(SKIN,skin.lightened(0.3),[skin_at(-0.03,0.95,0.002),skin_at(-0.055,0.72,0.002),skin_at(-0.07,0.55,0.002)],0.0036,0.0026)
		3:
			for s in [-1,1]: strand(PLAIN,Color("14141a"),[skin_at(-0.021,s*0.32,0.002),skin_at(-0.024,s*0.52,0.002),skin_at(-0.024,s*0.72,0.002)],0.0075,0.0065)
		4:
			for s in [-1,1]:
				for k in 3: strand(PLAIN,trim,[skin_at(-0.018-k*0.017,s*(0.42+k*0.03),0.002),skin_at(-0.02-k*0.017,s*0.62,0.002),skin_at(-0.026-k*0.017,s*0.86,0.002)],0.0046,0.003)
		5: strand(PLAIN,IVORY,[Vector3(0.136,-0.03,-0.03),Vector3(0.1555,-0.024,-0.008),Vector3(0.1555,-0.024,0.008),Vector3(0.136,-0.03,0.03)],0.0075,0.0075)
		6:
			for k in 5:
				var a:=TAU*k/5.0
				strand(PLAIN,trim,[skin_at(-0.036,0.76,0.002),skin_at(-0.036+0.015*cos(a),0.76+0.15*sin(a),0.002)],0.0046,0.001,5)

func beard():
	var kind:int=look[W.BEARD]
	if kind==0: return
	var shadow:=skin.lerp(hair,0.34)
	if kind in [1,3,4]:
		# A day or two of growth along the jaw.
		shape(SKIN,shadow,[[-0.1505,0.043,0.044*jaw_scale(-0.15),0.076],[-0.131,0.0845,0.067*jaw_scale(-0.13),0.045],[-0.118,0.092,0.0735*jaw_scale(-0.12),0.036],[-0.106,0.093,0.074*jaw_scale(-0.106),0.028]],Vector3.ZERO,20,0.79)
	if kind in [2,3,4,6,7]:
		var thick:=0.0088 if kind==2 else (0.0072 if kind==4 else 0.007)
		for s in [-1,1]:
			strand(HAIR,hair,[skin_at(-0.0675,-s*0.02,-0.001),skin_at(-0.0675,s*0.15,-0.001),skin_at(-0.0725,s*0.3,-0.001)]+([skin_at(-0.086,s*0.4,-0.002),skin_at(-0.104,s*0.43,-0.003)] if kind!=2 else []),thick,thick*0.55)
	if kind in [3,4]:
		put(HAIR,hair,skin_at(-0.112,0,0.0005),0.0085,0.0085,0.011)
		# Fuller under the chin than on it.
		shape(HAIR,hair,[[-0.171 if kind==4 else -0.16,0.03,0.031,0.081],[-0.152,0.052,0.05,0.0705],[-0.135,0.066,0.055,0.0605],[-0.122,0.05,0.036,0.0685]],Vector3.ZERO,14,0.8)
	if kind==5:
		for s in [-1,1]:
			strand(HAIR,hair,[skin_at(0.0,s*1.38,0.002),skin_at(-0.045,s*1.32,0.002),skin_at(-0.09,s*1.12,0.002),skin_at(-0.125,s*0.72,0.003),skin_at(-0.143,s*0.05,0.002)],0.011,0.0105)
	if kind in [6,7]:
		var drop:=0.0 if kind==6 else 0.075
		shape(HAIR,hair,[[-0.18-drop,0.028,0.034,0.075],[-0.15-drop*0.5,0.08,0.075*jaw_scale(-0.15),0.049],[-0.118,0.1,0.09*jaw_scale(-0.12),0.028],[-0.1,0.1015,0.091*jaw_scale(-0.1),0.022]],Vector3.ZERO,16,0.76)
		for s in [-1,1]:
			strand(HAIR,hair,[skin_at(-0.005,s*1.36,0.0015),skin_at(-0.045,s*1.24,0.003),skin_at(-0.085,s*0.96,0.002),skin_at(-0.11,s*0.62,-0.002)],0.014,0.022)

# The close layer every haircut starts from.
func cap(grow:float,low:=0.052,tint:=0.0):
	if covered: return
	shape(HAIR,hair.lerp(skin,tint),[[low,0.1355+grow,0.1085+grow,-0.0095],[0.084,0.131+grow,0.109+grow,-0.013],[0.122,0.108+grow,0.0955+grow,-0.017],[0.148+grow*0.7,0.068+grow,0.061+grow,-0.021],[0.1565+grow,0.024,0.02,-0.021]],Vector3.ZERO,18,0.82)
	# Down the back and in front of the ears.
	shape(HAIR,hair.lerp(skin,tint),[[-0.06,0.05,0.07,-0.066],[-0.02,0.0655,0.092+grow*0.5,-0.066],[0.03,0.071,0.1045+grow,-0.066],[0.07,0.06,0.09,-0.066]],Vector3.ZERO,16,0.8)

# Points spread evenly over a dome, for hair with volume.
func dome(n:int,rx:float,ry:float,rz:float,cy:float,cx:=-0.02) -> Array:
	var out:=[]
	for i in n:
		var h:=1.0-1.45*(i+0.5)/n
		var a:=i*2.39996
		var r:=sqrt(1.0-h*h)
		var d:=Vector3(r*cos(a),h,r*sin(a))
		var p:=Vector3(cx+d.x*rx,cy+d.y*ry,d.z*rz)
		# Leave the face and ears open.
		if p.x>0.045 and p.y<0.066: continue
		if absf(d.z)>0.5 and p.x>-0.045 and p.y<0.012: continue
		if covered:
			if p.y>0.03 or p.x>-0.05: continue
			p=Vector3(-0.02+(p.x+0.02)*0.8,p.y,p.z*0.76)   # pressed flat by the hat
		if look[W.HAT]==1 and p.x>-0.02 and p.y<0.1: continue
		out.append([p,d])
	return out

func hairdo():
	var h:=hair
	match look[W.HAIR]:
		1: cap(0.0025,0.056,0.35)
		2:
			cap(0.003,0.056,0.45)
			if not covered: shape(HAIR,h,[[0.084,0.128,0.098,-0.012],[0.13,0.117,0.095,-0.015],[0.165,0.084,0.071,-0.02],[0.174,0.03,0.03,-0.02]],Vector3.ZERO,18,0.78)
		3:
			cap(0.005)
			if not covered:
				for k in 5:
					var y:=0.074+k*0.0185
					var r:=sqrt(maxf(0.02,1.0-pow((y-0.03)/0.142,2)))
					var path:=[]
					for i in 15: path.append(Vector3(-0.018+0.137*r*cos(TAU*i/14.0),y,0.114*r*sin(TAU*i/14.0)))
					strand(HAIR,h.lightened(0.1),path,0.0045,0.0045,5)
		4,5:
			var big:bool=look[W.HAIR]==5
			var g:=0.062 if big else 0.022
			cap(g*0.7,0.06)
			for q in dome(96 if big else 80,0.139+g,0.128+g,0.115+g,0.042+g*0.35): put(HAIR,h.lightened(rng.randf()*0.05),q[0],0.03+g*0.16,0.027+g*0.14,0.03+g*0.16,0,6)
		6: curls(1.0)
		7:
			cap(0.003,0.056,0.45)
			if not covered:
				for q in dome(58,0.132,0.105,0.1,0.092):
					if q[0].y>0.085: ringlet(h.lightened(rng.randf()*0.07),q[0],q[1],0.02,0.0105)
		8:
			cap(0.003,0.056,0.4)
			if not covered: shape(HAIR,h,[[0.08,0.121,0.1,-0.013],[0.15,0.118,0.101,-0.014],[0.236,0.123,0.105,-0.014],[0.25,0.104,0.089,-0.014]],Vector3.ZERO,18,0.62)
		9,12:
			cap(0.001,0.056,0.25)
			for k in 7:
				var z:=(k-3)*0.0315
				var edge:=sqrt(1.0-pow(z/0.121,2))
				if not covered: strand(HAIR,h,[Vector3(0.124*edge,0.072,z*0.92),Vector3(0.098*edge,0.122*edge,z*0.97),Vector3(0.05,0.15*edge+0.004,z),Vector3(-0.01,0.159*edge+0.004,z),Vector3(-0.075,0.146*edge+0.004,z),Vector3(-0.13*edge-0.006,0.066,z),Vector3(-0.139*edge-0.004,0.0,z*0.95),Vector3(-0.12*edge,-0.055,z*0.8)],0.0125,0.009,6,0.16)
				if look[W.HAIR]==12:
					# Long braids, gathered behind the shoulders.
					var path:=[]
					for i in 15: path.append(Vector3(-0.128*edge-0.012-0.02*sin(i*0.22),-0.03-i*0.0235,z*(0.94+i*0.012)+0.004*sin(i*0.9+k)))
					strand(HAIR,h,path,0.0125,0.0095,6,0.17)
					put(METAL,GOLD,path[12],0.0125,0.007,0.0125,0,6)
		10,11:
			cap(0.006)
			var long:bool=look[W.HAIR]==11
			for q in dome(58,0.138,0.118,0.112,0.05):
				var p:Vector3=q[0]
				var away:=Vector3(q[1].x,0,q[1].z).normalized()
				var run:=0.27 if long else 0.085
				if p.x>0.02: run=minf(run,0.07)
				var path:=[]
				for i in 6:
					var t:=i/5.0
					path.append(p+away*(0.034*sin(t*1.9)+rng.randf()*0.004)+Vector3(-0.03*t if long else 0.0,0.02*sin(t*3.0)-run*t*t,0))
				strand(HAIR,h.lightened(rng.randf()*0.08),path,0.012,0.0085,5,0.1)
		13:
			cap(0.003,0.056,0.3)
			if not covered:
				for q in dome(10,0.05,0.046,0.05,0.198,-0.045): put(HAIR,h,q[0],0.036,0.032,0.034,0,7)
				shape(CLOTH,trim,[[0.15,0.04,0.042],[0.166,0.04,0.042]],Vector3(-0.043,0,0),12)
		14:
			cap(0.0015,0.056,0.6)
			if not covered:
				for i in 13:
					var t:=-0.35+i*0.232
					var at:=Vector3(0.108*cos(t)-0.02,0.118*sin(t)+0.044,0)
					put(HAIR,h.lightened(0.05*(i%2)),at+Vector3(cos(t),sin(t),0)*0.034,0.026,0.047,0.0175,0,8)
		15:
			cap(0.007)
			var path:=[]
			for i in 14: path.append(Vector3(-0.135-0.075*sin(i*0.25),0.1-i*0.032+0.03*sin(i*0.35),0.008*sin(i*0.8)))
			strand(HAIR,h,path,0.034,0.012,9,0.04)
			put(CLOTH,trim,Vector3(-0.14,0.094,0),0.022,0.028,0.036)
			if not covered: strand(HAIR,h,[skin_at(0.07,0.2,0.006),skin_at(0.052,0.55,0.008),skin_at(0.03,0.92,0.004)],0.013,0.007)
		16:
			cap(0.006,0.06)
			if not covered:
				for k in 9:
					var z:=(k-4)*0.0245
					var e:=sqrt(1.0-pow(z/0.123,2))
					strand(HAIR,h.lightened(0.05*(k%2)),[Vector3(0.118*e,0.078,z*0.9),Vector3(0.07,0.14*e+0.014,z),Vector3(-0.03,0.158*e+0.01,z),Vector3(-0.115*e,0.108,z),Vector3(-0.146*e,0.03,z),Vector3(-0.142*e,-0.05,z*0.8)],0.0165,0.011)
		17:
			cap(0.005)
			for q in dome(44,0.128,0.112,0.104,0.056):
				if q[0].y>0.05: strand(HAIR,h.lightened(rng.randf()*0.09),[q[0]*0.94,q[0]+q[1]*0.026,q[0]+q[1]*0.06+Vector3(0.008,0.012,0)],0.021,0.002,5)
		18:
			cap(0.006)
			for s in [-1,1]:
				var at:=Vector3(-0.045,0.128,s*0.1)
				for i in 22:
					var y:=1.0-2.0*(i+0.5)/22
					var r:=sqrt(1-y*y)
					put(HAIR,h.lightened(rng.randf()*0.05),at+Vector3(r*cos(i*2.4),y,r*sin(i*2.4))*0.046,0.028,0.026,0.028,0,6)
				put(CLOTH,trim,Vector3(-0.035,0.1,s*0.083),0.03,0.018,0.02)
		19:
			cap(0.012)
			for s in [-1,1]:
				shape(HAIR,h,[[-0.122,0.052,0.017],[-0.085,0.068,0.027],[0.0,0.076,0.03],[0.07,0.068,0.026]],Vector3(-0.03,0,s*0.104),12,0.8)
				if not covered: strand(HAIR,h,[skin_at(0.082,s*0.05,0.01),skin_at(0.066,s*0.45,0.013),skin_at(0.035,s*0.85,0.012),skin_at(-0.02,s*1.14,0.008)],0.02,0.018)
			shape(HAIR,h,[[-0.125,0.035,0.085],[-0.06,0.052,0.112],[0.05,0.06,0.115]],Vector3(-0.092,0,0),14,0.8)

# Loose ringlets: wide, uneven, falling over the forehead.
func curls(size_by:float):
	cap(0.03*size_by,0.066)
	if not covered: shape(HAIR,hair.darkened(0.2),[[0.03,0.122,0.128,-0.05],[0.085,0.156,0.155,-0.03],[0.14,0.149,0.148,-0.026],[0.2,0.099,0.1,-0.022],[0.219,0.03,0.03,-0.02]],Vector3.ZERO,18,0.95)
	for q in dome(270,0.184*size_by,0.158*size_by,0.18*size_by,0.07):
		var p:Vector3=q[0]*rng.randf_range(0.95,1.07)
		var out:Vector3=(q[1]+Vector3(rng.randf_range(-0.4,0.4),rng.randf_range(-0.4,0.4),rng.randf_range(-0.4,0.4))).normalized()
		ringlet(hair.lightened(rng.randf()*0.09),p,out,rng.randf_range(0.016,0.029),rng.randf_range(0.007,0.0105))
	if covered or look[W.HAT]==1: return
	# The ones that fall into the face.
	for k in 9:
		var a:=(k-4)*0.21
		var low:=0.044+0.018*absf(k-4)*0.4-0.014*(k%2)
		var top:=skin_at(0.105,a,0.043)
		var tip:=skin_at(low,a+0.03*(k%3-1),0.024)
		var path:=[]
		for i in 9:
			var t:=i/8.0
			path.append(top.lerp(tip,t)+Vector3(0.006*cos(i*1.9),0,0.0085*sin(i*1.9)))
		strand(HAIR,hair.lightened(0.05*(k%3)),path,0.0095,0.0056,6)

func headwear():
	var c:=paint(W.HAT_COLOR)
	match look[W.HAT]:
		1: shape(CLOTH,c,[[0.052,0.1395,0.1125,-0.008],[0.06,0.1435,0.116,-0.009],[0.083,0.141,0.116,-0.011],[0.09,0.135,0.111,-0.012]],Vector3.ZERO,20,0.8)
		2,5:
			shape(CLOTH,c,[[0.046,0.139,0.1125,-0.009],[0.085,0.137,0.113,-0.013],[0.126,0.111,0.099,-0.018],[0.156,0.067,0.062,-0.022],[0.166,0.02,0.02,-0.022]],Vector3.ZERO,20,0.82)
			shape(CLOTH,c,[[-0.05,0.045,0.066,-0.07],[0.0,0.066,0.1,-0.07],[0.06,0.068,0.107,-0.068]],Vector3.ZERO,16,0.82)
			strand(CLOTH,c.darkened(0.25),[skin_at(0.05,0,0.006),skin_at(0.05,0.8,0.006),skin_at(0.046,1.57,0.006),Vector3(-0.142,0.03,0.05)],0.0085,0.0085)
			strand(CLOTH,c.darkened(0.25),[skin_at(0.05,0,0.006),skin_at(0.05,-0.8,0.006),skin_at(0.046,-1.57,0.006),Vector3(-0.142,0.03,-0.05)],0.0085,0.0085)
			for s in [-1,1]:
				strand(CLOTH,c,[Vector3(-0.142,0.03,0),Vector3(-0.17,-0.01,s*0.02),Vector3(-0.172,-0.1 if look[W.HAT]==5 else -0.055,s*0.035)],0.014,0.01)
			if look[W.HAT]==2:
				for i in 16: put(CLOTH,IVORY,skin_at(0.074+0.034*((i*5)%3),(i-8)*0.37,0.011),0.006,0.006,0.006,0,5)
		3:
			shape(CLOTH,c,[[0.038,0.142,0.1155,-0.009],[0.09,0.144,0.12,-0.014],[0.145,0.12,0.105,-0.02],[0.187,0.07,0.064,-0.026],[0.2,0.022,0.022,-0.026]],Vector3.ZERO,20,0.84)
			for i in 26:
				var a:=TAU*i/26.0
				put(CLOTH,c.darkened(0.16 if i%2 else 0.02),Vector3(-0.0105+0.147*signf(cos(a))*pow(absf(cos(a)),0.82),0.054,0.1205*signf(sin(a))*pow(absf(sin(a)),0.82)),0.011,0.025,0.011,0,6)
			for i in 9: put(CLOTH,IVORY,Vector3(-0.026+0.018*cos(i*2.4),0.206+0.012*(i%3),0.018*sin(i*2.4)),0.018,0.017,0.018,0,6)
		4:
			shape(CLOTH,c,[[0.048,0.14,0.114,-0.01],[0.1,0.137,0.114,-0.014],[0.148,0.1,0.09,-0.02],[0.17,0.04,0.038,-0.022],[0.173,0.012,0.012,-0.022]],Vector3.ZERO,20,0.84)
			shape(CLOTH,trim,[[0.046,0.075,0.088],[0.055,0.078,0.09],[0.06,0.07,0.082]],Vector3(-0.17,0,0),16,0.86)
			put(CLOTH,trim,Vector3(-0.022,0.175,0),0.011,0.006,0.011)
			put(SKIN,skin.darkened(0.1),skin_at(0.078,0,0.004),0.012,0.016,0.038)
		6:
			# Sits on top of whatever hair is there.
			var up:float={4:0.06,5:0.11,6:0.105,7:0.05,8:0.15,10:0.03,11:0.03,13:0.02,17:0.04}.get(look[W.HAIR],0.0)
			var lift:=Vector3(0,up,0)
			shape(METAL,GOLD,[[0.07,0.143,0.118,-0.012],[0.1,0.146,0.121,-0.012]],lift,20,0.88)
			for i in 9:
				var a:=TAU*i/9.0
				var at:=Vector3(-0.012+0.142*cos(a),0.1,0.117*sin(a))+lift
				strand(METAL,GOLD,[at,at+Vector3(cos(a)*0.006,0.03,sin(a)*0.006),at+Vector3(cos(a)*0.012,0.062,sin(a)*0.012)],0.024,0.004,6)
				put(METAL,trim,at+Vector3(cos(a),0,sin(a))*0.007+Vector3(0,-0.014,0),0.007,0.008,0.007,0,6)
	match look[W.GLASSES]:
		1:
			for s in [-1,1]:
				put(LEATHER,Color("0b0c11"),Vector3(0.127,-0.002,s*0.05),0.014,0.019,0.036,s*0.004,10)
				strand(PLAIN,Color("0b0c11"),[Vector3(0.12,0.008,s*0.08),Vector3(0.06,0.006,s*0.112),Vector3(-0.02,0.0,s*0.122)],0.005,0.005)
			strand(PLAIN,Color("0b0c11"),[Vector3(0.139,0.006,-0.02),Vector3(0.147,0.008,0),Vector3(0.139,0.006,0.02)],0.005,0.005)
		2:
			for s in [-1,1]:
				var path:=[]
				for i in 13: path.append(Vector3(0.137-0.35*absf(0.024*cos(TAU*i/12.0)),0.024*sin(TAU*i/12.0)-0.002,s*0.048+0.027*cos(TAU*i/12.0)))
				strand(METAL,GOLD,path,0.0032,0.0032,5)
				strand(METAL,GOLD,[Vector3(0.124,0.004,s*0.076),Vector3(0.06,0.004,s*0.112),Vector3(-0.02,0.0,s*0.122)],0.0032,0.0032,5)
			strand(METAL,GOLD,[Vector3(0.137,0.002,-0.021),Vector3(0.147,0.006,0),Vector3(0.137,0.002,0.021)],0.0032,0.0032,5)
	for s in [-1,1]:
		if look[W.JEWELRY] in [1,4]: put(METAL,GOLD,Vector3(-0.012,-0.056,s*0.121),0.0085,0.0085,0.0085,0,8)
		if look[W.JEWELRY] in [2,5]:
			var path:=[]
			for i in 13: path.append(Vector3(-0.012+0.033*sin(TAU*i/12.0),-0.088+0.035*cos(TAU*i/12.0),s*0.124))
			strand(METAL,GOLD,path,0.0045,0.0045,6)

# ---- Body -------------------------------------------------------------------

func bulk_of() -> float:
	return [-0.006,0.002,0.013,0.021][look[W.BUILD]]*(0.7 if woman else 1.0)-(0.009 if woman else 0.0)

func make_body():
	var big:float=[0.0,0.35,0.72,1.0][look[W.BUILD]]
	var width:float=lerpf(0.203,0.246,big)*(0.9 if woman else 1.0)
	var waist:float=lerpf(0.131,0.166,big*big)*(0.9 if woman else 1.0)
	var deep:float=lerpf(0.120,0.152,big*big)*(0.92 if woman else 1.0)
	var rows:=[[-0.05,deep,waist],[0.28,deep*1.08,waist*1.06,0,0.7],[0.48,deep*1.09,waist*1.12],[0.63,lerpf(0.144,0.16,big),lerpf(0.178,0.2,big)*(0.92 if woman else 1.0)],
		[0.79,lerpf(0.158,0.176,big),width,0,0.88],[0.94,lerpf(0.17,0.188,big),width+0.012],[1.065,0.158,width+0.018],[1.16,0.126,width*0.9,-0.015],[1.27,0.089,0.094,-0.024]]
	shape(SKIN,skin,rows,Vector3.ZERO,16,0.86)
	var top:int=look[W.TOP]
	if woman and top==0: top=3
	var c:=paint(W.TOP_COLOR)
	for s in [-1,1]:
		put(SKIN,skin,Vector3(-0.02,1.12,s*0.1),0.07,0.06,0.095,s*0.03,10)
		if not woman: put(SKIN,skin,Vector3(0.108+0.012*big,0.925,s*0.083),0.064+0.004*big,0.125,0.086,s*0.02,14)
		if look[W.BUILD]<3 and top in [0,3]:
			for j in 3: put(SKIN,skin.darkened(0.05),Vector3(deep*1.08+0.007*j-0.012,0.36+0.125*j,s*0.043),0.021,0.066,0.043,0,12)
	if woman: shape(SKIN,skin,[[0.76,0.05,0.12,0.09],[0.87,0.075,0.158,0.105],[0.96,0.066,0.155,0.098],[1.06,0.035,0.12,0.085]],Vector3.ZERO,16,0.8)
	if look[W.TATTOO] in [5,6]:
		var ink:=skin.lerp(Color("141a26"),0.72)
		for s in [-1,1]:
			for k in 4: strand(SKIN,ink,[Vector3(0.168-k*0.004,1.02-k*0.05,s*0.02),Vector3(0.172-k*0.002,1.0-k*0.055,s*0.075),Vector3(0.15,1.03-k*0.05,s*(0.15-k*0.012))],0.0062,0.003,5)
		put(SKIN,ink,Vector3(0.172,0.95,0),0.008,0.05,0.016)
	var g:=0.008
	match top:
		1,2,4,5:
			var cut:=[]
			for r in rows:
				if r[0]>(1.1 if top==1 else 1.2): continue
				cut.append([r[0],r[1]+g,r[2]+g,0 if r.size()<4 else r[3]])
			if top==1: cut.append([1.1,0.12,0.13,-0.012])
			shape(CLOTH,c,cut,Vector3.ZERO,16,0.86)
			for s in [-1,1]:
				if not woman: put(CLOTH,c,Vector3(0.114+0.012*big,0.925,s*0.083),0.066+0.004*big,0.125,0.088,s*0.02,14)
				if top==1: strand(CLOTH,c,[Vector3(0.145,1.02,s*0.1),Vector3(0.05,1.21,s*0.115),Vector3(-0.09,1.13,s*0.1)],0.024,0.024)
			if woman: shape(CLOTH,c,[[0.75,0.05,0.12,0.098],[0.87,0.077,0.162,0.113],[0.96,0.068,0.158,0.106],[1.06,0.037,0.122,0.09]],Vector3.ZERO,16,0.8)
			if top==4:
				strand(CLOTH,c.darkened(0.12),[Vector3(0.12,1.14,0.05),Vector3(0.06,1.24,0.12),Vector3(-0.08,1.27,0.13),Vector3(-0.17,1.2,0.05),Vector3(-0.17,1.2,-0.05),Vector3(-0.08,1.27,-0.13),Vector3(0.06,1.24,-0.12),Vector3(0.12,1.14,-0.05)],0.045,0.045,8)
				for s in [-1,1]: strand(CLOTH,IVORY,[Vector3(0.165,1.1,s*0.04),Vector3(0.186,0.98,s*0.045),Vector3(0.182,0.86,s*0.045)],0.005,0.005,5)
				put(CLOTH,trim,Vector3(0.0,0.02,0),deep+0.03,0.05,waist+0.03,0,16)
			if top==5:
				for s in [-1,1]: strand(CLOTH,trim,[Vector3(0.1,0.05,s*waist*0.82),Vector3(0.12,0.5,s*waist*0.95),Vector3(0.12,0.85,s*width*0.88),Vector3(0.08,1.1,s*width*0.72)],0.009,0.009,5)
			if top in [1,2]:
				# A stripe across the chest.
				put(CLOTH,trim,Vector3(0.157+0.012*big,0.86,0),0.02,0.036,0.13)
		3:
			shape(CLOTH,c,[[0.7,0.158,width*0.97],[0.8,0.166,width+0.008],[0.94,0.18,width+0.018],[1.0,0.168,width+0.012]],Vector3.ZERO,16,0.86)
			shape(CLOTH,c,[[0.75,0.05,0.12,0.098],[0.87,0.077,0.162,0.113],[0.96,0.068,0.158,0.106],[1.05,0.037,0.122,0.09]],Vector3.ZERO,16,0.8)
			shape(CLOTH,trim,[[0.685,0.156,width*0.96],[0.735,0.168,width*0.99]],Vector3.ZERO,16,0.86)
			for s in [-1,1]: strand(CLOTH,c,[Vector3(0.158,0.99,s*0.098),Vector3(0.128,1.1,s*0.105),Vector3(0.05,1.2,s*0.108),Vector3(-0.05,1.21,s*0.1),Vector3(-0.13,1.1,s*0.075),Vector3(-0.17,0.96,s*0.03)],0.024,0.024,8)
	if look[W.JEWELRY]>=3:
		var path:=[]
		for i in 21:
			var a:=PI*i/20.0
			path.append(Vector3(0.062+0.118*sin(a),1.21-0.2*sin(a),0.118*cos(a)))
		strand(METAL,GOLD,path,0.0085,0.0085,6,0.28)
		put(METAL,GOLD,Vector3(0.195,0.985,0),0.009,0.045,0.03)
	finish("body")
	make_hips()
	shape(SKIN,skin.darkened(0.1),[[0,0.095,0.1],[0.52,0.076 if woman else 0.085,0.074 if woman else 0.085],[0.86,0.072 if woman else 0.081,0.07 if woman else 0.079]])
	finish("neck")

func make_hips():
	var base:=cloth
	shape(CLOTH,base,[[-0.111,0.152,0.202],[-0.041,0.172,0.211],[0.097,0.157,0.18],[0.149,0.148,0.168]],Vector3.ZERO,14,0.77)
	match look[W.BELT]:
		0:
			for i in 3:
				var y:=0.072+i*0.025
				shape(CLOTH,trim if i==1 else IVORY,[[y,0.164,0.191],[y+0.025,0.162,0.19]],Vector3.ZERO,14,0.78)
		1:
			shape(CLOTH,trim,[[0.05,0.166,0.194],[0.158,0.16,0.186]],Vector3.ZERO,14,0.78)
			for k in 7: put(CLOTH,base,Vector3(0.166,0.104,(k-3)*0.026),0.005,0.03 if k%2==0 else 0.018,0.008)
		2:
			shape(LEATHER,INK,[[0.03,0.168,0.197],[0.15,0.163,0.191]],Vector3.ZERO,14,0.78)
			put(METAL,GOLD,Vector3(0.166,0.09,0),0.016,0.075,0.094,0,14)
			put(METAL,trim,Vector3(0.18,0.09,0),0.008,0.03,0.036,0,10)
			for s in [-1,1]: put(METAL,GOLD,Vector3(0.108,0.09,s*0.152),0.03,0.045,0.03,0,10)
	finish("hip")

# ---- Arms and legs ----------------------------------------------------------

func make_limbs():
	var b:=bulk_of()
	for i in 2: make_arm(i,b)
	surfaces["arm"]=surfaces["arm0"]
	for i in 2: make_fore(i,b)
	surfaces["fore"]=surfaces["fore0"]
	make_leg(b)
	make_shin()
	make_boot()
	make_hands()

func inked(i:int) -> bool:
	return look[W.TATTOO] in ([2,4,6] if i==0 else [3,4,6])

# Bands, blocks and thorns wrapped round a limb of the given radius.
func sleeve(y0:float,y1:float,radius:Callable):
	var ink:=skin.lerp(Color("10151f"),0.76)
	for k in 17:
		var y:=lerpf(y0,y1,(k+0.5)/17.0)
		var a:=k*2.39996
		var path:=[]
		for j in 5:
			var t:=(j-2)/2.0
			var yy:=y+t*0.055*(1 if k%2 else -1)
			var r:float=radius.call(yy)
			path.append(Vector3(cos(a+t*0.75)*r,yy,sin(a+t*0.75)*r))
		strand(SKIN,ink,path,0.0075,0.002,5)
	for y in [y0,y1]:
		var ring:=[]
		var r:float=radius.call(y)
		for j in 13: ring.append(Vector3(cos(TAU*j/12.0)*r,y,sin(TAU*j/12.0)*r))
		strand(SKIN,ink,ring,0.008,0.008,5)

func make_arm(i:int,b:float):
	shape(SKIN,skin,[[-0.13,0.045,0.041],[-0.035,0.064+b*0.4,0.061+b*0.4],[0.21,0.068+b*0.5,0.069+b*0.5],[0.49,0.09+b,0.085+b],
		[0.62,0.086+b,0.079+b],[0.85,0.103+b,0.104+b],[1.06,0.1+b,0.094+b],[1.24,0.082+b*0.6,0.078+b*0.6],[1.32,0.036,0.037]])
	var c:=paint(W.TOP_COLOR)
	var top:int=look[W.TOP]
	if look[W.TATTOO]==1:
		var ink:=skin.lerp(Color("10151f"),0.76)
		for y in [0.6,0.7]: shape(SKIN,ink,[[y,0.09+b,0.085+b],[y+0.05,0.095+b,0.09+b]])
	if inked(i): sleeve(0.06,0.98,func(y): return 0.065+b*0.5+(0.022+b*0.5)*smoothstep(0.2,0.5,y)+0.012*smoothstep(0.65,0.9,y))
	if top==2 or top==5:
		var low:=0.56 if top==2 else 0.05
		var air:=0.018 if top==2 else 0.006
		shape(CLOTH,c,[[low,0.09+b+air,0.086+b+air],[0.62,0.09+b+air,0.084+b+air],[0.85,0.105+b+air,0.106+b+air],[1.06,0.102+b+air,0.097+b+air],[1.24,0.086+b*0.6+air,0.082+b*0.6+air],[1.34,0.04,0.041]] if top==2 else
			[[low,0.07+b*0.5+air,0.07+b*0.5+air],[0.21,0.069+b*0.5+air,0.07+b*0.5+air],[0.49,0.091+b+air,0.086+b+air],[0.62,0.087+b+air,0.08+b+air],[0.85,0.104+b+air,0.105+b+air],[1.06,0.101+b+air,0.095+b+air],[1.24,0.083+b*0.6+air,0.079+b*0.6+air],[1.33,0.038,0.039]])
		shape(CLOTH,trim,[[low,0.092+b+air if top==2 else 0.073+b*0.5+air,0.088+b+air if top==2 else 0.073+b*0.5+air],[low+0.05,0.093+b+air if top==2 else 0.073+b*0.5+air,0.089+b+air if top==2 else 0.073+b*0.5+air]])
	finish("arm"+str(i))

func make_fore(i:int,b:float):
	var f:=b*0.55
	shape(SKIN,skin,[[0,0.05,0.047],[0.39,0.055+f*0.5,0.052+f*0.5],[0.7,0.077+f,0.071+f],[0.86,0.076+f,0.069+f],[1.02,0.065+f*0.6,0.062+f*0.6],[1.12,0.043,0.041]])
	if inked(i): sleeve(0.46,1.0,func(y): return 0.052+f*0.6+0.021*smoothstep(0.4,0.7,y)-0.012*smoothstep(0.86,1.05,y))
	var c:=paint(W.WRAPS)
	for k in 6:
		var y:=0.12+0.051*k
		shape(CLOTH,trim if k==4 else c.darkened(0.09*(k%2)),[[y,0.064,0.065],[y+0.054,0.063,0.064]])
	if look[W.TOP]==5: shape(CLOTH,paint(W.TOP_COLOR),[[0.5,0.067+f,0.063+f],[0.7,0.083+f,0.077+f],[0.86,0.082+f,0.075+f],[1.02,0.071+f,0.068+f],[1.12,0.049,0.047]])
	finish("fore"+str(i))

func make_leg(b:float):
	shape(SKIN,skin,[[-0.127,0.055,0.06],[-0.045,0.085,0.078],[0.24,0.096+b*0.4,0.092+b*0.4],[0.72,0.117,0.11]])
	var two:bool=look[W.TRUNKS] in [2,6]
	shape(CLOTH,cloth,[[0.195,0.128,0.127],[0.34,0.133,0.126],[0.79,0.129,0.114],[1.08,0.133,0.11]],Vector3.ZERO,12,0.85)
	shape(CLOTH,trim,[[0.19,0.132,0.129],[0.255 if look[W.TRUNKS]!=2 else 0.34,0.1355,0.1305],[0.27 if look[W.TRUNKS]!=2 else 0.53,0.134,0.1275]],Vector3.ZERO,12,0.88)
	match look[W.TRUNKS]:
		1:
			for s in [-1,1]:
				put(CLOTH,trim,Vector3(0,0.58,s*0.12),0.036,0.36,0.009)
				put(CLOTH,IVORY,Vector3(0,0.59,s*0.125),0.01,0.35,0.007)
		3:
			for i in 11:
				var a:=TAU*i/11.0
				var tall:=0.2+0.16*((i*7)%3)*0.5
				var r:=0.129
				strand(CLOTH,trim.lerp(Color("fff2a8"),0.25*(i%2)),[Vector3(cos(a)*r,0.2,sin(a)*r),Vector3(cos(a+0.1)*r,0.2+tall*0.55,sin(a+0.1)*r*0.97),Vector3(cos(a-0.06)*r*1.01,0.24+tall,sin(a-0.06)*r*0.94)],0.034,0.002,6)
		4:
			for i in 12:
				var a:=i*2.39996
				var y:=0.33+0.055*i
				var at:=Vector3(cos(a)*0.131,y,sin(a)*0.121)
				var side:=Vector3(-sin(a),0,cos(a))
				for k in 5:
					var t:=TAU*k/5.0
					strand(CLOTH,trim,[at,at+(side*sin(t)+Vector3.UP*cos(t)*2.2)*0.021],0.0085,0.001,5)
		5:
			for row in 8:
				for i in 8:
					if (row+i)%2: continue
					var a:=TAU*(i+0.5)/8.0
					put(CLOTH,trim,Vector3(cos(a)*0.119,0.32+row*0.085,sin(a)*0.108),0.016+0.034*absf(sin(a)),0.043,0.016+0.034*absf(cos(a)),0,12)
		6:
			put(CLOTH,trim,Vector3(0.012,0.62,0),0.126,0.4,0.05,0,12)
	if two: put(CLOTH,IVORY,Vector3(0,0.53 if look[W.TRUNKS]==2 else 0.27,0),0.1345,0.012,0.131,0,14)
	match look[W.KNEES]:
		1:
			shape(CLOTH,trim,[[-0.08,0.082,0.08],[0.09,0.097,0.092]])
			put(CLOTH,trim.darkened(0.2),Vector3(0.078,0.0,0),0.034,0.09,0.058,0,10)
		2: shape(CLOTH,Color("191b22"),[[-0.125,0.07,0.069],[-0.045,0.09,0.083],[0.18,0.101,0.097]])
	finish("leg")

func make_shin():
	shape(SKIN,skin,[[0,0.047,0.045],[0.37,0.053,0.054],[0.68,0.082,0.074],[0.8,0.079,0.068],[1.04,0.069,0.065]])
	if look[W.KNEES]==2: shape(CLOTH,Color("191b22"),[[0.84,0.085,0.074],[1.05,0.075,0.071]])
	var c:=paint(W.BOOTS_COLOR)
	var tall:float=[0.39,0.56,0.45][look[W.BOOTS]]
	shape(LEATHER,c,[[0,0.061,0.065],[0.36,0.066,0.066],[tall,0.066 if tall<0.4 else 0.078,0.066 if tall<0.4 else 0.074]])
	shape(CLOTH,trim,[[tall-0.045,0.068 if tall<0.4 else 0.078,0.068 if tall<0.4 else 0.075],[tall+0.005,0.069 if tall<0.4 else 0.081,0.069 if tall<0.4 else 0.077]])
	for k in 5: put(CLOTH,IVORY,Vector3(0.06+0.004*k,0.07+k*0.07,0),0.008,0.012,0.032)
	if look[W.SOCKS]!=1:
		var s:=IVORY if look[W.SOCKS]==0 else trim
		shape(CLOTH,s,[[tall,0.066 if tall<0.4 else 0.079,0.067 if tall<0.4 else 0.075],[tall+0.09,0.075 if tall<0.4 else 0.085,0.072 if tall<0.4 else 0.077]])
	if look[W.BOOTS]==2:
		for k in 8:
			var a:=TAU*k/8.0
			strand(CLOTH,trim,[Vector3(cos(a)*0.076,tall-0.02,sin(a)*0.074),Vector3(cos(a)*0.09,tall-0.1,sin(a)*0.088),Vector3(cos(a)*0.093,tall-0.19,sin(a)*0.09)],0.012,0.008,5)
	finish("shin")

func make_boot():
	var c:=paint(W.BOOTS_COLOR)
	shape(LEATHER,c,[[-0.052,0.143,0.072,0.048],[-0.01,0.141,0.072,0.048],[0.04,0.097,0.069,0.008],[0.104,0.068,0.062,-0.013]],Vector3.ZERO,12,0.71)
	shape(LEATHER,IVORY if c.get_luminance()<0.7 else Color("20222a"),[[-0.073,0.142,0.074,0.047],[-0.046,0.148,0.075,0.047]],Vector3.ZERO,12,0.7)
	for i in 4: put(CLOTH,trim,Vector3(0.111-0.015*i,0.026+i*0.015,0),0.009,0.008,0.052)
	for s in [-1,1]: put(LEATHER,trim,Vector3(0.05,-0.014,s*0.071),0.055,0.009,0.006)
	finish("boot")

func make_hands():
	var c:=paint(W.GLOVES_COLOR)
	for bare in [false,true]:
		if bare: shape(SKIN,skin,[[-0.079,0.051,0.047],[-0.038,0.064,0.059],[0.029,0.069,0.066],[0.071,0.055,0.055]],Vector3.ZERO,12,0.76)
		for j in (4 if bare else 0): put(SKIN,skin.darkened(0.04),Vector3(0.053,0.025-0.004*abs(j-1),(j-1.5)*0.031),0.024,0.051,0.016)
		if bare: put(SKIN,skin,Vector3(0.054,-0.025,0.044),0.032,0.044,0.025,-0.019)
		else: put(METAL if look[W.GLOVES]==3 else LEATHER,c,Vector3(0.05,-0.012,0.052),0.036,0.055,0.032,-0.019,10)
		if bare:
			shape(CLOTH,paint(W.WRAPS),[[-0.085,0.055,0.052],[-0.036,0.0665,0.062]],Vector3.ZERO,12,0.76)
			finish("fist")
			continue
		var kind:int=look[W.GLOVES]
		var stuff:=METAL if kind==3 else LEATHER
		var second:=trim
		if second.is_equal_approx(c): second=IVORY
		shape(LEATHER,second if kind==1 else INK,[[-0.108,0.062,0.059],[-0.052,0.065,0.063]])
		shape(LEATHER,c,[[-0.096,0.064,0.061],[-0.073,0.066,0.064]])
		shape(stuff,c,[[-0.066,0.056,0.059,-0.013],[-0.018,0.071,0.073,-0.009],[0.043,0.075,0.075,-0.008],[0.082,0.058,0.063,-0.009],[0.09,0.032,0.049,-0.012]],Vector3.ZERO,14,0.71)
		if kind==1: shape(LEATHER,second,[[0.03,0.0765,0.077,-0.008],[0.0605,0.0735,0.0745,-0.008],[0.084,0.059,0.064,-0.009],[0.092,0.033,0.05,-0.012]],Vector3.ZERO,14,0.71)
		if kind==2:
			for y in [-0.012,0.022]: shape(LEATHER,second,[[y,0.0745,0.076,-0.009],[y+0.014,0.0765,0.077,-0.009]],Vector3.ZERO,14,0.71)
		for side in [-1,1]:
			for j in 3: put(LEATHER,second if kind==0 else IVORY,Vector3(-0.014+0.014*j,0.012,side*0.0765),0.004,0.017,0.003,0.005)
		finish("glove")
