extends Node
## Real raid integration checks. Run headless with an isolated save slot.
const Stores := preload("res://scripts/world/badlands/stores.gd")
var raid: Raid
var errors := 0
var checks := 0

func _ready() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		printerr("FAIL ",message)
		errors += 1

func tick(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _run() -> void:
	Profile.save_path = "user://badlands_traversal_test.json"
	Profile.new_profile()
	raid = Raid.new()
	raid.headless_test = true
	var c := Raid.roll_conditions(1,[],"badlands")
	c.merge({"insertion":"ellis_apron","aircraft":true,"vehicles":true,"weather":"fog"},true)
	raid.setup(c)
	add_child(raid)
	var start := Time.get_ticks_msec()
	while not raid.started and Time.get_ticks_msec()-start<90000:
		await get_tree().process_frame
	if not raid.started:
		get_tree().quit(2)
		return
	await tick(32)
	var z = raid.zone
	var p := raid.player
	var nav := raid.get_world_3d().navigation_map
	var space := raid.get_world_3d().direct_space_state
	print("READY ",raid.nav_polygon_count()," polygons / ",z.containers.size()," containers / ",raid.spawned_vehicles.size()," SUVs")
	check(z.plan.units.size()==124 and z.plan.rooms.size()==124 and z.map_data.pois.size()==14,"district totals")
	check(WaterBody.submersion(get_tree(),Vector3(802,63.8,230))>0.45,"physical treatment lagoon")
	check(z.containers.size()>=158,"interior, secondary and field loot")
	check(is_instance_valid(raid.drifters) and raid.drifters.pop.conserved(),"Drifter accounting")
	check(raid.thermal.state.ambient_c>0 and z.conditions.weather=="fog","desert weather")
	check(raid.spawned_vehicles.size()>=3,"found SUVs on terrain")
	for site in z.plan.sites:
		var target := Vector3(site[1],site[2],site[3])
		var path := raid.routes.path(nav,z.player_spawn.origin,target)
		check(not path.is_empty() and path[-1].distance_to(target)<1.0,"connected to "+site[0])
		print("PATH ",site[0]," bends ",path.size()," shortfall ",path[-1].distance_to(target) if path.size() else INF)
	var walked := 0
	var stores := 0
	var visited := {}
	for row in z.plan.units:
		if not row[9]:
			continue
		var pos := Vector3(row[2],row[3],row[4])
		var offset := Vector3.BACK.rotated(Vector3.UP,-deg_to_rad(row[8]))*(float(row[6])*.5+1.7)
		var q := PhysicsRayQueryParameters3D.create(pos+Vector3.UP+offset,pos+Vector3.UP-offset,1)
		check(space.intersect_ray(q).is_empty(),"clear doors "+row[1]+" at "+str(pos))
		var path := NavigationServer3D.map_get_path(nav,pos+offset,pos-offset,true)
		check(not path.is_empty() and path[-1].distance_to(pos-offset)<1.5,"cross shell "+row[1]+" at "+str(pos))
		var room: Dictionary = z.plan.rooms[walked]
		check(z.get_node("Districts").has_node(room.id+" "+row[1]) and not room.fittings.is_empty(),"furnished "+room.id)
		var stock := [room.stores]
		if not visited.has(row[0]):
			stock.append(room.courier)
			visited[row[0]] = true
		for slot in stock.size():
			var at: Array = stock[slot]
			var rise := Stores.height(room,row[1]) if slot==0 else 0.0
			var goal := pos+Vector3(at[0],.04+rise,at[1]).rotated(Vector3.UP,-deg_to_rad(row[8]))
			var found := false
			for box: LootContainer in z.containers:
				if goal.distance_to(box.global_position)<.01:
					found = true
					if rise>0.0:
						# Sample a slat outside the widest crate foot. Check
						# the lid with the same interaction layer as Player.
						var foot := goal+Vector3(.745,0,0).rotated(Vector3.UP,deg_to_rad(at[2]-row[8]))
						var support := space.intersect_ray(PhysicsRayQueryParameters3D.create(
							foot+Vector3.UP*.08,foot+Vector3.DOWN*.1,1))
						check(not support.is_empty() and absf(support.position.y-goal.y)<.01,"supported stock "+room.id)
						var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(
							goal+Vector3.UP*1.25,goal,1|(1<<4)|(1<<6)))
						check(not hit.is_empty() and hit.collider.get_meta("interactable",null)==box,"search trigger "+room.id)
					break
			check(found,"stocked "+room.id+" at "+str(goal))
			var route := NavigationServer3D.map_get_path(nav,pos+offset,goal,true)
			var miss := INF if route.is_empty() else route[-1].distance_to(goal)
			check(miss<p.interaction_range,"path to "+room.id+" at "+str(goal)+" short by "+str(miss))
			stores += 1
		walked += 1
	print("DOORS ",walked," STORES ",stores)
	for stop in z.plan.stops:
		var p_stop := Vector3(stop[1],stop[2],stop[3])
		var route := raid.routes.path(nav,z.player_spawn.origin,p_stop)
		check(not route.is_empty() and route[-1].distance_to(p_stop)<p.interaction_range,"roadside stop "+stop[0])
		var found := false
		for box: LootContainer in z.containers:
			if box.label==stop[0] and box.global_position.distance_to(p_stop)<.1:
				found = true
				break
		check(found,"searchable supplies at "+stop[0])
	var svc := preload("res://scripts/field_os/service.gd").new()
	svc.setup(p,raid,null)
	check(svc.positioning() and svc.zone_id=="badlands","FIELD OS positioning")
	var limit = z.play_limit
	var ops := AircraftOps.of(raid)
	var edge: Vector2 = (z.boundary[8]+z.boundary[9])*.5
	var at := Vector3(edge.x,150,edge.y+9)
	check(limit.distance(at)<12 and limit.distance(at)>0,"irregular northern edge")
	p.position = at
	check(not svc.positioning() and svc.gain()==0,"FIELD OS lockout")
	check(absf(ops.edge_distance(at)-limit.distance(at))<.01,"air extraction and foot use same line")
	for mode in ["foot","drive","air"]:
		check(not limit.restrict(p,mode).is_empty(),"warning "+mode)
	p.position = z.player_spawn.origin
	limit.restrict(p,"foot")
	p.position = at+Vector3.FORWARD*150
	await tick(3)
	check(p.position.distance_to(z.player_spawn.origin)<2 and svc.positioning(),"recover skipped collision and restore signal")
	var stream = z.get_node("Understorey")
	for ins in z.insertions:
		p.global_transform = Transform3D(Basis(Vector3.UP,deg_to_rad(ins.yaw)),ins.pos+Vector3.UP*.1)
		p.velocity = Vector3.ZERO
		p.reset_physics_interpolation()
		stream.focus(ins.pos)
		await tick(30)
		check(p.is_on_floor(),"floor "+ins.name)
		check(not z.extractions[z.insertions.find(ins)].player_in_zone(p),"start clear of return "+ins.name)
		check(not stream.resident.is_empty() and stream.resident.size()<40,"bounded resident set "+ins.name)
		check(ops.edge_distance(p.position)>0,"return station "+ins.name)
	print("STREAM ",stream.loaded," loads ",stream.evicted," evictions ",stream.resident.size()," resident")
	check(stream.evicted>0 and stream.loaded>stream.resident.size(),"streaming across cells")
	p.position = Vector3(-2350,66.29,-511)
	p.rotation.y = 0.0
	p._yaw = 0.0
	p.dpm.state.body_yaw = 0.0
	p.velocity = Vector3.ZERO
	p.intent_override = DPMIntent.new()
	p.intent_override.move = Vector2(0,-1)
	await tick(200)
	p.intent_override.move = Vector2.ZERO
	print("FOOT ",p.position)
	check(p.position.z < -518 and p.is_on_floor(),"walk under command lintel")
	var car := Vehicle.create("suv_utility")
	raid.add_child(car)
	car.position = Vector3(-270,64.2,-471)
	car.rotation.y = PI
	car.input = VehicleInput.new()
	car.drive.engine_running = true
	await tick(60)
	var from := car.position
	car.input.throttle = 1.0
	await tick(245)
	print("DRIVE ",from," to ",car.position," km/h ",car.speed_kmh())
	check(car.position.z-from.z>18 and absf(car.position.y-from.y)<4,"SUV under engine power")
	limit.restrict(car,"drive")
	car.position = at+Vector3.FORWARD*300
	limit.restrict(car,"drive")
	check(limit.distance(car.position)>0 and car.linear_velocity.length()<.01,"recover vehicle")
	car.input.throttle = 0.0
	car.freeze = true
	var spawner := preload("res://scripts/aircraft/aircraft_spawner.gd")
	var a: Aircraft
	for child in raid.get_children():
		if child is Aircraft:
			a = child
	if not a:
		a = spawner._place(raid,"kestrel",Basis.IDENTITY,[Vector3(-2201,66.19,-391)])
	check(is_instance_valid(a),"helipad clearance")
	if a:
		a.state.fuel_l = 65
		a.refresh()
		await tick(55)
		var y := a.position.y
		a.pilot_input = AircraftInput.new()
		a.pilot_input.stability = true
		a.flight.engine_on = true
		a.flight.rpm = 1.0
		a.state.force_lifecycle(AircraftState.READY)
		a.flight.sync_targets()
		a.wake()
		a.pilot_input.collective = 1
		a.pilot_input.climb = 1
		await tick(235)
		print("LIFT ",a.position," rise ",a.position.y-y)
		check(a.position.y-y>4,"powered lift")
		limit.restrict(a,"air")
		a.position = at+Vector3.FORWARD*250
		limit.restrict(a,"air")
		check(limit.distance(a.position)>10 and a.linear_velocity.is_zero_approx(),"recover aircraft")
	var station: ExtractionPoint = z.extractions[0]
	car.global_transform = Transform3D(Basis.IDENTITY,station.zone_pos()+Vector3.UP*.1)
	car.state.fuel_l = 20.0
	car.freeze = false
	car.linear_velocity = Vector3.ZERO
	p.board(car)
	await tick(20)
	check(p.vehicle==car and station.departing_vehicle(p)==car,"SUV departure allowed")
	station._process(station.countdown+.2)
	check(raid.finished and raid.extracted_vehicle==car,"driver and SUV extract together")
	print("RESULT ",checks," checks, ",errors," failures")
	raid.free()
	get_tree().quit(1 if errors else 0)
