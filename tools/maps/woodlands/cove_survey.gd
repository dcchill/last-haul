extends "res://tools/architecture/survey.gd"
## Supplement the fixed farmhouse views with lot-relative cameras. This
## reuses the live zone factory, seed, dressing and presets of the main survey.
func _frames(id: String, dir: String) -> void:
	if id != "woodlands":
		return
	var camera := Camera3D.new()
	add_child(camera)
	camera.fov = 67
	camera.far = 8500
	camera.current = true
	zone.light_for_hour(23. if args.has("night") else 18.28 if args.has("evening") else 9.7)
	if args.has("paths"):
		_check_paths(zone.get_node("Settlements/Farmhouse"))
	for parent in ["Settlements", "Valley"]:
		for lot in zone.get_node(parent).get_children():
			if lot.get_script() != COVE:
				continue
			var key: String = lot.title.to_snake_case()
			if not (args.has("all") or args.has(key)):
				continue
			if args.has("settle"):
				# A move of several kilometres can leave the coarse ground mesh
				# under this camera while the nearby tile is still being built.
				zone.terrain._show_ground(Vector2(lot.position.x,lot.position.z),DemTerrain.SPLIT)
			var w: float = lot.w
			var d: float = lot.d
			var front := maxf(w*1.6, 6.0)
			var views := {
				"approach": [w*1.36,1.62,d+front,0,2,d*.36],
				"front": [0,1.68,d+front,0,2.3,d],
				"rear": [-w*.8,1.63,-d-front,0,2.02,-d],
				"side": [w+maxf(d*1.6,6.),1.63,d*.56,w,2.35,0],
				"roof": [w*.93,maxf(w,d)*2.7+4,d*1.64,0,1.5,0],
			}
			if lot.opened:
				views["entry"] = [.6,1.64,d+3.81,0,1.31,d]
				views["inside"] = [.19,1.63,d-1.19,-w*.51,1.22,-d*.51]
				views["reverse"] = [-.26,1.65,-d*.6,w*.47,1.22,d*.41]
			if lot.home:
				views["gallery"] = [.85,1.62,-d+.74,2.4,1.1,-d-1.92]
				views["porch"] = [1.32,1.65,d+.69,-3.45,1.18,d+.91]
				views["washroom"] = [2.03,1.62,-4.04,4.55,1.08,-4.11]
				views["landing"] = [4.5,4.6,d+1.21,1.37,4.25,d+1.09]
				views["study"] = [-.42,4.6,.79,-3.51,4.11,4.69]
				views["seeds"] = [1.4,1.61,-6.53,4.23,1.05,-7.67]
			for kind: String in views:
				var path := dir+key+"_"+kind+".jpg"
				var view: Array = views[kind]
				camera.position = lot.to_global(Vector3(view[0],view[1],view[2]))
				camera.look_at(lot.to_global(Vector3(view[3],view[4],view[5])))
				zone.grade.snap()
				for frame in 24:
					await RenderingServer.frame_post_draw
				if get_viewport().get_texture().get_image().save_jpg(path,.88) != OK:
					push_error(path)
					errors += 1
				print("COVE ",path)
	camera.free()

func _check_paths(house: Node3D) -> void:
	# Foot positions in the local frame. Verify floors and an adult capsule at
	# each transition in addition to the live player stair and route suite.
	var space := get_world_3d().direct_space_state
	var capsule := CapsuleShape3D.new()
	capsule.radius = .32
	capsule.height = 1.78
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = capsule
	query.collision_mask = 1
	var count := 0
	for segment in [
		[Vector3(1.,0,-1.),Vector3(1.,0,-6.9)],
		[Vector3(1.,0,-4.),Vector3(3.85,0,-4.)],
		[Vector3(1.,0,-6.9),Vector3(4.42,0,-6.9)],
		[Vector3(4.48,3,3.43),Vector3(4.48,3,6.57)],
		[Vector3(4.48,3,6.57),Vector3(1.91,3,6.57)],
	]:
		var samples := ceili(segment[0].distance_to(segment[1])/.16)
		for i in range(samples+1):
			var pos: Vector3 = segment[0].lerp(segment[1],float(i)/samples)
			var at := house.to_global(pos)
			var floor_ray := PhysicsRayQueryParameters3D.create(at+Vector3.UP*.11,at-Vector3.UP*.06,1)
			query.transform.origin = at+Vector3.UP*.933
			if space.intersect_ray(floor_ray).is_empty() or not space.intersect_shape(query,1).is_empty():
				push_error("Farmhouse path blocked or unsupported at "+str(pos))
				errors += 1
			count += 1
	print("FARMHOUSE samples ",count," failures ",errors)
