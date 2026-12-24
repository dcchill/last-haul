extends Node
## Isolated Woodlands session. Keep the live profile and campaign files out
## of this placement, station, navigation and streaming test.
const Access := preload("res://scripts/world/puas/city_access.gd")
const Binding := preload("res://scripts/world/puas/city_bindings.gd")
var raid := Raid.new()
var district
var failures := 0


func check(ok: bool, label: String) -> void:
	if not ok:
		push_error("West End: "+label)
		failures += 1


func residency() -> Dictionary:
	return {"heap_bytes":OS.get_static_memory_usage(),"nodes":get_tree().get_node_count(),
		"regions":raid.nav_regions.size(),"stations":get_tree().get_nodes_in_group("field_stations").size()}


func _ready() -> void:
	get_tree().create_timer(180.).timeout.connect(get_tree().quit.bind(2))
	raid.headless_test = true
	var cond := Raid.roll_conditions(13,[],"woodlands")
	cond.merge({"population":"none","time":"day","weather":"clear","world_events":false},true)
	raid.setup(cond)
	add_child(raid)
	while not raid.started:
		await get_tree().process_frame
	district = raid.zone.district
	assert(district)
	var player := raid.player
	player.set_physics_process(false)
	var cam := Camera3D.new()
	add_child(cam)
	cam.current = true
	cam.position = Vector3(-2272,224,221)
	raid.zone.terrain._show_ground(Vector2(-2272,221),DemTerrain.SPLIT)
	for i in 160:
		await get_tree().physics_frame
		if district.complete:
			break
	assert(district.complete)
	await get_tree().physics_frame
	var buildings: Dictionary = district.city.buildings
	check(buildings.size()==district.index.lots.size(),"instance count")
	check(raid.zone.insertions.size()==4 and raid.zone.extractions.is_empty() and raid.zone.containers.is_empty(),"exploration contract")
	var locks := 0
	var rooms := 0
	var sockets := 0
	var doors := 0
	var census := {}
	var world := player.get_world_3d().direct_space_state
	for id: String in buildings:
		var row: Dictionary = buildings[id]
		var host: Node3D = row.host
		var plan: Dictionary = row.plan
		rooms += district.index.lots[id].rooms.size()
		check(host.has_meta("vacancy"),id+" condition")
		check(host.global_transform.is_equal_approx(district.index.lots[id].inverse.affine_inverse()),id+" transform")
		census[id] = {"history":host.get_meta("vacancy"),"origin":str(host.global_position),
			"access":plan.access,"rooms":district.index.lots[id].rooms.keys(),
			"searches":plan.searches.map(func(s): return s.id),
			"doors":host.find_children("*","Door",true,false).map(func(d): return d.name)}
		if plan.searches.size():
			check(not Binding.allocation(host,plan).is_empty(),id+" allocation")
			sockets += plan.searches.size()
		if plan.access=="conditional":
			var rule := Access.rule_for(plan)
			var door: Door = host.get_node("Door_"+rule.portal)
			var reader = host.get_node("Reader_"+rule.portal)
			var source: Dictionary = buildings[rule.source]
			var terminal = source.host.get_node(Access.node_name(Access.issuer(source.plan,rule)))
			check(terminal.catalog["credential/"+plan.condition].station==reader.station_id and reader.live() and door.locked and not door.is_open,id+" reader")
			locks += 1
		for o: Dictionary in plan.openings:
			if o.state in ["conditional","operable"]:
				check(host.has_node("Door_"+o.id),id+" door "+o.id)
				doors += 1
		if plan.access=="inaccessible":
			check(district.index.lots[id].index==-1,id+" closed")
			continue
		var spawn := host.to_global(Binding.Layout.point(plan.spawn))
		var hit := world.intersect_ray(PhysicsRayQueryParameters3D.create(spawn+Vector3.UP*.6,spawn-Vector3.UP*1.2,1))
		check(not hit.is_empty() and absf(hit.position.y-spawn.y)<.55,id+" pavement "+str(spawn))
	print("CHECK ",buildings.size()," properties ",rooms," rooms ",sockets," searches ",doors," doors ",locks," locks")
	var charts := {}
	for station in get_tree().get_nodes_in_group("field_stations"):
		if district.is_ancestor_of(station):
			for entry: Dictionary in station.catalog.values():
				if entry.type=="floorplan":
					check(entry.zone=="woodlands" and entry.path.begins_with(district.OUT),station.station_id)
					charts[entry.path] = entry.bounds
	if not "district-pilot" in OS.get_cmdline_user_args():
		check(charts.size()==51,"destination floor plans "+str(charts.size()))
	var network = preload("res://scripts/world/terrain/cove_routes.gd").new()
	if "district-bake" in OS.get_cmdline_user_args():
		var ring := PackedVector2Array([Vector2(-2610,-100),Vector2(-2100,-100),Vector2(-2100,460),Vector2(-2610,460)])
		check(network.bake(district,buildings,ring),"navigation bake")
	if not raid.nav_regions.size():
		check(network.attach(raid,district),"navigation install")
	for tick in 240:
		await get_tree().physics_frame
		if raid.nav_regions.all(func(r): return NavigationServer3D.region_get_iteration_id(r.get_rid())>0) and NavigationServer3D.map_get_closest_point(player.get_world_3d().navigation_map,Vector3(-2270,223,204)).distance_to(Vector3(-2270,223,204))<1.5:
			break
	var map := player.get_world_3d().navigation_map
	var path := NavigationServer3D.map_get_path(map,Vector3(-2270,223,204),Vector3(-2270,221,296),true)
	print("NAV ",raid.nav_regions.size()," regions ",path.size()," points ",path[-1] if path.size() else Vector3.ZERO)
	check(path.size()>1 and path[-1].distance_to(Vector3(-2270,221,296))<1.5,"Main Street navigation")
	var cafe: Node3D = buildings.main_1785.host
	var start := cafe.to_global(Vector3(.85,-.22,3.08))
	player.global_position = start
	player.intent_override = DPMIntent.new()
	player.set_physics_process(true)
	for target: Vector3 in [cafe.to_global(Vector3(.85,0,-2.1)),start]:
		for tick in 270:
			var step := target-player.global_position
			var delta := Vector2(step.x,step.z)
			if delta.length()<.09:
				break
			player.intent_override.move = (delta*2.4).limit_length().rotated(player._yaw)
			await get_tree().physics_frame
		player.intent_override.move = Vector2.ZERO
		var here := cafe.to_local(player.global_position)
		check(here.distance_to(cafe.to_local(target))<.5,"Juniper threshold "+str(here))
		raid.zone.update_visited(player.global_position)
		if target!=start:
			check(raid.zone.current_building==district.index.lots.main_1785.index,"dining discovery")
	player.set_physics_process(false)
	var gate: Door = buildings.main_1787.host.get_node("Door_shop")
	var reader = buildings.main_1787.host.get_node("Reader_shop")
	reader.devices.values()[0].command.call(player)
	check(not gate.locked,"reader callback")
	check(district.city.find_children("*","NavigationLink3D",true,false).size()==doors,"door navigation links")
	var cells = district.city._cells
	for pass_index in 2:
		cam.position = Vector3(-2050,225,256)
		await get_tree().process_frame
		await get_tree().process_frame
		check(cells.stats().resident==0,"forest unload")
		cam.position = start
		for tick in 10:
			await get_tree().process_frame
		check(cells.stats().resident>0 and not gate.locked,"revisit state")
	print("STREAM ",cells.stats()," failures ",failures)
	if not "district-bake" in OS.get_cmdline_user_args():
		var count := raid.nav_regions.size()
		gate.force_open(start)
		for tick in 40:
			await get_tree().physics_frame
		check(gate.is_open and gate.get_node("Threshold").enabled,"open route")
		var samples := [residency()]
		for cycle in 2:
			cam.position = Vector3(-2908,428,-2068)
			for tick in 150:
				await get_tree().process_frame
				if not district.active:
					break
			check(not district.active and raid.nav_regions.is_empty(),"district release")
			samples.append(residency())
			cam.position = start
			for tick in 160:
				await get_tree().process_frame
				if district.complete:
					break
			var restored: Door = district.city.buildings.main_1787.host.get_node("Door_shop")
			check(district.complete and not restored.locked and restored.is_open,"restored reader state")
			check(absf(restored.panel.rotation_degrees.y)>85 and restored.get_node("Threshold").enabled,"restored panel and path")
			check(raid.nav_regions.size()==count,"restored navigation")
			print("RETURN ",district.retired.size()," doors ",raid.nav_regions.size()," regions ",failures," failures")
			samples.append(residency())
			check(samples[-1].stations==samples[0].stations,"station count after district return")
		print("RESIDENCY ",JSON.stringify(samples))
		if failures==0 and "district-report" in OS.get_cmdline_user_args():
			var file := FileAccess.open("res://Documentation/Architecture/Richmond/woodlands/runtime.json",FileAccess.WRITE)
			file.store_string(JSON.stringify({"buildings":census,"residency":samples,"charts":charts,"nav_regions":count,
				"door_states":district.retired.size(),"polygons":raid.nav_polygon_count()},"  ")+"\n")
			file.close()
	raid.free()
	get_tree().quit(1 if failures else 0)
