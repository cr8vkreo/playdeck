extends Skeleton3D
# The visible fighter. model.gd moves plain joints exactly as before; this skin
# only follows them, once per drawn frame, and never feeds anything back.
# The meshes come from flesh/flesh.txt, made by tools/sculpt/build.py.
const Looks=preload("looks.gd")
const BONES:=23
enum {HIP,WAIST,BODY,NECK,HEAD,SIDE1,SIDE0=14}
# Offsets within a side.
enum {SHOULDER,ARM,ELBOW,FORE,GROIN,LEG,KNEE,SHIN,BOOT}
const MOODS:=["angry","yell","hurt","happy","blink"]
# Surface kinds, read by kit.gdshader.
const SKIN:=1.0
const METAL:=0.85
const SATIN:=0.75
const COTTON:=0.68
const LEATHER:=0.5
const HAIR:=0.25
const LAMP:=0.12
const GLOW:=0.16
const ICE:=0.92
const SHINE:={"gold":METAL,"neon":GLOW,"diamond":ICE}
const PLAIN:=0.0

static var head:={}
static var blob:PackedByteArray
static var sheets:={}
static var stuff:={}      # shared materials
static var skins:={}      # one Skin per build
static var fine:=true

# ---- Reading the sculpted parts --------------------------------------------
static func open():
	if not head.is_empty(): return
	var lines:=FileAccess.get_file_as_string("res://flesh/flesh.txt").split("\n",false)
	head=JSON.parse_string(Marshalls.base64_to_utf8(lines[0]))
	blob=Marshalls.base64_to_raw(lines[2]).decompress(int(lines[1]),FileAccess.COMPRESSION_DEFLATE)

static func bytes(r:Array) -> PackedByteArray: return blob.slice(int(r[0]),int(r[0])+int(r[1]))
static func vec3(r:Array) -> PackedVector3Array: return bytes(r).to_vector3_array()
static func vec2(r:Array) -> PackedVector2Array: return bytes(r).to_vector2_array()
static func floats(r:Array) -> PackedFloat32Array: return bytes(r).to_float32_array()
static func ints(r:Array) -> PackedInt32Array: return bytes(r).to_int32_array()

static func sheet(key:String) -> Texture2D:
	if not sheets.has(key):
		var path:="res://flesh/%s.jpg"%key
		if DisplayServer.get_name()=="headless": sheets[key]=PlaceholderTexture2D.new()
		elif FileAccess.file_exists(path):
			var img:=Image.new()
			img.load_jpg_from_buffer(FileAccess.get_file_as_bytes(path))
			img.generate_mipmaps()
			sheets[key]=ImageTexture.create_from_image(img)
		else: sheets[key]=load(path)
	return sheets[key]

static var grain:Texture2D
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

static var pore:Texture2D
static func pores() -> Texture2D:
	var path:="res://tex/pores.jpg"
	if pore==null and ResourceLoader.exists(path): pore=load(path)
	if pore==null and FileAccess.file_exists(path):
		var img:=Image.load_from_file(path)
		img.generate_mipmaps()
		pore=ImageTexture.create_from_image(img)
	return pore

static func fabric(key:String) -> ShaderMaterial:
	if not stuff.has(key):
		var m:=ShaderMaterial.new()
		m.shader={skin=preload("skin.gdshader"),kit=preload("kit.gdshader"),hair=preload("kit.gdshader"),face=preload("face.gdshader")}[key]
		m.set_shader_parameter("grain",detail_texture())
		if key!="hair": m.set_shader_parameter("pores",pores())
		m.set_shader_parameter("detail",1.0 if fine else 0.0)
		match key:
			"skin":
				m.set_shader_parameter("relief",sheet("body_relief"))
				m.set_shader_parameter("inks",sheet("body_marks"))
			"kit":
				m.set_shader_parameter("sheet",sheet("kit"))
				m.set_shader_parameter("relief",sheet("kit_relief"))
			"hair":
				m.set_shader_parameter("relief",sheet("hair_relief"))
				m.set_shader_parameter("drawn",0.0)
			"face": m.set_shader_parameter("sheet",sheet("face"))
		stuff[key]=m
	return stuff[key]

static func set_fine(on:bool,kits:Array):
	fine=on
	for m in stuff.values(): m.set_shader_parameter("detail",1.0 if on else 0.0)
	for kit in kits:
		if kit.get("face_look"): kit.face_look.set_shader_parameter("detail",1.0 if on else 0.0)

