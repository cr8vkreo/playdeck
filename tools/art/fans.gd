extends SceneTree
# Photographs sixteen spectators in three poses for games/ringside/tex/fans.jpg
# and its cut-out mask, using the fighters' own models in street clothes.
#   godot --path games/ringside -s ../../tools/art/fans.gd   (OUT=folder)
const M=preload("res://model.gd")
const Fl=preload("res://flesh.gd")
const L=preload("res://looks.gd")
const Fighter=preload("res://fighter.gd")
const COLS:=8
const ROWS:=6
const CELL:=Vector2i(128,170)
const WIDE:=1.016
const TALL:=1.35
const LOW:=0.78
const PEOPLE:=[
	{face="man_natural",skin="8d5231",hair="",scalp="waves",beard="full",top="tee",top_color="d3262b",trunks="20242e"},
	{frame="w_athletic",face="woman_natural",skin="c98a5e",hair="long_waves",scalp="solid",hair_color="3a231a",top="tank",top_color="f4f1ea",trunks="2a3f66",hoop=true},
	{frame="m_heavy",face="man_round",skin="e3a67d",hair="",scalp="shadow",beard="full",hat="cap",hat_color="1f5fe0",top="tee",top_color="3c424e",trunks="2c2f38"},
	{frame="w_lean",face="woman_round",skin="643620",hair="big_curls",scalp="solid",hair_color="1a1310",top="compression",top_color="ec5893",trunks="16161b",glasses="glasses"},
	{frame="m_lean",face="man_slim",skin="d69061",hair="slicked",scalp="solid",hair_color="100e13",top="compression",top_color="15161c",trunks="15161c",glasses="shades",chain=true},
	{frame="m_powerful",face="man_square",skin="502a19",hair="short_locs",scalp="solid",beard="goatee",top="tee",top_color="f4d13a",trunks="1b1d26"},
	{frame="w_powerful",face="woman_square",skin="f2bf9c",hair="bob",scalp="solid",hair_color="8c2f1c",top="tank",top_color="1f8f4e",trunks="20242e",stud=true},
	{face="man_natural",skin="b97a50",hair="",scalp="solid",hat="beanie",hat_color="f3762b",beard="stubble",top="vest",top_color="8b45d9",trunks="20242e"},
	{frame="w_athletic",face="woman_slim",skin="3d2015",hair="box_braids",scalp="solid",hair_color="17110f",top="tank",top_color="2ea8ff",trunks="15161c",hoop=true},
	{frame="m_athletic",face="man_square",skin="f2bf9c",hair="curly_top",scalp="fade",hair_color="a1692f",beard="moustache",top="tee",top_color="f4f1ea",trunks="33475c"},
	{frame="m_heavy",face="anvil",skin="774328",hair="",scalp="",beard="full",top="compression",top_color="7d1420",trunks="16161b",chain=true},
	{frame="w_lean",face="woman_natural",skin="ffd9bf",hair="long_straight",scalp="solid",hair_color="c9994c",top="compression",top_color="19bca0",trunks="2a3f66"},
	{frame="m_lean",face="man_slim",skin="8d5231",hair="high_top",scalp="fade",top="tee",top_color="8dd63a",trunks="20242e",glasses="shades"},
	{frame="m_athletic",face="man_natural",skin="e3a67d",hair="spikes",scalp="fade",hair_color="221815",hat="",top="vest",top_color="d3262b",trunks="15161c"},
	{frame="w_heavy",face="woman_round",skin="a5663f",hair="two_puffs",scalp="solid",hair_color="221815",top="compression",top_color="ffb02e",trunks="15161c",hoop=true},
	{frame="m_powerful",face="man_round",skin="d69061",hair="",scalp="buzz",hat="cap",hat_color="d3262b",beard="chin",top="tee",top_color="1593bd",trunks="2c2f38"}]
func _initialize(): run.call_deferred()
func run():
	var shot:=SubViewport.new()
	shot.size=CELL*2
	shot.transparent_bg=true
	shot.msaa_3d=Viewport.MSAA_4X
	shot.own_world_3d=true
	shot.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(shot)
	var cam:=Camera3D.new()
	shot.add_child(cam)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=TALL
	cam.position=Vector3(0,LOW+TALL*0.5,4)
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color(0,0,0,0)
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("c8cfe0")
	env.ambient_light_energy=0.75
	cam.environment=env
	for i in 2:
		var sun:=DirectionalLight3D.new()
		shot.add_child(sun)
		sun.rotation_degrees=[Vector3(-38,24,0),Vector3(-30,170,0)][i]
		sun.light_energy=[1.5,1.2][i]
	var f:=Fighter.new()
	shot.add_child(f)
	var m:=M.new()
	f.add_child(m)
	m.prepare(true)
	f.bare=true
	var sheet:=Image.create_empty(COLS*CELL.x,1024,false,Image.FORMAT_RGBA8)
	for i in PEOPLE.size()*3:
		var who:=i%16
		var pose:=i/16
		var spec:=L.BASE.duplicate()
		spec.merge(PEOPLE[who],true)
		for key in ["band","plate","plate_edge","plate_text"]: spec[key]=spec.trunks
		spec.wrap=spec.skin
		m.put_on(Fl.build(spec))
		f.reset_state()
		f.bare=true
		f.pose_id=who%2
		f.cheer=[0.0,1.0,0.55][pose]
		f.rotation.y=-PI/2+[0.22,-0.18,0.05,-0.3][who%4]
		m.plant(f)
		m.walk=1.0
		m.gait=PI*0.5*float(who%2)
		for k in 14:
			m.pose(f)
			await process_frame
		await RenderingServer.frame_post_draw
		var img:=shot.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		img.resize(CELL.x,CELL.y,Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(img,Rect2i(Vector2i.ZERO,CELL),Vector2i(i%COLS,i/COLS)*CELL)
	sheet.save_png(OS.get_environment("OUT")+"/fans.png")
	quit()
