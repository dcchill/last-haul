extends "walk.gd"
## Exercise the real gameplay controls on a placed property. Route waypoints
## are local to the shop. Movement, interaction, inventory and actor queries
## use the transformed session and the same collision as manual play.
const Cost := preload("city_profile.gd")
const Binding := preload("city_bindings.gd")
var level_y := 0.
var flight := Rect2()
var rise := 0.
var segment := PackedVector3Array()
var door_transitions := 0
var exercise := "city-mission" in OS.get_cmdline_user_args()
var reentry := "city-reentry" in OS.get_cmdline_user_args()
var returning := false
var close_contact := INF
var pursuit := false
var signal_ticks := 0


func _physics_process(_delta: float) -> void:
	if not exercise or not raid or raid.finished:
		return
	# Stalkers withdraw when watched. Measure real acquisition and distance
	# throughout the walk, including the approach before the radio call.
	var hunter: Infected = raid.get("mission").hunter
	if hunter.target == player and hunter.awareness > 0.:
		pursuit = true
		close_contact = minf(close_contact,hunter.global_position.distance_to(player.global_position))
		if raid.get("mission").beacon.state == "calling" and hunter.state in [Infected.S.STALK,Infected.S.ATTACK]:
			signal_ticks += 1


func _world(x: float, z: float, y := 0.) -> Vector3:
	return site.to_global(Vector3(x,y,z))


func _test_beacon(x: float, z: float) -> Vector3:
	# Choose real level pavement near the insertion. A fixed distance
	# from a long apron may put the radio on the vertical curb face.
	for extra: float in [1.4, 1.18, 1.02, .85]:
		var p := _world(x,z+extra)
		var ray := PhysicsRayQueryParameters3D.create(p+Vector3.UP,p-Vector3.UP*4.,1)
		var hit := raid.get_world_3d().direct_space_state.intersect_ray(ray)
		if not hit.is_empty() and hit.normal.y > .9 and hit.collider.is_in_group("city_surface"):
			return hit.position
	_check(false,"no pavement for test radio near "+str(_world(x,z)))
	return _world(x,z)


func _street(x: float, z: float) -> Vector3:
	var p := _world(x,z)
	var ray := PhysicsRayQueryParameters3D.create(p+Vector3.UP, p-Vector3.UP*3.,1)
	var hit := raid.get_world_3d().direct_space_state.intersect_ray(ray)
	_check(not hit.is_empty() and hit.normal.y > .72, "street support at " + str(p))
	return hit.get("position",p)


func _go(x: float, z: float, graded := false) -> void:
	var point := _street(x,z) if graded else _world(x,z,level_y)
	_check(_connected(player.global_position,point), "navigation to " + str(Vector2(x,z)))
	await _walk(point.x,point.z,graded)
	if segment.is_empty():
		_check(absf(player.global_position.y-point.y) < .1, "contact with " + str(point))
	else:
		# At a slope break a capsule can rest on the incline while its
		# centre is still over the level tread. Verify both the real support
		# underfoot and its agreement with the nominal stair schedule.
		var foot := player.global_position
		var ray := PhysicsRayQueryParameters3D.create(foot+Vector3.UP*.35,foot-Vector3.UP*.45,1)
		var hit := raid.get_world_3d().direct_space_state.intersect_ray(ray)
		_check(not hit.is_empty() and hit.normal.y > .72 and absf(foot.y-hit.position.y) < .12
			and absf(hit.position.y-point.y) < .16, "supported stair landing at " + str(point))


func _walk(x: float, z: float, graded := false) -> void:
	var begin := player.global_position
	var end := Vector2(x,z)
	var sheltered := true
	var grounded := true
	player._pitch = 0
	player._yaw = atan2(begin.x-x, begin.z-z)
	for i in 600:
		var at := player.global_position
		var delta := end - Vector2(at.x,at.z)
		if delta.length() < .055:
			break
		player.intent_override.move = (delta*2.4).limit_length().rotated(player._yaw)
		await get_tree().physics_frame
		var local := site.to_local(player.global_position)
		var expected := level_y
		if flight.has_area():
			expected = clampf((flight.end.y-local.z)/flight.size.y,0.,1.) * rise
			if segment.size() == 2:
				var step := segment[1]-segment[0]
				var run := Vector2(step.x,step.z)
				var progress := Vector2(local.x-segment[0].x,local.z-segment[0].z).dot(run) / run.length_squared()
				expected = lerpf(segment[0].y,segment[1].y,clampf(progress,0.,1.))
			grounded = grounded and player.is_on_floor()
			sheltered = sheltered and raid.zone.current_building >= 0 and raid.thermal.innermost(player.eye_pos()) != null
		if absf(local.y-expected) > (2.5 if graded else .26) or player.dead or player.noclip:
			_check(false, "left the street or gameplay locomotion")
			return
	player.intent_override.move = Vector2.ZERO
	await _ticks(8)
	var final := player.global_position
	_check(end.distance_to(Vector2(final.x,final.z)) <= .13 and player.is_on_floor(),
		"walk to " + str(site.to_local(Vector3(x,final.y,z))))
	if flight.has_area():
		_check(grounded and sheltered, "stair contact=%s, shelter=%s" % [grounded,sheltered])
		print("CITY stairs ",site.to_local(begin)," to ",site.to_local(final))
	route_m += final.distance_to(begin)


