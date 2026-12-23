extends Node3D
# The places a boxing match can happen. Each one is four sides around the same
# ring, one static batch per side with the colour in the vertices, so a venue
# costs about four draw calls whatever is in it. Only the far sides are drawn.
# Bare knuckle fights stay in the alley, see street.gd.
const NAMES := ["WARD NINE GYM","PIER 14","THE FOUNDRY","NORTH HALL","STATION EAST","CIVIC ARENA","THE ROOFTOP","THE GOLD ROOM","THE BACKYARD"]
const LINES := [
	"Where everybody starts. Brick, sweat and one working heater.",
	"Dock boards, cargo cranes and cold air coming off the water.",
	"Night shift stops the line to watch. The furnace never stops.",
	"Velvet curtains, old wood and a balcony full of critics.",
	"The last train is late. The fight is not.",
	"Eighteen thousand seats, two big screens and one belt.",
	"Forty floors up. The whole city can see you.",
	"Gold on everything. Bring money or leave with some.",
	"Somebody built a ring behind the house. The whole block is here."]
enum {GYM,PIER,FOUNDRY,HALL,STATION,CIVIC,ROOF,GOLD,YARD}
# canvas base, canvas ink, ropes (bottom to top), posts blue, posts red,
# key light, rim light, fill light, ambient, sky
const LOOKS := [
	[["46505c","d9c9a0"],["2d2f36","a69782","b6a994","ad3524"],"14394a","541910","ffe7c4","9fd0ff","ffb070","a8b4cf","0a0b10"],
	[["31475a","cfe3ea"],["e8e4d6","2f7f9c","e8e4d6","2f7f9c"],"0f4a63","7a2c1a","dfeaff","6fc4ff","ffa65c","86a3d6","070d1c"],
	[["41444a","dcae6c"],["302e2e","a69782","b6a994","ad3524"],"14394a","541910","ffe1bc","85d4ff","ff8052","98abd2","07080c"],
	[["59303a","e9d3a1"],["7d1f2b","e6d5b0","7d1f2b","e6d5b0"],"2a2342","6b1420","ffe3b3","ffc27a","ff7a5a","b59a9a","0b0607"],
	[["3d5552","f1efe2"],["f0ede0","1d6d62","f0ede0","1d6d62"],"0e4a44","8c3a12","f1fff4","8ff0dc","ffcf80","9fc3bd","060a0b"],
	[["24449a","f4f6ff"],["f4f6ff","d3262b","f4f6ff","2456d6"],"1a48c8","c01f2a","ffffff","9cc8ff","ff9f8a","9fb4ee","04060f"],
	[["3b2f63","ff8fd0"],["ff4fa8","35d7ff","ff4fa8","35d7ff"],"1c2f7a","7a1b6b","ffd9ee","59d6ff","ff5fa8","8a86dc","0a0920"],
	[["191512","f2c45a"],["f2c45a","17130f","f2c45a","17130f"],"b98a2c","b98a2c","fff0cc","ffcf70","ff9d5c","c8aa86","090705"],
	[["7a6f58","2f4a34"],["e8e4d6","a63b22","e8e4d6","a63b22"],"24513a","8a2f1c","ffe6bd","ffb36a","8fb7ff","b3a7b8","1b1a33"]]
const Fans=preload("fans.gd")
const DROP:=0.86     # the ring stands on a platform this high
# Triangles waiting to become a mesh.
class Pile:
	var at:=PackedVector3Array()
	var ink:=PackedColorArray()
	func node(mat:Material) -> MeshInstance3D:
		var out:=MeshInstance3D.new()
		if not at.is_empty():
			var data:=[]
			data.resize(Mesh.ARRAY_MAX)
			data[Mesh.ARRAY_VERTEX]=at
			data[Mesh.ARRAY_COLOR]=ink
			out.mesh=ArrayMesh.new()
			out.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		out.material_override=mat
		return out
var id:=-1
var sides:=[]
var haze:=[]         # soft light around them, off on the light setting
var batch:Pile
var glow:Pile
var soft:Pile
var fans:Fans
var rng:=RandomNumberGenerator.new()
var corners:=PackedVector3Array()   # one box, only the faces the ring can see
var tones:=PackedFloat32Array()
var kept:={}                        # venues already built, newest last
static var paint:ShaderMaterial
static var light:ShaderMaterial
static var turf:ShaderMaterial

func _init():
	for quad3 in [[Vector3(-1,-1,1),Vector3(-1,1,1),Vector3(1,1,1),Vector3(1,-1,1)],[Vector3(-1,-1,-1),Vector3(-1,1,-1),Vector3(-1,1,1),Vector3(-1,-1,1)],
		[Vector3(1,-1,1),Vector3(1,1,1),Vector3(1,1,-1),Vector3(1,-1,-1)],[Vector3(-1,1,1),Vector3(-1,1,-1),Vector3(1,1,-1),Vector3(1,1,1)]]:
		var face:float={0:1.0,1:0.72,2:0.72,3:1.12}[tones.size()/6]
		for i in [0,1,2,0,2,3]:
			var v:Vector3=quad3[i]*0.5
			corners.append(v)
			tones.append(face*(0.8+0.2*(v.y+0.5)))

func build(which:int,wear:Texture2D):
	if id==which: return
	for s in sides: s.visible=false
	id=which
	if kept.has(which):
		var all:Array=kept[which]
		kept.erase(which)
		kept[which]=all
		sides=all[0]
		haze=all[1]
		return
	while kept.size()>=3:
		var oldest=kept.keys()[0]
		for s in kept[oldest][0]: s.queue_free()
		kept.erase(oldest)
	sides=[]
	haze=[]
	kept[which]=[sides,haze]
	if not paint:
		paint=ShaderMaterial.new()
		paint.shader=preload("venue.gdshader")
		light=ShaderMaterial.new()
		light.shader=preload("glow.gdshader")
	paint.set_shader_parameter("wear",wear)
	for side in 4:
		var node:=Node3D.new()
		node.rotation.y=side*PI/2
		node.position.y=-DROP
		add_child(node)
		sides.append(node)
		batch=Pile.new()
		glow=Pile.new()
		soft=Pile.new()
		fans=Fans.new()
		rng.seed=which*97+side*13+5
		match which:
			GYM: gym(side,node)
			PIER: pier(side,node)
			FOUNDRY: foundry(side,node)
			HALL: hall(side,node)
			STATION: station(side,node)
			CIVIC: civic(side,node)
			ROOF: roof(side,node)
			GOLD: gold_room(side,node)
			YARD: yard(side,node)
		ringside(side,LOOKS[which][4])
		if which not in [PIER,ROOF,YARD]: rig(LOOKS[which][4],LOOKS[which][5])
		node.add_child(batch.node(paint))
		node.add_child(fans.node())
		node.add_child(glow.node(light))
		haze.append(soft.node(light))
		node.add_child(haze[side])

