extends RefCounted
## Eidolon traversal: in a real raid, the baked navmesh must lead from the surface
## spawn all the way to every key place on the surface, the upper floors and the
## substructure. A path that only gets near does not count. Also checks the ways out,
## the keys and their doors, and that the river holds water.

var t

## How close a path must end to its target.
const ARRIVE := 1.5

## [name, position on that floor]
const PLACES := [
	["garage ground", Vector3(296, 0.1, 50)],
	["garage first deck", Vector3(310, 3.46, 56)],
	["garage roof", Vector3(310, 6.86, 55)],
	["HQ lobby", Vector3(140, 0.06, 164)],
	["HQ courtyard", Vector3(139, 0.0, 112)],
	["HQ first floor west", Vector3(96, 4.56, 110)],
	["HQ boardroom", Vector3(139, 8.16, 80)],
	["HQ top floor east", Vector3(190, 8.16, 126)],
	["skybridge", Vector3(216.5, 4.56, 163.5)],
	["R&D prototype hall", Vector3(290, 0.06, 143)],
	["R&D first floor gallery", Vector3(312, 4.56, 172)],
	["R&D rack room", Vector3(253, 4.56, 144)],
	["security ops", Vector3(218, 0.06, 316)],
	["security monitor floor", Vector3(215, 4.26, 315)],
	["stair house", Vector3(292.4, 0.06, 107.6)],
	["foot of the stair", Vector3(292.4, -7.94, 101.5)],
	["stair landing", Vector3(309, -3.94, 104.5)],
	["ramp bay foot", Vector3(214, -7.0, 287)],
	["ramp lane", Vector3(115, -7.94, 287)],
	["cooling", Vector3(90, -7.94, 78)],
	["switchgear", Vector3(176, -7.94, 100.3)],
	["north service run", Vector3(260, -7.94, 87)],
	["stair run", Vector3(301, -7.94, 175)],
	["AI core west door", Vector3(124.5, -7.94, 162.7)],
	["AI core east door", Vector3(270.5, -7.94, 162.7)],
	["AI core south door", Vector3(204, -7.94, 195)],
	["AI core", Vector3(203, -7.94, 150)],
	["west corridor", Vector3(91, -7.94, 128)],
	["loot nook", Vector3(66, -7.94, 163)],
	["crawlway", Vector3(88.3, -7.94, 186)],
	["depot", Vector3(64, -7.94, 231)],
	["bottom lane", Vector3(250, -7.94, 248)],
	["security room", Vector3(148, -7.94, 214)],
	["security cache", Vector3(170, -7.94, 214)],
	["prototype room", Vector3(260, -7.94, 212)],
	["prototype observation", Vector3(283, -7.94, 186)],
	["substructure lift", Vector3(222, -7.94, 203.5)],
]
const KEYS := ["key_eidolon_cache", "key_eidolon_security", "key_eidolon_proto"]

func _arrives(map: RID, from: Vector3, to: Vector3, within: float) -> bool:
	# the whole route: map_get_path gives up after a few thousand polygons
	var q := NavigationPathQueryParameters3D.new()
	q.map = map
	q.start_position = NavigationServer3D.map_get_closest_point(map, from)
	q.target_position = NavigationServer3D.map_get_closest_point(map, to)
	q.path_search_max_polygons = 0
	var result := NavigationPathQueryResult3D.new()
	NavigationServer3D.query_path(q, result)
	var path := result.path
	if path.size() < 2:
		return false
	var end := path[path.size() - 1]
	return Vector2(end.x - to.x, end.z - to.z).length() <= within and absf(end.y - to.y) < 1.3

## The art transition (realism.gd): R&D, HQ and Security are finished by recipe ("realism": "auto"),
## and so is the substructure (contaminated, core and crawl finishes). R&D has 9 kit rooms on the ground floor, 7 above.
func test_pilot_rooms_are_kit_finished() -> void:
	var rd := (load("res://scenes/maps/eidolon/buildings/rd.tscn") as PackedScene).instantiate()
	var kits := rd.find_children("*", "MapKit", true, false)
	t.eq(kits.size(), 16, "sixteen kit rooms")
	for k: MapKit in kits:
		var names := k.items.map(func(i): return i[0])
		var open_top: bool = String(k.get_parent().name) == "L0Proto"    # nothing to hang a ceiling from
		t.check(k.items.size() >= 20, "%s has kit modules (%d)" % [k.get_parent().name, k.items.size()])
		t.check(open_top or names.any(func(n): return String(n).begins_with("kit_inst_ceiling") or String(n).begins_with("kit_ind_pipe")), "%s has a ceiling or services" % k.get_parent().name)
		t.check(names.any(func(n): return not String(n).begins_with("kit_")), "%s has kit props" % k.get_parent().name)
		t.check(k.items.all(func(i): return (i[2] as Dictionary).get("wear", "") == "abandoned" or (i[2] as Dictionary).get("variant", "") == "rusted"), "%s is worn as one area" % k.get_parent().name)
		var furniture := k.get_parent().find_children("*", "MapFurniture", false, false) + k.get_parent().find_children("*", "MapContainer", false, false)
		t.check(furniture.all(func(f): return f.remat == "abandoned" or f.name.begins_with("Fixture")), "%s furniture rematerialed" % k.get_parent().name)
	var leaves := rd.find_children("*", "MapDoor", true, false).filter(func(d): return d.kit_leaf != "")
	t.check(leaves.size() >= 4, "pilot doors take kit leaves (%d)" % leaves.size())
	var void_room := rd.find_children("*", "MapRoom", true, false).filter(func(r): return String(r.name) == "L1Proto")
	t.check(void_room.is_empty() or void_room[0].find_children("*", "MapKit", false, false).is_empty(), "the void above the prototype hall is not dressed")
	rd.free()
	for key in ["hq", "security", "stairhouse", "sub"]:
		var b := (load("res://scenes/maps/eidolon/buildings/%s.tscn" % key) as PackedScene).instantiate()
		t.check(not b.find_children("*", "MapKit", true, false).is_empty(), "%s is kit finished" % key)
		var doors := b.find_children("*", "MapDoor", true, false).filter(func(d): return d.kit_leaf != "")
		t.check(not doors.is_empty() or key == "stairhouse", "%s doors take kit leaves" % key)
		b.free()

