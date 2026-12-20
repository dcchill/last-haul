extends RefCounted
## Player availability is separate from preserved map loading for tools.

var t

func test_badlands_chart_matches_river_bend() -> void:
	var raid := Raid.new()
	raid.zone = Raid.make_zone("badlands")
	var survey: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/terrain/river_bend.json"))
	var b: Array = survey.bounds
	raid.zone.bounds = Rect2(b[0], b[1], b[2]-b[0], b[3]-b[1])
	var chart: Texture2D = load("res://data/field_maps/river_bend.res")
	raid.zone.map_data.backdrop = chart
	var screen := MapScreen.new()
	screen.raid = raid
	screen.svc = {"zone_id":"badlands", "data":{"prefs":{"heading":false}}}
	screen.size = Vector2(900, 650)
	screen.open()
	var dossier := preload("res://scripts/ui/dossier.gd").new()
	dossier.setup("badlands")
	t.check(screen._terrain == chart, "FIELD OS keeps the active River Bend survey")
	t.check(dossier.chart == chart, "Operations shows the same River Bend survey")
	var xf := screen.transform_map()
	var extent := xf * screen._bounds
	t.check(extent.get_center().is_equal_approx(screen.size * 0.5), "survey centered on screen")
	t.check(is_equal_approx(extent.size.aspect(), raid.zone.bounds.size.aspect()), "equal map scale per metre on both axes")
	dossier.free()
	screen.free()
	raid.zone.free()
	raid.free()

class ScreenRecorder extends Node:
	var calls: Array = []
	func show_screen(screen: String, params: Dictionary) -> void:
		calls.append([screen, params])

func test_registry_and_preserved_scenes() -> void:
	t.eq(Raid.active_zone_ids(), ["everglades", "woodlands", "whiteout", "badlands"], "Badlands follows the existing destinations")
	t.check(not Raid.is_zone_active("unknown"), "unknown ids cannot deploy")
	t.eq(Raid.ZONE_IDS.size(), 7, "all six existing maps and Badlands remain registered")
	for id: String in Raid.ZONE_IDS:
		var expected := Raid.MapState.ACTIVE if id in ["everglades", "woodlands", "whiteout", "badlands"] else Raid.MapState.FROZEN
		t.eq(Raid.ZONE_STATES[id], expected, "%s has its intended state" % id)
		var zone := Raid.make_zone(id)
		t.check(zone != null and zone.scene_file_path == Raid.zone_scene_path(id), "%s remains instantiable for tools" % id)
		zone.free()

func test_game_deployment_gate() -> void:
	var previous := Game.main
	var recorder := ScreenRecorder.new()
	Game.main = recorder
	for id in ["perimeter", "terminal", "eidolon", "unknown"]:
		Game.deploy({"zone": id})
	Game.deploy({})
	t.eq(recorder.calls.size(), 0, "frozen, unknown and missing ids cannot reach the raid screen")
	var cond := Raid.roll_conditions(1, [], Raid.PRIMARY_ZONE)
	Game.deploy(cond)
	t.eq(recorder.calls.size(), 1, "active deployment reaches the raid screen")
	t.eq(recorder.calls[0], ["raid", {"conditions": cond}], "active conditions are preserved")
	Game.main = previous if is_instance_valid(previous) else null
	recorder.free()