func cull(cam:Camera3D,on:bool):
	for s in sides: s.visible=on and s.to_local(cam.position).z> -5.4

# ---- Building blocks --------------------------------------------------------

# top shades the upper corners, so a flat box still catches the light.
func box(x:float,y:float,z:float,w:float,h:float,d:float,c,lift:=1.0):
	var color:=Color(c) if c is String else c as Color
	var at:=Vector3(x,y,z)
	var by:=Vector3(w,h,d)
	for i in corners.size():
		var shade:=tones[i]*lift
		batch.ink.append(Color(color.r*shade,color.g*shade,color.b*shade))
		batch.at.append(at+corners[i]*by)

func quad(st:Pile,a:Vector3,b:Vector3,c:Vector3,d:Vector3,ca:Color,cb:Color,cc:Color,cd:Color):
	st.at.append_array([a,b,c,a,c,d])
	st.ink.append_array([ca,cb,cc,ca,cc,cd])

# Upright rectangle facing the ring, one colour at the bottom and one on top.
func sheet(x:float,y:float,z:float,w:float,h:float,low,high):
	var a:=Color(low)
	var b:=Color(high)
	quad(batch,Vector3(x-w/2,y-h/2,z),Vector3(x-w/2,y+h/2,z),Vector3(x+w/2,y+h/2,z),Vector3(x+w/2,y-h/2,z),a,b,b,a)

# Something that is lit: a tube, a window, a screen.
func lit(x:float,y:float,z:float,w:float,h:float,c,power:=1.0):
	var k:=Color(c)*power
	k.a=1
	quad(glow,Vector3(x-w/2,y-h/2,z),Vector3(x-w/2,y+h/2,z),Vector3(x+w/2,y+h/2,z),Vector3(x+w/2,y-h/2,z),k,k,k,k)

# Soft light around it.
func halo(x:float,y:float,z:float,r:float,c,power:=0.5,squash:=1.0):
	var k:=Color(c)*power
	k.a=1
	for i in 12:
		var a:=TAU*i/12.0
		var b:=TAU*(i+1)/12.0
		for p in [Vector3(x,y,z),Vector3(x+cos(a)*r,y+sin(a)*r*squash,z),Vector3(x+cos(b)*r,y+sin(b)*r*squash,z)]:
			soft.ink.append(k if p==Vector3(x,y,z) else Color(0,0,0,1))
			soft.at.append(p)

# A beam falling from a lamp.
func beam(x:float,top:float,bottom:float,z:float,lean:float,wide:float,c,power:=0.2):
	var k:=Color(c)*power
	k.a=1
	var none:=Color(0,0,0,1)
	quad(soft,Vector3(x+lean-wide,bottom,z),Vector3(x-0.09,top,z),Vector3(x,top,z),Vector3(x+lean,bottom,z),none,k*0.4,k,none)
	quad(soft,Vector3(x+lean,bottom,z),Vector3(x,top,z),Vector3(x+0.09,top,z),Vector3(x+lean+wide,bottom,z),none,k,k*0.4,none)

func board(node:Node3D,text:String,x:float,y:float,z:float,px:float,c,outline:=Color(0,0,0,0)):
	var label:=Label3D.new()
	label.text=text
	label.font=preload("ui.gd").display()
	label.font_size=96
	label.pixel_size=px/96.0
	label.modulate=Color(c)
	label.outline_size=0 if outline.a==0 else 18
	label.outline_modulate=outline
	label.shaded=false
	label.double_sided=false
	label.position=Vector3(x,y,z)
	node.add_child(label)

func floor_strip(near:float,far:float,wide:float,low,high):
	# From under the ropes out to the wall.
	var a:=Color(low)
	var b:=Color(high)
	quad(batch,Vector3(-wide,-0.02,-far),Vector3(wide,-0.02,-far),Vector3(near,-0.02,-near),Vector3(-near,-0.02,-near),b,b,a,a)

# Rows of people with the room's light on them. y0 is where the front row's
# shoulders used to be drawn; they stand 0.78 below that.
func people(rows:int,z0:float,y0:float,span:float,step_y:float,rim,dense:=0.6,_body:=""):
	fans.rows(rng,rows,z0,y0-0.78,span,step_y,Color(rim).lerp(Color.WHITE,0.5)*0.62,maxf(dense,0.54))

# What stands between the crowd and the canvas: photographers leaning in, the
# officials' table and a lamp or two. The floor is DROP below the canvas.
func ringside(side:int,rim):
	var light:=Color(rim).lerp(Color.WHITE,0.6)*0.85
	for i in 4:
		var x:float=[-2.75,-1.15,1.3,2.9][i]+rng.randf_range(-0.2,0.2)
		if side%2==0 and i in [1,2]: continue
		fans.add(Vector3(x,-0.62,-4.12),[1,4,9,13,7,12,2,6][i+side%2*4],light,rng.randf(),1.0,rng.randf()<0.5)
		box(x,0.93,-3.98,0.17,0.12,0.12,"0c0d12",1.5)
		box(x,0.93,-3.90,0.09,0.09,0.12,"1c1f29",1.5)
		box(x+0.02,1.02,-3.98,0.08,0.07,0.06,"d6dce6",1.0)
	if side%2==0:
		# Two at the officials' table, with their screens.
		for k in [-0.55,0.55]:
			fans.add(Vector3(k,-0.42,-4.62),[4,3,10,11][int(k>0)+side],light,rng.randf())
			box(k*1.1,0.94,-4.2,0.42,0.27,0.05,"101219",1.3)
			lit(k*1.1,0.94,-4.165,0.38,0.23,["5fc8ff","ffd27a"][int(k>0)],0.35)
		box(0,0.74,-4.25,2.5,0.08,0.7,"3a3f4e",1.5)
		box(0,0.36,-3.93,2.5,0.7,0.05,"141722",1.4)

