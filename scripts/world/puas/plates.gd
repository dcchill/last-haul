extends "capture.gd"
## Local pose library. Photos use the live property transform, physics, fittings and sky.
const MARKET := {
	"main":[-11.41,.73,10.94, .66,4.97,-1.81,62],
	"front":[.06,.71,14.54, 0,5.63,0,54],
	"corner":[17.06,1.08,9.88, 2.74,4.688,-3.29,53],
	"hood":[7.94,1.14,2.93, 2.61,2.37,-.165,66],
	"threshold":[.524,1.095,2.935, .93,1.657,-1,70],
	"blade":[-5.147,1.108,2.404, -6.33,2.712,.392,62],
	"floor":[.71,1.637,-1.264, .59,1.40,-6.822,71],
	"deli":[-1.952,1.628,-2.617, -4.395,1.26,-5.36,68],
	"specials":[-5.29,1.628,-4.318,-6.881,1.813,-4.77,66],
	"till":[3.093,1.632,-3.417, 4.356,1.168,-5.129,63],
	"aisle":[.653,1.633,-4.417, 1.837,1.04,-5.453,71],
	"office":[-5.234,1.622,-10.648, -5.543,1.255,-13.868,72],
	"desk":[-4.803,1.577,-13.982, -6.33,1.04,-13.221,69],
	"prep":[-1.064,1.632,-10.417, -1.385,1.34,-14.028,68],
	"pantry":[-.876,1.548,-12.047, -2.782,1.01,-12.733,65],
	"receiving":[3.279,1.638,-10.385, 4.417,1.333,-13.721,69],
	"cartons":[3.579,1.624,-12.391, 1.611,1.245,-11.971,65],
	"exit":[2.969,1.622,-8.28, 1.54,1.614,-.71,70],
	"delivery":[10.442,1.348,-13.691, 7.014,1.61,-12.235,68],
	"gate":[10.175,1.362,-17.618, 6.58,1.558,-15.826,64],
	"east":[19.842,1.045,-8.188, 6.507,5.182,-7.495,60],
	"west":[-15.65,1.004,7.74,-6.226,3.711,-.452,61],
	"rear":[2.424,1.16,-28.96, .134,4.63,-15.233,63],
	"roof":[13.332,22.661,-25.49, 1.366,9.253,-8.161,62],
	"survey":[67,73,96, -65,0,-75,67],
	"row_west":[-6.054,.637,3.123,-27.78,1.73,.18,60],
	"row_east":[-66.417,-.722,5.637,-43.143,.918,.877,58],
	"crossing":[18.81,1.047,11.825,42.17,3.882,2.517,59],
	"north":[17.43,1.211,-23.26,13.258,2.01,-49.32,59],
	"south":[15.617,1.341,-79.917,24.431,3.421,-53.78,63],
	"block":[-27.628,24.342,44.13,-19,2.31,-16.323,59],
}


var _joint := preload("joint_plates.gd").new()


func _native(plan: Dictionary) -> Dictionary:
	var id: String = plan.id
	var poses := preload("bell_poses.gd").BELLS if id == "main_1799" else MARKET
	if id == "main_1785":
		poses = preload("lunch_poses.gd").VIEWS
	if id == "main_1787":
		poses = preload("workshop_poses.gd").VIEWS
	if id == "main_1789":
		poses = preload("boarding_poses.gd").VIEWS
	var scheduled: Dictionary = plan.get("views",{})
	if not scheduled.is_empty():
		poses = scheduled
	elif id not in ["main_1801","main_1799","main_1785","main_1787","main_1789"]:
		var family: String = plan.archetype.get_slice("/",0)
		const LIBRARY := {"east_veranda":"apartments","grace_court":"apartments",
			"main_1791":"catering","n18_cafe":"catering","n18_hall":"guild",
			"main_1795":"workshop_variants","main_1809":"workshop_variants",
			"main_1821":"trade","n18_116":"trade","main_1891":"trade"}
		var pose_source: String = LIBRARY.get(id,family)
		var path_views := "res://scripts/world/puas/"+pose_source+"_poses.gd"
		if not ResourceLoader.exists(path_views):
			push_error("No inspection views for "+id)
			return {}
		var library := load(path_views)
		poses = library.BY_ID[id] if pose_source in ["counter_shop","trade","workshop_variants","catering","boarding_house","apartments"] else library.VIEWS
	return poses