func _survey(terminal := "ShopRegister") -> void:
	var service = tablet.svc
	var sheets := Binding._charts(plan)
	await _ticks(28)
	_check(service.chart.pois.has(plan.title) and service.connected(site.get_node(terminal)),
		"survey found at the correct building")
	_check(service.request("software/plans") == "", "request reader")
	for sheet: Dictionary in sheets:
		_check(service.request(sheet.key) == "", "request local " + sheet.key)
	await _ticks(190)
	_check(service.chart.plans.size() == sheets.size() and service.install("Plan reader") == "", "download and license")
	await _ticks(190)
	_check("Plan reader" in service.data.software and tablet.open("Navigation"), "FIELD OS")
	await _ticks(42)
	var screen: MapScreen = tablet.map_screen
	await _capture("street_map")
	for sheet: Dictionary in sheets:
		var key: String = sheet.key
		_check(service.chart.plans.has(key) and service.request(key) != "", "unique chart " + key)
		var here: bool = sheet.floor == plan.floors[0].id
		_check((service.station.sector == service.chart.plans[key].sector) == here
			and service.positioning(key) == (here and service.tier("positioning") > 0),
			"position on correct level " + key)
		screen.floor_select(key)
		_chart(screen,sheet)
		await _ticks(12)
		await _capture("register_plan" if sheet.floor == plan.floors[0].id else "register_" + sheet.floor)
	tablet.abort()
	await _ticks(20)


func _chart(screen: MapScreen, sheet: Dictionary) -> void:
	var volume: Dictionary = plan.volumes.filter(func(v): return v.id == sheet.floor).front()
	var bounds := Zone.flat_rect(site.global_transform, raid.rect(volume.rect))
	_check(screen._bounds.is_equal_approx(bounds) and screen.floor_id == sheet.key and screen._plan != null,
		"north-up plan bounds")
	var image := screen._plan.get_image()
	for room: Dictionary in plan.rooms:
		if not room.reachable or room.floor != sheet.floor:
			continue
		var center: Vector2 = raid.rect(room.rect).get_center()
		var world := _world(center.x,center.y)
		var pixel := Vector2i((Vector2(world.x,world.z) - bounds.position) / bounds.size * Vector2(image.get_size()))
		var ink := image.get_pixelv(pixel).to_html(false)
		var stair_mark := false
		for stair: Dictionary in plan.get("stairs",[]):
			if stair.state == "open" and sheet.floor in stair.floors and raid.rect(stair.rect).has_point(center):
				stair_mark = ink == Binding.Chart.PORTAL.to_html(false)
		_check(ink == Binding.Chart.ROOM.to_html(false) or stair_mark, "room in map " + room.id)


func _toggle(id: String) -> void:
	await _operate(site.get_node("Door_" + id) as Door,id)


func _operate(door: Door, id: String) -> void:
	var link := door.get_node("Threshold") as NavigationLink3D
	var opening := not door.is_open
	var map := raid.get_world_3d().navigation_map
	var prior := NavigationServer3D.map_get_iteration_id(map)
	var stance := player.global_position
	var probe := door.doorway_center()
	var side := door.global_basis.z
	var start := probe + side*.95 - Vector3.UP*.9
	var end := start - side*1.9
	var links := {}
	for id_in_plan in door.get_meta("rooms"):
		var room: ThermalVolume = raid.thermal.rooms_by_id.get(id_in_plan)
		if room:
			links[room] = room.open_doors
	if opening:
		var ray := PhysicsRayQueryParameters3D.create(start+Vector3.UP,end+Vector3.UP,DPMEnv.WORLD_AND_DOORS)
		var hit := raid.get_world_3d().direct_space_state.intersect_ray(ray)
		_check(hit.get("collider") == door.panel, id + " closed collision")
	var start_ms := Time.get_ticks_msec()
	await _use(door,door.panel.to_global(Vector3(door.width*(.67 if opening else .35),1.18,0)))
	var audible := false
	for event: Dictionary in Stimuli.recent:
		if event.t >= start_ms and event.kind == "door" and event.pos == door.global_position:
			audible = event.radius > 0.
	_check(audible, id + " audible to listeners")
	await _ticks(36)
	# The renderer's tick rate and a full district's asynchronous mesh
	# publication are independent. Check the new map, not its prior frame.
	var until := Time.get_ticks_msec() + 2000
	while NavigationServer3D.map_get_iteration_id(map) == prior and Time.get_ticks_msec() < until:
		await get_tree().physics_frame
	_check(NavigationServer3D.map_get_iteration_id(map) != prior, id + " map published")
	_check(door.is_open == opening and link.enabled == opening, id + " threshold link")
	_check(stance.distance_to(player.global_position) < .12, id + " swing clears player")
	var coupled := not links.is_empty()
	for room: ThermalVolume in links:
		if room.open_doors != links[room] + (1 if opening else -1):
			coupled = false
	_check(coupled, id + " thermal coupling")
	var path := _path(start,end)
	var distance := 0.
	for j in range(1,path.size()):
		distance += path[j].distance_to(path[j-1])
	_check((_connected(start,end) and distance < 3.) == opening, id + " direct route " + str(path))
	door_transitions += 1
	print("CITY door ",id," open=",opening," route_m=",snappedf(distance,.01))


