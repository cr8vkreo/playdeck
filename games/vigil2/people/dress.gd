extends Node3D
# Puts armour on a body: people/<name>/body.glb has this script on its top node (import setting "Root Script"), so whoever loads the body gets a dressed man.
# A piece is people/armour/<set>/<place>.glb, skinned to the same bones. It is hung on the body's skeleton, and the skin it covers is switched off.
#   body.wear("chest", "keeper")     body.wear("chest", "")  takes it off     body.worn = {place: set}
const FIRST := {chest = "keeper", arms = "keeper", legs = "keeper", belt = "keeper"}
const HIDES := {chest = ["Trunk", "UpperArms", "Forearms"], arms = ["Hands", "Forearms"], legs = ["Thighs", "Shins", "Feet"], belt = [], head = []}
var worn := {}; var pieces := {}; var bones: Skeleton3D

func _enter_tree() -> void:
	if bones: return
	bones = find_children("*", "Skeleton3D", true, false)[0]
	for place: String in FIRST: wear(place, FIRST[place])
	finish()
func finish() -> void:          # what a .glb cannot say about hair, eyes and skin
	for m: MeshInstance3D in bones.find_children("*", "MeshInstance3D", false, false):
		var k := m.mesh.surface_get_material(0) as StandardMaterial3D if m.mesh else null
		if k == null: continue
		k.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		match String(m.name):
			"Hair", "Brows", "Lashes": k.metallic_specular = 0.12; k.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE; k.alpha_antialiasing_edge = 0.35
			"Eyes": k.metallic_specular = 0.7
			"SkinHead": k.subsurf_scatter_enabled = true; k.subsurf_scatter_strength = 0.12; k.subsurf_scatter_skin_mode = true; k.metallic_specular = 0.4
func wear(place: String, set_name: String) -> void:
	for m: Node in pieces.get(place, []): m.queue_free()
	pieces[place] = []; worn[place] = set_name; var file := "res://people/armour/%s/%s.glb" % [set_name, place]
	if set_name != "" and ResourceLoader.exists(file):
		var from := (load(file) as PackedScene).instantiate()
		for m: MeshInstance3D in from.find_children("*", "MeshInstance3D", true, false):
			m.owner = null; m.get_parent().remove_child(m); bones.add_child(m); m.skeleton = NodePath(".."); pieces[place].append(m)
		from.free()
	var hidden := []
	for p: String in worn: if not pieces.get(p, []).is_empty(): hidden += HIDES.get(p, [])
	for m: MeshInstance3D in bones.find_children("*", "MeshInstance3D", false, false): if String(m.name).begins_with("Skin"): m.visible = not String(m.name).trim_prefix("Skin") in hidden
