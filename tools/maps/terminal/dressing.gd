extends RefCounted
## Outdoor dressing, vegetation, lights, loot and encounters of the Shipping Terminal.
## Sketch pixels (layout.gd) unless a name ends in _M. Called by build.gd.
##
## Entries: [kind, x, y, yaw, label, table]. A label and table make the prop searchable.
## Vehicles (VEHICLES) take a heading instead of a yaw: 0 faces south (+Z), 90 east, and
## the model's long axis is lined up with it.

const L := preload("res://tools/maps/terminal/layout.gd")
const Gen := preload("res://tools/maps/everglades/gen.gd")
const Build := preload("res://tools/maps/terminal/build.gd")
const Specs := preload("res://tools/maps/terminal/specs.gd")

const VEHICLES := ["car", "hatchback", "pickup_truck", "delivery_van", "bus", "ambulance", "police_car", "military_truck", "fuel_tanker", "truck_box", "utility_trailer", "motorcycle"]

## The Customs Gate queue, the docks, the quay and the yards.
const PROPS := [
	# the queue at the gate: a lane either side, the middle left open
	["car#rust", 1067, 610, 0], ["hatchback#burn", 1103, 585, 0], ["pickup_truck#rust", 1067, 545, 4],
	["delivery_van", 1103, 500, 176, "Delivery Van", "vehicle"], ["bus#rust", 1067, 440, 0], ["car", 1103, 405, 2],
	["police_car#burn", 1067, 350, 0], ["car#rust", 1103, 300, 4], ["ambulance#rust", 1067, 255, 0, "Ambulance", "ambulance"],
	["car", 1103, 205, 0], ["car#burn,rust", 1067, 160, 3],
	# the gate itself
	["jersey", 1066, 641, 0], ["jersey", 1104, 641, 0], ["traffic_cone", 1076, 630, 0], ["traffic_cone", 1092, 627, 0],
	["watch_post", 1010, 641, 90], ["watch_post", 1162, 641, -90], ["sandbags", 1030, 627, 0], ["sandbags", 1140, 627, 0],
	["searchlight", 1021, 633, 200], ["guard_desk", 1133, 708, 0],
	# Warehouse A docks, south and north
	["truck_box", 640, 907, 90], ["truck_box#rust", 811, 907, 270], ["delivery_van", 895, 907, 270, "Delivery Van", "vehicle"],
	["forklift", 760, 908, 30], ["pallet_stack", 590, 905, 10], ["pallet_stack", 596, 908, 95], ["barrel", 930, 908, 0], ["barrel", 936, 910, 0],
	["truck_box#rust", 896, 750, 90], ["pallet_stack", 640, 752, 20], ["#crate", 700, 754, 5, "Dock Crate", "crate"], ["dumpster", 1000, 750, 90, "Dumpster", "scrap_bin"],
	# Freight Station B
	["truck_box", 1165, 907, 90], ["military_truck", 1340, 907, 90, "Supply Truck", "military_crate"], ["pallet_stack", 1260, 908, 12],
	["pallet", 1268, 910, 40], ["forklift", 1200, 910, -30], ["utility_trailer#load", 1430, 907, 90], ["fuel_tanker#rust", 1320, 1068, 85],
	["truck_box#rust", 1180, 750, 90], ["pallet_stack", 1250, 752, 0], ["barrel", 1400, 752, 0], ["barrel", 1405, 754, 0],
	# between the warehouses and along the cross streets
	["pickup_truck#rust", 1140, 1040, 12, "Pickup Truck", "vehicle"], ["forklift", 1098, 868, 20], ["car#rust", 555, 790, 3],
	["pallet_stack", 500, 880, 10], ["car#burn", 565, 1045, 176], ["bus#rust", 569, 1190, 0], ["hatchback#rust", 566, 1290, 175],
	# The Collector's compound: roadblocks outside its four gates
	["jersey", 196, 1011, 90], ["jersey", 228, 1011, 90], ["jersey", 262, 1011, 90], ["jersey", 296, 1011, 90], ["pickup_truck#rust", 150, 1000, 100],
	["jersey", 395, 1085, 0], ["jersey", 395, 1148, 0], ["car#burn", 432, 1100, 10], ["barrel", 421, 1160, 0], ["barrel", 427, 1163, 0],
	["jersey", 292, 1203, 90], ["jersey", 348, 1203, 90], ["jersey", 124, 1040, 0], ["jersey", 124, 1098, 0], ["traffic_cone", 126, 1068, 0],
	["traffic_cone", 311, 1198, 0], ["debris", 398, 1205, 40],
	# Containers 3 and the east quay yard
	["forklift", 880, 1130, 60], ["pallet_stack", 872, 1150, 0], ["cable_spool", 800, 1180, 30], ["crate_mil", 996, 1070, 10, "Military Crate", "military_crate"],
	["truck_box#rust", 1250, 1040, 270], ["fuel_tank", 1180, 1100, 0], ["chemical_tank", 1192, 1050, 0], ["barrel", 1215, 1100, 0],
	["metal_crate", 1300, 1088, 20, "Quay Crate", "crate"], ["crate_mil", 1352, 1100, 40, "Military Crate", "military_crate"], ["dumpster", 1420, 1010, 90, "Dumpster", "scrap_bin"],
	["pallet_stack", 1340, 1020, 0], ["pallet_stack", 1348, 1024, 80], ["scrap_metal_heap", 1450, 1100, 30], ["water_tank", 1135, 1000, 0], ["generator", 1380, 1000, 0],
	# the south street and the diagonal
	["pickup_truck", 230, 1320, 90, "Pickup Truck", "vehicle"], ["bus#rust", 700, 1321, 90], ["hatchback#rust", 830, 1215, 45], ["car", 905, 1160, 200],
	# the quay edge
	["cable_spool", 600, 1432, 20], ["barrel", 640, 1436, 0], ["barrel", 648, 1432, 0], ["scrap_metal_heap", 400, 1424, 30], ["debris", 830, 1440, 70],
	["crane_hook", 560, 1438, 0], ["chain_assembly", 570, 1436, 30], ["trash_bags", 250, 1430, 0],
	# the highway extract and the west gate extract
	["jersey", 930, 48, 8], ["jersey", 930, 82, -8], ["sandbags", 952, 44, 90], ["sandbags", 952, 88, 90], ["searchlight", 938, 34, 90],
	["fence_gate", 108, 953, 90], ["sandbags", 142, 925, 0], ["sandbags", 142, 983, 0], ["jersey", 152, 952, 90], ["searchlight", 138, 940, 120],
	# traffic stopped on the highway, clear of its middle
	["car#rust", 1000, 92, 90], ["military_truck", 1250, 92, 90, "Supply Truck", "military_crate"], ["pickup_truck", 1180, 96, 88, "Pickup Truck", "vehicle"],
	["bus#burn", 1290, 40, -90], ["truck_box#rust", 1370, 50, -90], ["delivery_van", 1400, 36, -92, "Delivery Van", "vehicle"],
	["car", 1480, 98, 92], ["car#burn", 1560, 86, 85], ["hatchback#rust", 1610, 52, -88],
]

