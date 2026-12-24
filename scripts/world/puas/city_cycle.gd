extends RefCounted
## Optional regression. Leave the player outside after closing up and
## send only an inspection camera to the west end of East Main and back.
const FAR := Vector3(-358.97,31.2,-198.84)
var test: Node
var raid: Raid
var host: Node3D
var player: Player


func _identity() -> Dictionary:
	var solids := []
	var triggers := []
	var doors := []
	var lamps := []
	for row: Dictionary in raid.get("buildings").values():
		if "city-near-shadows" in OS.get_cmdline_user_args():
			for lamp: OmniLight3D in row.host.find_children("*","OmniLight3D",true,false):
				if lamp.shadow_enabled and lamp.omni_range <= 7.:
					lamps.append([lamp.get_instance_id(),lamp.distance_fade_enabled,lamp.distance_fade_shadow,
						lamp.distance_fade_length,lamp.distance_fade_begin,lamp.light_energy,lamp.global_transform])
		for node: CollisionObject3D in row.host.find_children("*","CollisionObject3D",true,false):
			if node.has_meta("interactable"):
				var target: Node = node.get_meta("interactable")
				triggers.append([node.get_instance_id(),target.get_instance_id(),node.collision_layer])
			if node.collision_layer & 1:
				solids.append(node.get_instance_id())
		for node: Node in row.host.get_children():
			if node is Door:
				var link := node.get_node("Threshold") as NavigationLink3D
				doors.append([node.get_instance_id(),node.panel.get_instance_id(),node.locked,node.is_open,
					link.get_instance_id(),link.enabled])
	var sources := []
	for box: LootContainer in raid.zone.containers:
		var items := []
		for stack: ItemStack in box.grid.stacks():
			items.append([stack.get_instance_id(),stack.id,stack.count])
		sources.append([box.get_instance_id(),box.grid.get_instance_id(),box.searched,items])
	var carried := []
	for stack: ItemStack in player.loadout.all_stacks_flat():
		carried.append([stack.get_instance_id(),stack.id,stack.count])
	var stations := []
	for node: Node in raid.get_tree().get_nodes_in_group("field_stations"):
		stations.append([node.get_instance_id(),node.station_id,node.live()])
	return {"solids":solids,"triggers":triggers,"doors":doors,"sources":sources,"carried":carried,
		"stations":stations,"lamps":lamps,"sheets":Profile.tablet.files.duplicate(true),"path":Profile.save_path,
		"in_progress":Profile.raid_in_progress,"ticket":Profile.career.ticket,"serial":Profile.raid_counter,
		"player":player.get_instance_id(),"loadout":player.loadout.get_instance_id()}


func _details(layer: Node3D) -> Array:
	var result := []
	for item: VisualInstance3D in layer.find_children("*","VisualInstance3D",true,false):
		result.append([item.get_class(),item.is_visible_in_tree(),item.global_transform,item.get_aabb()])
	return result


func _reopen(door: String, id: String) -> void:
	var box := host.get_node("Storage_"+id) as LootContainer
	var previous: int = raid.stats.containers_searched
	if door == "staff":
		await test._go(1.15,-1.83,true)
		await test._go(.65,-1.83)
		await test._go(.65,-8.08)
		await test._go(-5.25,-8.08)
		await test._go(-5.25,-8.78)
		await test._toggle(door)
		await test._go(-5.25,-11.84)
		await test._go(-4.49,-11.84)
		await test._go(-4.49,-14.)
	else:
		await test._go(-3.36,1.,true)
		await test._toggle(door)
		await test._go(-3.36,-2.04)
		await test._go(-3.36,-16.16)
		await test._go(-3.267,-17.342)
	var stand: Vector3 = box.get_meta("stand")
	await test._walk(stand.x,stand.z)
	await test._use(box,box.global_position)
	test._check(test.tablet.is_open and test.tablet.container == box and box.searched
		and box.get_interact_time(player) == 0. and box.grid.is_empty()
		and raid.stats.containers_searched == previous+1, "one empty drawer interaction after return")
	test.tablet.abort()
	await test._ticks(24)
	if door == "staff":
		await test._go(-4.49,-14.)
		await test._go(-4.49,-11.84)
		await test._go(-5.25,-11.84)
		await test._go(-5.25,-8.78)
		await test._toggle(door)
		await test._go(-5.25,-8.08)
		await test._go(.65,-8.08)
		await test._go(.65,-1.83)
		await test._go(1.15,-1.83)
		await test._go(1.15,2.85,true)
	else:
		await test._go(-3.36,-16.16)
		await test._go(-3.36,-1.41)
		await test._go(-3.36,1.65,true)
		await test._toggle(door)
		await test._go(-3.36,3.05,true)


