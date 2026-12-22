extends "res://tools/maps/badlands/expeditions.gd"
## Use the same movement driver and interaction witnesses as the existing
## route tests. The only jumps are between lots and the search witnesses.
const Diner := preload("res://scripts/world/badlands/diner.gd")
const Walk := preload("res://tools/bunker/walk_route.gd")
var out := ""
var carried := {}
var path_data := {}
var counters_only := false

func _run() -> void:
	# Two simultaneous Flatpak runs can have the same sandbox PID.
	Profile.save_path = "user://badlands_diners_%d_%d.json" % [
		OS.get_process_id(),int(Time.get_unix_time_from_system()*1000000)]
	Profile.new_profile()
	var args := OS.get_cmdline_user_args()
	counters_only = args.has("counters")
	if not args.is_empty() and args[0]!="counters":
		out = args[0]
		DirAccess.make_dir_recursive_absolute(out)
		get_window().position = Vector2i(-5000,-5000)
		get_window().size = Vector2i(1280,720)
		Game.settings.merge(Graphics.PRESETS.High,true)
		Game.settings.merge({"psx":false,"blocky_upscale":false,"upscaler":0,
			"show_fps":false,"grain":0.0,"dither":0.0,"scanlines":0.0},true)
		Graphics.apply(get_tree())
		ScreenFx.apply()
	var c := Raid.roll_conditions(Profile.begin_raid(),[],"badlands")
	c.merge({"insertion":"ellis_basin","time":"day","weather":"clear","population":"none"},true)
	Raid.BADLANDS.prepare(c)
	raid = Raid.new()
	raid.setup(c)
	add_child(raid)
	var start := Time.get_ticks_msec()
	while not raid.started and Time.get_ticks_msec()-start<120000:
		await get_tree().process_frame
	if not _check(raid.started,"Badlands raid startup"):
		get_tree().quit(1)
		return
	await _tick(16)
	print("DEPLOY ",raid.zone.insertion_id," seed ",c.seed," ms ",Time.get_ticks_msec()-start)
	var count := 0
	var sheds := 0
	var pickups := 0
	for lot in raid.zone.get_node("Districts").get_children():
		if not lot is MapBuilding or not lot.layout.has("use"):
			continue
		if lot.layout.family=="shed" and lot.layout.site!=0:
			var receives: bool = lot.layout.use in ["stores","shed"]
			var signs := lot.get_children().filter(func(node):return node is Label3D and node.text=="RECEIVING")
			_check(signs.size()==int(receives),"receiving legend "+str(lot.name))
			sheds += 1
		if lot.layout.use!="cafe":
			continue
		count += 1
		_check(lot.has_node("CounterStools") and lot.get_node("CounterStools").get_child_count()==3,
			"three counter stools "+str(lot.name))
		_check(lot.has_node("WindowBenches") and lot.get_node("WindowBenches").get_child_count()==8,
			"four window seats with backs "+str(lot.name))
		raid.player.view.set_third_person(false)
		_check_counter(lot,false)
		if counters_only:
			var at: Vector3 = lot.to_global(Vector3(2.68-lot.layout.w*.5,0,1.68-lot.layout.d*.5))
			raid.zone.land.focus(at)
			raid.player.position = at+Vector3.UP*.07
			raid.player.velocity = Vector3.ZERO
			raid.player._yaw = lot.rotation.y
			raid.player._pitch = -.67
			raid.player.reset_physics_interpolation()
			await _tick(22)
			await _snapshot(str(lot.name)+"_closed")
			await _storage(lot)
			continue
		await _walk_lot(lot)
		await _storage(lot)
		for item in lot.get_children():
			if item is LooseItem and item.has_meta("stand"):
				await _collect(item)
				pickups += 1
	if not counters_only:
		_check(pickups>0,"active table pickup")
	_check(count==6 and sheds==22,"production placements")
	print("VISITED ",count," restaurants, checked ",sheds," service bays")
	if out.is_empty() and not counters_only:
		await _street_entries()
	if not out.is_empty():
		var f := FileAccess.open(out.path_join("cameras.json"),FileAccess.WRITE)
		f.store_string(JSON.stringify(path_data,"\t")+"\n")
		f.close()
	if counters_only:
		print("RESULT ",checks," checks, ",failures," failures")
		get_tree().quit(1 if failures else 0)
		return
	var radio: ExtractionPoint = raid.zone.extractions.front()
	await _approach(radio)
	radio.interact(raid.player)
	if _check(radio.state=="calling","extraction call"):
		radio._process(radio.countdown+.1)
		_check(raid.finished and Profile.last_result.get("extract_name")==radio.display_name,"extracted")
		_check(Profile.load_save(),"reload")
		_check(not carried.is_empty(),"returned supplies")
		for id: String in carried:
			_check(Profile.loadout.count_item(id)+Profile.stash.count_of(id)==carried[id],"saved once "+id)
		print("DEPART ",radio.display_name," ",carried)
	print("RESULT ",checks," checks, ",failures," failures")
	get_tree().quit(1 if failures else 0)

