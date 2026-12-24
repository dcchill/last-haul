extends "res://scripts/world/puas/city_runtime.gd"
## Inspect joint-camera candidates on their actual, unmodified deployment.
var _space: PhysicsDirectSpaceState3D
var _capsule := PhysicsShapeQueryParameters3D.new()
var _rows := {}


func _owner(node: Node) -> String:
	for id: String in buildings:
		if buildings[id].host.is_ancestor_of(node):
			return id
	return str(get_path_to(node))


func _ray(a: Vector3, b: Vector3) -> Dictionary:
	return _space.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,DPMEnv.WORLD_AND_DOORS,[player.get_rid()]))


func _check(host: Node3D, pose: Array, standing: bool) -> Dictionary:
	var origin := host.to_global(Vector3(pose[0],pose[1],pose[2]))
	var target := host.to_global(Vector3(pose[3],pose[4],pose[5]))
	var hit := _ray(origin,target)
	var row := {"intercept":_owner(hit.collider) if hit else "",
		"remaining":snappedf(hit.position.distance_to(target),.01) if hit else 0.}
	if not standing:
		return row
	var foot := origin-Vector3.UP*1.63
	var support := _ray(foot+Vector3.UP*.4,foot-Vector3.UP*.4)
	row["support"] = not support.is_empty() and support.normal.y>=.75 and absf(support.position.y-foot.y)<.075
	_capsule.transform.origin = foot + Vector3.UP
	var contacts := []
	for contact: Dictionary in _space.intersect_shape(_capsule,5):
		contacts.append(_owner(contact.collider))
	row["contacts"] = contacts
	var map := get_world_3d().navigation_map
	var nearest := player.global_position
	var at := "start"
	for key: String in buildings:
		var lot: Dictionary = buildings[key]
		if lot.plan.access not in ["full","partial"]:
			continue
		var position: Vector3 = lot.host.to_global(point(lot.plan.spawn))
		if position.distance_to(foot)<nearest.distance_to(foot):
			nearest = position
			at = key
	var path := routes.path(map,nearest,foot)
	row["from"] = at
	row["nav"] = not path.is_empty() and path[-1].distance_to(foot)<.46
	row["near"] = snappedf(NavigationServer3D.map_get_closest_point(map,foot).distance_to(foot),.01)
	return row


func _photograph() -> void:
	if DisplayServer.get_name()!="headless" or not _capture:
		_reject("Run the candidate inspection headlessly")
		return
	await get_tree().physics_frame
	_space = get_world_3d().direct_space_state
	var capsule := CapsuleShape3D.new()
	capsule.radius = .34
	capsule.height = 1.8
	_capsule.shape = capsule
	_capsule.collision_mask = DPMEnv.WORLD_AND_DOORS
	_capsule.exclude = [player.get_rid()]
	var draft: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://.godot/joint_draft.json"))
	for key: String in draft:
		var host: Node3D = buildings[key].host
		for id: String in draft[key]:
			var row: Dictionary = draft[key][id]
			var checks := {"original":_check(host,row.original,false)}
			if row.has("primary"):
				checks["primary"] = _check(host,row.primary,row.kind in ["elevation","approach"])
			if row.has("second"):
				checks["second"] = _check(host,row.second,row.kind=="blind")
			_rows[key+"/"+id] = checks
	print("CITY joint ",JSON.stringify(_rows))
	var tree := get_tree()
	tree.create_timer(.25).timeout.connect(tree.quit)
	queue_free()
