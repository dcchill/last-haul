extends "res://tools/architecture/survey.gd"
## Use actual raid builds, seeded inventory and lighting. Compare by image name.
## -- ../Environment/Interiors/before photos whiteout everglades [night]
const PLANT := {
	"B1-04":["Heat recovery","Filtration"],
	"B1-08":["Water heaters","District header","Heat distribution","Pressure vessels"],
	"A00":["Mechanical room"],
	"H01":["Tailrace"],
}
const WEST := ["B1-04_filtration","B1-08_heat_distribution","B1-08_water_heaters","H01_tailrace"]
const OFFICES := ["cold_store","boat_shed","gulf_lodge"]

func _trace_scatter(patch: String, phase: String) -> void:
	print("TRACE ",Time.get_ticks_msec()," frame ",Engine.get_process_frames()," ",patch," ",phase)

func _transforms(_data, patch: String) -> void:
	_trace_scatter(patch,"transforms_ready")

func _desks() -> Dictionary:
	var result := {}
	for key in OFFICES:
		# The authored room pieces are consumed when the live zone emits props.
		var scene := load("res://scenes/maps/everglades/buildings/"+key+".tscn") as PackedScene
		var authored := scene.instantiate()
		var deployed: Node3D
		for b in zone.find_children("*","MapBuilding",true,false):
			if b.scene_file_path == scene.resource_path:
				deployed = b
				break
		for room in authored.get_node("Rooms").get_children():
			if str(room.name) not in ["Office","Manager","Cage","Room1"]:
				continue
			for prop in room.get_children():
				if "kind" in prop and prop.kind=="desk":
					var label := "%s_%s_%s"%[key,room.name,prop.name]
					result[label] = deployed.global_transform * room.transform * prop.transform
					if args.has("check"):
						var matches := 0
						for surface: Node3D in deployed.find_children("Worktop_*","Node3D",false,false):
							if surface.global_transform.is_equal_approx(result[label]):
								matches += 1
						if matches!=1:
							push_error("Missing or duplicated desk accessories at "+label)
							errors += 1
		authored.free()
	return result

func _plants() -> Dictionary:
	var result := {}
	for key: String in PLANT:
		var b: Node3D = zone.survey.catalogue[key]
		for d in b.decks:
			for r in d.rooms:
				if r[0] not in PLANT[key]:
					continue
				var center := Vector3((r[1]+r[3])*.5,d.y,(r[2]+r[4])*.5)
				var yaw: float = PI*.5*r[6] if r[5]==1 else (PI if r[6]<0 else 0.)
				var depth: float = r[4-int(r[5])]-r[2-int(r[5])]
				var xf := Transform3D(Basis(Vector3.UP,yaw),center)
				var label := key+"_"+String(r[0]).to_snake_case()
				result[label] = b.global_transform * xf.translated_local(Vector3(0,0,1.37-depth*.5))
				if args.has("check"):
					var filters: bool = r[0] in ["Filtration","District header","Pressure vessels","Tailrace"]
					var kind := "duplex_filter" if filters else "heat_station"
					var placements: Array = zone.fitout.interiors[key].get(kind,[])
					var box: AABB = preload("res://scripts/world/whiteout/room_fixtures.gd").entry(kind).mesh.get_aabb()
					var expected := Vector3(-2.04 if label in WEST else 2.04,box.size.y*.5,.87-depth*.5)
					var matches := 0
					for t: Transform3D in placements:
						var delta := xf.affine_inverse()*t
						if (delta * box.get_center()).distance_to(expected)<.01 and absf(box.size.x*.5)<.89:
							matches += 1
					if matches!=1:
						push_error("Missing, duplicated or oversized service equipment at "+label)
						errors += 1
	return result

func _frames(id: String, dir: String) -> void:
	var plant := id=="whiteout"
	var night := args.has("night")
	var sites := _plants() if plant else _desks()
	if args.has("check") and sites.size()!=(8 if plant else 7):
		push_error("Unexpected number of "+id+" stations")
		errors += 1
	if args.has("trace") and not plant:
		for patch in zone.get_children():
			if patch.has_signal("build_completed") and String(patch.name).begins_with("ProtonScatter"):
				patch.modifier_stack.transforms_ready.connect(_transforms.bind(String(patch.name)))
				patch.build_completed.connect(_trace_scatter.bind(String(patch.name),"build_completed"))
		_trace_scatter(id,"start")
	zone.light_for_hour(22. if night else 9.7)
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 65
	cam.far = 8500
	cam.current = true
	var rid := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid,true)
	var csv := FileAccess.open(dir+id+".csv",FileAccess.WRITE)
	csv.store_line("view,eye_x,eye_y,eye_z,calls,primitives,vram_MiB,textures_MiB,frames,mean_ms,p95_ms,p99_ms,max_ms,render_CPU_ms,render_GPU_ms")
	for label: String in sites:
		var xf: Transform3D = sites[label]
		var x := -2.04 if label in WEST else 2.04
		var views := {
			"route":[Vector3(.37,1.62,5.72),Vector3(0,1.46,0)] if plant else [Vector3(-.41,1.62,2.91),Vector3(0,1.,0)],
			"near":[Vector3(.75*x,1.60,.96),Vector3(x,1.34,-.51)] if plant else [Vector3(.65,1.58,.90),Vector3(.01,.89,0)],
		}
		if label=="gulf_lodge_Office_Desk4":
			views.route[0] = Vector3(-1.28,1.62,1.87)
		for tag: String in views:
			var name_ := label+"_"+tag
			cam.global_position = xf * views[tag][0]
			cam.look_at(xf * views[tag][1])
			if plant:
				zone.stream_at(cam.position,true)
			zone.grade.snap()
			for i in 24:
				await RenderingServer.frame_post_draw
			var samples: Array[float] = []
			var cpu := 0.
			var gpu := 0.
			var t := Time.get_ticks_usec()
			for i in (12 if night or args.has("quick") else 100):
				await RenderingServer.frame_post_draw
				var now := Time.get_ticks_usec()
				if args.has("trace") and now-t>100000:
					_trace_scatter(name_,"stall_ms "+str((now-t)/1000.))
				samples.append((now-t)/1000.)
				cpu += RenderingServer.viewport_get_measured_render_time_cpu(rid)
				gpu += RenderingServer.viewport_get_measured_render_time_gpu(rid)
				t = now
			samples.sort()
			var n := samples.size()
			var eye := cam.global_position
			csv.store_line("%s,%.3f,%.3f,%.3f,%d,%d,%.2f,%.2f,%d,%.3f,%.3f,%.3f,%.3f,%.3f,%.3f"%[
				name_,eye.x,eye.y,eye.z,
				Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
				Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
				Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.,
				Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)/1048576.,
				n,samples.reduce(func(a,b):return a+b)/n,samples[ceili(.95*n)-1],
				samples[ceili(.99*n)-1],samples.back(),cpu/n,gpu/n])
			var frame := get_viewport().get_texture().get_image()
			if frame.save_jpg(dir+name_+".jpg",.93)!=OK:
				push_error("Capture failed "+name_)
				errors += 1
			print("CAPTURE ",name_," ",frame.get_size())
	csv.close()
	cam.free()
