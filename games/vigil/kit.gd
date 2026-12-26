extends RefCounted
# Letters and sounds, loaded the same way inside a package and in the editor.
const Signs := preload("res://signs.gd")
static var fonts := {}
static func font(file: String) -> Font:
	if not fonts.has(file):
		var made = null
		var path := "res://fonts/" + file + ".woff2"
		if FileAccess.file_exists(path):
			made = FontFile.new()
			made.data = FileAccess.get_file_as_bytes(path)
		elif ResourceLoader.exists(path): made = load(path)
		fonts[file] = Signs.into(made if made else ThemeDB.fallback_font)
	return fonts[file]
static var pictures := {}
static func picture(file: String) -> Texture2D:
	if not pictures.has(file):
		var path := "res://art/" + file + ".jpg"
		pictures[file] = null
		if DisplayServer.get_name() == "headless": return null
		if FileAccess.file_exists(path):
			var img := Image.new()
			if img.load_jpg_from_buffer(FileAccess.get_file_as_bytes(path)) == OK: img.generate_mipmaps(); pictures[file] = ImageTexture.create_from_image(img)
	return pictures[file]
static func bold() -> Font: return font("alegreya-800")
static func plain() -> Font: return font("alegreya-500")
static func big() -> Font: return font("grenze-600")
