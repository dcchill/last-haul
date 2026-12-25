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
	var began := Time.get_ticks_usec()
	get_tree().create_timer(1500. if "district-regional-drive" in OS.get_cmdline_user_args() else (720. if "district-walk" in OS.get_cmdline_user_args() else 180.)).timeout.connect(get_tree().quit.bind(2))
	if "district-meter" in OS.get_cmdline_user_args():
		Game.settings.merge(Graphics.PRESETS.High,true)
		Graphics.apply(get_tree())
		RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(),true)
	if "fidelity-peds" in OS.get_cmdline_user_args():
		Game.settings["environment_detail"] = 2
	raid.headless_test = true
	var cond := Raid.roll_conditions(13,[],"woodlands")
	cond.merge({"population":"none","time":"day","weather":"clear","world_events":false},true)
	if "redevelopment-population" in OS.get_cmdline_user_args():
		cond.population = "medium"
	raid.setup(cond)
	add_child(raid)
	while not raid.started:
		await get_tree().process_frame
	var raid_ready_ms := (Time.get_ticks_usec()-began)/1000.
	district = raid.zone.district
	assert(district)
	var player := raid.player
	player.set_physics_process(false)
	var cam := Camera3D.new()
	add_child(cam)
	cam.current = true
	cam.position = Vector3(-2334,227,116)
	raid.zone.terrain._show_ground(Vector2(-2334,116),DemTerrain.SPLIT)
	for i in (960 if "district-meter" in OS.get_cmdline_user_args() else 160):
		await get_tree().physics_frame
		if district.complete:
			break
	assert(district.complete)
	if "district-meter" in OS.get_cmdline_user_args():
		print("DISTRICT LOAD ",JSON.stringify({"raid_ms":raid_ready_ms,"district_ms":(Time.get_ticks_usec()-began)/1000.}))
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
		check(charts.size()==53,"destination floor plans "+str(charts.size()))
	var network = preload("res://scripts/world/terrain/cove_routes.gd").new()
	if "district-pilot" in OS.get_cmdline_user_args():
		network._routes = "res://.godot/cove_pilot.res"
	if "district-bake" in OS.get_cmdline_user_args():
		var ring := PackedVector2Array()
		for pair: Array in district.Data.data.edge:
			ring.append(Vector2(pair[0],pair[1]))
		check(network.bake(district,buildings,ring),"navigation bake")
	if not raid.nav_regions.size():
		check(network.attach(raid,district),"navigation install")
	for tick in 240:
		await get_tree().physics_frame
		if raid.nav_regions.all(func(r): return NavigationServer3D.region_get_iteration_id(r.get_rid())>0) and NavigationServer3D.map_get_closest_point(player.get_world_3d().navigation_map,Vector3(-2334,226,99)).distance_to(Vector3(-2334,226,99))<1.5:
			break
	var map := player.get_world_3d().navigation_map
	var path := NavigationServer3D.map_get_path(map,Vector3(-2334,226,99),Vector3(-2334,224,196),true)
	print("NAV ",raid.nav_regions.size()," regions ",path.size()," points ",path[-1] if path.size() else Vector3.ZERO)
	check(path.size()>1 and path[-1].distance_to(Vector3(-2334,224,196))<1.5,"Main Street navigation")
	var sites := {}
	if "district-report" in OS.get_cmdline_user_args():
		sites = inspect_sites(map,world,buildings)
	if "district-sites" in OS.get_cmdline_user_args():
		check_grounds(world)
	if "district-regional-drive" in OS.get_cmdline_user_args():
		if "regional-boundaries" in OS.get_cmdline_user_args():
			await drive_boundaries(cam)
		elif "regional-east-through" in OS.get_cmdline_user_args():
			await drive_east(cam)
		elif "regional-north-through" in OS.get_cmdline_user_args():
			await drive_north(cam)
		elif "redevelopment-districts" in OS.get_cmdline_user_args():
			await drive_new_districts(cam)
		else:
			await drive_regional(cam)
		raid.free()
		get_tree().quit(1 if failures else 0)
		return
	if "district-drive" in OS.get_cmdline_user_args():
		await drive_streets(cam)
		raid.free()
		get_tree().quit(1 if failures else 0)
		return
	if "district-entries" in OS.get_cmdline_user_args():
		await enter_sites(player,cam,buildings)
		raid.free()
		get_tree().quit(1 if failures else 0)
		return
	if "district-walk" in OS.get_cmdline_user_args():
		await traverse(player,cam)
		raid.free()
		get_tree().quit(1 if failures else 0)
		return
	if "redevelopment-ai" in OS.get_cmdline_user_args():
		await patrol_county(player,cam,map)
		raid.free()
		get_tree().quit(1 if failures else 0)
		return
	if "redevelopment-population" in OS.get_cmdline_user_args():
		await populated_core(player,cam)
		raid.free()
		get_tree().quit(1 if failures else 0)
		return
	if "redevelopment-grade" in OS.get_cmdline_user_args():
		await measure_district_grades(world,cam)
		raid.free()
		get_tree().quit(1 if failures else 0)
		return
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
		cam.position = Vector3(-1940,225,256)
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
			if "daylight-check" in OS.get_cmdline_user_args():
				check_market_light(cam)
			print("RETURN ",district.retired.size()," doors ",raid.nav_regions.size()," regions ",failures," failures")
			samples.append(residency())
			check(samples[-1].stations==samples[0].stations,"station count after district return")
		print("RESIDENCY ",JSON.stringify(samples))
		if failures==0 and "district-report" in OS.get_cmdline_user_args():
			var file := FileAccess.open("res://Documentation/Architecture/Richmond/woodlands/runtime.json",FileAccess.WRITE)
			file.store_string(JSON.stringify({"sites":sites,"layout":FileAccess.get_sha256(district.Data.resource_path),"buildings":census,"residency":samples,"charts":charts,"nav_regions":count,
				"door_states":district.retired.size(),"polygons":raid.nav_polygon_count()},"  ")+"\n")
			file.close()
	raid.free()
	get_tree().quit(1 if failures else 0)


