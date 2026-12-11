extends SceneTree
## Run with --script res://tests/benchmark_geometry.gd -- <absolute blueprint.json> [...].
const Blueprint := preload("res://core/blueprint.gd")
const Geometry := preload("res://core/geometry.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var paths := OS.get_cmdline_user_args()
	if paths.is_empty():
		printerr("Pass one or more blueprint JSON paths after --.")
		quit(1)
		return
	for path in paths:
		var source := Blueprint.new().load_file(path)
		if not source.ok:
			printerr(JSON.stringify(source.errors))
			quit(1)
			return
		var samples: Array[float] = []
		var counts := {}
		var geometry := Geometry.new()
		for i in 4:
			var start := Time.get_ticks_usec()
			var result := geometry.build(source.document)
			var elapsed := (Time.get_ticks_usec() - start) / 1000.0
			if not result.ok:
				printerr(JSON.stringify(result.errors))
				quit(1)
				return
			if i == 0:
				counts = _counts(result.node)
				counts["solid_cells"] = result.cells
			else:
				samples.append(elapsed)
			result.node.free()
		samples.sort()
		print("BUILDING_GEOMETRY_BENCHMARK ", JSON.stringify({"blueprint": path,
			"engine": Engine.get_version_info().string, "cpu": OS.get_processor_name(),
			"median_ms": samples[1], "samples_ms": samples, "counts": counts}))
	quit()


func _counts(building: Node3D) -> Dictionary:
	var counts := {"mesh_instances": 0, "surfaces": 0, "triangles": 0,
		"static_bodies": building.find_children("*", "StaticBody3D", true, false).size(),
		"collision_shapes": building.find_children("*", "CollisionShape3D", true, false).size()}
	for instance: MeshInstance3D in building.find_children("*", "MeshInstance3D", true, false):
		counts.mesh_instances += 1
		counts.surfaces += instance.mesh.get_surface_count()
		for surface in instance.mesh.get_surface_count():
			var arrays: Array = instance.mesh.surface_get_arrays(surface)
			var indices: Variant = arrays[Mesh.ARRAY_INDEX]
			var elements: int = indices.size() if indices != null else arrays[Mesh.ARRAY_VERTEX].size()
			@warning_ignore("integer_division")
			counts.triangles += elements / 3
	return counts
