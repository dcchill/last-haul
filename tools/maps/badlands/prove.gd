extends Node
## Real raid integration checks. Run headless with an isolated save slot.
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
	check(z.plan.buildings.size()==12 and z.map_data.pois.size()==14,"district totals")
	check(z.plan.blocks.size()>=140,"occupied street frontages")
	# Fixed count includes locked isolation, field supplies and four couriers.
	var expected := 41
	for plan: Dictionary in z.plan.buildings.values()+z.plan.blocks.values():
		for socket in plan.get("searches",[]):
			if socket.role!="surface":
				expected += 1
	check(z.containers.size()==expected,"interior, secondary and field loot")
	_check_parking(z,space)
	_check_triggers(z,space)
	_check_routes(z,nav)
	check(is_instance_valid(raid.drifters) and raid.drifters.pop.conserved(),"Drifter accounting")
	check(raid.thermal.state.ambient_c>0 and z.conditions.weather=="fog","desert weather")
	check(raid.spawned_vehicles.size()>=3,"found SUVs on terrain")
	for site in z.plan.sites:
		var target := Vector3(site[1],site[2],site[3])
		var path := raid.routes.path(nav,z.player_spawn.origin,target)
		check(not path.is_empty() and path[-1].distance_to(target)<1.0,"connected to "+site[0])
		print("PATH ",site[0]," bends ",path.size()," shortfall ",path[-1].distance_to(target) if path.size() else INF)
	# Unmodified DEM controls, dune crest at (512,896) and carved wash.
	# Cast against the actual collision mesh in the running raid.
	for ref: Vector3 in [Vector3(-1800,1205.9023,1600),Vector3(0,1237.9249,0),
			Vector3(512,1228.365,896),Vector3(1696,1337.0387,1536),Vector3(1304,1361.8439,-1344),
			Vector3(1280,1355.8951-.1852,-1344)]:
		var surface := ref-Vector3.UP*1200.
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(
			surface+Vector3.UP*.5,surface-Vector3.UP*.5,1))
		check(not hit.is_empty() and absf(hit.position.y-surface.y)<.04,"survey control "+str(ref))
		if not hit.is_empty():
			print("CONTROL ",ref," local ",hit.position)
	for dx in [-20,0,20]:
		var start_strip := Vector3(-1416+dx,9.631,-470)
		var end_strip := Vector3(-1416+dx,8.027,1510)
		check(space.intersect_ray(PhysicsRayQueryParameters3D.create(start_strip,end_strip,1)).is_empty(),"clear strip "+str(dx))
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
	var stream = z.land
	var cells := {}
	for ins in z.insertions:
		p.global_transform = Transform3D(Basis(Vector3.UP,deg_to_rad(ins.yaw)),ins.pos+Vector3.UP*.1)
		p.velocity = Vector3.ZERO
		p.reset_physics_interpolation()
		stream.focus(ins.pos)
		await tick(30)
		check(p.is_on_floor(),"floor "+ins.name)
		check(not z.extractions[z.insertions.find(ins)].player_in_zone(p),"start clear of return "+ins.name)
		check(stream.active.size()<stream.blocks.size(),"bounded collision set "+ins.name)
		print("COLLISION ",ins.name," ",stream.active.size()," active cells")
		for cell in stream.active:
			cells[cell] = true
		check(ops.edge_distance(p.position)>0,"return station "+ins.name)
	check(cells.size()>stream.active.size(),"streaming across cells")
	var wade := Vector3(-1512,0,-956)
	var level: float = stream.stream.level_at(wade+Vector3.UP*80.)
	check(is_finite(level),"water beside Freight bridge")
	if is_finite(level):
		wade.y = level-1.44
		check(WaterBody.submersion(get_tree(),wade)>1.,"deep water")
		p.position = wade
		p.velocity = Vector3.ZERO
		await tick(35)
		print("RIVER ",p.position," water ",level," swimming ",p.swimming())
		check(p.swimming(),"controller enters water")
	var hq: Array = z.plan.buildings.command.anchor
	p.position = Vector3(hq[0],z.plan.buildings.command.floor_y+.1,hq[1]+14.)
	p.rotation.y = 0.0
	p._yaw = 0.0
	p.dpm.state.body_yaw = 0.0
	p.velocity = Vector3.ZERO
	p.intent_override = DPMIntent.new()
	p.intent_override.move = Vector2(0,-1)
	await tick(200)
	p.intent_override.move = Vector2.ZERO
	print("FOOT ",p.position)
	check(p.position.z < hq[1]+7. and p.is_on_floor(),"walk under command lintel")
	var car := Vehicle.create("suv_utility")
	raid.add_child(car)
	car.position = Vector3(-1416,8.91,312)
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
		a = spawner._place(raid,"kestrel",Basis.IDENTITY,[Vector3(-620,7.93,613)])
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