## Exercise the native hostile actor with changed road navigation and collision.
func patrol_county(player: Player, cam: Camera3D, map: RID) -> void:
	var terrain: DemTerrain = raid.zone.terrain
	var points := PackedVector3Array()
	for p: Vector2 in [Vector2(-1960,-80),Vector2(-1937,-80),Vector2(-1934,-50)]:
		points.append(NavigationServer3D.map_get_closest_point(map,Vector3(p.x,terrain.height_at(p.x,p.y),p.y)))
	var origin := points[0]
	cam.global_position = origin+Vector3.UP*2.
	terrain._ensure_solid(origin,1,100)
	player.global_position = Vector3(-2025,terrain.height_at(-2025,-93)+.1,-93)
	var actor := raid.spawn_infected("stalker",origin,[points[1],points[2]])
	var nearest := INF
	var longest_path := 0
	var began := Time.get_ticks_usec()
	for tick in 5000:
		await get_tree().physics_frame
		nearest = minf(nearest,actor.global_position.distance_to(points[2]))
		longest_path = maxi(longest_path,actor._path.size())
		if nearest<1.5:
			break
	print("COUNTY PATROL feet ",actor.global_position," goal ",points[2]," closest ",nearest,
		" path samples ",longest_path," elapsed ms ",(Time.get_ticks_usec()-began)/1000.)
	check(nearest<1.5 and longest_path>1,"live Stalker follows changed county/works navigation")


## Matched normal population workload on the unchanged core street.
func populated_core(player: Player, cam: Camera3D) -> void:
	var terrain: DemTerrain = raid.zone.terrain
	var start := Vector3(-2334,terrain.height_at(-2334,116)+.12,116)
	player.global_position = start
	player.velocity = Vector3.ZERO
	player._yaw = PI
	player.condition.god_mode = true
	player.intent_override = DPMIntent.new()
	player.set_physics_process(true)
	terrain._ensure_solid(start,1,100)
	cam.global_position = start+Vector3.UP*1.64
	cam.rotation.y = PI
	for tick in 180:
		await get_tree().physics_frame
	var goal := Vector2(-2334,196)
	var reached := false
	var peak_bodies := 0
	var pressure := "redevelopment-pressure" in OS.get_cmdline_user_args()
	var placed := [0]
	if pressure:
		raid.drifters.debug_horde_finished.connect(func(count: int, _requested: int): placed[0] = count,CONNECT_ONE_SHOT)
		var requested: bool = raid.drifters.queue_debug_horde(12)
		check(requested,"representative local Drifter pressure requested")
		if requested:
			# A fixed surveyed verge shared by both layouts. The normal
			# habitat checks still decide which individual spawn points work.
			var job = raid.drifters._spawns[-1]
			job.center = Vector3(-2346,terrain.height_at(-2346,67),67)
			job.radius = 15.
	for tick in 2400:
		var delta := goal-Vector2(player.global_position.x,player.global_position.z)
		if delta.length()<.18:
			reached = true
			break
		player.intent_override.move = (delta*2.4).limit_length().rotated(player._yaw)
		await get_tree().physics_frame
		cam.global_position = player.global_position+Vector3.UP*1.64
		peak_bodies = maxi(peak_bodies,raid.drifters.proxies.size())
	player.intent_override.move = Vector2.ZERO
	var stats: Dictionary = raid.drifters.metrics()
	print("POPULATED CORE ",JSON.stringify(stats)," reached ",reached," feet ",player.global_position,
		" pressure placed ",placed[0]," peak bodies ",peak_bodies)
	check(reached and stats.conserved and stats.initial>0,"populated core movement and identity conservation")
	if pressure:
		check(placed[0]==12 and peak_bodies>0,"local Drifter bodies and navigation")


## Sample the actual road deck collider every twelve metres.
func measure_district_grades(world: PhysicsDirectSpaceState3D, cam: Camera3D) -> void:
	const NAMES := ["Ridge Lane","County Road","County Close","Works Road","Works Yard","Field Lane"]
	var terrain: DemTerrain = raid.zone.terrain
	for i in NAMES.size():
		var line := Curve2D.new()
		for pair: Array in district.Data.data.roads[24+i][1]:
			line.add_point(Vector2(pair[0],pair[1]))
		var grades: Array[float] = []
		var previous := Vector3.INF
		var misses := 0
		var steepest := 0.
		var steepest_at := Vector2.ZERO
		for j in range(1,ceili(line.get_baked_length()/12.)):
			var p := line.sample_baked(j*12.)
			var at := Vector3(p.x,terrain.height_at(p.x,p.y),p.y)
			var hit := world.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*6.,at-Vector3.UP*4.,1))
			if hit.is_empty():
				cam.global_position = at+Vector3.UP*2.
				terrain._ensure_solid(at,1,100)
				for tick in 4:
					await get_tree().physics_frame
				hit = world.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*12.,at-Vector3.UP*12.,1))
			if hit.is_empty():
				print("NO GRADE COLLIDER ",NAMES[i]," at ",at)
				misses += 1
				continue
			var foot: Vector3 = hit.position
			if previous.is_finite():
				var grade := absf(foot.y-previous.y)/Vector2(foot.x-previous.x,foot.z-previous.z).length()
				grades.append(grade)
				if grade>steepest:
					steepest=grade
					steepest_at=p
			previous=foot
		grades.sort()
		check(misses==0 and not grades.is_empty(),NAMES[i]+" measured deck")
		if not grades.is_empty():
			print("LOCAL GRADE ",NAMES[i]," samples ",grades.size()+1," p90 ",grades[ceili(grades.size()*.9)-1]," max ",grades[-1]," near ",steepest_at," misses ",misses)


