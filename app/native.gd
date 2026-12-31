extends RefCounted
# What a game made with Godot's own export needs from the program it runs in:
# keys, physics rate, frame rate, values all its shaders share, the names of its classes
# and Godot's uid:// numbers of its files. The packer writes them into settings.cfg. They are lent while the
# game is open and taken back when it is left.
const CLASSES := "res://.godot/global_script_class_cache.cfg"
const LIST := "user://classes"
# As project.godot spells them, in the order of RenderingServer.GlobalShaderParameterType.
const KINDS := ["bool", "bvec2", "bvec3", "bvec4", "int", "ivec2", "ivec3", "ivec4", "rect2i", "uint", "uvec2", "uvec3", "uvec4", "float", "vec2", "vec3", "vec4", "color", "rect2", "mat2", "mat3", "mat4", "transform_2d", "transform", "sampler2D", "sampler2DArray", "sampler3D", "samplerCube", "samplerExternalOES"]
var ours := ProjectSettings.get_global_class_list()     # the launcher's own
var actions := []            # added for the game
var events := []             # added to actions the launcher has too
var ticks := 0
var frames := -1             # Engine.max_fps before the game, or -1
var shared := {}             # shader globals, and what they hold
var uids := {}               # number -> where it led before, mostly nowhere

# Nothing but the game's folder and what Godot made of it may be in the ZIP.
static func tidy(path: String, folder: String) -> bool:
	var zip := ZIPReader.new()
	if zip.open(path) != OK: return false
	var names := zip.get_files()
	zip.close()
	return Array(names).all(func (n): return n.begins_with(folder) or n.begins_with(".godot/imported/") or n.begins_with(".godot/exported/"))

# After the files are there and before the scene is loaded.
func lend(folder: String):
	put_back()
	frames = Engine.max_fps
	Engine.max_fps = 0       # as fast as the screen shows them, unless the project says otherwise
	var cfg := ConfigFile.new()
	if not FileAccess.file_exists(folder + "settings.cfg") or cfg.load(folder + "settings.cfg") != OK: return
	for action in cfg.get_section_keys("input") if cfg.has_section("input") else []:
		var how = cfg.get_value("input", action)
		if not how is Dictionary: continue
		if not InputMap.has_action(action):
			InputMap.add_action(action, float(how.get("deadzone", 0.2)))
			actions.append(action)
		# The quick bar and the party need the launcher's own keys during a game,
		# so an action both have gets the game's keys on top.
		for e in how.get("events", []):
			if not e is InputEvent or InputMap.action_has_event(action, e): continue
			InputMap.action_add_event(action, e)
			if not action in actions: events.append([action, e])
	Engine.max_fps = maxi(0, int(cfg.get_value("display", "max_fps", 0)))
	var rate := int(cfg.get_value("physics", "ticks", 0))
	if rate > 0:
		ticks = Engine.physics_ticks_per_second
		Engine.physics_ticks_per_second = rate
	name_files(cfg.get_value("uids", "list", {}), folder)
	for name in cfg.get_section_keys("shader_globals") if cfg.has_section("shader_globals") else []:
		var how = cfg.get_value("shader_globals", name)
		var kind: int = KINDS.find(how.get("type")) if how is Dictionary else -1
		if kind < 0: continue
		var value = how.get("value")
		if str(how.type).begins_with("sampler"): value = load(value) if value is String and value != "" else null
		RenderingServer.global_shader_parameter_add(name, kind, value)
		shared[name] = value
	var list = cfg.get_value("classes", "list", [])
	if list is Array and not list.is_empty(): name_classes(list)

# Only for files of this game, and never a number the launcher uses itself.
func name_files(list, folder: String):
	if not list is Dictionary: return
	var game := folder.trim_suffix("/").get_base_dir() + "/"
	for path in list:
		var id = list[path]
		if not path is String or not id is int or not path.begins_with(folder) or path.contains(".."): continue
		var before := ResourceUID.get_id_path(id) if ResourceUID.has_id(id) else ""
		if before == "": ResourceUID.add_id(id, path)
		elif before.begins_with(game): ResourceUID.set_id(id, path)
		else: continue
		if not uids.has(id): uids[id] = before

# Godot reads its list of classes again whenever a pack is loaded. This one
# holds nothing but that list. Names stay known afterwards, which does no harm:
# the next game to use one says anew where it is.
func name_classes(list: Array):
	var cfg := ConfigFile.new()
	cfg.set_value("", "list", Array(ours) + list)
	var pack := PCKPacker.new()
	if cfg.save(LIST + ".cfg") != OK or pack.pck_start(LIST + ".pck") != OK: return
	if pack.add_file(CLASSES, LIST + ".cfg") == OK and pack.flush() == OK: ProjectSettings.load_resource_pack(LIST + ".pck", true)

func put_back():
	for action in actions: InputMap.erase_action(action)
	for e in events: InputMap.action_erase_event(e[0], e[1])
	if frames >= 0: Engine.max_fps = frames
	frames = -1
	if ticks: Engine.physics_ticks_per_second = ticks
	for name in shared: RenderingServer.global_shader_parameter_remove(name)
	for id in uids:
		if uids[id] == "": ResourceUID.remove_id(id)
		else: ResourceUID.set_id(id, uids[id])
	uids.clear()
	actions.clear()
	events.clear()
	shared.clear()
	ticks = 0