func _patrol() -> void:
	var origin := _world(3.2,-11.74)
	var goal := _world(3.2,-4.3)
	var actor := raid.spawn_infected("stalker",origin,[goal,origin])
	_check(actor and actor.routes == raid.routes, "patrol registration")
	for i in 600:
		await get_tree().physics_frame
		if actor.patrol_i == 1:
			break
	_check(actor.patrol_i == 1 and actor.global_position.distance_to(goal) < 1. and actor.is_on_floor(),
		"physical patrol through receiving stopped at " + str(site.to_local(actor.global_position)))
	print("CITY patrol received at ",actor.global_position)
	raid.clear_infected()
	await _ticks(3)


func _radio_trip(outbound: bool) -> void:
	# Cross the actual pavement between the public radio and Franklin.
	var points := [-15.,-27.,-39.]
	var radio: ExtractionPoint = raid.get("mission").beacon
	site = raid.buildings.main_1801.host
	if not outbound:
		points.reverse()
	for x in points:
		await _go(x,2.86,true)
	if outbound:
		plan = raid.buildings.main_1787.plan
		site = raid.buildings.main_1787.host
		await _go(-3.36,3.05,true)
	else:
		var target := site.to_local(radio.zone_pos())
		await _go(target.x,target.z,true)
		_check(radio.state == "available" and radio.player_in_zone(player),"return to unlocked radio")


func _briefing() -> void:
	var mission = raid.get("mission")
	var radio: ExtractionPoint = mission.beacon
	_check(plan.id == "main_1801" and raid.zone.extractions.size() == 1
		and raid.infected.has(mission.hunter),"market insertion with stalker")
	var work: Array = tablet.svc.providers.quests.visible_assignments()
	_check(work.size() == 1 and work[0].state == "Find the service pass" and tablet.open("Operations"),"briefing")
	await _ticks(72)
	_check(not tablet.shell.startup.visible, "Operations finished starting")
	await _capture("briefing")
	tablet.abort()
	await _ticks(22)
	_check(tablet.open("Navigation"),"departure chart")
	await _ticks(32)
	var screen: MapScreen = tablet.map_screen
	_check(screen.charted(radio.extract_id) and screen._sites.size() == 1 and screen._sites[0].name == radio.display_name
		and screen.exit_status(radio.extract_id) == "Unconfirmed","unobserved location on map")
	await _capture("departure_map")
	tablet.abort()
	await _ticks(26)
	var target := site.to_local(radio.zone_pos())
	await _go(target.x,target.z,true)
	await _use(radio,radio.global_position+Vector3.UP*.95)
	_check(radio.state == "locked" and radio.get_prompt(player).contains("Franklin Coil"),"early departure denied")
	await _capture("radio_locked")
	await _radio_trip(true)


func _settle(expected: Dictionary) -> void:
	if "city-cycle" in OS.get_cmdline_user_args():
		await load("res://scripts/world/puas/city_cycle.gd").new().run(self)
	for key in expected:
		_check(player.loadout.count_item(key) == expected[key], "count after transfer " + key)
	var visited := 2 if not returning and plan.access == "conditional" else 1
	_check(raid.zone.current_building == -1 and raid.zone.visited_buildings.size() == visited
		and not raid.thermal.innermost(player.eye_pos()), "outdoors at test extraction")
	var beacon: ExtractionPoint
	if exercise:
		await _radio_trip(false)
		beacon = raid.get("mission").beacon
	else:
		var at := _test_beacon(plan.spawn[0],plan.spawn[2])
		var offset := player.global_position - at
		beacon = raid.zone.extraction("review","Test only",at,offset,"",1.5)
	await _ticks(5)
	await _use(beacon,beacon.global_position + Vector3.UP*.72,beacon.call_time)
	_check(beacon.state == "calling", "signal test extraction")
	var ticks := ceili(beacon.countdown * Engine.physics_ticks_per_second)
	if exercise:
		var hunter: Infected = raid.get("mission").hunter
		await _capture("radio_live")
		_check(hunter.state != Infected.S.REST and hunter.state != Infected.S.DEAD, "stalker alerted")
		print("CITY encounter at ",hunter.global_position," state=",hunter.reason," signal=",beacon.state)
		var nearest := INF
		if reentry or DisplayServer.get_name() == "headless":
			nearest = await load("res://scripts/world/puas/city_reentry.gd").hold(self,beacon,hunter,ticks)
		else:
			for i in ticks:
				var toward := hunter.global_position-player.global_position
				nearest = minf(nearest,toward.length())
				player._yaw = atan2(-toward.x,-toward.z)
				player._pitch = -.09
				await get_tree().physics_frame
				if i == ticks-90:
					await _capture("stalker")
		# Real-time AI can keep its distance or withdraw when watched.
		# Check active tracking during the signal on live runs. Retain the
		# separate close approach criterion on the fixed headless exercise.
		var engaged := close_contact < 12. if DisplayServer.get_name() == "headless" else signal_ticks > 0
		print("CITY pursuit contact=",snappedf(close_contact,.01)," m signal_ticks=",signal_ticks)
		_check(pursuit and engaged and not player.dead and beacon.player_in_zone(player),"stalker pursuit and departure")
		print("CITY departure nearest=",snappedf(nearest,.01)," m result=",beacon.state)
	else:
		await _ticks(ticks)
	await _ticks(6)
	_check(beacon.state == "done" and raid.finished and raid.has_meta("result"), "complete test extraction")
	var result: Dictionary = raid.get_meta("result")
	_check(result.outcome == "extracted" and Profile.save_path.begins_with("user://puas_"), "disposable outcome")
	Profile.apply_raid_result(result)
	Profile.apply_raid_result(result)
	_check(Profile.load_save() and Profile.stats.extracts == raid.admission and not Profile.raid_in_progress, "replay and reload")
	for key in expected:
		_check(Profile.loadout.count_item(key) == expected[key], "saved quantity " + key)
	if plan.fixtures.any(func(f): return f.id == "till" or f.has("terminal")):
		for sheet: Dictionary in Binding._charts(plan):
			_check(Profile.tablet.files[sheet.key].state == "recovered", "recovered " + sheet.key)
	if plan.access == "conditional":
		var file: Dictionary = Profile.tablet.files.get("credential/" + plan.condition,{})
		_check(file.get("state") == "recovered" and file.get("type") == "credential", "recovered service pass")