# Light falling through the haze from the rig over the ring. It sways: the
# alpha of a soft colour says how much.
func rig(c,cool):
	for i in 4:
		var x:float=[-3.3,-1.15,1.15,3.3][i]
		var at:=soft.ink.size()
		beam(x*0.72,6.4,0.35,-3.75,x*0.42,1.05,Color(c).lerp(Color(cool),float(i%2)),0.13)
		for j in range(at,soft.ink.size()):
			if soft.at[j].y<1.0: soft.ink[j].a=0.55
	for y in [5.75,6.15]: box(0,y,-3.9,7.6,0.06,0.06,"3a4058",1.4)
	for i in 14: box(-3.6+i*0.55,5.95,-3.9,0.045,0.4,0.045,"2c3148",1.4)
	for x in [-2.4,-0.8,0.8,2.4]:
		box(x,5.62,-3.88,0.36,0.26,0.3,"14161f",1.4)
		lit(x,5.47,-3.71,0.28,0.09,c,1.0)
		halo(x,5.45,-3.66,0.7,c,0.4)

func rail(z:float,c,post,h:=0.85):
	for i in 21: box(-5.0+i*0.5,h*0.5,z,0.035,h,0.035,post)
	box(0,h,z,10.2,0.06,0.07,c)
	box(0,h*0.55,z,10.2,0.035,0.04,post)

func bricks(z:float,y0:float,y1:float,span:float,c,joint):
	var base:=Color(c)
	box(0,(y0+y1)/2,z-0.05,span*2,y1-y0,0.08,joint)
	var rows:=int((y1-y0)/0.24)
	for r in rows:
		for i in int(span*2/0.62)+1:
			var x:=-span+(i+0.5*(r%2))*0.62
			var tone:=base.lightened(rng.randf_range(0,0.09)).darkened(rng.randf_range(0,0.22))
			sheet(x,y0+(r+0.5)*0.24,z,0.585,0.205,tone.darkened(0.16),tone)

# ---- The venues -------------------------------------------------------------

func gym(side:int,node:Node3D):
	floor_strip(3.4,8.2,9.0,"3a2c22","1a1411")
	for i in 16: box(-7.5+i,-0.012,-5.8,0.03,0.012,4.6,"1c1410")
	bricks(-8.2,0,5.4,8.4,"6d3b2c","2a1b18")
	box(0,0.62,-8.13,16.8,1.25,0.06,"24505a")
	box(0,1.27,-8.11,16.8,0.06,0.06,"d9c9a0")
	if side%2==0:
		# High windows with evening in them.
		for k in [-1,0,1]:
			box(k*4.2,3.55,-8.1,2.9,1.7,0.1,"17191f")
			for i in 5:
				for j in 3: lit(k*4.2-1.12+i*0.56,3.03+j*0.52,-8.03,0.5,0.46,Color("ffb469").lerp(Color("5f86c9"),j*0.42+rng.randf()*0.12),0.62)
			halo(k*4.2,3.5,-7.9,2.4,"ffb469",0.13)
	else:
		# Mirrors, belts on the wall and the name of the place.
		for k in [-1,1]:
			sheet(k*5.0,1.95,-8.08,3.2,2.3,"31475a","6d8797")
			for i in 4: sheet(k*5.0-1.1+i*0.75,1.95,-8.07,0.12,2.28,"4d6778","8aa4b2")
		box(0,3.7,-8.1,5.0,1.25,0.08,"16181f")
		board(node,"WARD NINE",0,3.78,-8.03,0.82,"ffd27a",Color("5a2a10"))
		lit(0,3.17,-8.02,4.6,0.035,"ffae4a",1.0)
		for i in 5:
			box(-1.6+i*0.8,2.35,-8.09,0.56,0.78,0.05,["a83a26","d9c9a0","2c5e73","d8a13e","6d2433"][i])
			box(-1.6+i*0.8,2.42,-8.05,0.26,0.36,0.03,"14151b")
	# Heavy bags, a speed bag rack, benches, a ladder.
	for k in [-2.6,-1.3,1.3,2.6]:
		var x:float=k*1.9+rng.randf_range(-0.2,0.2)
		box(x,3.3,-6.7,0.03,1.6,0.03,"50525b")
		for r in 6: box(x,1.05+r*0.24,-6.7,0.44-0.05*float(r in [0,5]),0.235,0.44,["7c2118","1b1d25"][int(k>0)],1.0-0.04*r)
		box(x,1.72,-6.7,0.46,0.07,0.46,"c7b38a")
	box(0,4.15,-6.7,13,0.14,0.14,"262a33")
	for k in [-1,1]:
		box(k*2.35,0.42,-5.6,2.1,0.09,0.42,"7a5636")
		for m in [-0.9,0.9]: box(k*2.35+m,0.2,-5.6,0.08,0.4,0.36,"23262e")
		box(k*2.6,0.55,-5.6,0.36,0.17,0.24,"b3271f")
		box(k*1.95,0.6,-5.6,0.16,0.27,0.16,"dfe7ee")
	for i in 3:
		box((i-1)*4.6,4.55,-5.4,1.5,0.08,0.3,"14161c")
		lit((i-1)*4.6,4.5,-5.24,1.4,0.05,"fff0cf",1.0)
		beam((i-1)*4.6,4.5,0.2,-5.3,0,1.5,"ffdca0",0.13)
	people(1,-5.0,0.75,4.4,0.3,"d08a4a",1.35,"181b26")