# Follow the player, so the same terrain collision and interior streams move
# with the walk. No jumps between waypoints or navigation teleports.
func traverse(player: Player, cam: Camera3D) -> void:
	var terrain: DemTerrain = raid.zone.terrain
	var origin := Vector3(-2131,terrain.height_at(-2131,-86)+.12,-86)
	var market := "market-walk" in OS.get_cmdline_user_args()
	var film := market and "walk-frames" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless"
	var output := "res://.godot/repair/walk-"+("reverse" if "reverse" in OS.get_cmdline_user_args() else "forward")
	if "deane-review" in OS.get_cmdline_user_args():
		output = "res://.godot/deane/walk"
	var daylight := film and "daylight" in OS.get_cmdline_user_args()
	var trace: FileAccess
	var torch := player.flashlight
	var parent := torch.get_parent()
	var resting := torch.transform
	if daylight:
		output = "res://.godot/daylight/" + ("reverse" if "reverse" in OS.get_cmdline_user_args() else "walk")
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
		trace = FileAccess.open(output.path_join("eyes.csv"),FileAccess.WRITE)
		if not trace:
			check(false,"cannot write walk trace in "+output)
			return
		trace.store_csv_line(["tick","x","y","z","yaw","room","ambient","exposure","eyes","torch","gpu_ms","draw_calls"])
		# Hiding the player hides its lamp. Carry the same light on the
		# follower camera and use the character's actual eye attributes.
		torch.reparent(cam,false)
		raid.zone.get_node("DayCycle").set_process(false)
		raid.zone.atmosphere.cover = .87 if "overcast" in OS.get_cmdline_user_args() else 0.
		raid.zone.atmosphere.wet = 0.
		raid.zone.atmosphere.storm = 0.
	var sample_interval := 6 if "deane-review" in OS.get_cmdline_user_args() else 24
	var was_visible := player.visible
	if film:
		# The survey camera sits inside the third-person rig. Exclude the
		# observer from these frames while leaving movement and collisions live.
		player.visible = false
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
		cam.fov = 80.
		raid.zone.light_for_hour(23. if daylight and "night" in OS.get_cmdline_user_args() else 10.25)
	var store: Node3D = district.city.buildings.main_1801.host
	if market:
		origin = Vector3(-2334,227.6,99)
		for id in ["staff","delivery"]:
			var door: Door = store.get_node("Door_"+id)
			check(not door.locked,"Deane "+id)
			door.force_open(store.to_global(Vector3(2,0,-8)))
	terrain._ensure_solid(origin,1,100)
	player.global_position = origin
	cam.global_position = origin+Vector3.UP*1.64
	player.intent_override = DPMIntent.new()
	player.set_physics_process(true)
	for tick in 25:
		await get_tree().physics_frame
	var route := [Vector2(-2135,37),Vector2(-2137,107),Vector2(-2140,195),Vector2(-2143,263),
		Vector2(-2144,325),Vector2(-2147,327),Vector2(-2164,327),Vector2(-2177,327),
		Vector2(-2193,321),Vector2(-2213,306),Vector2(-2223,304),Vector2(-2334,304),
		Vector2(-2334,196),Vector2(-2334,115),Vector2(-2334,99),Vector2(-2403,99),
		Vector2(-2488,98),Vector2(-2541,94),Vector2(-2550,130),Vector2(-2569,166),
		Vector2(-2590,154),Vector2(-2612,150),Vector2(-2622,150)]
	if "redevelopment-walk" in OS.get_cmdline_user_args():
		route = [Vector2(-2131,-101),Vector2(-2080,-103),Vector2(-2025,-93),
			Vector2(-1960,-80),Vector2(-1940,-80),Vector2(-1934,-50),
			Vector2(-1936,-22),Vector2(-1945,-2),Vector2(-1965,8),
			Vector2(-2005,12),Vector2(-2070,18),Vector2(-2135,24),
			Vector2(-2137,107),Vector2(-2140,195),Vector2(-2143,263)]
	if market:
		route = [Vector2(-2334,114.5)]
		# Sales floor, deli, staff office, prep, receiving and the side ramp.
		for point in [Vector2(1.15,3),Vector2(1.15,-1.6),Vector2(.65,-2.2),
				Vector2(.65,-8.3),Vector2(-5.25,-8.3),Vector2(-5.25,-11.5),
				Vector2(-5.25,-8.3),Vector2(-1.08,-8.3),Vector2(-1.08,-11.8),
				Vector2(-1.08,-8.3),Vector2(3.2,-8.3),Vector2(3.2,-12.32),
				Vector2(10,-12.32),Vector2(10,1.7)]:
			var goal := store.to_global(Vector3(point.x,0,point.y))
			route.append(Vector2(goal.x,goal.z))
		route.append(Vector2(-2334,99))
		if "reverse" in OS.get_cmdline_user_args():
			route.pop_back()
			route.reverse()
			route.append(Vector2(-2334,99))
	var distance := 0.
	var ticks := 0
	var airborne := 0
	for target: Vector2 in route:
		var previous := player.global_position
		player._yaw = atan2(previous.x-target.x,previous.z-target.y)
		var allowance := ceili(90*Vector2(previous.x,previous.z).distance_to(target))+120
		var reached := false
		for i in allowance:
			var delta := target-Vector2(previous.x,previous.z)
			if delta.length()<.16:
				reached = true
				break
			player.intent_override.move = (delta*2.4).limit_length().rotated(player._yaw)
			await get_tree().physics_frame
			var here := player.global_position
			cam.global_position = here+Vector3.UP*1.64
			cam.rotation.y = player._yaw
			if daylight:
				cam.attributes = player.camera.attributes
				var local := store.to_local(here)
				torch.visible = local.z < -9.95 and local.x < -3.4
			distance += here.distance_to(previous)
			previous = here
			ticks += 1
			if film and ticks%sample_interval==0:
				await RenderingServer.frame_post_draw
				if daylight:
					var grade: ZoneGrade = raid.zone.grade
					trace.store_csv_line([str(ticks),str(here.x),str(here.y),str(here.z),str(cam.rotation.y),
						grade._room_mood,str(grade.env.ambient_light_energy),str(grade.env.tonemap_exposure),
						str(cam.attributes.exposure_multiplier if cam.attributes else 1.),str(torch.visible),
						str(RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())),
						str(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))])
				var path := output.path_join("step_%04d.jpg"%ticks)
				check(get_viewport().get_texture().get_image().save_jpg(path,.92)==OK,path)
			airborne += int(not player.is_on_floor())
			if player.dead or player.noclip:
				break
		print("TRAVERSE ",target," feet ",previous," metres ",distance," ticks ",ticks," airborne ",airborne)
		if not reached:
			check(false,"blocked walking toward "+str(target))
			break
	player.intent_override.move = Vector2.ZERO
	player.set_physics_process(false)
	if daylight:
		trace.close()
		torch.visible = false
		torch.reparent(parent,false)
		torch.transform = resting
	if film:
		player.visible = was_visible


