extends Node
const Parlors := preload("res://tools/maps/whiteout/parlor_survey.gd")
const Elevations := preload("res://tools/maps/whiteout/elevations.gd")
const Shift := preload("res://scripts/world/whiteout/shift_props.gd")
const Layouts := preload("res://tools/maps/whiteout/layouts.gd")
## Fixed survey views. Optional arguments after the output folder are low, fog,
## dusk, night, plain and live. With --headless, verify the physics surface.
const VIEWS := {
	"valley":[312,256,1.68,0,94,184],
	"approach":[37,205,1.68,0,95,185],
	"nave":[13,184,1.78,-8,94,164],
	"gallery":[-1,201.8,8.76,0,90,182],
	"staff":[305,97,1.65,269,18,99],
	"array":[-375,22,1.68,-347,224,2],
	"cooling":[48,182,1.68,14,92,171],
	"bridge":[-57,-221,1.68,-70,157,-224],
	"plant":[12,178,1.85,-6,94,178],
	"ridge_office":[-211,-302,1.65,-242,200,-318],
	"near":[22,184,1.65,0,90,185],
	"ice":[457,-118,1.65,200,56,-180],
	"cable":[18,359,1.68,-10,110,336],
	"highstation":[-7,386,1.67,-10,107,340],
	"heat":[37,194,1.65,18,93,181],
	"freight":[227,234,1.66,258,18,256],
	"hydro":[383,-193,1.65,423,12,-245],
	"ridge":[-180,-296,1.68,330,24,80],
	"north":[170,-539,1.68,321,100,-920],
	"west":[-522,29,1.68,-930,240,64],
	"south":[196,535,1.68,230,38,880],
	"east":[535,-345,1.68,976,18,-375],
}
var failures := 0
var zone
var folder: String
var args: PackedStringArray

func _ready() -> void:
	call_deferred("review")