func pier(side:int,node:Node3D):
	floor_strip(3.4,7.6,8.6,"4a3a2c","1d1a1a")
	for i in 22: box(-8.4+i*0.8,-0.012,-5.5,0.035,0.012,4.4,"14100e")
	# Night sky, stars and the far shore.
	sheet(0,5.2,-15,40,7,"13305c","050916")
	sheet(0,1.2,-14.9,40,1.4,"0a1d38","13305c")
	for i in 60: lit(rng.randf_range(-16,16),rng.randf_range(3.2,8.4),-14.8,0.045,0.045,"dfeaff",rng.randf_range(0.3,1.0))
	for i in 34:
		var x:=-16.5+i
		var h:=rng.randf_range(0.5,2.1)
		box(x,1.9+h/2,-14.6,0.95,h,0.2,"0a1426")
		for k in 5:
			if rng.randf()<0.6: lit(x+rng.randf_range(-0.35,0.35),2.0+rng.randf()*(h-0.2),-14.45,0.07,0.07,["ffc46a","8fd3ff","ffe7b0"][k%3],0.9)
	# Water with the lights lying on it.
	sheet(0,0.7,-14.4,40,2.4,"071021","0d2747")
	for i in 70:
		var y:=rng.randf_range(-0.3,1.75)
		lit(rng.randf_range(-13,13),y,-14.3,rng.randf_range(0.2,1.0),0.025,["5fa9d8","ffb86a","9fd2f0"][i%3],0.16+0.12*rng.randf())
	if side==0:
		lit(4.6,6.2,-14.7,0.95,0.95,"eaf3ff",0.0)
		halo(4.6,6.0,-14.6,0.62,"f3f8ff",1.6)
		halo(4.6,6.0,-14.65,3.2,"8fbcff",0.28)
	if side%2==0:
		# Cargo stacks and a crane.
		var paints:=["a0402a","2b6a86","c98a2b","3b6b4a","7b8794"]
		for i in 5:
			for r in (3 if i in [0,4] else 1):
				var tone:Color=Color(paints[(i*2+r+side)%5])
				var x:=-6.4+i*3.2
				if i==2: continue
				box(x,0.62+r*1.22,-8.6,3.0,1.16,1.2,tone)
				for k in 13: box(x-1.38+k*0.23,0.62+r*1.22,-7.98,0.07,1.02,0.05,tone.darkened(0.28))
		for k in [-1,1]: box(k*0.8,3.4,-11.5,0.24,6.8,0.24,"b4532a")
		for i in 7: box(0,0.7+i*0.95,-11.5,1.5,0.1,0.14,"b4532a")
		box(2.2,6.4,-11.5,8.6,0.26,0.3,"b4532a")
		box(5.0,4.9,-11.5,0.05,3.0,0.05,"20232b")
		box(0,3.42,-7.98,4.1,1.15,0.1,"0d2a3c")
		for e in [-1,1]: box(0,3.42+e*0.6,-7.95,4.24,0.05,0.12,"cfe3ea")
		board(node,"PIER 14",0,3.42,-7.88,0.95,"eaf3ff",Color("0a1c2a"))
		halo(0,3.42,-7.85,2.9,"6fc4ff",0.2,0.6)
	else:
		# The boat shed.
		box(0,1.7,-8.9,9.5,3.4,0.3,"1d2b38")
		for i in 24: box(-4.6+i*0.4,1.7,-8.72,0.05,3.4,0.04,"142029")
		box(0,3.5,-8.6,10.2,0.16,1.0,"0e151d")
		for k in [-3,0,3]:
			lit(k,2.35,-8.7,1.3,0.7,"ffc878",0.85)
			box(k,2.35,-8.68,0.05,0.72,0.03,"142029")
			box(k,2.35,-8.68,1.32,0.05,0.03,"142029")
			halo(k,2.3,-8.55,1.9,"ffb35a",0.22)
	# Rope lights over the crowd.
	for s in [-1,1]:
		for i in 15:
			var t:=i/14.0
			var x:float=s*lerpf(0.0,7.4,t)
			var y:=4.7-1.0*sin(PI*t)
			lit(x,y,-6.4,0.09,0.12,"ffdc9a",1.0)
			halo(x,y,-6.35,0.34,"ffb35a",0.3)
	for k in [-4.8,-1.7,1.7,4.8]:
		box(k,0.45,-7.0,0.3,0.9,0.3,"2c211a")
		box(k,0.93,-7.0,0.36,0.08,0.36,"c7b38a")
	rail(-4.7,"6d5a44","2c2620")
	people(2,-5.3,0.8,5.4,0.2,"5fa9d8",0.62)

func foundry(_side:int,_node:Node3D):
	floor_strip(3.4,9.6,9.6,"17191f","0b0c10")
	# Furnace doors glowing behind the line.
	for k in [-1,0,1]:
		box(k*5.0,1.4,-9.4,3.0,2.8,0.4,"1a1517")
		box(k*5.0,1.2,-9.15,2.1,1.9,0.1,"0d0a0b")
		for i in 4: lit(k*5.0,0.55+i*0.44,-9.08,1.7-0.12*i,0.13,Color("ff7a24").lerp(Color("ffd070"),0.2*i),1.0)
		halo(k*5.0,1.2,-8.95,2.7,"ff5a1c",0.34)
		box(k*5.0,2.95,-9.2,3.3,0.2,0.6,"2a2c34")
	for s in [-1,1]:
		box(s*2.5,3.6,-9.0,0.5,7.2,0.5,"15171d")
		for i in 9: box(s*2.5,0.5+i*0.72,-8.72,0.56,0.09,0.06,"3a3d47")
		box(s*7.6,2.0,-8.4,0.9,4.0,0.9,"1a1c23")
		for i in 3: box(s*7.6,0.8+i*1.2,-8.4,1.0,0.12,1.0,"8a5a20")
	box(0,4.7,-8.8,18,0.34,0.3,"1d2028")
	for i in 19: box(-9+i,4.7,-8.62,0.07,0.34,0.03,"50555f")
	box(1.4,4.0,-8.4,0.1,1.2,0.1,"2a2c34")
	box(1.4,3.3,-8.4,0.7,0.45,0.5,"6b4a1c")
	rail(-4.75,"8a5a20","2a2c34",0.9)
	people(4,-5.2,0.8,6.8,0.27,"ffb070",0.58)

func hall(side:int,node:Node3D):
	floor_strip(3.4,8.4,8.8,"4a1d20","1a0a0c")
	box(0,2.9,-8.7,17.5,5.8,0.2,"3d2218")
	# Panelling and pillars.
	for i in 11:
		box(-7.5+i*1.5,0.85,-8.55,1.24,1.35,0.06,"5a3422")
		box(-7.5+i*1.5,0.85,-8.51,0.98,1.08,0.04,"6d4129")
	box(0,1.62,-8.5,17.5,0.1,0.16,"b98a45")
	for k in [-6.6,-3.3,3.3,6.6]:
		box(k,2.9,-8.3,0.5,5.8,0.4,"7a4d2e")
		for i in 3: box(k-0.14+i*0.14,2.9,-8.08,0.045,5.2,0.03,"96653c")
		box(k,5.2,-8.25,0.74,0.24,0.56,"c99a52")
		box(k,0.2,-8.25,0.74,0.4,0.56,"5a3422")
		lit(k,3.1,-8.02,0.13,0.2,"fff0c8",1.0)
		halo(k,3.1,-7.98,1.15,"ffb35a",0.38)
	if side%2==0:
		# Stage curtain.
		for i in 26:
			var x:=-2.9+i*0.232
			sheet(x,2.75,-8.02+0.05*(i%2),0.236,3.9,Color("7d1722").darkened(0.35*(i%2)),Color("b32432").darkened(0.3*(i%2)))
		for i in 11:
			var x:=-2.75+i*0.55
			box(x,4.55-0.1*absf(sin(i*1.57)),-7.9,0.58,0.5,0.12,"931b28")
			box(x,4.27-0.1*absf(sin(i*1.57)),-7.85,0.58,0.05,0.08,"e0b152")
		board(node,"NORTH HALL",0,5.15,-7.85,0.6,"f3cf7c",Color("3d1a10"))
	else:
		for k in [-1.7,0.0,1.7]:
			box(k,3.2,-8.5,1.2,2.4,0.08,"c99a52")
			sheet(k,3.2,-8.44,1.0,2.2,"1b2436","3c4e73")
			box(k,3.0,-8.42,0.26,1.0,0.02,"1a1216")
			box(k,3.66,-8.42,0.2,0.24,0.02,"5a3a2c")
	# The balcony.
	box(0,3.05,-7.2,17,0.16,1.7,"3a2016")
	box(0,3.36,-6.42,17,0.56,0.1,"6d4129")
	for i in 23: box(-7.7+i*0.7,3.36,-6.35,0.34,0.36,0.04,"8a5836")
	box(0,3.67,-6.4,17,0.07,0.18,"d9a957")
	people(1,-7.0,3.95,7.4,0.2,"ffb35a",0.6,"180d10")
	# Chandelier.
	for i in 9:
		var a:=PI*i/8.0
		lit(-1.0*cos(a),5.7-0.24*sin(a),-6.2,0.07,0.15,"fff2cf",1.0)
	halo(0,5.6,-6.15,2.3,"ffca70",0.34)
	rail(-4.75,"d9a957","5a3422",0.8)
	people(2,-5.35,0.78,5.8,0.22,"ff9d5c",0.6,"1a0e12")