func inspect_sites(map: RID, world: PhysicsDirectSpaceState3D, buildings: Dictionary) -> Dictionary:
	var result := {}
	var streets := district.get_node("LocalStreets") as Node3D
	var trial := streets.get_node("Infill")
	check(streets.find_children("Pier_*","",true,false).is_empty() and streets.find_children("Span_*","",true,false).is_empty(),"highway exclusion")
	check(trial.find_children("*","StaticBody3D",false,false).size()==district.Data.data.grey.size(),"trial count")
	for id: String in district.Data.data.grey:
		check(trial.has_node(id) and not buildings.has(id),id+" greybox isolation")
	var start := Vector3(-2143,222,288)
	for id: String in buildings:
		var host: Node3D = buildings[id].host
		var plan: Dictionary = buildings[id].plan
		var pose: Array = district.Data.data.placements[id]
		check(host.global_basis.is_equal_approx(Basis(Vector3.UP,deg_to_rad(pose[3]))),id+" rotation")
		var item := {"aprons":{}}
		for a: Dictionary in plan.aprons:
			var opening: Dictionary = plan.openings.filter(func(o):return o.id==a.portal).front()
			var axis: Vector3 = {"front":Vector3.BACK,"rear":Vector3.FORWARD,"west":Vector3.LEFT,"east":Vector3.RIGHT}[opening.wall]
			var spot := host.to_global(Binding.Layout.point(opening.at)+axis*(a.length+.32)+Vector3.DOWN*a.drop)
			var hit := world.intersect_ray(PhysicsRayQueryParameters3D.create(spot+Vector3.UP*.55,spot-Vector3.UP,1))
			if hit.is_empty():
				check(false,id+" missing support "+a.portal)
				continue
			var delta: float = hit.position.y-spot.y
			item.aprons[a.portal] = snappedf(delta,.001)
			check(absf(delta)<=.17,id+" "+a.portal+" landing "+str(delta))
		if plan.has("spawn"):
			var spot := host.to_global(Binding.Layout.point(plan.spawn))
			var path := raid.routes.path_on_mesh(map,start,spot)
			var gap := path[-1].distance_to(spot) if path.size() else INF
			item.street_gap = snappedf(gap,.001)
			check(gap<=1.,id+" approach "+str(gap))
		result[id]=item
	return result