func review() -> void:
	args = OS.get_cmdline_user_args()
	folder = args[0]
	DirAccess.make_dir_recursive_absolute(folder)
	Profile.save_path = "user://whiteout_review.json"
	Profile.new_profile()
	if args.has("rounds") or args.has("endurance"):
		if args.has("endurance") and not args.has("native"):
			Engine.physics_ticks_per_second = 10
		failures = await preload("res://tools/maps/whiteout/rounds.gd").new().run(self,args.has("endurance"))
		get_tree().quit(1 if failures else 0)
		return
	var headless := DisplayServer.get_name() == "headless"
	if args.has("measures"):
		for kind in ["desk","chair","conference_table","dining_table","computer_workstation","lab_bench","patient_monitor","television","sample_rack","workbench","shelf_metal","bench","rack_pallet","medical_case","pharma_fridge","pressure_vessel","control_console","research_case","reception_desk","hospital_bed","privacy_curtain"]:
			print(kind," ",Props.entry(kind).mesh.get_aabb())
		get_tree().quit()
		return
	if not headless:
		get_window().mode = Window.MODE_WINDOWED
		get_window().position = Vector2i(-5000,-5000)
		var preset := "Low" if args.has("low") else ("Medium" if args.has("medium") else "High")
		Game.settings.merge(Graphics.PRESETS[preset],true)
		print("PRESET ",preset," scale ",Graphics.PRESETS[preset].render_scale," ",args)
		Game.settings.merge({"post_fx":not args.has("plain"),"psx":false,"blocky_upscale":false,"upscaler":0,"grain":0.0,"dither":0.0,"scanlines":0.0,"sharpen":0.0},true)
		Graphics.apply(get_tree())
		ScreenFx.apply()
		Engine.max_fps = 0
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var roll := 13
	for arg in args:
		if arg.begins_with("roll="):
			roll = arg.trim_prefix("roll=").to_int()
	var cond := Raid.roll_conditions(roll, [], "whiteout")
	if args.has("wet_sites"):
		if args.has("emergency"):
			for candidate in range(1,220):
				cond = Raid.roll_conditions(candidate, [], "whiteout")
				if cond.profile=="emergency":
					break
			check(cond.profile=="emergency","No emergency raid")
		print("SITE RAID ",cond.raid_no," seed ",cond.seed," profile ",cond.profile," disabled ",cond.facility.disabled)
	if args.has("haul"):
		cond.insertion = "freight_verge"
	if args.has("weather"):
		cond["climate_forced"] = true
	else:
		# The tablet HUD expects a named climate whenever this key exists.
		cond.erase("climate")
		cond.merge({"time":"day","weather":"fog" if args.has("fog") else "clear"}, true)
	if args.has("lift") or args.has("dynamic"):
		cond.facility.lift = true
	if args.has("cab"):
		cond.facility.lift = not args.has("outage")
	var start := Time.get_ticks_msec()
	if args.has("live"):
		cond["whiteout_clear"] = not args.has("populated")
		var raid := Raid.new()
		print("ENTRY ",cond.insertion)
		raid.setup(cond)
		raid.headless_test = true
		add_child(raid)
		while not raid.started and Time.get_ticks_msec()-start < 240000:
			await get_tree().process_frame
		if not raid.started:
			push_error("Whiteout failed to start")
			get_tree().quit(2)
			return
		zone = raid.zone
		print("RAID ready ms ",Time.get_ticks_msec()-start)
		print("NAV ms ", raid.nav_ms, " polygons ",raid.nav_polygon_count())
		var map := raid.get_world_3d().navigation_map
		var synced := 0
		var wait := Time.get_ticks_msec()
		while Time.get_ticks_msec() - wait < 20000:
			synced = 0
			for reg in raid.nav_regions:
				if NavigationServer3D.region_get_iteration_id(reg.get_rid()) > 0:
					synced += 1
			if synced == raid.nav_regions.size():
				break
			await get_tree().physics_frame
		for k in 30:
			await get_tree().physics_frame
		print("SYNCED ",synced, " in ",Time.get_ticks_msec()-wait," ms, map iteration ",NavigationServer3D.map_get_iteration_id(map))
		var empty := 0
		for reg in raid.nav_regions:
			if reg.navigation_mesh.get_polygon_count() == 0:
				empty += 1
		check(empty == 0, "%d empty navigation tiles" % empty)
		if args.has("populated"):
			await _roster(raid)
		print("EMPTY ",empty)
		for ins in zone.insertions:
			var closest := NavigationServer3D.map_get_closest_point(map,ins.pos)
			print("PROBE ", ins.id, " offset ", closest-ins.pos)
			if closest.distance_to(ins.pos) >= 1.0:
				for reg in raid.nav_regions:
					var aabb: AABB = reg.navigation_mesh.filter_baking_aabb
					if not aabb.has_point(ins.pos):
						continue
					var nearest := 1000.0
					for vert in reg.navigation_mesh.vertices:
						nearest = minf(nearest,vert.distance_to(ins.pos))
					print("TILE ",aabb," count ",reg.navigation_mesh.get_polygon_count()," nearest vertex ",nearest," bounds ",NavigationServer3D.region_get_bounds(reg.get_rid()))
				check(false, "Insertion off the navigation mesh "+ins.id)
		if args.has("commission"):
			failures += await preload("res://tools/maps/whiteout/commission.gd").new().run(raid)
		if args.has("lift"):
			await ride(raid)
		if args.has("shafts"):
			failures += preload("res://tools/maps/whiteout/traverse.gd").new().shafts(raid)
		if args.has("room_walk"):
			failures += await preload("res://tools/maps/whiteout/traverse.gd").new().rooms(raid)
		if args.has("wet_walk"):
			failures += await preload("res://tools/maps/whiteout/traverse.gd").new().rooms(raid,true)
		if args.has("walk"):
			failures += await preload("res://tools/maps/whiteout/traverse.gd").new().walk(raid)
		if args.has("hydro_stairs"):
			failures += await preload("res://tools/maps/whiteout/traverse.gd").new().hydro_stairs(raid)
		if args.has("maintenance"):
			failures += await preload("res://tools/maps/whiteout/traverse.gd").new().maintenance(raid)
		if args.has("routes"):
			failures += preload("res://tools/maps/whiteout/traverse.gd").new().navigate(raid)
			_check_tile_routes(raid,map)
		if args.has("edge"):
			failures += await preload("res://tools/maps/whiteout/traverse.gd").new().perimeter(raid)
		if args.has("surface"):
			failures += preload("res://tools/maps/whiteout/traverse.gd").new().surface(raid)
		if args.has("footways"):
			failures += await preload("res://tools/maps/whiteout/traverse.gd").new().footways(raid)
		if args.has("haul"):
			failures += await preload("res://tools/maps/whiteout/traverse.gd").new().haul(raid)
		if args.has("search_all") and headless:
			failures += Layouts.new().search_all(raid)
		if args.has("tablet") and not headless:
			await _tablet(raid)
		if args.has("dynamic") and not headless:
			await _journey(raid)
	else:
		zone = Raid.make_zone("whiteout")
		add_child(zone)
		var rng := RandomNumberGenerator.new()
		rng.seed = cond.seed
		zone.build(rng,cond)
	print("LOAD ms ",Time.get_ticks_msec()-start," window ",get_window().size)
	for i in 3:
		await get_tree().physics_frame
	verify_ground()
	if headless and args.has("props"):
		_prop_cameras()
	if headless and args.has("parlors"):
		Parlors.new().compose(self)
	if args.has("access"):
		failures += preload("res://tools/maps/whiteout/access.gd").new().run(zone)
	if args.has("layouts"):
		failures += Layouts.new().audit(zone,args.has("live"))
	if not headless and not args.has("tablet") and not args.has("dynamic"):
		if args.has("series") or args.has("wet_light"):
			var options := args.duplicate()
			var base := folder
			var modes := ["day","dusk","night"] if args.has("wet_light") else ["day","inside","dusk","night","heavy","storm"]
			for mode in modes:
				args = options.duplicate()
				args.append(mode)
				if mode=="dusk":
					args.append("quick")
				folder = base.path_join(mode)
				DirAccess.make_dir_recursive_absolute(folder)
				print("MODE ",mode)
				await photograph()
		else:
			await photograph()
	await get_tree().process_frame
	get_tree().quit(1 if failures else 0)

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func _check_tile_routes(raid: Raid, map: RID) -> void:
	# Exercise the queries the actors use, including seams, stacked floors
	# and a detour via the stairs. Compare snap distance in case of ties.
	check(raid.routes._current(map),"Stale or missing tile index")
	var points := [Vector3(0,88.12,184),Vector3(0,72.12,184),
		Vector3(0,64.12,184),Vector3(0,56.12,184),Vector3(-39,56.12,138)]
	for p: Vector3 in points:
		for x: float in [-.15,0,.15]:
			var probe := p+Vector3(x,.42,0)
			var full := NavigationServer3D.map_get_closest_point(map,probe)
			var local := raid.routes.closest(map,probe)
			check(absf(probe.distance_to(full)-probe.distance_to(local))<.01,"Tile snap mismatch at "+str(probe))
	for i in range(1,points.size()):
		var path := raid.routes.path(map,points[i-1],points[i])
		check(not path.is_empty() and path[0].distance_to(points[i-1])<1.0 and path[-1].distance_to(points[i])<1.0,
			"Indexed route missed "+str(points[i]))
	print("TILES 15 snaps and 4 actor routes, cumulative failures ",failures)