func station(side:int,node:Node3D):
	floor_strip(3.4,6.6,8.8,"5a5f60","26292b")
	for i in 30: box(-8.7+i*0.6,-0.014,-5.0,0.02,0.012,3.2,"1f2224")
	box(0,-0.01,-6.35,18,0.02,0.34,"e3b52c")
	# Tiled wall across the tracks.
	box(0,2.6,-9.9,20,5.2,0.1,"8d9a94")
	for r in 14:
		for i in 25:
			var x:=-9.4+(i+0.5*(r%2))*0.78
			var tone:=Color("a9b3a8").darkened(rng.randf()*0.12) if r!=8 else Color("1d6d62")
			sheet(x,0.3+r*0.36,-9.83,0.74,0.325,tone.darkened(0.12),tone)
	# The name, as they do it underground.
	for k in ([0.0] if side%2 else [-5.2,5.2]):
		box(k,3.2,-9.74,4.3,0.95,0.06,"0e4a44")
		box(k,3.2,-9.7,4.1,0.76,0.03,"1d6d62")
		board(node,"STATION EAST",k,3.21,-9.66,0.55,"f4f1e2")
	if side%2==0:
		# A train at the platform.
		box(0,1.75,-8.0,13.4,2.7,1.8,"87939b")
		box(0,0.62,-7.08,13.4,0.34,0.05,"e07a1f")
		box(0,2.98,-7.08,13.4,0.2,0.05,"1d6d62")
		for i in 15: box(-6.5+i*0.93,1.75,-7.085,0.02,2.6,0.03,"616c74")
		for i in 7:
			var x:=-5.7+i*1.9
			if i in [1,3,5]:
				box(x,1.55,-7.06,1.2,2.16,0.04,"8e989f")
				for s in [-1,1]: lit(x+s*0.29,1.95,-7.03,0.42,0.95,"ffdf9c",0.58)
				box(x,1.55,-7.03,0.03,2.1,0.03,"30353a")
			else:
				lit(x,1.98,-7.04,1.36,0.9,"ffdf9c",0.62)
				for p in 3:
					if rng.randf()<0.75: box(x-0.42+p*0.42,1.82,-7.02,0.24,0.5,0.03,"2a2f3c")
		halo(0,1.9,-6.95,6.2,"ffe2a0",0.16,0.35)
	else:
		for k in [-4.6,4.6]:
			lit(k,1.75,-9.7,2.2,1.3,["3a7bd5","d8472f"][int(k>0)],0.55)
			lit(k,1.55,-9.68,1.5,0.12,"ffffff",0.6)
			lit(k,1.95,-9.68,1.1,0.24,"ffffff",0.7)
	for k in [-7.0,-3.5,3.5,7.0]:
		box(k,2.4,-6.0,0.42,4.8,0.42,"1d6d62")
		for i in 8: box(k,0.3+i*0.6,-5.77,0.46,0.04,0.03,"2f8f80")
		box(k,4.6,-6.0,0.8,0.24,0.8,"14504a")
	box(0,4.85,-6.0,18,0.24,0.6,"20302f")
	for i in 5:
		lit(-6.4+i*3.2,4.62,-5.6,2.2,0.08,"f2fff8",1.0)
		halo(-6.4+i*3.2,4.6,-5.55,1.7,"bff5e6",0.26,0.5)
	people(1,-5.3,0.82,6.4,0.2,"8ff0dc",0.66,"121a1f")

func civic(side:int,node:Node3D):
	floor_strip(3.4,5.2,8.8,"0d1430","070a18")
	sheet(0,5.0,-16.2,42,11,"060a1c","02040b")
	# Tier on tier.
	for tier in 3:
		var z:=-6.0-tier*3.2
		var y:=0.75+tier*1.35
		box(0,y-0.62,z+0.75,24,0.44,0.12,"0c1230")
		lit(0,y-0.62,z+0.83,23,0.2,["2f6bff","e8303a","2f6bff"][tier] if side%2==0 else ["e8303a","2f6bff","e8303a"][tier],0.75)
		for i in 8: lit(-10.1+i*2.9,y-0.62,z+0.84,1.1,0.075,"ffffff",0.8)
		people(3,z,y,6.6+tier*2.4,0.27,"8fb4ff",0.5+0.04*tier,"0a0e1c")
	for i in 46: lit(rng.randf_range(-10,10),rng.randf_range(1.2,5.6),-6.4-rng.randf()*7,0.05,0.05,"ffffff",rng.randf_range(0.4,1.0))
	# Screens over the far seats.
	if side%2==0:
		box(0,5.75,-10.6,6.6,2.5,0.3,"11141f")
		lit(0,5.75,-10.4,6.2,2.15,"0f2f8a",0.75)
		for i in 9: lit(-2.9+i*0.72,5.75,-10.39,0.16,2.15,"2a63f0",0.35)
		board(node,"TITLE FIGHT",0,6.0,-10.3,1.05,"ffffff",Color("0a1a4a"))
		board(node,"C I V I C   A R E N A",0,5.15,-10.3,0.42,"ffcf52")
		halo(0,5.7,-10.2,5.4,"3a78ff",0.2,0.6)
	# Truss and beams.
	for y in [6.9,7.3]: box(0,y,-7.4,18,0.07,0.07,"3a4058")
	for i in 30: box(-8.7+i*0.6,7.1,-7.4,0.05,0.44,0.05,"2c3148")
	for i in 7:
		var x:=-6.6+i*2.2
		box(x,6.7,-7.35,0.34,0.3,0.3,"161a28")
		lit(x,6.53,-7.18,0.26,0.1,"ffffff",1.0)
		halo(x,6.5,-7.1,0.8,"bcd3ff",0.6)
		beam(x,6.5,0.6,-7.0-0.02*i,(-x)*0.34+(0.5 if i%2 else -0.5),0.95,["6fa0ff","ffffff","ff7f86"][(i+side)%3],0.2)
	box(0,0.42,-4.55,9.4,0.84,0.1,"0b1026")
	lit(0,0.46,-4.49,9.2,0.5,"1741b8" if side%2 else "a61b26",0.6)
	board(node,"R I N G S I D E       C R 8 V       R I N G S I D E",0,0.46,-4.46,0.34,"ffffff")

