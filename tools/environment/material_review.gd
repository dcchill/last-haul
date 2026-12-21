extends "res://tools/architecture/survey.gd"
## Use the deployed zones, not detached model previews. First user arg is the
## output folder relative to Documentation/Architecture. Add "lots" for all.
const BEND := ["103","108","150","151","162","163","164","173"]
const COVE_LOTS := ["farmhouse","ridge_cabin","general_store","meadow_cabin","tenant_house"]
const PROFILE := ["162_approach","162_clapboard","162_inside","103_approach",
	"farmhouse_approach","farmhouse_clapboard","general_store_inside"]
var camera: Camera3D

func _frames(id: String, dir: String) -> void:
	if args.has("uhd"):
		get_window().content_scale_size = Vector2i(3840,2160)
		get_window().size = Vector2i(3840,2160)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var actual := get_viewport().get_texture().get_image().get_size()
		print("RENDER ",actual," scale ",get_viewport().scaling_3d_scale)
		if actual!=Vector2i(3840,2160) or not is_equal_approx(get_viewport().scaling_3d_scale,1.):
			push_error("Native UHD viewport unavailable")
			errors += 1
			return
	camera = Camera3D.new()
	add_child(camera)
	camera.fov = 65
	camera.far = 16000
	camera.current = true
	var lots := {}
	if id == "badlands":
		for item in zone.get_node("Districts").get_children():
			if item.name.begins_with("block_"):
				lots[item.name.trim_prefix("block_")] = item
	elif id == "woodlands":
		for parent in ["Settlements","Valley"]:
			for item in zone.get_node(parent).get_children():
				if item.get_script() == COVE:
					lots[item.title.to_snake_case()] = item
	var expected := 235 if id=="badlands" else 36
	if lots.size()!=expected:
		push_error("%s survey found %d buildings, expected %d" % [id,lots.size(),expected])
		errors += 1
	var metrics := FileAccess.open(dir+id+"_timing.csv",FileAccess.WRITE)
	metrics.store_line("camera,samples,p50_ms,p95_ms,p99_ms,worst_ms,calls,primitives,vram_bytes,texture_bytes")
	var cameras := {}
	var inventory := {}
	var keys := lots.keys()
	keys.sort()
	for key: String in keys:
		var lot: Node3D = lots[key]
		var bend := id == "badlands"
		var focus := BEND.has(key) if bend else COVE_LOTS.has(key)
		var w: float = lot.a if bend else lot.w
		var d: float = lot.b if bend else lot.d
		if args.has("close"):
			focus = true
		elif args.has("profile"):
			focus = key in ["farmhouse","general_store","forestry_shack","ridge_cabin","103","162","278","294","301"]
		elif args.has("detail"):
			focus = (lot.home if bend else lot.town and key!="chapel")
		inventory[key] = _materials(lot,w,d)
		if not focus and not args.has("lots"):
			continue
		if not bend:
			zone.terrain._show_ground(Vector2(lot.position.x,lot.position.z),DemTerrain.SPLIT)
		var views := {"approach":[w*1.41,1.68,d+maxf(w*1.95,7.),0,2.14,d*.62]}
		if args.has("close"):
			views = {"stock":[w+1.12,1.54,-.69,w,1.39,.57]}
		elif args.has("detail"):
			views = {}
			if bend:
				views.utility = [w-2.49,1.54,-d-3.45,w-.94,1.,-d-1.06]
				if BEND.has(key):
					for row: Array in lot.layout.furniture:
						if row[0] == "kitchen_counter":
							var at := Vector3(row[1],0,row[2])
							var eye := at+Basis(Vector3.UP,deg_to_rad(row[3]))*Vector3(-.46,1.61,1.57)
							views.casework = [eye.x,eye.y,eye.z,at.x,1.34,at.z]
			else:
				views.receiving = [-w*.56,1.68,-d-7.8,0,2.48,-d]
				views.service = [w-1.3,1.62,-d-3.8,0,1.4,-d-.3]
		elif focus:
			views.merge({
				"clapboard":[w+1.33,1.63,1.23,w,1.39,-.42],
				"jamb":[w*.33,1.6,d+1.1,w*.17,1.38,d],
				"front":[0,1.66,d+w*1.87,0,2.15,d],
				"side":[w+d*1.76,1.68,.1,w,2.1,0],
				"rear":[-w*.5,1.69,-d-w*1.94,0,2.,-d],
				"roof":[w*1.24,maxf(w,d)*2.47+5,d*1.51,0,1.6,0],
				"threshold":[.39,1.61,d+3.92,0,1.4,d],
			})
			if bend or lot.opened:
				views.inside = [.19,1.6,d-1.03,-w*.65,1.05,.16]
				views.floor = [.12,1.54,d-1.1,w*.35,.05,d*.43]
				views.reverse = [.17,1.6,.11,w*.62,1.21,d*.73]
			if bend and lot.home:
				views.bath = [1.59,1.6,-1.25,w*.58,1.12,-d+.63]
				views.bed = [-1.5,1.6,-1.23,-w*.64,1.1,-d+.87]
			if key == "farmhouse":
				views.study = [-.42,4.6,.79,-3.51,4.11,4.69]
				views.washroom = [2.03,1.62,-4.04,4.55,1.08,-4.11]
		if args.has("profile"):
			for angle: String in views.keys():
				if key+"_"+angle not in PROFILE:
					views.erase(angle)
			if key in ["278","forestry_shack","ridge_cabin"]:
				views.walk = [-1.,1.65,d+5.6,.5,1.63,d]
			if key in ["294","301"]:
				views.tap = [w-.46,1.42,-d-2.95,w-.92,.93,-d-.98]
		for hour: float in [9.7,18.28,23.]:
			if hour != 9.7 and (not args.has("lighting") or not focus):
				continue
			zone.light_for_hour(hour)
			if bend and args.has("overcast"):
				zone._sun.light_energy *= .32
				zone.basin_sky.set_shader_parameter("storm",1.)
			for angle: String in views:
				if hour != 9.7 and angle not in ["approach","clapboard","inside"]:
					continue
				var name_ := key+"_"+angle+("_dusk" if hour==18.28 else "_night" if hour==23. else "")
				if args.has("quick") and angle not in ["clapboard","jamb","approach","inside","floor"]:
					continue
				var v: Array = views[angle]
				camera.position = lot.to_global(Vector3(v[0],v[1],v[2]))
				var target := lot.to_global(Vector3(v[3],v[4],v[5]))
				camera.look_at(target)
				zone.grade.snap()
				cameras[name_] = [str(camera.position),str(target),hour,camera.fov]
				var sample := PROFILE.has(name_) and not args.has("quick") and not args.has("overcast")
				for frame in (45 if sample else 10 if focus else 6):
					await RenderingServer.frame_post_draw
				if sample:
					await _time(name_,metrics)
				if get_viewport().get_texture().get_image().save_jpg(dir+name_+".jpg",.92) != OK:
					errors += 1
				print("SAVED ",name_)
	for pair in [["cameras",cameras],["materials",inventory]]:
		var file := FileAccess.open(dir+id+"_"+pair[0]+".json",FileAccess.WRITE)
		file.store_line(JSON.stringify(pair[1],"\t"))
		file.close()
	metrics.close()
	camera.free()

