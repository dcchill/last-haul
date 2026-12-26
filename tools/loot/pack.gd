extends SceneTree
## Convert studio arrays to single-surface compressed resources with native mesh LODs.
var STAGE := "res://.tmp/loot_export/"
func _initialize() -> void:
	if "operator" in OS.get_cmdline_user_args():
		STAGE = "res://.godot/buildcraft/meshes/"
	var jobs = JSON.parse_string(FileAccess.get_file_as_string(STAGE+"jobs.json"))
	for key in jobs:
		var f := FileAccess.open(STAGE+key+".bin", FileAccess.READ)
		var n := f.get_32()
		var indices := f.get_32()
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = unpack(f,n,12,TYPE_PACKED_VECTOR3_ARRAY)
		a[Mesh.ARRAY_NORMAL] = unpack(f,n,12,TYPE_PACKED_VECTOR3_ARRAY)
		a[Mesh.ARRAY_COLOR] = unpack(f,n,16,TYPE_PACKED_COLOR_ARRAY)
		a[Mesh.ARRAY_TEX_UV] = unpack(f,n,8,TYPE_PACKED_VECTOR2_ARRAY)
		a[Mesh.ARRAY_TEX_UV2] = unpack(f,n,8,TYPE_PACKED_VECTOR2_ARRAY)
		a[Mesh.ARRAY_INDEX] = f.get_buffer(indices*4).to_int32_array()
		assert(f.get_position()==f.get_length())
		var importer := ImporterMesh.new()
		importer.add_surface(Mesh.PRIMITIVE_TRIANGLES,a)
		if indices > 3000:
			importer.generate_lods(45.0, 22.0, [])
		var mesh := importer.get_mesh()
		mesh.resource_name = key
		var error := ResourceSaver.save(mesh,"res://assets/loot/"+key+".res", ResourceSaver.FLAG_COMPRESS)
		if error != OK:
			push_error(key)
			quit(1)
			return
	print("Exported ",jobs.size()," item meshes")
	quit()

func unpack(f: FileAccess, n: int, stride: int, type: int) -> Variant:
	var blob := PackedByteArray()
	blob.resize(8)
	blob.encode_u32(0,type)
	blob.encode_u32(4,n)
	blob.append_array(f.get_buffer(n*stride))
	return bytes_to_var(blob)