## Props standing on a deck: [kind, x, y, yaw, label, table], the deck height is added.
const DECK_PROPS := [
	["crate_mil", 420, 1496, 20, "Ship's Locker", "weapon_crate"], ["barrel", 445, 1530, 0], ["barrel", 452, 1527, 0], ["pallet_stack", 470, 1482, 10],
	["cable_spool", 500, 1520, 0], ["high_security_container", 640, 1534, 90, "Sealed Container", "high_security"],
	["floodlight", 385, 1470, 0], ["floodlight", 700, 1467, 0], ["floodlight", 650, 1548, 180], ["barrel", 395, 1535, 0],
	["metal_crate", 360, 1500, 10, "Crew Crate", "crate"], ["trash_bags", 470, 1540, 20],
	["floodlight", 1700, 1236, 180], ["floodlight", 1770, 1170, 0], ["barrel", 1250, 1175, 0], ["barrel", 1256, 1178, 0],
	["metal_crate", 1300, 1230, 10, "Deck Crate", "crate"], ["crate_mil", 1560, 1240, 30, "Military Crate", "military_crate"],
	["pallet_stack", 1520, 1185, 0], ["scrap_metal_heap", 1690, 1236, 30], ["cable_spool", 1380, 1230, 0], ["floodlight", 1200, 1240, 180],
	["trash_bags", 1450, 1235, 0],
]

## [kind, distance along the row m, extra y rotation, height m]: wrecks heaped on a
## crashed-cars row. They are drawn, not solid: the row's invisible block does the blocking.
const PILES := {
	"CarsWest": [["bus#burn", 6.0, 0.0, 0.0], ["car#rust", 6.0, 25.0, 3.1], ["truck_box#rust", 17.0, 4.0, 0.0], ["pickup_truck#rust", 17.0, -20.0, 3.4], ["delivery_van#rust", 23.5, -6.0, 0.0], ["car#burn", 23.5, 70.0, 2.5]],
	"CarsEast": [["fuel_tanker#rust", 5.5, 0.0, 0.0], ["hatchback#rust", 5.5, 30.0, 3.76], ["bus#rust", 16.5, 3.0, 0.0], ["car#burn", 16.5, -35.0, 3.1], ["police_car#rust", 22.0, 90.0, 0.0]],
}

## Marks: [kind, x, y, size m, direction].
const MARKS := [
	["oil", 640, 906, 1.8, -1], ["oil", 811, 906, 1.4, -1], ["blood", 1085, 700, 1.0, 90], ["drag", 1085, 640, 1.2, 90], ["puddle", 700, 950, 2.2, -1],
	["scorch", 1103, 585, 2.2, -1], ["blood", 240, 1010, 0.9, -1], ["puddle", 1250, 1050, 2.0, -1], ["oil", 1165, 906, 1.6, -1],
	["scorch", 430, 1100, 2.0, -1], ["blood", 903, 70, 1.0, -1], ["drag", 120, 955, 1.0, 0], ["puddle", 500, 800, 1.6, -1], ["oil", 1340, 906, 1.5, -1],
	["blood", 1400, 1105, 0.9, -1], ["puddle", 900, 1300, 2.2, -1], ["stain", 520, 1200, 1.5, -1], ["crack", 1000, 820, 1.6, 0],
]

## Loose loot on the ground: [loot table or item, x, y, chance].
const LOOSE := [
	["loose_ammo", 645, 912, 0.5], ["loose_tech", 816, 912, 0.4], ["loose_med", 1086, 610, 0.5], ["loose_valuable", 1104, 592, 0.35],
	["loose_ammo", 1068, 548, 0.45], ["loose_med", 1104, 500, 0.5], ["loose_ammo", 240, 1006, 0.6], ["loose_tech", 300, 1006, 0.5],
	["loose_med", 1170, 912, 0.45], ["loose_ammo", 1344, 912, 0.45], ["loose_tech", 1300, 1090, 0.45], ["loose_valuable", 1420, 1100, 0.3],
	["loose_ammo", 780, 1050, 0.45], ["loose_med", 500, 884, 0.4], ["loose_tech", 905, 62, 0.5], ["loose_ammo", 1250, 90, 0.5],
	["loose_med", 1370, 52, 0.4], ["loose_ammo", 116, 953, 0.5], ["loose_valuable", 640, 1438, 0.3], ["loose_tech", 1130, 1005, 0.4],
	["loose_ammo", 515, 1360, 0.4], ["loose_med", 700, 1364, 0.4], ["loose_ammo", 300, 1364, 0.4],
]