func _allocation() -> Dictionary:
	var budget := _budget()
	var actual := {}
	var fixtures := 0
	for box: LootContainer in raid.zone.containers:
		if not site.is_ancestor_of(box):
			continue
		fixtures += 1
		for stack: ItemStack in box.grid.stacks():
			actual[stack.id] = actual.get(stack.id,0) + stack.count
	# Some sources, including office desks, legitimately roll zero items.
	var table: Dictionary = ItemDB.loot_tables[plan.loot_table]
	_check(fixtures == plan.searches.size() and site.get_meta("allocation") == plan.loot_table
		and actual == budget and (not budget.is_empty() or table.rolls[0] == 0), "one source roll " + str(budget))
	var expected := {}
	for key in budget:
		expected[key] = player.loadout.count_item(key) + budget[key]
	return expected


func _market() -> void:
	var expected := _allocation()
	var office := _world(-5.25,-11.8)
	_check(not _connected(player.global_position,office), "closed office")
	_check(_connected(player.global_position,_world(3.2,-11.8)), "street to receiving")
	for room: Dictionary in plan.rooms:
		if room.reachable:
			continue
		var center: Vector2 = raid.rect(room.rect).get_center()
		var level: Dictionary = plan.floors.filter(func(f): return f.id == room.floor).front()
		var high := _world(center.x,center.y,level.y+.1)
		_check(not _connected(player.global_position,high) and not raid.thermal.innermost(high),
			"unreachable floor " + room.id)
	var corner := _world(7.05,-.25,1.4)
	raid.zone.update_visited(corner)
	_check(raid.zone.current_building == -1 and not raid.thermal.innermost(corner), "outdoors at curved corner")
	await _capture("front")
	await _go(1.15,-1.83,true)
	await _capture("entry")
	await _go(5.61,-1.83)
	await _go(5.61,-6.26)
	await _survey()
	await _go(5.61,-8.08)
	await _go(-5.25,-8.08)
	await _go(-5.25,-8.78)
	Cost.sample(self,"closed")
	await _toggle("staff")
	Cost.sample(self,"open")
	_check(_connected(player.global_position,office), "open office")
	await _go(-5.25,-11.84)
	await _go(-4.49,-11.84)
	await _go(-4.49,-14.)
	await _search("ledger")
	await _go(-4.49,-14.)
	await _go(-4.49,-11.84)
	await _go(-5.25,-11.84)
	await _go(-5.25,-8.78)
	await _toggle("staff")
	Cost.sample(self,"reclosed")
	_check(not _connected(player.global_position,office), "office resealed")
	await _go(-5.25,-8.08)
	await _go(-1.08,-8.08)
	await _go(-1.08,-11.836)
	await _search("pantry")
	await _go(-1.08,-11.836)
	await _go(-1.08,-8.08)
	await _go(3.2,-8.08)
	await _go(3.2,-11.91)
	await _search("cartons")
	await _go(3.2,-12.32)
	await _go(5.92,-12.32)
	await _toggle("delivery")
	await _go(8.94,-12.32,true)
	await _toggle("delivery")
	await _capture("service_exit")
	_check(raid.zone.current_building == -1 and raid.zone.visited_buildings.size() == 1
		and not raid.thermal.innermost(player.eye_pos()), "outdoors after service exit")
	await _go(10.,-12.32,true)
	await _go(10.,2.85,true)
	await _go(1.15,2.85,true)
	await _patrol()
	await _settle(expected)