# ---- Putting an outfit together --------------------------------------------
# Collects parts into one surface.
class Batch:
	var a:=[PackedVector3Array(),PackedVector3Array(),PackedFloat32Array(),PackedColorArray(),PackedVector2Array(),PackedVector2Array()]
	var bones:=PackedInt32Array()
	var weights:=PackedFloat32Array()
	var c0:=PackedColorArray()
	var c1:=PackedColorArray()
	var idx:=PackedInt32Array()
	func flat(c:Color,n:int) -> PackedColorArray:
		var w:=PackedColorArray()
		w.resize(n)
		w.fill(c)
		return w
	func mesh(material:Material,out:ArrayMesh=null) -> ArrayMesh:
		if out==null: out=ArrayMesh.new()
		if idx.is_empty(): return out
		var s:=[]
		s.resize(Mesh.ARRAY_MAX)
		s[Mesh.ARRAY_VERTEX]=a[0]
		s[Mesh.ARRAY_NORMAL]=a[1]
		s[Mesh.ARRAY_TANGENT]=a[2]
		s[Mesh.ARRAY_COLOR]=a[3]
		s[Mesh.ARRAY_TEX_UV]=a[4]
		s[Mesh.ARRAY_TEX_UV2]=a[5]
		s[Mesh.ARRAY_CUSTOM0]=c0.to_byte_array().to_float32_array()
		s[Mesh.ARRAY_CUSTOM1]=c1.to_byte_array().to_float32_array()
		s[Mesh.ARRAY_CUSTOM2]=a[0].to_byte_array().to_float32_array()
		s[Mesh.ARRAY_CUSTOM3]=a[2]
		if not bones.is_empty():
			s[Mesh.ARRAY_BONES]=bones
			s[Mesh.ARRAY_WEIGHTS]=weights
		s[Mesh.ARRAY_INDEX]=idx
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,s,[],{},LAYOUT)
		out.surface_set_material(out.get_surface_count()-1,material)
		return out
const LAYOUT:=(Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)|(Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)|(Mesh.ARRAY_CUSTOM_RGB_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT)|(Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM3_SHIFT)

static func paint(c:String,kind:float) -> Color:
	var k:=Color(c)
	k.a=kind
	return k

static func in_cell(uv:PackedVector2Array,cell:Array) -> PackedVector2Array:
	return Transform2D(Vector2(cell[2],0),Vector2(0,cell[3] if cell.size()>3 else cell[2]),Vector2(cell[0],cell[1]))*uv

# Adds a part: base colour with its kind, then trim and accent colours. `cell`
# moves its picture to another design on the sheet.
# A bent tube along some points, for what was never sculpted.
static func tube(b:Batch,path:Array,wide:Callable,ink:Color):
	var at:int=b.a[0].size()
	var around:=10
	for i in path.size():
		var way:Vector3=(path[mini(i+1,path.size()-1)]-path[maxi(i-1,0)]).normalized()
		var x:=way.cross(Vector3.UP if absf(way.y)<0.9 else Vector3.RIGHT).normalized()
		var y:=x.cross(way)
		for k in around:
			var out:=x*cos(k*TAU/around)+y*sin(k*TAU/around)
			b.a[0].append(path[i]+out*float(wide.call(i/float(path.size()-1))))
			b.a[1].append(out)
			b.a[2].append_array(PackedFloat32Array([way.x,way.y,way.z,1.0]))
			b.a[3].append(ink)
			b.a[4].append(Vector2(0.7324,0.8496))
			b.a[5].append(Vector2(0.99825,0.9965))
			b.c0.append(Color(1,1,1,1))
			b.c1.append(Color(1,1,1,1))
			if i==0: continue
			var p:=at+i*around+k
			var q:=at+i*around+(k+1)%around
			b.idx.append_array(PackedInt32Array([p-around,p,q,p-around,q,q-around]))