## A warehouse room gets one loose-loot spot for about this many square metres.
const LOOSE_AREA_M2 := 65.0
## Which tables each warehouse room scatters; rooms not listed use the hall's.
const ROOM_LOOSE := {
	"hall": ["loose_ammo", "loose_tech", "loose_med", "loose_ammo", "loose_tech", "loose_valuable"],
	"cage": ["loose_ammo", "loose_valuable", "loose_ammo", "loose_tech"],
	"office": ["loose_tech", "loose_valuable", "loose_med"],
	"break": ["loose_med", "loose_valuable"], "cold": ["loose_med"],
	"plant": ["loose_tech"], "workshop": ["loose_tech", "loose_ammo"],
}

## Infected and scavengers: [x, y, kinds, chance, patrol points, area]. A trailing true puts
## it on a deck.
const SPAWNS := [
	# forest and roads in the north
	[1200, 70, ["drifter"], 0.7, [[1300, 60]], "highway"], [1640, 60, ["drifter"], 0.5, [], "highway"], [960, 58, ["stalker"], 0.5, [], "highway"],
	[300, 450, ["drifter"], 0.5, [[360, 540]], "forest"], [800, 460, ["drifter"], 0.6, [[900, 520]], "forest"], [700, 600, ["stalker"], 0.5, [], "forest"],
	[1250, 300, ["drifter"], 0.6, [[1300, 380]], "forest"], [1450, 610, ["drifter"], 0.55, [[1380, 620]], "forest"], [1085, 330, ["stalker"], 0.4, [], "access_road"],
	[1085, 180, ["drifter"], 0.5, [[1085, 300]], "access_road"], [1700, 600, ["drifter"], 0.45, [[1620, 620]], "forest"],
	# the port: streets, docks and quay
	[800, 712, ["drifter"], 0.6, [[650, 712]], "north_street"], [1300, 712, ["drifter"], 0.6, [[1200, 712]], "north_street"],
	[600, 950, ["drifter"], 0.7, [[700, 950], [800, 950]], "middle_street"], [1100, 950, ["stalker"], 0.5, [], "middle_street"],
	[1420, 950, ["drifter"], 0.5, [[1300, 950]], "middle_street"], [1085, 850, ["brute"], 0.35, [], "gate_street"], [470, 1100, ["stalker"], 0.5, [], "west_cross"],
	[1400, 1060, ["brute"], 0.35, [], "quay"], [1300, 1100, ["drifter"], 0.6, [[1200, 1060]], "quay"], [850, 1040, ["drifter"], 0.5, [[760, 1150]], "container_yard"],
	[300, 1365, ["drifter"], 0.6, [[200, 1365], [400, 1365]], "south_street"], [800, 1366, ["stalker"], 0.4, [], "south_street"], [515, 1100, ["drifter"], 0.5, [[515, 1250]], "west_cross"],
	# scavengers outside their base
	[122, 985, ["scavenger"], 0.6, [], "west_gate", "terminal_gate_foxtrot"],
]
## Spawns on decks: [x, y, kinds, chance, patrol points, area].
const DECK_SPAWNS := [
	[420, 1530, ["drifter"], 0.5, [[500, 1500]], "south_freighter"], [560, 1540, ["stalker"], 0.4, [], "south_freighter"],
	[1500, 1190, ["stalker"], 0.5, [[1600, 1210]], "east_freighter"], [1690, 1190, ["drifter"], 0.5, [], "east_freighter"], [1300, 1215, ["drifter"], 0.5, [[1250, 1190]], "east_freighter"],
]

## Raid map labels: [text, x, y].
const POIS := [
	["Customs Gate", 1085, 676], ["Highway Roadblock", 903, 64], ["West Gate", 115, 953], ["Port Helipad", 1735, 1205],
	["Container Yard", 290, 830], ["Container Yard", 780, 1160], ["Collector's Base", 259, 1106], ["South Freighter", 580, 1508], ["East Freighter", 1450, 1204],
]

## Streetlights along the port streets: [from, to, spacing m, the way the lamp arm reaches].
const LIGHT_LINES := [
	[Vector2(130, 744), Vector2(1470, 744), 46.0, Vector2(0, -1)], [Vector2(130, 912), Vector2(1470, 912), 46.0, Vector2(0, 1)],
	[Vector2(1047, 760), Vector2(1047, 1055), 46.0, Vector2(1, 0)], [Vector2(478, 760), Vector2(478, 1330), 50.0, Vector2(1, 0)],
	[Vector2(120, 1328), Vector2(780, 1328), 50.0, Vector2(0, 1)],
]
## Lit fixtures and lamps that aren't streetlights: [x, y, height m, colour, energy, range m, on deck].
const LAMPS := [
	[1085, 700, 5.5, Color(1.0, 0.85, 0.65), 1.3, 16.0, false], [1085, 640, 5.0, Color(1.0, 0.85, 0.65), 1.1, 14.0, false],
	[611, 905, 6.0, Color(0.908, 0.938, 0.808), 1.1, 15.0, false], [811, 905, 6.0, Color(0.908, 0.938, 0.808), 1.1, 15.0, false],
	[1162, 905, 6.0, Color(0.908, 0.938, 0.808), 1.1, 15.0, false], [1301, 905, 6.0, Color(0.908, 0.938, 0.808), 1.1, 15.0, false],
	[938, 38, 5.0, Color(0.908, 0.938, 0.808), 1.1, 14.0, false], [140, 942, 4.0, Color(0.908, 0.938, 0.808), 1.0, 12.0, false],
	[1735, 1205, 3.0, Color(0.6, 1.0, 0.8), 1.2, 15.0, true], [1790, 1205, 3.0, Color(1.0, 0.3, 0.18), 0.8, 9.0, true],
	[1200, 1240, 5.0, Color(0.908, 0.938, 0.808), 1.0, 14.0, true], [385, 1470, 5.0, Color(0.908, 0.938, 0.808), 1.0, 14.0, true],
	[650, 1548, 5.0, Color(0.908, 0.938, 0.808), 1.0, 14.0, true], [700, 1467, 5.0, Color(0.908, 0.938, 0.808), 1.0, 14.0, true],
	[1085, 880, 5.0, Color(1.0, 0.85, 0.65), 1.0, 14.0, false], [1300, 1100, 5.0, Color(0.908, 0.938, 0.808), 1.0, 14.0, false],
	[780, 1100, 5.0, Color(0.908, 0.938, 0.808), 1.0, 14.0, false],
]

