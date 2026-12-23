extends "res://tools/architecture/survey.gd"
## Blackwater seed-one room check. Use -- ../../.godot/black-parlor/day photos everglades
## Add night, torch or fog for the same cameras in adverse conditions.
## Use detail for close views, profile for 120 frame samples, check for the ledger.
## Building local metres, eye X/Z, target X/Y/Z above the finished floor.
const ROOMS := {
	"family_cabin": {
		"packed":[-4.5,.8,-7.,.65,-2.3],
		"door":[-5.51,-5.1,-6.55,.64,-2.19],
		"quilt":[-6.91,-4.72,-5.67,.61,-2.71],
		"table":[-6.97,-1.01,-8.,.45,-1.9],
		"reading":[-7.18,-.29,-9.36,.61,-.51],
		"bedroom":[2.96,.83,5.56,.6,1.46],
		"bedside":[6.75,.89,5.56,.62,1.46]
	},
	"gulf_lodge": {
		"arrivals":[-16.1,6.7,-20.,.64,5.53],
		"desk":[-18.32,3.64,-20.91,.61,6.19],
		"table":[-18.03,5.76,-19.4,.43,5.6],
		"room2":[-.87,4.75,-1.33,.73,8.3],
		"seat2":[-.57,6.29,-1.,.61,8.39],
		"room4":[13.66,4.84,10.64,.71,6.2],
		"seat4":[11.49,4.47,10.11,.58,5.94],
		"room5":[19.28,6.41,17.43,.74,4.2],
		"seat5":[18.94,4.99,17.39,.63,3.94]
	},
	"ranger_station": {
		"mess":[7.5,-6.71,10.,.67,-2.65],
		"break":[9.26,-4.38,10.,.64,-2.55]
	},
	"cold_store": {
		"manager":[.43,24.59,3.47,.65,22.34],
		"lounge":[2.53,22.95,5.44,.69,23.21],
		"table":[3.53,21.01,2.9,.43,21.8],
		"chair":[1.42,22.32,.29,.64,21.19]
	},
	"bait_marina": {
		"office":[11.1,-3.99,14.69,.8,-1.71],
		"chair":[14.48,-2.21,15.09,.66,-.57]
	},
	"headquarters": {
		"staff":[-23.62,8.98,-21.03,.75,5.14],
		"rest":[-22.98,4.29,-21.,.66,5.],
		"director":[33.29,11.2,36.44,.68,12.73],
		"sofa":[35.92,13.89,37.88,.58,13.01],
		"dispatch":[28.53,10.95,31.03,.77,13.94],
		"chair":[29.45,13.12,31.19,.66,13.57]
	}
}

const DETAILS := {
	"family_cabin":{
		"quilt":[-5.38,-3.64,-5.65,.65,-2.7],
		"paint":[-7.18,-1.63,-8.,.43,-1.9],
		"rocker":[-8.42,-.49,-9.36,.64,-.51],
		"oval":[5.68,.52,5.57,.63,1.46]
	},
	"gulf_lodge":{
		"settee":[-19.96,6.66,-20.86,.59,6.08],
		"walnut":[-18.58,5.68,-19.4,.43,5.6],
		"club":[-1.19,7.42,-1.03,.57,8.36]
	},
	"cold_store":{
		"tufting":[4.52,23.65,5.46,.56,23.37],
		"inlay":[3.68,21.64,2.9,.43,21.8],
		"swivel":[.85,21.98,.3,.62,21.2]
	},
	"headquarters":{"arms":[36.96,13.32,37.9,.56,13.]}
}

