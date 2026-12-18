extends Node
const Compiler = preload("res://addons/peds/compiler.gd")
const Profiles = preload("res://addons/peds/profiles.gd")
const Runtime = preload("res://addons/peds/runtime.gd")
const Geo = preload("res://addons/peds/geometry.gd")
const Bundle = preload("res://addons/peds/bundle.gd")
const Placement = preload("res://addons/peds/placement.gd")
const Block = preload("res://scripts/world/whiteout/block.gd")
var checked := 0
var failed := []

func check(test: bool,label: String) -> void:
	checked += 1
	if not test:
		failed.append(label)
		printerr("PEDS FAIL ",label)

func _ready() -> void:
	call_deferred("run")

func check_streaming() -> void:
	var zone := Node3D.new()
	var sector := Block.new()
	sector.name = "Sector"
	zone.add_child(sector)
	var kit := MeshKit.new()
	kit.box("concrete_panel",Vector3.ZERO,Vector3(2,3,.24))
	var mesh := kit.build_instance()
	mesh.name = "Envelope"
	sector.level = "B1"
	sector.add_child(mesh)
	var bundle := Compiler.new().bake(zone,{"climate":"whiteout","condition":"neglected","seed":825})
	sector.remove_child(mesh)
	var active := Runtime.new()
	zone.add_child(active)
	check(active.install(zone,bundle,2) and active.changes.is_empty(),"defer unstreamed sector")
	for i in 3:
		sector.scenery = Node3D.new()
		sector.add_child(sector.scenery)
		sector.scenery.add_child(mesh.duplicate())
		sector.sector_loaded.emit(sector.scenery)
		check(active.changes.size()==1 and active.receivers.size()==1,"sector installation")
		var old := sector.scenery
		sector.unload_visuals()
		check(active.changes.is_empty() and active.extras.is_empty() and active.receivers.is_empty(),"sector released")
		old.free()
	active.rollback()
	check(sector.sector_loaded.get_connections().is_empty() and sector.sector_unloading.get_connections().is_empty(),"stream listeners released")
	mesh.free()
	zone.free()

func fixture() -> Node3D:
	var building := Node3D.new()
	building.name = "Wing"
	building.set_meta("peds_building",true)
	var kit := MeshKit.new()
	for i in 8:
		kit.box("concrete_panel",Vector3(i*2,1.6,0),Vector3(2,3.2,.27))
	kit.box("plaster",Vector3(7,-.1,2),Vector3(16,.2,4))
	kit.box("metal_grey",Vector3(7,3.4,2),Vector3(16,.2,4.8))
	var mi := kit.build_instance()
	mi.name = "Mesh"
	building.add_child(mi)
	var door := MapDoor.new()
	door.position = Vector3(-.5,0,1.)
	door.name = "Door"
	building.add_child(door)
	var room := MapRoom.new()
	room.name = "Bay"
	room.size = Vector2(16,4)
	room.position = Vector3(7,0,2)
	room.recipe = "ward"
	building.add_child(room)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	body.add_child(shape)
	building.add_child(body)
	return building

