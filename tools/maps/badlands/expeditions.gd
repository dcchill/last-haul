extends Node
## Four live raids using one isolated profile. We traverse long distances by
## sampling navigation routes and move the player to the interaction points.
## Pass an output directory after -- to capture the eight radios instead.
const Evidence := preload("res://scripts/lore/evidence.gd")
const Storage := preload("res://scripts/coop/storage.gd")
const Spatial := preload("res://scripts/field_os/spatial_inventory.gd")
const ROUTES := [
	["ellis_apron", "bl_ellis", "bl_west_orders", "haul_gate", "day", "clear"],
	["ellis_fan", "bl_range", "bl_prototype", "north_freight", "dusk", "clear"],
	["ellis_ridge", "bl_site09", "bl_eidolon_data", "relay_spur", "day", "fog"],
	["ellis_basin", "bl_mercy", "bl_ellis_records", "wash_gate", "day", "clear"],
]

var raid: Raid
var checks := 0
var failures := 0
var travel := 0.0

func _ready() -> void:
	call_deferred("_run")

func _check(condition: bool, description: String) -> bool:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL ", description)
	return condition

func _tick(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

func _run() -> void:
	Profile.save_path = "user://badlands_expeditions_%d.json" % OS.get_process_id()
	Profile.new_profile()
	var args := OS.get_cmdline_user_args()
	var capture := not args.is_empty()
	if capture:
		get_window().position = Vector2i(-5000,-5000)
		get_window().size = Vector2i(960,540)
		Game.settings.merge(Graphics.PRESETS.High,true)
		Game.settings.merge({"psx":false,"blocky_upscale":false,"upscaler":0,"post_fx":true,
			"show_fps":false,"grain":0.0,"dither":0.0,"scanlines":0.0},true)
		Graphics.apply(get_tree())
		ScreenFx.apply()
		DirAccess.make_dir_recursive_absolute(args[0])
	for run: Array in ROUTES:
		if capture and run[0] not in ["ellis_apron", "ellis_ridge"]:
			continue
		var c := Raid.roll_conditions(1 if capture else Profile.begin_raid(), [], "badlands")
		c.merge({"insertion":run[0],"time":run[4],"weather":run[5]},true)
		Raid.BADLANDS.prepare(c)
		if capture:
			c.population = "none"
		var started := Time.get_ticks_msec()
		raid = Raid.new()
		# The normal player, HUD, FIELD OS and extraction settlement run in
		# traversal mode. Only photographic inspection suppresses the HUD.
		raid.headless_test = capture
		raid.setup(c)
		add_child(raid)
		while not raid.started and Time.get_ticks_msec()-started < 120000:
			await get_tree().process_frame
		if not _check(raid.started, "deployment "+run[0]):
			break
		await _tick(18)
		print("DEPLOY ",run[0]," ",c.time," ",c.weather," ",Time.get_ticks_msec()-started," ms")
		if capture:
			await _captures(args[0],run[5]=="fog")
		else:
			await _recover(run)
		raid.free()
		await get_tree().process_frame
	if capture and not failures:
		_sheet(args[0])
	print("RESULT ",checks," checks, ",failures," failures")
	get_tree().quit(1 if failures else 0)

func _approach(target: Node3D) -> void:
	var nav := raid.get_world_3d().navigation_map
	var p := raid.player
	var path := raid.routes.path(nav,p.position,target.global_position)
	if not _check(not path.is_empty() and path[-1].distance_to(target.global_position)<p.interaction_range, "connected "+str(target.name)):
		return
	var length := 0.0
	for i in range(1,path.size()):
		length += path[i-1].distance_to(path[i])
	_check(length>0 and raid.zone.play_limit.distance(path[-1])>18, "path endpoint inside cordon")
	travel += length
	# Stop one metre back along the final approach, clear of the interaction box.
	var stop := path[-1]
	for i in range(path.size()-2,-1,-1):
		if path[i].distance_to(path[-1])>.9:
			stop = path[-1].move_toward(path[i],.9)
			break
	p.position = stop + Vector3.UP*.1
	p.velocity = Vector3.ZERO
	p.reset_physics_interpolation()
	await _tick(15)
	_check(p.is_on_floor() and p.position.distance_to(target.global_position)<p.interaction_range,
		"standing within reach of "+str(target.name)+" at "+str(p.position))

func _recover(run: Array) -> void:
	var z := raid.zone
	var p := raid.player
	travel = 0.0
	p.view.set_third_person(false)
	_check(z.insertion_id==run[0] and p.is_on_floor(), "chosen insertion")
	var initial := p.position
	p.intent_override = DPMIntent.new()
	p.intent_override.move = Vector2(0,-1)
	await _tick(25)
	p.intent_override.move = Vector2.ZERO
	_check(p.position.distance_to(initial)>.25, "walk from insertion")
	var carried := {}
	if run[0]=="ellis_apron":
		_measure()
		carried = await _household()
	var records: Array = []
	var stops := PackedStringArray([run[1]])
	if run[0]=="ellis_apron":
		stops.insert(0,"bl_sunfield")
	for stop: String in stops:
		var desk := z.get_node("FieldRecords/Evidence_"+stop)
		await _approach(desk)
		desk.interact(p)
		_check(raid.inventory_ui.is_open and desk.record_id in Evidence.discovered(), "inspect "+stop)
		raid.inventory_ui.abort()
		records.append_array(desk.records)
	var item: ItemStack
	for box: LootContainer in z.containers:
		if box.table_id!="bl_courier":
			continue
		for stack: ItemStack in box.grid.stacks():
			if stack.id!=run[2]:
				continue
			await _approach(box)
			_check(Storage.unobstructed(p,box), "cargo sightline "+box.label)
			if run[0]=="ellis_basin":
				await _third_person_search(box)
			else:
				box.interact(p)
			_check(box.searched and raid.inventory_ui.container==box, "open "+box.label)
			_check(box.grid.transfer_to(stack,p.loadout), "transfer "+stack.id)
			raid.inventory_ui.abort()
			item = stack
			break
		if item:
			break
	_check(item!=null and item.found_in_raid and p.loadout.holds(item), "issue carried "+run[2])
	var radio: ExtractionPoint = z.extractions.filter(func(e): return e.extract_id==run[3])[0]
	await _approach(radio)
	_check(radio.player_in_zone(p), "at station "+run[3])
	radio.interact(p)
	_check(radio.state=="calling", "radio started")
	# Advance the countdown in two parts to check the hold, then settle via Game.
	radio._process(radio.countdown*.5)
	_check(not raid.finished and radio.progress()>.4, "holding")
	radio._process(radio.countdown*.5+.1)
	_check(raid.finished and Profile.last_result.get("extract_name")==radio.display_name, "extracted at "+run[3])
	_check(Profile.load_save(), "reload isolated profile")
	for id: String in carried:
		_check(Profile.loadout.count_item(id)+Profile.stash.count_of(id)==carried[id],"saved once "+id)
	_check(Profile.flags.get("ellis_recoveries",{}).has(run[2]), "physical return filed "+run[2])
	for entry: Dictionary in records:
		_check(entry.id in Evidence.discovered(), "copy saved "+entry.id)
	print("ROUTE ",run[0]," -> "," -> ".join(stops)," -> ",run[2]," -> ",run[3]," ",roundi(travel)," m / %.2f min" % (travel/DPMConfig.shared().walk_speed/60.0)," recovered ",Profile.stats.extracts)

func _stand_at(source: Node3D) -> void:
	var p := raid.player
	p.position = source.get_parent().to_global(source.get_meta("stand"))+Vector3.UP*.07
	p.velocity = Vector3.ZERO
	p.reset_physics_interpolation()
	var aim := p.eye_pos().direction_to(Spatial.source_point(source))
	p._yaw = atan2(-aim.x,-aim.z)
	p.dpm.state.body_yaw = p._yaw
	p._pitch = asin(aim.y)
	await _tick(16)
	_check(p.is_on_floor() and Storage.unobstructed(p,source) and p.focus==source,"focus on "+str(source.name))

func _household() -> Dictionary:
	var p := raid.player
	var home := raid.zone.get_node("Districts/block_163")
	var counts := {}
	var boxes := home.get_children().filter(func(n):return n is LootContainer)
	_check(boxes.size()==5,"separate room storage at 163")
	var fridge: LootContainer = boxes.filter(func(b):return b.get_meta("fixture")=="fridge")[0]
	if not _check(not fridge.grid.is_empty(),"kitchen supply at 163"):
		return counts
	var item: ItemStack = fridge.grid.stacks().front()
	var before := p.loadout.count_item(item.id)
	var quantity := item.count
	await _stand_at(fridge)
	Input.action_press("interact")
	for i in 255:
		await _tick(1)
		if raid.inventory_ui.container==fridge:
			break
	Input.action_release("interact")
	_check(fridge.searched and raid.inventory_ui.container==fridge,"search fridge through player input")
	_check(fridge.grid.transfer_to(item,p.loadout),"transfer provisions")
	raid.inventory_ui.abort()
	var tops := get_tree().get_nodes_in_group("loose_items").filter(func(n):return n.has_meta("stand") and n.get_parent().home and n.stack.id!=item.id and n.stack.id!="med_bandage")
	if _check(not tops.is_empty(),"eligible table pickup"):
		var pickup: LooseItem = tops.front()
		var id := pickup.stack.id
		var n := p.loadout.count_item(id)+pickup.stack.count
		await _stand_at(pickup)
		pickup.interact(p)
		pickup.interact(p)
		await _tick(3)
		_check(not is_instance_valid(pickup) and p.loadout.count_item(id)==n,"take from table exactly once")
		counts[id] = n+Profile.stash.count_of(id)
	await _stand_at(fridge)
	fridge.interact(p)
	_check(fridge.searched and fridge.grid.is_empty() and p.loadout.count_item(item.id)==before+quantity,"empty after leaving and returning")
	raid.inventory_ui.abort()
	counts[item.id] = before+quantity+Profile.stash.count_of(item.id)
	print("HOUSE 163 searches ",boxes.size()," kitchen ",item.id," saved totals ",counts)
	return counts

func _third_person_search(box: LootContainer) -> void:
	var p := raid.player
	var target := Spatial.source_point(box)
	var barrier := StaticBody3D.new()
	var obstacle := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(.45,.6,.45)
	obstacle.shape = shape
	barrier.add_child(obstacle)
	raid.add_child(barrier)
	barrier.global_position = p.eye_pos().lerp(target,.5)
	await _tick(3)
	_check(not Storage.unobstructed(p,box), "intervening solid blocks suitcase")
	barrier.free()
	await _tick(3)
	_check(Storage.unobstructed(p,box), "suitcase visible again")
	p.view.set_third_person(true)
	var aim := p.eye_pos().direction_to(target)
	for i in 12:
		p._yaw = atan2(-aim.x,-aim.z)
		p._pitch = asin(aim.y)
		p.dpm.state.body_yaw = p._yaw
		await _tick(3)
		if p.focus==box:
			break
		aim = p.view.chase.global_position.direction_to(target)
	if not _check(p.focus==box,"third-person suitcase focus"):
		return
	Input.action_press("interact")
	for i in 240:
		await _tick(1)
		if raid.inventory_ui.container==box or (i>4 and p.hold_target==null):
			break
	Input.action_release("interact")
	await _tick(16)
	_check(p.view.third_person and p.spatial_inventory and raid.inventory_ui.container==box,
		"third-person search opens spatial inventory")
	print("SEARCH ",box.label," third person ",p.view.third_person," spatial ",p.spatial_inventory," eye distance ",p.eye_pos().distance_to(target))

func _measure() -> void:
	var z := raid.zone
	var nav := raid.get_world_3d().navigation_map
	var starts := {}
	for site in z.plan.sites:
		starts[site[0]] = Vector3(site[1],site[2],site[3])
	for origin in starts:
		var row := PackedInt32Array()
		for dest in starts:
			if origin==dest:
				row.append(0)
				continue
			var path := raid.routes.path(nav,starts[origin],starts[dest])
			_check(not path.is_empty() and path[0].distance_to(starts[origin])<1 and path[-1].distance_to(starts[dest])<1, "district route "+origin+" to "+dest)
			var length := 0.0
			for i in range(1,path.size()):
				length += path[i-1].distance_to(path[i])
			row.append(roundi(length))
		print("DISTRICTS ",origin," ",row)
	for ins in z.insertions:
		starts[ins.id] = ins.pos
	for name in starts:
		var row := PackedInt32Array()
		for radio: ExtractionPoint in z.extractions:
			var path := raid.routes.path(nav,starts[name],radio.zone_pos())
			_check(not path.is_empty() and path[0].distance_to(starts[name])<1 and path[-1].distance_to(radio.zone_pos())<1, "route "+name+" to "+radio.display_name)
			var length := 0.0
			for i in range(1,path.size()):
				length += path[i-1].distance_to(path[i])
			row.append(roundi(length))
		print("DISTANCE ",name," ",row)

func _captures(folder: String, fog: bool) -> void:
	raid.player.set_physics_process(false)
	raid.player.hide()
	raid.zone.get_node("DayCycle").set_process(false)
	var camera := Camera3D.new()
	raid.add_child(camera)
	camera.far = 16000
	camera.fov = 65
	camera.current = true
	var lamp := raid.player.flashlight.duplicate() as SpotLight3D
	camera.add_child(lamp)
	for mode in (["fog"] if fog else ["day","near","dusk","flashlight","post_off"]):
		Game.settings.post_fx = mode!="post_off"
		ScreenFx.apply()
		lamp.visible = mode=="flashlight"
		raid.zone.light_for_hour(23.0 if lamp.visible else (17.4 if mode=="dusk" else 9.7))
		for radio: ExtractionPoint in raid.zone.extractions:
			var post := radio.get_node("CallPost") as MeshInstance3D
			var d := 1.55 if mode=="near" else (4.0 if lamp.visible else 7.0)
			var at := post.to_global(Vector3(.23*d,0,d))
			var ray := PhysicsRayQueryParameters3D.create(at+Vector3.UP*1.5,at-Vector3.UP*2,1)
			ray.exclude = [raid.player.get_rid()]
			var ground := raid.get_world_3d().direct_space_state.intersect_ray(ray)
			if not _check(not ground.is_empty(),"inspection footing "+radio.extract_id):
				continue
			camera.position = ground.position+Vector3.UP*1.68
			camera.look_at(post.global_position+Vector3.UP*(1.03 if mode=="near" else 1.65))
			raid.zone.grade.snap()
			for i in 12:
				await RenderingServer.frame_post_draw
			var path := folder.path_join(radio.extract_id+"_"+mode+".jpg")
			_check(get_viewport().get_texture().get_image().save_jpg(path,.88)==OK, "capture "+path)
			print("CAPTURE ",radio.extract_id," ",mode," ",camera.position)

func _sheet(folder: String) -> void:
	var ids := ["return_ellis_apron","return_ellis_fan","return_ellis_ridge","return_ellis_basin",
		"wash_gate","north_freight","relay_spur","haul_gate"]
	var modes := ["day","near","dusk","fog","flashlight","post_off"]
	var sheet := Image.create_empty(288*modes.size(),162*ids.size(),false,Image.FORMAT_RGB8)
	for row in ids.size():
		for col in modes.size():
			var frame := Image.load_from_file(folder.path_join(ids[row]+"_"+modes[col]+".jpg"))
			frame.resize(288,162,Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(frame,Rect2i(0,0,288,162),Vector2i(288*col,162*row))
	_check(sheet.save_jpg(folder.path_join("sheet.jpg"),.90)==OK,"inspection sheet")
