extends RefCounted
## Player availability is separate from preserved map loading for tools.

var t

class ScreenRecorder extends Node:
	var calls: Array = []
	func show_screen(screen: String, params: Dictionary) -> void:
		calls.append([screen, params])

func test_registry_and_preserved_scenes() -> void:
	t.eq(Raid.active_zone_ids(), ["everglades", "woodlands", "whiteout"], "deployment order preserves the existing pair")
	t.check(not Raid.is_zone_active("unknown"), "unknown ids cannot deploy")
	t.eq(Raid.ZONE_IDS.size(), 6, "all five legacy maps and Whiteout remain registered")
	for id: String in Raid.ZONE_IDS:
		var expected := Raid.MapState.ACTIVE if id in ["everglades", "woodlands", "whiteout"] else Raid.MapState.FROZEN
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
	t.eq(picker.get_child_count(), 3, "normal map picker includes all active zones")
	t.check("Everglades" in picker.get_child(0).text, "the visible entry is Everglades")
	t.check("Woodlands" in picker.get_child(1).text, "Woodlands is visible in the Operations menu")
	t.check("Whiteout" in picker.get_child(2).text, "Whiteout is visible in the Operations menu")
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
				# 0.04: a road lifts its collision DemTerrain.ROAD_LIFT (3 cm) above the ground.
				t.check(pos.distance_to(hit.position) < 0.04, "%s matches ground height" % insertion.id)
				t.eq(hit.collider.get_meta("surface"), "grass", "%s has a grass surface" % insertion.id)
	raid.free()