static func put(b:Batch,key:String,frame:String,base:Color,trim:="ffffff",accent:="ffffff",cell=null,rows:=1.0):
	if frame.begins_with("w_") and head.parts.has(key+"_w"): key+="_w"
	var part:Dictionary=head.parts[key]
	var v:Array=part["var"].get(frame,part["var"].values()[0])
	var at:int=b.a[0].size()
	var p:=vec3(v[0])
	var n:=p.size()
	b.a[0].append_array(p)
	b.a[1].append_array(vec3(v[1]))
	b.a[2].append_array(floats(v[2]))
	var uv:=vec2(part.uv)
	b.a[4].append_array(in_cell(uv,cell if cell!=null else part.cell))
	var nc:Array=part.ncell.duplicate()
	if nc.size()==3 and nc[2]>0 and rows!=1.0: nc.append(nc[2])
	b.a[5].append_array(in_cell(uv,nc))
	if part.has("bones"):
		b.bones.append_array(ints(part.bones))
		b.weights.append_array(floats(part.weights))
	if part.has("code"):
		# The machine: five finishes picked per vertex.
		var paints:=[paint("aab6c4",METAL),paint("262c36",METAL),base,paint("5cff3d",LAMP),paint("e0a03a",METAL)]
		var col:=PackedColorArray()
		for k in ints(part.code): col.append(paints[k])
		b.a[3].append_array(col)
		for o in floats(part.open): b.c0.append(Color(1,1,1,o))
	else:
		var col:=PackedColorArray()
		col.resize(n)
		col.fill(base)
		b.a[3].append_array(col)
		b.c0.append_array(b.flat(Color(trim),n))
	b.c1.append_array(b.flat(Color(accent),n))
	var idx:=ints(part.idx1 if frame=="1" and part.has("idx1") else part.idx)
	if at>0:
		for i in idx.size(): idx[i]+=at
	b.idx.append_array(idx)

const TOP_KIND:={"tank":0.3,"sports":0.6,"compression":1.0}
# Skin, with ink and painted tops, minus whatever a loose shirt hides.
static func put_body(b:Batch,s:Dictionary):
	var girl:bool=s.frame.begins_with("w_")
	var part:Dictionary=head.parts["body_w" if girl else "body"]
	var v:Array=part["var"][s.frame]
	b.a[0]=vec3(v[0])
	b.a[1]=vec3(v[1])
	b.a[2]=floats(v[2])
	var uv:=vec2(part.uv)
	var i:int=head.order.find(s.frame)
	var row:float=1.0/ceilf(head.order.size()/4.0)
	b.a[4]=in_cell(uv,[(i%4)*0.25,(i/4)*row,0.25,row])
	b.a[5]=in_cell(uv,[0.5 if girl else 0.0,0,0.5,1])
	b.bones=ints(part.bones)
	b.weights=floats(part.weights)
	var n:=uv.size()
	var zone:=ints(part.zone)
	var skin:=paint(s.skin,SKIN)
	var legs:=paint(s.legs,COTTON) if s.legs!="" else skin
	var top:=Color(s.top_color)
	top.a=TOP_KIND.get(s.top,0.0)
	b.c0=b.flat(top,n)
	var sleeves:=[s.tattoo in [3,4,6],s.tattoo in [2,4,6]]
	var col:=PackedColorArray()
	col.resize(n)
	var ink:=PackedColorArray()
	ink.resize(n)
	for k in n:
		var z:=zone[k]
		col[k]=legs if z==3 else skin
		var p:=b.a[0][k] as Vector3
		var front:=smoothstep(0.02,0.12,p.x)*smoothstep(1.10,1.34,p.y) if z==0 else 0.0
		ink[k]=Color(1.0 if (z==1 and sleeves[0]) or (z==2 and sleeves[1]) else 0.0,1.0 if s.tattoo>=5 and z==0 else 0.0,1.0 if s.tattoo==1 and z in [1,2] else 0.0,front)
	b.a[3]=col
	b.c1=ink
	var idx:=ints(part.idx)
	if s.top in ["tee","vest"]:
		var under:=floats(part.masks["under_"+s.top])
		var keep:=PackedInt32Array()
		for t in range(0,idx.size(),3):
			if under[idx[t]]+under[idx[t+1]]+under[idx[t+2]]<2.9: keep.append_array([idx[t],idx[t+1],idx[t+2]])
		idx=keep
	if s.crew!="":
		# The shared body is open where trunks go; the crew bring their own hips.
		var keep:=PackedInt32Array()
		for t in range(0,idx.size(),3):
			var all:=true
			for q in 3:
				var y:=(b.a[0][idx[t+q]] as Vector3).y
				all=all and y>0.625 and y<0.955 and zone[idx[t+q]] in [0,3]
			if not all: keep.append_array([idx[t],idx[t+1],idx[t+2]])
		idx=keep
	b.idx=idx

