extends SceneTree
# Only the publisher chooses paths. Never import a third-party project in CI.
func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var items: Array = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	var pack := PCKPacker.new()
	if pack.pck_start(args[1]) != OK:
		quit(1)
		return
	for pair in items:
		if pack.add_file("res://" + pair[0], pair[1]) != OK:
			quit(1)
			return
	quit(0 if pack.flush() == OK else 1)
