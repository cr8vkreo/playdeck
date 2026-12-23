extends Node
# Head and shoulders of every fighter, photographed once from the real
# models and kept. One is taken per frame while a page that needs them is
# open, so opening the roster never stalls.
const Roster=preload("roster.gd")
const Model=preload("model.gd")
const SIZE:=Vector2i(240,260)
static var shots:={}
var queue:=[]
var room:SubViewport
var doll:Node3D
var cam:Camera3D
var busy:=-1
signal ready_shot

static func tag(index:int) -> String:
	return str(index) if index<Roster.CUSTOM else str(index)+str(Roster.custom(index).look)

static func of(index:int) -> Texture2D:
	return shots.get(tag(index))

func want(list:Array):
	if DisplayServer.get_name()=="headless": return
	for i in list:
		if not shots.has(tag(i)) and i not in queue: queue.append(i)
	set_process(not queue.is_empty() or busy>=0)

func want_all():
	want(range(Roster.COUNT))

func build():
	room=SubViewport.new()
	room.size=SIZE
	room.own_world_3d=true
	room.transparent_bg=true
	room.msaa_3d=Viewport.MSAA_4X
	room.render_target_update_mode=SubViewport.UPDATE_DISABLED
	add_child(room)
	cam=Camera3D.new()
	room.add_child(cam)
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color(0,0,0,0)
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("9fb0d6")
	env.ambient_light_energy=0.42
	cam.environment=env
	cam.fov=26
	cam.position=Vector3(1.42,1.6,0.52)
	cam.look_at(Vector3(0,1.52,0))
	for i in 3:
		var l:=DirectionalLight3D.new()
		room.add_child(l)
		l.rotation_degrees=[Vector3(-34,48,0),Vector3(-18,-118,0),Vector3(-10,172,0)][i]
		l.light_energy=[1.55,1.5,1.0][i]
		l.light_color=[Color("ffecd6"),Color("7fd0ff"),Color("ff9a6a")][i]
	doll=Node3D.new()
	room.add_child(doll)

func pose(index:int):
	for c in doll.get_children(): c.free()
	var kit:Dictionary=Model.body_for(Roster.look(index),false,Roster.wear(index))
	for part in [["head",Vector3(0,1.62,0),Vector3.ONE],["neck",Vector3(-0.055,1.31,0),Vector3(1.05,0.32,1.05)],["body",Vector3(-0.06,0.83,0),Vector3(1.065,0.49,1.07)]]:
		var m:=MeshInstance3D.new()
		m.mesh=kit[part[0]]
		doll.add_child(m)
		m.transform=Transform3D(Basis.from_scale(part[2]),part[1])
	for s in [-1,1]:
		var m:=MeshInstance3D.new()
		m.mesh=kit.get("arm"+str(int(s>0)),kit.arm)
		doll.add_child(m)
		var up:Vector3=Vector3(0,0.26,-s*0.07)
		var b:=Basis(Quaternion(Vector3.UP,up.normalized()))
		b.y*=up.length()
		m.transform=Transform3D(b*Basis.from_scale(Vector3(1.05,1,1.05)),Vector3(-0.06,1.07,s*0.295))

func _ready():
	set_process(false)

func _process(_dt):
	if busy>=0:
		# Drawn last frame; keep it.
		var image:=room.get_texture().get_image()
		if image and not image.is_empty(): shots[tag(busy)]=ImageTexture.create_from_image(image)
		busy=-1
		ready_shot.emit()
	if queue.is_empty():
		set_process(false)
		return
	if not room: build()
	busy=queue.pop_front()
	pose(busy)
	room.render_target_update_mode=SubViewport.UPDATE_ONCE