## Inside the compound, in metres from its centre (x east, y south): [kind, x, z, yaw, label, table].
const COURTYARD := [
	["campfire", -3, 1, 0], ["barrel", -2.0, 2.2, 0], ["barrel", -4.1, 2.5, 0], ["forklift", -14, -12, 20], ["pallet_stack", -19, -15, 10],
	["pallet_stack", -20.3, -14.6, 95], ["crate", -23, -11, 40], ["metal_crate", -12, 9, 12, "Looted Crate", "crate"],
	["crate_mil", -14, -16.8, 70, "Military Crate", "military_crate"], ["sandbags", -8.5, -16.2, 0], ["sandbags", 1.4, -17.5, 0],
	["sandbags", 26.5, -3.5, 90], ["sandbags", 26.5, 9.5, 90], ["sandbags", 9.5, 16.6, 0], ["sandbags", 21.0, 16.6, 0],
	["sandbags", -26.8, -14.5, 90], ["sandbags", -26.8, -4.3, 90], ["scavenger_tent", -12, 13, 10], ["tarp_shelter", -22, 12, 0],
	["generator", -8, 10.5, 0], ["dumpster", 26, -9, 90, "Dumpster", "scrap_bin"], ["trash_bags", -6, -8, 20], ["debris", 8, -1, 40],
	["water_tank", -26, 16, 0], ["cable_spool", -17, -4, 20], ["barricade", 1.5, -2, 8], ["scrap_metal_heap", 25, 12, 30],
	["#metal_crate", 5, 3, 0, "Tribute Crate", "crate"],
]
## Lamps in the compound: [x, z, height m, colour, energy, range m].
const COURTYARD_LAMPS := [
	[-28.0, -18.0, 9.5, Color(0.908, 0.938, 0.808), 1.3, 20.0], [28.0, -18.0, 9.5, Color(0.908, 0.938, 0.808), 1.3, 20.0],
	[28.0, 18.0, 9.5, Color(0.908, 0.938, 0.808), 1.3, 20.0], [-28.0, 18.0, 9.5, Color(0.908, 0.938, 0.808), 1.3, 20.0],
	[-3.0, 1.5, 3.2, Color(1.0, 0.85, 0.65), 1.2, 12.0], [-3.0, -17.0, 4.5, Color(1.0, 0.85, 0.65), 1.0, 11.0],
	[27.0, 2.5, 4.5, Color(1.0, 0.85, 0.65), 1.0, 11.0], [15.0, 17.0, 4.5, Color(1.0, 0.85, 0.65), 1.0, 11.0],
	[-27.0, -9.5, 4.5, Color(1.0, 0.85, 0.65), 1.0, 11.0],
]
## Scavengers in the compound: [x, z, chance, patrol points, squad].
const COURTYARD_SPAWNS := [
	[-4, -6, 0.9, [[-4, 5]], "terminal_yard_a"], [-1, -3, 0.9, [], "terminal_yard_a"], [8, 2, 0.9, [[14, 4]], "terminal_yard_b"], [-12, 0, 0.8, [], "terminal_yard_b"],
	[-8, -14, 0.9, [], "terminal_gate_n"], [26, 1, 0.9, [], "terminal_gate_e"], [15, 15, 0.9, [], "terminal_gate_s"], [-26, -9, 0.9, [], "terminal_gate_w"],
]

const FOREST_STEP_PX := 40.0
const BAND_STEP_PX := 13.0
const APRON_STEP_PX := 52.0

var spots: Array = []
var blocked_rects: Array = []
var bands: Array = []
var rng := RandomNumberGenerator.new()
var warnings: Array = []

func _init() -> void:
	rng.seed = 2026
	for r: Array in L.BUILDINGS.values():
		blocked_rects.append(L.rect(r).grow(0.2))
	for def: Array in L.CONTAINER_BLOCKS.values():
		blocked_rects.append(L.rect(def[0]).grow(0.2))
	blocked_rects.append(L.rect(L.BASE).grow(0.2))
	for key: String in L.TREE_BANDS:
		bands.append(PackedVector2Array(Build._band(key)))

# ------------------------------------------------------------------ placement helpers

static func _is_vehicle(kind: String) -> bool:
	return kind.get_slice("#", 0) in VEHICLES

## The prop's footprint at world point `p` and yaw.
static func _footprint(kind: String, p: Vector2, yaw: float) -> Rect2:
	var a: AABB = Gen.at(Vector3(p.x, 0, p.y), yaw) * Props.entry(kind).mesh.get_aabb()
	return Rect2(a.position.x, a.position.z, a.size.x, a.size.z)