func _tablet(raid: Raid) -> void:
	# Install the normal tablet after insertion so the off-screen preview
	# does not start by grabbing the desktop mouse.
	raid.hud = load("res://scripts/ui/hud.gd").new()
	raid.hud.raid = raid
	raid.add_child(raid.hud)
	var device = load("res://scripts/ui/inventory_screen.gd").new()
	device.mode = "raid"
	raid.inventory_ui = device
	raid.add_child(device)
	var player := raid.player
	player.input_enabled = true
	player.intent_override = DPMIntent.new()
	var port
	for node in get_tree().get_nodes_in_group("field_stations"):
		if node.station_id=="Borealis/D01":
			port=node
	if not port:
		check(false,"Station missing")
		return
	player.global_position = zone.get_node("D01").to_global(Vector3(-25,.04,6.91))
	player.rotation.y = PI*.5
	player.velocity = Vector3.ZERO
	zone.update_visited(player.global_position)
	zone.get_node("D01/Directory").interact(player)
	for i in 14:
		await get_tree().physics_frame
	check(port.connect_cable(player),"Cable did not reach")
	device.svc.scan()
	if not device.open("Network"):
		check(false,"Open failed")
		return
	device.shell.page.choose("camera","Gallery")
	for j in 62:
		await RenderingServer.frame_post_draw
	var panel = device.shell.page
	if not panel.feed:
		check(false,"No active feed")
		return
	var res: Vector2i = panel.feed.size
	print("GALLERY ",res)
	check(res.y<=160 and res.x<=360,"Unbounded camera size")
	var rid := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid,true)
	await measure("camera",rid)
	_save_view("tablet")
	check(panel.feed.get_texture().get_image().save_jpg(folder.path_join("gallery.jpg"),.94)==OK,"Feed readback failed")
	if "Plan reader" not in device.svc.data.software:
		device.svc.data.software.append("Plan reader")
	device.shell.activate("Navigation")
	for j in 18:
		await RenderingServer.frame_post_draw
	_save_view("chart")
	device.map_screen.floor_select("wo/D01/1")
	for j in 18:
		await RenderingServer.frame_post_draw
	_save_view("plan")
	device.abort()
	print("TABLET failures ",failures)

