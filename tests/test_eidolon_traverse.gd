extends RefCounted
## Eidolon greybox traversal: the baked navmesh must reach every key location —
## surface POIs, all three AI core entrances, the crawlway, the cache, the security
## room, the prototype room, the depot and both extract decks — from the surface
## spawn. Uses a real raid so conditions and nav bake match play.

var t

## [name, position]. The underground points sit on their rooms' floors.
const PLACES := [
	["garage deck", Vector3(410, 0.5, 65)],
	["HQ lobby", Vector3(150, 0.5, 155)],
	["R&D hall", Vector3(370, 0.5, 239)],
	["security ops", Vector3(320, 0.5, 419)],
	["garage pit floor", Vector3(343, -6.5, 92)],
	["stair entry", Vector3(320, -6.5, 92)],
	["stair run", Vector3(320, -6.5, 160)],
	["east run", Vector3(300, -6.5, 160)],
	["AI core", Vector3(220, -6.5, 150)],
	["cooling", Vector3(120, -6.5, 78)],
	["west lane", Vector3(75, -6.5, 150)],
	["crawlway", Vector3(120, -6.5, 151.5)],
	["depot", Vector3(75, -6.5, 230)],
	["bottom lane", Vector3(220, -6.5, 220)],
	["security room", Vector3(175, -6.5, 237)],
	["cache", Vector3(215, -6.5, 237)],
	["proto room", Vector3(272, -6.5, 237)],
	["sub lift extract", Vector3(210, -6.5, 195)],
	["depot ramp foot", Vector3(57, -6.5, 272)],
]

func test_every_place_is_reachable() -> void:
	Profile.new_profile()
	var r := Raid.new()
	r.headless_test = true
	r.setup(Raid.roll_conditions(1, [], "eidolon"))
	t.add_child(r)
	var start := Time.get_ticks_msec()
	while not r.started and Time.get_ticks_msec() - start < 180000:
		await t.get_tree().process_frame
	t.check(r.started, "raid started")
	var map := r.get_world_3d().navigation_map
	while NavigationServer3D.map_get_closest_point(map, r.zone.player_spawn.origin).distance_to(r.zone.player_spawn.origin) > 2.0 and Time.get_ticks_msec() - start < 300000:
		await t.get_tree().physics_frame
	var spawn := r.zone.player_spawn.origin
	var missed := []
	for p in PLACES:
		var path := NavigationServer3D.map_get_path(map, spawn, p[1], true)
		var len := 0.0
		for i in path.size() - 1:
			len += path[i].distance_to(path[i + 1])
		if path.size() < 2 or len > 900.0:
			missed.append("%s (%.0f m path)" % [p[0], len])
	for m in missed:
		print("  unreachable: ", m)
	t.eq(missed.size(), 0, "every key place is reachable from the spawn")
	r.queue_free()
	await t.get_tree().process_frame
