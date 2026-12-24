extends SceneTree
## Developer-only cache. Keep the importer’s own LOD chain, original surfaces
## and exact packed vertices. Collision, doors and PEDS live outside this cache.
const CityLOD := preload("res://scripts/world/puas/city_lod.gd")
const REGISTER := preload("res://data/puas/richmond/stage.json")
var _manifest := {}
var _packets := {}
var _reused := 0
var _before := 0
var _after := 0
var _groups := 0
var _triangles := 0
var _kept := 0


func _initialize() -> void:
	if not OS.has_feature("editor") or DirAccess.make_dir_recursive_absolute(
		ProjectSettings.globalize_path(CityLOD.CACHE)) != OK:
		push_error("Local Godot import cache unavailable")
		quit(1)
		return
	var previous := {}
	var index := CityLOD.CACHE+"index.json"
	var version := FileAccess.get_sha256(get_script().resource_path)
	if FileAccess.file_exists(index) and "rebuild" not in OS.get_cmdline_user_args():
		var record = JSON.parse_string(FileAccess.get_file_as_string(index))
		if record is Dictionary and record.get("generator") == version:
			previous = record
	for id: String in REGISTER.data.properties:
		if not _write(id,previous):
			push_error("Failed to derive imported levels for " + id)
			quit(1)
			return
	_manifest.generator = version
	_manifest.packets = _packets
	var file := FileAccess.open(index+".tmp",FileAccess.WRITE)
	if not file:
		push_error("Could not save the local skyline index")
		quit(1)
		return
	file.store_string(JSON.stringify(_manifest,"\t"))
	file.close()
	if DirAccess.rename_absolute(ProjectSettings.globalize_path(index+".tmp"),
			ProjectSettings.globalize_path(index))!=OK:
		push_error("Could not replace the skyline index")
		quit(1)
		return
	print("CITY skyline ",JSON.stringify({"properties":REGISTER.data.properties.size(),
		"groups":_groups,"reused":_reused,"source_bytes":_before,"far_bytes":_after,
		"source_primary":_triangles,"far_primary":_kept}))
	quit()


func _write(id: String, previous: Dictionary) -> bool:
	var path := CityLOD.PATH+id
	var dest := CityLOD.CACHE+id+".scn"
	var spec: Dictionary = load(path+".assembly.json").data
	if FileAccess.get_sha256(path+".glb") != spec.geometry_sha256:
		return false
	_manifest[id] = CityLOD.signature(id,spec)
	var prior: Dictionary = previous.get("packets",{}).get(id,{})
	if previous.get(id) == _manifest[id] and prior.has_all(["groups","before","after","triangles","kept","sha256"]) \
			and FileAccess.file_exists(dest) and FileAccess.get_sha256(dest)==prior.sha256:
		_packets[id] = prior
		_reused += 1
		_groups += int(prior.groups)
		_before += int(prior.before)
		_after += int(prior.after)
		_triangles += int(prior.triangles)
		_kept += int(prior.kept)
		return true
	var packet := {"groups":_groups,"before":_before,"after":_after,"triangles":_triangles,"kept":_kept}
	var original := ResourceLoader.load(path+".glb","PackedScene") as PackedScene
	if not original:
		return false
	var source := original.instantiate()
	var root := Node3D.new()
	root.set_meta("source",_manifest[id])
	var expected: Array = spec.groups.duplicate()
	var ok := true
	for part: MeshInstance3D in source.find_children("*","MeshInstance3D",true,false):
		var scale := part.transform.basis.get_scale().abs()
		var units := maxf(scale.x,maxf(scale.y,scale.z))
		if not expected.has(str(part.name)) or not part.mesh is ArrayMesh or units<=0.:
			ok = false
			break
		expected.erase(str(part.name))
		var mesh := _strip(part.mesh,0. if part.name == &"Shell" else CityLOD.ERROR/units)
		if not mesh:
			ok = false
			break
		var child := MeshInstance3D.new()
		child.name = part.name
		child.transform = part.transform
		child.mesh = mesh
		root.add_child(child)
		child.owner = root
		_groups += 1
	source.free()
	var packed := PackedScene.new()
	ok = ok and expected.is_empty() and packed.pack(root)==OK
	root.free()
	var temp := CityLOD.CACHE+id+".preparing.scn"
	if not ok or ResourceSaver.save(packed,temp,ResourceSaver.FLAG_COMPRESS)!=OK:
		return false
	if DirAccess.rename_absolute(ProjectSettings.globalize_path(temp),ProjectSettings.globalize_path(dest))!=OK:
		return false
	_packets[id] = {"groups":_groups-packet.groups,"before":_before-packet.before,"after":_after-packet.after,
		"triangles":_triangles-packet.triangles,"kept":_kept-packet.kept,"sha256":FileAccess.get_sha256(dest)}
	return true


