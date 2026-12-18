extends RefCounted
## Player availability is separate from preserved map loading for tools.

var t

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
	t.eq(zone.extractions.size(), 4, "each station has a return beacon")
	t.check(zone.map_data.backdrop != null, "the field map has a relief texture")
	for ins in zone.insertions:
		var p: Vector3 = ins.pos
		var ray := PhysicsRayQueryParameters3D.create(p+Vector3.UP*4, p-Vector3.UP*2, 1)
		ray.exclude = [raid.player.get_rid()]
		var hit := space.intersect_ray(ray)
		t.check(not hit.is_empty() and hit.position.distance_to(p)<.04, ins.name+" matches terrain collision")
	for key in ["Backdrop","Skyline"]:
		var root := zone.get_node(key)
		t.check(root.get_child_count()>0 and root.find_children("*","CollisionShape3D",true,false).is_empty(),key+" is visual only")
	for species in ["Honey mesquite","Mojave yucca","Creosote","White bursage","Big galleta"]:
		t.check(zone.get_node("Mojave/"+species).get_child_count()>0, species+" is planted")
	var roof := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(-1981,300,110),Vector3(-1981,0,110),1))
	t.check(not roof.is_empty() and zone.get_node("Districts").is_ancestor_of(roof.collider) and roof.position.y>80, "pitched hangar roof is solid")
	var deck := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(-1981,69,110),Vector3(-1981,79,110),1))
	t.check(not deck.is_empty() and zone.get_node("Greyboxes").is_ancestor_of(deck.collider), "underside of the hangar shell has collision")
	var limit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(0,700,0),Vector3(0,700,-3500),1))
	t.check(not limit.is_empty() and limit.collider==zone.get_node("PlayableLimit"), "the traced edge blocks travel")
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