func _climb(up: bool) -> void:
	var stair: Dictionary = plan.stairs[0]
	flight = raid.rect(stair.rect)
	rise = plan.floors[1].y
	level_y = rise if up else 0.
	var landing := -9.12 if plan.id == "main_1785" else -10.32
	var hall := -1.265 if plan.id == "main_1785" else -1.41
	await _go(flight.get_center().x, landing if up else hall)
	flight = Rect2()
	await _capture("upper_landing" if up else "lower_landing")


func _lunch() -> void:
	var expected := _allocation()
	var office := _world(-1.3,-11.851,3.85)
	_check(not _connected(player.global_position,office), "upper office closed")
	_check(_connected(player.global_position,_world(-4.03,-9.12,3.85)), "street to upper landing")
	await _capture("front")
	await _go(.85,-1.21,true)
	await _capture("entry")
	await _go(-2.394,-1.21)
	await _go(-2.394,-3.378)
	await _survey()
	await _go(-2.394,-1.21)
	await _go(-4.03,-1.265)
	await _climb(true)
	await _go(-1.3,-9.12)
	await _toggle("office_entry")
	_check(_connected(player.global_position,office), "office on upper level")
	await _go(-1.3,-11.851)
	await _go(-2.31,-11.851)
	await _search("ledger")
	await _go(-1.3,-11.851)
	await _go(-1.3,-9.12)
	await _toggle("office_entry")
	_check(not _connected(player.global_position,office), "office closed again")
	await _go(1.42,-9.12)
	await _go(1.42,-11.34)
	await _go(1.42,-9.12)
	await _go(-4.03,-9.12)
	await _climb(false)
	await _go(.85,-1.21)
	await _go(.85,-12.12)
	await _go(1.957,-12.124)
	await _search("pantry")
	await _go(.85,-12.12)
	await _go(.85,-10.19)
	await _go(-3.213,-10.19)
	await _go(-3.213,-10.871)
	await _search("cartons")
	await _go(-3.213,-10.19)
	await _go(.85,-10.19)
	await _go(.85,-1.21)
	await _go(.85,3.08,true)
	await _settle(expected)


func _reader(gate: Door, has_pass: bool, source := "Juniper Lunch") -> void:
	await _ticks(26)
	var reader := site.get_node("Reader_" + str(gate.get_meta("portal")))
	var service = tablet.svc
	_check(service.connected(reader) and tablet.open("Network"), "door reader connected")
	await _ticks(55)
	var device: String = reader.devices.keys()[0]
	_check(service.valid_device(reader,device) == has_pass and source in device, "release instructions")
	tablet.shell.page._command(reader,device)
	_check(service.commands.has(device) == has_pass and gate.locked, "release command admission")
	await _ticks(52)
	_check(gate.locked != has_pass and not gate.is_open and not gate.get_node("Threshold").enabled,
		"latch changes independently of physical opening")
	await _capture("reader_release" if has_pass else "reader_denied")
	tablet.abort()
	await _ticks(24)
	var outward: Vector3 = gate.get_meta("outward",gate.global_basis.z)
	var inside := gate.doorway_center() - outward*1.26 - Vector3.UP
	_check(not _connected(player.global_position,inside), "no entry through closed panel")
	print("CITY ",plan.id," pass=",has_pass," locked=",gate.locked," open=",gate.is_open)


func _inspection(gate: Door) -> void:
	if evidence.is_empty():
		return
	# Reuse the inspection cameras on the same live session. The player
	# stays at the reader and resumes the walk at the end of the sweep.
	var viewport := get_viewport()
	var original := viewport.get_camera_3d()
	var mode := player.process_mode
	var captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	var states := [player.visible,raid.hud.visible,tablet.visible]
	var stance := player.global_position
	raid.inspection_mode()
	var camera := Camera3D.new()
	camera.near = .045
	camera.far = 1650.
	raid.add_child(camera)
	camera.make_current()
	var views := ["threshold","reader"]
	if gate.is_open:
		views.append_array(["intake","dispatch","work","armature","parts","hall","gallery","contracts"])
	for key: String in views:
		var v: Array = preload("workshop_poses.gd").VIEWS[key]
		camera.global_position = _world(v[0],v[2],v[1])
		camera.look_at(_world(v[3],v[5],v[4]))
		camera.fov = v[6]
		camera.reset_physics_interpolation()
		await _ticks(44)
		await _capture(("open_" if gate.is_open else "locked_") + key)
	original.make_current()
	camera.queue_free()
	player.visible = states[0]
	raid.hud.visible = states[1]
	tablet.visible = states[2]
	player.process_mode = mode
	Game.set_mouse_captured(captured)
	_check(stance.is_equal_approx(player.global_position), "inspection preserved stance")
	await _ticks(8)