func _remote_position() -> Vector3:
	# Preserve both original control views unless new frontages have grown
	# into those views. Only the camera moves. Measure clearance from every
	# footprint in the horizontal plane, as both stream managers do.
	var skyline := "city-lod" in OS.get_cmdline_user_args()
	var retire: float = load("res://scripts/world/puas/city_lod.gd").RETIRE if skyline else preload("city_cells.gd").RETIRE
	var desired := host.global_position + Vector3(-320.,6.,-180.) if skyline else FAR
	var origin := Vector2(host.global_position.x,host.global_position.z)
	var offset := Vector2(desired.x,desired.z) - origin
	var step := (Vector2.LEFT if offset.is_zero_approx() else offset.normalized()) * 64.
	var bounds := []
	var limit := 0.
	for row: Dictionary in raid.get("buildings").values():
		var centre: Vector3 = row.host.to_global(Vector3(0.,0.,-row.plan.depth*.5))
		var radius := Vector2(row.plan.width,row.plan.depth).length()*.5
		var point := Vector2(centre.x,centre.z)
		bounds.append([point,retire+radius+1.])
		limit = maxf(limit,point.distance_to(origin)+retire+radius+2.)
	for ring in ceili(limit/64.)+1:
		for yaw in 16:
			var point := origin + (offset+step*ring).rotated(TAU*yaw/16.)
			if bounds.all(func(b): return point.distance_to(b[0]) > b[1]):
				if ring or yaw:
					print("CITY survey adjusted from ",desired," to ",point)
				return Vector3(point.x,desired.y,point.y)
	return desired


func run(walk: Node) -> void:
	test = walk
	raid = test.raid
	player = raid.player
	host = test.site
	var manager := raid.get("site").get_node_or_null("ShopCells") as Node
	var id: String = test.plan.id
	if not manager or test.exercise or id not in ["main_1801","main_1787"]:
		test._check(false,"use city-cycle with city-stream and a Deane or Franklin property walk")
		return
	var conditional := id == "main_1787"
	var door := "shop" if conditional else "staff"
	var drawer := "winding" if conditional else "ledger"
	var gate := host.get_node("Door_"+door) as Door
	var initial := host.get_node("RetailDetail") as Node3D
	var instance := initial.get_instance_id()
	var before := _details(initial)
	var visible := before.filter(func(row): return row[1]).size()
	var record := _identity()
	test._check(record.triggers.size() >= record.sources.size() and record.in_progress and
		record.serial == raid.admission and record.path.begins_with("user://puas_"), "registered contacts and admission")
	var progress: Dictionary = manager.stats()
	var standing := player.global_position
	test._check(not gate.is_open and not gate.locked and visible > 0,"closed unlocked door with visible interior")
	if conditional:
		test._check(Profile.tablet.files.has("credential/main_1787_service"),"credential retained")
	for socket: Dictionary in test.plan.searches:
		var box := host.get_node("Storage_"+socket.id) as LootContainer
		test._check(box.searched and box.grid.is_empty(),"all handles searched before departure")
	var current := raid.get_viewport().get_camera_3d()
	var remote := Camera3D.new()
	raid.add_child(remote)
	remote.global_position = _remote_position()
	remote.make_current()
	var skyline: RefCounted
	if "city-lod" in OS.get_cmdline_user_args():
		skyline = load("res://tools/architecture/puas/skyline_cycle.gd").new()
		await skyline.call("leave",test,remote)
	await test._ticks(10)
	var far: Dictionary = manager.stats()
	test._check(not is_instance_id_valid(instance) and not host.has_node("RetailDetail")
		and far.resident == 0 and far.retired > progress.retired,"all detailed interiors retired")
	test._check(record == _identity(),"resident gameplay state during retirement")
	if skyline:
		await skyline.call("approach",test,remote,standing)
	current.make_current()
	remote.free()
	await test._ticks(18)
	var after := host.get_node_or_null("RetailDetail") as Node3D
	if not after:
		test._check(false,"nearby interior missing after return")
		return
	var returned: Dictionary = manager.stats()
	test._check(after.get_instance_id() != instance and after.is_visible_in_tree()
		and _details(after) == before and returned.revisits > progress.revisits,
		"recreated the visible furniture at identical transforms")
	test._check(record == _identity() and standing.distance_to(player.global_position) < .08,
		"unchanged doors, triggers, ownership and player after return")
	await _reopen(door,drawer)
	test._check(record == _identity() and not gate.locked and not gate.is_open,
		"reopened and reclosed without a second roll or losing access")
	if "city-near-shadows" in OS.get_cmdline_user_args():
		var local := 0
		for lamp: Array in record.lamps:
			if lamp[1] and lamp[2] == 12. and lamp[3] == 8.:
				local += 1
		test._check(local > 0, "local lamp shadows active throughout the return")
		print("CITY retained omni shadows ",local,"/",record.lamps.size()," fade_m=12-20")
	print("CITY cycle ",id," visible_nodes=",visible," resident=",progress.resident,"/",far.resident,
		"/",returned.resident," objects=",record.solids.size()," triggers=",record.triggers.size(),
		" storage=",record.sources.size()," doors=",record.doors.size()," stations=",record.stations.size(),
		" reopened=",drawer," max_stream_us=",returned.peak_frame_us," locked=",gate.locked," closed=",not gate.is_open)