func roof(side:int,node:Node3D):
	floor_strip(3.4,6.4,7.4,"2a2540","14122a")
	# Dusk behind the skyline.
	sheet(0,1.0,-21,60,6,"ff7f6a","c04a8c")
	sheet(0,6.5,-21,60,5,"c04a8c","372a78")
	sheet(0,11.5,-21,60,5,"372a78","0d0b2a")
	for i in 40: lit(rng.randf_range(-22,22),rng.randf_range(6.5,13),-20.8,0.06,0.06,"ffffff",rng.randf_range(0.25,0.9))
	for layer in 3:
		var z:=-19.5+layer*3.0
		var tone:Color=[Color("6b3f86"),Color("3d2a66"),Color("1c1740")][layer]
		var x:=-19.0
		while x<19.0:
			var w:=rng.randf_range(1.1,2.5)
			var h:=rng.randf_range(2.0,6.5-layer*0.9)
			var y:=h/2-1.4
			box(x+w/2,y,z,w*0.94,h,0.5,tone.lightened(rng.randf()*0.04))
			if rng.randf()<0.35: box(x+w/2,y+h/2+0.4,z,0.05,0.8,0.05,tone)
			var cols:=int(w/0.26)
			for r in int(h/0.36):
				for c in cols:
					if rng.randf()<0.33+0.06*layer: lit(x+0.14+c*0.26,y-h/2+0.2+r*0.36,z+0.27,0.12,0.17,["ffd78a","ffb45e","9fe3ff","ff9ed2"][rng.randi()%4],0.42+0.2*layer)
			x+=w
	# Roof edge, vents, a water tower and the neon.
	box(0,0.32,-6.3,14.8,0.64,0.24,"3c3560")
	box(0,0.67,-6.3,15,0.08,0.34,"544a80")
	if side%2==0:
		for k in [-1,1]: box(k*2.7,2.0,-7.0,0.09,3.2,0.09,"1a1636")
		box(0,3.0,-7.05,6.4,1.7,0.08,"17132f")
		board(node,"CR8V",0,3.16,-6.95,1.4,"ff5fb4",Color("7a1b5c"))
		lit(0,2.3,-6.96,5.4,0.05,"35d7ff",1.0)
		lit(0,3.76,-6.96,5.9,0.05,"35d7ff",1.0)
		halo(0,3.1,-6.85,3.9,"ff4fa8",0.34,0.6)
	else:
		box(-3.6,3.3,-7.6,1.9,1.7,1.9,"5a3a5c")
		for i in 4: box(-3.6,2.65+i*0.44,-6.62,1.96,0.05,0.04,"2a1f44")
		box(-3.6,4.35,-7.6,1.3,0.4,1.3,"40294c")
		for k in [-1,1]:
			for m in [-1,1]: box(-3.6+k*0.75,1.3,-7.6+m*0.7,0.1,2.5,0.1,"1a1636")
		for i in 3:
			box(2.0+i*1.7,0.75,-7.0,1.3,1.1,0.9,"4a4478")
			for r in 5: box(2.0+i*1.7,0.42+r*0.18,-6.53,1.1,0.06,0.03,"241f48")
	for s in [-1,1]:
		for i in 13:
			var t:=i/12.0
			var x:float=s*7.0*t
			var y:=4.4-0.75*sin(PI*t)
			lit(x,y,-5.9,0.1,0.13,["ff9ed2","ffe08a","8fe9ff"][i%3],1.0)
			halo(x,y,-5.85,0.33,["ff4fa8","ffb35a","35d7ff"][i%3],0.32)
	people(2,-4.9,0.8,5.6,0.2,"ff7fc0",0.62,"14102c")

func gold_room(side:int,node:Node3D):
	floor_strip(3.4,8.4,8.8,"2a1f12","0c0906")
	for i in 9: box(-8+i*2,-0.012,-5.9,0.05,0.012,5.0,"b98a2c")
	box(0,2.9,-8.7,17.6,5.8,0.2,"15100c")
	# Black marble, gold seams.
	for i in 8:
		var x:=-7.35+i*2.1
		box(x,2.6,-8.56,1.96,4.6,0.06,"1e1712")
		vein(x-0.6,0.5,x+0.5,4.6,-8.5)
		box(x+1.05,2.6,-8.5,0.07,5.2,0.08,"d9a33a")
	box(0,5.1,-8.45,17.6,0.16,0.2,"f0c050")
	box(0,0.28,-8.45,17.6,0.12,0.2,"d9a33a")
	if side%2==0:
		lit(0,3.3,-8.4,5.3,0.05,"ffd36a",1.0)
		lit(0,4.75,-8.4,5.3,0.05,"ffd36a",1.0)
		board(node,"THE GOLD ROOM",0,4.02,-8.36,0.98,"ffd980",Color("6b4308"))
		halo(0,4.0,-8.3,4.3,"ffb52e",0.3,0.5)
		for s in [-1,1]:
			# Stacks of chips, tall as a person.
			for c in 3:
				var h:=5+((c*3+side)%4)
				for r in h: box(s*(4.7+c*0.82),0.12+r*0.21,-7.4,0.7,0.19,0.7,["d3262b","e8e4d6","17130f"][(r+c)%3])
	else:
		for k in [-4.4,0.0,4.4]:
			box(k,2.7,-8.36,2.5,2.9,0.08,"d9a33a")
			sheet(k,2.7,-8.3,2.3,2.7,"2a0f12","6d2023")
			# A deco sunburst.
			for i in 9:
				var a:=PI*(i+0.5)/9.0
				var way:=Vector2(-cos(a),sin(a))
				var side2:=way.orthogonal()*0.075
				var foot:=Vector2(k,1.62)+way*0.34
				var tip:=Vector2(k,1.62)+way*(1.05+1.05*sin(a)*float(1-i%2)+0.35*sin(a))
				tip.x=clampf(tip.x,k-1.08,k+1.08)
				tip.y=minf(tip.y,3.95)
				var hot:=Color("ffcb5e")*0.85
				quad(glow,Vector3(foot.x,foot.y,-8.27),Vector3(tip.x-side2.x,tip.y-side2.y,-8.27),Vector3(tip.x+side2.x,tip.y+side2.y,-8.27),Vector3(foot.x,foot.y,-8.27),hot*0.4,hot,hot,hot*0.4)
			lit(k,1.55,-8.27,2.1,0.05,"ffe2a0",0.9)
			halo(k,2.7,-8.2,2.2,"ff9d3a",0.22)
	for k in [-6.3,-2.1,2.1,6.3]:
		# Tiered lights.
		for r in 3:
			for i in 7-r*2:
				var a:=PI*(i+0.5)/(7-r*2)
				lit(k-(0.62-r*0.17)*cos(a),4.55-r*0.24-0.08*sin(a),-6.6,0.055,0.13,"fff2cf",1.0)
		halo(k,4.35,-6.55,1.35,"ffca70",0.42)
	rail(-4.7,"f0c050","8a6420",0.8)
	people(3,-5.3,0.78,6.0,0.24,"ffc45a",0.58,"15100f")