func test_kit_rooms_have_a_lighting_identity() -> void:
	# LIGHTING_STANDARDS.md section 4: a finish decides its lamps' colour and pool, its glow and its grade.
	var rd := (load("res://scenes/maps/eidolon/buildings/rd.tscn") as PackedScene).instantiate()
	var lamps := rd.find_children("*Light*", "OmniLight3D", true, false).filter(func(l): return not String(l.name).contains("Practical"))
	t.check(lamps.size() > 10, "R&D has ceiling lamps (%d)" % lamps.size())
	var labs := lamps.filter(func(l): return String(l.name).begins_with("L1Labs") or String(l.name).begins_with("L0Labs"))
	for l: OmniLight3D in labs:
		t.check(l.light_color.g > l.light_color.r and l.light_color.b >= l.light_color.r - 0.05, "%s is cool and slightly green (%s)" % [l.name, l.light_color])
	var warm := lamps.filter(func(l): return String(l.name).contains("Shop") or String(l.name).contains("Workshop"))
	for l: OmniLight3D in warm:
		t.check(l.light_color.r >= l.light_color.b + 0.15, "%s is warm, a work space (%s)" % [l.name, l.light_color])
	var probes := rd.find_children("*", "ReflectionProbe", true, false)
	t.check(not probes.is_empty(), "big rooms have reflection probes (%d)" % probes.size())
	for pr: ReflectionProbe in probes:
		t.check(pr.interior and pr.box_projection and pr.update_mode == ReflectionProbe.UPDATE_ONCE, "%s is a box-fitted interior probe, captured once" % pr.name)
		t.check(pr.size.x * pr.size.z >= 29.0, "%s only for rooms worth one" % pr.name)
	# the practicals fade and cast no shadows
	for o: OmniLight3D in rd.find_children("*Practical*", "OmniLight3D", true, false):
		t.check(o.distance_fade_enabled and not o.shadow_enabled and o.omni_range <= 5.0, "%s is a small faded lamp" % o.name)
	# a room of the clean finish is graded by it, not by its recipe's contamination mood
	var moods := rd.find_children("*", "MapRoom", true, false).filter(func(r): return r.mood != "")
	t.check(not moods.is_empty() and moods.all(func(r): return r.mood == "clinical"), "kit labs grade clinical (%d rooms)" % moods.size())
	rd.free()

func test_room_mood_override_reaches_the_grade() -> void:
	var zone := Zone.new()
	var room := MapRoom.new()
	room.recipe = "lab"
	room.mood = "clinical"
	var plain := MapRoom.new()
	plain.recipe = "lab"
	room.emit(zone)
	plain.emit(zone)
	t.eq(zone.interior_rooms[0].mood, "clinical", "the room's own mood is carried")
	t.eq(zone.interior_rooms[1].mood, "", "no override keeps the recipe's mood")
	for r in [room, plain, zone]:
		r.free()

func test_every_place_is_reachable() -> void:
	Profile.save_path = "user://test_eidolon.save"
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
	var spawn := r.zone.player_spawn.origin
	while NavigationServer3D.map_get_closest_point(map, spawn).distance_to(spawn) > 2.0 and Time.get_ticks_msec() - start < 300000:
		await t.get_tree().physics_frame
	for p: Array in PLACES:
		t.check(_arrives(map, spawn, p[1], ARRIVE), "path reaches the %s" % p[0])
	for ins: Dictionary in r.zone.insertions:
		var ways := r.zone.extractions.filter(func(e): return not r.zone.powered_extracts.has(e) and _arrives(map, ins.pos, e.global_position, 6.5))
		t.check(ways.size() >= 2, "insertion %s reaches %d open extracts" % [ins.id, ways.size()])
	var lying := r.zone.find_children("*", "Node3D", true, false).filter(func(n): return n is LooseItem)
	for key: String in KEYS:
		var found := lying.filter(func(n): return n.stack.id == key)
		t.eq(found.size(), 1, "%s lies somewhere" % key)
		if found.size() == 1:
			var at: Vector3 = (found[0] as Node3D).global_position
			var near := NavigationServer3D.map_get_closest_point(map, at - Vector3(0, 0.9, 0))
			t.check(Vector2(near.x - at.x, near.z - at.z).length() < 2.2 and absf(near.y - at.y) < 1.8, "%s can be reached (%s)" % [key, at])
	var doors := r.zone.find_children("*", "Node3D", true, false).filter(func(n): return n is Door and n.locked)
	for key: String in KEYS:
		var fitted := doors.filter(func(d): return d.key_id == key).size()
		t.eq(fitted, 2 if key == "key_eidolon_proto" else 1, "doors locked to %s" % key)
	var water := r.zone.find_children("*", "Node3D", true, false).filter(func(n): return n is WaterBody)
	t.check(water.size() > 0, "the wetland holds water")
	r.queue_free()
	await t.get_tree().process_frame
