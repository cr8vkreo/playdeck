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
var accessory:=0
var tool:SurfaceTool
var count:=0
var surfaces:={}
var material:=ShaderMaterial.new()
# Surface kinds, stored in vertex alpha for fighter.gdshader.
const SKIN:=1.0
const LINE:=0.94
const CLOTH:=0.75
const COTTON:=0.68
const LEATHER:=0.5
const HAIR:=0.25
const PLAIN:=0.0
const METAL:=0.85
const GLOW:=0.12
const ROBOT:=14
var surface_kind:=-1.0   # forced kind for a section, -1 to infer
var other_kind:=CLOTH    # kind of anything that isn't skin or hair
static var grain:Texture2D
# Off in PERFORMANCE quality: plain colours, no texture reads.
static var fine:=true

static func detail_texture() -> Texture2D:
	if grain: return grain
	var path:="res://tex/grain.jpg"
	if ResourceLoader.exists(path):
		grain=load(path)
		return grain
	var img:=Image.load_from_file(path) if FileAccess.file_exists(path) else null
	if img:
		img.generate_mipmaps()
		grain=ImageTexture.create_from_image(img)
	return grain

func kind_of(color:Color) -> float:
	if surface_kind>=0: return surface_kind
	for k in [0.0,0.04,0.09,0.13,0.18,0.28,0.42,0.56]:
		if color.is_equal_approx(skin.darkened(k)): return SKIN
	for c in [hair,hair.lightened(0.075),Color("241c25"),Color("944129"),Color("723123"),Color("4b211e")]:
		if color.is_equal_approx(c): return HAIR
	return other_kind

# Catmull-Rom between profile rows: twice the rows, smooth silhouettes.
func refine(profile:Array) -> Array:
	if profile.size()<3: return profile
	var rows:=[]
	for row in profile:
		var r:Array=row.duplicate()
		while r.size()<5: r.append(0.0 if r.size()==3 else 1.0)
		rows.append(r)
	var out:=[]
	for j in rows.size()-1:
		out.append(rows[j])
		var p0:Array=rows[maxi(j-1,0)]
		var p1:Array=rows[j]
		var p2:Array=rows[j+1]
		var p3:Array=rows[mini(j+2,rows.size()-1)]
		var mid:=[]
		for k in 5: mid.append(0.5625*(p1[k]+p2[k])-0.0625*(p0[k]+p3[k]))
		mid[1]=maxf(mid[1],0.0)
		mid[2]=maxf(mid[2],0.0)
		out.append(mid)
	out.append(rows[-1])
	return out

func begin():
	tool=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	count=0

func finish(key):
	tool.generate_normals()
	tool.set_material(material)
	surfaces[key]=tool.commit()
	begin()

func form(color:Color,profile:Array,at:=Vector3.ZERO,n:=12,roundness:=1.0,tilt:=0.0):
	var kind:=kind_of(color)
	if n>=12:
		profile=refine(profile)
		n=n*3/2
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
			tool.set_color(Color(color.r*tint,color.g*tint,color.b*tint,kind))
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

# The face, bottom to top, without ridges at the cheeks and brow.
const FACE:=[[-0.149,0.041,0.041,0.076],[-0.13,0.083,0.065,0.045],[-0.098,0.104,0.083,0.022],[-0.052,0.119,0.096,0.004],[-0.024,0.123,0.101,-0.001],[0.006,0.122,0.103,-0.004],[0.037,0.124,0.104,-0.005],[0.08,0.121,0.102,-0.01],[0.118,0.103,0.092,-0.016],[0.144,0.065,0.058,-0.021]]
const FACE_SHADE:=[0.72,0.92,1.0,1.0,1.0,1.0,1.0,1.0,1.0,1.0]