func _credential() -> void:
	var gate := site.get_node("Door_shop") as Door
	var key: String = "credential/" + plan.condition
	var service = tablet.svc
	_check(gate.locked and not service.data.files.has(key), "fresh service lock")
	await _go(-3.36,1.,true)
	await _reader(gate,false)
	await _use(gate,gate.panel.to_global(Vector3(gate.width*.67,1.05,0)))
	gate.force_open(player.global_position)
	await _ticks(32)
	var ray := PhysicsRayQueryParameters3D.create(_world(-3.36,1.,1.),_world(-3.36,-1.,1.),DPMEnv.WORLD_AND_DOORS)
	var hit := raid.get_world_3d().direct_space_state.intersect_ray(ray)
	_check(hit.get("collider") == gate.panel and gate.locked and not gate.is_open and not gate.has_meta("access_hint"),
		"closed to player and infected after discovery")
	_check(not service.chart.pois.has(plan.title) and service.chart.plans.is_empty(), "no premature interior knowledge")
	await _inspection(gate)
	await _go(-3.36,3.05,true)
	# Change the local waypoint frame only. Walk along the surveyed pavement,
	# through the public entrance and to the real register on the next parcel.
	site = raid.buildings.main_1785.host
	await _go(.85,3.08,true)
	await _go(.85,-1.21,true)
	await _go(-2.394,-1.21)
	await _go(-2.394,-3.378)
	await _ticks(28)
	var desk := site.get_node("ShopRegister")
	_check(service.connected(desk) and tablet.open("Network"), "Juniper register connected")
	await _ticks(45)
	tablet.shell.page._request(desk,key)
	_check(service.jobs.has(key), "transfer service pass")
	await _ticks(127)
	var file: Dictionary = service.data.files.get(key,{})
	_check(file.get("type") == "credential" and file.get("state") == "local"
		and file.get("level") == 1 and service.request(key) != "", "single local credential")
	_check(gate.locked and not gate.is_open, "register cannot release latch remotely")
	await _capture("service_pass")
	tablet.abort()
	await _ticks(24)
	await _assignment("In progress")
	await _go(-2.394,-1.21)
	await _go(.85,-1.21)
	await _go(.85,3.08,true)
	site = raid.buildings[plan.id].host
	await _go(-3.36,3.05,true)
	await _go(-3.36,1.,true)
	await _reader(gate,true)
	await _toggle("shop")
	await _capture("entry_opened")
	await _inspection(gate)
	await _go(-3.36,-2.04)


func _assignment(status: String) -> void:
	var work: Array = tablet.svc.providers.quests.visible_assignments()
	if status == "hidden":
		_check(work.is_empty(), "assignment stays undisclosed before pass")
		return
	_check(work.size() == 1 and work[0].state == status, "assignment " + status)
	print("CITY assignment ",work[0].id," ",status," ",work[0].objectives[0].progress)
	if status == "Recovered":
		return
	_check(tablet.open("Operations"),"local assignment page")
	await _ticks(30)
	tablet.shell.page._quest(work[0].id,"track")
	await _ticks(20)
	var tracked := status == "In progress"
	_check((Profile.tablet.tracked == work[0].id) == tracked, "track on pass, unpin on collection")
	await _capture("assignment_open" if tracked else "assignment_copied")
	tablet.abort()
	await _ticks(22)


func _reissue() -> void:
	var radio: ExtractionPoint = raid.get("mission").beacon
	var key := "plan/main_1787_floor_loft"
	_check(radio.state == ("locked" if returning else "available") and tablet.open("Intelligence"),
		"only freshly copied plans release the radio")
	await _ticks(24)
	tablet.shell.page._delete(key)
	await _ticks(8)
	_check(Profile.tablet.files.has(key),"deletion waits for confirmation")
	tablet.shell.page._delete(key)
	await _ticks(10)
	_check(not Profile.tablet.files.has(key) and radio.state == "locked", "missing loft prevents extraction")
	tablet.abort()
	await _ticks(24)
	if returning:
		await _assignment("In progress")
	var desk := site.get_node("Terminal_dispatch")
	_check(tablet.svc.connected(desk) and tablet.open("Network"),"return to dispatch")
	await _ticks(24)
	tablet.shell.page._request(desk,key)
	await _ticks(240)
	_check(radio.state == "available" and Profile.tablet.files.has(key), "replacement from the original terminal")
	tablet.abort()
	await _ticks(24)
	print("CITY departure after deletion locked, after second copy ",radio.state)