func run(raid: Raid) -> void:
	var args := OS.get_cmdline_user_args()
	if not _joint.setup(args,raid.get("buildings"),_native):
		push_error("Invalid or stale downtown camera schedule")
		raid.get_tree().quit(1)
		return
	var path := ProjectSettings.globalize_path(args[args.find("city-capture")+1])
	DirAccess.make_dir_recursive_absolute(path)
	var window := raid.get_window()
	window.content_scale_size = Vector2i(1920,1080)
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	await raid.get_tree().process_frame
	var viewport := raid.get_viewport()
	var rid := viewport.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid,true)
	var cam := Camera3D.new()
	cam.near = .045
	cam.far = 1650.
	raid.add_child(cam)
	cam.make_current()
	var hour := 23.0 if "night" in args else (17.76 if "dusk" in args else 14.77)
	raid.zone.light_for_hour(hour)
	var id := "main_1801"
	for arg in args:
		if arg.begins_with("plate="):
			id = arg.trim_prefix("plate=")
		if arg.begins_with("album="):
			var mode := "night" if "night" in args else ("fog" if "fog" in args else ("dusk" if "dusk" in args else "day"))
			for name in arg.trim_prefix("album=").split(",",false):
				if name not in raid.get("buildings"):
					push_error("No surveyed placement "+name)
					raid.get_tree().quit(1)
					return
				await _record(raid,cam,name,path.path_join(name).path_join(mode),hour,mode)
			return
	await _record(raid,cam,id,path,hour,"")