# Each probe starts at the authored insertion on the pavement. Operate
# readers and door panels before checking the actual player capsule both ways.
func enter_sites(player: Player, cam: Camera3D, buildings: Dictionary) -> void:
	player.intent_override = DPMIntent.new()
	for id: String in buildings:
		var plan: Dictionary = buildings[id].plan
		if not plan.has("spawn"):
			continue
		var host: Node3D = buildings[id].host
		var local := Binding.Layout.point(plan.spawn)
		var start := host.to_global(local)
		var inside := host.to_global(Vector3(local.x,0.,-1.52))
		cam.position = start+Vector3.UP*1.65
		raid.zone.terrain._ensure_solid(start,1,100)
		player.global_position = start+Vector3.UP*.18
		player.velocity = Vector3.ZERO
		player.set_physics_process(true)
		for tick in 15:
			await get_tree().physics_frame
		for o: Dictionary in plan.openings:
			if o.a!="exterior" or o.wall!="front" or o.state not in ["operable","conditional"]:
				continue
			if o.state=="conditional":
				var reader = host.get_node("Reader_"+o.id)
				reader.devices.values()[0].command.call(player)
			var door: Door = host.get_node("Door_"+o.id)
			check(not door.locked,id+" door lock")
			door.force_open(start)
			for tick in 40:
				await get_tree().physics_frame
		var result := []
		for goal: Vector3 in [inside,start]:
			for tick in 270:
				var step := goal-player.global_position
				var delta := Vector2(step.x,step.z)
				if delta.length()<.09:
					break
				player.intent_override.move = (delta*2.4).limit_length().rotated(player._yaw)
				await get_tree().physics_frame
			player.intent_override.move = Vector2.ZERO
			for tick in 8:
				await get_tree().physics_frame
			raid.zone.update_visited(player.global_position)
			var gap := player.global_position.distance_to(goal)
			var discovered: bool = raid.zone.current_building==district.index.lots[id].index
			check(player.is_on_floor() and gap<.5 and discovered==(goal==inside),id+" threshold "+str(host.to_local(player.global_position)))
			result.append(snappedf(gap,.001))
		player.set_physics_process(false)
		print("THRESHOLD ",id," ",result)
	print("ENTRY failures ",failures)


# Check physical clearance of every new path to a closed frontage and
# private drive in the live packet. Do not assume a drawn line proves access.
func check_grounds(world: PhysicsDirectSpaceState3D) -> void:
	var terrain: DemTerrain = raid.zone.terrain
	var query := PhysicsShapeQueryParameters3D.new()
	var shape := BoxShape3D.new()
	query.shape = shape
	query.collision_mask = 1
	var count := 0
	var drive_count := 0
	var peak := 0.
	var worst := ""
	var pins: Node3D = district.get_node("LocalStreets/Infill")
	for key: String in district.Data.data.sites:
		var site: Dictionary = district.Data.data.sites[key]
		for use: String in ["entry","drive"]:
			if not site.has(use) or (use=="entry" and site.access!="study"):
				continue
			var lane: Array = site[use]
			var p := Vector2(lane[0][0],lane[0][1])
			var q := Vector2(lane[1][0],lane[1][1])
			var dir := p.direction_to(q)
			var vehicle := use=="drive"
			var porch: bool = not vehicle and site.use=="house"
			if vehicle:
				drive_count += 1
			else:
				count += 1
			shape.size = Vector3(1.94 if vehicle else .62,1.46,.38)
			var axes := Basis(Vector3.UP,atan2(dir.x,dir.y))
			var prior := -INF
			var distance := .57 if not vehicle else .3
			while distance < p.distance_to(q):
				var pos := p+dir*distance
				var point := Vector3(pos.x,terrain.height_at(pos.x,pos.y),pos.y)
				var ray := PhysicsRayQueryParameters3D.create(point+Vector3.UP*.91,point-Vector3.UP,1)
				var hit := world.intersect_ray(ray)
				if hit:
					point.y = maxf(point.y,hit.position.y)
				if porch and distance<1.56:
					point.y = maxf(point.y,pins.get_node(key).position.y)
				if is_finite(prior) and absf(prior-point.y)>peak:
					peak = absf(prior-point.y)
					worst = key+" "+use
				if is_finite(prior) and absf(prior-point.y)>.26:
					check(false,key+" "+use+" rise at "+str(point)+" from "+str(prior))
					break
				prior = point.y
				query.transform = Transform3D(axes,point+Vector3.UP*1.03)
				var contacts := world.intersect_shape(query,1)
				if contacts.size():
					check(false,key+" "+use+" blocked at "+str(point)+" by "+str(contacts[0].collider.get_path()))
					break
				distance += .22
	check(count==district.Data.data.grey.size(),"all trial approaches")
	print("GROUNDS ",count," sealed paths ",drive_count," drives. Greatest step ",peak," at ",worst," failures ",failures)