func test_hub_recovers_stale_selection_and_rejects_frozen_deployment() -> void:
	Profile.new_profile()
	var hub = load("res://scripts/ui/hub.gd").new()
	var previous: String = hub.picked_zone
	hub.picked_zone = "terminal"
	t.add_child(hub)
	t.eq(hub.picked_zone, "everglades", "stale frozen selection returns to Everglades")
	t.eq(hub.conditions.zone, "everglades", "hub rolls Everglades conditions")
	var picker: Node = hub.ops_box.get_child(0).get_child(0).get_child(1)
	t.eq(picker.get_child_count(), 4, "normal map picker includes all active zones")
	t.check("Everglades" in picker.get_child(0).text, "the visible entry is Everglades")
	t.check("Woodlands" in picker.get_child(1).text, "Woodlands is visible in the Operations menu")
	t.check("Whiteout" in picker.get_child(2).text, "Whiteout is visible in the Operations menu")
	t.check("Badlands" in picker.get_child(3).text, "Badlands is visible in the Operations menu")
	picker.get_child(3).pressed.emit()
	t.eq(hub.conditions.zone, "badlands", "Badlands loads its own operations briefing")
	t.check(hub.conditions.population in Raid.POPULATION, "Badlands uses the normal raid population roll")
	t.eq(hub.conditions.climate.name, "High desert", "Badlands uses the high desert profile")
	t.eq(hub.conditions.climate.precip, "", "the desert preview is dry")
	picker = hub.ops_box.get_child(0).get_child(0).get_child(1)
	picker.get_child(2).pressed.emit()
	t.eq(hub.conditions.zone, "whiteout", "Whiteout has its own operations briefing")
	t.eq(hub.conditions.deadline, 3000, "Whiteout has a 50 minute limit")
	t.eq(hub.ops_box.find_child("Deploy",true,false).text, "Deploy to Whiteout", "Whiteout deployment action")
	picker = hub.ops_box.get_child(0).get_child(0).get_child(1)
	picker.get_child(1).pressed.emit()
	t.eq(hub.conditions.zone, "woodlands", "choosing Woodlands prepares its deployment")
	var deploy: Button = hub.ops_box.find_child("Deploy",true,false)
	t.eq(deploy.text, "Deploy to the Woodlands", "the deploy button reflects the selected zone")
	var previous_main := Game.main
	var recorder := ScreenRecorder.new()
	Game.main = recorder
	deploy.pressed.emit()
	t.eq(recorder.calls.size(), 1, "Woodlands deploy opens the raid screen")
	if not recorder.calls.is_empty():
		t.eq(recorder.calls[0][1].conditions.zone, "woodlands", "Woodlands conditions reach the raid screen")
	Game.main = previous_main if is_instance_valid(previous_main) else null
	recorder.free()
	hub._pick_zone("eidolon")
	t.eq(hub.conditions.zone, "woodlands", "direct frozen selection is rejected")
	hub.conditions = Raid.roll_conditions(1, [], "terminal")
	var counter := Profile.raid_counter
	hub._deploy()
	t.eq(Profile.raid_counter, counter, "rejected deployment does not begin a profile raid")
	hub.picked_zone = previous
	hub.free()

func test_badlands_legacy_aircraft() -> void:
	Profile.new_profile()
	var data := {"state": {"fuel": 34}, "cargo": {"sample": 3}}
	var old := {"zone":"badlands", "pos":[-3300,57,1080], "yaw":1.0}
	var other := {"zone":"woodlands", "pos":[320,560,470], "yaw":2.0}
	for site: Dictionary in [old,other]:
		Profile.aircraft.append({"uid":site.zone,"type":"kestrel","site":site.duplicate(true),
			"status":"field","raids_left":2,"data":data.duplicate(true)})
	Profile.flags["badlands_owens_survey"] = true
	Raid.BADLANDS.migrate_recovery(Profile)
	var rec: Dictionary = AircraftHangar.record(Profile, "badlands")
	var pad: Dictionary = AircraftDB.section("spawns").badlands.sites[0]
	t.eq(rec.site.pos, [pad.x-14.0,pad.y,pad.z], "legacy recovery parks clear of the center pad")
	t.eq(rec.status, "field", "recovery still required")
	t.eq(rec.data, data, "recovery preserves condition and cargo")
	t.eq(rec.raids_left, 2, "recovery clock preserved")
	t.eq(AircraftHangar.record(Profile,"woodlands").site, other, "other maps stay put")
	rec.site.pos = [-80,45,550]
	Profile.from_dict(Profile.to_dict())
	Raid.BADLANDS.migrate_recovery(Profile)
	t.eq(AircraftHangar.record(Profile,"badlands").site.pos, [-80,45,550], "later recoveries survive reload")
	Profile.new_profile()

