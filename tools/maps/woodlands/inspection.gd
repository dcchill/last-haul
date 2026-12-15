extends RefCounted
## Woodlands review extension. Never instantiated by gameplay.
const Building = preload("res://scripts/world/terrain/cove_building.gd")
const Station = preload("res://scripts/world/terrain/cove_station.gd")
var records := {}
var samples := {}
var modules := {}
var places := {}
var instances := {}
var camera: Camera3D

func start() -> void:
	Building.census = record
	Station.census = record

func record(lot, key: String, source, xf: Transform3D, block) -> void:
	if block == null:
		if key.contains("/"):
			if not samples.has(key):
				samples[key] = [[source,Transform3D.IDENTITY]]
				places[key] = []
			places[key].append([lot.name,str(xf)])
		var caller := "build"
		var line := 0
		for f in get_stack():
			if f.source.contains("/cove_") and f.function not in ["emit","_emit","tube","_rod","beam","box","_box","fitting","_fixture"]:
				caller = f.source.get_file()+"/"+f.function
				line = f.line
				break
		var part := "%s:%d/%s/%s" % [caller,line,key,source.get_class()]
		if not modules.has(part):
			modules[part] = {}
		var places: Dictionary = modules[part]
		places[lot.name] = places.get(lot.name,0)+1
		return
	if not samples.has(key):
		samples[key] = source
		records[key] = {"placements":[]}
		instances[key] = []
	instances[key].append([lot,xf])
	records[key].placements.append([lot.name,block,str(xf)])

