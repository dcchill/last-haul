extends RefCounted
## Outdoor set dressing and encounter data for the Everglades, in plan pixels.
## Yaw is in degrees: 0 faces south (+Z), 90 east.

const Gen := preload("res://tools/maps/everglades/gen.gd")
const L := preload("res://tools/maps/everglades/layout.gd")

## The warehouse yard: gravel hardstanding, kept clear of vegetation.
const YARD := [[-6, 640], [316, 640], [330, 700], [328, 948], [-6, 950]]

## [name, bank x, y, direction x, y, length m, width m].
const DOCKS := [
	["AirboatLanding", 1408, 1236, -57, 82, 8.0, 3.2],
	["RangerDock", 770, 886, -20, -100, 6.0, 2.4],
	["NorthCampDock", 622, 424, 10, 100, 4.0, 2.4],
	["BoatShedDock", 1052, 905, -75, 66, 6.5, 2.8],
	["MarinaPier", 690, 190, 62, -78, 15.0, 2.6],
]
const TOWER := [52, 668]

## Deck cargo per wreck: [prop, fraction of half length (+ bow), fraction of half beam
## (+ landward), yaw, then label and loot table if searchable].
const CARGO := {
	"Trawler": [
		["crate_mil", 0.52, -0.3, 20, "Ship's Locker", "weapon_crate"], ["food_cooler", 0.0, -0.62, 85, "Fish Cooler", "food_supply"],
		["barrel", 0.34, -0.55, 0], ["barrel", 0.42, -0.5, 0], ["crab_trap", -0.1, -0.6, 10], ["crab_trap", 0.52, 0.28, 44],
		["boxes", -0.8, -0.35, 5], ["buoy", 0.68, -0.2, 0],
	],
	"IslandBoat": [
		["duffel_bag", 0.46, -0.2, 30, "Waterlogged Duffel", "survivor_stash"], ["tool_box", -0.05, -0.55, 10, "Tool Box", "tool_kit"],
		["barrel", 0.36, -0.45, 0], ["crab_trap", 0.16, -0.58, 70], ["pallet", 0.55, 0.15, 12],
	],
	"Workboat": [
		["gun_safe", 0.46, -0.28, -90, "Captain's Safe", "gun_safe"], ["metal_crate", 0.02, -0.5, 8, "Freight Crate", "crate"],
		["barrel", 0.62, 0.1, 0], ["pallet_stack", -0.3, -0.35, 20], ["buoy", 0.32, -0.6, 0],
	],
}

## [id, x, y, look x, look y].
const INSERTIONS := [
	["sw_grove", 32, 1314, 283, 1198],
	["highway_north", 92, 372, 300, 575],
	["highway_south", 1124, 1424, 900, 1240],
	["north_beach", 766, 234, 560, 300],
	["se_grove", 1498, 1136, 1300, 1040],
]
## [id, beacon x, y, zone x, y, title, countdown s, noise m, raid condition].
const EXTRACTIONS := [
	["highway_north_exit", 34, 318, 62, 340, "North Highway Roadblock", 12.0, 45.0, "exit_north"],
	["highway_south_exit", 1182, 1474, 1162, 1450, "South Highway Roadblock", 12.0, 45.0, "exit_south"],
	["airboat_landing", 1414, 1243, 1414, 1228, "Airboat Landing", 15.0, 80.0, "airboat"],
]
## Positions tests walk between: both banks of every crossing, and the island.
const LANDMARKS := [
	["footbridge_west_a", 281, 463], ["footbridge_west_b", 399, 341],
	["footbridge_east_a", 962, 1108], ["footbridge_east_b", 1088, 996],
	["highway_bridge_a", 450, 858], ["highway_bridge_b", 578, 1018],
	["ford_island_north_a", 571, 410], ["ford_island_north_b", 580, 474],
	["ford_island_south_a", 616, 574], ["ford_island_south_b", 566, 660],
	["ford_island_east_a", 722, 604], ["ford_island_east_b", 794, 576],
	["ford_east_a", 1272, 1354], ["ford_east_b", 1372, 1208],
	["island", 640, 505],
]
## [name, x, y, width px, height px].
const PLACES := [
	["Gulf Cold Storage", 160, 800, 340, 330], ["North Camp", 520, 255, 520, 270], ["Heron Island", 630, 535, 240, 180],
	["East Camp", 1150, 790, 560, 640], ["Ranger Station", 820, 985, 300, 250], ["South Palms", 612, 1454, 900, 300],
]