func _save_view(id: String) -> void:
	check(get_viewport().get_texture().get_image().save_jpg(folder.path_join(id+".jpg"),.96)==OK,"No view "+id)

func _roster(raid: Raid) -> void:
	var freight: Scavenger
	var escort: Scavenger
	var active := 0
	var waking := 0
	var samples := {}
	for person: Scavenger in raid.scavengers:
		if person.has_meta("faction"):
			escort = person
		else:
			freight = person
		if person.is_physics_processing():
			active += 1
	for actor: Infected in raid.infected:
		if not actor.sleeping:
			waking += 1
		var level := "B2" if absf(actor.home.y-64.12)<.4 else "Other"
		samples[level] = samples.get(level,0)+1
	var humans := raid.scavengers.size()
	if raid.scav_director:
		var director := raid.scav_director
		humans = director.inventories.size()+int(zone.observatory.outcome=="active")
		var factions := {}
		for id in director.inventories:
			factions[director.sim.faction_of(id)] = true
		check(factions.has("scavenger") and factions.has("mercenary") and director.factions_hostile("scavenger","mercenary")==1,"No competing crews")
	else:
		check(freight!=null and escort!=null and raid.are_hostile(freight,escort),"No competing crews")
	check(samples.get("B2",0)>=15 and zone.population.sleepers.size()>1,"Missing research encounter groups")
	check(raid.spawned_vehicles.is_empty(),"Vehicle present")
	print("ROSTER humans ",humans," active ",active," infected ",samples," awake ",waking," cold variants ",zone.population.sleepers.size())
	for frame in 180:
		await get_tree().physics_frame
	print("ROSTER failures ",failures)
	var commander = zone.observatory.boss
	if is_instance_valid(commander):
		print("B03 elapsed ",raid.elapsed," scans ",commander.senses.scans," sight rays ",commander.senses.queries,
			" paths ",commander.route.queries," query us ",commander.route.query_usec," action ",commander.action)

func ride(raid: Raid) -> void:
	var cabin: AnimatableBody3D = zone.lift.car
	var p := raid.player
	p.intent_override = DPMIntent.new()
	p.global_position = cabin.global_position+Vector3.UP*.03
	for frame in 8:
		await get_tree().physics_frame
	for idx in [1,2,3,0]:
		check(zone.lift.request(idx,p),"Lift call refused")
		var error := 0.0
		for i in 1300:
			await get_tree().physics_frame
			error = maxf(error,absf(cabin.global_position.y-p.global_position.y))
			if zone.lift.phase==0:
				break
		print("RIDE ",idx," at ",p.global_position," maximum separation ",error)
		check(zone.lift.current==idx and zone.lift.phase==0 and error<.12 and zone.lift.in_car(p.global_position),"Lost contact with moving lift")
		if error>.5:
			break
	p.global_position = Vector3(8,88.14,186)
	await get_tree().physics_frame
	check(not zone.lift.request(1,p),"Gate closed on passenger at sill")

