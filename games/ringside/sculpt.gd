extends RefCounted

# Build each rigid piece once with all of its trim in the same surface.
# Sections are [height, forward radius, lateral radius, offset, shade].
const INK=Color("100f17")
const IVORY=Color("e8dfc9")
const BRASS=Color("ffb648")
var skin:Color
var cloth:Color
var hair:Color
var blue:bool
var style:=0
var tool:SurfaceTool
var count:=0
var surfaces:={}
var material:=StandardMaterial3D.new()
# With a realistic body (body/*.res) only the kit is sculpted: trunks,
# boots, gloves and bare fists. Skin and the head come from the body mesh.
var kit_only:=false

func begin():
	tool=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	count=0

func finish(key):
	if count==0:
		surfaces[key]=ArrayMesh.new()
		begin()
		return
	tool.generate_normals()
	tool.set_material(material)
	surfaces[key]=tool.commit()
	begin()

func form(color:Color,profile:Array,at:=Vector3.ZERO,n:=12,roundness:=1.0,tilt:=0.0,keep:=false):
	if kit_only and not keep and (color.is_equal_approx(skin) or color.is_equal_approx(skin.darkened(0.04)) or color.is_equal_approx(skin.darkened(0.13))): return
	for j in profile.size():
		var row=profile[j]
		var cx:float=row[3] if row.size()>3 else 0.0
		var shade:float=row[4] if row.size()>4 else 1.0
		for i in n:
			var a:=TAU*i/n
			var x:=cos(a)
			var z:=sin(a)
			var p:=Vector3(cx+row[1]*signf(x)*pow(absf(x),roundness),row[0]+tilt*z,row[2]*signf(z)*pow(absf(z),roundness))
			var tint:=shade*(0.92+0.08*cos(a*2.0))
			tool.set_color(Color(color.r*tint,color.g*tint,color.b*tint))
			tool.add_vertex(p+at)
			if j>0:
				var l:=count-n+i
				var r:=count-n+(i+1)%n
				for idx in [l,r,l+n,r,r+n,l+n]: tool.add_index(idx)
		count+=n
	for i in range(1,n-1):
		for idx in [0,i+1,i]:
			tool.add_index(count-profile.size()*n+idx)
		for idx in [0,i,i+1]: tool.add_index(count-n+idx)

func detail(c:Color,p:Vector3,x:float,y:float,z:float,tilt:=0.0,n:=8):
	form(c,[[-y,x*0.42,z*0.54,0,0.67],[-y*0.42,x*0.96,z*0.95],[y*0.37,x,z],[y,x*0.52,z*0.61]],p,n,0.81,tilt)

func build(is_blue:bool,id:=0,alt:=false,only_kit:=false) -> Dictionary:
	kit_only=only_kit
	style=id
	blue=is_blue
	skin=Color("ad5f3d") if blue else Color("dd9467")
	cloth=Color("1687d4") if blue else Color("cf2422")
	hair=Color("18141b") if blue else Color("401e16")
	if not blue:
		skin=Color(["dd9467","ba704d","733d2b","d49d79","d08957","884934"][style])
		cloth=Color(preload("circuit.gd").INK[style])
		hair=Color(["401e16","231819","180f13","827875","100f1a","261b21"][style])
	# Mirror matches: Brass wears red, a rival wears the blue corner's kit.
	if alt: cloth=Color("cf2422") if blue else Color("2a62d8")
	material.vertex_color_use_as_albedo=true
	material.roughness=0.53
	begin()
	if kit_only: finish("head")
	else: head()
	body()
	limbs()
	return surfaces

