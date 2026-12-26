extends RefCounted
const Signs := preload("res://signs.gd")
# Letters and sounds, loaded the same way inside a package and in the editor.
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
			if img.load_jpg_from_buffer(FileAccess.get_file_as_bytes(path)) == OK: pictures[file] = ImageTexture.create_from_image(img)
	return pictures[file]
static func bold() -> Font: return font("barlow-700-normal")
static func plain() -> Font: return font("barlow-500-normal")
static func big() -> Font: return font("barlow-900-italic")
static func marker() -> Font: return font("permanent-marker")