## True when a footprint (world x, z) reaches onto one of the port's streets. The highway
## and the gate queue north of the fence are meant to be full of traffic.
static func on_port_road(fp: Rect2) -> bool:
	var north := L.w(Vector2(0, L.NORTH_FENCE_Y)).y
	if fp.get_center().y < north:
		return false
	for r: Array in L.ROADS.values():
		var road := L.rect([r[0], maxf(r[1], L.NORTH_FENCE_Y), r[2], r[3]])
		if road.size.y > 0.0 and road.intersects(fp):
			return true
	var half: float = L.SOUTH_LOOP_WIDTH * 0.5 * L.METERS_PER_PIXEL
	var outline := PackedVector2Array([fp.position, Vector2(fp.end.x, fp.position.y), fp.end, Vector2(fp.position.x, fp.end.y)])
	for i in L.SOUTH_LOOP.size() - 1:
		var line := PackedVector2Array([L.w(L.SOUTH_LOOP[i]), L.w(L.SOUTH_LOOP[i + 1])])
		for band: PackedVector2Array in Geometry2D.offset_polyline(line, half):
			if not Geometry2D.intersect_polygons(band, outline).is_empty():
				return true
	return false

## Yaw that lines a vehicle's long axis up with `heading` (0 south, 90 east).
static func _vehicle_yaw(kind: String, heading: float) -> float:
	var size: Vector3 = Props.entry(kind).mesh.get_aabb().size
	return heading - 90.0 if size.x > size.z else heading

func _blocked(p: Vector2) -> bool:
	var px := p / L.METERS_PER_PIXEL + L.ORIGIN
	for r: Rect2 in blocked_rects:
		if r.has_point(p):
			return true
	if Build._at_sea(px):
		return true
	for band: PackedVector2Array in bands:
		if Geometry2D.is_point_in_polygon(px + Vector2(0.013, 0.007), band):
			return true
	for f: Array in L.fences():
		if Geometry2D.get_closest_point_to_segment(p, L.w(f[1]), L.w(f[2])).distance_to(p) < 0.8:
			return true
	var train := Build._world(Array(L.train_curve(6)))
	for i in train.size() - 1:
		if Geometry2D.get_closest_point_to_segment(p, train[i], train[i + 1]).distance_to(p) < L.TRAIN_WIDTH_M * 0.5 + 0.5:
			return true
	return false

## The nearest spot to `p` where the prop stands clear of walls, water, barriers and others.
func _settle(kind: String, p: Vector2, yaw: float) -> Variant:
	var solid: bool = not (Props.entry(kind).cols as Array).is_empty()
	for ring in 14:
		for k in maxi(1, ring * 6):
			var q := p + Vector2.from_angle(TAU * k / maxi(1, ring * 6)) * ring * 0.5
			var fp := _footprint(kind, q, yaw)
			var corners := [fp.position, fp.end, Vector2(fp.position.x, fp.end.y), Vector2(fp.end.x, fp.position.y), fp.get_center()]
			if corners.any(func(c: Vector2) -> bool: return _blocked(c)):
				continue
			if _is_vehicle(kind) and on_port_road(fp):
				continue
			if solid and spots.any(func(r: Rect2) -> bool: return r.intersects(fp)):
				continue
			if solid:
				spots.append(fp.grow(0.05))
			return q
	return null

# ------------------------------------------------------------------ build

func build(parent: Node3D) -> void:
	var props := Gen.group(parent, "Props")
	var loot := Gen.group(parent, "Loot")
	var i := 0
	for def: Array in PROPS:
		var kind: String = def[0].trim_prefix("#")
		if Props.unknown.has(kind.get_slice("#", 0)):
			warnings.append("unknown prop " + kind)
			continue
		var yaw: float = _vehicle_yaw(kind, float(def[3])) if _is_vehicle(kind) else float(def[3])
		var spot: Variant = _settle(kind, L.w(Vector2(def[1], def[2])), yaw)
		if spot == null:
			warnings.append("%s at %d,%d: no room" % [kind, def[1], def[2]])
			continue
		i += 1
		var q: Vector2 = spot
		var xf := Gen.at(Vector3(q.x, 0.0, q.y), yaw)
		var node_name := "%s%d" % [kind.get_slice("#", 0).to_pascal_case(), i]
		if def.size() > 4:
			Gen.piece(loot, "map_container", node_name, xf, {"kind": kind, "label": def[4], "table": def[5]})
		else:
			Gen.piece(props, "map_prop", node_name, xf, {"kind": kind, "solid": true})
	_deck(parent)
	_compound(parent)
	_piles(parent)
	_lights(parent)
	_streetlights(props)
	_guardrails(parent)
	_loose(parent)
	_warehouse_loose(parent)
	_marks(parent)
	_spawns(parent)
	_pois(parent)
	_vegetation(parent)
	print("BUILD dressing: %d props, %d warnings" % [i, warnings.size()])
	for w: String in warnings:
		print("  dressing: ", w)

## Where a point inside the compound is, in the world (x, z).
static func _in_base(local: Vector2) -> Vector2:
	var c := L.w(Vector2((L.BASE[0] + L.BASE[2]) * 0.5, (L.BASE[1] + L.BASE[3]) * 0.5))
	return c + local

