extends Node3D
# One static batch per facade. Only the far sides are drawn.
var facades:=[]
var batch:SurfaceTool
var cube:=BoxMesh.new()
var vertices:=PackedVector3Array()
var order:=PackedInt32Array()

func slash(a:Vector2,b:Vector2,w:float,c:String,z:float):
	var axis:=b-a
	var n:=axis.orthogonal().normalized()*w
	var q:=Vector2(0.013,0.006)
	batch.set_color(Color(c))
	for v in [a-n,b-q,b+q,a-n,b+q,a+n]:
		batch.add_vertex(Vector3(v.x,v.y,z))

func paint(x:float,y:float,seed_id:int):
	var rng:=RandomNumberGenerator.new()
	rng.seed=seed_id
	var hue:="b32a23" if seed_id%2 else "928671"
	for j in 32:
		var origin:=Vector2(x+rng.randf_range(-0.9,0.8),y+rng.randf_range(-0.26,0.4))
		slash(origin,origin+Vector2(0.36,0.19),rng.randf_range(0.016,0.066),"16141b",-6.748)
	# Three ragged strokes and a sprayed crown.
	for i in [-1,0,1]:
		var a:=Vector2(x+i*0.32,y-.53)
		slash(a+Vector2(.35,.96),a,.148,hue,-6.742)
		slash(a+Vector2(.26,.85),a-Vector2(.14,.19),.039,hue,-6.739)
		slash(a+Vector2(.14,.33),a-Vector2(0,.25),.017,hue,-6.738)
	var prev:=Vector2(x-.72,y+.42)
	for q in [Vector2(-.85,.87),Vector2(-.59,.71),Vector2(-.42,1.04),Vector2(-.32,.73),Vector2(.06,.88),Vector2(-.18,.54),Vector2(-.78,.44)]:
		slash(prev,Vector2(x,y)+q,.046,"d4c6a8",-6.73)
		prev=Vector2(x,y)+q

func crowd(side:int):
	var rng:=RandomNumberGenerator.new()
	rng.seed=991+side
	for i in 13:
		var x:float=(i-6)*.69+rng.randf_range(-.045,.045)
		var z:float=rng.randf_range(-4.73,-4.32)
		var h:float=rng.randf_range(1.48,1.8)
		var edge:="b84f26" if absf(x)>2.1 else "227493"
		var base:="10121b" if i%3 else "1c1923"
		var y:=h-0.33
		for k in [-1,1]:
			box(x+k*.105,.42,z,.15,.81,.2,"0b0e16")
			box(x+k*.105,.057,z+.05,.16,.098,.28,base)
			box(x+k*.202,y-.235,z,.114,.46,.19,base)
		box(x,(y+.62)*.5,z,.394,y-.56,.265,base)
		box(x,y+.035,z,.316,.114,.229,base)
		box(x,y+.178,z,.219,.235,.217,"19151a")
		box(x,y+.298,z,.239,.074,.236,base)
		box(x-.112,y+.264,z+.116,.016,.099,.014,edge)
		box(x-.2,y-.022,z+.105,.103,.018,.02,edge)
		if i%4==0:
			box(x+.167,y+.026,z+.213,.112,.32,.12,base)
			box(x+.166,y+.17,z+.29,.073,.132,.014,"121622")
			box(x+.166,y+.21,z+.303,.028,.028,.016,"c9e7ff")
	# Portable steel barrier on the spectator side of the painted line.
	for i in 28:
		box(-4.89+i*.36,.405,-4.06,.024,.81,.024,"252731")
	box(0,.81,-4.06,10,.042,.05,"44404a")
	box(0,.72,-4.06,10,.118,.034,"221f27")
	for i in 25:
		box(-4.75+.4*i,.72,-4.039,.19,.114,.016,"86502d")


func box(x,y,z,w,h,d,c):
	batch.set_color(Color(c))
	var tx:=Transform3D(Basis.from_scale(Vector3(w,h,d)),Vector3(x,y,z))
	if order.is_empty():
		var data=cube.get_mesh_arrays()
		order=data[Mesh.ARRAY_INDEX]
		vertices=data[Mesh.ARRAY_VERTEX]
	for idx in order: batch.add_vertex(tx*vertices[idx])

func build(wear):
	var road:=MeshInstance3D.new()
	road.mesh=PlaneMesh.new()
	road.mesh.size=Vector2(26,26)
	var tar:=ShaderMaterial.new()
	tar.shader=preload("asphalt.gdshader")
	tar.set_shader_parameter("wear",wear)
	road.material_override=tar
	add_child(road)
	var mat:=ShaderMaterial.new()
	mat.shader=preload("alley.gdshader")
	mat.set_shader_parameter("wear",wear)
	for side in 4:
		var wall:=MeshInstance3D.new()
		wall.rotation.y=side*PI/2
		add_child(wall)
		facades.append(wall)
		batch=SurfaceTool.new()
		batch.begin(Mesh.PRIMITIVE_TRIANGLES)
		box(0,3,-7.2,14.4,7,.25,"241f27")
		for j in 34:
			box(0,.13*j,-7.06,14.3,.009,.02,"15151e")
			for i in 28: box(-7+.51*i+.25*(j%2),.13*j+.065,-7.06,.009,.13,.02,"14151b")
		box(0,.065,-5.94,14,.13,2.15,"292b34")
		box(0,.085,-4.87,14,.17,.12,"46444a")
		for j in 3:
			var x:float=(j-1)*4.65
			var hot:bool=(j+side)%2==0
			var neon:="ff8144" if hot else "5de1fb"
			box(x,1.5,-6.94,3.56,3.0,.32,"101119")
			for i in 22:
				box(x,.24+i*.11,-6.77,3.35,.10,.025,"302b30" if hot else "1c2936")
			paint(x,1.03,side*3+j)
			box(x,2.88,-6.7,3.66,.16,.34,"0b1017")
			box(x,2.81,-6.52,2.12,.048,.05,neon)
			for row in 2:
				for col in 8:
					box(x-1.45+col*.41,3.6+row*.55,-7,.372,.51,.13,("d48653" if hot else "57869c") if (row*2+col+side)%5<2 else "0d1721")
			for k in [-1,1]:
				box(x+k*1.96,2.2,-6.86,.095,4.4,.16,"080e18")
				box(x+k*1.81,.49,-5.25,.13,.98,.13,"161820")
				for m in 3: box(x+k*1.81,.54+m*.136,-5.25,.144,.075,.144,"bc7928")
			if j!=1:
				box(x,1,-5.95,.11,2,.18,"17161e")
				box(x,1.23,-5.86,.055,1.49,.03,neon)
			else:
				var signboard:=Label3D.new()
				signboard.text=["N I G H T   •   M A R K E T","8   /   F R E I G H T","A U T O    S E R V I C E","P I E R    1 4"][side]
				signboard.font_size=60
				signboard.pixel_size=.0044
				signboard.modulate=Color(neon)
				signboard.position=Vector3(x,2.33,-6.68)
				wall.add_child(signboard)
		for k in [-1,1]:
			box(k*3.1,.51,-5.63,1.31,.76,.72,"152a2a")
			box(k*3.1,.93,-5.63,1.4,.11,.79,"10141c")
			for i in 10: box(k*3.1-.52+.117*i,.51,-5.25,.046,.59,.05,"233638")
		crowd(side)
		wall.mesh=batch.commit()
		wall.material_override=mat

func cull(cam):
	for facade in facades: facade.visible=facade.to_local(cam.position).z> -3.89
