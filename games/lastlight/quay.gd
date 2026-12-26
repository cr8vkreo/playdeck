extends Node3D
const Rules = preload("rules.gd")
var v := PackedVector3Array()
var c := PackedColorArray()
var idx := PackedInt32Array()
var rng := RandomNumberGenerator.new()
var figures: Array = []
const GOLD := Color("ffcb76")
const DARK := Color("101426")
const IRON := Color("1b2333")

func plane(a: Vector3,b: Vector3,d: Vector3,e: Vector3,col: Color):
	var i := v.size()
	v.append_array(PackedVector3Array([a,b,d,e]))
	c.append_array(PackedColorArray([col,col,col,col]))
	idx.append_array(PackedInt32Array([i,i+1,i+2,i,i+2,i+3]))

func panel(x: float,y: float,z: float,w: float,h: float,col: Color):
	plane(Vector3(x-w/2,y-h/2,z),Vector3(x+w/2,y-h/2,z),Vector3(x+w/2,y+h/2,z),Vector3(x-w/2,y+h/2,z),col)

func box(x: float,y: float,z: float,w: float,h: float,d: float,col: Color):
	var u := Vector3(w*0.5,0,0)
	var b := Vector3(0,h*0.5,0)
	var a := Vector3(x,y,z+d*0.5)
	var r := a-Vector3(0,0,d)
	plane(a-u-b,a+u-b,a+u+b,a-u+b,col)
	plane(a+u-b,r+u-b,r+u+b,a+u+b,col.darkened(0.32))
	plane(a-u-b,r-u-b,r-u+b,a-u+b,col.darkened(0.14))
	plane(a-u+b,a+u+b,r+u+b,r-u+b,col.lerp(Color("ffa36c"),0.27))
	plane(a-u-b,a+u-b,r+u-b,r-u-b,col.darkened(0.48))

func wire(a: Vector3,b: Vector3,sag: float,w: float,col: Color):
	var p := a
	for j in range(1,17):
		var t := j/16.0
		var q := a.lerp(b,t)-Vector3.UP*sin(t*PI)*sag
		plane(p,q,q+Vector3.UP*w,p+Vector3.UP*w,col)
		p = q

func commit(parent: Node3D):
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=v
	data[Mesh.ARRAY_COLOR]=c
	data[Mesh.ARRAY_INDEX]=idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var inst := MeshInstance3D.new()
	inst.mesh = mesh
	inst.material_override = mat
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(inst)
	v = PackedVector3Array()
	c = PackedColorArray()
	idx = PackedInt32Array()

func sign_text(word: String,x: float,y: float,z: float,size: float,tint: Color):
	var label := Label3D.new()
	label.text = word
	label.position=Vector3(x,y,z)
	label.modulate=tint
	label.font_size=80
	label.pixel_size=size/80
	label.outline_size=0
	label.double_sided=false
	add_child(label)

func tower(x: float,roof: float,no: int):
	var tone: Color = [Color("4c444c"), Color("945044"), Color("365264")][no]
	box(x,roof/2,-4.2,16.9,roof,8.0,tone)
	for k in 28:
		panel(x+rng.randf_range(-8,8),roof*0.5,-0.18,rng.randf_range(0.02,0.33),roof,tone.darkened(0.065))
	for r in 3:
		var y := Rules.point(no*3+r*9).y
		box(x,y-1.95,0.05,17.15,0.34,1.25,tone.darkened(0.46))
		panel(x,y-1.79,0.69,17.15,0.07,Color("c38464"))
		for j in 3:
			var xx := x+(j-1)*5.35
			var wall := tone.darkened(0.52)
			box(xx,y,0,4.32,3.48,0.45,wall)
			panel(xx,y,0.24,4.02,3.18,Color("141827"))
			panel(xx,y-0.03,0.27,3.78,2.88,[Color("473642"),Color("283549"),Color("38424e"),Color("5c3f41")][rng.randi()%4])
			panel(xx,y+1.19,0.31,3.78,0.47,Color("1c2032"))
			panel(xx+1.38,y,0.32,0.09,2.86,DARK)
			panel(xx-1.28,y,0.32,0.09,2.86,DARK)
			if rng.randf() < 0.58:
				panel(xx-1.60,y,0.34,0.46,2.8,Color("bc7055") if no!=2 else Color("638596"))
				for i in 5: panel(xx-1.6,y+0.07*i+0.8,0.35,0.44,0.028,wall)
			if rng.randf()<0.6: panel(xx+0.5,y+1.03,0.4,1.3,0.065,GOLD)
			for i in 3: panel(xx,y+1.46-i*0.12,0.41,4.0,0.048,wall)
			box(xx,y-1.58,0.55,4.34,0.22,1.2,IRON)
			panel(xx,y-1.48,1.16,4.3,0.05,Color("eb9160"))
			if j!=1:
				box(xx+signf(j-1)*2.33,y,0,0.23,3.9,1.08,tone.darkened(0.27))
	for j in [-1,1]:
		box(x+j*8.13,roof*0.5,0.04,0.49,roof,1.48,tone.darkened(0.25))
		panel(x+j*8.13,roof*0.54,0.8,0.07,roof*0.92,[Color("ff6738"),Color("ffbc69"),Color("54e4ed")][no])
		for r in 12:
			panel(x+j*8.13,r*1.77,0.82,0.52,0.085,IRON)
	for j in 5:
		var xx := x-6.5+3.2*j
		panel(xx,2.05,0.25,2.43,3.0,IRON)
		for k in 7: panel(xx,2.3+k*0.14,0.28,2.3,0.035,tone)
		box(xx,3.56,0.35,1.1,0.11,0.5,GOLD)
	box(x,roof,-3,17.64,0.59,8.35,IRON)
	panel(x,roof+0.25,1.21,17.6,0.075,GOLD)
	for j in 4: box(x-7.7+j*5,roof+0.85,-0.75,0.12,1.75,0.21,DARK)
	panel(x,roof+1.59,-0.67,15.2,0.09,DARK)
	if no==1:
		box(x,roof+1.65,-1,12.7,2.27,1.1,Color("462b38"))
		sign_text("H O T E L     V E S P E R",x,roof+1.7,-0.34,1.03,Color("ffbd80"))
		for j in [-1,1]: panel(x,roof+1.65+j*0.94,-0.4,12.58,0.08,Color("ff8151"))
	elif no==0:
		for j in [0,1]:
			var xx: float = x-3.7+j*7
			box(xx,roof+2.7,-3,0.24,6.5,0.45,IRON)
			for k in 4: panel(xx,roof+3.6+k*0.51,-2.6,2.4-k*0.43,0.085,DARK)
			panel(xx,roof+6.04,-2.65,0.19,0.17,Color("ff4638"))
		box(x,roof+1,-2,9,1.58,0.83,IRON)
		sign_text("R E L A Y    /    0 3",x,roof+1,-1.48,0.88,GOLD)
	else:
		box(x+2,roof+1.26,-2,7.5,2.0,1.7,IRON)
		sign_text("D O C K S",x+2,roof+1.28,-1.02,1.22,Color("81f4ff"))
		box(x-4.7,roof+2.4,-4,2.86,2.62,3,Color("27303f"))
		for k in 3: panel(x-4.7,roof+1.5+k*0.95,-2.4,3.0,0.1,DARK)
		for j in [-1,1]: box(x-4.7+j,roof+0.64,-4,0.16,1.5,0.18,DARK)
	for j in [-1,1]:
		box(x+j*9.01,roof/2-1,-3.2,1.11,roof-2,4.1,IRON)
		for k in 14: panel(x+j*9.01,k*1.35,-1.09,0.93,0.08,Color("5b5863"))