static func _size(info: Dictionary) -> int:
	var size: int = info.vertex_data.size()+info.get("attribute_data",[]).size()+info.get("index_data",[]).size()
	var levels: Array = info.get("lods",[])
	for i in range(1,levels.size(),2):
		size += levels[i].size()
	return size


func _strip(original: ArrayMesh, error: float) -> ArrayMesh:
	var surfaces: Array = original.get("_surfaces")
	for info: Dictionary in surfaces:
		if info.primitive != Mesh.PRIMITIVE_TRIANGLES or info.get("index_count",0)<=0 \
				or not info.get("material") or info.material.resource_name.is_empty():
			return null
		_before += _size(info)
		_triangles += int(info.index_count)/3
		var lods: Array = info.get("lods",[])
		var cursor := 0
		while cursor+1<lods.size() and lods[cursor] <= error:
			cursor += 2
		if cursor:
			info.index_data = lods[cursor-1]
			info.index_count = info.index_data.size() / (2 if info.vertex_count<=65536 else 4)
			info.lods = lods.slice(cursor)
			if not _cut(info):
				return null
		var mat := StandardMaterial3D.new()
		mat.resource_name = info.material.resource_name
		info.material = mat
		_kept += int(info.index_count)/3
		_after += _size(info)
	if original.shadow_mesh:
		for info: Dictionary in original.shadow_mesh.get("_surfaces"):
			_before += _size(info)
	var distant := ArrayMesh.new()
	distant.set("_surfaces",surfaces)
	if distant.get_surface_count()!=surfaces.size() or not distant.get_aabb().is_equal_approx(original.get_aabb()):
		return null
	return distant


# Imported static mesh buffers hold position, normal/tangent and attribute
# streams separately. Preserve the importer’s order and quantization. Retain
# every vertex referenced at any remaining level, including coarse-only ones.
static func _cut(record: Dictionary) -> bool:
	var n: int = record.vertex_count
	if RenderingServer.mesh_surface_get_format_skin_stride(record.format,n) or not record.has("attribute_data"):
		return false
	var positions := RenderingServer.mesh_surface_get_format_vertex_stride(record.format,n)/4
	var normals := RenderingServer.mesh_surface_get_format_normal_tangent_stride(record.format,n)/4
	var attrs := RenderingServer.mesh_surface_get_format_attribute_stride(record.format,n)/4
	var vertices: PackedInt32Array = record.vertex_data.to_int32_array()
	var values: PackedInt32Array = record.attribute_data.to_int32_array()
	if vertices.size() != (positions+normals)*n or values.size()!=attrs*n:
		return false
	var buffers: Array = [record.index_data]
	var levels: Array = record.get("lods",[])
	for i in range(1,levels.size(),2):
		buffers.append(levels[i])
	var lookup := PackedInt32Array()
	lookup.resize(n)
	var old := 2 if n<=65536 else 4
	for data: PackedByteArray in buffers:
		for i in range(0,data.size(),old):
			var v := data.decode_u16(i) if old == 2 else data.decode_u32(i)
			if v>=n:
				return false
			lookup[v] = 1
	var count := 0
	for i in n:
		if lookup[i]:
			lookup[i] = count
			count += 1
		else:
			lookup[i] = -1
	if count == n:
		return true
	for i in n:
		var j := lookup[i]
		if j<0:
			continue
		for k in positions:
			vertices[j*positions+k] = vertices[i*positions+k]
		for k in attrs:
			values[j*attrs+k] = values[i*attrs+k]
	for i in n:
		var j := lookup[i]
		if j<0:
			continue
		for k in normals:
			vertices[count*positions+j*normals+k] = vertices[n*positions+i*normals+k]
	vertices.resize(count*(positions+normals))
	values.resize(count*attrs)
	var step := 2 if count <= 65536 else 4
	for data: PackedByteArray in buffers:
		var cursor := 0
		for i in range(0,data.size(),old):
			var v := data.decode_u16(i) if old==2 else data.decode_u32(i)
			if step == 2:
				data.encode_u16(cursor,lookup[v])
			else:
				data.encode_u32(cursor,lookup[v])
			cursor += step
		data.resize(cursor)
	record.vertex_data = vertices.to_byte_array()
	record.attribute_data = values.to_byte_array()
	record.vertex_count = count
	return true