# Chest and stomach drawn as lines on a smooth torso, not modelled.
# `rows` is the torso's own profile, so the lines follow its surface.
func outline(rows:Array,chest:=true):
	var skin_rows:=refine(rows)
	var ink:=skin.darkened(0.42)
	# Each line sits in a soft shadow with a lit edge beside it, so it reads
	# as a shallow fold rather than a pen stroke.
	var line:=func(marks:Array,thick:float,lit:=Vector2(-0.013,0)):
		var path:=[]
		var glow:=[]
		for i in marks.size()-1:
			var p0:Vector2=marks[maxi(i-1,0)]
			var p3:Vector2=marks[mini(i+2,marks.size()-1)]
			for k in 6:
				var at:Vector2=marks[i].cubic_interpolate(marks[i+1],p0,p3,k/6.0)
				path.append(torso_at(skin_rows,at))
				glow.append(torso_at(skin_rows,at+lit))
		path.append(torso_at(skin_rows,marks[-1]))
		glow.append(torso_at(skin_rows,marks[-1]+lit))
		var sink:=func(list:Array,by:float): return list.map(func(p:Vector3): return p-Vector3(p.x,0,p.z).normalized()*by)
		strand(SKIN,skin.darkened(0.17),sink.call(path,0.0135),0.0165,0.012,8)
		strand(SKIN,skin.lightened(0.05),sink.call(glow,0.0066),0.0085,0.005,6)
		strand(LINE,ink,sink.call(path,thick*0.12),thick,thick*0.6,6)
	# Each mark is (height, angle from straight ahead).
	for s in [-1.0,1.0]:
		if chest: line.call([Vector2(0.835,0.05*s),Vector2(0.80,0.18*s),Vector2(0.785,0.45*s),Vector2(0.805,0.75*s),Vector2(0.865,1.0*s),Vector2(0.95,1.13*s)],0.0075)
		line.call([Vector2(0.70,0.40*s),Vector2(0.56,0.47*s),Vector2(0.40,0.45*s),Vector2(0.24,0.33*s)],0.006,Vector2(0,-0.06*s))
		for y in [0.61,0.475,0.34]: line.call([Vector2(y,0.05*s),Vector2(y-0.012,0.22*s),Vector2(y+0.004,0.40*s)],0.006)
	if chest: line.call([Vector2(0.98,0),Vector2(0.835,0)],0.006,Vector2(0,0.05))
	line.call([Vector2(0.72 if chest else 0.66,0),Vector2(0.20,0)],0.006,Vector2(0,0.05))

func torso_at(rows:Array,mark:Vector2) -> Vector3:
	var j:=0
	while j<rows.size()-2 and rows[j+1][0]<mark.x: j+=1
	var p:Array=rows[j]
	var q:Array=rows[j+1]
	var t:=clampf((mark.x-p[0])/(q[0]-p[0]),0,1)
	var c:=cos(mark.y)
	var s:=sin(mark.y)
	return Vector3(lerpf(p[3],q[3],t)+lerpf(p[1],q[1],t)*signf(c)*pow(absf(c),0.86),mark.x,lerpf(p[2],q[2],t)*signf(s)*pow(absf(s),0.86))

func build(is_blue:bool,id:=0,alt:=false) -> Dictionary:
	style=id if id<6 else [4,1,2,5,4,3,5,1,5][id-6]
	blue=is_blue
	skin=Color("ad5f3d") if blue else Color("dd9467")
	cloth=Color("1687d4") if blue else Color("cf2422")
	hair=Color("18141b") if blue else Color("401e16")
	if not blue:
		skin=Color(["dd9467","ba704d","733d2b","d49d79","d08957","884934"][style])
		cloth=Color(preload("roster.gd").INK[id+1])
		hair=Color(["401e16","231819","180f13","827875","100f1a","261b21"][style])
	if id>=6:
		skin=Color(["754334","ba7552","bc896a","d19771","87442e","b88258","67372a","d69061","8e9aa8"][id-6])
		hair=Color(["d6c2a2","251620","32242a","252025","ab4227","201926","39343b","381f12","2a3038"][id-6])
	accessory=id
	# Mirror matches: Brass wears red, a rival wears the blue corner's kit.
	if alt: cloth=Color("cf2422") if blue else Color("2a62d8")
	material.shader=preload("fighter.gdshader")
	material.set_shader_parameter("grain",detail_texture())
	material.set_shader_parameter("detail",1.0 if fine else 0.0)
	begin()
	if id==ROBOT:
		robot_head()
		robot_body()
		robot_limbs()
		return surfaces
	head()
	body()
	limbs()
	return surfaces