func _check_triggers(z: Zone, space: PhysicsDirectSpaceState3D) -> void:
	# Use the actual trigger centre, including offsets on luggage and lids.
	# This catches missing or covered triggers independently of nav reach.
	for box: LootContainer in z.containers:
		var shapes := box.find_children("*","CollisionShape3D",true,false)
		var trigger := shapes.front() as CollisionShape3D if not shapes.is_empty() else null
		if not trigger or not trigger.shape is BoxShape3D:
			check(false,"missing trigger "+box.label)
			continue
		var top := trigger.global_position + Vector3.UP * ((trigger.shape as BoxShape3D).size.y*.5 + .12)
		var pick := space.intersect_ray(PhysicsRayQueryParameters3D.create(
			top,trigger.global_position,1 | (1<<4) | (1<<6)))
		check(not pick.is_empty() and pick.collider.get_meta("interactable",null)==box,
			"trigger above "+box.label+" at "+str(top))
	print("TRIGGERS ",z.containers.size())

func _check_routes(z: Zone, nav: RID) -> void:
	# Check the same region placement limits used by ScavRegions and require
	# a complete path on the live obstacle-cut mesh, including roadside camps.
	var cfg: ScavAIConfig = load("res://data/scav_ai/maps/badlands.tres")
	var farthest := 0.0
	check(not cfg.regions.is_empty(),"authored region list")
	for region: Dictionary in cfg.regions:
		var goal: Vector3 = region.center
		var point := NavigationServer3D.map_get_closest_point(nav,goal)
		var delta := point-goal
		farthest = maxf(farthest,delta.length())
		# Long paths need the raid's full polygon budget. Native defaults
		# suffice for the short patrol legs checked below.
		var route := raid.routes.path(nav,z.player_spawn.origin,point)
		check(Vector2(delta.x,delta.z).length() <= 40.0 and absf(delta.y) <= 12.0
			and not route.is_empty() and route[-1].distance_to(point) < 1.0,
			"unreachable region "+region.name+" at "+str(goal))
	var legs := 0
	for spawn: Dictionary in z.enemy_spawns:
		var from: Vector3 = spawn.pos
		for end: Vector3 in spawn.patrol:
			var leg := NavigationServer3D.map_get_path(nav,from,end,true)
			check(not leg.is_empty() and leg[0].distance_to(from)<4 and leg[-1].distance_to(end)<4,
				"patrol "+spawn.area+" "+str(from)+" to "+str(end))
			from = end
			legs += 1
	print("REGIONS ",cfg.regions.size()," max snap ",farthest," PATROL legs ",legs)
	if raid.scav_director and raid.scav_director.graph:
		var graph := raid.scav_director.graph
		check(graph.issues.is_empty() and not graph.links.is_empty(),"native scav graph")
		print("SCAV ",graph.regions.size()," regions ",graph.links.size()," links ",graph.issues)
	else:
		print("SCAV native simulation unavailable")

func _check_parking(z: Zone,space: PhysicsDirectSpaceState3D) -> void:
	var parking = z.land.parking
	print("PARKING ",parking.drives.size()," driveways")
	check(parking.drives.size()>=60,"residential street access")
	for strip: PackedVector3Array in parking.drives:
		check(strip[2].distance_to(strip[5])>=3.1,"usable driveway mouth")
		var centre := (strip[1]+strip[4])*.5
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(
			centre+Vector3.UP*.025,centre-Vector3.UP*.025,1))
		check(not hit.is_empty(),"driveway collision at "+str(centre))
	# Follow both clear stair axes from the porch to the street. A change
	# greater than 18 cm over 25 cm catches a gap, curb or buried shoulder.
	for key in ["block_242","block_243"]:
		var info: Dictionary = z.plan.blocks[key]
		var origin := Vector3(info.anchor[0],info.floor_y,info.anchor[1])
		var forward := Vector3.BACK.rotated(Vector3.UP,deg_to_rad(info.yaw))
		var last := origin.y
		for i in 64:
			var at: Vector3 = origin+forward*(info.d*.5+2.5+i*.25)
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(
				at+Vector3.UP*.4,at-Vector3.UP*4,1))
			check(not hit.is_empty() and absf(hit.position.y-last)<.18,key+" access "+str(i))
			if not hit.is_empty():
				last = hit.position.y
		check(absf(last-14.45)<.3,key+" meets Intake Road")