func views(zone, args) -> Dictionary:
	var result := {
		"console":[546.13,428.64,1.69,545.71,427.23,1.44],
		"bearings":[544.55,432.65,1.62,542.84,431.8,1.03],
		"infeed":[544.26,429.5,1.68,542.3,425.1,2.32],
		"endgrain":[542.49,437.35,1.7,542,435.6,1.52],
		"drive":[543.92,422.07,1.65,542.94,424,1.00],
		"collector":[568,439,1.67,558,426,7],
		"bench":[549,419.38,1.64,549.2,417.7,0.96],
		"logs":[560,451,1.63,562,445,1.16],
		"stock":[531,444,1.66,526,435,1.0]}
	if args.has("calibrate"):
		return result
	result.merge({
		"forest":[-2908,-2068,1.65,-2888,-2059,-1],
		"east":[2328,2184,1.65,2282,2140,-3],
		"understory":[-2906,-2067,0.7,-2897,-2064,0.12],
		"water":[4098,-392.4,1.5,4114,-385.4,0.1],
		"north":[1708,-2700,1.65,1658,-2634,-9],
		"south":[-3112,1424,1.65,-3082,1408,-1],
		"verge":[-209,-2250,1.62,-202,-2238,1.6],
		"breach":[-207.25,-2241.4,1.25,-205.4,-2239.6,0.9],
		"desk":[-202.05,-2238.9,1.56,-200.64,-2238.64,1.32],
		"lockers":[-203.48,-2239.38,1.6,-201.99,-2236.86,1.2],
		"filters":[-2434,-254,1.66,-2437,-257,1.45],
		"patch":[-2122,2445,1.66,-2122,2447.1,1.48],
		"cots":[2015,1.17,1.66,2012,0,1.02],
		"wash":[2006,8,1.65,2002,7,1.28],
		"van":[2025,19,1.68,2028,13,1.14],
		"lift":[3144,-571,1.68,3146,-576,1.24],
		"register":[3102,-573,1.67,3100.5,-574.2,1.04],
		"store":[-2153,265,1.75,-2160,262,223.4],
		"loft":[-322,-279,2,-314,-276,233],
		"kitchen":[-334,-250,2,-327,-254,230.7],
		"hearth":[-2696,630,1.78,-2699,625,224.3],
		"diner":[-2154,288,1.78,-2158,293,222.9],
		"pharmacy":[-2133,284,1.8,-2127,286,223],
		"bedroom":[-328,-247,5.14,-328,-253,233.8],
		"tractor":[-340,-267,1.67,-335,-271,230.5]})
	var ground: DemTerrain = zone.terrain
	for k in result:
		var row: Array = result[k]
		if row[5]<100:
			row[5] += ground.height_at(row[3],row[4])
	if args.has("timed"):
		return {"forest":result.forest,"east":result.east,"kitchen":result.kitchen,"console":result.console}
	for lot in zone.get_node("Settlements").get_children()+zone.get_node("Valley").get_children()+zone.find_children("Survey_*","Node3D",false,false):
		var post: bool = str(lot.name).begins_with("Survey_")
		var distance: float = 2.4 if post else lot.d+maxf(6.2,lot.w)
		if lot.name == &"Drying Yard":
			distance = 17
		var eye: Vector3 = lot.to_global(Vector3(0.64 if post else -1.9,0,distance))
		result[str(lot.name).to_snake_case()] = [eye.x,eye.z,1.66,lot.position.x,lot.position.z,lot.position.y+(1.33 if post else 1.95)]
		if (args.has("quick") or args.has("select")) and args.has("static"):
			var extra: Dictionary = {}
			match str(lot.name):
				"General Store":
					extra["posting"] = [Vector3(-0.81,0,-lot.d+2.83),Vector3(-0.19,2.32,-lot.d+0.236)]
					extra["gutter"] = [Vector3(lot.w+1.58,0,-lot.d-1.32),Vector3(lot.w+0.14,0.91,-lot.d+0.53)]
					extra["mural"] = [Vector3(lot.w+4.81,0,2.6),Vector3(lot.w,3.6,0)]
				"Relay Station":
					extra["mast_foot"] = [Vector3(-7.6,0,-0.29),Vector3(-6,0.66,-2)]
				"Meadow Cabin":
					extra["porch"] = [Vector3(-1.66,0,lot.d+3.8),Vector3(0,1.2,lot.d)]
				"Farmhouse":
					extra["steps"] = [Vector3(4.69,0,4.05),Vector3(4.27,1.78,-0.6)]
				"Hay Barn":
					extra["lashings"] = [Vector3(3.4,0,3.01),Vector3(5.57,0.52,2)]
					extra["loft_ties"] = [Vector3(-2.91,3.12,5.22),Vector3(-5.31,3.55,2.17)]
				"Burned Homestead":
					extra["flue"] = [Vector3(-lot.w+3.4,0,-lot.d+5.03),Vector3(-lot.w+1,1.87,-lot.d+1)]
				"Motor Service":
					extra["shutter"] = [Vector3(0.97,0,lot.d-3.99),Vector3(2.13,3.91,lot.d-0.33)]
				"Small Town":
					extra["counter"] = [Vector3(0,0,1.2),Vector3(-3.6,1.36,-0.34)]
					extra["bins"] = [Vector3(3.76,0,2.48),Vector3(4,1.07,-0.3)]
					extra["side_tags"] = [Vector3(2.13,0,1.21),Vector3(3.76,1.36,-1.53)]
				"Post Office":
					extra["evacuation"] = [Vector3(0.26,0,lot.d+1.75),Vector3(0,1.48,lot.d+0.23)]
				"Survey_woodlands_northeast","Survey_woodlands_northwest":
					extra["mast_"+str(lot.name).get_slice("_",2)] = [Vector3(-1.22,0,4.22),Vector3(0,4.17,0)]
			for id in extra:
				var origin: Vector3 = lot.to_global(extra[id][0])
				var target: Vector3 = lot.to_global(extra[id][1])
				result[id] = [origin.x,origin.z,1.63+extra[id][0].y,target.x,target.z,target.y]
	if (args.has("quick") or args.has("select")) and args.has("static"):
		result["break_face"] = [-2916.29,-2065.26,1.32,-2915.604,-2064.489,425.93]
		result["landing_rail"] = [-327.18,-245.25,4.69,-330.46,-245.73,231.58]
		result["dispensary"] = [-2133,284,1.8,-2127,286,223]
		result["line_pole"] = [-208,-2246,1.61,-211.46,-2250.3,ground.height_at(-211.46,-2250.3)+7.56]
	if args.has("select"):
		for k in result.keys():
			if not args.has(k):
				result.erase(k)
	return result