func _street_entries() -> void:
	var count := 0
	var player := raid.player
	for lot in raid.zone.get_node("Districts").get_children():
		if not lot is MapBuilding or not lot.layout.has("use"):
			continue
		if lot.layout.use!="adobe" and (lot.layout.family!="trade" or lot.layout.use=="cafe"):
			continue
		var walk := Walk.new()
		var b: float = lot.layout.d*.5
		var start: Vector3 = lot.to_global(Vector3(0,.2,b+5.27))
		raid.zone.land.focus(start)
		player.position = start
		player.velocity = Vector3.ZERO
		player.reset_physics_interpolation()
		await _tick(22)
		var target: Vector3 = lot.to_global(Vector3(0.,0.,b-1.))
		var arrived := await walk.walk(player,target,str(lot.name),250)
		_check(arrived,str(walk.failures))
		player.intent_override = null
		if arrived:
			count += 1
	print("ENTERED ",count," other shops and adobe homes from yard")
	_check(count==58,"street entries")

func _walk_lot(lot: MapBuilding) -> void:
	var driver := Walk.new()
	var p := raid.player
	var b: float = lot.layout.d*.5
	var a: float = lot.layout.w*.5
	var start := lot.to_global(Vector3(0,.08,b+2.49))
	raid.zone.land.focus(start)
	p.position = start
	p.velocity = Vector3.ZERO
	p._yaw = lot.rotation.y
	p._pitch = 0
	p.reset_physics_interpolation()
	await _tick(16)
	var route := [
		Vector3(0,0,b+.66),Vector3(0,0,b-1.3),Vector3(0,0,.91),
		Vector3(2.05-a,0,.91),Vector3(0,0,.91),Vector3(0,0,-3.38),
		Vector3(a-1.12,0,-3.38),Vector3(0,0,-3.38),Vector3(0,0,-b-.59)]
	for i in route.size():
		if not await driver.walk(p,lot.to_global(route[i]),str(i),280):
			break
		if lot.name in [&"block_150",&"block_214"]:
			await _snapshot("%s_%02d"%[lot.name,i])
	p.intent_override = null
	_check(driver.reached.size()==route.size(),str(lot.name)+" "+str(driver.failures))
	print("WALK ",lot.name," points ",driver.reached.size()," distance ",snappedf(driver.travelled,.1))

func _snapshot(key: String) -> void:
	if out.is_empty():
		return
	await _tick(3)
	await RenderingServer.frame_post_draw
	var cam := get_viewport().get_camera_3d()
	path_data[key] = [str(cam.global_position),str(cam.global_rotation_degrees),cam.fov,raid.zone.daylight_hour]
	get_viewport().get_texture().get_image().save_jpg(out.path_join(key+".jpg"),.93)

