extends RefCounted
## The Project Eden campus: every room is on the navmesh from the nearest insertion,
## and the survivor can walk its stairs, doors and routes without help.

var t

const Plan := preload("res://tools/maps/eden/plan.gd")
const Walk := preload("res://tools/bunker/walk_route.gd")
const Stakes := preload("res://tools/maps/eden/stakes.gd")
const G := Plan.GROUND
const U := Plan.UPPER
const H := (G + U) * 0.5

## Waypoints are [x, y, z] local to the building.
const ROUTES := {
	"headquarters_loop": ["hq", [
		[14, 0.05, 19], [14, G, 14], [19.4, G, 14.2], [20.5, G, 12.6], [20.5, U, 3.4], [20.5, U, 0], [23.5, U, 1.5], [20.5, U, 1.0], [20.5, U, -3.4],
		[7.4, U, -3.3], [4, U, -3.3], [1.8, U, -3], [1.8, U, 0], [-30, U, 0], [-33.5, U, 0], [-33.5, U, 3.2], [-33.5, 0, 12.4],
		[-33.5, 0, 13.4], [-30, G, 13.4], [-29, G, 11], [-24.85, G, 4], [-24.3, G, 0], [-24.3, G, -3], [-22.8, G, -6], [-22.8, G, -11],
		[-20, G, -11], [-20, G, -9], [-16, G, -9], [-16, G, -11], [-13.7, G, -11], [-13.7, G, -3.5], [-10.2, G, -3.5], [-10.2, G, -12.8],
		[-6.5, G, -12.6], [-6, G, -11.6], [-3.5, G, -11.7], [3, G, -12.6], [4.8, G, -11], [7.4, 0.05, -11], [9.6, 0.05, -7], [14, 0.05, -6.8],
		[14, G, -3.5], [11, G, 2], [11, G, 5], [19, G, 1.5], [23, G, 1.5], [25.8, G, -1.5], [25.8, G, -5], [33.5, G, -9.6],
		[37.8, G, -9], [40.8, 0.0, -9], [40.8, 0.0, 4.65], [37.6, G, 4.65], [37.6, G, 3.6], [37.6, H, -1.2], [34.4, H, -1.2], [34.4, U, 3.8],
		[34.4, U, 4.4], [31, U, 4.3], [30, U, 4.5], [30, U, 9], [30, U, 4.5], [30, U, 3.7], [27.5, U, 3.8], [25.5, U, 3], [24.5, U, 0],
		[24.5, U, -5], [24.5, U, -3.8], [23.2, U, -3.8], [20.5, U, -4], [12, U, -3.5]]],
	"visitor_center_loop": ["vc", [
		[0, 0.05, 20.5], [0.5, G, 15], [0.5, G, 7], [-3, G, 4.5], [-7, G, 1.5], [-11.4, G, 0.7], [-15.2, 0.0, 0.7], [-15.2, 0.0, -15],
		[-8.7, G, -15], [-8.7, G, -11], [-5, G, -9], [0, G, -5], [4, G, -2.5], [8, G, -2.5], [8.3, G, -4], [8.3, G, -8], [9.8, G, -11], [9.8, G, -15]]],
	"conservatory_loop": ["gh", [
		[0, 0.05, -17], [0, 0.05, -9], [0, 0.05, -5.6], [4.8, 0.05, -3.8], [6.4, 0.05, -1.5], [6.4, 0.05, 0], [9.3, 0.05, 0], [9.3, 0.05, 6.8],
		[11.5, 0.05, 7], [11.5, 0.05, 9.4], [10.4, 0.05, 11], [3, 0.05, 11], [2, 0.05, 9], [0, 0.05, 6.8], [0, 0.05, 5.2], [-4, 0.05, 2.5],
		[-6.4, 0.05, 0], [-8.8, 0.05, 0], [-8.8, 0.05, 4], [-8.8, 0.05, 7.2], [-11.5, 0.05, 7.3], [-11.5, 0.0, 10]]],
	"conservatory_deck": ["gh", [
		[-8.75, 0.05, -2.5], [-8.75, 0.05, -4.2], [-8.75, 0.9, -6.4], [-8.75, 0.9, -6.9], [-14.3, 0.9, -6.9], [-14.3, 0.9, -6.2], [-14.3, 0.05, -3.6]]],
	"conservatory_breach": ["gh", [[-7.2, 0.0, -9], [-6.8, 0.0, -6.8], [-4.4, 0.05, -4.4]]],
}

