extends RefCounted
const Signs := preload("signs.gd")
# Letters and pictures, loaded the same way inside a package and in the editor.
static var fonts := {}; static var pictures := {}
static func font(file: String) -> Font:
	if not fonts.has(file):
		var made: Font = null; var path := "res://fonts/" + file + ".woff2"
		if FileAccess.file_exists(path): var f := FontFile.new(); f.data = FileAccess.get_file_as_bytes(path); made = f
		elif ResourceLoader.exists(path): made = load(path)
		fonts[file] = Signs.into(made) if made else ThemeDB.fallback_font
	return fonts[file]
static func picture(file: String) -> Texture2D:
	if not pictures.has(file):
		var path := "res://art/" + file + ".jpg"; pictures[file] = null
		if DisplayServer.get_name() != "headless" and FileAccess.file_exists(path):
			var img := Image.new(); if img.load_jpg_from_buffer(FileAccess.get_file_as_bytes(path)) == OK: img.generate_mipmaps(); pictures[file] = ImageTexture.create_from_image(img)
	return pictures[file]
static func big() -> Font: return font("saira-latin-800-normal")
static func bold() -> Font: return font("saira-latin-700-normal")
static func plain() -> Font: return font("saira-latin-500-normal")
