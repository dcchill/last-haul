extends Node
## Blackwater live raid. Sample a nearby floor on the navmesh, then use
## ordinary focus, hold input, inventory and departure on an isolated profile.
const Spatial := preload("res://scripts/field_os/spatial_inventory.gd")
const Storage := preload("res://scripts/coop/storage.gd")
const STOPS := [
	["Buildings/East/Family Cabin", "Fridge"],
	["Buildings/East/Family Cabin", "Bathroom Cabinet"],
	["Buildings/East/Boat Repair Shed", "Tool Chest"],
	["Buildings/Northwest/Bait & Tackle Marina Store", "Till"],
]
var raid: Raid
var failures := 0

func _ready() -> void:
	call_deferred("_run")

func _tick(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

func _check(ok: bool, message: String) -> bool:
	if not ok:
		failures += 1
		printerr("FAIL ",message)
	return ok

func _focus(box: LootContainer) -> bool:
	var p := raid.player
	var nav := raid.get_world_3d().navigation_map
	var point := Spatial.source_point(box)
	var space := raid.get_world_3d().direct_space_state
	for i in 48:
		var goal: Vector3 = point+Vector3.FORWARD.rotated(Vector3.UP,TAU*i/16.0)*[1.35,.95,1.68][i/16]
		var spot := NavigationServer3D.map_get_closest_point(nav,goal)
		if spot.distance_to(point)>2.0 or spot.distance_to(point)<.55:
			continue
		var query := PhysicsRayQueryParameters3D.create(spot+Vector3.UP*1.57,point,DPMEnv.WORLD_AND_DOORS | (1<<4))
		var hit := space.intersect_ray(query)
		if hit.is_empty() or p._resolve_interactable(hit.collider)!=box:
			continue
		p.position = spot+Vector3.UP*.07
		p.velocity = Vector3.ZERO
		p.reset_physics_interpolation()
		await _tick(12)
		var aim := p.eye_pos().direction_to(point)
		p._yaw = atan2(-aim.x,-aim.z)
		p.dpm.state.body_yaw = p._yaw
		p._pitch = asin(aim.y)
		await _tick(6)
		if p.is_on_floor() and p.focus==box and Storage.unobstructed(p,box):
			return true
	return false

func _open(box: LootContainer) -> bool:
	Input.action_press("interact")
	for frame in 300:
		await _tick(1)
		if raid.inventory_ui.container==box:
			break
	Input.action_release("interact")
	return _check(box.searched and raid.inventory_ui.container==box,"hold to search "+box.label)

func _loose(carried: Dictionary) -> void:
	var p := raid.player
	var total := 0
	for pickup: LooseItem in get_tree().get_nodes_in_group("loose_items"):
		if not raid.zone.is_ancestor_of(pickup) or not pickup.has_meta("stand"):
			continue
		var id := pickup.stack.id
		var count := p.loadout.count_item(id)+pickup.stack.count
		p.position = pickup.get_parent().to_global(pickup.get_meta("stand"))+Vector3.UP*.07
		p.velocity = Vector3.ZERO
		p.reset_physics_interpolation()
		await _tick(14)
		var aim := p.eye_pos().direction_to(Spatial.source_point(pickup))
		p._yaw = atan2(-aim.x,-aim.z)
		p.dpm.state.body_yaw = p._yaw
		p._pitch = asin(aim.y)
		await _tick(6)
		if not _check(p.is_on_floor() and p.focus==pickup and Storage.unobstructed(p,pickup),"reach "+id):
			continue
		print("SURFACE ",id," at ",pickup.global_position)
		pickup.interact(p)
		pickup.interact(p)
		await _tick(3)
		if _check(not is_instance_valid(pickup) and p.loadout.count_item(id)==count,"take once "+id):
			carried[id] = count+Profile.stash.count_of(id)
			total += 1
	_check(total==4,"four authored table pickups")

func _run() -> void:
	Profile.save_path = "user://camp_searches_%d.json" % OS.get_process_id()
	Profile.new_profile()
	var c := Raid.roll_conditions(Profile.begin_raid(),[],"everglades")
	c.population = "none"
	raid = Raid.new()
	raid.setup(c)
	add_child(raid)
	var start := Time.get_ticks_msec()
	while not raid.started and Time.get_ticks_msec()-start<120000:
		await get_tree().process_frame
	if not _check(raid.started,"deployment"):
		get_tree().quit(1)
		return
	raid.clear_infected()
	raid.clear_scavengers()
	await _tick(18)
	var p := raid.player
	p.view.set_third_person(false)
	var carried := {}
	for stop: Array in STOPS:
		var site := raid.zone.get_node(stop[0])
		var boxes := raid.zone.containers.filter(func(b):return site.is_ancestor_of(b) and b.label==stop[1])
		if not _check(boxes.size()==1,"unique "+str(stop)):
			continue
		var box: LootContainer = boxes.front()
		if not _check(not box.locked and not box.searched and await _focus(box),"floor and focus "+str(stop)):
			continue
		if not await _open(box):
			continue
		print("SEARCH ",stop," ",p.position," stacks ",box.grid.stacks().size())
		var moved: ItemStack
		if not box.grid.is_empty():
			moved = box.grid.stacks().front()
			var id := moved.id
			var count := p.loadout.count_item(id)+Profile.stash.count_of(id)+moved.count
			if _check(box.grid.transfer_to(moved,p.loadout),"transfer "+id):
				carried[id] = count
				print("TRANSFER ",id," total ",count)
		raid.inventory_ui.abort()
		await _tick(10)
		if await _focus(box) and await _open(box):
			_check(not moved or moved not in box.grid.stacks(),"reopening does not refill "+box.label)
			raid.inventory_ui.abort()
		else:
			_check(false,"reopen "+box.label)
		await _tick(10)
	await _loose(carried)
	_check(not carried.is_empty(),"returned items")
	var radio: ExtractionPoint = raid.zone.extractions.front()
	p.position = radio.zone_pos()+Vector3.UP*.12
	p.velocity = Vector3.ZERO
	p.reset_physics_interpolation()
	await _tick(24)
	radio.interact(p)
	if _check(radio.player_in_zone(p) and radio.state=="calling","hold at "+radio.display_name):
		radio._process(radio.countdown+.1)
		print("AT EXIT ",radio.state," ",p.dead," ",p.position," ",radio.zone_pos())
		_check(raid.finished and Profile.last_result.get("extract_name")==radio.display_name,"extracted")
		_check(Profile.load_save(),"reload")
		for id: String in carried:
			_check(Profile.loadout.count_item(id)+Profile.stash.count_of(id)==carried[id],"persisted once "+id)
		print("DEPART ",radio.display_name," ",carried)
	print("RESULT ",failures," failures")
	get_tree().quit(1 if failures else 0)