func _collect(item: LooseItem) -> void:
	var p := raid.player
	var id := item.stack.id
	var count := p.loadout.count_item(id)+item.stack.count
	await _stand_at(item)
	item.interact(p)
	item.interact(p)
	await _tick(3)
	if _check(not is_instance_valid(item) and p.loadout.count_item(id)==count,"single pickup "+id):
		carried[id] = count+Profile.stash.count_of(id)
		print("PICKUP ",id," total ",count)

func _storage(lot: MapBuilding) -> void:
	var boxes := lot.get_children().filter(func(n):return n is LootContainer)
	_check(boxes.size()==4,"four compartments "+str(lot.name))
	for box: LootContainer in boxes:
		if counters_only and box.get_meta("fixture")!="kitchen_counter":
			continue
		await _stand_at(box)
		if lot.name==&"block_180" and box.get_meta("fixture")=="checkout":
			await _third_person_search(box)
			raid.inventory_ui.abort()
			raid.player.view.set_third_person(false)
			await _tick(15)
			continue
		Input.action_press("interact")
		for i in 255:
			await _tick(1)
			if raid.inventory_ui.container==box:
				break
		Input.action_release("interact")
		if _check(box.searched and raid.inventory_ui.container==box,"search "+box.label):
			var fixture: String = box.get_meta("fixture")
			print("OPEN ",lot.name," ",fixture)
			if fixture=="kitchen_counter":
				_check_counter(lot,true)
			if lot.name in [&"block_150",&"block_214"] or fixture=="kitchen_counter":
				await _snapshot(str(lot.name)+"_"+fixture)
			if lot.name in [&"block_150",&"block_214"] and not box.grid.is_empty():
				var item: ItemStack = box.grid.stacks().front()
				var count := raid.player.loadout.count_item(item.id)+item.count+Profile.stash.count_of(item.id)
				if _check(box.grid.transfer_to(item,raid.player.loadout),"transfer "+item.id):
					carried[item.id] = count
					print("TRANSFER ",lot.name," ",box.label," ",item.id)
					raid.inventory_ui.abort()
					await _tick(14)
					box.interact(raid.player)
					_check(raid.inventory_ui.container==box and not box.grid.stacks().has(item),"reopen "+box.label)
		raid.inventory_ui.abort()
		await _tick(13)

func _check_counter(lot: MapBuilding,opened: bool) -> void:
	var fixed := lot.get_node_or_null("Textured_kitchen_counter") as MultiMeshInstance3D
	var source: ArrayMesh = Props.entry("kitchen_counter#open" if opened else "kitchen_counter").mesh
	var result: ArrayMesh
	if fixed:
		result = fixed.multimesh.mesh
	else:
		for node in lot.get_children():
			if node is LootContainer and node.get_meta("fixture")=="kitchen_counter":
				result = node.prop_mesh.mesh
	if not _check(result!=null,"live sink "+str(lot.name)):
		return
	var vertices: PackedVector3Array = result.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var original: PackedVector3Array = source.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = result.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
	var uv_source: PackedVector2Array = source.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
	var mirrored := 0
	var above := Diner.divider_edge(vertices,.870)
	var below := Diner.divider_edge(vertices,.715)
	var delta := 0
	var precise := vertices.size()==original.size()
	if precise:
		for i in vertices.size():
			if not uv[i].is_equal_approx(uv_source[i]):
				mirrored += 1
				precise = precise and uv[i].x>.268 and uv[i].x<.364 and is_equal_approx(uv_source[i].y,uv[i].y)
			if not vertices[i].is_equal_approx(original[i]):
				delta += 1
				precise = precise and (vertices[i]-original[i]).is_equal_approx(Vector3.DOWN*.155)
	for i in source.get_surface_count():
		precise = precise and source.surface_get_material(i)==result.surface_get_material(i)
	print("DIVIDER ",lot.name," opened ",opened," above ",above.size()," below ",below.size()," changed ",delta," mirrored ",mirrored)
	precise = precise and mirrored==(154 if delta==28 else 0)
	_check(above.is_empty() and below.size()==28 and precise and delta in [0,28],"counter geometry "+str(lot.name))
