extends RefCounted
## What lies about outdoors on the Eidolon campus, who is there, what can be read and
## taken, and what the raid map prints. World metres. Called by build.gd.

const L := preload("res://tools/maps/eidolon/layout.gd")
const Specs := preload("res://tools/maps/eidolon/specs.gd")
const Gen := preload("res://tools/maps/everglades/gen.gd")

## [kind, x, z, yaw] or [kind, x, z, yaw, label, table] for searchable.
const PROPS := [
	# the road: the evacuation that stopped
	["car_rust", 212.0, 96.0, 4.0], ["hatchback", 216.5, 106.0, -82.0, "Staff Car", "vehicle"], ["car_rust", 211.5, 138.0, 188.0],
	["bus", 217.0, 196.0, 9.0], ["car_burnt", 213.0, 213.0, -24.0], ["jersey", 211.0, 226.0, 74.0], ["jersey", 216.5, 229.0, 98.0],
	["car_rust", 226.0, 227.0, 92.0], ["fuel_tanker", 262.0, 232.5, 8.0, "Fuel Tanker", "vehicle"], ["car_rust", 276.5, 283.0, 176.0],
	["military_truck", 281.5, 306.0, 82.0, "Checkpoint Truck", "military_crate"], ["jersey", 274.0, 322.0, 90.0], ["jersey", 282.0, 316.0, 80.0],
	["traffic_cone", 277.0, 327.0, 0.0], ["traffic_cone", 281.0, 330.0, 0.0], ["car_rust", 280.0, 346.0, 200.0],
	["delivery_van", 226.0, 80.0, 66.0, "Courier Van", "vehicle"], ["car_rust", 213.5, 60.0, 2.0],
	# headquarters forecourt and west lane
	["jersey", 128.0, 178.0, 0.0], ["jersey", 152.0, 178.0, 0.0], ["car_rust", 118.0, 184.0, 78.0], ["car_burnt", 170.0, 182.0, 104.0],
	["trash_bags", 134.0, 174.0, 20.0], ["boxes", 148.0, 173.5, 35.0], ["dumpster", 75.0, 96.0, 90.0], ["pickup_truck", 73.0, 140.0, 94.0, "Facilities Pickup", "vehicle"],
	["garbage_pile", 76.0, 101.0, 0.0],
	# the garage apron
	["pickup_truck", 244.0, 76.0, 12.0, "Pickup Truck", "vehicle"], ["car_rust", 268.0, 81.0, -64.0], ["pallet_stack", 322.0, 74.0, 20.0],
	["barrel", 325.0, 76.0, 0.0], ["jersey", 300.0, 86.0, 0.0],
	# around the stair house
	["jersey", 289.0, 114.0, 0.0], ["sandbags", 288.0, 102.0, 90.0], ["metal_crate", 314.0, 108.0, 25.0, "Access Crate", "crate"],
	# R&D yard
	["forklift", 336.0, 148.0, -30.0], ["pallet_stack", 338.0, 160.0, 10.0], ["metal_crate", 332.0, 190.0, 20.0, "Yard Crate", "crate"],
	["truck_box", 332.0, 203.0, 4.0], ["barrel", 331.0, 128.0, 0.0], ["debris", 340.0, 176.0, 60.0], ["pallet_stack", 296.0, 223.0, 35.0],
	["dumpster", 322.0, 223.0, 0.0],
	# the security compound
	["watch_post", 244.0, 272.0, 180.0], ["watch_post", 259.0, 343.0, -90.0], ["sandbags", 250.0, 329.0, 90.0], ["sandbags", 250.0, 337.0, 90.0],
	["military_truck", 254.0, 300.0, 100.0, "Motor Pool Truck", "military_crate"], ["car_rust", 252.0, 312.0, 84.0], ["pickup_truck", 253.0, 321.0, -96.0, "Patrol Pickup", "vehicle"],
	["searchlight", 247.0, 296.0, 120.0], ["jersey", 214.0, 297.0, 0.0], ["jersey", 224.0, 297.5, 4.0],
	# scavengers' camp in the field
	["tarp_shelter", 128.0, 262.0, 20.0], ["campfire", 132.0, 266.0, 0.0], ["scavenger_tent", 122.0, 270.0, -30.0], ["supply_stash", 126.0, 259.0, 0.0, "Camp Stash", "survivor_stash"],
	["trash_bags", 137.0, 268.0, 0.0],
	# cover across the open field
	["car_burnt", 172.0, 236.0, 36.0], ["vehicle_chassis", 190.0, 282.0, -50.0],
]

## [kind, x, z, size m, direction].
const MARKS := [
	["oil", 213.0, 138.0, 1.8, -1], ["scorch", 213.0, 213.0, 2.6, -1], ["blood", 214.0, 227.0, 1.0, 90], ["drag", 217.0, 233.0, 1.3, 10],
	["oil", 262.0, 232.0, 2.2, -1], ["blood", 277.0, 322.0, 0.9, -1], ["scorch", 172.0, 236.0, 2.4, -1], ["oil", 254.0, 312.0, 1.4, -1],
	["puddle", 142.0, 180.0, 2.4, -1], ["crack", 214.0, 120.0, 1.8, 0], ["blood", 132.0, 262.0, 0.9, -1], ["stain", 332.0, 150.0, 1.5, -1],
	["oil", 244.0, 77.0, 1.3, -1], ["puddle", 279.0, 262.0, 2.8, -1], ["blood", 140.0, 172.2, 1.1, 180],
]