func _badlands_exits(raid: Raid) -> void:
	var z := raid.zone
	var nav := raid.get_world_3d().navigation_map
	var ids := ["return_ellis_apron", "return_ellis_fan", "return_ellis_ridge", "return_ellis_basin",
		"wash_gate", "north_freight", "relay_spur", "haul_gate"]
	t.eq(z.extractions.size(), ids.size(), "four returns and four perimeter radios")
	t.eq(z.map_data.extracts.size(), ids.size(), "extraction stations reach FIELD OS")
	var suv := Vehicle.create("suv_utility")
	raid.add_child(suv)
	suv.state.fuel_l = 20.0
	suv.drive.engine_running = true
	for i in z.extractions.size():
		var radio: ExtractionPoint = z.extractions[i]
		var p := radio.zone_pos()
		var name := radio.display_name
		t.eq(radio.extract_id, ids[i], name+" stable id")
		t.eq(radio.vehicle_blocker(suv), "" if i < 4 or i == 7 else "Vehicles cannot leave here", name+" vehicle rules")
		t.check(radio.has_node("CallPost/field_radio"), name+" visible radio")
		t.check(z.play_limit.distance(p) >= 18.0+radio.radius, name+" clear of cordon lockout")
		t.check(WaterBody.submersion(t.get_tree(),p) == 0, name+" dry ground")
		var ground := raid.get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(p+Vector3.UP*1.5,p-Vector3.UP,1))
		t.check(not ground.is_empty() and ground.normal.y>.97 and ground.position.distance_to(p)<.04
			and z.get_node("Terrain").is_ancestor_of(ground.collider), name+" level footing on terrain")
		var route := raid.routes.path(nav,z.player_spawn.origin,p)
		t.check(not route.is_empty() and route[-1].distance_to(p)<1, name+" reachable on foot")
		for ins in z.insertions:
			t.check(p.distance_to(ins.pos)>radio.radius+2, name+" clear of "+ins.name)
		# Triggering a remote station without holding its ground must abort.
		radio.interact(raid.player)
		radio._process(radio.countdown+.1)
		t.check(radio.state=="available" and not raid.finished, name+" hold failed outside zone")
	for site: Dictionary in VehicleSpawner.config("badlands").sites:
		var pose = VehicleSpawner.place(raid.get_world_3d(),suv,site)
		t.check(pose != null and absf(pose.origin.y-site.y)<.5 and z.play_limit.distance(pose.origin)>18, site.id+" clear parking")
	suv.free()
	var pad: Dictionary = AircraftDB.section("spawns").badlands.sites[0]
	var spawner := preload("res://scripts/aircraft/aircraft_spawner.gd")
	for dx in [0.0,-14.0]:
		var craft := spawner._place(raid,"kestrel",Basis.IDENTITY,[Vector3(pad.x+dx,pad.y,pad.z)])
		t.check(craft != null and absf(craft.position.y-pad.y)<.25, "clear helipad at offset "+str(dx))
		if craft:
			craft.free()

func test_badlands_playable_survey() -> void:
	Profile.new_profile()
	var raid := Raid.new()
	raid.headless_test = true
	raid.staged = true
	raid.setup(Raid.roll_conditions(1, [], "badlands"))
	t.add_child(raid)
	var deadline := Time.get_ticks_msec() + 30000
	while not raid.started and Time.get_ticks_msec() < deadline:
		await t.get_tree().process_frame
	t.check(raid.started, "Badlands finishes staged deployment")
	if not raid.started:
		raid.free()
		return
	var zone := raid.zone
	var space := zone.get_world_3d().direct_space_state
	for frame in 15:
		await t.get_tree().physics_frame
	t.check(raid.player.is_on_floor(), "Badlands deployment settles on the survey")
	t.check(raid.player.global_basis.z.dot(zone.player_spawn.basis.z)>.99, "the player retains the chosen facing")
	t.check(minf(raid.player.camera.far,raid.player.view.chase.far) >= 12000, "both cameras show the horizon")
	t.eq(zone.insertions.size(), 4, "four Badlands insertions")
	_badlands_exits(raid)
	t.check(zone.map_data.backdrop != null, "the field map has a relief texture")
	for ins in zone.insertions:
		var p: Vector3 = ins.pos
		var ray := PhysicsRayQueryParameters3D.create(p+Vector3.UP*4, p-Vector3.UP*2, 1)
		ray.exclude = [raid.player.get_rid()]
		var hit := space.intersect_ray(ray)
		t.check(not hit.is_empty() and hit.position.distance_to(p)<.04, ins.name+" matches terrain collision")
	var terrain: Node3D = zone.get_node("Terrain")
	var ground: MeshInstance3D = terrain.ground
	var extent := ground.mesh.get_aabb()
	t.check(extent.size.x>=11999 and extent.size.z>=11999,"continuous relief across the 12 km horizon")
	t.check(not zone.has_node("Skyline"), "retired proxy skyline is absent")
	t.check(terrain.shelves.size()>0 and terrain.scans.size()==5,"sculpted shelves and five scan families")
	for species in ["Red willow","Big sagebrush","Desert saltbush","Rubber rabbitbrush","Talus","Indian ricegrass"]:
		t.check(terrain.plants.get_node(species).get_child_count()>0, species+" is planted")
	# Every dispatch must survive rebuilds of the measured room plans.
	var ledger := preload("res://scripts/world/badlands/records.gd")
	var tables := {}
	var cargo := []
	for box: LootContainer in zone.containers:
		t.check(ItemDB.loot_tables.has(box.table_id),box.label+" registered table")
		tables[box.table_id] = true
		if box.table_id=="bl_courier":
			for item: ItemStack in box.grid.stacks():
				if item.found_in_raid and item.id in ledger.CARGO.values():
					cargo.append(item.id)
	for item: String in ledger.CARGO.values():
		t.eq(cargo.count(item),1,"one dispatch copy of "+item)
	for table: String in ledger.TABLES:
		t.check(tables.has(table),"district supplies "+table)
	t.eq(zone.get_node("FieldRecords").get_child_count(),ledger.DESKS.size(),"all district readers")
	var hangar: Node3D = zone.get_node("Districts/hangar")
	var ridge := hangar.global_position+Vector3.UP*10.5
	var roof := space.intersect_ray(PhysicsRayQueryParameters3D.create(ridge+Vector3.UP*20,ridge,1))
	t.check(not roof.is_empty() and hangar.is_ancestor_of(roof.collider) and roof.position.y>ridge.y+3, "barrel roof is solid")
	var deck := space.intersect_ray(PhysicsRayQueryParameters3D.create(ridge,ridge+Vector3.UP*8,1))
	t.check(not deck.is_empty() and hangar.is_ancestor_of(deck.collider) and deck.normal.y<-.96, "underside of the hangar shell has collision")
	var limit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(0,700,0),Vector3(0,700,-3500),1))
	t.check(limit.is_empty(), "no invisible walls in the air")
	var traveller := Node3D.new()
	zone.add_child(traveller)
	for mode in ["foot","drive","air"]:
		traveller.position = Vector3(0,700,0)
		t.eq(zone.play_limit.restrict(traveller,mode),"","valid pose inside polygon")
		traveller.position = Vector3(0,700,-3500)
		t.check(zone.play_limit.restrict(traveller,mode)!="" and traveller.position==Vector3(0,700,0),mode+" crossing returns to last safe position")
	traveller.free()
	var outside := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(0,900,-3500),Vector3(0,0,-3500),1))
	t.check(outside.is_empty(), "no walkable terrain beyond the traced boundary")
	var start := raid.player.position
	raid.player.intent_override = DPMIntent.new()
	raid.player.intent_override.move = Vector2(0,-1)
	for frame in 22:
		await t.get_tree().physics_frame
	raid.player.intent_override.move = Vector2.ZERO
	t.check(raid.player.position.distance_to(start)>.25 and raid.player.is_on_floor(), "walk away from the station")
	var station: ExtractionPoint = zone.extractions[Raid.zone_insertion_ids("badlands").find(zone.insertion_id)]
	raid.player.position = station.zone_pos()+Vector3.RIGHT
	station.interact(raid.player)
	station._process(station.countdown+.1)
	t.check(raid.finished and raid.get_meta("result").outcome=="extracted", "the survey beacon can end the visit")
	raid.free()

