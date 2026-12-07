extends SceneTree
## Lists the material keys each registry prop is built from, to fill data/pbr_remat.json:
##   godot --headless --path . --script res://tools/realism/prop_keys.gd -- <kind> [<kind>...]

func _initialize() -> void:
	await process_frame
	var kinds := Array(OS.get_cmdline_user_args())
	for kind: String in kinds:
		var m := Props.entry(kind).mesh as ArrayMesh
		var keys: Array = []
		for i in m.get_surface_count():
			keys.append(m.surface_get_name(i))
		print(kind, " ", ",".join(keys))
	quit()