# ---- The robot -------------------------------------------------------------
# Same joints and reach as everybody else, built from plate, pistons and bolts.
const STEEL:=Color("aab6c4")
const JOINT:=Color("2b323c")
const LAMP:=Color("5cff3d")

func plate(c:Color,p:Vector3,x:float,y:float,z:float,edge:=0.35,tilt:=0.0):
	# A bevelled block.
	form(c,[[-y,x*0.8,z*0.86,0,0.7],[-y*0.82,x,z,0,0.92],[y*0.82,x,z],[y,x*0.8,z*0.86,0,1.1]],p,16,edge,tilt)

func lamp(p:Vector3,x:float,y:float,z:float):
	surface_kind=GLOW
	plate(LAMP,p,x,y,z,0.5)
	surface_kind=METAL

func robot_head():
	surface_kind=METAL
	# Helmet, brow, jaw guard.
	form(STEEL,[[-0.06,0.108,0.092,-0.004,0.8],[-0.035,0.123,0.106,-0.006],[0.075,0.128,0.11,-0.01],[0.122,0.108,0.094,-0.016],[0.15,0.06,0.056,-0.02,1.12]],Vector3.ZERO,20,0.55)
	form(cloth,[[0.056,0.131,0.113,-0.008],[0.092,0.131,0.112,-0.009]],Vector3.ZERO,20,0.55)
	plate(cloth,Vector3(-0.02,0.158,0),0.092,0.024,0.014)
	form(JOINT,[[-0.15,0.066,0.055,0.026,0.8],[-0.125,0.09,0.074,0.02],[-0.05,0.104,0.088,0.008]],Vector3.ZERO,16,0.5)
	plate(STEEL,Vector3(0.082,-0.098,0),0.042,0.038,0.062,0.4)
	for i in 4: plate(JOINT,Vector3(0.124,-0.098,(i-1.5)*0.025),0.004,0.025,0.006)
	# One wide eye slot.
	plate(JOINT,Vector3(0.106,0.012,0),0.026,0.031,0.092,0.45)
	lamp(Vector3(0.129,0.012,0),0.008,0.012,0.073)
	for s in [-1,1]:
		form(JOINT,[[-0.042,0.036,0.012],[0.042,0.036,0.012]],Vector3(-0.012,0.0,s*0.112),12,0.8)
		plate(STEEL,Vector3(-0.012,0.0,s*0.124),0.022,0.024,0.008,0.8)
	form(STEEL,[[0.0,0.006,0.006],[0.1,0.004,0.004]],Vector3(-0.055,0.08,-0.124),8)
	lamp(Vector3(-0.055,0.186,-0.124),0.009,0.009,0.009)
	surface_kind=-1.0
	finish("head")

func robot_body():
	surface_kind=METAL
	# Ribbed waist, then a barrel chest of two plates.
	form(JOINT,[[-0.05,0.105,0.125],[0.5,0.115,0.135]],Vector3.ZERO,16,0.8)
	for i in 4: form(STEEL.darkened(0.25),[[0.06+i*0.105,0.122,0.142,0,0.8],[0.12+i*0.105,0.124,0.146]],Vector3.ZERO,16,0.8)
	form(STEEL,[[0.46,0.125,0.15,0,0.72],[0.55,0.163,0.205],[0.86,0.186,0.243,0.004],[1.06,0.168,0.24],[1.17,0.115,0.17,-0.01,1.1]],Vector3.ZERO,16,0.5)
	for s in [-1,1]:
		plate(cloth,Vector3(0.158,0.87,s*0.115),0.034,0.155,0.088,0.4)
		plate(STEEL.darkened(0.15),Vector3(-0.15,0.8,s*0.1),0.04,0.2,0.07,0.4)
		for k in 2: detail(BRASS,Vector3(0.193,0.77+0.2*k,s*0.17),0.006,0.017,0.009)
		form(JOINT,[[0.1,0.02,0.02],[0.5,0.02,0.02]],Vector3(0.075,0,s*0.125),8)
	# The core.
	form(JOINT,[[-0.105,0.02,0.036],[-0.06,0.022,0.058],[0.06,0.022,0.058],[0.105,0.02,0.036]],Vector3(0.18,0.64,0),12,0.9)
	lamp(Vector3(0.198,0.64,0),0.01,0.062,0.034)
	surface_kind=-1.0
	finish("body")
	surface_kind=METAL
	form(JOINT,[[-0.111,0.13,0.18],[-0.041,0.155,0.2],[0.06,0.15,0.18]],Vector3.ZERO,14,0.6)
	surface_kind=CLOTH
	form(INK.lightened(0.042),[[-0.111,0.158,0.206],[-0.02,0.17,0.211],[0.075,0.162,0.192]],Vector3.ZERO,14,0.77)
	form(cloth,[[0.075,0.167,0.196],[0.128,0.163,0.19]],Vector3.ZERO,14,0.77)
	surface_kind=METAL
	plate(BRASS,Vector3(0.166,0.1,0),0.01,0.034,0.056,0.5)
	surface_kind=-1.0
	finish("hip")
	surface_kind=METAL
	form(JOINT,[[0,0.075,0.08],[0.86,0.065,0.066]])
	for i in 4: form(STEEL.darkened(0.3),[[0.16+i*0.18,0.081,0.084],[0.25+i*0.18,0.081,0.084]])
	surface_kind=-1.0
	finish("neck")

