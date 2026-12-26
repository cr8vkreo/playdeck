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
# A brush stroke or the seal: white on black becomes a shape to colour.
static var shapes := {}
static func shape(file: String) -> Texture2D:
	if not shapes.has(file):
		shapes[file] = null
		if DisplayServer.get_name() == "headless": return null
		var img := Image.new()
		if img.load_jpg_from_buffer(FileAccess.get_file_as_bytes("res://art/" + file + ".jpg")) == OK:
			img.convert(Image.FORMAT_L8)
			var from := img.get_data()
			var to := PackedByteArray()
			to.resize(from.size() * 2)
			for i in from.size():
				to[i * 2] = 255
				to[i * 2 + 1] = from[i]
			img = Image.create_from_data(img.get_width(), img.get_height(), false, Image.FORMAT_LA8, to)
			img.generate_mipmaps()
			shapes[file] = ImageTexture.create_from_image(img)
	return shapes[file]
static func brush() -> Font: return font("brush")
static func plain() -> Font: return font("sans-500")
static func bold() -> Font: return font("sans-800")