func _ready():
	rng.seed=723
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky=Sky.new()
	var sky := ShaderMaterial.new()
	sky.shader = preload("dusk.gdshader")
	env.sky.sky_material=sky
	env.sky.radiance_size=Sky.RADIANCE_SIZE_32
	var world:= WorldEnvironment.new()
	world.environment=env
	add_child(world)
	for layer in 3:
		var z := -120.0+43*layer
		for j in 42:
			var x := (j-21)*9.0+rng.randf_range(-3,3)
			var h := rng.randf_range(15,49)-layer*6.5
			if absf(x/(56-z)-0.31)<0.1: h*=0.68
			var hue: Color=[Color("af6260"),Color("734355"),Color("422f45")][layer]
			box(x,h/2,z,9.6,h,5,hue)
			box(x+1,h,z,4,2.3,4,hue)
			if j%3 == 0: panel(x,h+2,z,0.15,6,hue)
			for k in int(h*0.56):
				panel(x+rng.randf_range(-3.4,3.4),rng.randf_range(2,h),z+2.6,0.76,0.30,hue.lerp(GOLD,0.49))
	for i in 3: tower((i-1)*19.0,Rules.point(i*3).y+2.35,i)
	for s in [-1,1]:
		for j in 4:
			var x: float = s*(30.0+j*9)
			box(x,9,-6,8,24,7,IRON)
			for k in 9: panel(x,3+k*2,-2.4,6,0.63,Color("50404e"))
		for k in 3:
			wire(Vector3(s*40,27+k*0.47,10),Vector3(s*7,23.12+k*0.2,0),1.7+k*0.6,0.061,DARK)
		for j in 14: box(s*2.25+j*s*5,1.22,3.5,0.27,2.45,0.42,DARK)
	box(0,0.6,1.35,107,1.2,4.1,IRON)
	panel(0,1.13,3.54,87,0.21,Color("655160"))
	for j in 14:
		box(j*5.0-32.5,1.69,3.42,0.43,1.3,0.72,DARK)
		panel(j*5.0-32.5,2.2,3.83,0.31,0.14,GOLD)
	commit(self)
	var lake := MeshInstance3D.new()
	var plane_mesh:=PlaneMesh.new()
	plane_mesh.size=Vector2(280,74)
	lake.mesh=plane_mesh
	var water:=ShaderMaterial.new()
	water.shader=preload("canal.gdshader")
	lake.material_override=water
	lake.position=Vector3(0,0,33)
	add_child(lake)
	for i in 2:
		var actor:=Node3D.new()
		add_child(actor)
		box(0,-0.65,0,0.82,1.41,0.57,DARK)
		box(0,-0.03,0,1.14,0.67,0.62,Color("090f1d"))
		box(0,0.48,0,0.57,0.57,0.56,DARK)
		box(0,0.70,0,0.64,0.21,0.64,Color("242b35"))
		box(0,0.48,0.31,0.42,0.13,0.02,Color("a35a43"))
		box(0,0.16,0.37,0.24,0.26,0.92,Color("060c15"))
		box(0,0.32,0.36,0.17,0.15,0.62,IRON)
		panel(0,0.33,0.72,0.09,0.09,GOLD)
		commit(actor)
		figures.append(actor)
		actor.visible=false

func show_targets(view: Dictionary, t: float):
	for i in 2:
		var actor: Node3D=figures[i]
		var slot:=int(view.get("foe" if i==0 else "echo",-1))
		actor.visible=slot>=0
		if slot>=0:
			var pt:=Rules.point(slot)
			actor.position=Vector3(pt.x+0.06*sin(t*2.8) if i==0 else pt.x,pt.y,0.81)