## Outdoor props: [kind, x, y, yaw] and, if searchable, label and loot table.
const PROPS := [
	# warehouse yard: freight waiting for trucks that never left
	["shipping_container", 122, 668, 92], ["shipping_container", 194, 664, 88], ["shipping_container", 262, 676, 76],
	["shipping_container", 246, 902, 93], ["shipping_container", 288, 878, 64],
	["military_truck", 324, 724, 4, "Supply Truck", "military_crate"], ["delivery_van", 316, 905, 78, "Delivery Van", "vehicle"],
	["forklift", 316, 790, 152], ["pallet_stack", 312, 760, 10], ["pallet_stack", 317, 752, 100], ["pallet_stack", 309, 836, 40],
	["pallet", 322, 842, -20], ["ammo_pallet", 306, 772, 8], ["floodlight", 316, 694, -40], ["floodlight", 235, 928, 170],
	["dumpster", 232, 862, 90, "Dumpster", "scrap_bin"], ["barrel", 308, 706, 0], ["barrel", 312, 711, 0], ["barrel", 305, 712, 0],
	["generator", 226, 884, 5], ["fuel_tank", 40, 940, 90], ["water_tank", 250, 945, 0], ["jersey", 322, 668, 20], ["jersey", 318, 656, 65],
	["#metal_crate", 150, 678, 12, "Yard Crate", "crate"], ["#crate_mil", 224, 666, 70, "Military Crate", "military_crate"],
	# highway camp and roadblocks
	["jersey", 38, 342, -35], ["jersey", 48, 330, -52], ["sandbags", 64, 318, -40], ["tent_mil", 76, 292, 52], ["searchlight", 30, 350, 130],
	["jersey", 1160, 1470, 62], ["jersey", 1175, 1455, 48], ["sandbags", 1146, 1486, 55], ["sandbags", 1206, 1458, 48], ["floodlight", 1210, 1470, -120],
	# north camp
	["crab_trap", 468, 142, 20], ["crab_trap", 473, 147, 55], ["crab_trap", 470, 150, 5], ["fishing_net_rack", 470, 170, -32],
	["skiff", 745, 258, 48], ["skiff", 516, 392, -58], ["barrel", 640, 340, 0], ["pallet_stack", 700, 302, 30], ["picket_fence", 470, 285, 34],
	["utility_pole", 440, 252, 20], ["utility_pole", 628, 342, 30], ["trash_bags", 527, 352, 10], ["propane_cylinder", 520, 340, 0],
	["lawn_chair", 612, 345, 200], ["lawn_chair", 620, 350, 170], ["pickup_truck", 300, 188, 52, "Pickup Truck", "vehicle"], ["utility_trailer", 336, 205, 40],
	["outboard_motor", 736, 244, 15], ["buoy", 752, 252, 0], ["buoy", 757, 246, 0],
	# east camp
	["crab_trap", 862, 505, 10], ["fishing_net_rack", 1062, 532, 78], ["skiff", 1262, 640, 128], ["skiff", 948, 812, 40],
	["car_rust", 944, 590, 12, "Rusted Car", "vehicle"], ["hatchback", 1070, 880, -55, "Hatchback", "vehicle"], ["utility_trailer", 1180, 880, -62],
	["trash_bags", 982, 590, 0], ["garbage_pile", 1078, 702, 30], ["water_tank", 1085, 610, 0], ["picket_fence", 952, 750, 62], ["picket_fence", 962, 766, 62],
	["barrel", 1170, 820, 0], ["barrel", 1176, 826, 0], ["pallet_stack", 1196, 858, 25], ["propane_cylinder", 1238, 936, 0],
	["utility_pole", 1004, 640, 0], ["utility_pole", 1070, 840, -40], ["utility_pole", 1215, 1022, -75],
	["lawn_chair", 1352, 1060, -20], ["lawn_chair", 1364, 1056, 25], ["campfire", 1360, 1072, 0], ["bench", 1300, 1048, -26],
	["swing_set", 905, 590, 60], ["pickup_truck", 1252, 1070, 78, "Pickup Truck", "vehicle"], ["suitcase", 1112, 946, 40],
	["suitcase", 1108, 953, -20], ["shopping_cart", 1096, 962, 75],
	# ranger station
	["car_white", 690, 975, 8, "Ranger Car", "vehicle"], ["ambulance", 748, 1090, -22, "Ambulance", "ambulance"], ["tent_mil", 880, 1078, -26],
	["cot", 896, 1062, 64], ["body_bag", 906, 1070, 70], ["body_bag", 912, 1076, 58], ["flag_pole", 724, 1020, 0], ["generator", 934, 1040, 62],
	["sandbags", 712, 1062, 80], ["notice_board", 726, 1054, 96], ["utility_pole", 728, 1130, -14], ["skiff", 742, 884, 4],
	# bridge approaches: what people dropped on the way to a boat
	["suitcase", 966, 1100, 20], ["boxes", 995, 1108, 75], ["car_burnt", 806, 1212, -42],
	# island camp
	["tarp_shelter", 668, 538, 25], ["campfire", 652, 548, 0], ["bedroll", 664, 534, 100], ["crab_trap", 642, 534, 30],
	# airboat landing
	["barrel", 1436, 1240, 0], ["barrel", 1441, 1245, 0], ["#metal_crate", 1386, 1222, 35, "Dock Crate", "crate"],
	# the three plan loot spots outdoors
	["#weapon_case", 622, 517, 24, "Hidden Weapon Case", "weapon_crate"], ["#buried_cache", 1408, 675, 40, "Buried Cache", "high_security"],
	["driftwood", 1396, 668, 35], ["driftwood", 1422, 688, -60], ["crab_trap", 1417, 665, 15],
	# building aprons: cover on the approaches and the outdoor half of each story
	# cold_store: loading line on the dock doors, a post outside the canteen
	["pallet_stack", 314, 733, 0], ["pallet_stack", 315, 740, 10], ["crate", 313, 809, 25], ["jersey", 321, 783, 0],
	["sandbags", 145, 687, 0], ["pallet_stack", 221, 689, 30], ["sandbags", 191, 955, 0], ["barrel", 206, 937, 0],
	["barrel", 25, 940, 0], ["cable_spool", 1, 831, 90],
	# gulf_lodge: cars nosed in by people who meant to leave by boat
	["car_white", 1282, 999, -18], ["car_green", 1326, 1014, -32], ["utility_trailer", 1371, 1050, -12], ["suitcase", 1298, 989, 4],
	["suitcase", 1300, 992, -41], ["sandbags", 1391, 1057, -26], ["dumpster", 1226, 912, -26], ["trash_bags", 1235, 916, -6],
	# ranger_station: the triage queue, and those carried out
	["sandbags", 780, 1012, -26], ["sandbags", 807, 1022, -26], ["cot", 828, 1045, 64], ["jersey", 760, 1004, 64],
	["body_bag", 939, 1040, 64], ["body_bag", 937, 1047, 58], ["barrel", 826, 913, -26], ["pallet_stack", 884, 940, -6],
	# boat_shed: hulls waiting on the hard
	["skiff", 1067, 811, 19], ["pallet_stack", 1051, 778, -51], ["barrel", 1087, 835, -61], ["outboard_motor", 1089, 840, 99],
	["crate", 1067, 747, -46], ["cable_spool", 1098, 728, 19], ["scrap_metal_heap", 1180, 857, -61],
	# bunkhouse: wash line and boots outside
	["drying_rack", 978, 641, -84], ["bench", 984, 684, -84], ["barrel", 1004, 619, -84], ["pallet_stack", 1039, 726, -44],
	["boxes", 1055, 644, -74],
	# family_cabin: the car half packed
	["hatchback", 944, 462, -45], ["suitcase", 940, 473, -15], ["boxes", 932, 459, -75], ["crab_trap", 903, 549, -55],
	["drying_rack", 887, 531, -45], ["barrel", 936, 553, -55],
	# cook_shack: seating out front, bins behind
	["lawn_chair", 562, 262, -12], ["lawn_chair", 590, 277, -62], ["propane_cylinder", 607, 324, -32], ["dumpster", 536, 332, -32],
	["crate", 571, 353, -17],
	# wreck_net_shed: a hull the storm threw up
	["driftwood", 962, 544, -46], ["crab_trap", 999, 498, -76], ["barrel", 1036, 548, -76],
	# wreck_smokehouse: what was dragged clear of the fire
	["barrel", 873, 646, -28], ["pallet_stack", 916, 707, -13], ["scrap_metal_heap", 965, 681, -28],
	# wreck_tip_shack: storm wrack
	["driftwood", 351, 176, -75], ["crate", 350, 117, -15], ["buoy", 393, 181, -55],
	# wreck_roadside_shack: the empty forecourt
	["jersey", 125, 236, 39], ["barrel", 138, 264, -51], ["barrel", 139, 268, -51], ["barrel", 78, 249, -51],
]