func _journey(raid: Raid) -> void:
	var p := raid.player
	p.intent_override = DPMIntent.new()
	p.condition.god_mode = true
	var rid := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid,true)
	p.camera.current = true
	p._yaw = 0.0
	p.global_position = zone.lift.car.global_position + Vector3.UP*.03
	p.velocity = Vector3.ZERO
	for frame in 64:
		await RenderingServer.frame_post_draw
	var times := []
	var worst_delta := 0.0
	var peak_ms := 0.0
	var peak_y := 0.0
	var peak_at := 0.0
	var missed := 0
	var last := Time.get_ticks_usec()
	var started := last
	var surface_visible: bool = zone.terrain.visible
	var landing = zone.get_node("B3-07")
	var prepared: Node3D = landing.scenery
	check(zone.lift.request(3,p),"No departure from D01")
	print("REQUEST ms ",(Time.get_ticks_usec()-last)*.001," surface ",zone.terrain.visible)
	check(surface_visible and zone.terrain.visible,"Destination replaced the departure view")
	check(prepared!=null and not landing.visible,"B3 must be ready but hidden at D01")
	_check_lift_signs("TO   B3",3,"light_amber")
	# A fast GPU can render thousands of frames during the 17-second ride.
	while Time.get_ticks_usec()-started < 45000000:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		var ms := (now-last)*.001
		times.append(ms)
		if ms > 1000.0/60.0:
			missed += 1
		if ms > peak_ms:
			peak_ms = ms
			peak_at = (now-started)*.000001
			peak_y = zone.lift.car.global_position.y
		last = now
		worst_delta = maxf(worst_delta,absf(zone.lift.car.global_position.y-p.global_position.y))
		if zone.lift.phase==0:
			break
	times.sort()
	var count := times.size()
	print("DESCENT frames ",count," mean ",times.reduce(func(a,b):return a+b,0.0)/count," p95 ",times[int(count*.95)]," p99 ",times[int(count*.99)]," worst ",times.back()," drift ",worst_delta)
	print("PEAK second ",peak_at," car height ",peak_y," missed 60 Hz ",missed," of ",count)
	check(worst_delta<.14 and zone.lift.current==3 and zone.lift.phase==0,"Missed B3")
	check(is_instance_valid(prepared) and landing.scenery==prepared and landing.visible and landing.fittings.visible,
		"Landing rebuilt or missing at arrival")
	_check_lift_signs("CAR   B3",3,"light_green")
	check(zone.lift.shutters[zone.lift.gates[0]].visible_instance_count>0,"D01 shutter did not close")
	check(zone.lift.shutters[zone.lift.gates[3]].visible_instance_count==0,"B3 shutter did not retract")
	_save_view("arrival")
	# A discontinuous load at the populated research junction exercises
	# the cold cache separately from continuous descent and steady play.
	p.global_position = Vector3(0,64.14,184)
	p.velocity = Vector3.ZERO
	await measure("transfer",rid)
	_save_view("junction")
	var count_ai := 0
	for actor in raid.infected:
		if is_instance_valid(actor) and not actor.sleeping and actor.state!=Infected.S.DEAD:
			count_ai += 1
	print("ACTIVE ",count_ai," infected at the B2 junction, player ",p.global_position)
	check(count_ai>1,"No nearby AI")
	await measure("populated",rid)
	print("DYNAMIC failures ",failures)

func _check_lift_signs(status: String, floor_id: int, light: String) -> void:
	check(zone.lift.indicators.size()==4 and zone.lift.rings.size()==8,"Incomplete lift controls")
	for label in zone.lift.indicators:
		check(label.text==status,"Incorrect lift status")
	for ring in zone.lift.rings:
		var active: bool = floor_id<0 or ring.get_parent().floor_id==floor_id
		check(ring.material_override==Mats.still(light if active else "rubber"),"Incorrect lift lamp")

func verify_ground() -> void:
	var space := zone.get_world_3d().direct_space_state as PhysicsDirectSpaceState3D
	check(zone.bounds == Rect2(-600,-600,1200,1200), "Incorrect deployment bounds")
	check(zone.insertions.size()==20,"Incorrect number of perimeter locations")
	var points: Array[Vector2] = []
	for ins in zone.insertions:
		points.append(Vector2(ins.pos.x, ins.pos.z))
		var spawn := PhysicsRayQueryParameters3D.create(ins.pos+Vector3.UP*2,ins.pos-Vector3.UP*.1,1)
		var floor_hit := space.intersect_ray(spawn)
		check(not floor_hit.is_empty() and floor_hit.position.distance_to(ins.pos)<.04,"Blocked insertion "+ins.id)
	for x in range(-599,600,41):
		for z in range(-599,600,39):
			points.append(Vector2(x+0.17,z+0.61))
	for i in range(-480,481,120):
		for margin in [-0.03,0.0,0.03]:
			points.append(Vector2(i+margin,131.7))
			points.append(Vector2(-247.9,i+margin))
	var cover_hits := 0
	for pos in points:
		var p: Vector3 = zone.terrain.ground(pos)
		var ray := PhysicsRayQueryParameters3D.create(p+Vector3.UP*0.15,p-Vector3.UP*0.15,1)
		var hit := space.intersect_ray(ray)
		var skip: Array[RID] = []
		while not hit.is_empty() and hit.collider.get_parent() != zone.terrain:
			skip.append(hit.rid)
			ray.exclude = skip
			cover_hits += 1
			hit = space.intersect_ray(ray)
		check(not hit.is_empty() and absf(hit.position.y-p.y)<0.04, "Surface mismatch at %s" % p)
	for k in range(-600,601,4):
		for pos in [Vector2(600.3,k),Vector2(-600.3,k),Vector2(k,-600.3),Vector2(k,600.3)]:
			var ray := PhysicsRayQueryParameters3D.create(Vector3(pos.x,1200,pos.y),Vector3(pos.x,-300,pos.y),1)
			check(space.intersect_ray(ray).is_empty(),"Backdrop collision at %s" % pos)
	check(absf(zone.terrain.height_at(420,-90)-7.0)<.01,"Ice mismatch")
	print("SURVEY ",points.size()," surface probes, ",cover_hits," overlying hits, 1204 scenery probes, failures ",failures)