func _raid() -> Raid:
	Profile.new_profile()
	var r := Raid.new()
	r.headless_test = true
	var cond := Raid.roll_conditions(3, [], "everglades")
	cond.insertion = "sw_grove"
	r.setup(cond)
	t.add_child(r)
	var start := Time.get_ticks_msec()
	while not r.started and Time.get_ticks_msec() - start < 180000:
		await t.get_tree().process_frame
	var map := r.get_world_3d().navigation_map
	while NavigationServer3D.map_get_closest_point(map, r.zone.player_spawn.origin).distance_to(r.zone.player_spawn.origin) > 2.0 and Time.get_ticks_msec() - start < 240000:
		await t.get_tree().physics_frame
	for e in r.infected + r.scavengers:
		e.queue_free()
	r.infected.clear()
	r.scavengers.clear()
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

func _origin(key: String) -> Vector3:
	var p: Vector2 = {"hq": Plan.HQ_AT, "vc": Plan.VC_AT, "gh": Plan.GH_AT}[key]
	return Vector3(p.x, 0, p.y)

func test_every_room_is_reachable() -> void:
	var r: Raid = await _raid()
	var map := r.get_world_3d().navigation_map
	var count := 0
	for id: String in r.zone.landmarks:
		if not id.begins_with("eden_"):
			continue
		count += 1
		var at: Vector3 = r.zone.landmarks[id]
		var path := _path(map, r.zone.player_spawn.origin, at)
		var end := path[path.size() - 1] if not path.is_empty() else Vector3.INF
		var flat := Vector2(end.x - at.x, end.z - at.z).length()
		t.check(flat < 1.4 and absf(end.y - at.y) < 0.7, "%s is reachable (path ends %.1f m away, %.1f m off in height)" % [id, flat, end.y - at.y])
	t.check(count > 40, "the campus placed its landmarks (%d)" % count)
	for title: String in ["Eden Headquarters", "Eden Visitor Center"]:
		var building: Node = r.zone.find_child(title, true, false)
		t.check(building != null and building.get_node_or_null("Occluder") is OccluderInstance3D, "%s hides what is behind its walls" % title)
	for e in r.zone.extractions:
		var path := _path(map, r.zone.player_spawn.origin, e.zone_pos())
		t.check(not path.is_empty() and path[path.size() - 1].distance_to(e.zone_pos()) < 4.0, "%s is still reachable" % e.display_name)
	await _end(r)

func test_the_records_can_be_read() -> void:
	var r: Raid = await _raid()
	var map := r.get_world_3d().navigation_map
	var found := {}
	for n: Node in r.zone.find_children("*", "Node3D", true, false):
		if not (n is RecordNote and String(n.record_id).begins_with("eden_")):
			continue
		var at: Vector3 = (n as Node3D).global_position
		found[n.record_id] = true
		t.check(RecordNote.RECORDS.has(n.record_id), "%s has a text" % n.record_id)
		# Within arm's reach of somewhere the survivor can stand.
		var near := NavigationServer3D.map_get_closest_point(map, at + Vector3.DOWN * 0.9)
		t.check(Vector2(near.x - at.x, near.z - at.z).length() < 1.6 and absf(at.y - near.y) < 1.8, "%s is within reach (%.1f m aside, %.1f m up)" % [n.record_id, Vector2(near.x - at.x, near.z - at.z).length(), at.y - near.y])
	t.eq(found.size(), 9, "the campus holds its records")
	await _end(r)

func test_the_survivor_walks_the_campus() -> void:
	var r: Raid = await _raid()
	var p := r.player
	for label: String in ROUTES:
		var origin := _origin(ROUTES[label][0])
		var points: Array = ROUTES[label][1]
		var first := origin + Vector3(points[0][0], points[0][1], points[0][2])
		p.global_position = first + Vector3.UP * 0.05
		p.velocity = Vector3.ZERO
		for i in 20:
			await t.get_tree().physics_frame
		var walk: RefCounted = Walk.new()
		var done := 0
		for i in range(1, points.size()):
			var to := origin + Vector3(points[i][0], points[i][1], points[i][2])
			if not await walk.walk(p, to, "%s %d" % [label, i], 900):
				break
			done += 1
		t.check(done == points.size() - 1, "%s walks through (%s)" % [label, "all %d legs" % done if walk.failures.is_empty() else walk.failures[0]])
		# A stuck run leaves the survivor wedged; the next route starts clean.
		p.intent_override.move = Vector2.ZERO
	await _end(r)

