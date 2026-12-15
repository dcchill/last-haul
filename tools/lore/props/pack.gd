extends "res://tools/loot/pack.gd"
## Native ArrayMesh, same vertex/UV interchange as the project loot studio.
const SOURCE := "res://.tmp/lore_props/"
const TARGET := "res://assets/lore/props/"


func _initialize() -> void:
	var jobs: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SOURCE + "jobs.json"))
	for key in jobs:
		var f := FileAccess.open(SOURCE + key + ".bin", FileAccess.READ)
		var n := f.get_32()
		var count := f.get_32()
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = unpack(f, n, 12, TYPE_PACKED_VECTOR3_ARRAY)
		arrays[Mesh.ARRAY_NORMAL] = unpack(f, n, 12, TYPE_PACKED_VECTOR3_ARRAY)
		arrays[Mesh.ARRAY_COLOR] = unpack(f, n, 16, TYPE_PACKED_COLOR_ARRAY)
		arrays[Mesh.ARRAY_TEX_UV] = unpack(f, n, 8, TYPE_PACKED_VECTOR2_ARRAY)
		arrays[Mesh.ARRAY_TEX_UV2] = unpack(f, n, 8, TYPE_PACKED_VECTOR2_ARRAY)
		arrays[Mesh.ARRAY_INDEX] = f.get_buffer(count * 4).to_int32_array()
		assert(f.get_position() == f.get_length())
		var importer := ImporterMesh.new()
		importer.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays)
		importer.generate_lods(45.0, 22.0, [])
		var mesh := importer.get_mesh()
		mesh.resource_name = key
		var p: Array = jobs[key].focus
		mesh.set_meta("focus", Vector3(p[0], p[1], p[2]))
		var s: Array = jobs[key].speaker
		mesh.set_meta("speaker", Vector3(s[0], s[1], s[2]))
		mesh.set_meta("documents", PackedStringArray(jobs[key].documents))
		if ResourceSaver.save(mesh, TARGET + key + ".res", ResourceSaver.FLAG_COMPRESS) != OK:
			push_error(key)
			quit(1)
			return
		print(key, " surfaces ", mesh.get_surface_count(), " LODs ",
			importer.get_surface_lod_count(0), " bounds ", mesh.get_aabb())
	quit()