## Abandoned traffic: [kind, distance along the highway m, offset m, extra yaw, label, table].
const TRAFFIC := [
	["car_rust", 62.0, -2.7, 4, "", ""], ["pickup_truck", 96.0, 2.6, 188, "Pickup Truck", "vehicle"], ["car_white", 104.0, -2.4, -9, "", ""],
	["delivery_van", 151.0, -2.9, 12, "Delivery Van", "vehicle"], ["car_burnt", 160.0, 1.4, 62, "", ""], ["bus", 232.0, 2.9, 183, "", ""],
	["car_green", 247.0, -2.5, 2, "Car Trunk", "vehicle"], ["military_truck", 318.0, -2.7, -4, "Supply Truck", "military_crate"],
	["car_red", 352.0, 2.4, 176, "", ""], ["ambulance", 398.0, -2.2, 14, "Ambulance", "ambulance"], ["car_rust", 414.0, 2.8, 201, "", ""],
]

## [x, y, kinds, chance, patrol points in px, area].
const SPAWNS := [
	[300, 668, ["drifter"], 0.8, [[318, 740], [316, 830]], "yard"], [250, 690, ["brute"], 0.5, [], "yard"], [180, 960, ["drifter"], 0.6, [[300, 952]], "yard"],
	[322, 880, ["stalker"], 0.5, [], "yard"], [230, 580, ["drifter"], 0.6, [[180, 540]], "road"],
	[345, 540, ["drifter"], 0.55, [[430, 700], [480, 830]], "highway"], [610, 1055, ["drifter"], 0.6, [[700, 1130], [830, 1220]], "highway"],
	[900, 1290, ["stalker"], 0.5, [[1020, 1360]], "highway"], [180, 462, ["drifter"], 0.4, [[300, 572]], "highway"],
	[430, 280, ["drifter"], 0.7, [[500, 250], [600, 296]], "north_camp"], [700, 345, ["drifter"], 0.6, [], "north_camp"],
	[300, 160, ["stalker"], 0.45, [[430, 220]], "north_camp"], [690, 260, ["drifter"], 0.5, [[760, 290]], "north_camp"],
	[960, 480, ["drifter"], 0.7, [[990, 640], [1000, 720]], "east_camp"], [1100, 900, ["drifter"], 0.7, [[1180, 990], [1300, 1030]], "east_camp"],
	[860, 640, ["stalker"], 0.5, [], "east_camp"], [1200, 760, ["drifter"], 0.55, [[1120, 700]], "east_camp"],
	[1330, 880, ["drifter"], 0.5, [], "east_camp"], [1390, 1075, ["brute"], 0.3, [], "east_camp"], [1130, 560, ["drifter"], 0.45, [[1300, 690]], "beach"],
	[1560, 830, ["stalker"], 0.35, [], "beach"], [720, 1020, ["drifter"], 0.65, [[760, 1140]], "ranger"], [900, 1090, ["drifter"], 0.5, [], "ranger"],
	[640, 490, ["stalker"], 0.55, [[700, 560]], "island"], [560, 700, ["drifter"], 0.45, [[640, 740]], "wedge"],
	[252, 1454, ["drifter"], 0.4, [[372, 1450]], "south_woods"], [760, 1330, ["stalker"], 0.35, [], "south_woods"],
	[1290, 1105, ["drifter"], 0.45, [[1420, 1150]], "se_woods"],
]