## Whether the interaction ray meets `target` from somewhere the survivor can stand.
func _usable(r: Raid, target: Node3D, centre: Vector3, half_height: float) -> bool:
	var map := r.get_world_3d().navigation_map
	var space := r.get_world_3d().direct_space_state
	for radius: float in [0.7, 1.0, 1.4, 1.8, 2.2]:
		for k in 24:
			var a := TAU * k / 24.0
			var at := centre + Vector3(cos(a) * radius, -half_height, sin(a) * radius)
			var feet := NavigationServer3D.map_get_closest_point(map, at)
			if Vector2(feet.x - at.x, feet.z - at.z).length() > 0.3 or absf(feet.y - at.y) > 1.3:
				continue
			var eye := feet + Vector3.UP * 1.55
			for up: float in [0.0, 0.8, -0.6]:
				var aim := centre + Vector3.UP * half_height * up
				var q := PhysicsRayQueryParameters3D.create(eye, eye + eye.direction_to(aim) * Player.INTERACT_RANGE, 1 | (1 << 4) | (1 << 6))
				var hit := space.intersect_ray(q)
				if not hit.is_empty() and hit.collider.get_meta("interactable", null) == target:
					return true
	return false

func _on_campus(p: Vector3) -> bool:
	return Plan.keeps_clear(Vector2(p.x, p.z), "")

func test_the_campus_can_be_searched() -> void:
	var r: Raid = await _raid()
	var found: Array = r.zone.containers.filter(func(c): return _on_campus(c.global_position))
	t.eq(found.size(), _search_count(), "every search point is placed")
	for c: LootContainer in found:
		var shape: CollisionShape3D = c.find_children("*", "CollisionShape3D", true, false)[0]
		var size: Vector3 = (shape.shape as BoxShape3D).size
		t.check(ItemDB.loot_tables.has(c.table_id), "%s rolls a real table" % c.label)
		t.check(_usable(r, c, shape.global_position, size.y * 0.5), "%s at %s can be searched" % [c.label, c.global_position])
	# The search boxes must not have buried a record.
	for n: Node in r.zone.find_children("*", "Node3D", true, false):
		if n is RecordNote and String(n.record_id).begins_with("eden_"):
			t.check(_usable(r, n, (n as Node3D).global_position, 0.1), "%s can be read" % n.record_id)
	await _end(r)

func _search_count() -> int:
	var n := Stakes.VEHICLES.size()
	for key in Stakes.SEARCH:
		n += Stakes.SEARCH[key].size()
	return n

func test_the_infected_stand_on_the_campus() -> void:
	var r: Raid = await _raid()
	var map := r.get_world_3d().navigation_map
	var placed: Array = r.zone.enemy_spawns.filter(func(s): return s.area == "eden")
	var wanted := 0
	for key in Stakes.SPAWNS:
		wanted += Stakes.SPAWNS[key].size()
	t.eq(placed.size(), wanted, "every campus spawn is placed")
	for s: Dictionary in placed:
		for at: Vector3 in [s.pos] + Array(s.patrol):
			var near := NavigationServer3D.map_get_closest_point(map, at)
			t.check(Vector2(near.x - at.x, near.z - at.z).length() < 0.4 and absf(near.y - at.y) < 0.6, "a campus %s stands on the navmesh at %s" % [s.kinds[0], at])
			for ins: Dictionary in r.zone.insertions:
				t.check(Vector2(at.x - ins.pos.x, at.z - ins.pos.z).length() >= 35.0, "%s at %s is clear of %s" % [s.kinds[0], at, ins.name])
	await _end(r)

func test_contaminated_air_infects() -> void:
	var r: Raid = await _raid()
	var p := r.player
	var cold: Vector3 = r.zone.landmarks.eden_hq_cold
	var clean: Vector3 = r.zone.landmarks.eden_hq_atrium
	t.check(Contamination.rate_at(t.get_tree(), cold + Vector3.UP) > 0.0, "the cold store is contaminated")
	for id: String in ["eden_hq_atrium", "eden_hq_corridor", "eden_hq_prep", "eden_vc_exhibit", "eden_hq_entry"]:
		t.eq(Contamination.rate_at(t.get_tree(), r.zone.landmarks[id] + Vector3.UP), 0.0, "%s is clean" % id)
	var gained := func(at: Vector3) -> float:
		p.global_position = at + Vector3.UP * 0.05
		p.velocity = Vector3.ZERO
		await t.get_tree().physics_frame
		var before: float = Profile.infection.activity
		p.condition._update_contamination(10.0)
		return Profile.infection.activity - before
	var bare: float = await gained.call(cold)
	t.check(bare > 3.0, "ten seconds in the cold store raises activity (%.1f)" % bare)
	t.check(p.condition.contaminated, "the survivor knows")
	p.loadout.slots["outer"] = ItemStack.create("cloth_hazmat")
	var suited: float = await gained.call(cold)
	t.check(suited > 0.0 and suited < bare * 0.3, "the CBRN suit keeps most of it out (%.1f)" % suited)
	var outside: float = await gained.call(clean)
	t.eq(outside, 0.0, "clean air infects nobody")
	await _end(r)