func _frames(id: String, dir: String) -> void:
	assert(id=="everglades")
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 67
	cam.far = 8500
	cam.current = true
	if args.has("fog"):
		zone.conditions.weather = "fog"
		zone.grade.base_density = .028
	zone.light_for_hour(23. if args.has("night") or args.has("torch") else 18.28 if args.has("evening") else 9.7)
	if args.has("torch"):
		var light := SpotLight3D.new()
		light.light_energy = 4.
		light.spot_range = 21.
		light.spot_angle = 28.
		light.shadow_enabled = true
		cam.add_child(light)
	var csv := FileAccess.open(dir+"frames.csv",FileAccess.WRITE)
	csv.store_line("view,calls,primitives,mean_ms,p95_ms,p99_ms,worst_ms,frames")
	var scope := PhysicsShapeQueryParameters3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = .32
	shape.height = 1.76
	scope.shape = shape
	scope.collision_mask = 1
	var views := DETAILS if args.has("detail") else ROOMS
	for b: MapBuilding in zone.find_children("*","MapBuilding",true,false):
		var key := b.scene_file_path.get_file().get_basename()
		if not views.has(key) or (args.has("pilot") and key!="family_cabin"):
			continue
		for label: String in views[key]:
			var v: Array = views[key][label]
			var floor_y := 4.24 if key=="headquarters" else .06
			var eye := Vector3(v[0],floor_y+1.62,v[1])
			var view := key+"_"+label
			scope.transform = Transform3D(Basis.IDENTITY,b.to_global(eye-Vector3.UP*.68))
			for hit in get_world_3d().direct_space_state.intersect_shape(scope):
				print("OCCUPIED ",view," ",hit.collider.get_path())
				errors += 1
			cam.global_position = b.to_global(eye)
			cam.look_at(b.to_global(Vector3(v[2],floor_y+v[3],v[4])))
			cam.reset_physics_interpolation()
			zone.grade.snap()
			for i in 16:
				await RenderingServer.frame_post_draw
			var samples: Array[float] = []
			var begin := Time.get_ticks_usec()
			var prev := begin
			for i in (120 if args.has("profile") else 4):
				await RenderingServer.frame_post_draw
				var now := Time.get_ticks_usec()
				samples.append((now-prev)*.001)
				prev = now
			samples.sort()
			var count := samples.size()
			csv.store_line("%s,%d,%d,%.3f,%.3f,%.3f,%.3f,%d"%[view,Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),(prev-begin)*.001/count,samples[ceili(count*.95)-1],samples[ceili(count*.99)-1],samples[-1],count])
			if get_viewport().get_texture().get_image().save_jpg(dir+view+".jpg",.93)!=OK:
				push_error(view)
				errors += 1
	csv.close()
	cam.free()
	if args.has("check"):
		_check_seats(dir)

# Compare each live assembly with its packed slot. Check the original collision
# boxes separately from the imported render bounds and the 426 mm support.
func _check_seats(dir: String) -> void:
	var list := FileAccess.open(dir+"placements.csv",FileAccess.WRITE)
	list.store_line("block,room,kind,model,sheet,node,dye")
	var count := 0
	for b: MapBuilding in zone.find_children("*","MapBuilding",true,false):
		var key := b.scene_file_path.get_file().get_basename()
		if not ROOMS.has(key):
			continue
		var source: MapBuilding = load(b.scene_file_path).instantiate()
		var groups := b.find_children("Parlor_*","Node3D",false,false)
		for piece in source.find_children("*","Node3D",true,false):
			if not piece is MapFurniture or piece.kind not in ["armchair","sofa","sofa_red","coffee_table"]:
				continue
			var parent := piece.get_parent() as Node3D
			var path := str(source.get_path_to(piece))
			var profile := "%s/%s"%[parent.name,piece.kind]
			var expected: Transform3D = parent.transform*piece.transform
			var found := groups.filter(func(g):return g.position.distance_to(expected.origin)<.001)
			if found.size()!=1 or not found[0].basis.is_equal_approx(expected.basis):
				push_error("Missing or duplicate furniture "+key+"/"+path)
				errors += 1
				continue
			var group: Node3D = found[0]
			groups.erase(group)
			count += 1
			var selection: Array = piece.PROFILES[profile]
			var room: String = {"Sofa":"Staff","Sofa2":"Director","DirectorDesk":"Director"}.get(str(parent.name),str(parent.name))
			list.store_csv_line([str(zone.get_path_to(b)),room,piece.kind,selection[0],key+".jpg",path,selection[1]])
			var bounds := AABB()
			for mi: MeshInstance3D in group.get_children():
				var area := mi.transform*mi.get_aabb()
				bounds = area if not bounds.has_volume() else bounds.merge(area)
				if mi.visibility_range_end!=MapBuilding.INTERIOR_RANGE:
					errors += 1
				# The second lobby piece is the open guest book.
				if profile=="Lobby/coffee_table":
					break
			print("PARLOR ",key," ",path," ",selection[0]," ",bounds)
			if absf(bounds.position.y)>.002 or (piece.kind=="coffee_table" and absf(bounds.end.y-.426)>.002):
				push_error("Check furniture support "+path)
				errors += 1
			if piece.solid:
				var body := b.get_node("Furn_"+piece.kind)
				for col: Array in Props.entry(piece.kind).cols:
					var matches := body.get_children().filter(func(box):
						return box.position.distance_to(expected*col[0])<.001 and box.shape.size.distance_to(col[1])<.001)
					if matches.size()!=1:
						push_error("Check furniture collision "+path)
						errors += 1
			elif piece.kind=="sofa":
				var box := b.get_node(str(source.get_path_to(parent))+"/Body_plank/Box0") as CollisionShape3D
				if not box or not box.shape.size.is_equal_approx(Vector3(2.4,.8,.9)) or absf(bounds.size.x-2.4)>.002:
					push_error("Check sofa fitting "+path)
					errors += 1
		errors += groups.size()
		source.free()
	list.close()
	print("PARLOR checked ",count," errors ",errors)
	if count!=17:
		errors += 1
