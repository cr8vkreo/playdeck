extends SceneTree
var lib
func _initialize(): call_deferred("run")
func photo(tag):
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("/tmp/playdata/ui_"+tag+".jpg",0.91)
func run():
	lib=load("res://Library.tscn").instantiate()
	root.add_child(lib)
	await photo("main")
	lib.select("ringside_i")
	await photo("ringside_i")
	lib.change(1)
	await photo("updates")
	lib.change(2)
	await photo("wifi")
	lib.change(0)
	lib.launch()
	for f in 10:
		await process_frame
		if lib.game: break
	await process_frame
	await photo("spar")
	lib.leave()
	await process_frame
	lib.select("ringside")
	lib.low=true
	lib.launch()
	for f in 10:
		await process_frame
		if lib.game: break
	await process_frame
	await photo("ring")
	lib.game.start_match(0,false)
	await process_frame
	await photo("touch")
	lib.leave()
	await process_frame
	quit()
