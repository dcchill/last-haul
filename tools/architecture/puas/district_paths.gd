extends "res://scripts/world/puas/city_runtime.gd"
## Test both directions between all registered exterior insertion points.
## The longer independent query is diagnostic only. It cannot pass the test.

func _photograph() -> void:
	if DisplayServer.get_name()!="headless" or not _capture:
		_reject("Use the headless district path probe")
		return
	await get_tree().physics_frame
	var map := get_world_3d().navigation_map
	var positions := {}
	var doors := 0
	for key: String in buildings:
		var row: Dictionary = buildings[key]
		if row.plan.has("spawn"):
			positions[key] = row.host.to_global(point(row.plan.spawn))
		for portal: Dictionary in row.plan.openings:
			doors += int(portal.state in ["conditional","operable"])
	var fallback := NavigationPathQueryParameters3D.new()
	fallback.map = map
	var limit := fallback.path_search_max_polygons
	fallback.path_search_max_polygons = nav_polygon_count()+doors+1
	var independent := NavigationPathQueryResult3D.new()
	var partial := []
	var missing := []
	var checked := 0
	var farthest := 0.
	for from_id: String in positions:
		for to_id: String in positions:
			if from_id==to_id:
				continue
			var start: Vector3 = positions[from_id]
			var target: Vector3 = positions[to_id]
			var path := routes.path(map,start,target)
			checked += 1
			farthest = maxf(farthest,start.distance_to(target))
			if not path.is_empty() and path[-1].distance_to(target)<.64:
				continue
			var pair := [from_id,to_id,snappedf(start.distance_to(target),.1)]
			partial.append(pair)
			fallback.start_position = start
			fallback.target_position = target
			NavigationServer3D.query_path(fallback,independent)
			if independent.path.is_empty() or independent.path[-1].distance_to(target)>=.64:
				missing.append(pair)
	print("CITY district routes ",JSON.stringify({"checked":checked,"origins":positions.keys(),"partial":partial,
		"disconnected":missing,"greatest_distance_m":snappedf(farthest,.1),"configured":routes.search_polygons,
		"native_default":limit,"polygons":nav_polygon_count(),"doors":doors}))
	var tree := get_tree()
	tree.create_timer(.25).timeout.connect(tree.quit.bind(0 if partial.is_empty() else 1))
	queue_free()