func drive_streets(cam: Camera3D) -> void:
	# The standard utility SUV, player steering inputs, normal suspension
	# and collision. Keep this disposable probe out of the garage profile.
	var terrain: DemTerrain = raid.zone.terrain
	var path := Curve2D.new()
	for point: Vector2 in [Vector2(-2140,151),Vector2(-2140,187),Vector2(-2141,191),
			Vector2(-2145,195),Vector2(-2150,195),Vector2(-2325,196),Vector2(-2330,195),
			Vector2(-2333,192),Vector2(-2334,187),Vector2(-2334,109),Vector2(-2335,103),
			Vector2(-2339,100),Vector2(-2345,99),Vector2(-2470,99)]:
		path.add_point(point)
	var xz := path.sample_baked(0.)
	var start := Vector3(xz.x,terrain.height_at(xz.x,xz.y)+.28,xz.y)
	terrain._ensure_solid(start,1,100)
	var truck := Vehicle.create("suv_utility")
	truck.position = start
	truck.rotation.y = PI
	raid.add_child(truck)
	truck.input = VehicleInput.new()
	truck.drive.engine_running = true
	cam.global_position = start+Vector3.UP*2.
	for i in 100:
		await get_tree().physics_frame
	var timed := "district-meter" in OS.get_cmdline_user_args()
	var frame_times: Array[float] = []
	var stamp := [Time.get_ticks_usec()]
	var samples: Array[Dictionary] = []
	var meter := func() -> void:
		var now := Time.get_ticks_usec()
		frame_times.append((now-stamp[0])*.001)
		stamp[0] = now
		if frame_times.size()%60==0:
			var rid := get_viewport().get_viewport_rid()
			samples.append({"cpu_ms":RenderingServer.viewport_get_measured_render_time_cpu(rid),
				"gpu_ms":RenderingServer.viewport_get_measured_render_time_gpu(rid),
				"physics_ms":Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000.,
				"draws":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
				"triangles":Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
				"heap":Performance.get_monitor(Performance.MEMORY_STATIC),
				"vram":Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED),
				"nodes":Performance.get_monitor(Performance.OBJECT_NODE_COUNT)})
	if timed:
		RenderingServer.frame_post_draw.connect(meter)
	var top := 0.
	var worst := 0.
	var off := 0
	var dist := 0.
	var ticks := 0
	for frame in 5600:
		ticks=frame+1
		var p := truck.global_position
		xz = Vector2(p.x,p.z)
		dist = path.get_closest_offset(xz)
		var offset := path.get_closest_point(xz).distance_to(xz)
		worst = maxf(worst,offset)
		if offset>4. or dist>path.get_baked_length()-3.:
			break
		var point := path.sample_baked(dist+5.)
		var heading := truck.global_basis.inverse()*Vector3(point.x-p.x,0.,point.y-p.z)
		truck.input.steer = clampf(atan2(heading.x,-heading.z)*2.5,-1.,1.)
		var speed := 19. if dist<60 or absf(dist-232)<24 or absf(dist-326)<26 else 33.
		truck.input.throttle = clampf((speed-truck.speed_kmh())*.15,-.6,.68)
		cam.global_position = p+Vector3.UP*2.
		cam.rotation.y = truck.rotation.y
		off += int(truck.drive.grounded_count()==0)
		top = maxf(top,truck.speed_kmh())
		await get_tree().physics_frame
	if timed:
		RenderingServer.frame_post_draw.disconnect(meter)
		frame_times.sort()
		if not frame_times.is_empty():
			var count := frame_times.size()
			print("DISTRICT METER ",JSON.stringify({"frames":count,"median_ms":frame_times[count/2],
				"p95_ms":frame_times[ceili(count*.95)-1],"p99_ms":frame_times[ceili(count*.99)-1],
				"worst_ms":frame_times[-1],"samples":samples,"gpu":RenderingServer.get_video_adapter_name(),
				"resolution":str(get_window().size),"renderer":RenderingServer.get_current_rendering_method()}))
	print("DRIVE metres ",dist," peak km/h ",top," deviation ",worst," ungrounded ",off," seconds ",float(ticks)/60.," end ",truck.global_position)
	check(dist>path.get_baked_length()-3. and worst<4. and off==0,"SUV through Road 34, Cary, East Main and Market")
	truck.free()

## Exercise the live regional connectors at the wheel, using the same
## ordinary utility SUV as the district drive. The approach crosses the
## local deck and joins the existing creek road on the other side.
func drive_regional(cam: Camera3D) -> void:
	var net := RoadNetwork.load_default()
	var town := PackedVector2Array()
	var approach: PackedVector3Array = net.roads[41].pts.duplicate()
	approach.reverse()
	for p in approach:
		town.append(Vector2(p.x,p.z))
	for pair in district.Data.data.roads[0][1].slice(1):
		town.append(Vector2(pair[0],pair[1]))
	var crossing: PackedVector3Array = net.roads[17].pts
	var at := town[-1]
	var first := 0
	var best := INF
	for i in crossing.size():
		var distance := at.distance_to(Vector2(crossing[i].x,crossing[i].z))
		if distance < best:
			best = distance
			first = i
	for p in crossing.slice(first+1):
		town.append(Vector2(p.x,p.z))
	for p in net.roads[4].pts.slice(1):
		town.append(Vector2(p.x,p.z))
	if "regional-through" in OS.get_cmdline_user_args():
		# Continue from the actual cross-town route onto the surveyed
		# valley road, past the relay branch to the southern closure.
		for id: int in [25,47,49,20,42,36]:
			var next: PackedVector3Array = net.roads[id].pts.duplicate()
			if town[-1].distance_to(Vector2(next[-1].x,next[-1].z)) < town[-1].distance_to(Vector2(next[0].x,next[0].z)):
				next.reverse()
			if id==36:
				while next.size()>1 and next[-1].z>2785.:
					next.resize(next.size()-1)
			for p in next.slice(1):
				town.append(Vector2(p.x,p.z))
		await drive_connection(cam,town,"continuous Cove to southern county")
		return
	await drive_connection(cam,town, "East Main through route")
	if "regional-short" not in OS.get_cmdline_user_args():
		town.reverse()
		await drive_connection(cam,town, "reverse East Main")
	if "redevelopment-fast" in OS.get_cmdline_user_args():
		return
	for id: int in [42,43]:
		var points := PackedVector2Array()
		for p: Vector3 in net.roads[id].pts:
			points.append(Vector2(p.x,p.z))
		await drive_connection(cam,points,"regional road "+str(id))
		if "regional-short" not in OS.get_cmdline_user_args():
			points.reverse()
			await drive_connection(cam,points,"reverse regional road "+str(id))


