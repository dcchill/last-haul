extends SceneTree
## Check a packed static kit after Godot import. Bounds are local, in metres.
## godot --headless --script tools/assets/check_import.gd -- res://.../budgets.json
var errors := PackedStringArray()
var maps := {}
var totals := {"triangles":0,"slots":0,"instances":0}


func _check(ok: bool, what: String) -> void:
	if not ok:
		errors.append(what)


func _inspect(node: MeshInstance3D, limits: Dictionary) -> Dictionary:
	var mesh := node.mesh as ArrayMesh
	var bounds := mesh.get_aabb()
	var label := str(node.name)
	var slots := mesh.get_surface_count()
	var report := {"triangles":0,"vertices":0,"slots":slots,"levels":[],"last_triangles":0,
		"size":str(bounds.size),"alpha_slots":0,"maps":[],"instances":limits.count}
	var surfaces := mesh._get_surfaces()
	_check(node.transform.is_equal_approx(Transform3D.IDENTITY),label+" unapplied transform")
	_check(slots<=limits.slots,label+" slots")
	for axis in 3:
		_check(absf(bounds.size[axis]-limits.size[axis])<.005,label+" size "+str(axis))
	for i in slots:
		var mat := mesh.surface_get_material(i) as StandardMaterial3D
		var vertices := mesh.surface_get_array_len(i)
		var count := mesh.surface_get_array_index_len(i)
		var near := (count if count>0 else vertices)/3
		report.vertices += vertices
		report.triangles += near
		# The serialized LOD array pairs screen error with index buffers.
		var lods: Array = surfaces[i].get("lods",[])
		report.levels.append(lods.size()/2)
		if lods.is_empty():
			report.last_triangles += near
		else:
			var indices: PackedByteArray = lods.back()
			report.last_triangles += indices.size()/(2 if vertices<=65536 else 4)/3
		_check(mat!=null,label+" material "+str(i))
		if not mat:
			continue
		if mat.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED:
			report.alpha_slots += 1
		for channel in BaseMaterial3D.TEXTURE_MAX:
			var tex := mat.get_texture(channel)
			if not tex:
				continue
			var path := tex.resource_path
			_check(ResourceLoader.exists(path),label+" dependency "+path)
			var limit: int = limits.get("shared",{}).get(path.get_file(),limits.map)
			_check(maxi(tex.get_width(),tex.get_height())<=limit,label+" size "+path)
			if path not in maps:
				var config := ConfigFile.new()
				_check(config.load(path+".import")==OK and config.get_value("params","mipmaps/generate",false),label+" mipmaps "+path)
				maps[path] = tex
			_check(maps[path]==tex,label+" duplicate "+path)
			if not report.maps.has(path):
				report.maps.append(path)
	_check(report.triangles<=limits.triangles,label+" triangles")
	_check(report.last_triangles<report.triangles,label+" missing reductions")
	totals.instances += int(limits.count)
	for key in ["triangles","slots"]:
		totals[key] += int(report[key])*int(limits.count)
	return report


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=1:
		printerr("Supply one kit budget JSON path")
		quit(2)
		return
	var spec: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	var root: Node3D = load(spec.asset).instantiate()
	_check(root.find_children("*","CollisionObject3D",true,false).is_empty(),"unexpected imported collider")
	var parts := {}
	for node: MeshInstance3D in root.find_children("*","MeshInstance3D",true,false):
		var key := str(node.name)
		_check(spec.parts.has(key) and not parts.has(key),key+" unexpected or duplicate")
		if spec.parts.has(key):
			parts[key] = _inspect(node,spec.parts[key])
	_check(parts.size()==spec.parts.size(),"missing kit member")
	root.free()
	print("KIT ",JSON.stringify({"parts":parts,"totals":totals,"textures":maps.size(),"errors":errors}))
	quit(0 if errors.is_empty() else 1)
