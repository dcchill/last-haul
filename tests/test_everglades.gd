extends RefCounted
## The Blackwater Everglades: it loads, its briefing and weather rules hold, every
## crossing can be walked, no walking route goes through deep water, and the deep
## water can be swum and climbed out of.

var t

const CROSSINGS := ["footbridge_west", "footbridge_east", "highway_bridge", "ford_island_north", "ford_island_south", "ford_island_east", "ford_east",
	"ford_wild_south", "ford_wild_far", "ford_wild_river_north", "ford_wild_river_south", "ford_wild_branch", "ford_wild_lakes", "ford_wild_pond"]

func _raid(insertion := "sw_grove") -> Raid:
	Profile.new_profile()
	var r := Raid.new()
	r.headless_test = true
	var cond := Raid.roll_conditions(3, [], "everglades")
	cond.insertion = insertion
	cond.airboat = true
	r.setup(cond)
	t.add_child(r)
	var start := Time.get_ticks_msec()
	while not r.started and Time.get_ticks_msec() - start < 180000:
		await t.get_tree().process_frame
	var map := r.get_world_3d().navigation_map
	while NavigationServer3D.map_get_closest_point(map, r.zone.player_spawn.origin).distance_to(r.zone.player_spawn.origin) > 2.0 and Time.get_ticks_msec() - start < 240000:
		await t.get_tree().physics_frame
	return r

func _end(r: Raid) -> void:
	r.queue_free()
	await t.get_tree().process_frame
	await t.get_tree().physics_frame

func _path(map: RID, a: Vector3, b: Vector3) -> PackedVector3Array:
	var q := NavigationPathQueryParameters3D.new()
	q.map = map
	q.start_position = a
	q.target_position = b
	q.path_search_max_polygons = 1000000
	var out := NavigationPathQueryResult3D.new()
	NavigationServer3D.query_path(q, out)
	return out.path

func test_conditions_suit_the_coast() -> void:
	var seen := {}
	for n in 200:
		var c := Raid.roll_conditions(n, [], "everglades")
		seen[c.insertion] = true
		t.check(not c.climate.id in ZoneEverglades.BANNED_CLIMATES, "raid %d has no frost or snow" % n)
		t.check(c.insertion in ZoneEverglades.INSERTION_IDS, "raid %d insertion is on this map" % n)
	t.eq(seen.size(), ZoneEverglades.INSERTION_IDS.size(), "every insertion rolls")
	t.eq(Raid.roll_conditions(1, []).zone, "perimeter", "the perimeter stays the default")

func test_shore_batches() -> void:
	var shore := preload("res://scripts/world/terrain/blackwater_shore.gd").new()
	for kind in shore.KINDS:
		var mesh := shore.model(kind)
		t.check(mesh.get_surface_count() > 0 and mesh.get_aabb().has_volume(), kind+" has a shore model")
		t.check(mesh == shore.model(kind),kind+" shares its shore mesh")
	var host := Node3D.new()
	var sample := ZoneEverglades.new()
	var expected := []
	for pos in [Vector3(-54,0,2),Vector3(-12,0,1),Vector3(-5,0,3)]:
		var xf := Transform3D(Basis(Vector3.UP,0.45).scaled(Vector3.ONE*1.12),pos)
		sample.prop_at("palmetto",xf,false)
		expected.append(xf)
	for group in sample.shore.cells.values():
		for xf in group.transforms:
			t.check(xf in expected,"cell preserves palm transform")
			expected.erase(xf)
	sample.shore.dress(host)
	sample.free()
	var cells := host.find_children("*","MultiMeshInstance3D",true,false)
	t.eq(cells.size(),2,"palmettos split into 32 m cells")
	for cell in cells:
		var mm: MultiMesh = cell.multimesh
		t.eq(mm.mesh.get_aabb(),shore.model("palmetto").get_aabb(),"cell uses replacement fronds")
	t.check(expected.is_empty(),"every palm survives re-batching")
	host.free()