# Evening behind the house. The ground is one painted picture, tex/yard.jpg.
func yard(side:int,node:Node3D):
	if not turf:
		turf=ShaderMaterial.new()
		turf.shader=preload("yard.gdshader")
		turf.set_shader_parameter("ground",Fans.picture("res://tex/yard.jpg"))
	var lawn:=Pile.new()
	quad(lawn,Vector3(-9.4,0,-9.4),Vector3(9.4,0,-9.4),Vector3(3.3,0,-3.3),Vector3(-3.3,0,-3.3),Color.WHITE,Color.WHITE,Color.WHITE,Color.WHITE)
	node.add_child(lawn.node(turf))
	# The last of the sun, then the first stars.
	sheet(0,1.4,-17,46,5.2,"ff9a5c","d9688a")
	sheet(0,6.0,-17,46,4.0,"d9688a","4b4a8c")
	sheet(0,11.0,-17,46,6.0,"4b4a8c","14163a")
	for i in 34: lit(rng.randf_range(-17,17),rng.randf_range(7.4,12.5),-16.8,0.05,0.05,"ffffff",rng.randf_range(0.2,0.8))
	# Trees over the fence, and a pole with its wires.
	for i in 9:
		var x:float=-13.5+i*3.3+rng.randf_range(-0.7,0.7)
		var h:=rng.randf_range(3.4,5.2)
		var tone:=Color("2f4d33").lerp(Color("4a4650"),rng.randf()*0.55)
		box(x,h*0.35,-13.4,0.3,h*0.7,0.3,"2a2028")
		for j in 6: leaves(x+rng.randf_range(-0.9,0.9),h+rng.randf_range(-0.8,0.7),-13.1+j*0.04,rng.randf_range(0.8,1.35),tone.lightened(rng.randf()*0.12))
	var near:float=[-6.9,6.7,6.9,-6.7][side]
	box(near,3.6,-11.0,0.17,7.2,0.17,"33262a")
	for y in [6.4,6.9]:
		box(near,y,-11.0,1.7,0.09,0.1,"33262a")
		box(0,y+0.1,-11.05,46,0.018,0.02,"1f1a26")
	if side==0: house(node)
	else: fence(side)
	match side:
		1: garage(node)
		2: basket()
		3: shed()
	# Bulbs on a cable all the way round.
	for s in [-1,1]:
		box(s*7.3,1.9,-7.3,0.1,3.8,0.1,"4c382c")
		for i in 14:
			var t:=i/13.0
			var x:float=s*7.3*t
			var y:=3.75-0.8*sin(PI*t)
			lit(x,y,-7.2,0.1,0.13,["ffe2a0","ffd07a","fff0cc"][i%3],1.0)
			halo(x,y,-7.15,0.36,"ffb35a",0.3)
	# What people brought along.
	for k in [-1,1]:
		var x:float=k*(4.9+0.5*rng.randf())
		if (side+int(k>0))%2==0:
			box(x,0.27,-6.1,0.85,0.5,0.5,["2f73a8","b03a2a"][side/2],1.0)
			box(x,0.55,-6.1,0.89,0.08,0.54,"e9e6da")
		else:
			for m in [-0.27,0.27]:
				for z in [-6.35,-5.95]: box(x+m,0.25,z,0.04,0.5,0.04,"c9ced6")
			box(x,0.48,-6.15,0.6,0.05,0.46,"3b8f7c")
			box(x,0.82,-6.38,0.6,0.5,0.04,"3b8f7c")
	for i in 16:
		var x:=rng.randf_range(-8.6,8.6)
		for j in 4: tuft(x+rng.randf_range(-0.22,0.22),-7.75+rng.randf()*0.35,rng.randf_range(0.18,0.42))
	people(2,-5.2,0.62,5.4,0.1,"ffb070",0.62)

func leaves(x:float,y:float,z:float,r:float,c:Color):
	var turn:=rng.randf()*TAU
	for i in 9:
		var a:=turn+TAU*i/9.0
		var b:=turn+TAU*(i+1)/9.0
		for p in [Vector2.ZERO,Vector2.from_angle(a)*(0.86+0.14*(i%2)),Vector2.from_angle(b)*(0.86+0.14*((i+1)%2))]:
			batch.at.append(Vector3(x+p.x*r,y+p.y*r*0.8,z))
			batch.ink.append(c.lightened(maxf(0,p.y)*0.16).darkened(maxf(0,-p.y)*0.3))

func tuft(x:float,z:float,h:float):
	var lean:=rng.randf_range(-0.12,0.12)
	for p in [Vector3(x-0.035,0,z),Vector3(x+lean,h,z),Vector3(x+0.035,0,z)]:
		batch.at.append(p)
		batch.ink.append(Color("7d9a4c") if p.y>0 else Color("33502c"))

func fence(side:int):
	for i in 42:
		var x:=-9.2+i*0.445
		var h:=1.95+rng.randf_range(-0.05,0.06)
		if side==3 and i==29: h=1.2
		var tone:=Color("7b5337").darkened(rng.randf()*0.28).lerp(Color("6f6a66"),rng.randf()*0.35)
		sheet(x,h/2,-8.2+0.012*(i%2),0.42,h,tone.darkened(0.42),tone)
		batch.at.append_array([Vector3(x-0.21,h,-8.2),Vector3(x,h+0.12,-8.2),Vector3(x+0.21,h,-8.2)])
		batch.ink.append_array([tone,tone.lightened(0.08),tone])
	for y in [0.5,1.55]: box(0,y,-8.15,18.8,0.1,0.05,"5a3c29")