# Hair gives way to what is worn over it: a hat covers it, a headband ties it in.
static func tuck(b:Batch,hat:String):
	var band:=hat in ["headband","bandana"]
	var edge:Array={beanie=[0.050,0.30,-0.02,0.10],cap=[0.058,0.22,0.0,0.08],durag=[0.062,0.45,0.0,0.03]}.get(hat,[])
	if not band and edge.is_empty(): return
	var p:PackedVector3Array=b.a[0]
	var hidden:=PackedByteArray()
	hidden.resize(p.size())
	for i in p.size():
		var q:=p[i]
		var flat:=Vector2((q.x+0.016)/0.128,q.z/0.101)
		var r:=flat.length()
		var skull:=sqrt(maxf(0.04,1.0-pow(maxf(q.y-0.052,0.0)/0.110,2.0)))
		var much:=0.0
		var most:=skull+0.045
		if band:
			var middle:=lerpf(0.010,0.056,0.5+0.5*q.x/maxf(Vector2(q.x,q.z).length(),0.001))+0.0145
			much=1.0-smoothstep(0.017,0.044,absf(q.y-middle))
		else:
			var low:float=edge[0]+edge[1]*minf(0.0,q.x-edge[2])
			most=skull+edge[3]
			much=smoothstep(low-0.055,low-0.004,q.y)
			if q.y>low+0.020: hidden[i]=1
		if r>most and much>0.0:
			var k:=lerpf(1.0,most/r,much)
			p[i]=Vector3((q.x+0.016)*k-0.016,q.y,q.z*k)
	b.a[0]=p
	if band: return
	var keep:=PackedInt32Array()
	for t in range(0,b.idx.size(),3):
		if hidden[b.idx[t]]+hidden[b.idx[t+1]]+hidden[b.idx[t+2]]<3: keep.append_array(b.idx.slice(t,t+3))
	b.idx=keep