## [table, x, z, chance]
const LOOSE := [
	["loose_med", 215.0, 197.5, 0.4], ["loose_ammo", 249.0, 331.0, 0.5], ["loose_tech", 337.0, 151.0, 0.45], ["loose_valuable", 118.5, 186.0, 0.3],
	["loose_ammo", 131.0, 264.0, 0.5], ["loose_med", 121.0, 268.0, 0.4], ["loose_tech", 322.0, 75.0, 0.45], ["loose_ammo", 276.0, 306.0, 0.4],
	["loose_valuable", 227.0, 81.5, 0.35], ["loose_tech", 315.0, 110.0, 0.4],
]

## [x, z, kinds, chance, patrol offsets, area]
const SPAWNS := [
	[139.0, 111.0, ["drifter"], 0.65, [[10.0, 8.0], [-12.0, 12.0]], "hq_court"],
	[152.0, 182.0, ["drifter"], 0.5, [[-34.0, 0.0]], "forecourt"],
	[214.0, 126.0, ["drifter"], 0.5, [[0.0, 42.0]], "road"],
	[280.0, 170.0, ["stalker"], 0.55, [], "rd_court"],
	[338.0, 182.0, ["scavenger"], 0.6, [[0.0, 24.0], [0.0, -26.0]], "rd_yard"],
	[252.0, 318.0, ["scavenger"], 0.75, [[0.0, -40.0]], "compound"],
	[222.0, 278.0, ["scavenger"], 0.5, [[20.0, 0.0]], "compound"],
	[168.0, 262.0, ["drifter"], 0.45, [[16.0, 22.0], [-24.0, 10.0]], "field"],
	[100.0, 238.0, ["stalker"], 0.4, [], "wetland"],
	[296.0, 82.0, ["drifter"], 0.45, [[24.0, 0.0]], "garage"],
	[279.0, 294.0, ["drifter"], 0.4, [[0.0, 36.0]], "south_road"],
	[88.0, 195.0, ["drifter"], 0.4, [], "wetland"],
]

## [record id, model, position, yaw]
const RECORDS := [
	["eidolon_evac", "board", Vector3(175.0, 1.55, 103.4), 0.0],
	["eidolon_lockdown", "terminal", Vector3(215.0, 0.84, 334.0), -90.0],
]

const POIS := [
	["Eidolon HQ", 140.0, 111.0], ["R&D", 280.0, 172.0], ["Parking Garage", 282.0, 47.0], ["Security Operations", 222.0, 320.0],
	["Substructure Access", 301.0, 104.0], ["Ramp Bay", 232.0, 287.0], ["Wetland", 60.0, 270.0], ["West Treeline", 26.0, 122.0],
]

func build(parent: Node3D) -> void:
	var props := Gen.group(parent, "Props")
	var loot := Gen.group(parent, "Loot")
	var i := 0
	for def: Array in PROPS:
		i += 1
		var kind: String = def[0]
		var xf := Gen.at(Vector3(def[1], 0.0, def[2]), def[3])
		var node_name := "%s%d" % [kind.to_pascal_case(), i]
		if def.size() > 4:
			Gen.piece(loot, "map_container", node_name, xf, {"kind": kind, "label": def[4], "table": def[5]})
		else:
			Gen.piece(props, "map_prop", node_name, xf, {"kind": kind, "solid": kind != "campfire"})
	_compound(parent)
	_streetlights(parent)
	_keys(loot)
	_marks(parent)
	_loose(loot)
	_spawns(parent)
	_records(parent)
	_map_data(parent)
	print("BUILD dressing: %d outdoor props" % i)

## The security compound's fence, with a gap on every side.
func _compound(parent: Node3D) -> void:
	var holder := Gen.group(parent, "CompoundFence")
	var r: Rect2 = L.COMPOUND
	var runs := [
		[Vector2(r.position.x, r.position.y), Vector2(236.0, r.position.y)], [Vector2(246.0, r.position.y), Vector2(r.end.x, r.position.y)],
		[Vector2(r.end.x, r.position.y), Vector2(r.end.x, 327.0)], [Vector2(r.end.x, 337.0), Vector2(r.end.x, r.end.y)],
		[Vector2(r.position.x, r.end.y), Vector2(222.0, r.end.y)], [Vector2(230.0, r.end.y), Vector2(r.end.x, r.end.y)],
		[Vector2(r.position.x, r.position.y), Vector2(r.position.x, 297.0)], [Vector2(r.position.x, 306.0), Vector2(r.position.x, r.end.y)],
	]
	var n := 0
	for run: Array in runs:
		var a: Vector2 = run[0]
		var b: Vector2 = run[1]
		var count := ceili(a.distance_to(b) / 8.0)
		for k in count:
			n += 1
			Gen.piece(holder, "map_fence", "Fence%d" % n, Gen.at(Vector3(a.x, 0, a.y).lerp(Vector3(b.x, 0, b.y), float(k) / count), -rad_to_deg((b - a).angle())),
				{"length": a.distance_to(b) / count, "height": 2.8})