## Scavengers: [node name, world x, world z, area, squad]. Always present, in pairs.
const SCAVS := [
	["ScavNorth1", -115.375, -113.5, "north_camp", "everglades_north_alpha"],
	["ScavNorth2", -109.375, -108.5, "north_camp", "everglades_north_alpha"],
	["ScavNorth3", -45.375, -104.25, "north_camp", "everglades_north_bravo"],
	["ScavNorth4", -39.375, -98.25, "north_camp", "everglades_north_bravo"],
	["ScavNorth5", -135.375, -151.5, "north_camp", "everglades_north_charlie"],
	["ScavNorth6", -129.375, -146.5, "north_camp", "everglades_north_charlie"],
	["ScavEast1", 27.125, -63.5, "east_camp", "everglades_east_alpha"],
	["ScavEast2", 33.125, -58.5, "east_camp", "everglades_east_alpha"],
	["ScavEast3", 62.125, 41.5, "east_camp", "everglades_east_bravo"],
	["ScavEast4", 68.125, 46.5, "east_camp", "everglades_east_bravo"],
]

## Ground marks: [kind, x, y, size m, direction].
const MARKS := [
	["blood", 906, 1066, 1.1, -1], ["drag", 884, 1052, 0.9, 150], ["oil", 322, 736, 1.6, -1], ["oil", 314, 826, 1.1, -1],
	["drag", 992, 1092, 0.8, 130], ["blood", 1110, 958, 0.8, -1], ["scorch", 806, 1212, 2.4, -1], ["puddle", 306, 868, 1.9, -1],
	["puddle", 240, 690, 1.4, -1], ["blood", 52, 335, 0.9, -1], ["scorch", 1000, 724, 1.2, -1], ["drag", 1398, 1228, 0.9, 120],
]