const DESIGNS:=["plain","stripe","two_tone","flames","stars","checked","split","bolt"]
const GLOVES:=["plain","two_tone","striped","smiley"]
static func build(s:Dictionary) -> Dictionary:
	open()
	var kit:={frame=s.frame,robot=s.robot,face_look=null}
	var f:String=s.frame
	var flesh:=Batch.new()
	var wear:=Batch.new()
	if s.robot:
		for key in head.parts:
			if key.begins_with("bot_") and key not in ["bot_head","bot_fist"]: put(wear,key,"",paint(s.trim,METAL))
	else: put_body(flesh,s)
	var d:=maxi(0,DESIGNS.find(s.design))
	if s.crew!="":
		put(flesh,"hips",f,paint(s.skin,SKIN),"00000000","00000000")
		put(wear,"bikini_top",f,paint(s.top_color,SATIN))
		put(wear,"bikini_bottom",f,paint(s.trunks,SATIN))
	else:
		put(wear,"trunks",f,paint(s.trunks,SATIN),s.trim,s.accent,[(d%4)*0.25,(d/4)*0.25,0.25])
		put(wear,"band",f,paint(s.band,COTTON))
	if s.crew!="": pass
	elif s.belt: put(wear,"belt",f,paint(s.belt_ink,METAL if s.belt_ink=="f0b53a" else ICE))
	else: put(wear,"plate",f,paint(s.plate,LEATHER),s.plate_edge,s.plate_text)
	if not s.robot:
		put(wear,"boot","",paint(s.boot,SHINE.get(s.boot_shine,LEATHER)),s.boot_panel,s.boot_sole)
		put(wear,"tongue","",paint(s.boot_panel,LEATHER),s.r_edge,s.r_letter)
		if s.sock!="": put(wear,"sock","",paint(s.sock,COTTON))
		if s.tassel: put(wear,"tassel","",paint(s.boot_sole,COTTON))
		if s.top=="tee": put(wear,"tee",f,paint(s.top_color,COTTON),s.top_trim)
		if s.top=="vest": put(wear,"vest",f,paint(s.top_color,COTTON),s.top_trim)
		if s.chain: put(wear,"chain_"+s.top if s.top in ["tee","vest"] else "chain",f,paint("e4f5ff" if s.gems else "f0b53a",ICE if s.gems else METAL))
	if s.knees!="":
		var first:int=wear.a[0].size()
		put(wear,s.knees,f,paint(s.trim if s.knees=="pad" else "1b1c22",COTTON))
		# Sleeves lie so close that a bent knee came through.
		if s.knees=="sleeve":
			for i in range(first,wear.a[0].size()): wear.a[0][i]+=wear.a[1][i]*0.007
	var body:=flesh.mesh(fabric("skin"))
	kit.body=wear.mesh(fabric("kit"),body)
	# Hands hang on the wrists, so these need no bones.
	var g:=GLOVES.find(s.glove_kind)
	for i in 2:
		var side:=str(i)
		var hand:=Batch.new()
		put(hand,"glove",side,paint(s.glove,METAL if s.metallic else SHINE.get(s.shine,LEATHER)),s.glove_trim,s.glove_accent,[maxi(g,0)*0.25,0.5,0.25])
		put(hand,"cuff",side,paint(s.wrap,COTTON))
		kit["glove"+side]=hand.mesh(fabric("kit"))
		var fist:=Batch.new()
		if s.robot: put(fist,"bot_fist",side,paint(s.trim,METAL))
		else:
			put(fist,"fist",side,paint(s.skin,SKIN))
			put(fist,"wrap",side,paint(s.wrap,COTTON))
		if not s.robot:
			var big:PackedVector3Array=Transform3D(Basis.from_scale(Vector3(1.14,1.08,1.14)),Vector3.ZERO)*(fist.a[0] as PackedVector3Array)
			fist.a[0]=big
		kit["fist"+side]=fist.mesh(fabric("kit"))
	# What sits on the head.
	var hair:=Batch.new()
	var gear:=Batch.new()
	if s.robot: put(gear,"bot_head","",paint(s.trim,METAL))
	else:
		kit.head=face(s,kit)
		var h:=paint(s.hair_color,HAIR)
		if s.hair!="":
			put(hair,"hair_"+s.hair,"",h)
			tuck(hair,s.hat)
		if s.long_beard: put(hair,"hat_long_beard","",paint(s.beard_color if s.beard_color!="" else s.hair_color,HAIR))
		if s.hat in ["headband","bandana"]: put(gear,"headband","",paint(s.hat_color,COTTON))
		if s.hat in ["bandana","beanie","cap","durag","crown"]: put(hair,"hat_"+(s.hat if s.hat!="bandana" else "knot"),"",paint(s.hat_color if s.hat!="crown" else "e4f5ff" if s.ice_hat else "f0b53a",(ICE if s.ice_hat else METAL) if s.hat=="crown" else COTTON if s.hat!="durag" else SATIN))
		if s.hat=="beanie": put(hair,"hat_pom","",paint(s.hat_color,COTTON))
		if s.glasses!="":
			var dark:bool=s.glasses=="shades"
			var from:int=gear.a[0].size()
			put(gear,s.glasses+"_lens","",paint("08090d" if dark else "2e1a0e",LEATHER))
			put(gear,s.glasses+"_rims","",paint("15161c" if dark else "d2a94e",LEATHER if dark else METAL))
			# On the eyes of this face, as wide as it is.
			var eye:Array=head.eyes[s.face]
			var usual:Array=head.eyes["man_natural"]
			var by:=Vector3(eye[0]-usual[0],eye[1]-usual[1],0)
			for i in range(from,gear.a[0].size()): gear.a[0][i]=gear.a[0][i]*Vector3(1,1,eye[3])+by
		if s.stud: put(gear,"stud","",paint("e4f5ff" if s.gems else "f0b53a",ICE if s.gems else METAL))
		if s.hoop: put(gear,"hoop","",paint("f0b53a",METAL))
		if s.hat=="halo":
			var ring:=[]
			for i in 33: ring.append(Vector3(-0.022,0.236,0)+Vector3(cos(i*TAU/32),0.0,sin(i*TAU/32))*0.108)
			tube(gear,ring,func(_t): return 0.0095,paint("ffc23d",LAMP))
		if s.hat=="horns":
			for side in [-1.0,1.0]:
				var horn:=[]
				for i in 13:
					var t:=i/12.0
					horn.append(Vector3(0.050+0.030*t-0.050*t*t,0.118+0.150*t,side*(0.052+0.075*sin(t*2.3)-0.018*t)))
				tube(gear,horn,func(t): return 0.021*pow(1.0-t,0.75)+0.001,paint(s.hat_color,LEATHER))
	kit.hair=gear.mesh(fabric("kit"),hair.mesh(fabric("hair")))
	if s.robot: kit.head=kit.hair
	return kit