func robot_limbs():
	surface_kind=METAL
	# Limb-local y runs from the far joint to the near one.
	form(JOINT,[[-0.1,0.05,0.05],[0.0,0.068,0.068],[0.1,0.05,0.05]])
	form(STEEL,[[0.12,0.058,0.058,0,0.75],[0.2,0.077,0.077],[0.62,0.086,0.084],[0.72,0.07,0.07]],Vector3.ZERO,14,0.6)
	form(JOINT,[[0.7,0.055,0.055],[1.1,0.06,0.06]])
	form(cloth,[[0.8,0.105,0.105,0,0.75],[0.9,0.13,0.126],[1.12,0.128,0.122],[1.27,0.075,0.075,0,1.1]],Vector3.ZERO,14,0.65)
	form(STEEL,[[0.82,0.119,0.118],[0.88,0.128,0.126]],Vector3.ZERO,14,0.65)
	finish("arm")
	form(JOINT,[[0,0.043,0.043],[1.0,0.043,0.043]])
	form(STEEL,[[0.1,0.052,0.052,0,0.8],[0.17,0.066,0.064],[0.66,0.082,0.077],[0.78,0.068,0.066]],Vector3.ZERO,14,0.6)
	form(cloth,[[0.27,0.073,0.071],[0.36,0.076,0.073]],Vector3.ZERO,14,0.6)
	for s in [-1,1]: form(BRASS,[[0.76,0.012,0.012],[1.02,0.012,0.012]],Vector3(0,0,s*0.05),8)
	finish("fore")
	form(JOINT,[[-0.12,0.055,0.06],[0.0,0.08,0.08],[0.12,0.06,0.062]])
	form(STEEL,[[0.1,0.07,0.07,0,0.75],[0.18,0.093,0.09],[0.46,0.1,0.095]],Vector3.ZERO,14,0.6)
	plate(cloth,Vector3(0.082,0.02,0),0.028,0.115,0.05,0.45)
	surface_kind=CLOTH
	form(cloth.darkened(0.66),[[0.42,0.128,0.127],[0.79,0.129,0.114],[1.08,0.133,0.11]],Vector3.ZERO,12,0.85)
	form(cloth,[[0.415,0.132,0.129],[0.48,0.133,0.13]])
	for s in [-1,1]: detail(IVORY,Vector3(0,0.72,s*0.12),0.02,0.26,0.009)
	surface_kind=METAL
	finish("leg")
	form(JOINT,[[0,0.045,0.045],[1.0,0.05,0.05]])
	form(STEEL,[[0.12,0.056,0.056,0,0.8],[0.2,0.07,0.068],[0.72,0.09,0.08],[0.84,0.07,0.066]],Vector3.ZERO,14,0.6)
	plate(cloth,Vector3(0.068,0.5,0),0.022,0.2,0.04,0.45)
	form(BRASS,[[0.02,0.013,0.013],[0.3,0.013,0.013]],Vector3(-0.055,0,0),8)
	finish("shin")
	form(STEEL,[[-0.052,0.146,0.078,0.048,0.75],[-0.012,0.142,0.078,0.046],[0.034,0.09,0.07,0.012],[0.07,0.06,0.058,-0.013]],Vector3.ZERO,14,0.5)
	form(JOINT,[[-0.074,0.15,0.081,0.047],[-0.05,0.15,0.081,0.047]],Vector3.ZERO,14,0.45)
	plate(cloth,Vector3(0.14,-0.02,0),0.03,0.026,0.06,0.5)
	finish("boot")
	# Steel fist for the street, ordinary gloves for the ring.
	form(JOINT,[[-0.1,0.05,0.05],[-0.05,0.055,0.055]])
	plate(STEEL,Vector3(-0.004,0.002,0),0.064,0.066,0.068,0.45)
	for j in 4: plate(STEEL.darkened(0.12),Vector3(0.058,0.028,(j-1.5)*0.033),0.022,0.046,0.0145,0.45)
	plate(cloth,Vector3(0.0,-0.052,0),0.068,0.013,0.071,0.45)
	finish("fist")
	form(STEEL,[[-0.13,0.056,0.056],[-0.09,0.06,0.06]])
	surface_kind=LEATHER
	form(INK,[[-0.108,0.062,0.059],[-0.052,0.065,0.063]])
	form(cloth,[[-0.066,0.056,0.059,-0.013],[-0.018,0.071,0.073,-0.009],[0.043,0.075,0.075,-0.008],[0.082,0.058,0.063,-0.009],[0.09,0.032,0.049,-0.012]],Vector3.ZERO,14,0.71)
	detail(cloth,Vector3(0.054,-0.025,0.05),0.032,0.044,0.025,-0.019)
	for j in 4: detail(INK,Vector3(0.061,0.039,(j-1.5)*0.032),0.018,0.018,0.015)
	surface_kind=-1.0
	finish("glove")