func drive_connection(cam: Camera3D, points: PackedVector2Array, label: String) -> void:
	var terrain: DemTerrain = raid.zone.terrain
	var path := Curve2D.new()
	for point in points:
		path.add_point(point)
	var xz := path.sample_baked(3.)
	var direction := (path.sample_baked(9.)-xz).normalized()
	var start := Vector3(xz.x,terrain.height_at(xz.x,xz.y)+.35,xz.y)
	cam.global_position = start+Vector3.UP*2.
	terrain._ensure_solid(start,1,100)
	var truck := Vehicle.create("suv_utility")
	truck.position = start
	truck.rotation.y = atan2(-direction.x,-direction.y)
	raid.add_child(truck)
	truck.input = VehicleInput.new()
	truck.drive.engine_running = true
	for frame in 100:
		await get_tree().physics_frame
	var top := 0.
	var worst := 0.
	var off := 0
	var dist := 0.
	var length := path.get_baked_length()
	var ticks := 0
	var fast := "redevelopment-fast" in OS.get_cmdline_user_args()
	for frame in ceili(length*12.)+1000:
		ticks = frame+1
		var p := truck.global_position
		xz = Vector2(p.x,p.z)
		dist = path.get_closest_offset(xz)
		var offset := path.get_closest_point(xz).distance_to(xz)
		worst = maxf(worst,offset)
		if offset>3.5 or dist>length-4.:
			break
		var turning := xz.distance_to(Vector2(-2298,432)) < 35.
		if fast or "regional-through" in OS.get_cmdline_user_args() or "regional-east-through" in OS.get_cmdline_user_args() or "regional-north-through" in OS.get_cmdline_user_args() or "redevelopment-districts" in OS.get_cmdline_user_args():
			var near := path.sample_baked(dist+4.)-path.sample_baked(dist)
			var ahead := path.sample_baked(dist+16.)-path.sample_baked(dist+4.)
			turning = turning or absf(near.angle_to(ahead))>.43
		var look := path.sample_baked(dist+(3.3 if turning else (8. if fast else 5.)))
		var heading := truck.global_basis.inverse()*Vector3(look.x-p.x,0.,look.y-p.z)
		truck.input.steer = clampf(atan2(heading.x,-heading.z)*2.5,-1.,1.)
		var speed := 10. if turning else 30.
		if fast and not turning:
			var near := path.sample_baked(dist+10.)-path.sample_baked(dist)
			var ahead := path.sample_baked(dist+32.)-path.sample_baked(dist+10.)
			speed = 24. if absf(near.angle_to(ahead))>.25 else 48.
		truck.input.throttle = clampf((speed-truck.speed_kmh())*.15,-.6,.68)
		cam.global_position = p+Vector3.UP*2.
		cam.rotation.y = truck.rotation.y
		off += int(truck.drive.grounded_count()==0)
		top = maxf(top,truck.speed_kmh())
		await get_tree().physics_frame
	print("REGIONAL DRIVE ",label," metres ",dist,"/",length," peak km/h ",top,
		" deviation ",worst," ungrounded ",off," seconds ",float(ticks)/60.," end ",truck.global_position)
	check(dist>length-4. and worst<3.5 and off==0,label)
	if fast:
		check(top>40.,label+" faster approach")
	truck.free()

## Survey the six new local streets in both directions. Each is loaded
## through the normal zone, with the same SUV, collision and steering.
func drive_new_districts(cam: Camera3D) -> void:
	const NEW_ROADS := {24:"Ridge Lane",25:"County Road",26:"County Close",
		27:"Works Road",28:"Works Yard",29:"Field Lane"}
	for id: int in NEW_ROADS:
		var points := PackedVector2Array()
		for p: Array in district.Data.data.roads[id][1]:
			points.append(Vector2(p[0],p[1]))
		await drive_connection(cam,points,NEW_ROADS[id]+" outward")
		points.reverse()
		await drive_connection(cam,points,NEW_ROADS[id]+" inward")


## Approach the existing limits at ordinary vehicle height, then reverse
## along the same road. The physical wall is independently sampled above
## the obstruction to confirm the original limit remains enforced.
func drive_boundaries(cam: Camera3D) -> void:
	var net := RoadNetwork.load_default()
	var ground: DemTerrain = raid.zone.terrain
	for spec: Array in [[33,Vector2(-153,-3165),Vector2(-153,-3172),Vector2(0,-1)],
		[36,Vector2(-2568,2798),Vector2(-2568,2808),Vector2(0,1)],
		[29,Vector2(5438,-509),Vector2(5448,-509),Vector2(1,0)]]:
		var line: PackedVector3Array = net.roads[spec[0]].pts
		var nearest := 0
		var distance := INF
		for i in line.size():
			var gap := Vector2(line[i].x,line[i].z).distance_to(spec[1])
			if gap<distance:
				nearest = i
				distance = gap
		var points := PackedVector2Array()
		for p in line.slice(nearest+2,mini(nearest+30,line.size())):
			points.append(Vector2(p.x,p.z))
		points.reverse()
		await drive_connection(cam,points,"departure "+str(spec[0]))
		points.reverse()
		await drive_connection(cam,points,"arrival "+str(spec[0]))
		var edge: Vector2 = spec[2]
		var direction: Vector2 = spec[3]
		var y := ground.height_at(edge.x,edge.y)+12.
		var a := edge-direction*4.
		var b := edge+direction*4.
		var hit := ground.get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(Vector3(a.x,y,a.y),Vector3(b.x,y,b.y),1))
		check(not hit.is_empty() and hit.collider.name=="Boundary",
			"original physical limit "+str(spec[0]))