func head():
	var jaw:float=0.083 if blue else [0.097,0.082,0.104,0.093,0.084,0.099][style]
	form(skin,[[-0.149,0.041,0.041,0.076,0.63],[-0.13,0.083,0.065,0.045,0.87],[-0.098,0.102,jaw,0.024],
		[-0.052,0.119,0.096,0.004],[-0.024,0.132,0.108,-0.003,1.04],[0.006,0.121,0.102,-0.005,0.81],
		[0.037,0.137,0.107,-0.004],[0.08,0.126,0.105,-0.01],[0.118,0.103,0.092,-0.016],
		[0.144,0.065,0.058,-0.021],[0.15,0.022,0.018,-0.021]],Vector3.ZERO,20,0.79)
	form(skin,[[-0.057,0.015,0.022,0.132,0.6],[-0.039,0.026,0.024,0.136],[-0.024,0.021,0.016,0.137,1.1],[0.033,0.014,0.015,0.117]],Vector3.ZERO,8)
	for s in [-1,1]:
		detail(skin,Vector3(-0.019,-0.024,s*0.105),0.023,0.039,0.02)
		detail(skin.darkened(0.28),Vector3(-0.015,-0.024,s*0.121),0.012,0.023,0.006)
		if blue: detail(BRASS,Vector3(-0.014,-0.055,s*0.12),0.009,0.009,0.008)
		detail(skin.darkened(0.42),Vector3(0.105,0.001,s*0.048),0.017,0.016,0.032,s*0.006)
		detail(IVORY,Vector3(0.117,0.001,s*0.047),0.008,0.0065,0.021,s*0.004)
		detail(INK,Vector3(0.125,0.001,s*0.042),0.0045,0.007,0.007)
		detail(hair,Vector3(0.117,0.022,s*0.054),0.016,0.0095,0.042,s*0.013)
		detail(skin.darkened(0.56),Vector3(0.15,-0.048,s*0.013),0.007,0.005,0.007)
	# A close taper with a tied crown versus a swept copper ridge and beard.
	if blue:
		form(hair,[[0.044,0.137,0.108,-0.018],[0.084,0.132,0.111,-0.017],[0.137,0.109,0.095,-0.022],[0.161,0.069,0.057,-0.036]],Vector3.ZERO,16,0.85)
		for i in 7:
			var z:float=(i-3)*0.026
			detail(Color("241c25"),Vector3(-0.02,0.12-z*z*5,z),0.11,0.044,0.017)
		form(BRASS,[[0.144,0.043,0.047],[0.164,0.044,0.047]],Vector3(-0.07,0,0))
		for i in 8:
			detail(hair,Vector3(-0.094+0.04*cos(i*PI/4),0.193,0.044*sin(i*PI/4)),0.054,0.042,0.03)
		detail(hair,Vector3(0.103,-0.133,0),0.029,0.036,0.043)
	elif style>0:
		if style in [1,4,5]:
			var top:float=0.186 if style==1 else (0.151 if style==4 else 0.165)
			form(hair,[[0.058,0.14,0.113,-0.016],[0.126,0.13,0.112,-0.02],[top,0.102,0.096,-0.02]],Vector3.ZERO,16,0.75)
			if style==1:
				for i in 11:
					var angle:=TAU*i/11.0
					detail(hair,Vector3(0.08*cos(angle)-0.02,0.173,0.079*sin(angle)),0.055,0.047,0.045)
			elif style==4:
				for i in 6:
					detail(hair,Vector3(-0.01,0.146,0.033*(i-2.5)),0.116,0.031,0.019)
				detail(hair,Vector3(-0.137,0.152,0),0.057,0.055,0.05)
			else:
				for i in 7:
					detail(hair.lightened(0.075),Vector3(-0.018,0.16-abs(i-3)*0.008,(i-3)*0.031),0.116,0.024,0.012)
		if style in [2,5]:
			form(hair,[[-0.187,0.042,0.055,0.069],[-0.133,0.105,0.093,0.042],[-0.076,0.122,0.107,0.003]],Vector3.ZERO,14,0.72)
		if style==3:
			for side in [-1,1]:
				detail(hair,Vector3(-0.055,0.045,side*0.086),0.079,0.052,0.018)
				detail(hair,Vector3(0.135,-0.069,side*0.029),0.017,0.014,0.038,-side*0.012)
			detail(hair,Vector3(0.112,-0.132,0),0.041,0.035,0.046)
	else:
		form(hair,[[-0.176,0.036,0.042,0.075],[-0.135,0.093,0.082,0.045],[-0.1,0.114,0.103,0.019],[-0.072,0.094,0.101,0.007]],Vector3.ZERO,14,0.68)
		for s in [-1,1]:
			detail(hair,Vector3(0.012,-0.067,s*0.095),0.052,0.053,0.013)
			detail(hair,Vector3(0.122,-0.073,s*0.021),0.014,0.012,0.03,-s*0.009)
		for i in 10:
			var t:=i*0.265
			var c:=Color("944129") if i%2==0 else Color("723123")
			var pos:=Vector3(0.099*cos(t)-0.008,0.122*sin(t)+0.039,0)
			form(c,[[ -0.043,0.038,0.041],[0.012,0.035,0.037,-0.012],[0.06-i*0.002,0.012,0.029,-0.041]],pos,8)
	detail(Color("4b211e"),Vector3(0.126,-0.088,0),0.013,0.008,0.039)
	detail(skin.darkened(0.18),Vector3(0.128,-0.097,0),0.01,0.006,0.027)
	finish("head")

func body():
	# Spine coordinates run from the waistband (0) to sternum (1).
	var width:float=0.211 if blue else [0.232,0.205,0.251,0.222,0.211,0.241][style]
	form(skin,[[-0.05,0.122,0.132],[0.28,0.139,0.15,0,0.65],[0.48,0.137,0.158],[0.63,0.147,0.183],
		[0.79,0.163,width,0,0.87],[0.94,0.175,width+0.012],[1.065,0.158,width+0.018],
		[1.16,0.126,0.191,-0.015],[1.27,0.089,0.094,-0.024]],Vector3.ZERO,16,0.86)
	for s in [-1,1]:
		detail(skin,Vector3(0.117,0.952,s*0.103),0.061,0.167,0.111,s*0.024,12)
		for j in 3:
			detail(skin.darkened(0.04),Vector3(0.114,0.435+0.137*j,s*0.048),0.024,0.077,0.047)
	finish("body")
	form(INK.lightened(0.042),[[-0.111,0.152,0.202],[-0.041,0.172,0.211],[0.097,0.157,0.18],[0.149,0.148,0.168]],Vector3.ZERO,14,0.77)
	for i in 3:
		var y:=0.072+i*0.025
		form(cloth if i==1 else IVORY,[[y,0.164,0.191],[y+0.025,0.162,0.19]],Vector3.ZERO,14,0.78)
	detail(INK,Vector3(0.163,0.109,0),0.009,0.041,0.063)
	for i in 3: detail(BRASS,Vector3(0.171,0.11,(i-1)*0.022),0.004,0.022,0.006,0.006)
	finish("hip")
	form(skin.darkened(0.13),[[0,0.095,0.1],[0.52,0.085,0.085],[0.86,0.081,0.079]])
	finish("neck")