var world: RefCounted
var spots: Array = []

static func in_yard(p: Vector2) -> bool:
	var poly := PackedVector2Array()
	for q: Array in YARD:
		poly.append(L.w(q[0], q[1]))
	return Geometry2D.is_point_in_polygon(p, poly)

func _footprint(kind: String, p: Vector2, yaw: float) -> Rect2:
	var a: AABB = Gen.at(Vector3(p.x, 0, p.y), yaw) * Props.entry(kind).mesh.get_aabb()
	return Rect2(a.position.x, a.position.z, a.size.x, a.size.z)

## The nearest spot to `p` where the prop stands on dry ground clear of walls and others.
func _settle(kind: String, p: Vector2, yaw: float) -> Variant:
	var solid: bool = not (Props.entry(kind).cols as Array).is_empty()
	for ring in 16:
		for k in maxi(1, ring * 6):
			var q := p + Vector2.from_angle(TAU * k / maxi(1, ring * 6)) * ring * 0.4
			var fp := _footprint(kind, q, yaw)
			var corners := [fp.position, fp.end, Vector2(fp.position.x, fp.end.y), Vector2(fp.end.x, fp.position.y), fp.get_center()]
			if corners.any(func(c): return world.height(c) < -0.02 or world.near_building(c, 0.15)):
				continue
			if solid and spots.any(func(r): return (r as Rect2).intersects(fp)):
				continue
			if solid:
				spots.append(fp.grow(0.05))
			return q
	return null

