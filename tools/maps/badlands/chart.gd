extends SceneTree
## Package the same cropped relief for Operations and the in-raid FIELD OS.
func _initialize() -> void:
	var source := Image.load_from_file("res://tools/geo/cache/badlands/ellis.png")
	if source == null or source.is_empty():
		quit(1)
		return
	source.generate_mipmaps()
	var texture := ImageTexture.create_from_image(source)
	var err := ResourceSaver.save(texture, "res://data/field_maps/badlands_relief.res", ResourceSaver.FLAG_COMPRESS)
	print("Badlands relief ", texture.get_size(), " ", error_string(err))
	quit(err)
