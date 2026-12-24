extends SceneTree
## Converts the indexed survey buffers to a compressed PackedScene off the gameplay path.
const Streets := preload("streets.gd")
var host := Node3D.new()
var total := 0


func _initialize() -> void:
	var ok := build()
	host.free()
	quit(0 if ok else 1)


func place(node: Node, parent: Node) -> void:
	parent.add_child(node)
	node.owner = host


func build() -> bool:
	var pilot := "streets-pilot" in OS.get_cmdline_user_args()
	var source := "res://temp/puas/streets_pilot.bin" if pilot else "res://temp/puas/streets.bin"
	var f := FileAccess.open(source, FileAccess.READ)
	if not f or f.get_buffer(4).get_string_from_ascii() != "ST01":
		return false
	var count := f.get_32()
	if bool(f.get_32()) != pilot or f.get_buffer(64).get_string_from_ascii() != Streets.LIMIT.data.id:
		return false
	host.name = "DowntownSurvey"
	host.set_meta("boundary", Streets.LIMIT.data.id)
	host.set_meta("pilot", pilot)
	for tile in count:
		if not chunk(f):
			return false
	if f.get_position() != f.get_length():
		return false
	if not pilot and not load_bridges():
		return false
	if not pilot:
		var placements: Array = JSON.parse_string(FileAccess.get_file_as_string("res://temp/puas/streets_fittings.json"))
		if placements.is_empty():
			return false
		host.set_meta("fittings",placements)
	var packed := PackedScene.new()
	var path := Streets.PILOT if pilot else Streets.NEXT
	print("STREETS BAKE ", count, " tiles ", total, " faces ", path)
	return packed.pack(host) == OK and ResourceSaver.save(packed,path,ResourceSaver.FLAG_COMPRESS) == OK


func load_bridges() -> bool:
	var f := FileAccess.open("res://temp/puas/streets_bridges.bin", FileAccess.READ)
	if not f or f.get_buffer(4).get_string_from_ascii() != "BR01":
		return false
	if f.get_buffer(64).get_string_from_ascii() != Streets.LIMIT.data.id:
		return false
	var spans := f.get_32()
	var supports := f.get_32()
	for i in spans:
		if not chunk(f,true):
			return false
	for i in supports:
		var dims := f.get_buffer(28).to_float32_array()
		var pier := StaticBody3D.new()
		pier.name = "Pier_%d" % i
		pier.position = Vector3(dims[0],(dims[2]+dims[3])*.5,dims[1])
		pier.rotation.y = dims[6]
		pier.set_meta("surface","concrete")
		pier.add_to_group("city_bridge",true)
		pier.add_to_group("city_pier",true)
		place(pier,host)
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(dims[4],dims[3]-dims[2],dims[5])
		collision.shape = shape
		place(collision,pier)
	print("STREETS SPANS ",spans," piers ",supports)
	return f.get_position() == f.get_length()


func chunk(f: FileAccess, bridge := false) -> bool:
	var xy := f.get_buffer(8).to_int32_array()
	var part_count := f.get_32()
	var mesh := ArrayMesh.new()
	var block := MeshInstance3D.new()
	block.name = ("Span_" if bridge else "Tile_") + "%d_%d" % [xy[0],xy[1]]
	var physical := ArrayMesh.new() if bridge else mesh
	for i in part_count:
		var key := f.get_buffer(16).get_string_from_ascii()
		var n := f.get_32()
		var indices := f.get_32()
		if key not in Streets.FINISH or n < 3 or indices % 3:
			push_error("Unknown street surface or topology " + key)
			return false
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = f.get_buffer(n*12).to_vector3_array()
		arrays[Mesh.ARRAY_NORMAL] = f.get_buffer(n*12).to_vector3_array()
		arrays[Mesh.ARRAY_TEX_UV] = f.get_buffer(n*8).to_vector2_array()
		arrays[Mesh.ARRAY_INDEX] = f.get_buffer(indices*4).to_int32_array()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_name(i,key)
		if bridge and key != "stem":
			physical.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		total += int(indices / 3)
	block.mesh = mesh
	place(block, host)
	var body := StaticBody3D.new()
	body.name = "Street"
	body.set_meta("surface","concrete")
	body.add_to_group("city_bridge" if bridge else "city_surface",true)
	place(body,block)
	var hit := CollisionShape3D.new()
	hit.shape = physical.create_trimesh_shape()
	place(hit,body)
	return hit.shape != null