func limbs():
	# Limb-local y runs from distal to proximal joint.
	var bulk:float=0.0 if blue else [0.009,-0.004,0.023,0.005,-0.002,0.015][style]
	form(skin,[[-0.13,0.045,0.041],[-0.035,0.064,0.061],[0.21,0.068,0.069],[0.49,0.09+bulk,0.085+bulk],
		[0.62,0.086+bulk,0.079+bulk],[0.85,0.107+bulk,0.108+bulk],[1.06,0.11+bulk,0.102+bulk],[1.24,0.082,0.078],[1.32,0.036,0.037]])
	if kit_only: pass   # arm bands would float off the slimmer real arm
	elif blue:
		for y in [0.35,0.45]:
			form(Color("30202a"),[[y,0.095,0.089],[y+0.054,0.096,0.09]])
	else:
		form(Color("452831"),[[0.64,0.102,0.098],[0.82,0.117,0.116]])
		form(cloth,[[0.71,0.109,0.109],[0.742,0.112,0.112]])
	finish("arm")
	form(skin,[[0,0.05,0.047],[0.39,0.055,0.052],[0.7,0.077,0.071],[0.86,0.076,0.069],[1.02,0.065,0.062],[1.12,0.043,0.041]])
	for i in 6:
		var y:=0.12+0.051*i
		form(cloth.darkened(0.3) if i==4 else IVORY.darkened(0.09*(i%2)),[[y,0.064,0.065],[y+0.054,0.063,0.064]])
	finish("fore")
	form(skin,[[-0.127,0.055,0.06],[-0.045,0.085,0.078],[0.24,0.096,0.092],[0.72,0.117,0.11]])
	form(Color("192335") if blue else cloth.darkened(0.66),[[0.195,0.128,0.127],[0.34,0.133,0.126],[0.79,0.129,0.114],[1.08,0.133,0.11]],Vector3.ZERO,12,0.85)
	form(cloth,[[0.19,0.132,0.129],[0.255,0.133,0.13]])
	for s in [-1,1]:
		detail(cloth,Vector3(0,0.58,s*0.12),0.032,0.34,0.009)
		detail(IVORY,Vector3(0.033,0.59,s*0.12),0.008,0.34,0.009)
	finish("leg")
	form(skin,[[0,0.047,0.045],[0.37,0.053,0.054],[0.68,0.082,0.074],[0.8,0.079,0.068],[1.04,0.069,0.065]])
	form(INK,[[0,0.061,0.065],[0.39,0.067,0.066]])
	form(IVORY,[[0.34,0.067,0.068],[0.392,0.067,0.068]])
	finish("shin")
	form(INK,[[-0.052,0.143,0.072,0.048],[-0.01,0.141,0.072,0.048],[0.04,0.097,0.069,0.008],[0.104,0.068,0.062,-0.013]],Vector3.ZERO,12,0.71)
	form(IVORY,[[-0.073,0.142,0.074,0.047],[-0.046,0.148,0.075,0.047]],Vector3.ZERO,12,0.7)
	for i in 4: detail(cloth,Vector3(0.111-0.015*i,0.026+i*0.015,0),0.009,0.008,0.052)
	finish("boot")
	var kit:=kit_only
	kit_only=false   # bare fists keep their sculpted skin
	for bare in [false,true]:
		var size:=0.68 if bare else 1.0
		var c:=skin if bare else cloth
		form(c,[[-0.111*size,0.069*size,0.069*size],[-0.059*size,0.106*size,0.096*size],[0.045*size,0.118*size,0.102*size],[0.106*size,0.09*size,0.086*size],[0.119*size,0.062*size,0.062*size]],Vector3.ZERO,12,0.69)
		detail(c.darkened(0.09),Vector3(0.037,-0.045,0.081)*size,0.071*size,0.056*size,0.04*size)
		if bare:
			for j in 4: detail(skin,Vector3(0.063,0.018,(j-1.5)*0.031),0.028,0.051,0.019)
		else:
			form(INK,[[-0.122,0.085,0.083],[-0.085,0.096,0.092]])
			for s in [-1,1]: detail(IVORY,Vector3(-0.009,0.004,s*0.098),0.034,0.015,0.006,0.009)
		finish("fist" if bare else "glove")
	kit_only=kit