func _record(raid: Raid, cam: Camera3D, id: String, path: String, hour: float, mode: String) -> void:
	var args := OS.get_cmdline_user_args()
	var viewport := raid.get_viewport()
	var rid := viewport.get_viewport_rid()
	DirAccess.make_dir_recursive_absolute(path)
	var xf: Transform3D = raid.get("buildings")[id].host.global_transform
	var stem := "res://assets/puas/downtown/"+id
	var eastern: bool = raid.get("east_only")
	var manifest := stem+".json"
	if eastern and id.begins_with("east_"):
		manifest = "res://assets/puas/downtown/east/"+id+".json"
	var record := {"hour":hour,"seed":raid.conditions.seed,"weather":raid.conditions.weather,
		"vsync":DisplayServer.window_get_vsync_mode(),"fps_limit":Engine.max_fps,
		"registry":FileAccess.get_sha256("res://data/puas/richmond/east.json" if eastern else "res://data/puas/richmond/stage.json"),
		"streets":FileAccess.get_sha256("res://assets/puas/streets.scn"),
		"nav":FileAccess.get_sha256("res://assets/puas/downtown/baked/east_routes.res" if eastern else "res://assets/puas/downtown/baked/routes.res"),
		"buildings":raid.get("buildings").size(),"npcs":0,"build_type":"debug" if OS.is_debug_build() else "release",
		"platform":OS.get_name(),"cpu":OS.get_processor_name(),"engine":Engine.get_version_info().string,
		"preset":"Low" if "low" in args else "High","parcel":id,"placement":str(xf),
		"plan":FileAccess.get_sha256(manifest),"geometry":FileAccess.get_sha256(stem+".glb"),
		"renderer":RenderingServer.get_current_rendering_method(),"device":RenderingServer.get_video_adapter_name(),
		"size":str(viewport.get_texture().get_size()),"scale":viewport.scaling_3d_scale,
		"args":Array(args).slice(args.find("city-capture")+2),"launch_ms":Time.get_ticks_msec(),"views":{}}
	if raid.get("buildings")[id].host.has_node("Contact"):
		record["contacts"]=FileAccess.get_sha256("res://assets/puas/downtown/baked/contacts/"+id+".res")
	var poses: Dictionary = _joint.apply(id,_native(raid.get("buildings")[id].plan),record)
	if poses.is_empty():
		raid.get_tree().quit(1)
		return
	if eastern and "city-seams" in args:
		poses = poses.duplicate()
		var row: Dictionary = raid.get("buildings")[id]
		for rear in [false,true]:
			var supplemental := _seam(row.host,row.plan,rear)
			if supplemental:
				poses["yard_edge" if rear else "street_edge"] = supplemental
	var staged: bool = raid.get("buildings")[id].plan.access == "conditional"
	if staged and not await preload("plate_access.gd").release(raid,id):
		push_error("Credential or entrance failed for " + id)
		raid.get_tree().quit(1)
		return
	record["released"] = staged
	var selected := Array(args).filter(func(a): return a in poses)
	if mode in ["dusk","night","fog"]:
		var names := ["street","front","corner","facade","threshold","approach","rear",
			"north","south","row_west","row_east","crossing","block","desk","terminal","porch","aisle","stock","reader","lock","ledgers","parlor","clock","laundry","deli","booth","beam","blade","delivery"]
		for room: Dictionary in raid.get("buildings")[id].plan.rooms:
			if room.reachable:
				names.append(room.id)
		for name in names:
			if name in poses:
				selected.append(name)
		if "floor" in poses:
			selected.append("floor")
	for key in poses:
		if selected and key not in selected:
			continue
		var v: Array = poses[key]
		cam.global_position = xf * Vector3(v[0],v[1],v[2])
		cam.look_at(xf * Vector3(v[3],v[4],v[5]))
		cam.fov = v[6]
		cam.reset_physics_interpolation()
		var quick := "city-contact" in args and "bench" not in args
		var settled := 190 if "bench" in args else (5 if quick else 44)
		if quick:
			var site: Node = raid.get("site")
			var cells := site.get_node_or_null("ShopCells")
			if not cells:
				push_error("Missing active shops during album")
				raid.get_tree().quit(1)
				return
			for wait in 600:
				await RenderingServer.frame_post_draw
				if wait>=1 and not cells.get("_pending"):
					break
			if cells.get("_pending"):
				push_error("Album interior stream timeout")
				raid.get_tree().quit(1)
				return
		for frame in settled:
			await RenderingServer.frame_post_draw
		var stats := await measure(rid,600 if "bench" in args else 12)
		stats.pose = v
		record.views[key] = stats
		if viewport.get_texture().get_image().save_jpg(path.path_join(key+".jpg"),.947) != OK:
			push_error("Cannot save " + key)
			raid.get_tree().quit(1)
			return
		stats.sha256 = FileAccess.get_sha256(path.path_join(key+".jpg"))
		print("Downtown ",id," ",key," ",stats.mean_ms," ms")
	var report := FileAccess.open(path.path_join("frames.json"),FileAccess.WRITE)
	report.store_string(JSON.stringify(record,"\t"))

# Supplemental ground-level views where an older study camera now meets
# another parcel. Keep the original views in the album, including failures.
func _seam(host: Node3D, plan: Dictionary, rear: bool) -> Array:
	var world := host.get_world_3d().direct_space_state
	var sign_z := -1. if rear else 1.
	var wall: float = -plan.depth if rear else 0.
	var reach := minf(3.,plan.width*.34)
	for distance in [4.3,2.9,1.85]:
		for side in [-1,1]:
			var pt := host.to_global(Vector3(reach*side,.85,wall+sign_z*distance))
			var ground := world.intersect_ray(PhysicsRayQueryParameters3D.create(pt,pt-Vector3.UP*4.,1))
			if not ground or ground.normal.y<.91:
				continue
			var eye: Vector3 = ground.position+Vector3.UP*1.63
			var focus := Vector3(-side*reach*.45,.58,wall+sign_z*.34)
			var ray := PhysicsRayQueryParameters3D.create(eye,host.to_global(focus),1)
			ray.hit_from_inside = true
			if world.intersect_ray(ray).is_empty():
				var v := host.to_local(eye)
				return [v.x,v.y,v.z,focus.x,focus.y,focus.z,67]
	return []