func head():
	other_kind=PLAIN
	var jaw:float=0.083 if blue else [0.097,0.082,0.104,0.093,0.084,0.099][style]
	var rows:=[]
	for j in FACE.size(): rows.append([FACE[j][0],FACE[j][1],jaw if j==2 else FACE[j][2],FACE[j][3],FACE_SHADE[j]])
	rows.append([0.15,0.022,0.018,-0.021])
	form(skin,rows,Vector3.ZERO,20,0.79)
	form(skin,[[-0.057,0.015,0.022,0.132,0.6],[-0.039,0.026,0.024,0.136],[-0.024,0.021,0.016,0.137,1.1],[0.033,0.014,0.015,0.117]],Vector3.ZERO,8)
	for s in [-1,1]:
		detail(skin,Vector3(-0.019,-0.024,s*0.105),0.023,0.039,0.02)
		detail(skin.darkened(0.28),Vector3(-0.015,-0.024,s*0.121),0.012,0.023,0.006)
		if blue: detail(BRASS,Vector3(-0.014,-0.055,s*0.12),0.009,0.009,0.008)
		detail(skin.darkened(0.42),Vector3(0.105,0.001,s*0.048),0.017,0.016,0.032,s*0.006)
		detail(IVORY,Vector3(0.117,0.001,s*0.047),0.008,0.0065,0.021,s*0.004)
		detail(INK,Vector3(0.125,0.001,s*0.042),0.0045,0.007,0.007)
		detail(hair,Vector3(0.108,0.022,s*0.054),0.016,0.0095,0.042,s*0.013)
		detail(skin.darkened(0.56),Vector3(0.15,-0.048,s*0.013),0.007,0.005,0.007)
	# A close taper with a tied crown versus a swept copper ridge and beard.
	if blue:
		form(hair,[[0.044,0.137,0.108,-0.018],[0.084,0.132,0.111,-0.017],[0.137,0.109,0.095,-0.022],[0.161,0.069,0.057,-0.036]],Vector3.ZERO,16,0.85)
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
		for i in range(2,10):
			var t:=i*0.265
			var c:=Color("944129") if i%2==0 else Color("723123")
			var pos:=Vector3(0.099*cos(t)-0.008,0.122*sin(t)+0.039,0)
			form(c,[[ -0.043,0.038,0.041],[0.012,0.035,0.037,-0.012],[0.06-i*0.002,0.012,0.029,-0.041]],pos,8)
	detail(Color("4b211e"),Vector3(0.126,-0.088,0),0.013,0.008,0.039)
	detail(skin.darkened(0.18),Vector3(0.128,-0.097,0),0.01,0.006,0.027)
	if accessory in [6,9,11,13]:
		form(cloth,[[0.048,0.146,0.117,-0.013],[0.078,0.147,0.119,-0.014]],Vector3.ZERO,18)
		for side in [-1,1]: detail(BRASS,Vector3(-0.024,-0.05,side*0.123),0.009,0.012,0.009)
	if accessory in [7,10,12]:
		for n in 7:
			detail(hair,Vector3(-0.075+0.031*n,0.173-0.003*(n-3)*(n-3),0),0.028,0.057,0.042)
	finish("head")
	other_kind=CLOTH

