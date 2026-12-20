extends Node
## An actual deployment with an isolated, throwaway save. Test connectivity
## *after* the engine has merged the mesh and actors have settled.
var raid: Raid
var failures := 0
var routes := 0

func _ready() -> void:
	Profile.save_path = "user://river_qa.json"
	Profile.new_profile()
	call_deferred("_run")

func _require(ok: bool,context: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ",context)

func _route(start: Vector3, finish: Vector3, limit: float, label: String) -> bool:
	var nav := raid.get_world_3d().navigation_map
	var path := raid.routes.path(nav,start,finish)
	var span := INF if path.is_empty() else path[-1].distance_to(finish)
	var snap := raid.routes.closest(nav,finish)
	_require(not path.is_empty() and path[0].distance_to(start)<1. and path[-1].distance_to(snap)<.05,label+" partial route")
	routes += 1
	_require(span<=limit,label+" to "+str(finish)+" gap "+str(span))
	return span<=limit

func _check_finishes(stage: Node3D) -> void:
	const Palette := preload("res://scripts/world/badlands/building_palette.gd")
	const Block := preload("res://scripts/world/badlands/street_block.gd")
	var families := {}
	var walls := {}
	var layers := {Block.BLOCK:"wall",Block.LIME:"lining",Block.FLOOR:"floor",Block.GREY:"roof"}
	for key: String in stage.plan.blocks:
		var unit: Dictionary = stage.plan.blocks[key]
		var expected := Palette.schedule(unit)
		var shell: MeshInstance3D = stage.get_node("Districts/"+key+"/Mesh")
		for slot: String in layers:
			var i := (shell.mesh as ArrayMesh).surface_find_by_name(slot)
			_require(i>=0 and shell.get_active_material(i)==expected[layers[slot]],key+" missing "+layers[slot])
		_require(expected.wall!=expected.lining,key+" inside and outside share a face")
		var wall: ShaderMaterial = expected.wall
		walls[wall] = true
		if not families.has(unit.family):
			families[unit.family] = {}
		families[unit.family][wall] = true
	var totals := {}
	for family: String in families:
		totals[family] = families[family].size()
		_require(totals[family]>1,"Only one exterior for "+family)
	for mat: ShaderMaterial in Palette.library.values():
		if mat.shader==Palette.SHADER:
			for param in ["albedo_tex","normal_tex","orm_tex","wear_tex"]:
				_require(mat.get_shader_parameter(param) is Texture2D,mat.resource_name+" missing "+param)
	print("FACADES ",walls.size()," distinct exterior finishes ",totals)

func _run() -> void:
	raid = Raid.new()
	raid.headless_test = true
	var cond := Raid.roll_conditions(4,[],"badlands")
	cond.insertion = "ellis_apron"
	cond.vehicles = true
	cond.aircraft = true
	raid.setup(cond)
	var begin := Time.get_ticks_msec()
	add_child(raid)
	while not raid.started and Time.get_ticks_msec()-begin<90000:
		await get_tree().process_frame
	if not raid.started:
		get_tree().quit(2)
		return
	var stage := raid.zone
	print("River Bend ready ",Time.get_ticks_msec()-begin," ms. ",stage.containers.size()," containers, ",stage.thermal_rooms.size()," rooms")
	for i in 16:
		await get_tree().physics_frame
	for ins: Dictionary in stage.insertions:
		for radio: ExtractionPoint in stage.extractions:
			_route(ins.pos,radio.zone_pos(),1.,ins.name+" / "+radio.extract_id)
		print(ins.name," to all eight radios. Errors ",failures)
	_check_finishes(stage)
	var seen := {}
	var space := raid.get_world_3d().direct_space_state
	var test := PhysicsShapeQueryParameters3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = .327
	shape.height = 1.83
	test.shape = shape
	for note: Node3D in stage.get_node("FieldRecords").get_children():
		var desk := note.global_transform
		var front := desk*Vector3(0,0,1.141)
		var reader := front+Vector3.UP*.968
		test.transform.origin = reader
		var contact := space.intersect_shape(test)
		_require(contact.is_empty(),note.name+" / reading space "+str(contact))
		var clear := space.intersect_ray(PhysicsRayQueryParameters3D.create(front+Vector3.UP*1.58,desk.origin+Vector3.UP*.92,1))
		_require(clear.is_empty(),note.name+" / sightline")
		_route(stage.player_spawn.origin,front,.82,note.name)
		print(note.name," ",desk.origin," entries ",note.records.size()," receivers ",note.radio_ids.size())
	# Each new lot has surveyed circulation lines. Check the actual
	# deployed fixtures and structure along these paths at player width.
	var samples := 0
	var worst := 0.
	for key: String in stage.plan.blocks:
		var unit: Dictionary = stage.plan.blocks[key]
		var node: Node3D = stage.get_node("Districts/"+key)
		var door := node.global_transform*Vector3(0,0,unit.d*.5-1.)
		_route(stage.player_spawn.origin,door,.49,key+" threshold")
		for line: Array in unit.paths:
			for i in range(1,line.size()):
				var a := Vector3(line[i-1][0],0,line[i-1][1])
				var b := Vector3(line[i][0],0,line[i][1])
				var steps := ceili(a.distance_to(b)/.33)
				var prior := Vector3.INF
				for j in steps+1:
					var local := a.lerp(b,float(j)/steps)
					var pt := node.global_transform*local
					var ray := PhysicsRayQueryParameters3D.create(pt+Vector3.UP*.46,pt-Vector3.UP*1.72,1)
					var hit := space.intersect_ray(ray)
					_require(not hit.is_empty(),key+" no support "+str(local))
					if hit.is_empty():
						continue
					var foot: Vector3 = hit.position
					if prior.is_finite():
						worst = maxf(worst,absf(foot.y-prior.y))
						_require(absf(foot.y-prior.y)<.318,key+" step at "+str(local))
					prior = foot
					test.transform.origin = foot+Vector3.UP*1.012
					test.collision_mask = 1
					var contacts := space.intersect_shape(test,1)
					_require(contacts.is_empty(),key+" obstruction "+str(local))
					samples += 1
	print("BLOCKS ",stage.plan.blocks.size()," samples ",samples," max step ",worst)
	var cargo := 0
	for box: LootContainer in stage.containers:
		seen[box.table_id] = true
		if box.table_id=="bl_courier":
			cargo += 1
		_route(stage.player_spawn.origin,box.global_position,1.91,box.label)
	for key in ["bl_west","bl_mercy","bl_flightline","bl_sunfield","bl_boneyard","bl_trials","bl_blackrock","bl_haven","bl_isolation","bl_courier"]:
		_require(seen.has(key),"Missing stock "+key)
	_require(cargo==5,"Courier boxes %s"%cargo)
	_require(stage.get_node("FieldRecords").get_child_count()==8,"Desk count")
	print("Checked ",routes," routes, ",cargo," dispatch containers, ",seen.size()," loot tables. Errors ",failures)
	raid.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().quit(1 if failures else 0)