func _compound(parent: Node3D) -> void:
	var holder := Gen.group(parent, "Courtyard")
	var i := 0
	for def: Array in COURTYARD:
		i += 1
		var kind: String = def[0].trim_prefix("#")
		var p := _in_base(Vector2(def[1], def[2]))
		var xf := Gen.at(Vector3(p.x, 0, p.y), def[3])
		if def.size() > 4:
			Gen.piece(holder, "map_container", "%s%d" % [kind.get_slice("#", 0).to_pascal_case(), i], xf, {"kind": kind, "label": def[4], "table": def[5]})
		else:
			Gen.piece(holder, "map_prop", "%s%d" % [kind.get_slice("#", 0).to_pascal_case(), i], xf, {"kind": kind, "solid": true})
	var lamps := Gen.group(holder, "Lamps")
	i = 0
	for def: Array in COURTYARD_LAMPS:
		i += 1
		var p := _in_base(Vector2(def[0], def[1]))
		_light(lamps, "Lamp%d" % i, Vector3(p.x, float(def[2]), p.y), def[3], def[4], def[5])
	var spawns := Gen.group(holder, "Spawns")
	i = 0
	for def: Array in COURTYARD_SPAWNS:
		i += 1
		var p := _in_base(Vector2(def[0], def[1]))
		var patrol := PackedVector3Array()
		if not (def[3] as Array).is_empty():
			patrol.append(Vector3.ZERO)
			for q: Array in def[3]:
				var d := _in_base(Vector2(q[0], q[1])) - p
				patrol.append(Vector3(d.x, 0, d.y))
		Gen.piece(spawns, "map_spawn", "YardSpawn%d" % i, Gen.at(Vector3(p.x, 0.05, p.y)), {"kinds": PackedStringArray(["scavenger"]), "chance": def[2], "patrol": patrol, "area": "collectors_base", "squad_id": def[4]})

func _deck(parent: Node3D) -> void:
	var holder := Gen.group(parent, "Deck")
	var i := 0
	for def: Array in DECK_PROPS:
		i += 1
		var p := L.w(Vector2(def[1], def[2]))
		var xf := Gen.at(Vector3(p.x, L.DECK_M, p.y), def[3])
		var kind: String = def[0]
		if def.size() > 4:
			Gen.piece(holder, "map_container", "%s%d" % [kind.to_pascal_case(), i], xf, {"kind": kind, "label": def[4], "table": def[5]})
		else:
			Gen.piece(holder, "map_prop", "%s%d" % [kind.to_pascal_case(), i], xf, {"kind": kind, "solid": true})

## Wrecks heaped on the two crashed-cars rows, over the blocks that do the blocking.
func _piles(parent: Node3D) -> void:
	var holder := Gen.group(parent, "Wrecks")
	for key: String in PILES:
		var a := L.w(L.CAR_ROWS[key][0])
		var b := L.w(L.CAR_ROWS[key][1])
		var dir := (b - a).normalized()
		a -= dir * L.CAR_OVERSHOOT_M
		var heading := rad_to_deg(atan2(dir.x, dir.y))
		var n := 0
		for def: Array in PILES[key]:
			n += 1
			var p := a + dir * float(def[1])
			var kind: String = def[0]
			Gen.piece(holder, "map_prop", "%s%d" % [key, n], Gen.at(Vector3(p.x, float(def[3]), p.y), _vehicle_yaw(kind, heading + float(def[2]))), {"kind": kind, "solid": false})