func _workshop() -> void:
	var expected := _allocation()
	var gate := site.get_node("Door_shop") as Door
	var dispatch := site.get_node("Terminal_dispatch")
	_check(not dispatch.live(), "no interior service before release")
	await _capture("front")
	if not exercise:
		await _assignment("hidden")
	if returning:
		await _go(-3.36,1.,true)
		await _reader(gate,true)
		await _toggle("shop")
		await _go(-3.36,-2.04)
	else:
		await _credential()
	await _toggle("shop")
	_check(not gate.locked and dispatch.live(), "door may close safely after release")
	_check(_connected(player.global_position,_world(4.025,-10.32,4.18)), "intake to loft")
	await _go(-.845,-1.41)
	await _go(-.845,-3.04)
	if returning:
		await _reissue()
	else:
		await _survey("Terminal_dispatch")
	await _assignment("Copied")
	if exercise and not returning:
		await _reissue()
	await _go(1.446,-3.04)
	await _go(1.446,-7.15)
	await _search("cabinet")
	await _go(1.446,-1.41)
	await _go(4.025,-1.41)
	await _climb(true)
	await _go(.72,-10.32)
	await _go(.72,-4.55)
	await _capture("loft")
	await _go(.72,-10.32)
	await _go(4.025,-10.32)
	await _climb(false)
	await _go(-3.36,-1.41)
	await _go(-3.36,-16.16)
	await _go(-3.267,-17.342)
	await _search("winding")
	await _go(-3.36,-16.16)
	await _go(1.24,-16.16)
	await _go(1.24,-23.706)
	await _go(3.17,-23.706)
	await _search("spares")
	await _go(1.24,-23.706)
	await _go(1.24,-16.16)
	await _go(-3.36,-16.16)
	await _go(-3.36,-1.41)
	await _toggle("shop")
	await _go(-3.36,1.65,true)
	await _toggle("shop")
	_check(not gate.locked, "release survives exit and reclosure")
	await _go(-3.36,3.05,true)
	await _settle(expected)
	await _assignment("Recovered")


var _reference_probes := "city-barriers" in OS.get_cmdline_user_args()
var _checked_spaces := 0


func _outside_navigation(center: Vector3, radius: float) -> bool:
	# A closed room only needs a distance threshold. Avoid falling back
	# to a full map nearest-point scan on every deliberately empty floor.
	var map := raid.get_world_3d().navigation_map
	var index := raid.routes
	var excluded := true
	if not index._current(map):
		return index.closest(map,center).distance_to(center) > radius
	for i in index._bounds.size():
		if not index._bounds[i].grow(radius+.001).has_point(center):
			continue
		var near := NavigationServer3D.region_get_closest_point(index._regions[i],center)
		if near.distance_to(center) <= radius:
			excluded = false
			break
	if _reference_probes:
		var reference := NavigationServer3D.map_get_closest_point(map,center)
		_check(excluded == (reference.distance_to(center) > radius),"closed room navigation probe disagreement")
	_checked_spaces += 1
	return excluded


func _sealed(row: Dictionary) -> void:
	var host: Node3D = row.host
	if raid.zone.lots[row.plan.id].index < 0:
		var middle: Vector2 = raid.footprint(row.plan).get_center()
		var center := host.to_global(Vector3(middle.x,.1,middle.y))
		_check(_outside_navigation(center,.5) and not raid.thermal.innermost(center)
			and not host.has_node("ShopRegister") and not host.has_meta("allocation"), "sealed " + row.plan.id)
	for room: Dictionary in row.plan.rooms:
		if room.reachable:
			continue
		var level: Dictionary = row.plan.floors.filter(func(f): return f.id == room.floor).front()
		var p: Vector2 = raid.rect(room.rect).get_center()
		var center := host.to_global(Vector3(p.x,level.y+.1,p.y))
		_check(_outside_navigation(center,.45) and not raid.thermal.innermost(center),
			"excluded space " + row.plan.id + "/" + room.id)
	for opening: Dictionary in row.plan.openings:
		if opening.kind != "door" or opening.a != "exterior" or opening.state != "sealed":
			continue
		var direction := host.global_basis.x if opening.wall in ["east","west"] else host.global_basis.z
		if opening.wall in ["west","rear"]:
			direction *= -1
		var at := host.to_global(raid.point(opening.at)) + Vector3.UP * 1.25
		var ray := PhysicsRayQueryParameters3D.create(at+direction*1.7,at-direction*1.7,1)
		var hit := raid.get_world_3d().direct_space_state.intersect_ray(ray)
		_check(not hit.is_empty() and host.is_ancestor_of(hit.collider) and not host.has_node("Door_" + opening.id),
			"physical barrier at " + row.plan.id + "/" + opening.id)


func _sidewalk() -> void:
	# Walk the public route both ways. Continue beyond the lunch room to
	# cross the next tile seam and leave the market's indoor visibility range.
	var outward := ["main_1799","main_1785"]
	if raid.buildings.has("main_1787"):
		outward.insert(1,"main_1787")
	var home := outward.duplicate()
	home.pop_back()
	home.reverse()
	home.append(plan.id)
	for id: String in outward + home:
		var row: Dictionary = raid.buildings[id]
		var host: Node3D = row.host
		var target: Vector3 = Vector3(1.34,0.,2.85) if id == "main_1799" else raid.point(row.plan.spawn)
		var end := site.to_local(host.to_global(target))
		var start := site.to_local(player.global_position)
		var steps := ceili(start.distance_to(end)/8.)
		for i in range(1,steps+1):
			var waypoint := start.lerp(end,float(i)/steps)
			await _go(waypoint.x,waypoint.z,true)
		player._yaw = host.global_basis.get_euler().y
		await _ticks(8)
		await _capture("walk_" + id)
		_check(not raid.thermal.innermost(player.eye_pos()) and raid.zone.current_building == -1,
			"outside on approach to " + id)
		if id == "main_1785":
			var beyond := site.to_local(host.to_global(target+Vector3.LEFT*8.))
			await _go(beyond.x,beyond.z,true)
			_check(player.global_position.x < 192. and player.global_position.distance_to(site.global_position)
				> Zone.INDOOR_RANGE, "beyond East Main navigation tile and interior range")
			await _go(end.x,end.z,true)
	_check(tablet.svc.chart.pois.is_empty() and raid.zone.visited_buildings.is_empty(),
		"undiscovered interiors stay private from the street")
	print("CITY sidewalk ",outward + home," metres=",snappedf(route_m,.01))