## Streetlights along the road and forecourts; about one in three still burns.
func _streetlights(parent: Node3D) -> void:
	var holder := Gen.group(parent, "Streetlights")
	# [x, z, yaw]: the lamp arm reaches towards local +Z
	var posts := [
		[208.4, 92.0, 90.0], [219.6, 118.0, -90.0], [208.4, 148.0, 90.0], [219.6, 180.0, -90.0], [208.4, 205.0, 90.0],
		[236.0, 224.6, 180.0], [258.0, 235.8, 0.0], [272.8, 258.0, 90.0], [285.2, 286.0, -90.0], [272.8, 318.0, 90.0], [285.2, 346.0, -90.0],
		[244.0, 90.0, 180.0], [300.0, 90.0, 180.0], [108.0, 188.0, 180.0], [176.0, 188.0, 180.0], [345.0, 216.0, -90.0],
	]
	for i in posts.size():
		var p: Array = posts[i]
		Gen.piece(holder, "map_prop", "Lamp%d" % i, Gen.at(Vector3(p[0], 0, p[1]), p[2]), {"kind": "streetlight_lit" if i % 3 == 1 else "streetlight"})

## The three keys, each lying where its owner left it.
func _keys(parent: Node3D) -> void:
	var keys := [
		["key_eidolon_cache", Vector3(Specs.BOARD_TABLE.x, 8.1 + 0.06 + 1.04, Specs.BOARD_TABLE.y)],
		["key_eidolon_security", Vector3(Specs.OPS_DESK.x + 0.3, 0.06 + 0.8, Specs.OPS_DESK.y)],
		["key_eidolon_proto", Vector3(Specs.PROTO_BENCH.x - 0.5, 0.06 + 0.96, Specs.PROTO_BENCH.y)],
	]
	for i in keys.size():
		Gen.piece(parent, "map_loose", "Key%d" % i, Gen.at(keys[i][1]), {"item": keys[i][0], "chance": 1.0})

func _marks(parent: Node3D) -> void:
	var holder := Gen.group(parent, "Marks")
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	for i in MARKS.size():
		var def: Array = MARKS[i]
		Gen.piece(holder, "map_mark", "Mark%d" % i, Gen.at(Vector3(def[1], 0.0, def[2])), {"kind": def[0], "size": def[3], "direction": def[4], "seed_state": rng.randi()})

func _loose(parent: Node3D) -> void:
	for i in LOOSE.size():
		var def: Array = LOOSE[i]
		Gen.piece(parent, "map_loose", "Loose%d" % i, Gen.at(Vector3(def[1], 0.08, def[2])), {"item": def[0], "chance": def[3]})

func _spawns(parent: Node3D) -> void:
	var holder := Gen.group(parent, "Spawns")
	for i in SPAWNS.size():
		var def: Array = SPAWNS[i]
		var patrol := PackedVector3Array()
		for q: Array in def[4]:
			patrol.append(Vector3(q[0], 0.0, q[1]))
		Gen.piece(holder, "map_spawn", "Spawn%d" % i, Gen.at(Vector3(def[0], 0.05, def[1])),
			{"kinds": PackedStringArray(def[2]), "chance": def[3], "patrol": patrol, "area": def[5]})

func _records(parent: Node3D) -> void:
	var holder := Gen.group(parent, "Records")
	for i in RECORDS.size():
		var def: Array = RECORDS[i]
		Gen.piece(holder, "map_record", "Record%d" % i, Gen.at(def[2], def[3]), {"record_id": def[0], "model": def[1]})

## Raid-map data: roads, water and place names. Buildings name themselves.
func _map_data(parent: Node3D) -> void:
	var holder := Gen.group(parent, "MapData")
	for r: Array in L.roads():
		Gen.piece(holder, "map_path", "Road" + r[0], Transform3D.IDENTITY, {"points": PackedVector2Array(r[2]), "width": r[1], "color": L.MAP_ROAD})
	var paving := L.paving()
	for i in paving.size():
		var rect: Rect2 = paving[i][0]
		Gen.piece(holder, "map_region", "Paving%d" % i, Gen.at(Vector3(rect.get_center().x, 0, rect.get_center().y)), {"type": "area", "size": rect.size, "title": "", "color": Color(L.MAP_PAVING, 0.5)})
	var shore := PackedVector2Array(L.water())
	shore.append(shore[0])
	Gen.piece(holder, "map_path", "Shore", Transform3D.IDENTITY, {"points": shore, "width": 5.0, "color": L.MAP_WATER})
	for i in POIS.size():
		var p: Array = POIS[i]
		Gen.piece(holder, "map_poi", "Poi%d" % i, Gen.at(Vector3(p[1], 0.0, p[2])), {"title": p[0]})
