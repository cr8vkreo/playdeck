extends Node3D
# The castle yard. The marks on the calling stone: ring.gd lights the one the player stands at (its "label").
const FONT := preload("res://fonts/grenze-600.woff2")
const HIGH := 0.722          # the stone's top
func _ready() -> void:
	for m: Node3D in find_children("Stone_*", "Marker3D"):
		var l := Label3D.new(); l.text = String(m.name).trim_prefix("Stone_").capitalize(); l.font = FONT; l.font_size = 72; l.pixel_size = 0.0021; l.outline_size = 14; l.modulate = Color("e9e2cf"); l.outline_modulate = Color(0.05, 0.05, 0.06, 0.85)
		l.position = Vector3(0, 0.96, -0.62); l.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y; l.visibility_range_end = 9.0; l.visibility_range_end_margin = 2.0; l.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF; m.add_child(l); m.set_meta("label", l)