func run() -> void:
	check_streaming()
	var cfg := {"climate":"everglades","condition":"derelict","seed":20481,"refresh":true,
		"masks":[{"box":[1,.2,-1,1,2,2],"type":"fire","value":.9}],"exclude":[[4,0,-3,2,5,6]]}
	var world := Node3D.new()
	add_child(world)
	var a := fixture()
	var b := fixture()
	b.name = "Annex"
	b.position.x = 21.
	world.add_child(a)
	world.add_child(b)
	var source: MeshInstance3D = a.get_node("Mesh")
	var original := source.mesh
	print("MeshKit channels ",original.surface_get_arrays(0).map(func(v): return 0 if v==null else v.size()))
	var material := source.get_active_material(0)
	var compiler := Compiler.new()
	var first := compiler.bake(world,cfg)
	var items: Dictionary = first.get_meta("items")
	check(compiler.report.errors.is_empty() and items.size()==2,"discovery")
	check(items.Wing.salt!=items.Annex.salt,"stable instance variation")
	var rows := 0
	for item in items.values():
		rows += item.masks.size()
		check(item.masks[0].kind==1 and item.masks[1].kind==3,"manual history and exclusions")
		for detail in item.details:
			if detail.kind=="rebar":
				check(item.weights.spall>=.77 and item.masks.any(func(m): return m.kind==2 and m.box.has_point(detail.point)),"reinforcement pocket")
	check(first.has_meta("atlas") and first.get_meta("atlas").get_height()==rows,"packed masks")
	check(items.Wing.summary.stats.corners+items.Annex.summary.stats.corners>0,"Blender corner cuts")
	check(items.Wing.summary.stats.interior>0 and items.Wing.summary.stats.sheltered+items.Wing.summary.stats.exposed>0,"shelter")
	check(items.Wing.summary.stats.connected>0,"module connectivity")
	check(items.Wing.summary.openings>0,"door tags")
	check(items.Wing.summary.classification[0][1]=="concrete","precast classification")
	for detail in items.Wing.details:
		check(not Compiler.box_from(cfg.exclude[0]).has_point(detail.point),"exclusion")
		check(absf(detail.normal.length()-1.)<.0001,"detail orientation")
	check(source.mesh==original and source.get_active_material(0)==material,"non destructive bake")
	cfg.refresh = false
	var cached := Compiler.new()
	var second := cached.bake(world,cfg)
	check(cached.report.hits==2,"geometry cache")
	var repeat: Dictionary = second.get_meta("items").Wing
	check(repeat.hash==items.Wing.hash and repeat.details==items.Wing.details,"determinism")
	for i in original.get_surface_count():
		var aa: Array = items.Wing.surfaces[0].mesh.surface_get_arrays(i)
		var bb: Array = repeat.surfaces[0].mesh.surface_get_arrays(i)
		check(aa==bb,"deterministic arrays "+str(i))
		for c in range(Mesh.ARRAY_CUSTOM0,Mesh.ARRAY_CUSTOM3+1):
			check(aa[c].size()==aa[Mesh.ARRAY_VERTEX].size()*4,"packed channels")
	var adjusted := cfg.duplicate(true)
	adjusted.only_layer = "water"
	adjusted.layers = {"water":0.}
	var updated := Compiler.new().bake(world,adjusted,first)
	var modified: Dictionary = updated.get_meta("items").Wing
	check(modified.weights.water==0 and items.Wing.weights.water>0,"single layer")
	for layer in Profiles.LAYERS:
		if layer!="water":
			check(modified.weights[layer]==items.Wing.weights[layer],"unchanged "+layer)
	adjusted.erase("only_layer")
	adjusted.locked_layers = ["water"]
	check(Compiler.new().bake(world,adjusted,first).get_meta("items").Wing.weights.water==items.Wing.weights.water,"layer lock")
	adjusted.overrides = {"Wing":{"locked":true}}
	adjusted.seed = 99
	adjusted.locked_layers.clear()
	var locked := Compiler.new().bake(world,adjusted,first).get_meta("items") as Dictionary
	check(locked.Wing.salt==items.Wing.salt and locked.Annex.salt!=items.Annex.salt,"building lock")
	b.get_node("Mesh").position.z = 1
	var invalidation := Compiler.new()
	invalidation.bake(world,cfg)
	check(invalidation.report.hits==1,"single dependency invalidation")
	b.get_node("Mesh").position.z = 0
	var before := world.find_children("*","CollisionShape3D",true,false)
	var thermal := ThermalWorld.new()
	add_child(thermal)
	var active := Runtime.new()
	world.add_child(active)
	check(active.install(world,first,2,thermal),"runtime install")
	check(active.materials.size()<=original.get_surface_count()*2 and not active.materials.is_empty(),"material binding")
	check(not active.is_processing() and not active.is_physics_processing(),"no runtime building processing")
	check(world.find_children("*","CollisionShape3D",true,false)==before,"unchanged collision")
	check(source.mesh!=original,"visual replacement")
	thermal.state.rain = 1.
	thermal.ticked.emit(8.)
	var wet := active.weather.x
	thermal.state.rain = 0.
	thermal.ticked.emit(1.)
	check(wet>.5 and active.weather.x<wet and active.weather.x>0.,"gradual drying")
	thermal.state.snow = 1.
	thermal.state.ambient_c = -8.
	thermal.ticked.emit(7.)
	check(active.weather.y>0. and active.weather.z>0.,"snow and frost")
	active.impact(before[0],Vector3(1,1,1))
	check(source.get_instance_shader_parameter("ped_hit")==Vector4(1,1,1,1),"localized gameplay hit")
	active.rollback()
	check(source.mesh==original and source.get_active_material(0)==material and active.extras.is_empty(),"complete rollback")
	check(not thermal.ticked.is_connected(active.advance),"weather disconnected")
	var path_test := "res://temp/peds/test_%s.res" % OS.get_process_id()
	check(Bundle.save(path_test,first,compiler.report),"publish")
	check(Bundle.toggle(path_test,false) and not FileAccess.file_exists(path_test),"disable")
	check(Bundle.toggle(path_test,true) and Bundle.matches_manifest(path_test),"restore")
	var roundtrip := Bundle.read(path_test)
	check(Bundle.validate(roundtrip).is_empty(),"reloaded bundle")
	check(Bundle.save(path_test,roundtrip,{}) and Bundle.matches_manifest(path_test),"republish standalone")
	check(not Bundle.allowed("res://assets/materials/wall.res") and not Bundle.allowed("res://temp/peds/../outside.res"),"asset path guard")
	var lib: Dictionary = preload("res://addons/peds/library/details.res").get_meta("meshes")
	for kind in Placement.SIZES:
		if kind in Runtime.DECALS:
			continue
		for v in 3:
			var mesh: Mesh = lib[kind+str(v)]
			var bounds := mesh.get_aabb()
			check(bounds.position.z>=-.002 and bounds.position.z<.01 and bounds.end.z<=Placement.SIZES[kind][1]+.003,"seat and depth "+kind)
			for p in mesh.surface_get_arrays(0)[0]:
				if Vector2(p.x,p.y).length()>Placement.SIZES[kind][0]+.001:
					check(false,"footprint "+kind)
					break
	for climate in Profiles.CLIMATES:
		for condition in Profiles.CONDITIONS:
			for usage in Profiles.USAGE:
				var options := {"climate":climate,"condition":condition}
				var weights := Profiles.weights(options,usage)
				check(weights.size()==Profiles.LAYERS.size() and weights.values().all(func(x): return x>=0 and x<=1),"bounded profiles")
				check((weights.helix>0)==(usage=="helix-contaminated"),"opt-in HELIX")
				options.faction = "jcc"
				var occupied := Profiles.weights(options,usage)
				check(occupied.spall==weights.spall and occupied.cracks==weights.cracks,"history independent of occupation")
				check(occupied.rubble<=weights.rubble,"maintained entries")
	var geo := Geo.new()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.ZERO,Vector3.RIGHT,Vector3.BACK,Vector3.ZERO,Vector3.UP,Vector3.RIGHT])
	geo.scan({"arrays":arrays,"mat":0,"xf":Transform3D.IDENTITY})
	geo.classify()
	check(geo.stats.concave==2,"inside crease")
	var bad := cfg.duplicate()
	bad.channels = {"wear":101}
	check(not Compiler.valid(bad),"invalid weights")
	for path in OS.get_cmdline_user_args():
		var asset: Resource = ResourceLoader.load(path,"",ResourceLoader.CACHE_MODE_IGNORE)
		check(Bundle.validate(asset).is_empty(),"production validation "+path)
		check(asset!=null and asset.get_meta("version")==Compiler.VERSION,path+" load")
		var manifest = JSON.parse_string(FileAccess.get_file_as_string(path+".json"))
		check(manifest.digest==FileAccess.get_sha256(path) and manifest.errors.is_empty(),path+" manifest")
		for item in asset.get_meta("items").values():
			for part in item.surfaces:
				check(part.mesh.get_surface_count()==part.families.size(),path+" bindings")
				check(not part.mesh.resource_path.begins_with("res://.godot/"),path+" independent bundle")
				for i in part.families.size():
					var arr: Array = part.mesh.surface_get_arrays(i)
					check(arr[Mesh.ARRAY_VERTEX].size()%3==0 and arr[Mesh.ARRAY_CUSTOM0].size()==arr[0].size()*4,path+" dimensions")
	world.free()
	thermal.free()
	print("PEDS ",checked," checks ",failed.size()," failures")
	get_tree().quit(1 if failed.size() else 0)
