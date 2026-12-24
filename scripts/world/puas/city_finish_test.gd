extends SceneTree
## Headless source check. No site scenes, room data or manifests are written.
var Finish: GDScript
var Access: GDScript
var Interior: GDScript
var Regional: GDScript
var _models := {}
var _expected := {}
var _labels := 0
var _handles := 0
var _gates := 0
var _enabled := "city-original-finishes" not in OS.get_cmdline_user_args()
var _banks := {}
var _cache := {}


func _initialize() -> void:
	_run.call_deferred()


func _leaves(host: Node3D, plan: Dictionary) -> bool:
	if not Access.doors(host,plan):
		return false
	var before := _handles
	for door in host.get_children():
		if not door.has_meta("portal"):
			continue
		_handles += 1
		if door.locked:
			_gates += 1
		var mesh := door.panel.get_node("KitLeaf/Body") as MeshInstance3D
		if not _door_test(plan,door):
			return false
		for slot in 2:
			var mat := mesh.get_active_material(slot) as ShaderMaterial
			if not mat or mat.shader.resource_path.ends_with("city_leaf.gdshader") != _enabled:
				return false
			if _enabled and (mat.get_shader_parameter("plate") != (slot == 1)
				or mat.get_shader_parameter("service") != (door.get_meta("portal") == "delivery")
				or mesh.mesh.surface_get_material(slot) == mat):
				return false
	return _handles-before == plan.openings.filter(
		func(o): return o.kind == "door" and o.state in ["operable","conditional"]).size()


func _count(valley, asset: String) -> void:
	if not asset.begins_with("valley_props/"):
		return
	var mesh: Mesh = valley.meshes[asset.get_slice("/",1)]
	for slot in mesh.get_surface_count():
		var mat := mesh.surface_get_material(slot) as StandardMaterial3D
		if mat and mat.resource_name == "transfer":
			_expected[mesh.resource_name] = _expected.get(mesh.resource_name,0) + 1


func _check_fittings(shop) -> bool:
	if not shop.finish():
		return false
	for n in shop._root.find_children("*","GeometryInstance3D",true,false):
		var mesh: Mesh
		var count := 1
		if n is MultiMeshInstance3D:
			mesh = n.multimesh.mesh
			count = n.multimesh.instance_count
		elif n is MeshInstance3D:
			mesh = n.mesh
		else:
			continue
		for slot in mesh.get_surface_count():
			var mat := mesh.surface_get_material(slot) as StandardMaterial3D
			if not mat or mat.resource_name != "transfer":
				continue
			var target: String = Finish.PRINT.resource_path if _enabled else Finish.OLD
			if not mat.albedo_texture or mat.albedo_texture.resource_path != target:
				return false
			_models[mesh.resource_name] = _models.get(mesh.resource_name,0) + count
			_labels += count
	return true


func _run() -> void:
	Regional = load("res://scripts/world/terrain/cove_fittings.gd")
	Interior = load("res://scripts/world/puas/city_furnish.gd")
	Access = load("res://scripts/world/puas/city_access.gd")
	Finish = load("res://scripts/world/puas/city_finish.gd")
	var stage: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/puas/richmond/stage.json"))
	var valley = Finish.valley()
	var gates := 0
	for key in stage.properties:
		var host := Node3D.new()
		root.add_child(host)
		var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(
				"res://assets/puas/downtown/" + key + ".json"))
		if plan.access == "conditional":
			gates += 1
		var ok := _leaves(host,plan)
		if ok and not plan.fixtures.is_empty():
			var shop = Interior.Installation.new()
			shop.family = plan.archetype
			shop._libraries = _banks
			shop._coated = _cache
			for f in plan.fixtures:
				_count(valley,f.asset)
				for item in f.stock:
					_count(valley,item[0])
				if not shop.install(f):
					ok = false
					break
			if ok:
				ok = _check_fittings(shop)
			shop._root.free()
		host.free()
		if not ok:
			push_error("Unresolved print or door at "+key)
			quit(1)
			return
	if _enabled and (ResourceLoader.has_cached(Finish.OLD) or Regional.cache.has("valley_props")):
		push_error("Unexpected original transfer sheet")
		quit(1)
		return
	if ResourceLoader.exists(Finish.OLD):
		var regional := Regional.acquire("valley_props").palette["transfer"] as StandardMaterial3D
		if regional.albedo_texture.resource_path != Finish.OLD or (_enabled and valley.palette.transfer == regional):
			quit(1)
			return
	print("Richmond finishes ",_enabled," with ",_labels," labels from ",_models.size(),
		" models, ",_handles," door leaves, ",_gates," locked. ", _models.keys())
	if _models.is_empty() \
			or _models != _expected or _gates != gates:
		quit(1)
		return
	quit(0)


func _door_test(plan: Dictionary, door) -> bool:
	var op: Dictionary = plan.openings.filter(func(q): return q.id == door.get_meta("portal")).front()
	var destination: Dictionary = plan.rooms.filter(func(q): return q.id == op.b).front()
	var east_west: bool = op.wall in ["east","west"]
	var side := 1. if destination.rect[0 if east_west else 1] > op.at[0 if east_west else 2] else -1.
	var leaf := door.panel.get_node("KitLeaf") as Node3D
	var trim := leaf.get_node("Hardware") as MeshInstance3D
	var body := leaf.get_node("Body") as MeshInstance3D
	var bounds := leaf.transform * body.get_aabb()
	var bracket := leaf.transform * trim.transform * trim.get_aabb()
	for envelope: AABB in [bounds,bracket]:
		if envelope.position.x<0. or envelope.position.y<0. or envelope.end.x>door.width \
				or envelope.end.y>door.height or envelope.size.z>.16:
			print("bad bounds ",op.id,envelope,door.width,door.height)
			return false
	var shape: Array = door.panel.find_children("*","CollisionShape3D",true,false)
	if shape.size() != 1 or not shape[0].shape is BoxShape3D:
		return false
	var dim: Vector3 = shape[0].shape.size
	if (dim-Vector3(op.width-.04,op.height-.04,.06)).length() > .0001:
		return false
	var reach := -1.
	for i in trim.mesh.get_surface_count():
		for v: Vector3 in trim.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
			if abs(v.x-1.4)<.031 and abs(v.y-1.24)<.016:
				reach = maxf(reach,side*(trim.transform*v).z)
	if _enabled and reach<.073:
		print("bad turn ",plan.id,"/",op.id," ",side," ",reach)
		return false
	return true
