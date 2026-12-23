extends Node3D
# What a big punch knocks loose: the gum shield, or a couple of bolts when it was
# a machine. These are real bodies for the physics engine (Jolt), bouncing on
# the canvas and off the ropes. They are only seen, never felt: a fight, and
# above all an online one, has to come out the same on both sides, so nothing
# in here is ever read by the fighters.
const LIFE:=7.0
const HALF:=3.02
var scene
var room:StaticBody3D
var pieces:=[]
var pace:=1.0
var dice:=RandomNumberGenerator.new()

func _ready():
	scene=get_parent()

# Canvas and ropes, made the first time something flies.
func build():
	room=StaticBody3D.new()
	var feel:=PhysicsMaterial.new()
	feel.bounce=0.42
	feel.friction=0.75
	room.physics_material_override=feel
	add_child(room)
	wall(Vector3(HALF*2+0.9,0.4,HALF*2+0.9),Vector3(0,-0.2,0))
	for s in [-1.0,1.0]:
		for y in [0.45,0.85,1.25]:
			wall(Vector3(0.06,0.06,HALF*2),Vector3(s*HALF,y,0))
			wall(Vector3(HALF*2,0.06,0.06),Vector3(0,y,s*HALF))

func wall(size:Vector3,at:Vector3):
	var c:=CollisionShape3D.new()
	var b:=BoxShape3D.new()
	b.size=size
	c.shape=b
	c.position=at
	room.add_child(c)

# A horseshoe of rubber.
static func shield() -> ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring:=[Vector2(-0.006,-0.010),Vector2(0.006,-0.010),Vector2(0.006,0.010),Vector2(-0.006,0.010)]
	var rows:=[]
	for i in 11:
		var a:=lerpf(-1.9,1.9,i/10.0)
		var out:=Vector3(cos(a),0,sin(a))
		var thin:=0.75 if i in [0,10] else 1.0
		var row:=[]
		for q in ring: row.append(Vector3(cos(a)*0.030,0,sin(a)*0.027)+out*q.x*thin+Vector3.UP*q.y*thin)
		rows.append(row)
	for i in 10:
		for k in 4:
			var n:=(k+1)%4
			for p in [rows[i][k],rows[i+1][k],rows[i][n],rows[i][n],rows[i+1][k],rows[i+1][n]]: st.add_vertex(p)
	for end in [[rows[0],[0,1,2,0,2,3]],[rows[10],[0,2,1,0,3,2]]]:
		for k in end[1]: st.add_vertex(end[0][k])
	st.generate_normals()
	return st.commit()

func pop(down,way:Vector3):
	if DisplayServer.get_name()=="headless" or scene.fx.silenced: return
	if not room: build()
	var model=down.get_child(0)
	var from:Vector3=model.face_pivot.global_position+way*0.05-Vector3.UP*0.06
	for i in 2 if model.robot else 1:
		var body:=RigidBody3D.new()
		var shape:=CollisionShape3D.new()
		var look:=MeshInstance3D.new()
		var paint:=StandardMaterial3D.new()
		if model.robot:
			var c:=CylinderShape3D.new()
			c.radius=0.018
			c.height=0.035
			shape.shape=c
			var m:=CylinderMesh.new()
			m.top_radius=0.018
			m.bottom_radius=0.018
			m.height=0.035
			m.radial_segments=6
			look.mesh=m
			paint.albedo_color=Color("9aa7b5")
			paint.metallic=0.7
			paint.roughness=0.35
		else:
			var b:=BoxShape3D.new()
			b.size=Vector3(0.058,0.022,0.058)
			shape.shape=b
			look.mesh=shield()
			paint.albedo_color=Color("f4f7ff") if down==scene.a else Color("ff4a5c")
			paint.roughness=0.22
			paint.cull_mode=BaseMaterial3D.CULL_DISABLED
		look.material_override=paint
		body.add_child(shape)
		body.add_child(look)
		body.mass=0.05
		body.continuous_cd=true
		body.contact_monitor=true
		body.max_contacts_reported=2
		body.angular_damp=0.6
		add_child(body)
		body.global_position=from+Vector3(0,0,0.03*i)
		pace=slow()
		body.linear_velocity=(way.normalized()*dice.randf_range(1.5,2.3)+Vector3.UP*dice.randf_range(1.5,2.2)+way.cross(Vector3.UP).normalized()*dice.randf_range(-1.0,1.0))*pace
		body.angular_velocity=Vector3(dice.randf_range(-16,16),dice.randf_range(-9,9),dice.randf_range(-16,16))*pace
		body.gravity_scale=pace*pace
		var piece:={body=body,age=0.0,hits=0,of=down}
		body.body_entered.connect(land.bind(piece))
		pieces.append(piece)

func land(_what,piece:Dictionary):
	piece.hits+=1
	if piece.hits<=3: scene.fx.play_clip("tap",-13-piece.hits*4,1.7+0.15*piece.hits)

# The fall is shown in slow motion, so what flies beside it slows down as well.
func slow() -> float:
	if scene.freeze>0: return 0.12
	for f in [scene.a,scene.b]:
		var fall=f.get_child(0).fall
		if fall: return clampf(scene.fall_rate(fall),0.12,1.0)
	return clampf(scene.rate,0.12,1.0)

func _physics_process(delta:float):
	if pieces.is_empty(): return
	var now:=slow()
	for piece in pieces.duplicate():
		var body:RigidBody3D=piece.body
		if now!=pace:
			body.linear_velocity*=now/pace
			body.angular_velocity*=now/pace
			body.gravity_scale=now*now
		piece.age+=delta*now
		# Gone after a while, off the ring, or when the punch turned out not to
		# have landed after all (an online correction).
		if piece.age>LIFE or body.global_position.y<-0.6 or scene.menu.visible or not (piece.of.buckled or scene.finished() or piece.age>0.5):
			body.queue_free()
			pieces.erase(piece)
	pace=now
