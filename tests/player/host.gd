extends Control
# Opens a finished game package on the engine players have and reads every script in it.
func every(dir: String, out: Array):
	for f in DirAccess.get_files_at(dir):
		if f.get_extension() == "gd": out.append(dir + "/" + f)
	for d in DirAccess.get_directories_at(dir): every(dir + "/" + d, out)
func _ready():
	var args := OS.get_cmdline_user_args()
	var bytes := FileAccess.get_file_as_bytes(args[0])
	var f := FileAccess.open("user://game.zip", FileAccess.WRITE)
	f.store_buffer(bytes.slice(bytes.find(10) + 1))
	f.close()
	ProjectSettings.load_resource_pack("user://game.zip", false)
	var list := []
	every("res://games", list)
	var bad := []
	for p: String in list:
		var s = load(p)
		if s == null or not s.can_instantiate(): bad.append(p)
	var ring: String = list.filter(func (p: String): return true)[0].get_base_dir() if not list.is_empty() else ""
	while ring != "res://" and not ResourceLoader.exists(ring + "/Ring.tscn"): ring = ring.get_base_dir()
	var scene = load(ring + "/Ring.tscn")
	var game = scene.instantiate() if scene else null
	if game == null or game.get_script() == null: bad.append("Ring.tscn")
	elif bad.is_empty():
		add_child(game)
		await get_tree().create_timer(float(args[1]) if args.size() > 1 else 3.0).timeout
		for step: String in args.slice(2):          # then into every way of playing: "g.begin('roam')"
			var e := Expression.new(); var wrong := e.parse(step, ["g"]) != OK
			if not wrong: e.execute([game], self); wrong = e.has_execute_failed()
			if wrong: bad.append(step)
			await get_tree().create_timer(float(args[1])).timeout
			print("Been in ", step)
	print("Game ready: %d scripts" % list.size() if bad.is_empty() and list.size() > 3 else "Game broken: %d scripts, %s" % [list.size(), bad])
	get_tree().quit(0 if bad.is_empty() else 1)
