extends SceneTree
## Package the same cropped relief for Operations and the in-raid FIELD OS.
func _initialize() -> void:
	# This intermediate PNG belongs to the offline bake and is never imported.
	var source := Image.new()
	var bend := OS.get_cmdline_user_args().has("river_bend")
	var path := "res://tools/geo/cache/redrock/river_bend.png" if bend else "res://tools/geo/cache/badlands/ellis.png"
	if not FileAccess.file_exists(path) or source.load_png_from_buffer(FileAccess.get_file_as_bytes(path)) != OK:
		push_error("Missing or invalid terrain chart. Run tools/maps/badlands/build.py first.")
		quit(1)
		return
	source.generate_mipmaps()
	var texture := ImageTexture.create_from_image(source)
	var err := ResourceSaver.save(texture, "res://data/field_maps/river_bend.res" if bend else "res://data/field_maps/badlands_relief.res", ResourceSaver.FLAG_COMPRESS)
	print("Badlands relief ", texture.get_size(), " ", error_string(err))
	quit(err)
