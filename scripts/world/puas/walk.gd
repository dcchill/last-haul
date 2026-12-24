extends Node
## Opt-in live route. Drive the normal movement solver and interaction ray.
## No teleport, direct door toggle, loot injection or manual survey unlock.
var raid: Raid
var player: Player
var site: Node3D
var tablet
var plan: Dictionary
var checks := 0
var route_m := 0.0
var evidence := ""
var transferred := 0


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		push_error("PUAS check %d at %s failed: %s" % [checks, player.global_position, what])
		get_tree().quit(1)


func _ticks(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _capture(label: String) -> void:
	if evidence == "":
		return
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	_check(image.save_jpg(evidence.path_join(label + ".jpg"), .94) == OK, label)


func _walk(x: float, z: float, graded := false) -> void:
	var begin := player.global_position
	var end := Vector2(x, z)
	player._pitch = 0
	player._yaw = atan2(begin.x - x, begin.z - z)
	for i in 330:
		var at := player.global_position
		var delta := end - Vector2(at.x, at.z)
		if delta.length() < .055:
			break
		player.intent_override.move = (delta * 2.4).limit_length().rotated(player._yaw)
		await get_tree().physics_frame
		var height := player.global_position.y
		if height < (-2.4 if graded else -.28) or height > .28 or player.dead or player.noclip:
			_check(false, "lost street level or normal locomotion")
			return
	player.intent_override.move = Vector2.ZERO
	await _ticks(8)
	var final := player.global_position
	_check(end.distance_to(Vector2(final.x, final.z)) <= .13 and player.is_on_floor(), "walk to " + str(end))
	route_m += begin.distance_to(final)


## Walk from the shop out to the street, turn, and take the same route back.
## Check the ground and the route separately at each change of grade.
func _approach(front: bool) -> void:
	var label := "street" if front else "apron"
	var origin := player.global_position
	var bounds := raid.zone.bounds
	var edge := Vector3(origin.x, 0, bounds.end.y + .5 if front else bounds.position.y - .5)
	_check(raid._edge.distance(edge) < 0 and not _connected(origin, edge), label + " boundary")
	# Pin the independent 19th Street survey heights (z, y, in parcel metres)
	# so a flat support or a misplaced curb cannot pass on contact alone.
	var stations := [[6.1,-.1374], [9.6,-.3008], [13,-.3630]] if front else [
		[-20,-.0502], [-26,-.1721], [-30,-.2539], [-33,-.3147]]
	var turn := stations.size() - 1
	for i in range(turn - 1, -1, -1):
		stations.append(stations[i])
	stations.append([origin.z, origin.y])
	for i in stations.size():
		var probe := Vector3(origin.x, 0, stations[i][0])
		var ray := PhysicsRayQueryParameters3D.create(probe + Vector3.UP, probe + Vector3.DOWN*2.5, 1)
		var hit := raid.get_world_3d().direct_space_state.intersect_ray(ray)
		_check(not hit.is_empty() and raid._edge.distance(probe) > 0, label + " inside surveyed lot")
		if hit.is_empty():
			return
		var surface: Vector3 = hit.position
		_check(absf(surface.y - stations[i][1]) < .03, label + " surveyed elevation at " + str(surface))
		_check(_connected(player.global_position, surface), label + " navigation to " + str(surface))
		await _walk(surface.x, surface.z, true)
		_check(absf(player.global_position.y - surface.y) < .075 and raid.zone.current_building == -1,
			label + " contact with " + str(surface))
		if i == turn:
			_check(surface.y < origin.y - .12, label + " has a real descent")
			print("PUAS ", label, " grade at ", surface, " from ", origin)
			player._yaw = 0 if front else PI
			player._pitch = .17
			await _ticks(14)
			await _capture(label + "_approach")
	_check(origin.distance_to(player.global_position) < .15, label + " return to origin")


func _use(node: Node3D, at: Vector3, hold := 0.0) -> void:
	# Aim using each camera's actual position. The chase camera can be pushed
	# closer by the shelves behind the player.
	for i in 36:
		var eye := player.view.chase.global_position if player.view.third_person else player.eye_pos()
		var look := eye.direction_to(at)
		player._yaw = atan2(-look.x, -look.z)
		player._pitch = asin(look.y)
		await get_tree().physics_frame
		if i > 9 and player.focus == node:
			break
	_check(player.focus == node and not player.focus_prompt.is_empty(),
		"focus %s, got %s" % [node.name, player.focus_prompt])
	Input.action_press("interact")
	await _ticks(ceili(hold * Engine.physics_ticks_per_second) + 3)
	Input.action_release("interact")
	await _ticks(4)


func _path(from: Vector3, to: Vector3) -> PackedVector3Array:
	return raid.routes.path(raid.get_world_3d().navigation_map, from, to)


func _connected(from: Vector3, to: Vector3) -> bool:
	var path := _path(from, to)
	return not path.is_empty() and path[-1].distance_to(to) < .5


## With the office open, every kept polygon must be reachable from sales.
## Independently compare the curved street and apron runs with physics.
func _navigation() -> void:
	var mesh: NavigationMesh = raid.nav_regions[0].navigation_mesh
	var vertices := mesh.get_vertices()
	for vertex in vertices:
		_check(vertex.y <= .3 and raid.zone.bounds.has_point(Vector2(vertex.x, vertex.z)),
			"navigation inside the street envelope at " + str(vertex))
	for i in mesh.get_polygon_count():
		var face := mesh.get_polygon(i)
		var center := Vector3.ZERO
		for index in face:
			center += vertices[index]
		center /= face.size()
		var route := _path(player.global_position, center)
		_check(not route.is_empty() and route[-1].distance_to(center) < .05,
			"isolated navigation polygon at " + str(center))
	if plan.get("walk_bounds", []).is_empty():
		return
	var probes := 0
	var world := raid.get_world_3d().direct_space_state
	for x in range(-5, 6):
		for z in [5,6,7,8,9,10,11,12,13,14,-20,-24,-28,-30,-32,-33,-34,-35]:
			var ray := PhysicsRayQueryParameters3D.create(Vector3(x,1,z), Vector3(x,-2.5,z), 1)
			var hit := world.intersect_ray(ray)
			_check(not hit.is_empty() and _connected(player.global_position, hit.position),
				"missing support or route at " + str(Vector2(x,z)))
			probes += 1
	print("PUAS connected polygons=", mesh.get_polygon_count(), " grade probes=", probes)


func _toggle(id: String) -> void:
	var stance := player.global_position
	var door := site.get_node("Door_" + id) as Door
	var link := door.get_node("Threshold") as NavigationLink3D
	var opening := not door.is_open
	var target := door.panel.to_global(Vector3(door.width * .67, 1.05, 0))
	var probe := door.doorway_center()
	var start := probe + door.global_basis.z * .95 - Vector3.UP * .9
	var end := start - door.global_basis.z * 1.9
	if opening:
		var ray := PhysicsRayQueryParameters3D.create(start + Vector3.UP, end + Vector3.UP, DPMEnv.WORLD_AND_DOORS)
		var hit := raid.get_world_3d().direct_space_state.intersect_ray(ray)
		_check(hit.get("collider") == door.panel, id + " blocks passage")
	await _use(door, target)
	await _ticks(36)
	_check(door.is_open == opening and link.enabled == opening, id + " door link")
	_check(stance.distance_to(player.global_position) < .12, id + " leaf cleared stance")
	var air := raid.thermal.innermost(probe - door.global_basis.z * .7 if id == "staff" else probe + door.global_basis.z * .7)
	_check(air and air.open_doors == int(opening), id + " thermal coupling")
	var path := _path(start, end)
	var direct := _connected(start, end)
	var metres := 0.0
	for j in range(1, path.size()):
		metres += path[j].distance_to(path[j-1])
	_check((direct and metres < 3.0) == opening, id + " direct route " + str(path))
	print("PUAS door ", id, " open=", opening, " route_m=", snappedf(metres, .01))


func _survey() -> void:
	var service = tablet.svc
	var id := "plan/" + str(plan.id)
	await _ticks(28)
	_check(service.chart.pois.has(plan.title) and service.connected(site.get_node("ShopRegister")), "discovery and local signal")
	_check(service.request(id) == "" and service.request("software/plans") == "", "request survey and reader")
	await _ticks(190)
	_check(service.chart.plans.has(id) and service.install("Plan reader") == "", "download and license")
	await _ticks(190)
	_check("Plan reader" in service.data.software and tablet.open("Navigation"), "install and open FIELD OS")
	await _ticks(45)
	var screen: MapScreen = tablet.map_screen
	screen.floor_select(id)
	_check(screen.floor_id == id and screen._plan != null and screen._bounds == raid.zone.map_data.buildings[0].rect,
		"survey is bound to the shop footprint")
	_check(service.chart.plans.size() == 1 and service.request(id) != "", "no hidden plans or second copy")
	await _ticks(12)
	await _capture("register_plan")
	tablet.abort()
	await _ticks(20)


func _search(id: String) -> void:
	var box := site.get_node("Storage_" + id) as LootContainer
	var stand: Vector3 = box.get_meta("stand")
	_check(_connected(player.global_position, stand), "navigation to " + id)
	await _walk(stand.x, stand.z)
	_check(not box.searched and box.get_interact_time(player) > 0.0, id + " requires search time")
	await _use(box, box.global_position, box.get_interact_time(player))
	_check(box.searched and tablet.is_open and tablet.container == box, id + " search reached inventory")
	await _ticks(42)
	await _capture(id + "_search")
	var before := box.grid.stacks()
	tablet.panel._take_all()
	for stack: ItemStack in before:
		_check(not box.grid.contains(stack), id + " transferred " + stack.id)
	transferred += before.size()
	tablet.abort()
	await _ticks(24)
	player.view.set_third_person(true)
	await _use(box, box.global_position)
	_check(tablet.is_open and tablet.container == box and player.spatial_inventory,
		id + " third-person reopen")
	_check(box.grid.is_empty() and box.get_interact_time(player) == 0, id + " did not roll or charge again")
	await _ticks(30)
	await _capture(id + "_reopen")
	tablet.abort()
	player.view.set_third_person(false)
	await _ticks(24)
	print("PUAS storage ", box.get_meta("search_id"), " stacks=", before.size(), " first and third person")


func _budget() -> Dictionary:
	var entries := {}
	var pool := LootContainer.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(plan.seed)
	pool.setup(plan.title, plan.loot_table, rng, raid.zone.rare_loot_mult)
	for stack: ItemStack in pool.grid.stacks():
		entries[stack.id] = entries.get(stack.id, 0) + stack.count
	pool.free()
	return entries


## Exercise a physical actor in addition to the server's path queries.
## Spawn after closing up so the patrol does not hear the door.
func _patrol() -> void:
	var origin := Vector3(-1.55, 0, -9.94)
	var goal := Vector3(0, 0, -2.44)
	var actor := raid.spawn_infected("stalker", origin, [goal, origin])
	_check(actor and actor.routes == raid.routes, "shared patrol pathfinder")
	for i in 600:
		await get_tree().physics_frame
		if actor.patrol_i == 1:
			break
	_check(actor.patrol_i == 1 and actor.global_position.distance_to(goal) < 1 and actor.is_on_floor(),
		"physical patrol from receiving to sales, stopped at " + str(actor.global_position))
	print("PUAS patrol received at ", actor.global_position)
	raid.clear_infected()
	await _ticks(3)


## Test hardware exists only during this final assertion. Keep the editor
## fixture and its survey free of candidate campaign extraction positions.
func _settle(expected: Dictionary) -> void:
	var aim := player.global_position + Vector3.FORWARD * 1.3
	var ray := PhysicsRayQueryParameters3D.create(aim + Vector3.UP, aim + Vector3.DOWN, 1)
	var ground := raid.get_world_3d().direct_space_state.intersect_ray(ray)
	_check(not ground.is_empty() and absf(ground.position.y) < .22, "service apron at test beacon")
	var beacon := raid.zone.extraction("review", "Wharf test", ground.position, Vector3.BACK * 1.3, "", 1.5)
	await _ticks(5)
	await _use(beacon, beacon.global_position + Vector3.UP * .72, beacon.call_time)
	_check(beacon.state == "calling", "signalled test extraction")
	await _ticks(ceili(beacon.countdown * Engine.physics_ticks_per_second) + 6)
	_check(beacon.state == "done" and raid.finished and raid.has_meta("result"), "complete extraction")
	var result: Dictionary = raid.get_meta("result")
	_check(result.outcome == "extracted" and Profile.save_path.begins_with("user://puas_"), "test result only")
	Profile.apply_raid_result(result)
	Profile.apply_raid_result(result)
	_check(Profile.load_save() and Profile.stats.extracts == 1 and not Profile.raid_in_progress,
		"one settled extraction after replay and reload")
	for key in expected:
		_check(Profile.loadout.count_item(key) == expected[key], "saved inventory " + key)
	_check(Profile.tablet.files["plan/" + plan.id].state == "recovered", "recovered floor plan")
	print("PUAS extraction and disposable profile reload passed")


func run(session: Raid) -> void:
	raid = session
	player = raid.player
	site = raid.site
	plan = raid.plan
	tablet = raid.inventory_ui
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("puas-route="):
			evidence = arg.trim_prefix("puas-route=")
			_check(evidence.is_absolute_path() and DisplayServer.get_name() != "headless"
				and DirAccess.make_dir_recursive_absolute(evidence) == OK, "graphical evidence directory")
			Game.settings.show_fps = false
			ScreenFx.apply()
			get_window().mode = Window.MODE_WINDOWED
			get_window().position = Vector2i(-5000,-5000)
			get_window().size = Vector2i(1920,1080)
	player.intent_override = DPMIntent.new()
	await _ticks(32)
	_check(Profile.save_path != Profile.DEFAULT_PATH and Profile.raid_in_progress, "disposable admission")
	_check(raid.zone.current_building == -1 and tablet.svc.chart.plans.is_empty()
		and tablet.svc.chart.pois.is_empty(), "no discovery before entry")
	_check(raid.zone.interior_rooms.size() == 3 and raid.zone.containers.size() == 3, "reachable rooms and storage")
	var budget := _budget()
	var actual := {}
	for box: LootContainer in raid.zone.containers:
		for stack: ItemStack in box.grid.stacks():
			actual[stack.id] = actual.get(stack.id, 0) + stack.count
	_check(actual == budget and not budget.is_empty(), "one source roll " + str(budget))
	var expected := {}
	for key in budget:
		expected[key] = player.loadout.count_item(key) + budget[key]
	var staff := site.get_node("Door_staff") as Door
	var x := staff.doorway_center().x
	var office := Vector3(x, .1, -10.5)
	_check(not _connected(player.global_position, office), "no route to closed office")
	_check(_connected(player.global_position, Vector3(-1.55, .1, -12)), "front to receiving route")
	for room: Dictionary in plan.rooms:
		if not room.reachable:
			var center: Vector2 = raid.rect(room.rect).get_center()
			var level: Dictionary = plan.floors.filter(func(f): return room.floor == f.id).front()
			var upper := Vector3(center.x, level.y + .1, center.y)
			_check(raid.thermal.innermost(upper) == null and not _connected(player.global_position, upper),
				"no nav or indoor registration above street")
	if not plan.get("walk_bounds", []).is_empty():
		await _approach(true)
	await _capture("walk_front")
	await _walk(0, -2.1)
	await _capture("walk_entry")
	await _walk(0, -7.56)
	await _walk(-2.94, -7.56)
	await _walk(-2.94, -3.08)
	await _survey()
	await _search("prescriptions")
	await _walk(-2.94, -7.56)
	await _walk(x, -7.39)
	await _toggle("staff")
	_check(_connected(player.global_position, office), "office now reachable")
	_navigation()
	await _capture("staff_entry")
	await _walk(x, -10.55)
	await _walk(3.16, -10.55)
	await _search("ledger")
	await _walk(3.16, -10.55)
	await _walk(x, -10.55)
	await _walk(x, -7.35)
	await _toggle("staff")
	_check(not _connected(player.global_position, office), "office route closes again")
	await _walk(-1.55, -7.43)
	await _walk(-1.55, -10.195)
	await _search("reserve")
	await _walk(-1.55, -12.64)
	await _toggle("delivery")
	# Clear the full 1.25 m delivery swing plus the player capsule.
	await _walk(-1.55, -15.60)
	await _toggle("delivery")
	await _capture("service_exit")
	for key in expected:
		_check(player.loadout.count_item(key) == expected[key], "all units accounted for " + key)
	_check(raid.zone.current_building == -1 and raid.zone.visited_buildings.has(0)
		and raid.thermal.innermost(player.eye_pos()) == null, "service exit")
	if not plan.get("walk_bounds", []).is_empty():
		await _approach(false)
	await _patrol()
	await _settle(expected)
	# Accelerated headless tests can otherwise outpace the last audio mix.
	for source in Sfx.get_children() + raid.get_children():
		if not (source is AudioStreamPlayer or source is AudioStreamPlayer3D):
			continue
		source.stop()
	var until := Time.get_ticks_msec() + 180
	while Time.get_ticks_msec() < until:
		await get_tree().process_frame
	print("PUAS WALK PASS ", JSON.stringify({"id": plan.id, "checks": checks, "metres": snappedf(route_m, .01),
		"nav_polygons": raid.nav_polygon_count(), "nav_sync_ms": raid.nav_ms, "stacks": transferred,
		"source_units": budget, "door_transitions": 4, "storage_views": raid.stats.containers_searched}))
	get_tree().quit()