const WHERE:=["beard","scalp","paint"]
static func face(s:Dictionary,kit:Dictionary) -> ArrayMesh:
	var f:Dictionary=head.face
	var shape:String=s.face
	var p:=vec3(head.faces[shape][0])
	var n:=vec3(head.faces[shape][1])
	var kinds:=ints(f.kind)
	var girl:bool=s.frame.begins_with("w_")
	var skin_n:=int(f.skin)
	# Beards stand off the skin.
	if f.beards.has(s.beard):
		var deep:=floats(f.beards[s.beard])
		for i in skin_n:
			if deep[i]>0.0: p[i]+=n[i]*deep[i]
	# One neck per build, so the shoulders and the head meet without a seam.
	var low:=ints(head.necks.pick)
	var fit:Array=head.necks[s.frame]
	var where:=vec3(fit[0])
	var lean:=vec3(fit[1])
	var on:=floats(fit[2])
	for i in low.size():
		var v:=low[i]
		p[v]=p[v].lerp(where[i],on[i])
		n[v]=n[v].lerp(lean[i],on[i]).normalized()
	# Thin or thick brows are other shapes for the same points.
	if (s.brows==0) or (s.brows==2):
		var other:=vec3(head.brows[shape][0 if s.brows==0 else 1])
		var k:=0
		for i in range(skin_n,kinds.size()):
			if kinds[i]==4:
				p[i]=other[k]
				k+=1
	var col:=PackedColorArray()
	col.resize(kinds.size())
	for i in kinds.size(): col[i]=Color(1,1,1,kinds[i]/8.0)
	var a:=[]
	a.resize(Mesh.ARRAY_MAX)
	# On the shoulders, not at the origin; the shader keeps the head's own space.
	var at:Array=head.rest[s.frame][2]
	var up:=Transform3D(Basis.IDENTITY,Vector3(at[0],at[1],at[2]))
	a[Mesh.ARRAY_VERTEX]=up*p
	a[Mesh.ARRAY_NORMAL]=n
	a[Mesh.ARRAY_COLOR]=col
	a[Mesh.ARRAY_TEX_UV]=vec2(f.uv)
	a[Mesh.ARRAY_CUSTOM2]=p.to_byte_array().to_float32_array()
	a[Mesh.ARRAY_BONES]=ints(f.bones)
	a[Mesh.ARRAY_WEIGHTS]=floats(f.weights)
	a[Mesh.ARRAY_INDEX]=ints(f.idx)
	var mesh:=ArrayMesh.new()
	mesh.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_NORMALIZED
	var blends:=[]
	for mood in MOODS:
		mesh.add_blend_shape(mood)
		var by:Array=head.shapes["w" if girl else "m"][mood]
		var q:=vec3(by[0])
		var m:=vec3(by[1])
		for i in q.size():
			q[i]+=p[i]
			m[i]=(m[i]+n[i]).normalized()
		var row:=[]
		row.resize(Mesh.ARRAY_MAX)
		row[Mesh.ARRAY_VERTEX]=up*q
		row[Mesh.ARRAY_NORMAL]=m
		blends.append(row)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,blends,{},Mesh.ARRAY_CUSTOM_RGB_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT)
	var look:ShaderMaterial=fabric("face").duplicate()
	mesh.surface_set_material(0,look)
	kit.face_look=look
	var skin:=Color(s.skin)
	look.set_shader_parameter("skin_color",skin)
	look.set_shader_parameter("top_color",Color(s.top_color))
	look.set_shader_parameter("top_kind",TOP_KIND.get(s.top,0.0) if s.crew=="" else 0.0)
	look.set_shader_parameter("hair_color",Color(s.hair_color))
	look.set_shader_parameter("beard_color",Color(s.beard_color if s.beard_color!="" else s.hair_color))
	look.set_shader_parameter("eye_color",Color(s.eyes))
	look.set_shader_parameter("mark_color",Color(s.mark_color))
	look.set_shader_parameter("lip_color",Color(s.lips) if s.lips!="" else skin.lerp(Color("c2405a"),0.45) if girl else skin*Color(0.86,0.70,0.68))
	look.set_shader_parameter("woman",1.0 if girl else 0.0)
	look.set_shader_parameter("glam",1.0 if s.crew!="" else 0.0)
	look.set_shader_parameter("slit",1.0 if s.brows==3 else 0.0)
	var eye:Array=head.eyes[shape]
	look.set_shader_parameter("eye_at",Vector3(eye[0],eye[1],eye[2]))
	for pair in [["beard",s.beard],["scalp",s.scalp],["paint",s.mark],["freckles",["","few","many"][s.freckles]]]:
		if f.spots.has(pair[1]):
			var c:Array=f.spots[pair[1]]
			look.set_shader_parameter(pair[0],Vector3(int(c[0])%2,int(c[0])/2,c[1]))
	return mesh

