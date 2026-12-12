extends SceneTree
## Run inside the target game project; final scenes depend only on game resources.
const Geometry := preload("../../core/geometry.gd")
const Blueprint := preload("../../core/blueprint.gd")
const LayoutValidation := preload("../../core/layout_validation.gd")
const Placement := preload("../../core/placement.gd")
var errors: Array = []
var material_keys: Array = []

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var started := Time.get_ticks_msec()
	var args := OS.get_cmdline_user_args()
	if args.size()!=2:
		_finish(false,["Expected absolute blueprint JSON and new output directory."])
		return
	var path: String = args[1].replace("\\","/").simplify_path()
	var allowed := ProjectSettings.globalize_path("res://tools/building_studio/builds").replace("\\","/").simplify_path()
	if not path.is_absolute_path() or not path.begins_with(allowed+"/") or DirAccess.dir_exists_absolute(path):
		_finish(false,["Prototype output must be a NEW directory under tools/building_studio/builds; existing packages are never replaced."])
		return
	var store := Blueprint.new()
	var source := store.load_file(args[0])
	if not source.ok:
		_finish(false,source.errors)
		return
	var constraints := DPMConfig.shared()
	# Load after autoload startup; --script compiles before Raid's Game dependency exists.
	var raid_script := load("res://scripts/raid/raid.gd")
	var nav: NavigationMesh = raid_script._nav_template()
	var nav_width := 2*ceilf(nav.agent_radius/nav.cell_size)*nav.cell_size+2*nav.cell_size+0.05
	var diagnostics := LayoutValidation.new().check(source.document,constraints.capsule_radius,constraints.stand_height,nav_width)
	if not diagnostics.is_empty():
		_finish(false,diagnostics)
		return
	var geometry := Geometry.new()
	var result := geometry.build(source.document,Callable(self,"_material"))
	if not result.ok or not errors.is_empty():
		if result.has("node"): result.node.free()
		_finish(false,result.errors+errors)
		return
	var building: Node3D = result.node
	var model := geometry.model
	var exterior := Placement.entrances(model)
	var placement := Placement.describe(model, building, exterior)
	Placement.add_markers(building, placement)
	# Prop materials also depend on game autoloads, available after startup.
	var planner = load("res://tools/building_studio/integration/last_haul/furnishings.gd").new()
	var furnishings: Array = planner.populate(geometry,result)
	if not planner.errors.is_empty():
		building.free()
		_finish(false,planner.errors)
		return
	for circulation: Dictionary in source.document.circulation:
		if circulation.kind!="ladder": continue
		var ladder := Node3D.new()
		ladder.set_script(load("res://scripts/world/building_ladder.gd"))
		ladder.name=circulation.id
		ladder.climb_height=model.item(circulation.to_level_id).elevation-model.item(circulation.from_level_id).elevation
		ladder.opening_width=circulation.parameters.get("width",1.4)
		var p: Array = circulation.transform.position
		ladder.position=Vector3(p[0],p[1],p[2])
		ladder.rotation_degrees.y=circulation.transform.rotation_degrees[1]
		building.add_child(ladder)
	var doors := Node3D.new()
	doors.name = "Doors"
	building.add_child(doors)
	for opening: Dictionary in source.document.openings:
		var wall := model.item(opening.wall_id)
		var a := model.point(wall.a)
		var direction := (model.point(wall.b)-a).normalized()
		var p := a+direction*float(opening.offset)
		if opening.kind=="door":
			var door := Node3D.new()
			door.set_script(load("res://scripts/world/building_door.gd"))
			door.name = opening.id
			door.opening_width = opening.width
			door.opening_height = opening.height
			door.position = Vector3(p.x,model.item(wall.level_id).elevation+opening.sill,p.y)
			door.rotation.y = atan2(-direction.y,direction.x)
			doors.add_child(door)
		var marker := Marker3D.new()
		marker.name = "Opening_"+opening.id
		marker.position = Vector3(p.x,model.item(wall.level_id).elevation+opening.sill,p.y)
		marker.set_meta("kind",opening.kind)
		marker.set_meta("element_id",opening.id)
		marker.set_meta("entrance",opening.kind=="door" and exterior.any(func(e): return e.id == opening.id))
		building.add_child(marker)
	_own(building,building)
	var packed := PackedScene.new()
	var code := packed.pack(building)
	if code!=OK:
		building.free()
		_finish(false,[error_string(code)])
		return
	var stage := path+".pending"
	if DirAccess.dir_exists_absolute(stage) or DirAccess.make_dir_recursive_absolute(stage)!=OK:
		building.free()
		_finish(false,["Cannot create fresh staging directory; earlier partial output is retained."])
		return
	code = ResourceSaver.save(packed,stage.path_join("building.tscn"))
	if code!=OK:
		building.free()
		_finish(false,["Cannot save building.tscn: "+error_string(code)+". Staging retained: "+stage],path)
		return
	var saved := store.save_file(stage.path_join("blueprint.json"),source.document)
	if not saved.ok:
		building.free()
		_finish(false,saved.errors+["Staging retained: "+stage],path)
		return
	var metrics := {"build_ms":Time.get_ticks_msec()-started,"scene_bytes":FileAccess.get_file_as_bytes(stage.path_join("building.tscn")).size(),
		"collision_shapes":building.find_children("*","CollisionShape3D",true,false).size(),"triangles":0,"surfaces":0}
	for instance: MeshInstance3D in building.find_children("*","MeshInstance3D",true,false):
		if not instance.mesh: continue
		metrics.surfaces += instance.mesh.get_surface_count()
		metrics.triangles += int(instance.mesh.get_faces().size()/3.0)
	var metadata := {"schema_version":2,"blueprint_schema_version":source.document.schema_version,"building_id":source.document.id,
		"metrics":metrics,"blueprint_sha256":FileAccess.get_sha256(stage.path_join("blueprint.json")),
		"name": source.document.name, "seed":source.document.seed,"source_sha256":JSON.stringify(source.document,"",true,true).sha256_text(),
		"scene_sha256":FileAccess.get_sha256(stage.path_join("building.tscn")), "approval":"pending_developer_review",
		"prototype":true,"runtime_dependency":"Last Haul game resources only","geometry_cells":result.cells,
		"levels":source.document.levels,"rooms":source.document.rooms,"construction_profiles":source.document.material_profiles,
		"placement": placement, "furnishings": furnishings, "conditions":source.document.conditions}
	var file := FileAccess.open(stage.path_join("metadata.json"),FileAccess.WRITE)
	if file!=null:
		file.store_string(JSON.stringify(metadata,"\t"))
		file.flush()
		code = file.get_error()
		file.close()
	else: code = ERR_CANT_CREATE
	if code==OK:
		file = FileAccess.open(stage.path_join("validation.json"),FileAccess.WRITE)
		if file!=null:
			file.store_string(JSON.stringify({"source_errors":diagnostics,"controller_radius":constraints.capsule_radius,"controller_height":constraints.stand_height,"gameplay":"requires_isolated_scene_test","approval":"pending_developer_review"},"\t"))
			file.flush()
			code = file.get_error()
			file.close()
		else: code = ERR_CANT_CREATE
	if code==OK: code = _material_pack(stage)
	if code==OK: code = DirAccess.rename_absolute(stage,path)
	building.free()
	_finish(code==OK,[] if code==OK else [error_string(code)+". Staging retained: "+stage],path)