func _regional_layers(zone: ZoneEverglades) -> void:
	var patches := zone.get_node("TidalGrass")
	var blades := 0
	for mm: MultiMeshInstance3D in patches.find_children("*","MultiMeshInstance3D",true,false):
		blades += mm.multimesh.instance_count
	t.eq(patches.get_child_count(),4,"all four authored patches installed")
	t.eq(blades,17414,"every projected grass root retained")
	for patch in zone.find_children("ProtonScatter*","Node3D",false,false):
		t.check(not patch.force_rebuild_on_load,"no delayed rebuild of "+patch.name)
	var near := 0
	var distant := 0
	var bridges := 0
	var mismatches := []
	for child in zone.get_children():
		if not child is MultiMeshInstance3D:
			continue
		var id := String(child.name)
		var mm: MultiMesh = child.multimesh
		if id.begins_with("Batch_tree_"):
			near += mm.instance_count
			if not mm.mesh.resource_name.begins_with("Delta_tree_"):
				mismatches.append(id)
		elif id.begins_with("Lod_tree_"):
			distant += mm.instance_count
			if not mm.mesh.resource_name.ends_with("_distant"):
				mismatches.append(id)
	t.eq(near,5137,"authored wetland roots")
	t.eq(distant,near,"one far crown for every tree")
	t.check(mismatches.is_empty(),"no legacy canopy in either band")
	t.eq(zone.fleet.count,28,"parked and searchable Gulf Coast vehicles")
	for kind: String in zone.fleet.TYPES:
		var bounds: AABB = zone.fleet.frames[kind]*zone.fleet.parked[kind].get_aabb()
		var old: AABB = Props.entry(kind).mesh.get_aabb()
		t.check(bounds.position.distance_to(old.position)<.001 and bounds.size.distance_to(old.size)<.001,kind+" collision fit")
	for bridge in zone.find_children("Footbridge*","Node3D",true,false):
		if not bridge.has_node("Body_plank/Box0"):
			continue
		var deck: MeshInstance3D = bridge.get_node("Mesh")
		t.check(deck.mesh.resource_name.begins_with("Blackwater_Footbridge"),"timber assembly "+bridge.name)
		var floor_shape: CollisionShape3D = bridge.get_node("Body_plank/Box0")
		t.check(deck.global_position.distance_to(floor_shape.global_position+Vector3.UP*.05)<.001,"deck frame matches collider")
		bridges += 1
	t.eq(bridges,2,"both footbridges")
	var rocks: MultiMeshInstance3D = zone.get_node("Blackwater/FordStones")
	t.check(rocks.multimesh.instance_count>0,"shallow crossing markers")
	var count := 0
	for tile in zone.get_node("RiverGround").get_children():
		if tile is MeshInstance3D:
			count += 1
			t.check(tile.material_override is ShaderMaterial and tile.material_override.shader==preload("res://shaders/blackwater_ground.gdshader"),"wetland terrain tile")
	t.check(count>0,"terrain present")