func body():
	# Spine coordinates run from the waistband (0) to sternum (1).
	var width:float=0.211 if blue else [0.232,0.205,0.251,0.222,0.211,0.241][style]
	var rows:=[[-0.05,0.122,0.132],[0.28,0.139,0.15,0,0.94],[0.48,0.137,0.158],[0.63,0.147,0.183],
		[0.79,0.163,width],[0.94,0.175,width+0.012],[1.065,0.158,width+0.018],
		[1.16,0.126,0.191,-0.015],[1.27,0.089,0.094,-0.024]]
	form(skin,rows,Vector3.ZERO,16,0.86)
	outline(rows)
	for s in [-1,1]:
		# Traps slope from the neck to the shoulder.
		detail(skin,Vector3(-0.02,1.12,s*0.105),0.07,0.06,0.1,s*0.03,10)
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
		[0.62,0.086+bulk,0.079+bulk],[0.85,0.103+bulk,0.104+bulk],[1.06,0.1+bulk,0.094+bulk],[1.24,0.082,0.078],[1.32,0.036,0.037]])
	if blue:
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
	other_kind=LEATHER
	form(INK,[[-0.052,0.143,0.072,0.048],[-0.01,0.141,0.072,0.048],[0.04,0.097,0.069,0.008],[0.104,0.068,0.062,-0.013]],Vector3.ZERO,12,0.71)
	form(IVORY,[[-0.073,0.142,0.074,0.047],[-0.046,0.148,0.075,0.047]],Vector3.ZERO,12,0.7)
	for i in 4: detail(cloth,Vector3(0.111-0.015*i,0.026+i*0.015,0),0.009,0.008,0.052)
	finish("boot")
	for bare in [false,true]:
		# A closed fist, with separate curled fingers, thumb and a short wrist.
		surface_kind=SKIN
		form(skin,[[-0.079,0.051,0.047],[-0.038,0.064,0.059],[0.029,0.069,0.066],[0.071,0.055,0.055]],Vector3.ZERO,12,0.76)
		for j in 4:
			var z:float=(j-1.5)*0.031
			detail(skin.darkened(0.04),Vector3(0.053,0.025-0.004*abs(j-1),z),0.024,0.051,0.016)
		detail(skin,Vector3(0.054,-0.025,0.044),0.032,0.044,0.025,-0.019)
		if not bare:
			surface_kind=LEATHER
			form(INK,[[-0.108,0.062,0.059],[-0.052,0.065,0.063]])
			form(cloth,[[-0.096,0.064,0.061],[-0.073,0.066,0.064]])
			form(cloth,[[-0.066,0.056,0.059,-0.013],[-0.018,0.071,0.073,-0.009],[0.043,0.075,0.075,-0.008],[0.082,0.058,0.063,-0.009],[0.09,0.032,0.049,-0.012]],Vector3.ZERO,14,0.71)
			for j in 4:
				detail(INK,Vector3(0.061,0.039,(j-1.5)*0.032),0.018,0.018,0.015)
			for side in [-1,1]:
				for j in 3: detail(IVORY,Vector3(-0.014+0.014*j,0.012,side*0.075),0.004,0.017,0.003,0.005)
		surface_kind=-1.0
		finish("fist" if bare else "glove")
	other_kind=CLOTH