func photograph() -> void:
	zone.get_node("DayCycle").set_process(false)
	zone.light_for_hour(22.0 if args.has("night") else (18.6 if args.has("dusk") else 10.0))
	var cam := Camera3D.new()
	add_child(cam)
	cam.current = true
	cam.fov = 65.0
	cam.far = 13000
	if args.has("flashlight") and args.has("live"):
		var beam: SpotLight3D = zone.get_parent().player.flashlight.duplicate()
		cam.add_child(beam)
		beam.visible = true
	var rid := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid,true)
	var views := VIEWS.duplicate()
	if args.has("footways"):
		views = {
			"garage":[44,48,1.68,8,105,46],
			"treads":[35,46,1.64,22,101,46],
			"terminal":[35,317,1.68,2,97,322],
			"laboratory":[-90.5,-267,1.68,-130,160,-268],
			"distribution":[-57,112,1.68,-102,117,112],
			"switchback":[136,82,1.68,64,78,82],
			"staff_path":[305,98,1.68,278,13,97],
			"exchange":[36,185,1.68,17,89,184],
			"garage_sill":[11,46,1.68,5,108,46],
			"turn":[149,82,1.68,135,51,72],
			"traverse":[129,41,1.68,120,63,14],
			"coolers":[36,178,1.68,58,87,190],
			"control_steps":[-10,222,1.68,-32,94,222],
			"executive":[-198,-367,1.68,-210,194,-322],
			"substation":[325,-186,1.68,316,22,-223],
			"shelter":[215,64,1.68,218,19,80],
		}
	if args.has("tracks"):
		await tracks(cam)
	if args.has("inside"):
		views = {"D01":[18.9,89.76,184,0,93,180],"B1":[0,73.76,184,-9,73,187],"B2":[0,65.76,184,0,66,137],
			"B3":[-39,57.76,149,-33,57,149],"gamma":[-49,57.76,124,-53,57.6,115.8],"thermal":[1,89.8,184,9,91,174],"landing":[-8,77.76,185,-9,74,189]}
		views["desk"] = [7.06,89.76,209,5.5,89.3,209]
		var unit = zone.security["D01"].units[1]
		print("SD4 ",unit.global_position," station ",unit.anchor)
		check(unit.position.y>7.1,"Grounded drone")
		views["sd4"] = [-2.39,95.53,185.39,0,96.05,184]
		views["transfer"] = [4.28,65.76,181.22,4,65.24,179.32]
	if args.has("rooms"):
		views = Parlors.new().compose(self) if args.has("parlors") else _room_cameras()
	if args.has("layouts"):
		var shots := Layouts.INTERIORS if args.has("interiors") else Layouts.SHOTS
		views = Layouts.views(zone,shots)
		check(views.size()==shots.size(),"Missing room layout view")
	if args.has("cast"):
		views = _cast_cameras()
	if args.has("hydro_stairs"):
		views = {
			"stair":[380.2,17.76,-424.2,381.6,18.12,-428.7],
			"return":[385.35,19.76,-426.73,380.2,21.44,-426.73],
			"upper":[380.13,21.76,-423.44,381.7,21,-428.56],
		}
	if args.has("cab"):
		views = {
			"landing":[7.4,89.76,181.5,8,89.6,186],
			"call":[9.0,89.76,184.83,9.56,89.52,185.79],
		}
		if zone.lift.powered:
			_check_lift_signs("CAR   D01",0,"light_green")
			views["cabin"] = [8.81,89.76,186.48,8,89.53,189.55]
			views["panel"] = [7.86,89.76,188.67,8,89.58,189.56]
		else:
			_check_lift_signs("OUT OF SERVICE",-1,"light_red")
			check(not zone.lift.request(1,null) and zone.lift.openness==0,"Disabled lift accepted a call")
	if args.has("architecture"):
		views = preload("res://tools/maps/whiteout/build_review.gd").compose(self) if args.has("building") else Elevations.compose(zone,args)
		if args.has("wet_light"):
			for key in views.keys():
				if key.substr(4) not in ["street","walk_1","walk_3","mix","showers","sink","laundry"]:
					views.erase(key)
		if args.has("wet_sites") and args.has("clay"):
			var neutral := StandardMaterial3D.new()
			neutral.albedo_color = Color("969696")
			for code in ["C04","F06"]:
				var b := zone.get_node(code) as Node3D
				for key in ["Envelope","Weather seals","Trim"]:
					var part := b.get_node(key) as MeshInstance3D
					for surface in part.mesh.get_surface_count():
						var mat := (part.mesh as ArrayMesh).surface_get_name(surface)
						if not mat.begins_with("glass") and not mat.begins_with("light"):
							part.set_surface_override_material(surface,neutral)
			for key in views.keys():
				if key.substr(4) not in ["quarter","wind","return","front"]:
					views.erase(key)
	if args.has("props"):
		views = _prop_cameras()
	for key in views:
		if args.has("short") and key not in ["valley","approach","near","ice","B1","gamma","sd4","desk","thermal","B2"]:
			continue
		var a: Array = views[key]
		if args.has("architecture"):
			cam.fov = a[6] if a.size()>6 else 65.0
		cam.position = Vector3(a[0],zone.terrain.height_at(a[0],a[1])+a[2],a[1])
		if args.has("layouts") or args.has("props") or args.has("architecture") or args.has("inside") or args.has("rooms") or args.has("cast") or args.has("cab") or args.has("hydro_stairs"):
			cam.position = Vector3(a[0],a[1],a[2])
		zone.stream_at(cam.position,true)
		if args.has("building") and args.has("walkthrough"):
			preload("res://tools/maps/whiteout/build_review.gd").inspect(self,key)
		if args.has("flashlight") and args.has("live"):
			for light in zone.find_children("*","Light3D",true,false):
				light.visible = false
		if args.has("props") and key in Shift.STATIONS:
			var b = zone.survey.catalogue[Shift.STATIONS[key][0]]
			var node := b.get_node_or_null("Fittings/Shift_"+key) as MeshInstance3D
			check(node != null and node.is_visible_in_tree() and node.mesh != null,"Missing props at "+key)
		if args.has("storm") or args.has("heavy"):
			zone.grade.base_density = .038 if args.has("storm") else .015
			zone.snow.precipitation = 1.0 if args.has("storm") else .72
			zone.terrain.accumulate(660,zone.snow.precipitation)
		cam.look_at(Vector3(a[3],a[4],a[5]))
		zone.grade.snap()
		for frame in (8 if args.has("walkthrough") else (30 if args.has("quick") else 90)):
			await RenderingServer.frame_post_draw
		var sample_prop: bool = args.has("props") and key in ["weather","departure","archive"]
		var sample_aftermath: bool = args.has("aftermath") and key in ["A01_entry","F01_entry","personnel","lockers","pharmacy","twin03"]
		var sample_service: bool = args.has("service") and key in Elevations.SERVICE_SAMPLE
		if not args.has("quick") and (key in Parlors.SAMPLE or sample_service or args.has("layouts") or sample_prop or sample_aftermath or args.has("footways") or args.has("cab") or key in Elevations.SAMPLE or key in ["valley","near","ice","B1","B2","thermal","gamma","stair","return"]):
			await measure(key,rid)
		var img := get_viewport().get_texture().get_image()
		check(img.save_jpg(folder.path_join(key+".jpg"),.94)==OK,"Capture failed")
		print("SHOT ",key," ",cam.position)
	if args.has("shatter"):
		_check_laminate()
	cam.queue_free()
	await get_tree().process_frame