func test_crossings_and_exits() -> void:
	var r: Raid = await _raid()
	_regional_layers(r.zone)
	var map := r.get_world_3d().navigation_map
	t.eq(r.zone.display_name, ZoneEverglades.TITLE, "the Everglades loaded")
	t.check(r.routes._current(map), "the tile index belongs to this live navigation map")
	var actor: Infected = r.infected[0]
	var driver := actor.rig.get_node_or_null("SkinDriver")
	if driver:
		actor.sleep_ai()
		t.check(not driver.is_processing(), "sleeping actors keep their last skin pose")
		actor.wake_ai()
		t.check(driver.is_processing(), "waking actors resume skeletal updates")
	var cover := r.zone.get_node_or_null("Blackwater")
	t.check(cover != null and cover.get_child_count() > 0, "wetland ground cover loaded")
	if cover:
		t.check(cover.find_children("*","CollisionObject3D",true,false).is_empty(), "ground cover is visual only")
	var marina := r.zone.get_node("Buildings/Northwest/Bait & Tackle Marina Store")
	var motors := marina.get_node_or_null("Textured_outboard_motor") as MultiMeshInstance3D
	var shore := preload("res://scripts/world/terrain/blackwater_shore.gd").new()
	t.check(motors != null and motors.multimesh.mesh == shore.model("outboard_motor"),"marina uses rebuilt outboards")
	var chairs := marina.get_node_or_null("Textured_chair") as MultiMeshInstance3D
	t.check(chairs != null and chairs.multimesh.mesh == Props.entry("chair").mesh, "marina instances the baked chair")
	var desk := marina.get_node_or_null("desk") as Node3D
	t.check(desk != null and (desk.get_child(0) as MeshInstance3D).mesh == Props.entry("desk").mesh, "marina uses the searchable desk")
	# Distant groups can still be abstract when the player reaches the map.
	t.eq(r.scav_director.sim.record_count() if r.scav_director else r.scavengers.size(), 10, "ten scavengers spawned from authored Everglades positions")
	if r.scav_director:
		for id in r.scav_director.inventories:
			var pos: Vector3 = r.scav_director.sim.record_position(id)
			t.check(pos.distance_to(NavigationServer3D.map_get_closest_point(map, pos)) < 0.5, "Everglades record %d starts on the navmesh" % id)
	for scav in r.scavengers:
		var nav_pos := NavigationServer3D.map_get_closest_point(map, scav.global_position)
		t.check(scav.global_position.distance_to(nav_pos) < 0.5, "%s starts on the Everglades navmesh" % scav.name)
	t.eq(r.zone.insertions.size(), ZoneEverglades.INSERTION_IDS.size(), "every insertion is placed")
	for name_: String in CROSSINGS:
		var a: Vector3 = r.zone.landmarks.get(name_ + "_a", Vector3.INF)
		var b: Vector3 = r.zone.landmarks.get(name_ + "_b", Vector3.INF)
		var start := r.routes.closest(map, a)
		var goal := r.routes.closest(map, b)
		var start_matches := start.is_equal_approx(NavigationServer3D.map_get_closest_point(map, a))
		var goal_matches := goal.is_equal_approx(NavigationServer3D.map_get_closest_point(map, b))
		t.check(start_matches and goal_matches, "%s snaps to the same banks" % name_)
		var local := r.routes.path_on_mesh(map, start, goal)
		t.check(not local.is_empty() and local[-1].distance_to(goal) < 0.1, "%s is connected for local AI routes" % name_)
		var path := _path(map, a, b)
		var ok := not path.is_empty() and path[path.size() - 1].distance_to(b) < 1.6
		var length := 0.0
		for i in path.size() - 1:
			length += path[i].distance_to(path[i + 1])
		# A direct crossing, not a long way round by another.
		t.check(ok and length < a.distance_to(b) * 1.35 + 6.0, "%s is walkable (%.0f m for %.0f m, ends %.1f short)" % [name_, length, a.distance_to(b), path[path.size() - 1].distance_to(b) if not path.is_empty() else -1.0])
	var island: Vector3 = r.zone.landmarks.island
	var to_island := _path(map, r.zone.player_spawn.origin, island)
	t.check(not to_island.is_empty() and to_island[to_island.size() - 1].distance_to(island) < 2.0, "the island is reachable on foot")
	var wet := 0
	for e in r.zone.extractions:
		var at: Vector3 = e.zone_pos()
		var path := _path(map, r.zone.player_spawn.origin, at)
		t.check(not path.is_empty() and path[path.size() - 1].distance_to(at) < 4.0, "%s is reachable" % e.display_name)
		for i in path.size() - 1:
			var steps := ceili(path[i].distance_to(path[i + 1]))
			for k in steps:
				# A path may shave a bank's edge, as the navmesh outline is simplified;
				# it must never get anywhere near swimming depth.
				var at_p := path[i].lerp(path[i + 1], float(k) / steps)
				var ray := PhysicsRayQueryParameters3D.create(at_p + Vector3.UP * 0.6, at_p + Vector3.DOWN * 4.0, 1)
				var hit := r.get_world_3d().direct_space_state.intersect_ray(ray)
				if not hit.is_empty() and ZoneEverglades.WATER_LEVEL - hit.position.y > 0.8:
					wet += 1
	t.eq(wet, 0, "no walking route goes through deep water")
	var ids: Array = r.zone.extractions.map(func(e): return e.extract_id)
	t.check("airboat_landing" in ids and "highway_north_exit" in ids and "highway_south_exit" in ids, "all three exits exist (%s)" % [ids])
	await _end(r)

