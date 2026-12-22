extends SceneTree
# godot --headless -s bake.gd -- RAW_DIR OUT_DIR TEXTURE_DIR name=texture,...
func _initialize():
	var args:=OS.get_cmdline_user_args()
	var raw:String=args[0]
	var out:String=args[1]
	var tex:String=args[2]
	DirAccess.make_dir_recursive_absolute(out)
	PortableCompressedTexture2D.set_keep_all_compressed_buffers(true)
	for f in DirAccess.get_files_at(raw):
		if f.ends_with(".raw"): bake(raw+"/"+f,out+"/"+f.get_basename()+".res")
	for i in range(3,args.size()):
		var pair:PackedStringArray=args[i].split("=")
		var img:=Image.load_from_file(tex+"/"+pair[1])
		if img.get_width()>1024: img.resize(1024,1024,Image.INTERPOLATE_LANCZOS)
		var t:=PortableCompressedTexture2D.new()
		t.create_from_image(img,PortableCompressedTexture2D.COMPRESSION_MODE_LOSSY,false,0.82)
		var small:=img.duplicate()
		small.resize(32,32,Image.INTERPOLATE_BILINEAR)
		var sum:=Color(0,0,0,0)
		var n:=0
		for y in 32:
			for x in 32:
				var c:Color=small.get_pixel(x,y)
				if c.v>0.12 and c.a>0.5:
					sum+=c
					n+=1
		if n: t.set_meta("average",Color(sum.r/n,sum.g/n,sum.b/n))
		ResourceSaver.save(t,out+"/"+pair[0]+".res",ResourceSaver.FLAG_COMPRESS)
		print("texture ",pair[0]," ",img.get_size())
	quit()

func bake(path:String,dest:String):
	var f:=FileAccess.open(path,FileAccess.READ)
	var count:=f.get_32()
	var rest:=PackedVector3Array()
	for i in 15: rest.append(Vector3(f.get_float(),f.get_float(),f.get_float()))
	var mesh:=ArrayMesh.new()
	for s in count:
		var nv:=f.get_32()
		var ni:=f.get_32()
		var v:=PackedVector3Array()
		var uv:=PackedVector2Array()
		var w:=PackedFloat32Array()
		var b:=PackedInt32Array()
		var idx:=PackedInt32Array()
		for i in nv: v.append(Vector3(f.get_float(),f.get_float(),f.get_float()))
		for i in nv: uv.append(Vector2(f.get_float(),f.get_float()))
		for i in nv*4: w.append(f.get_float())
		for i in nv*4: b.append(f.get_32())
		for i in ni: idx.append(f.get_32())
		var st:=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in nv:
			st.set_uv(uv[i])
			st.set_bones(PackedInt32Array([b[i*4],b[i*4+1],b[i*4+2],b[i*4+3]]))
			st.set_weights(PackedFloat32Array([w[i*4],w[i*4+1],w[i*4+2],w[i*4+3]]))
			st.add_vertex(v[i])
		for i in idx: st.add_index(i)
		st.generate_normals()
		st.generate_tangents()
		st.commit(mesh)
	mesh.set_meta("rest",rest)
	ResourceSaver.save(mesh,dest,ResourceSaver.FLAG_COMPRESS)
	print("mesh ",dest.get_file()," surfaces ",mesh.get_surface_count())
