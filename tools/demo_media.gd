extends RefCounted
# Copy beside the game script. Read packaged media without editor .import files.
static func texture(path: String) -> Texture2D:
	var data := FileAccess.get_file_as_bytes(path)
	var img := Image.new()
	var err := ERR_FILE_UNRECOGNIZED
	match path.get_extension().to_lower():
		"png": err = img.load_png_from_buffer(data)
		"jpg", "jpeg": err = img.load_jpg_from_buffer(data)
		"webp": err = img.load_webp_from_buffer(data)
	if err != OK: return null
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

static func sound(path: String) -> AudioStream:
	var data := FileAccess.get_file_as_bytes(path)
	if path.get_extension() == "wav": return AudioStreamWAV.load_from_buffer(data)
	if path.get_extension() == "ogg": return AudioStreamOggVorbis.load_from_buffer(data)
	return null

static func model(path: String) -> Node:
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_buffer(FileAccess.get_file_as_bytes(path), "", state) != OK: return null
	return doc.generate_scene(state)