func test_arriving_by_road_seals_that_end() -> void:
	var r: Raid = await _raid("highway_north")
	var ids: Array = r.zone.extractions.map(func(e): return e.extract_id)
	t.check(not "highway_north_exit" in ids and "highway_south_exit" in ids, "only the far end is open (%s)" % [ids])
	await _end(r)

## Drops the survivor into the main channel, swims to a bank and climbs out, then
## wades each ford.
func test_swim_climb_and_wade() -> void:
	var r: Raid = await _raid()
	# Nothing may shoot or bite the swimmer: this is about the water.
	r.clear_infected()
	r.clear_scavengers()
	var p := r.player
	p.intent_override = DPMIntent.new()
	var a: Vector3 = r.zone.landmarks.footbridge_east_a
	var b: Vector3 = r.zone.landmarks.footbridge_east_b
	var along := (b - a).normalized()
	var river := along.cross(Vector3.UP)
	# Mid-channel, beside the footbridge.
	var mid := (a + b) * 0.5 + river * 7.0
	p.global_position = Vector3(mid.x, -1.6, mid.z)
	for i in 90:
		await t.get_tree().physics_frame
	t.check(p.swimming(), "the main channel is deep enough to swim (feet %.2f)" % p.global_position.y)
	p._yaw = atan2(-along.x, -along.z)
	p.intent_override.yaw = p._yaw
	p.intent_override.move = Vector2(0, -1)
	for i in 900:
		if i % 40 == 0:
			p.intent_override.jump_pressed = true
		await t.get_tree().physics_frame
		p.intent_override.jump_pressed = false
		if not p.swimming() and p.global_position.y > -0.15:
			break
	t.check(not p.swimming() and p.global_position.y > -0.2, "the swimmer gets out onto the bank (%s)" % p.global_position)
	for name_: String in CROSSINGS.filter(func(n): return n.begins_with("ford_")):
		var from: Vector3 = r.zone.landmarks[name_ + "_a"]
		var to: Vector3 = r.zone.landmarks[name_ + "_b"]
		p.global_position = from + Vector3.UP * 0.1
		p.velocity = Vector3.ZERO
		var dir := (to - from).normalized()
		p._yaw = atan2(-dir.x, -dir.z)
		p.intent_override.yaw = p._yaw
		var deepest := 0.0
		var swam := false
		for i in 1500:
			await t.get_tree().physics_frame
			deepest = maxf(deepest, WaterBody.submersion(t.get_tree(), p.global_position))
			swam = swam or p.swimming()
			if Vector2(p.global_position.x - to.x, p.global_position.z - to.z).length() < 2.5:
				break
		t.check(not swam and deepest <= WaterBody.WADE_LIMIT, "%s is waded, not swum (%.2f m deep)" % [name_, deepest])
		t.check(Vector2(p.global_position.x - to.x, p.global_position.z - to.z).length() < 3.5, "%s leads across (stopped at %s, wanted %s)" % [name_, p.global_position, to])
	await _end(r)