# ---- Following the joints --------------------------------------------------
var model
var body:=MeshInstance3D.new()
var face_mesh:=MeshInstance3D.new()
var rest:=[]              # joints of this build standing at rest
var lengths:=[]
var goal:=[0.0,0.0,0.0,0.0]
var mood:=[0.0,0.0,0.0,0.0]
var blink:=1.0
var still:=false

func _init():
	for i in BONES:
		add_bone(str(i))
	for m in [body,face_mesh]:
		add_child(m)
		m.skeleton=NodePath("..")
		m.extra_cull_margin=2.0

func _ready():
	# After the close-up and the replay have moved the joints for this frame.
	process_priority=60

func wear(kit:Dictionary):
	rest=[]
	for j in head.rest[kit.frame]: rest.append(Vector3(j[0],j[1],j[2]))
	if not skins.has(kit.frame):
		lengths=[1,1,1,1,1,1,1,1]
		var poses:=stand()
		var skin:=Skin.new()
		for i in BONES: skin.add_bind(i,(poses[i] as Transform3D).affine_inverse())
		skins[kit.frame]=skin
	lengths=[]
	for s in 2:
		var b:=3+6*s
		for pair in [[b,b+1],[b+1,b+2],[b+3,b+4],[b+4,b+5]]: lengths.append(rest[pair[0]].distance_to(rest[pair[1]]))
	body.mesh=kit.body
	face_mesh.mesh=null if kit.robot else kit.head
	for m in [body,face_mesh]: m.skin=skins[kit.frame]

# Bones for a body in its rest pose. With every length 1 these are the binds.
func stand() -> Array:
	return bones_for(rest,Basis.IDENTITY,Basis.IDENTITY,Transform3D(Basis.IDENTITY,rest[2]),[Transform3D(Basis.IDENTITY,rest[8]),Transform3D(Basis.IDENTITY,rest[14])],lengths==[1,1,1,1,1,1,1,1])

func show_rest():
	set_poses(stand())
	still=true

func set_poses(poses:Array):
	for i in BONES: set_bone_pose(i,poses[i])

static func limb(up:Vector3,bend:Vector3) -> Basis:
	var y:=up.normalized()
	var x:=bend.slide(y)
	if x.length_squared()<0.000001: x=Vector3.RIGHT.slide(y) if absf(y.x)<0.9 else Vector3.UP.slide(y)
	x=x.normalized()
	return Basis(x,y,x.cross(y))

static func half(a:Basis,b:Basis,k:=0.5) -> Basis:
	return Basis(a.get_rotation_quaternion().slerp(b.get_rotation_quaternion(),k))