func _light(holder: Node3D, node_name: String, pos: Vector3, color: Color, energy: float, range_m: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = range_m
	l.omni_attenuation = 1.3
	l.shadow_enabled = false
	l.distance_fade_enabled = true
	l.distance_fade_begin = 70.0
	l.distance_fade_length = 20.0
	l.position = pos
	Gen.node(holder, l, node_name)

func _lights(parent: Node3D) -> void:
	var holder := Gen.group(parent, "Lamps")
	var i := 0
	for def: Array in LAMPS:
		i += 1
		var p := L.w(Vector2(def[0], def[1]))
		_light(holder, "Lamp%d" % i, Vector3(p.x, float(def[2]) + (L.DECK_M if def[6] else 0.0), p.y), def[3], def[4], def[5])

func _streetlights(props: Node3D) -> void:
	var i := 0
	for line: Array in LIGHT_LINES:
		var a := L.w(line[0])
		var b := L.w(line[1])
		var dir := (b - a).normalized()
		var n := int(a.distance_to(b) / float(line[2]))
		for k in n + 1:
			var p := a + dir * (k * float(line[2]) + 12.0)
			if p.distance_to(b) < 2.0 or _blocked(p):
				continue
			i += 1
			# The arm reaches along +Z; turn it over the street.
			var yaw := rad_to_deg(atan2(float(line[3].x), float(line[3].y)))
			var kind := "streetlight_lit" if i % 2 == 1 else "streetlight"
			Gen.piece(props, "map_prop", "Lamp%d" % i, Gen.at(Vector3(p.x, 0, p.y), yaw), {"kind": kind, "solid": true})
			spots.append(_footprint(kind, p, yaw).grow(0.3))

func _guardrails(parent: Node3D) -> void:
	var holder := Gen.group(parent, "Guardrails")
	# Along both edges of the highway between the pile-ups, broken where the access road joins.
	for edge: Array in [[Vector2(905, 108.5), Vector2(1698, 108.5), 0.0], [Vector2(905, 24.5), Vector2(1698, 24.5), 180.0]]:
		var pts := PackedVector3Array()
		var yaws := PackedFloat32Array()
		var a := L.w(edge[0])
		var b := L.w(edge[1])
		var n := int(a.distance_to(b) / 4.3)
		for k in n:
			var p := a.lerp(b, (k + 0.5) / n)
			var px := p / L.METERS_PER_PIXEL + L.ORIGIN
			if px.x > 1048.0 and px.x < 1122.0 and edge[2] == 0.0:
				continue
			if px.x > 926.0 and px.x < 962.0:
				continue
			pts.append(Vector3(p.x, 0, p.y))
			yaws.append(180.0 - float(edge[2]))
		Gen.piece(holder, "map_scatter", "Rail" + ("South" if edge[2] == 0.0 else "North"), Transform3D.IDENTITY, {"kind": "highway_guardrail#rust", "solid": false, "points": pts, "yaws": yaws})

func _loose(parent: Node3D) -> void:
	var holder := Gen.group(parent, "Loose")
	var i := 0
	for def: Array in LOOSE:
		i += 1
		var p := L.w(Vector2(def[1], def[2]))
		Gen.piece(holder, "map_loose", "Loose%d" % i, Gen.at(Vector3(p.x, 0.05, p.y), rng.randf_range(0, 360)), {"item": def[0], "chance": def[3]})

## Loose finds about the warehouse floors, where no rack, stack or fitting stands. Tried
## on a seeded scatter, so a rebuild lays them the same way.
func _warehouse_loose(parent: Node3D) -> void:
	var holder := Gen.group(parent, "WarehouseLoose")
	var pick := RandomNumberGenerator.new()
	pick.seed = 8080
	var i := 0
	for key: String in L.BUILDINGS:
		var spec: Dictionary = Specs.finish(key, (Specs.BUILDINGS[key] as Dictionary).duplicate(true))
		var centre := L.rect(L.BUILDINGS[key]).get_center()
		for room_name: String in spec.rooms:
			var room: Array = spec.rooms[room_name]
			var area := Rect2(room[0], room[1], float(room[2]) - float(room[0]), float(room[3]) - float(room[1]))
			var taken: Array = []
			for f: Array in room[5].f:
				if f[1] != "C":
					continue
				var local: Vector2 = area.get_center() + (f[2] as Vector2)
				taken.append(_footprint(String(f[0]).trim_prefix("#"), local, float(f[3])).grow(0.35))
			# Clear of the walls, and of the furniture that stands against them.
			var inner := area.grow(-1.3)
			var want := clampi(roundi(area.get_area() / LOOSE_AREA_M2), 2, 28)
			var placed := 0
			for attempt in want * 12:
				if placed >= want:
					break
				var p := Vector2(pick.randf_range(inner.position.x, inner.end.x), pick.randf_range(inner.position.y, inner.end.y))
				if taken.any(func(r: Rect2) -> bool: return r.has_point(p)):
					continue
				taken.append(Rect2(p - Vector2.ONE * 1.2, Vector2.ONE * 2.4))
				placed += 1
				i += 1
				var tables: Array = ROOM_LOOSE.get(room_name, ROOM_LOOSE.hall)
				var q := centre + p
				Gen.piece(holder, "map_loose", "Floor%d" % i, Gen.at(Vector3(q.x, 0.1, q.y), pick.randf_range(0, 360)), {"item": tables[pick.randi() % tables.size()], "chance": 0.6})
	print("BUILD warehouse loose loot: %d spots" % i)

func _marks(parent: Node3D) -> void:
	var holder := Gen.group(parent, "Marks")
	var seed_ := 90
	for def: Array in MARKS:
		seed_ += 13
		var p := L.w(Vector2(def[1], def[2]))
		Gen.piece(holder, "map_mark", String(def[0]).to_pascal_case(), Gen.at(Vector3(p.x, 0, p.y)), {"kind": def[0], "size": def[3], "direction": def[4], "seed_state": seed_})

func _patrol(from: Vector2, points: Array, y: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	if points.is_empty():
		return out
	out.append(Vector3.ZERO)
	for q: Array in points:
		var d := L.w(Vector2(q[0], q[1])) - from
		out.append(Vector3(d.x, 0, d.y))
	return out

func _spawns(parent: Node3D) -> void:
	var holder := Gen.group(parent, "Spawns")
	var i := 0
	for set_: Array in [[SPAWNS, 0.05], [DECK_SPAWNS, L.DECK_M + 0.05]]:
		for def: Array in set_[0]:
			i += 1
			var p := L.w(Vector2(def[0], def[1]))
			Gen.piece(holder, "map_spawn", "%sSpawn%d" % [String(def[5]).to_pascal_case(), i], Gen.at(Vector3(p.x, float(set_[1]), p.y)),
				{"kinds": PackedStringArray(def[2]), "chance": def[3], "patrol": _patrol(p, def[4], float(set_[1])), "area": def[5], "squad_id": String(def[6]) if def.size() > 6 else ""})

func _pois(parent: Node3D) -> void:
	var holder := Gen.group(parent, "Labels")
	var i := 0
	for def: Array in POIS:
		i += 1
		Gen.piece(holder, "map_poi", "Label%d" % i, Gen.at(L.w3(Vector2(def[1], def[2]))), {"title": def[0]})

# ------------------------------------------------------------------ vegetation

## Trees and ground cover: real tree models standing on the placeholder tree border, a
## sparser stand in the forest, and distant trees on the scenery ground round the map.
func _vegetation(parent: Node3D) -> void:
	var holder := Gen.group(parent, "Vegetation")
	var ring := _forest_polygon()
	var keep: Array = []
	for p: Vector2 in [L.DEV_SPAWN, L.INSERTIONS[2][1], L.EXTRACTS[0][2]]:
		keep.append(p)
	var buckets := {"tree_fir": [[], [], []], "tree_spruce": [[], [], []], "tree_dead": [[], [], []], "bush": [[], [], []], "grass_tuft": [[], [], []], "rock": [[], [], []], "stump": [[], [], []]}
	# 1. the border: decorative trees (the slab behind them does the blocking)
	for band: PackedVector2Array in bands:
		_fill(band, BAND_STEP_PX, 1.0, true, buckets, keep, [], "band")
	# 2. the forest floor: solid trees, bushes and grass inside the border
	# Kept 4 m (16 px) off the slabs, so no trunk, rock or stump is a step up to a barrier.
	var wide: Array = []
	for band: PackedVector2Array in bands:
		for grown in Geometry2D.offset_polygon(band, 16.0, Geometry2D.JOIN_MITER):
			wide.append(grown)
	_fill(ring, FOREST_STEP_PX, 0.55, false, buckets, keep, wide, "forest")
	# 3. the scenery ground beyond the bounds
	for r: Rect2 in [Rect2(-700, -520, 3250, 520), Rect2(-700, 0, 700, 700), Rect2(1850, 0, 700, 700)]:
		_fill(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), APRON_STEP_PX, 0.8, true, buckets, keep, [], "apron")
	var n := 0
	for kind: String in buckets:
		for k in 3:
			var set_: Array = buckets[kind][k]
			if set_.is_empty():
				continue
			# One scatter per few hundred, so each stays editable.
			for chunk in range(0, set_.size(), 220):
				var pts := PackedVector3Array()
				var yaws := PackedFloat32Array()
				var scales := PackedFloat32Array()
				for e: Array in set_.slice(chunk, chunk + 220):
					pts.append(e[0])
					yaws.append(e[1])
					scales.append(e[2])
				n += pts.size()
				Gen.piece(holder, "map_scatter", "%s%d_%d" % [kind.to_pascal_case(), k, chunk / 220], Transform3D.IDENTITY, {"kind": kind, "solid": k == 1 and kind.begins_with("tree_"), "points": pts, "yaws": yaws, "scales": scales})
	print("BUILD vegetation: %d plants" % n)

## The forest the player walks in, in sketch pixels: grass north of the fence inside the trees.
func _forest_polygon() -> PackedVector2Array:
	var ring := PackedVector2Array()
	var cars_west: Array = L.CAR_ROWS["CarsWest"].duplicate()
	cars_west.reverse()
	for edge in [L.TREE_EDGES["West"], L.TREE_EDGES["HighwaySouthWest"], cars_west, L.TREE_EDGES["HighwayNorth"],
			L.CAR_ROWS["CarsEast"], L.TREE_EDGES["HighwaySouthEast"], L.TREE_EDGES["East"]]:
		for p: Vector2 in edge:
			if ring.is_empty() or not ring[ring.size() - 1].is_equal_approx(p):
				ring.append(p)
	ring.append(Vector2(L.BOUNDS_EAST_X + 10.0, L.NORTH_FENCE_Y))
	ring.append(Vector2(L.TREE_EDGES["West"][0].x, L.NORTH_FENCE_Y))
	return ring

## Plants on a jittered grid inside `poly` (sketch pixels). Index 0 of each bucket is
## "decorative border", 1 "forest floor", 2 "scenery" so each gets its own scatter.
func _fill(poly: PackedVector2Array, step: float, chance: float, decorative: bool, buckets: Dictionary, keep: Array, avoid: Array, tag: String) -> void:
	var box := Rect2(poly[0], Vector2.ZERO)
	for p in poly:
		box = box.expand(p)
	var slot := 2 if tag == "apron" else (0 if tag == "band" else 1)
	var y := box.position.y
	while y < box.end.y:
		var x := box.position.x
		while x < box.end.x:
			var at := Vector2(x, y) + Vector2(rng.randf_range(-0.45, 0.45), rng.randf_range(-0.45, 0.45)) * step
			x += step
			if rng.randf() > chance:
				continue
			if not Geometry2D.is_point_in_polygon(at + Vector2(0.013, 0.007), poly):
				continue
			if tag != "apron" and not _plantable(at, keep, avoid):
				continue
			if tag == "apron" and at.x > 0 and at.x < L.BOUNDS[2] and at.y > 0 and at.y < L.BOUNDS[3]:
				continue
			var w := L.w3(at)
			var yaw := rng.randf_range(0.0, 360.0)
			var roll := rng.randf()
			var kind := "tree_fir" if roll < 0.42 else ("tree_spruce" if roll < 0.82 else "tree_dead")
			buckets[kind][slot].append([w, yaw, rng.randf_range(0.9, 1.5) if decorative else rng.randf_range(0.8, 1.2)])
			# Ground cover under and between the forest floor's trees.
			if tag == "forest":
				for k in 2:
					var off := Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)) * step * 0.5
					if rng.randf() < 0.55 and _plantable(at + off, keep, avoid):
						var cover := "bush" if rng.randf() < 0.45 else ("grass_tuft" if rng.randf() < 0.8 else ("rock" if rng.randf() < 0.5 else "stump"))
						buckets[cover][1].append([L.w3(at + off), rng.randf_range(0.0, 360.0), rng.randf_range(0.8, 1.4)])
		y += step

## Clear of the roads, the gate, the spawn points and the border.
func _plantable(px: Vector2, keep: Array, avoid: Array) -> bool:
	# the highway and the access road, with a margin
	if px.y > 14.0 and px.y < 122.0:
		return false
	if px.x > 1040.0 and px.x < 1130.0 and px.y < L.NORTH_FENCE_Y + 30.0:
		return false
	if px.y > L.NORTH_FENCE_Y - 14.0:
		return false
	for k: Vector2 in keep:
		if k.distance_to(px) < 22.0:
			return false
	for band: PackedVector2Array in avoid:
		if Geometry2D.is_point_in_polygon(px, band):
			return false
	return true
