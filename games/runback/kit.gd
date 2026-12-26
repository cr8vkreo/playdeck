extends RefCounted
const Signs := preload("res://signs.gd")
# Letters and pictures, loaded the same way inside a package and in the editor.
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
static func picture(path: String) -> Texture2D:
	if not pictures.has(path):
		pictures[path] = null
		if DisplayServer.get_name() == "headless": return null
		var img := Image.new()
		if FileAccess.file_exists(path) and img.load_jpg_from_buffer(FileAccess.get_file_as_bytes(path)) == OK:
			img.generate_mipmaps()
			pictures[path] = ImageTexture.create_from_image(img)
	return pictures[path]
static func big() -> Font: return font("shrikhand")
static func plain() -> Font: return font("barlow-600")
static func bold() -> Font: return font("barlow-800i")
static func mono() -> Font: return font("mono-700")