func build(world_: RefCounted) -> Node3D:
	world = world_
	var holder := Node3D.new()
	var props := Gen.group(holder, "Props")
	var loot := Gen.group(holder, "Loot")
	var i := 0
	for def: Array in PROPS:
		var kind: String = def[0]
		var searchable := def.size() > 4
		kind = kind.trim_prefix("#")
		var want := L.w(def[1], def[2])
		var spot: Variant = _settle(kind, want, def[3])
		if spot == null:
			world.warnings.append("outdoor %s at %d,%d: no room" % [kind, def[1], def[2]])
			continue
		var q: Vector2 = spot
		if q.distance_to(want) > 3.0:
			print("BUILD note: %s at %d,%d moved %.1f m" % [kind, def[1], def[2], q.distance_to(want)])
		var xf := Gen.at(Vector3(q.x, 0, q.y), def[3])
		var node_name := "%s%d" % [kind.to_pascal_case(), i]
		i += 1
		if searchable:
			Gen.piece(loot, "map_container", node_name, xf, {"kind": kind, "label": def[4], "table": def[5]})
		else:
			Gen.piece(props, "map_prop", node_name, xf, {"kind": kind, "solid": true})
		world.clear_circles.append([q, maxf(_footprint(kind, q, def[3]).size.length() * 0.5, 0.8)])
	_traffic(props, loot)
	_streetlights(props)
	_airboat(holder)
	_fences(holder)
	var spawns := Gen.group(holder, "Spawns")
	for def: Array in SPAWNS:
		var p := _dry_spot(L.w(def[0], def[1]))
		var patrol := PackedVector3Array()
		if not (def[4] as Array).is_empty():
			patrol.append(Vector3.ZERO)
			for q: Array in def[4]:
				var d := _dry_spot(L.w(q[0], q[1])) - p
				patrol.append(Vector3(d.x, 0, d.y))
		Gen.piece(spawns, "map_spawn", "%sSpawn" % String(def[5]).to_pascal_case(), Gen.at(Vector3(p.x, 0.05, p.y)), {"kinds": PackedStringArray(def[2]), "chance": def[3], "patrol": patrol, "area": def[5]})
	for def: Array in SCAVS:
		Gen.piece(spawns, "map_spawn", def[0], Gen.at(Vector3(def[1], 0.05, def[2])), {"kinds": PackedStringArray(["scavenger"]), "area": def[3], "squad_id": def[4]})
	var marks := Gen.group(holder, "Marks")
	var seed_ := 40
	for def: Array in MARKS:
		var p := L.w(def[1], def[2])
		seed_ += 17
		Gen.piece(marks, "map_mark", String(def[0]).to_pascal_case(), Gen.at(Vector3(p.x, 0, p.y)), {"kind": def[0], "size": def[3], "direction": def[4], "seed_state": seed_})
	return holder

## The nearest open, dry ground.
func _dry_spot(p: Vector2) -> Vector2:
	for ring in 20:
		for k in maxi(1, ring * 6):
			var q := p + Vector2.from_angle(TAU * k / maxi(1, ring * 6)) * ring * 0.5
			var fp := Rect2(q - Vector2(0.7, 0.7), Vector2(1.4, 1.4))
			if world.height(q) > -0.02 and not world.near_building(q, 0.9) and not spots.any(func(r): return (r as Rect2).intersects(fp)):
				return q
	world.warnings.append("no dry ground near %s" % p)
	return p

## The highway at `distance` metres from its first point, shifted sideways.
func _on_highway(samples: Array, distance: float, offset: float) -> Array:
	var best: Array = samples[0]
	for s in samples:
		if absf(s[2] - distance) < absf(best[2] - distance):
			best = s
	var dir: Vector2 = best[1]
	return [best[0] + dir.orthogonal() * offset, dir]

