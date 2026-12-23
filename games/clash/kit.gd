extends RefCounted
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
		fonts[file] = made if made else ThemeDB.fallback_font
	return fonts[file]
static func bold() -> Font: return font("barlow-700-normal")
static func plain() -> Font: return font("barlow-500-normal")
static func big() -> Font: return font("barlow-900-italic")
