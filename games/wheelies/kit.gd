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
			if img.load_jpg_from_buffer(FileAccess.get_file_as_bytes(path)) == OK: img.generate_mipmaps(); pictures[file] = ImageTexture.create_from_image(img)
	return pictures[file]
# The letters of the box: a colour picture and one that says where there is something.
static func logo() -> Texture2D:
	if not pictures.has("+logo"):
		pictures["+logo"] = null
		if DisplayServer.get_name() == "headless": return null
		var a := Image.new()
		var b := Image.new()
		if a.load_jpg_from_buffer(FileAccess.get_file_as_bytes("res://art/logo.jpg")) == OK and b.load_jpg_from_buffer(FileAccess.get_file_as_bytes("res://art/logo_a.jpg")) == OK:
			a.convert(Image.FORMAT_RGBA8)
			b.convert(Image.FORMAT_L8)
			var p := a.get_data()
			var q := b.get_data()
			for i in q.size(): p[i * 4 + 3] = q[i]
			a = Image.create_from_data(a.get_width(), a.get_height(), false, Image.FORMAT_RGBA8, p)
			a.generate_mipmaps()
			pictures["+logo"] = ImageTexture.create_from_image(a)
	return pictures["+logo"]
static func bold() -> Font: return font("bangers")
static func plain() -> Font: return font("barlow-500-normal")
static func firm() -> Font: return font("barlow-700-normal")
static func big() -> Font: return font("rammetto-one")