func run(session: Raid) -> void:
	raid = session
	# Infected use global random draws to prowl and break line of sight.
	# Pin the fixed-rate regression only. Manual and rendered raids keep
	# ordinary randomized behavior.
	if exercise and DisplayServer.get_name() == "headless":
		seed(raid.conditions.seed)
		print("CITY headless encounter seed=",raid.conditions.seed)
	var ticket: String = Profile.career.ticket
	returning = reentry and raid.has_meta("receipt")
	player = raid.player
	plan = raid.plan
	site = raid.buildings[plan.id].host
	tablet = raid.inventory_ui
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("city-route="):
			evidence = arg.trim_prefix("city-route=")
			_check(evidence.is_absolute_path() and DisplayServer.get_name() != "headless"
				and DirAccess.make_dir_recursive_absolute(evidence) == OK, "graphical evidence directory")
			Game.settings.show_fps = false
			ScreenFx.apply()
			get_window().mode = Window.MODE_WINDOWED
			get_window().position = Vector2i(-5000,-5000)
			get_window().borderless = true
			get_window().size = Vector2i(1920,1080)
			get_window().content_scale_size = Vector2i(1920,1080)
			get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
			get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	player.intent_override = DPMIntent.new()
	# Use the same 32 settling ticks, sharing the collision, shelter and
	# navigation checks across them. A normal player never ran this audit.
	var properties: Array = raid.buildings.values()
	for tick in 32:
		await _ticks(1)
		for index in range(tick,properties.size(),32):
			_sealed(properties[index])
	print("CITY sealed space probes=",_checked_spaces," reference=",_reference_probes)
	_check(Profile.save_path != Profile.DEFAULT_PATH and Profile.raid_in_progress, "disposable admission")
	if reentry:
		_check(exercise and evidence.is_empty() and DisplayServer.get_name() == "headless"
			and "city-meter" not in OS.get_cmdline_user_args(),"reentry requires the headless mission test")
	_check(raid.zone.current_building == -1 and (returning or (tablet.svc.chart.plans.is_empty()
		and tablet.svc.chart.pois.is_empty())), "no hidden knowledge at insertion")
	_check(player.is_on_floor() and player.global_basis.z.dot(site.global_basis.z) > .999, "insertion facing")
	if "city-barriers" in OS.get_cmdline_user_args():
		var sound: bool = load("res://scripts/world/puas/city_barriers.gd").audit(raid,raid.buildings)
		_check(sound, "exterior barrier rays")
		get_tree().quit(0 if sound else 1)
		return
	if "city-street" in OS.get_cmdline_user_args():
		_check(plan.id == "main_1801" and raid.buildings.has_all(["main_1785","main_1799"]),
			"public sidewalk route starts at Deane Market")
		await _sidewalk()
	var direction := ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("city-traverse="):
			direction = arg.trim_prefix("city-traverse=")
	if returning:
		await load("res://scripts/world/puas/city_reentry.gd").resume_walk(self,raid.get_meta("receipt"))
	elif exercise:
		await _briefing()
		await _workshop()
	elif not direction.is_empty():
		await load("res://scripts/world/puas/city_route.gd").new().traverse(self,direction)
	else:
		match "" if "city-program" in OS.get_cmdline_user_args() else plan.id:
			"main_1801": await _market()
			"main_1785": await _lunch()
			"main_1787": await _workshop()
			_: await load("res://scripts/world/puas/city_route.gd").new().run(self)
	for source in Sfx.get_children() + raid.get_children():
		if source is AudioStreamPlayer or source is AudioStreamPlayer3D:
			source.stop()
	var until := Time.get_ticks_msec() + 180
	while Time.get_ticks_msec() < until:
		await get_tree().process_frame
	print("CITY WALK PASS ", JSON.stringify({"id":plan.id,"checks":checks,"metres":snappedf(route_m,.01),
		"nav_polygons":raid.nav_polygon_count(),"nav_sync_ms":raid.nav_ms,"stacks":transferred,
		"source_units":_budget(),"door_transitions":door_transitions,"storage_views":raid.stats.containers_searched}))
	if reentry:
		var reboot := load("res://scripts/world/puas/city_reentry.gd").new() as Node
		get_tree().root.add_child(reboot)
		if returning:
			reboot.call_deferred("shutdown",raid)
		else:
			reboot.call_deferred("restart",raid,ticket)
		return
	get_tree().quit()