func test_woodlands_deploys_onto_grass_terrain() -> void:
	Profile.new_profile()
	var raid := Raid.new()
	raid.headless_test = true
	raid.staged = true
	var conditions := Raid.roll_conditions(1, [], "woodlands")
	raid.setup(conditions)
	t.add_child(raid)
	var deadline := Time.get_ticks_msec() + 10000
	while not raid.started and Time.get_ticks_msec() < deadline:
		await t.get_tree().process_frame
	t.check(raid.started, "Woodlands finishes staged deployment")
	if raid.started:
		var zone := raid.zone
		var terrain: DemTerrain = zone.get_node("Terrain")
		t.eq(zone.bounds, terrain.extent(), "Woodlands covers the whole surveyed ground")
		t.eq(zone.insertion_id, conditions.insertion, "deployment uses the selected insertion")
		t.eq(zone.insertions.size(), 4, "Woodlands has four authored player insertions")
		for frame in 12:
			await t.get_tree().physics_frame
		t.check(raid.player.is_on_floor(), "the deployed player settles onto the terrain")
		var space := zone.get_world_3d().direct_space_state
		# Between grid points, so a collision split the other way from height_at shows up.
		for offset in [Vector2(5.0, 3.0), Vector2(23.0, -41.0), Vector2(-61.0, 17.0), Vector2(90.5, 90.5)]:
			var x: float = zone.player_spawn.origin.x + offset.x
			var z: float = zone.player_spawn.origin.z + offset.y
			var y: float = terrain.height_at(x, z)
			var ray := PhysicsRayQueryParameters3D.create(Vector3(x, y + 3.0, z), Vector3(x, y - 3.0, z), 1)
			var hit := space.intersect_ray(ray)
			t.check(not hit.is_empty() and absf(hit.position.y - y) < 0.05 or not hit.is_empty() and hit.collider.get_meta("surface") == "wood",
				"collision follows the ground at %s" % offset)
		for insertion in zone.insertions:
			var pos: Vector3 = insertion.pos
			var ray := PhysicsRayQueryParameters3D.create(pos + Vector3.UP, pos + Vector3.DOWN, 1)
			var hit := space.intersect_ray(ray)
			t.check(not hit.is_empty(), "%s has terrain collision" % insertion.id)
			if not hit.is_empty():
				t.check(pos.distance_to(hit.position) < 0.04, "%s matches ground height" % insertion.id)
				t.eq(hit.collider.get_meta("surface"), "grass", "%s has a grass surface" % insertion.id)
	raid.free()