# Destructive check confined to the disposable render session, after capture.
func _check_laminate() -> void:
	for glass in zone.panes:
		if glass.pane and glass.pane.get_child_count() and glass.pane.is_visible_in_tree():
			var patch: MeshInstance3D = glass.pane.get_child(0)
			check(glass.intact and glass.collision_layer!=0 and patch.is_visible_in_tree(),"Missing laminate before interaction")
			glass.interact(null)
			check(not glass.intact and glass.collision_layer==0 and not patch.is_visible_in_tree(),"Fractures or collision survived break")
			print("GLASS ",glass.get_parent().name," ",glass.position," failures ",failures)
			return
	check(false,"No visible cracked pane")

func _prop_cameras() -> Dictionary:
	var views := {}
	var count := 0
	for b in zone.survey.catalogue.values():
		var sites := Shift.supports(b,zone.fitout.interiors[b.code])
		for key in sites:
			count += Shift.LAYOUT[key].size()
			var xf: Transform3D = b.global_transform * sites[key]
			var seat: bool = Shift.STATIONS[key][2]=="bench"
			var target := xf * (Vector3(0,.64,0) if seat else Vector3(-.34,1.09,0))
			for near in [false,true]:
				var eye := xf * Vector3(-.16 if seat else -.48,1.62,.78 if near else 2.35)
				views[key+("" if near else "_approach")] = [eye.x,eye.y,eye.z,target.x,target.y,target.z]
	check(views.size()==2*Shift.STATIONS.size(),"Unresolved shift props")
	check(count==75,"Resolved %d of 75 shift props" % count)
	print("SHIFT ",count," props, ",views.size()," views")
	return views