# The back of the house: boards, kitchen light, a porch with people on it.
func house(node:Node3D):
	var wide:=5.6
	for r in 17:
		var tone:=Color("9db3b0").darkened(rng.randf()*0.07)
		sheet(0,0.35+r*0.24,-8.8,wide*2,0.225,tone.darkened(0.22),tone)
	box(0,2.3,-8.9,wide*2,4.3,0.1,"4d5d60")
	for s in [-1,1]:
		var a:=Color("5a3a3c")
		quad(batch,Vector3(s*(wide+0.6),4.2,-8.6),Vector3(0,6.3,-8.6),Vector3(0,6.05,-8.6),Vector3(s*(wide+0.6),3.95,-8.6),a.lightened(0.2),a.lightened(0.2),a,a)
		batch.at.append_array([Vector3(s*wide,4.15,-8.75),Vector3(0,6.05,-8.75),Vector3(0,4.15,-8.75)])
		for i in 3: batch.ink.append(Color("8aa09e"))
		fence_piece(s)
	for k in [-3.7,3.5]:
		box(k,2.35,-8.72,1.9,1.35,0.08,"eee9da")
		lit(k,2.35,-8.66,1.7,1.15,"ffc873",0.3)
		box(k,2.35,-8.64,0.06,1.2,0.03,"eee9da")
		box(k,2.35,-8.64,1.75,0.06,0.03,"eee9da")
		halo(k,2.3,-8.55,2.1,"ffb35a",0.12)
	lit(0,5.0,-8.7,0.62,0.62,"ffcf8a",0.32)
	box(0,1.55,-8.72,1.2,2.4,0.08,"eee9da")
	lit(0,1.6,-8.66,1.0,2.15,"ffcf8a",0.32)
	box(0.0,0.75,-8.64,1.0,0.45,0.03,"8d5a3a")
	box(0,3.05,-8.4,2.2,0.12,0.9,"5a3a3c")
	halo(0,2.75,-8.3,1.2,"ffd68a",0.5)
	# Porch and steps.
	box(0,0.2,-8.3,6.6,0.4,0.9,"8a5f42",1.1)
	for i in 14: box(-3.2+i*0.49,0.2,-7.84,0.03,0.4,0.02,"4c3123")
	box(0,0.12,-7.7,1.8,0.24,0.4,"7a5238",1.1)
	for i in 5: fans.add(Vector3([-2.9,-2.2,-1.35,1.4,2.5][i],-0.36,-8.1),[2,9,5,13,7][i],Color("ffd9a6")*0.8,rng.randf())
	board(node,"NO PARKING  /  FIGHT NIGHT",0,3.62,-8.7,0.32,"3a2a24")

func fence_piece(s:int):
	for i in 9:
		var x:=s*(5.9+i*0.42)
		var tone:=Color("7b5337").darkened(rng.randf()*0.28)
		sheet(x,0.98,-8.2,0.4,1.95,tone.darkened(0.42),tone)

func garage(node:Node3D):
	for r in 12:
		var tone:=Color("b99a78").darkened(rng.randf()*0.06)
		sheet(1.2,0.14+r*0.26,-8.05,5.2,0.245,tone.darkened(0.2),tone)
	box(1.2,3.2,-8.0,5.7,0.2,0.5,"4a3034")
	for r in 5:
		box(1.2,0.32+r*0.5,-7.97,3.9,0.47,0.05,"d8d2c2",0.92)
		for i in 4: box(-0.26+i*0.97,0.32+r*0.5,-7.94,0.8,0.3,0.02,"c4bdab",0.95)
	board(node,"WARD NINE",1.2,1.7,-7.9,0.82,"2f6d8c",Color("e9e6da"))
	lit(1.2,2.92,-7.7,0.3,0.12,"fff0cc",1.0)
	halo(1.2,2.85,-7.6,1.4,"ffd68a",0.45)

func basket():
	box(0,2.1,-7.9,0.12,4.2,0.12,"5b606c")
	box(0,3.95,-7.7,1.75,1.1,0.05,"e9e6da")
	for e in [-1,1]:
		box(e*0.3,3.8,-7.66,0.04,0.42,0.02,"b03a2a")
		box(0,3.8+e*0.2,-7.66,0.62,0.04,0.02,"b03a2a")
	for i in 8:
		var a:=PI*i/7.0
		box(-0.24*cos(a),3.5,-7.5+0.2*sin(a),0.09,0.035,0.06,"e0632a")
		box(-0.2*cos(a),3.3,-7.5+0.16*sin(a),0.015,0.36,0.015,"e9e6da")

# A shed, and the grill going in front of it.
func shed():
	for i in 11: sheet(-3.7+i*0.3,1.2,-7.95,0.285,2.4,Color("3d5b4a").darkened(0.3+0.05*(i%2)),Color("55785f").darkened(0.05*(i%2)))
	box(-2.2,2.5,-7.8,3.7,0.16,0.7,"3a2a2c")
	box(-2.2,1.0,-7.92,0.95,1.95,0.04,"2c4236")
	for x in [2.6,3.3]: box(x,0.4,-6.9,0.05,0.8,0.05,"17181d")
	box(2.95,0.92,-6.9,1.05,0.34,0.5,"1c1e25",1.2)
	lit(2.95,1.02,-6.62,0.86,0.08,"ff7a2c",1.0)
	halo(2.95,1.1,-6.55,0.95,"ff5a1c",0.42)
	fans.add(Vector3(3.9,-0.62,-6.9),3,Color("ffc890")*0.85,0.3)

func vein(x0:float,y0:float,x1:float,y1:float,z:float):
	# One vein through the marble.
	var c:=Color("6b4c1a")
	var at:=Vector2(x0,y0)
	for i in 6:
		var to:=Vector2(lerpf(x0,x1,(i+1)/6.0)+rng.randf_range(-0.25,0.25),lerpf(y0,y1,(i+1)/6.0))
		var n:=(to-at).orthogonal().normalized()*0.013
		quad(batch,Vector3(at.x-n.x,at.y-n.y,z),Vector3(to.x-n.x,to.y-n.y,z),Vector3(to.x+n.x,to.y+n.y,z),Vector3(at.x+n.x,at.y+n.y,z),c,c,c,c)
		at=to