func contact(zone,cam: Camera3D,folder: String) -> void:
	Building.census = Callable()
	Station.census = Callable()
	camera = cam
	if OS.get_cmdline_user_args().has("close"):
		var study = load("res://tools/maps/woodlands/closeups.gd").new()
		await study.collect(self,zone,folder)
		return
	var collision := {}
	var lots := {}
	var labels := {}
	var lights := {}
	var finishes := {}
	for lot in zone.get_node("Settlements").get_children()+zone.get_node("Valley").get_children()+zone.find_children("Survey_*","Node3D",false,false)+[zone.get_node("Station07")]:
		var shapes := []
		for hit in lot.find_children("*","CollisionShape3D",true,false):
			shapes.append([str(hit.transform),str(hit.shape.get_debug_mesh().get_aabb()),hit.get_parent().get_meta("surface","")])
		collision[lot.name] = [shapes.size(),JSON.stringify(shapes).sha256_text()]
		for label in lot.find_children("*","Label3D",true,false):
			if not labels.has(label.text):
				labels[label.text] = []
			labels[label.text].append([lot.name,str(label.transform)])
		for lamp in lot.find_children("*","Light3D",true,false):
			if not lights.has(lot.name):
				lights[lot.name] = []
			lights[lot.name].append([str(lamp.position),str(lamp.light_color),lamp.light_energy])
		var tris := 0
		var surfaces := 0
		for node in lot.find_children("*","GeometryInstance3D",true,false):
			var mesh: Mesh
			var copies := 1
			if node is MeshInstance3D:
				mesh = node.mesh
			elif node is MultiMeshInstance3D:
				mesh = node.multimesh.mesh
				copies = node.multimesh.instance_count
			if mesh:
				surfaces += mesh.get_surface_count()
				for i in mesh.get_surface_count():
					tris += maxi(mesh.surface_get_array_index_len(i),mesh.surface_get_array_len(i))*copies/3
		lots[lot.name] = [tris,surfaces,str(lot.transform)]
	var plants = zone.terrain._plants
	for i in plants.trees.size():
		for lod in 2:
			samples["tree_%d_%d" % [i,lod]] = [[plants.trees[i][lod],Transform3D.IDENTITY]]
	for i in plants.ground.size():
		samples["ground_%d"%i] = [[plants.ground[i],Transform3D.IDENTITY]]
	for n in zone.get_node("Station07/DispatchOffice").find_children("*","MeshInstance3D",true,false):
		var mesh: Mesh = n.mesh.duplicate()
		for i in mesh.get_surface_count():
			mesh.surface_set_material(i,n.get_active_material(i))
		samples["station_"+str(n.name)] = [[mesh,n.transform]]
		print("OFFICE ",n.name)
	var keys := samples.keys()
	keys.sort()
	for key in keys:
		var bounds := AABB()
		var slots := []
		var tris := 0
		for part in samples[key]:
			var mesh: Mesh = part[0]
			var box: AABB = part[1]*mesh.get_aabb()
			bounds = box if slots.is_empty() else bounds.merge(box)
			for i in mesh.get_surface_count():
				var fmt: int = mesh.surface_get_format(i)
				var mat := mesh.surface_get_material(i)
				var name := str(mat.resource_name) if mat else "-"
				var maps := ""
				if mat is ShaderMaterial and name=="sills":
					maps = "CNR"
					finishes[name] = []
					for parameter in ["paint","relief","orm","oxide","pitting","damage"]:
						finishes[name].append(mat.get_shader_parameter(parameter).resource_path)
				if mat is BaseMaterial3D:
					maps = ("C" if mat.albedo_texture else "")+("N" if mat.normal_texture else "")+("R" if mat.roughness_texture else "")
					if name != "" and not finishes.has(name):
						var textures := []
						for tex in [mat.albedo_texture,mat.normal_texture,mat.roughness_texture]:
							textures.append(tex.resource_path if tex else "")
						finishes[name] = textures
				slots.append([name,maps,fmt & (Mesh.ARRAY_FORMAT_TEX_UV|Mesh.ARRAY_FORMAT_NORMAL|Mesh.ARRAY_FORMAT_TANGENT)])
				tris += maxi(mesh.surface_get_array_index_len(i),mesh.surface_get_array_len(i))/3
		if not records.has(key):
			records[key] = {}
		records[key].merge({"triangles":tris,"surfaces":slots,"size":[bounds.size.x,bounds.size.y,bounds.size.z]})
	var file := FileAccess.open(folder.path_join("census.json"),FileAccess.WRITE)
	file.store_string(JSON.stringify({"assets":records,"modules":modules,"collision":collision,
		"lots":lots,"fittings":places,"labels":labels,"lights":lights,"finishes":finishes}))
	file.close()
	print("COUNT ",records.size()," ",modules.size())
	if OS.get_cmdline_user_args().has("count"):
		return
	zone.visible = false
	zone.set_process(false)
	zone.terrain.set_process(false)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("777b7f")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.64
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	camera.environment = env
	camera.fov = 32
	camera.near = 0.007
	var light := DirectionalLight3D.new()
	camera.get_parent().add_child(light)
	light.rotation_degrees = Vector3(-48,-34,0)
	light.light_energy = 1.85
	light.shadow_enabled = true
	var line = zone.get_node("Valley/Industrial Sawmill").get_script().new()
	camera.get_parent().add_child(line)
	line.materials = zone.get_node("Valley/Industrial Sawmill").materials
	line.cube.size = Vector3.ONE
	line._roller_line()
	line.flush()
	await shot(folder,"studio_feed",Vector3(1.6,2.41,5.3),Vector3(-1.65,1.64,1.8),51)
	await shot(folder,"studio_panel",Vector3(2.46,1.87,4.65),Vector3(1.73,1.27,3.18),46)
	await shot(folder,"studio_rolls",Vector3(-0.06,1.31,10.7),Vector3(-1.5,0.87,9.4),46)
	line.free()
	if OS.get_cmdline_user_args().has("calibrate"):
		return
	for key: String in keys:
		if key == "station_shade":
			continue
		if OS.get_cmdline_user_args().has("select") and not OS.get_cmdline_user_args().has(key.get_file().get_basename()):
			continue
		var root := Node3D.new()
		camera.get_parent().add_child(root)
		var bounds := AABB()
		for part in samples[key]:
			var node := MeshInstance3D.new()
			node.mesh = part[0]
			node.transform = part[1]
			var box: AABB = part[1]*node.get_aabb()
			bounds = box if root.get_child_count()==0 else bounds.merge(box)
			root.add_child(node)
		var far := key.begins_with("tree") and key.ends_with("_1")
		var span := bounds.size.length()
		var p := bounds.get_center()
		var dist := 150.0 if far else span*1.67
		var fov := rad_to_deg(2*atan(span*0.56/dist))
		for i in 2:
			var dir := Vector3(0.66,0.38,1) if i==0 else Vector3(-1,0.24,-0.6)
			await shot(folder,"object_"+key.get_file().get_basename()+"_"+str(i),p+dir.normalized()*dist,p,fov)
		root.free()

func shot(folder: String,key: String,eye: Vector3,target: Vector3,angle: float) -> void:
	camera.position = eye
	camera.fov = angle
	camera.look_at(target)
	for i in 6:
		await RenderingServer.frame_post_draw
	var img := camera.get_viewport().get_texture().get_image()
	img.save_jpg(folder.path_join(key+".jpg"),0.94)
