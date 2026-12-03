extends RefCounted
## Eidolon M3 spike: proves the raid nav template bakes walkable polygons on a
## deck below y = -2 (the base Zone.nav_aabb floor) and that a surface->underground
## path crosses a ramp and a stair flight. Uses the same NavigationMesh settings
## as Raid._nav_template(). Temporary; folded into test_eidolon once the zone exists.

var t

const FLOOR_Y := -7.0

func _box(parent: Node3D, pos: Vector3, size: Vector3) -> void:
	var sb := StaticBody3D.new()
	parent.add_child(sb)
	sb.position = pos
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	sb.add_child(cs)

## A minimal two-deck world: surface slab, underground slab, 30-degree ramp and
## a stair flight (0.18 m risers) linking them.
func _world(root: Node3D) -> void:
	var run := -FLOOR_Y / tan(deg_to_rad(30.0))  # ~12.1 m horizontal run
	# Surface deck 12x12 at y=0, spanning z -6..0.
	_box(root, Vector3(0, -0.5, -3), Vector3(12, 1, 6))
	# Ramp from y=0 at z=0 down to y=FLOOR_Y at z=run, 3 m wide (x -1.5..1.5).
	var ramp_len := sqrt(run * run + FLOOR_Y * FLOOR_Y)
	var ramp := StaticBody3D.new()
	root.add_child(ramp)
	ramp.position = Vector3(0, FLOOR_Y * 0.5, run * 0.5)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(3, 0.4, ramp_len)
	cs.shape = sh
	cs.rotation_degrees = Vector3(30, 0, 0)
	ramp.add_child(cs)
	# Underground deck 12x14 at y=FLOOR_Y, spanning z run..run+14.
	_box(root, Vector3(0, FLOOR_Y - 0.5, run + 7.0), Vector3(12, 1, 14))
	# A stair flight on the east side (x 4.4..5.6): ascends northward from the
	# underground deck edge (z=run) up to the surface slab edge (z~0.4).
	var steps := 39  # 0.18 m risers
	for i in steps:
		var y := FLOOR_Y + (i + 1) * (-FLOOR_Y / steps)
		var z := run - (i + 1) * 0.3
		_box(root, Vector3(5.0, y - 0.09, z), Vector3(1.2, 0.18, 0.3))
	# Boundary walls so agents can't walk off the deck sides.
	_box(root, Vector3(-6.2, 1.0, -3), Vector3(0.4, 3, 6))
	_box(root, Vector3(6.2, 1.0, -3), Vector3(0.4, 3, 6))

func test_negative_y_deck_bakes_and_paths() -> void:
	var root := Node3D.new()
	t.add_child(root)
	_world(root)
	# Raid._nav_template() settings, copied (raid.gd is static-private).
	var nm := NavigationMesh.new()
	nm.cell_size = 0.2
	nm.cell_height = 0.1
	nm.agent_radius = 0.3
	nm.agent_height = 1.6
	nm.agent_max_climb = 0.35
	nm.agent_max_slope = 42.0
	nm.region_min_size = 4.0
	nm.edge_max_error = 1.0
	nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nm.geometry_collision_mask = 1
	nm.sample_partition_type = NavigationMesh.SAMPLE_PARTITION_MONOTONE
	# An overridden nav_aabb() like ZoneEidolon needs: down to -8.5, up to +18.
	nm.filter_baking_aabb = AABB(Vector3(-12, -8.5, -12), Vector3(24, 26.5, 44))
	var src := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(nm, src, root)
	var done := [false]
	NavigationServer3D.bake_from_source_geometry_data_async(nm, src, func(): done[0] = true)
	var start := Time.get_ticks_msec()
	while not done[0] and Time.get_ticks_msec() - start < 60000:
		await t.get_tree().process_frame
	t.check(done[0], "nav bake finished")
	t.check(nm.get_polygon_count() > 0, "nav mesh has polygons")
	# Add the region and wait for two map syncs, as raid does.
	var reg := NavigationRegion3D.new()
	reg.navigation_mesh = nm
	root.add_child(reg)
	var map := root.get_world_3d().navigation_map
	start = Time.get_ticks_msec()
	var it0 := NavigationServer3D.map_get_iteration_id(map)
	while Time.get_ticks_msec() - start < 30000:
		await t.get_tree().physics_frame
		if NavigationServer3D.map_get_iteration_id(map) > it0 + 1:
			break
	# The underground deck centre should have walkable nav at its own height.
	var under := Vector3(0, FLOOR_Y, _under_z())
	var p := NavigationServer3D.map_get_closest_point(map, under)
	t.check(absf(p.y - FLOOR_Y) < 1.5, "underground deck has nav at y=%.1f (got %.1f)" % [FLOOR_Y, p.y])
	# And a path from the surface to the underground exists (crosses ramp or stairs).
	var surf := Vector3(0, 0, -3)
	var path := NavigationServer3D.map_get_path(map, surf, under, true)
	t.check(path.size() >= 2, "surface->underground path exists")
	var min_y := 999.0
	for q in path:
		min_y = minf(min_y, q.y)
	t.check(min_y < FLOOR_Y + 1.0, "path reaches underground height (min y %.1f)" % min_y)
	root.queue_free()
	await t.get_tree().process_frame

func _under_z() -> float:
	var run := -FLOOR_Y / tan(deg_to_rad(30.0))
	return run + 7.0
