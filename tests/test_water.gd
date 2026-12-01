extends RefCounted
## Riverbeds and how the infected treat water: a real river terrain, a navmesh baked
## the way a raid bakes it, and real agents.

var t

## A 64 x 64 m patch with a north-south river down the middle. `island` swaps it for a
## ring of channel around dry ground; `bridge` lays a deck across.
class Bed:
	extends Node3D
	var terrain: MapRiverTerrain
	var player: Player
	var raid := Raid.new()

	func free_all() -> void:
		raid.free()
		queue_free()

func _channel(points: Array, width := 14.0) -> RiverChannel:
	var c := RiverChannel.new()
	c.curve = Curve3D.new()
	for p: Vector2 in points:
		c.curve.add_point(Vector3(p.x, 0, p.y))
	c.width = width
	return c

func _bed(island := false, bridge := false) -> Bed:
	Profile.new_profile()
	var b := Bed.new()
	t.add_child(b)
	b.terrain = MapRiverTerrain.new()
	b.terrain.size = Vector2(64, 64)
	if island:
		b.terrain.add_child(_channel([Vector2(-10, -10), Vector2(10, -10), Vector2(10, 10), Vector2(-10, 10), Vector2(-10, -10)], 11.0))
	else:
		b.terrain.add_child(_channel([Vector2(0, -34), Vector2(0, 34)]))
	var ground := b.terrain.build()
	b.add_child(ground)
	if bridge:
		var deck := StaticBody3D.new()
		deck.position = Vector3(0, -0.1, 0)
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(16, 0.2, 3)
		cs.shape = box
		deck.add_child(cs)
		ground.add_child(deck)
	await t.get_tree().physics_frame
	var nm := Raid._nav_template()
	var src := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(nm, src, ground)
	WaterBody.carve(src, t.get_tree().get_nodes_in_group(WaterBody.GROUP))
	NavigationServer3D.bake_from_source_geometry_data(nm, src)
	var region := NavigationRegion3D.new()
	region.navigation_mesh = nm
	b.add_child(region)
	b.player = Player.new()
	b.player.setup(Profile.loadout, Profile.character)
	b.add_child(b.player)
	b.player.intent_override = DPMIntent.new()
	b.raid.player = b.player
	var map := b.get_world_3d().navigation_map
	var it := NavigationServer3D.map_get_iteration_id(map)
	var start := Time.get_ticks_msec()
	while NavigationServer3D.map_get_iteration_id(map) <= it + 1 and Time.get_ticks_msec() - start < 5000:
		await t.get_tree().physics_frame
	return b

func _runner(b: Bed, at: Vector3) -> Infected:
	var e := Runner.new()
	e.raid_ref = b.raid
	e.position = at
	b.add_child(e)
	return e

func _hunt(b: Bed, e: Infected) -> void:
	e.target = b.player
	e.awareness = 1.0
	e.last_known = b.player.global_position
	e.last_seen_t = 0.0
	e.set_state(Infected.S.CHASE, "test")

func _run(ticks: int, each := Callable()) -> void:
	for i in ticks:
		if each.is_valid():
			each.call()
		await t.get_tree().physics_frame

func _done(b: Bed) -> void:
	b.free_all()
	await t.get_tree().process_frame
	await t.get_tree().physics_frame

func test_riverbed_shape_and_collision() -> void:
	var b: Bed = await _bed()
	var terrain := b.terrain
	t.eq(terrain.height_at(Vector2(20, 0)), 0.0, "ground away from the river is flat at zero")
	t.check(absf(terrain.height_at(Vector2(0, 0)) + 2.6) < 0.05, "the bed is at full depth (%.2f)" % terrain.height_at(Vector2.ZERO))
	var space := b.get_world_3d().direct_space_state
	for x: float in [-20.0, -5.0, 0.0, 5.0, 20.0]:
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, 3, 4.3), Vector3(x, -6, 4.3), 1))
		t.check(not hit.is_empty() and absf(hit.position.y - terrain.height_at(Vector2(x, 4.3))) < 0.05, "collision matches the ground at x %.0f" % x)
	b.player.global_position = Vector3(0, -1.5, 0)
	await _run(120)
	t.check(b.player.swimming(), "the river is deep enough to swim")
	await _done(b)
	terrain.free()

