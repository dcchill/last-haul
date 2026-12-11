extends RefCounted
## Architectural acceptance using the baked scene and the actual Player/Jolt controller.

var t
const PATH := "res://scenes/maps/bunker/bunker_greybox.tscn"

func _scene() -> Node3D:
	var scene: Node3D = load(PATH).instantiate()
	t.add_child(scene)
	await t.get_tree().physics_frame
	return scene

func _ray(scene: Node3D, a: Vector3, b: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(a, b, 1)
	return scene.get_world_3d().direct_space_state.intersect_ray(query)

func test_reference_layout_and_future_markers() -> void:
	var scene: Node3D = await _scene()
	t.eq(scene.get_meta("footprint"), Rect2(0, 0, 32, 44), "approved main wall footprint")
	var count := {"shop": 0, "quarters": 0, "reserved": 0, "locked": 0}
	for marker in scene.get_node("Markers").get_children():
		var kind: String = marker.get_meta("kind", "")
		if count.has(kind):
			count[kind] += 1
	t.eq(count, {"shop": 8, "quarters": 4, "reserved": 9, "locked": 4}, "all reference rooms including taped-off ground room")
	var previous := -INF
	for id in ["Materials", "TapedOff", "ArmsDealer", "RandomGoods", "FoodWest", "Gunsmith"]:
		var marker: Marker3D = scene.get_node("Markers/" + id)
		t.check(marker.position.z > previous and marker.position.x < 8, id + " preserves west ordering")
		previous = marker.position.z
	for id in ["ArrivalAfterExtraction", "SurfaceExitInteraction", "ExpeditionSelectionInteraction", "StartingPlayerRoom", "ExpansionBoundaryLevel2", "ExpansionBoundaryLevel3", "ExpansionBoundaryLevel4"]:
		t.check(scene.has_node("Markers/" + id), id + " future hook exists")
	for level in range(1, 5):
		var marker: Marker3D = scene.get_node("Markers/PlayerRoomLevel%d" % level)
		var rect: Rect2 = marker.get_meta("footprint")
		t.eq(rect.get_area(), 40.0, "quarters section has 40 square metres gross")
		t.eq(marker.position.y, 4.0, "quarters aligns to upper floor")
		t.check(scene.has_node("Markers/ConstructionZoneLevel%d" % level), "construction marker")
	scene.queue_free()
	await t.get_tree().process_frame

func test_floor_support_openings_and_sealed_rooms() -> void:
	var scene: Node3D = await _scene()
	for marker in scene.get_node("Markers").get_children():
		var kind: String = marker.get_meta("kind", "")
		if kind not in ["shop", "quarters", "reserved", "locked"]:
			continue
		var centre: Vector3 = marker.position
		var x := 8.0 if centre.x < 16 else 24.0
		var a := Vector3(x - 0.7, centre.y + 1, centre.z)
		var b := Vector3(x + 0.7, centre.y + 1, centre.z)
		var external_access: bool = marker.get_meta("accessible") and (kind != "quarters" or marker.name == "PlayerRoomLevel1")
		t.eq(not _ray(scene, a, b).is_empty(), not external_access, String(marker.name) + " external doorway matches access contract")
		if centre.y > 3.9:
			t.check(not _ray(scene, Vector3(x - 0.7, 7.9, centre.z), Vector3(x + 0.7, 7.9, centre.z)).is_empty(), "upper frontage meets roof without a gap")
		var rect: Rect2 = marker.get_meta("footprint")
		for dx in [-2.0, 2.0]:
			for dz in [-1.0, 1.0]:
				var spot := centre + Vector3(dx, 0, dz)
				var hit := _ray(scene, spot + Vector3(0, 0.1, 0), spot - Vector3(0, 0.1, 0))
				t.check(not hit.is_empty(), "%s floor supported at %s" % [marker.name, spot])
		if kind == "shop":
			for suffix in ["_Shopkeeper", "_Interaction"]:
				t.check(scene.has_node("Markers/" + String(marker.name) + suffix), "shop has staff and player hooks")
		if kind == "quarters":
			t.check(rect.size.x - 0.3 >= 7.5, "quarters preserves useful build width")
	# The atrium is a real slab opening, with ground visible four metres below.
	var atrium := _ray(scene, Vector3(16, 4.1, 20), Vector3(16, -0.1, 20))
	t.check(not atrium.is_empty() and absf(atrium.position.y) < 0.02, "atrium opening reaches the ground floor")
	var roof: MeshInstance3D = scene.get_node("Floors/Roof/Ceilings")
	var underside := false
	for normal: Vector3 in roof.mesh.surface_get_arrays(0)[Mesh.ARRAY_NORMAL]:
		underside = underside or normal.dot(Vector3.DOWN) > 0.99
	t.check(underside, "roof has a visible underside, not just collision")
	for z in range(4, 41):
		for x in [11.0, 21.0]:
			t.check(not _ray(scene, Vector3(x - 0.3, 4.6, z), Vector3(x + 0.3, 4.6, z)).is_empty(), "continuous side railing at %s,%s" % [x, z])
	for x in range(12, 21):
		for z in [3.0, 41.0]:
			t.check(not _ray(scene, Vector3(x, 4.6, z - 0.3), Vector3(x, 4.6, z + 0.3)).is_empty(), "continuous end railing")
	t.check(not _ray(scene, Vector3(3.5, 2.6, 20), Vector3(4.3, 2.6, 20)).is_empty(), "return landing guards the gap between stair flights")
	scene.queue_free()
	await t.get_tree().process_frame

func test_continuous_real_player_walkthrough() -> void:
	var scene: Node3D = await _scene()
	Profile.new_profile()
	var player := Player.new()
	player.setup(Profile.loadout, Profile.character)
	player.position = Vector3(37, 0.05, 20)
	t.add_child(player)
	player.intent_override = DPMIntent.new()
	for i in 12:
		await t.get_tree().physics_frame
	var route = load("res://tools/bunker/walk_route.gd").new()
	for point in route.route(not scene.has_meta("art_pass")):
		var ok: bool = await route.walk(player, point[1], point[0])
		t.check(ok, "%s reached with actual Player" % point[0])
		if not ok:
			for failure in route.failures:
				printerr(failure)
			break
	t.check(route.failures.is_empty(), "continuous route has no traversal failures")
	t.check(not player.noclip and not player.dead, "walkthrough stays alive with normal collision")
	# A separate local push verifies containment using the actual capsule, after the continuous route.
	player.position = Vector3(9.8, 4.02, 20)
	player.velocity = Vector3.ZERO
	player._yaw = -PI * 0.5
	player.intent_override.move = Vector2(0, -1)
	for i in 120:
		await t.get_tree().physics_frame
	t.check(player.position.x < 11 and player.position.y > 3.9, "guardrail blocks accidental walking falls")
	player.queue_free()
	scene.queue_free()
	await t.get_tree().process_frame

func test_art_materials_practicals_and_expansion_seals() -> void:
	var scene: Node3D = await _scene()
	t.eq(scene.get_meta("art_pass", ""), "brick_industrial", "architectural pass baked into standalone scene")
	t.check(PbrLib.parse("pbr_brick_red@aged").has("family"), "brick is a reusable library family")
	for mesh: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		t.check(mesh.material_override == null, "finished meshes use shared surface materials")
		for i in mesh.mesh.get_surface_count():
			var mat := mesh.mesh.surface_get_material(i)
			t.check(mat != null and not mat.resource_path.is_empty(), "all architectural surfaces have saved materials")
	var shadows := 0
	for light: Light3D in scene.find_children("*", "Light3D", true, false):
		t.check(light.distance_fade_enabled, "practical distance fade enabled")
		t.check(light.get_parent().find_children("*", "MeshInstance3D", true, false).size() > 0, "every light has a visible fitting")
		shadows += int(light.shadow_enabled)
	t.check(shadows <= 4, "shadowed practicals stay within per-view ceiling")
	for level in range(2, 5):
		var z := 24.0 + (level - 1) * 5.0
		t.check(not _ray(scene, Vector3(4, 5, z - 0.4), Vector3(4, 5, z + 0.4)).is_empty(), "future expansion remains inaccessible")
		t.check(not scene.get_node("Markers/PlayerRoomLevel%d" % level).get_meta("accessible"), "expansion marker matches sealed access")
	for shop in scene.get_node("Shops").get_children():
		if shop.get_meta("kind", "") == "shop":
			t.check(shop.has_node("ArchitecturalFront"), "each shop has permanent frontage")
			t.check(not shop.has_node("Counter"), "greybox counter placeholder removed")
			t.check(shop.has_node("Furnishings/Merchandise"), "shop has furnishings and merchandise")
			t.check(shop.get_node("Furnishings").find_children("*", "CollisionShape3D", true, false).size() > 0, "furniture has solid collision")
	scene.queue_free()
	await t.get_tree().process_frame

func test_garage_is_reached_through_the_south_archway() -> void:
	var scene: Node3D = await _scene()
	t.check(scene.has_node("Garage") and scene.has_node("Markers/Garage"), "garage exists")
	# The archway is open and clear to a vehicle's height; the wall beside it is solid.
	t.check(_ray(scene, Vector3(16, 1.0, 40), Vector3(16, 1.0, 50)).is_empty(), "centre of the archway is open")
	t.check(_ray(scene, Vector3(16, 3.5, 40), Vector3(16, 3.5, 50)).is_empty(), "open to the crown")
	t.check(not _ray(scene, Vector3(12, 1.0, 40), Vector3(12, 1.0, 50)).is_empty(), "the hall's south wall stays solid beside it")
	var bays := 0
	while scene.has_node("Markers/GarageBay%d" % (bays + 1)):
		var bay: Marker3D = scene.get_node("Markers/GarageBay%d" % (bays + 1))
		var size: Vector3 = bay.get_meta("size")
		t.check(bay.position.x - size.x * 0.5 > 10.15 and bay.position.x + size.x * 0.5 < 21.85, "bay %d is inside the side walls" % (bays + 1))
		t.check(bay.position.z - size.z * 0.5 > 44.15 and bay.position.z + size.z * 0.5 < 55.85, "bay %d is inside the garage" % (bays + 1))
		bays += 1
	t.eq(bays, int(VehicleDB.data().garage.bays.max), "one bay for every vehicle the garage can hold")
	# A real player walks in through it and reaches the desk.
	Profile.new_profile()
	var player := Player.new()
	player.setup(Profile.loadout, Profile.character)
	player.position = Vector3(16, 0.05, 38)
	t.add_child(player)
	player.intent_override = DPMIntent.new()
	for i in 12:
		await t.get_tree().physics_frame
	var route = load("res://tools/bunker/walk_route.gd").new()
	for point in [["Garage entry", scene.get_node("Markers/GarageEntry").position], ["Garage desk", scene.get_node("Markers/GarageDesk").position]]:
		t.check(await route.walk(player, point[1], point[0]), "%s reached with actual Player" % point[0])
	player.queue_free()
	scene.queue_free()
	await t.get_tree().process_frame