## Independent historic-street departure across the existing east county
## collector and its new missing link, stopping before the east closure.
func drive_east(cam: Camera3D) -> void:
	var net := RoadNetwork.load_default()
	var points := PackedVector2Array()
	var historic: PackedVector3Array = net.roads[34].pts
	var first := 0
	var distance := INF
	for i in historic.size():
		var gap := Vector2(historic[i].x,historic[i].z).distance_to(Vector2(-2143,300))
		if gap<distance:
			first = i
			distance = gap
	for p in historic.slice(first):
		points.append(Vector2(p.x,p.z))
	for id: int in [40,27,26,39,35,23,43,29]:
		var next: PackedVector3Array = net.roads[id].pts.duplicate()
		if points[-1].distance_to(Vector2(next[-1].x,next[-1].z)) < points[-1].distance_to(Vector2(next[0].x,next[0].z)):
			next.reverse()
		if id==29:
			while next.size()>1 and next[-1].x>5424.:
				next.resize(next.size()-1)
		for p in next.slice(1):
			points.append(Vector2(p.x,p.z))
	await drive_connection(cam,points,"continuous historic core to eastern county")

## The ridge road serves Station 07 and the existing northern limit.
func drive_north(cam: Camera3D) -> void:
	var net := RoadNetwork.load_default()
	var points := PackedVector2Array()
	for pair in district.Data.data.roads[0][1]:
		if pair[1]<=196.:
			points.append(Vector2(pair[0],pair[1]))
	points.reverse()
	for id: int in [41,40,27,26,24,31,16,22,14,33]:
		var next: PackedVector3Array = net.roads[id].pts.duplicate()
		if points[-1].distance_to(Vector2(next[-1].x,next[-1].z)) < points[-1].distance_to(Vector2(next[0].x,next[0].z)):
			next.reverse()
		if id==33:
			while next.size()>1 and next[-1].z< -3150.:
				next.resize(next.size()-1)
		for p in next.slice(1):
			points.append(Vector2(p.x,p.z))
	await drive_connection(cam,points,"continuous East Main to northern county")


func check_market_light(cam: Camera3D) -> void:
	var grade: ZoneGrade = raid.zone.grade
	var site: Node3D = district.city.buildings.main_1801.host
	var kit: RefCounted = district.deane
	var old := cam.global_transform
	for section in ["Deck","Interiors"]:
		var deck: MeshInstance3D = site.get_node(section)
		var tile := false
		for i in deck.mesh.get_surface_count():
			var mat := deck.get_active_material(i)
			if mat.resource_name=="tile":
				tile = mat is ShaderMaterial and mat.shader.resource_path=="res://shaders/cove_sales_floor.gdshader"
		check(tile,"Deane floor in "+section)
	var lenses := 0
	for node: MeshInstance3D in site.find_children("*","MeshInstance3D",true,false):
		if not node.mesh:
			continue
		for i in node.mesh.get_surface_count():
			if node.mesh.surface_get_material(i)==Mats.still("light_warm"):
				var lens := node.get_active_material(i) as ShaderMaterial
				check(lens and lens.get_shader_parameter("emission_energy")==0.,"unpowered lamp face")
				lenses += 1
	check(lenses>0 and Mats.still("light_warm").get_shader_parameter("emission_energy")>0.,"local lamp override")
	var racks := 0
	for node: MultiMeshInstance3D in site.find_children("*","MultiMeshInstance3D",true,false):
		var mesh := node.multimesh.mesh
		for i in mesh.get_surface_count():
			var mat := mesh.surface_get_material(i)
			if mat is ShaderMaterial and mat.shader==preload("res://shaders/cove_shelf.gdshader"):
				check(mat.get_shader_parameter("sheltered")==true,"sheltered enamel")
				racks += node.multimesh.instance_count
	check(racks>0,"stocked shelves after district return")
	check(kit.spill.size()==6 and site.find_children("*","ReflectionProbe",true,false).is_empty(),"one set of openings after stream")
	cam.global_position = site.to_global(Vector3(.65,1.64,-7.8))
	raid.zone.light_for_hour(10.25)
	grade.snap()
	var initial := grade.env.tonemap_exposure
	check(grade._room_mood!="","enclosed sales floor")
	for lamp: Light3D in site.find_children("*","Light3D",true,false):
		if lamp is SpotLight3D and lamp in kit.spill:
			check(lamp.light_energy>0. and lamp.light_bake_mode==Light3D.BAKE_DISABLED,"diffuse window")
		else:
			check(not lamp.visible,"vacant fixture "+str(lamp.name))
	kit.adapt(grade,cam,1./60.)
	check(grade.env.tonemap_exposure>initial and grade.env.tonemap_exposure-initial<.01,"gradual entry")
	for tick in 120:
		kit.adapt(grade,cam,1./60.)
	check(grade.env.tonemap_exposure>initial*1.08,"aisle adaptation")
	raid.zone.light_for_hour(23.)
	grade.snap()
	for lamp in kit.spill:
		check(is_zero_approx(lamp.light_energy),"no daylight after dark")
	cam.global_transform = old
	raid.zone.light_for_hour(10.25)
	grade.snap()
	for tick in 120:
		kit.adapt(grade,cam,1./60.)
	check(is_equal_approx(grade.env.tonemap_exposure,initial),"exposure restored on exit")