func test_banks_can_be_walked_out_of() -> void:
	var b: Bed = await _bed()
	var p := b.player
	p.global_position = Vector3(0, -1.5, 0)
	p._yaw = -PI * 0.5  # east
	await _run(60)
	p.intent_override.yaw = p._yaw
	p.intent_override.move = Vector2(0, -1)
	await _run(420)
	t.check(p.global_position.x > 7.0 and p.global_position.y > -0.2, "the player walks up the bank (%s)" % p.global_position)
	await _done(b)
	b = null

func test_navmesh_stays_out_of_deep_water() -> void:
	var b: Bed = await _bed()
	var map := b.get_world_3d().navigation_map
	var mid := NavigationServer3D.map_get_closest_point(map, Vector3(0, -2.6, 0))
	t.check(absf(mid.x) > 4.0, "no navmesh on the riverbed (nearest %s)" % mid)
	var path := NavigationServer3D.map_get_path(map, Vector3(-20, 0, 0), Vector3(20, 0, 0), true)
	t.check(path.is_empty() or path[path.size() - 1].x < 0.0, "no path across the river")
	await _done(b)

func test_bridge_stays_walkable() -> void:
	var b: Bed = await _bed(false, true)
	var map := b.get_world_3d().navigation_map
	var path := NavigationServer3D.map_get_path(map, Vector3(-20, 0, 8), Vector3(20, 0, 8), true)
	t.check(not path.is_empty() and path[path.size() - 1].x > 18.0, "a path crosses by the bridge")
	b.player.global_position = Vector3(18, 0.1, 0)
	var e := _runner(b, Vector3(-18, 0.1, 0))
	await _run(20)
	t.check(not e.cut_off_by_water(b.player), "a dry route round means the prey isn't cut off")
	await _done(b)

func test_infected_flee_from_a_swimmer() -> void:
	var b: Bed = await _bed()
	b.player.global_position = Vector3(0, -1.5, 0)
	await _run(60)
	var e := _runner(b, Vector3(-12, 0.1, 0))
	await _run(10)
	_hunt(b, e)
	await _run(60)
	t.eq(e.state, Infected.S.FLEE, "a hunter flees prey in the water (%s)" % e.reason)
	var wet := {"v": false}
	await _run(180, func():
		if WaterBody.submersion(t.get_tree(), e.global_position) > WaterBody.WADE_LIMIT:
			wet.v = true)
	t.check(e.global_position.x < -18.0, "it runs away from the water (%s)" % e.global_position)
	t.check(not wet.v, "without getting wet")
	await _done(b)

func test_infected_flee_from_an_island() -> void:
	var b: Bed = await _bed(true)
	b.player.global_position = Vector3(0, 0.1, 0)
	var e := _runner(b, Vector3(-24, 0.1, 0))
	await _run(20)
	t.check(e.cut_off_by_water(b.player), "an island is cut off by water")
	_hunt(b, e)
	await _run(90)
	t.eq(e.state, Infected.S.FLEE, "and the hunter flees (%s)" % e.reason)
	await _done(b)

func test_momentum_never_carries_infected_into_water() -> void:
	var b: Bed = await _bed()
	b.player.global_position = Vector3(-28, 0.1, 28)
	var e := _runner(b, Vector3(-10, 0.1, 0))
	await _run(10)
	# A lunge or shove: raw velocity toward the river, ignoring the navmesh.
	var deepest := {"v": 0.0}
	await _run(120, func():
		e.velocity.x = 8.0
		e.velocity.z = 0.0
		deepest.v = maxf(deepest.v, WaterBody.submersion(t.get_tree(), e.global_position)))
	t.check(deepest.v <= WaterBody.WADE_LIMIT + 0.1, "it stops at the water's edge (%.2f m deep, x %.1f)" % [deepest.v, e.global_position.x])
	await _done(b)
