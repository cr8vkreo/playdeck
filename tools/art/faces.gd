extends SceneTree
# Head shots of all eighteen boxers for the launcher's profile pictures.
#   godot --path games/ringside -s ../../tools/art/faces.gd    (OUT=folder)
func _initialize(): run.call_deferred()
func run():
	var p = load("res://portraits.gd").new()
	root.add_child(p)
	p.want(range(18))
	while p.shots.size() < 18: await process_frame
	for i in 18: p.of(i).get_image().save_png(OS.get_environment("OUT") + "/face_%d.png" % i)
	quit()