func tracks(cam: Camera3D) -> void:
	var shoe := Node3D.new()
	add_child(shoe)
	var field = zone.snow
	var at := Vector3.ZERO
	for j in range(100,400,4):
		var clear := true
		at = zone.terrain.ground(Vector2(j,390))
		for z in 8:
			var p: Vector3 = zone.terrain.ground(Vector2(j,390+z))
			if absf(p.y-at.y)>.33 or field.contact(p).x>=.95:
				clear = false
		if clear:
			break
	for step in 9:
		shoe.position = zone.terrain.ground(Vector2(at.x,390+step*.8))
		field._track(shoe,at)
	var n := int(field.cursor)
	check(n>5,"Fresh prints missing")
	cam.position = at+Vector3(.21,1.58,-.12)
	cam.look_at(at+Vector3(0,0,1.85))
	zone.grade.snap()
	for frame in 32:
		await RenderingServer.frame_post_draw
	_save_view("tracks")
	field._process(58.0)
	check(field.stamps[0]>=0,"Track vanished early")
	field._process(39.0)
	await RenderingServer.frame_post_draw
	print("MELT ",field.elapsed," stamp ",field.stamps[0]," colour ",field.tracks.get_instance_color(0))
	_save_view("melt")
	check(field.stamps[0]<0 and field.tracks.get_instance_color(0).a<.01,"Track did not expire")
	for step in 790:
		shoe.position = zone.terrain.ground(Vector2(at.x,390+(step%2)))
		field._track(shoe,at)
	check(field.tracks.instance_count==640 and field.stamps.size()==640 and field.cursor<640,"Track pool grew")
	field.precipitation = 1
	field._process(35.0)
	check(field.stamps[0]<0,"Storm did not bury tracks")
	field.precipitation = 0
	print("TRACKS ",at," fresh ",n," capacity ",field.tracks.instance_count," cursor ",field.cursor," failures ",failures)
	shoe.queue_free()

func _room_cameras() -> Dictionary:
	var views := {}
	for pair in [["F01","Twin 03"],["C02","Research lab"],["B2-04","Freezer hall"],["G01","Loading"],
		["F04","Ward 1"],["F04","Triage"],["A01","Boardroom"],["A01","Personnel office"],["H01","Turbine governor"],["G04","Ticketing"]]:
		var b: Node3D = zone.get_node(pair[0])
		for d in b.decks:
			for r in d.rooms:
				if r[0]!=pair[1]:
					continue
				var target := b.to_global(Vector3((r[1]+r[3])*.5,d.y+1.18,(r[2]+r[4])*.5))
				for gate in zone.bulkheads:
					if gate.get_parent()!=b or gate.label!=r[0] or absf(gate.position.y-d.y)>.5:
						continue
					var camera: Vector3 = gate.to_global(Vector3(gate.width*.5,1.6,.72*gate.inside))
					views[str(r[0]).to_snake_case()] = [camera.x,camera.y,camera.z,target.x,target.y,target.z]
					break
	check(views.size()==10,"Missing room camera")
	return views

func _cast_cameras() -> Dictionary:
	var raid := zone.get_parent() as Raid
	raid.process_mode = Node.PROCESS_MODE_DISABLED
	var set := {}
	for person in raid.scavengers:
		set["escort" if person.has_meta("faction") else "worker"] = person
	for sleeper in zone.population.sleepers:
		set[sleeper.actor.kind] = sleeper.actor
	var views := {}
	for key in set:
		var person: Node3D = set[key]
		var n := views.size()
		var at := Vector3(-2.3,88.12,176.0+n*4.4)
		person.global_position = at
		person.rotation.y = PI
		person.visible = true
		views[key] = [at.x+.47,at.y+1.58,at.z+(2.72 if key=="brute" else 1.86),at.x,at.y+1.22,at.z]
	return views

func measure(label: String, rid: RID) -> void:
	var samples := []
	var sum := 0.0
	var cpu := 0.0
	var gpu := 0.0
	var last := Time.get_ticks_usec()
	for frame in 150:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		var elapsed := (now-last)*.001
		samples.append(elapsed)
		sum += elapsed
		last = now
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(rid)
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(rid)
	samples.sort()
	print("BENCH %s mean %.2f p95 %.2f p99 %.2f max %.2f cpu %.2f gpu %.2f calls %d prim %d video %d tex %d" % [
		label,sum/150,samples[142],samples[148],samples.back(),cpu/150,gpu/150,
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576,
		Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)/1048576])
