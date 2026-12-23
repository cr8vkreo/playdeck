extends Node2D
# Counts jabs, and keeps the count between visits.
const SAVE := "user://count.cfg"
var thrown := 0
var saved := 0

func _ready():
	var cfg := ConfigFile.new()
	if cfg.load(SAVE) == OK: saved = cfg.get_value("sample", "thrown", 0)

func _unhandled_key_input(e):
	if e.is_pressed() and not e.is_echo() and e.keycode == KEY_J:
		thrown += 1
		var cfg := ConfigFile.new()
		cfg.set_value("sample", "thrown", saved + thrown)
		cfg.save(SAVE)