func _traffic(props: Node3D, loot: Node3D) -> void:
	var samples: Array = world.highway_samples(1.0)
	var i := 0
	for def: Array in TRAFFIC:
		var at := _on_highway(samples, def[1] + 30.0, def[2])
		var p: Vector2 = at[0]
		var dir: Vector2 = at[1]
		var kind: String = def[0]
		var size: Vector3 = Props.entry(kind).mesh.get_aabb().size
		# Cars are modelled along Z, vans and trucks along X.
		var yaw := rad_to_deg(atan2(dir.x, dir.y)) + float(def[3])
		if size.x > size.z:
			yaw -= 90.0
		if world._under_bridge(p, -1.0) or not ZoneEverglades.BOUNDS.grow(-3.0).has_point(p):
			continue
		var xf := Gen.at(Vector3(p.x, 0.03, p.y), yaw)
		i += 1
		if def[4] != "":
			Gen.piece(loot, "map_container", "Traffic%d" % i, xf, {"kind": kind, "label": def[4], "table": def[5]})
		else:
			Gen.piece(props, "map_prop", "Traffic%d" % i, xf, {"kind": kind, "solid": true})
		spots.append(_footprint(kind, p, yaw))
		world.clear_circles.append([p, maxf(size.x, size.z) * 0.5])

func _streetlights(props: Node3D) -> void:
	var samples: Array = world.highway_samples(1.0)
	var length: float = samples.back()[2]
	var d := 40.0
	var i := 0
	while d < length - 30.0:
		var side := L.HIGHWAY_WIDTH * 0.5 + 1.5
		var at := _on_highway(samples, d, side)
		var p: Vector2 = at[0]
		var dir: Vector2 = at[1]
		d += 31.0
		if world._under_bridge(p, -2.0) or world.height(p) < -0.02 or world.near_building(p, 1.0) or not ZoneEverglades.BOUNDS.grow(-2.0).has_point(p):
			continue
		# The arm reaches along +Z, back over the road.
		var toward := -dir.orthogonal()
		var kind := "streetlight_lit" if i % 3 == 1 else "streetlight"
		i += 1
		Gen.piece(props, "map_prop", "Lamp%d" % i, Gen.at(Vector3(p.x, 0, p.y), rad_to_deg(atan2(toward.x, toward.y))), {"kind": kind, "solid": true})
		world.clear_circles.append([p, 1.6])

## Moored at the end of the landing. ZoneEverglades removes it when there is no airboat.
func _airboat(holder: Node3D) -> void:
	var def: Array = DOCKS[0]
	var start: Vector2 = world.dock_start(def)
	var dir := Vector2(def[3], def[4]).normalized()
	var p := start + dir * (float(def[5]) - 1.8) + dir.orthogonal() * (float(def[6]) * 0.5 + 1.35)
	Gen.piece(Gen.group(holder, "Mooring"), "map_prop", "Airboat", Gen.at(Vector3(p.x, L.WATER_LEVEL - 0.2, p.y), rad_to_deg(atan2(dir.x, dir.y))), {"kind": "airboat", "solid": true})

func _fences(holder: Node3D) -> void:
	var group := Gen.group(holder, "Fences")
	# The yard's chainlink, cut and flattened in places: [from x, y, to x, y].
	var i := 0
	for def: Array in [[16, 642, 92, 640], [108, 639, 214, 641], [236, 642, 306, 644], [312, 646, 328, 676], [334, 862, 332, 912], [326, 946, 258, 952], [210, 952, 96, 950], [78, 950, 14, 948]]:
		var a := L.w(def[0], def[1])
		var b := L.w(def[2], def[3])
		i += 1
		Gen.piece(group, "map_fence", "YardFence%d" % i, Gen.at(Vector3(a.x, 0, a.y), -rad_to_deg((b - a).angle())), {"length": a.distance_to(b), "height": 2.4})
		for k in int(a.distance_to(b) / 2.0) + 1:
			world.clear_circles.append([a.lerp(b, k / maxf(1.0, a.distance_to(b) / 2.0)), 1.2])
