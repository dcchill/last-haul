extends RefCounted
## The Shipping Terminal: its raids roll valid conditions, it deploys from every
## insertion, and from each insertion every extract can be walked to on the navmesh,
## including the boats and the helipad. The barriers themselves are checked by
## tools/maps/terminal/check.tscn, which is too slow for this suite.

var t

func _raid(insertion: String) -> Raid:
	Profile.new_profile()
	var r := Raid.new()
	r.headless_test = true
	var cond := Raid.roll_conditions(3, [], "terminal")
	cond.insertion = insertion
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
	q.start_position = NavigationServer3D.map_get_closest_point(map, a)
	q.target_position = NavigationServer3D.map_get_closest_point(map, b)
	q.path_search_max_polygons = 1000000
	var out := NavigationPathQueryResult3D.new()
	NavigationServer3D.query_path(q, out)
	return out.path

func test_conditions() -> void:
	var seen := {}
	for n in 200:
		var c := Raid.roll_conditions(n, [], "terminal")
		seen[c.insertion] = true
		t.eq(c.zone, "terminal", "raid %d is on the terminal" % n)
		t.check(c.insertion in ZoneTerminal.INSERTION_IDS, "raid %d insertion is on this map" % n)
		t.check(not c.drain and not c.airboat, "raid %d has no storm drain or airboat" % n)
	t.eq(seen.size(), ZoneTerminal.INSERTION_IDS.size(), "every insertion rolls")
	t.check("terminal" in Raid.ZONE_IDS, "the terminal remains registered for internal testing")
	t.check(not "terminal" in Raid.active_zone_ids(), "the hub excludes the frozen terminal")
	t.eq(Raid.zone_title("terminal"), ZoneTerminal.TITLE, "the terminal has its own title")

func test_routes_and_spawns() -> void:
	var r: Raid = await _raid("forest")
	var map := r.get_world_3d().navigation_map
	t.eq(r.zone.display_name, ZoneTerminal.TITLE, "the terminal loaded")
	t.eq(r.zone.insertions.size(), ZoneTerminal.INSERTION_IDS.size(), "every insertion is placed")
	var total: int = r.scav_director.sim.record_count() if r.scav_director else r.scavengers.size()
	t.check(total >= 4, "scavengers spawned from the authored positions (%d)" % total)
	if r.scav_director:
		for id in r.scav_director.inventories:
			var pos: Vector3 = r.scav_director.sim.record_position(id)
			t.check(pos.distance_to(NavigationServer3D.map_get_closest_point(map, pos)) < 0.6, "Terminal record %d starts on the navmesh" % id)
	for scav in r.scavengers:
		var nav_pos := NavigationServer3D.map_get_closest_point(map, scav.global_position)
		t.check(scav.global_position.distance_to(nav_pos) < 0.6, "%s starts on the navmesh" % scav.name)
		t.check(scav.squad_id != "", "%s has a squad" % scav.name)
	var exits: Array = r.zone.map_data.extracts
	t.eq(exits.size(), 3, "three extracts")
	for ins: Dictionary in r.zone.insertions:
		for e: Dictionary in exits:
			var goal := Vector3(e.pos.x, 0.0, e.pos.y)
			var path := _path(map, ins.pos, goal)
			var snapped := NavigationServer3D.map_get_closest_point(map, goal)
			var ok := not path.is_empty() and path[path.size() - 1].distance_to(snapped) < 1.6
			t.check(ok, "from %s to %s can be walked" % [ins.id, e.id])
	await _end(r)
