extends RefCounted
# People watching. Each is one upright picture out of tex/fans.jpg, which was
# photographed from the fighters' own models, so a full house is one draw call
# per side. fans.gdshader picks the pose and moves them.
const COLS:=8.0
const ROWS:=6.0
const WIDE:=1.016
const TALL:=1.35
const LOW:=0.78        # the pictures start at the hips
static var stuff:ShaderMaterial
var at:=PackedVector3Array()
var uv:=PackedVector2Array()
var ink:=PackedColorArray()

static func picture(path:String) -> Texture2D:
	if DisplayServer.get_name()=="headless": return PlaceholderTexture2D.new()
	if FileAccess.file_exists(path):
		var img:=Image.new()
		img.load_jpg_from_buffer(FileAccess.get_file_as_bytes(path))
		img.generate_mipmaps()
		return ImageTexture.create_from_image(img)
	return load(path)

static func material() -> ShaderMaterial:
	if not stuff:
		stuff=ShaderMaterial.new()
		stuff.shader=preload("fans.gdshader")
		stuff.set_shader_parameter("sheet",picture("res://tex/fans.jpg"))
		stuff.set_shader_parameter("cut",picture("res://tex/fans_mask.jpg"))
	return stuff

# Somebody standing at `spot`, in this much light. luck is their own number.
func add(spot:Vector3,who:int,light:Color,luck:float,size:=1.0,turned:=false):
	var w:=WIDE*0.5*size
	var a:=Vector2(float(who%8)/COLS,float(who/8%2)/ROWS)
	var b:=a+Vector2(1.0/COLS,1.0/ROWS)
	if turned:
		var x:=a.x
		a.x=b.x
		b.x=x
	var low:=spot+Vector3(0,LOW*size,0)
	var top:=low+Vector3(0,TALL*size,0)
	at.append_array([low-Vector3(w,0,0),top-Vector3(w,0,0),top+Vector3(w,0,0),low-Vector3(w,0,0),top+Vector3(w,0,0),low+Vector3(w,0,0)])
	uv.append_array([Vector2(a.x,b.y),a,Vector2(b.x,a.y),Vector2(a.x,b.y),Vector2(b.x,a.y),b])
	var c:=Color(light.r,light.g,light.b,luck)
	for i in 6: ink.append(c)

# Rows of them, each a step higher and further back.
func rows(rng:RandomNumberGenerator,n:int,z0:float,floor_y:float,span:float,step:float,light:Color,gap:=0.6,depth:=0.72):
	for row in range(n-1,-1,-1):
		var many:=int(span*2/gap)
		for i in many:
			if rng.randf()<0.06: continue
			var x:=-span+(i+0.5*(row%2)+0.25)*gap+rng.randf_range(-0.07,0.07)
			var dim:=light*lerpf(1.0,0.55,float(row)/maxf(1,n))*rng.randf_range(0.8,1.12)
			add(Vector3(x,floor_y+row*step+rng.randf_range(-0.05,0.04),z0-row*depth+rng.randf_range(-0.1,0.1)),rng.randi()%16,dim,rng.randf(),rng.randf_range(0.95,1.06),rng.randf()<0.5)

func node() -> MeshInstance3D:
	var out:=MeshInstance3D.new()
	if not at.is_empty():
		var data:=[]
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX]=at
		data[Mesh.ARRAY_TEX_UV]=uv
		data[Mesh.ARRAY_COLOR]=ink
		out.mesh=ArrayMesh.new()
		out.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	out.material_override=material()
	return out