func _material(key: String) -> Material:
	if key not in material_keys: material_keys.append(key)
	if PbrLib.parse(key).is_empty():
		errors.append("Unknown material key: "+key)
		return null
	return Mats.still(key)

func _own(node: Node, owner_node: Node) -> void:
	for child in node.get_children():
		child.owner = owner_node
		_own(child,owner_node)

func _material_pack(stage: String) -> Error:
	var resource := Resource.new()
	var materials := {}
	for key: String in Geometry.ROLES.values():
		if key not in material_keys: material_keys.append(key)
	for key: String in material_keys: materials[key] = _material(key)
	resource.set_meta("materials",materials)
	var cache := stage.path_join("materials.res")
	var result := ResourceSaver.save(resource,cache)
	if result!=OK: return result
	var pack := PCKPacker.new()
	result = pack.pck_start(stage.path_join("preview_materials.pck"))
	if result!=OK: return result
	result = pack.add_file("res://studio_bridge/materials.res",cache)
	var paths: Array = ["res://shaders/pbr.gdshader","res://shaders/pbr_glass.gdshader","res://shaders/psx.gdshaderinc",PbrLib.WEAR]
	for key: String in materials:
		var parsed := PbrLib.parse(key)
		var family: Dictionary = PbrLib.data().families[parsed.family]
		if family.has("maps"):
			for channel in ["albedo","normal","orm"]:
				var path := "res://assets/materials/%s/%s_%s.jpg" % [family.maps,family.maps,channel]
				if path not in paths: paths.append(path)
		for parameter: Dictionary in materials[key].shader.get_shader_uniform_list():
			var value: Variant = materials[key].get_shader_parameter(parameter.name)
			if value is Texture2D and value.resource_path.begins_with("res://") and value.resource_path not in paths:
				paths.append(value.resource_path)
	for path: String in paths:
		if result!=OK: return result
		result = pack.add_file(path,ProjectSettings.globalize_path(path))
		if result!=OK: return result
		if FileAccess.file_exists(path+".import"):
			result = pack.add_file(path+".import",ProjectSettings.globalize_path(path+".import"))
			if result!=OK: return result
			var config := ConfigFile.new()
			if config.load(path+".import")!=OK: return ERR_FILE_CORRUPT
			for option in config.get_section_keys("remap"):
				if option=="path" or option.begins_with("path."):
					var artifact: String = config.get_value("remap",option)
					result = pack.add_file(artifact,ProjectSettings.globalize_path(artifact))
					if result!=OK: return result
	if result!=OK: return result
	result = pack.flush()
	DirAccess.remove_absolute(cache)
	return result

func _finish(ok: bool, issues: Array, output := "") -> void:
	print("BUILDING_EXPORT ",JSON.stringify({"ok":ok,"errors":issues,"output":output}))
	quit(0 if ok else 1)