# j: the fifteen joints. `rest` holds where they are on the sculpted body, and
# every rotation is measured from there.
func bones_for(j:Array,hips:Basis,chest:Basis,skull:Transform3D,feet:Array,binding:=false) -> Array:
	var out:=[]
	out.resize(BONES)
	var way:=(rest[1]-rest[0] as Vector3).normalized()
	out[HIP]=Transform3D(hips,j[0])
	out[WAIST]=Transform3D(half(hips,chest),(j[0] as Vector3).lerp(j[1],0.5))
	out[BODY]=Transform3D(chest,j[1])
	out[NECK]=Transform3D(half(chest,skull.basis.orthonormalized()),(j[1] as Vector3).lerp(j[2],0.5))
	out[HEAD]=skull
	for s in 2:
		var b:=3+6*s
		var at:=SIDE1 if s==1 else SIDE0
		var z:=1.0 if s else -1.0
		var l:=4*s
		# Arms bend about their own elbow; a straight arm falls back on a natural one.
		var up:Vector3=j[b]-j[b+1]
		var lo:Vector3=j[b+1]-j[b+2]
		var pole:Vector3=j[b+1]-(j[b] as Vector3).lerp(j[b+2],0.5)+chest*Vector3(-0.5,-0.75,z*0.45)*0.05
		var rup:Vector3=rest[b]-rest[b+1]
		var rlo:Vector3=rest[b+1]-rest[b+2]
		var rpole:Vector3=rest[b+1]-(rest[b] as Vector3).lerp(rest[b+2],0.5)+Vector3(-0.5,-0.75,z*0.45)*0.05
		var ru:=limb(rup,rpole)
		var rl:=limb(rlo,rpole)
		var du:=limb(up,pole)*ru.transposed()
		var dl:=limb(lo,pole)*rl.transposed()
		# The shoulder swings with the arm but takes little of its twist.
		var swing:=Basis(Quaternion(chest*rup.normalized(),up.normalized()))*chest
		var top:=half(swing,du,0.55)
		out[at+SHOULDER]=Transform3D(half(chest,swing,0.5),j[b])
		out[at+ARM]=stretched(top*ru,j[b],1.0 if binding else up.length()/lengths[l])
		out[at+ELBOW]=Transform3D(half(du,dl),j[b+1])
		out[at+FORE]=stretched(dl*rl,j[b+1],1.0 if binding else lo.length()/lengths[l+1])
		var thigh:Vector3=j[b+3]-j[b+4]
		var shin:Vector3=j[b+4]-j[b+5]
		var knee:Vector3=j[b+4]-(j[b+3] as Vector3).lerp(j[b+5],0.5)+hips*Vector3(1,0,z*0.2)*0.05
		var rthigh:Vector3=rest[b+3]-rest[b+4]
		var rshin:Vector3=rest[b+4]-rest[b+5]
		var rknee:Vector3=rest[b+4]-(rest[b+3] as Vector3).lerp(rest[b+5],0.5)+Vector3(1,0,z*0.2)*0.05
		var rt:=limb(rthigh,rknee)
		var rs:=limb(rshin,rknee)
		var dt:=limb(thigh,knee)*rt.transposed()
		var ds:=limb(shin,knee)*rs.transposed()
		out[at+GROIN]=Transform3D(half(hips,dt),j[b+3])
		out[at+LEG]=stretched(dt*rt,j[b+3],1.0 if binding else thigh.length()/lengths[l+2])
		out[at+KNEE]=Transform3D(half(dt,ds),j[b+4])
		out[at+SHIN]=stretched(ds*rs,j[b+4],1.0 if binding else shin.length()/lengths[l+3])
		out[at+BOOT]=feet[s]
	return out

static func stretched(b:Basis,at:Vector3,k:float) -> Transform3D:
	b.y*=k
	return Transform3D(b,at)

# Reads the joints back from the pieces model.gd (or the replay, or the
# close-up between two ticks) has just placed.
func follow():
	var r:Dictionary=model.rig
	var j:=[]
	j.resize(15)
	var spine:Transform3D=r.body.transform
	j[0]=spine.origin
	j[1]=spine.origin+spine.basis.y
	j[2]=model.face_pivot.position
	var feet:=[]
	for s in 2:
		var k:=str(s)
		var b:=3+6*s
		var arm:Transform3D=r["arm"+k].transform
		var leg:Transform3D=r["leg"+k].transform
		j[b+1]=arm.origin
		j[b]=arm.origin+arm.basis.y
		j[b+2]=r["glove"+k].position
		j[b+4]=leg.origin
		j[b+3]=leg.origin+leg.basis.y
		j[b+5]=r["shin"+k].position
		feet.append(r["boot"+k].transform)
	var over:=Quaternion((rest[1]-rest[0] as Vector3).normalized(),Vector3.UP)
	set_poses(bones_for(j,r.hip.basis.orthonormalized()*Basis(over),spine.basis.orthonormalized()*Basis(over),model.face_pivot.transform,feet))

func feel(delta:float):
	if face_mesh.mesh==null: return
	blink-=delta
	var shut:=0.0
	if blink<0.0:
		shut=sin(PI*clampf(-blink/0.15,0,1))
		if blink<-0.15: blink=randf_range(1.6,4.2)
	for i in 4:
		mood[i]=lerpf(mood[i],goal[i],1.0-exp(-delta*(26.0 if goal[i]>mood[i] else 9.0)))
		face_mesh.set_blend_shape_value(i,mood[i])
	face_mesh.set_blend_shape_value(4,shut*(1.0-mood[2]))

func _process(delta:float):
	if still or model==null or not is_visible_in_tree(): return
	follow()
	feel(delta)
