extends SceneTree
## Run with a rendering device: --script this_file -- res://path/map.jpg ...
## Compare decoded imported texels against the corresponding source image.
## Samples are evenly distributed over the top mip, including atlas padding.

func _initialize() -> void:
	var paths := OS.get_cmdline_user_args()
	var failed := paths.is_empty()
	for path in paths:
		var source := Image.load_from_file(path)
		var texture := load(path) as Texture2D
		if source == null or texture == null:
			push_error("Missing texture: " + path)
			failed = true
			continue
		var imported := texture.get_image()
		if imported == null:
			push_error("A rendering device is required: " + path)
			failed = true
			continue
		var format := imported.get_format()
		var mips := imported.has_mipmaps()
		var compressed_bytes := imported.get_data().size()
		# BC5/RGTC stores the two tangent components. Godot reconstructs Z in
		# the normal sampler, so comparing the decoded blue byte is misleading.
		var two_channel := format == Image.FORMAT_RGTC_RG
		if imported.is_compressed() and imported.decompress() != OK:
			push_error("Cannot decode imported format: " + path)
			failed = true
			continue
		if source.get_size() != imported.get_size():
			push_error("Imported dimensions differ: " + path)
			failed = true
			continue
		var error := Vector3.ZERO
		var peak := Vector3.ZERO
		var source_range := [Vector3.ONE, Vector3.ZERO]
		var imported_range := [Vector3.ONE, Vector3.ZERO]
		var size := source.get_size()
		for y in 64:
			for x in 64:
				var at := Vector2i((Vector2(x, y) + Vector2(0.5, 0.5)) * Vector2(size) / 64.0)
				var a := source.get_pixelv(at)
				var b := imported.get_pixelv(at)
				var av := Vector3(a.r, a.g, a.b)
				var bv := Vector3(b.r, b.g, b.b)
				var delta := (av - bv).abs()
				if two_channel:
					delta.z = 0.0
				error += delta
				peak = peak.max(delta)
				source_range = [source_range[0].min(av), source_range[1].max(av)]
				imported_range = [imported_range[0].min(bv), imported_range[1].max(bv)]
		print(JSON.stringify({"path": path, "size": str(size), "format": format, "bytes": compressed_bytes,
			"compared_channels": "RG" if two_channel else "RGB",
			"mips": mips, "mean_error_rgb": str(error / 4096.0), "peak_error_rgb": str(peak),
			"source_range_rgb": str(source_range), "imported_range_rgb": str(imported_range)}))
	quit(int(failed))