func _materials(lot: Node3D,w: float,d: float) -> Dictionary:
	var surfaces := {}
	for n in lot.get_children():
		if n is not MeshInstance3D or n.mesh == null:
			continue
		for i in n.mesh.get_surface_count():
			var mat: Material = n.get_active_material(i)
			if mat == null:
				continue
			var slot := str(n.get_meta("peds_slot",n.mesh.surface_get_name(i)))
			if mat is ShaderMaterial and mat.resource_name.begins_with("River Bend"):
				surfaces[slot] = mat.resource_name
			elif mat is StandardMaterial3D and mat.albedo_texture:
				surfaces[slot] = mat.albedo_texture.resource_path
			elif mat is ShaderMaterial and mat.shader != null and n.has_meta("peds_slot"):
				surfaces[slot] = mat.shader.resource_path
	return {"width":w*2.,"depth":d*2.,"at":str(lot.global_position),"surfaces":surfaces}

func _time(key: String,log_file: FileAccess) -> void:
	var samples := PackedFloat32Array()
	var prev := Time.get_ticks_usec()
	for i in 120:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		samples.append((now-prev)*.001)
		prev = now
	samples.sort()
	log_file.store_csv_line(PackedStringArray([key,"120",str(samples[59]),str(samples[113]),
		str(samples[118]),str(samples[119]),str(int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))),
		str(int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))),
		str(int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED))),
		str(int(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)))]))
	log_file.flush()
