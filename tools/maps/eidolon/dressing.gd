extends RefCounted
## Outdoor dressing, vegetation, lights, loot and encounters of the Eidolon campus.
## World metres (layout.gd). Called by build.gd. Greybox dressing: enough to read
## the place, not final detail.

const L := preload("res://tools/maps/eidolon/layout.gd")
const Gen := preload("res://tools/maps/everglades/gen.gd")

## Props: [kind, x, z, yaw] or [kind, x, z, yaw, label, table] for searchable.
const PROPS := [
	# HQ forecourt: abandoned arrival
	["car_rust", 200, 250, 15], ["car_rust", 214, 254, -20], ["hatchback", 186, 246, 40, "Staff Car", "vehicle"],
	["bus", 232, 248, 8], ["jersey", 168, 244, 0], ["jersey", 176, 244, 0], ["traffic_cone", 184, 241, 0],
	["dumpster", 96, 230, 90], ["boxes", 100, 234, 20], ["debris", 150, 242, 0],
	# garage apron (the pit sits at x 330..356, z 80..104 — keep clear)
	["military_truck", 340, 66, 90, "Supply Truck", "military_crate"], ["pickup_truck", 380, 108, 60, "Pickup Truck", "vehicle"],
	["pallet_stack", 332, 80, 0], ["barrel", 344, 104, 0], ["barrel", 347, 104, 0],
	# R&D yard
	["forklift", 320, 320, -30], ["pallet_stack", 312, 316, 10], ["cable_spool", 328, 330, 30],
	["metal_crate", 330, 190, 20, "Yard Crate", "crate"], ["barrel", 316, 150, 0], ["debris", 350, 320, 60],
	# ramp bay approach
	["sandbags", 300, 372, 90], ["sandbags", 300, 380, 90], ["searchlight", 290, 366, 120],
	["watch_post", 382, 390, -90], ["jersey", 250, 420, 0], ["jersey", 258, 420, 0],
	# along the road
	["car_rust", 322, 176, 100], ["car_burnt", 306, 296, 95], ["car_rust", 290, 348, 5],
	["fuel_tanker", 278, 310, 85, "Fuel Tanker", "vehicle"],
	# west field
	["tarp_shelter", 150, 330, 20], ["campfire", 154, 334, 0], ["scavenger_tent", 140, 340, -30],
	["trash_bags", 160, 336, 0],
]

## Vegetation clumps inside the campus (the barrier band is in build.gd).
## [kind, x, z, yaw]
const GREEN := [
	["bush_cluster", 120, 260, 0], ["bush_cluster", 96, 262, 0], ["bush_cluster", 140, 268, 0],
	["tall_grass", 200, 300, 0], ["tall_grass", 220, 306, 0], ["tall_grass", 160, 300, 0],
	["tall_grass", 180, 360, 0], ["tall_grass", 240, 360, 0],
	["bush_cluster", 300, 250, 0], ["bush_cluster", 310, 340, 0],
	["tall_grass", 420, 200, 0], ["tall_grass", 440, 220, 0], ["bush_cluster", 440, 160, 0],
	["tall_grass", 60, 200, 0], ["bush_cluster", 40, 180, 0], ["tall_grass", 60, 380, 0],
]

## Marks: [kind, x, z, size m, direction].
const MARKS := [
	["oil", 200, 250, 1.8, -1], ["scorch", 214, 254, 2.2, -1], ["blood", 168, 244, 1.0, 90],
	["oil", 322, 176, 1.6, -1], ["scorch", 306, 296, 2.4, -1], ["blood", 300, 372, 0.9, -1],
	["drag", 300, 380, 1.2, 90], ["puddle", 150, 242, 2.2, -1], ["crack", 250, 300, 1.6, 0],
	["blood", 140, 340, 0.9, -1], ["stain", 320, 320, 1.5, -1], ["oil", 336, 100, 1.4, -1],
]

## Loose loot: [loot table, x, z, chance].
const LOOSE := [
	["loose_ammo", 300, 374, 0.5], ["loose_tech", 320, 322, 0.4], ["loose_med", 186, 246, 0.4],
	["loose_valuable", 214, 256, 0.3], ["loose_ammo", 154, 336, 0.5], ["loose_med", 142, 342, 0.4],
	["loose_tech", 334, 82, 0.45], ["loose_ammo", 292, 350, 0.45], ["loose_valuable", 100, 232, 0.3],
	["loose_tech", 352, 318, 0.4],
]

## Spawns: [x, z, kinds, chance, patrol offsets (relative to the spawn), area label].
const SPAWNS := [
	# infected courtyards (tree cover, south of HQ)
	[150, 270, ["runner"], 0.7, [[20, 10]], "courtyards"],
	[180, 275, ["runner"], 0.6, [[20, 10]], "courtyards"],
	[120, 280, ["stalker"], 0.5, [], "courtyards"],
	# open field: exposed
	[220, 340, ["runner"], 0.5, [[20, 10], [-20, 10]], "field"],
	[260, 330, ["stalker"], 0.4, [], "field"],
	# roads
	[330, 150, ["runner"], 0.5, [[-4, 50]], "road"],
	[292, 350, ["runner"], 0.5, [[-4, 30]], "road"],
	# treeline / west
	[40, 220, ["stalker"], 0.4, [], "west"],
	# ramp bay + R&D approach (armed survivors)
	[316, 366, ["scavenger"], 0.7, [[4, 14]], "ramp_bay"],
	[348, 322, ["scavenger"], 0.6, [[-8, -10]], "rd_yard"],
	[368, 200, ["scavenger"], 0.5, [], "rd_yard"],
	# garage
	[380, 60, ["runner"], 0.5, [[20, 0]], "garage"],
]

## Records: [id, model, x, z, y]. Model "paper" on the ground, "terminal" on a desk.
const RECORDS := [
	["eidolon_evac", "board", 120, 130, 0.0],
	["eidolon_lockdown", "terminal", 300, 400, 0.0],
]

## Roads as (x, z) world points for the raid map.
const ROADS := [
	[Vector2(365, 95), Vector2(330, 200), Vector2(318, 228), Vector2(310, 300), Vector2(283, 313), Vector2(288, 380), Vector2(318, 420)],
	[Vector2(318, 420), Vector2(360, 448), Vector2(395, 462)],
	[Vector2(110, 239), Vector2(60, 220), Vector2(20, 160), Vector2(8, 118)],
	[Vector2(283, 313), Vector2(180, 340), Vector2(57, 330)],
]

func build(parent: Node3D) -> void:
	var props := Gen.group(parent, "Props")
	var loot := Gen.group(parent, "Loot")
	var i := 0
	for def: Array in PROPS:
		i += 1
		var kind: String = def[0]
		var xf := Gen.at(Vector3(def[1], 0.0, def[2]), def[3])
		var node_name := "%s%d" % [kind.get_slice("#", 0).to_pascal_case(), i]
		if def.size() > 4:
			Gen.piece(loot, "map_container", node_name, xf, {"kind": kind, "label": def[4], "table": def[5]})
		else:
			Gen.piece(props, "map_prop", node_name, xf, {"kind": kind, "solid": true if not def[0].begins_with("campfire") else false})
	_vegetation(props)
	_marks(parent)
	_loose(loot)
	_spawns(parent)
	_pois(parent)
	_records(parent)
	_map_data(parent)
	print("BUILD dressing: %d props" % i)

func _vegetation(parent: Node3D) -> void:
	var holder := Gen.group(parent, "Vegetation")
	var i := 0
	for def: Array in GREEN:
		i += 1
		Gen.piece(holder, "map_prop", "Green%d" % i, Gen.at(Vector3(def[1], 0.0, def[2]), def[3]), {"kind": def[0], "solid": false})

func _marks(parent: Node3D) -> void:
	var holder := Gen.group(parent, "Marks")
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var i := 0
	for def: Array in MARKS:
		i += 1
		Gen.piece(holder, "map_mark", "Mark%d" % i, Gen.at(Vector3(def[1], 0.0, def[2])), {"kind": def[0], "size": def[3], "direction": def[4], "seed_state": rng.randi()})

func _loose(parent: Node3D) -> void:
	var holder := Gen.group(parent, "Loose")
	var i := 0
	for def: Array in LOOSE:
		i += 1
		Gen.piece(holder, "map_loose", "Loose%d" % i, Gen.at(Vector3(def[1], 0.08, def[2])), {"item": def[0], "chance": def[3]})

func _spawns(parent: Node3D) -> void:
	var holder := Gen.group(parent, "Spawns")
	var i := 0
	for def: Array in SPAWNS:
		i += 1
		var patrol := PackedVector3Array()
		for q: Array in def[4]:
			patrol.append(Vector3(q[0], 0.0, q[1]))
		Gen.piece(holder, "map_spawn", "Spawn%d" % i, Gen.at(Vector3(def[0], 0.05, def[1])),
			{"kinds": PackedStringArray(def[2]), "chance": def[3], "patrol": patrol, "area": def[5]})

func _pois(parent: Node3D) -> void:
	pass

func _records(parent: Node3D) -> void:
	var holder := Gen.group(parent, "Records")
	var i := 0
	for def: Array in RECORDS:
		i += 1
		Gen.piece(holder, "map_record", "Record%d" % i, Gen.at(Vector3(def[2], def[4], def[3])), {"record_id": def[0], "model": def[1]})

## Raid-map data: roads, buildings, water, areas, POIs.
func _map_data(parent: Node3D) -> void:
	var holder := Gen.group(parent, "MapData")
	for line: Array in ROADS:
		var points := PackedVector2Array()
		for p: Vector2 in line:
			points.append(p)
		Gen.piece(holder, "map_path", "Road%d" % (ROADS.find(line) + 1), Transform3D.IDENTITY, {"points": points, "width": 8.0, "color": L.MAP_ROAD})
	# Buildings: [title, rect]. From the layout rects.
	for b: Array in [
		["Eidolon HQ", L.HQ], ["Parking Garage", L.GARAGE], ["R&D Prototype", L.RD], ["Security Operations", L.SECURITY_OPS],
	]:
		var r := Rect2(b[1][0], b[1][1], b[1][2] - b[1][0], b[1][3] - b[1][1])
		Gen.piece(holder, "map_region", String(b[0]).replace(" ", ""), Transform3D.IDENTITY, {"type": "area", "size": r.size, "title": b[0], "color": Color(0.4, 0.42, 0.45)})
		var c := r.get_center()
		Gen.piece(holder, "map_poi", String(b[0]).replace(" ", "") + "Poi", Gen.at(Vector3(c.x, 0.0, c.y)), {"title": b[0]})
	for n in L.PONDS.size():
		var p: Array = L.PONDS[n]
		var r2 := Rect2(p[0], p[1], p[2] - p[0], p[3] - p[1])
		Gen.piece(holder, "map_region", "Pond%d" % (n + 1), Transform3D.IDENTITY, {"type": "area", "size": r2.size, "title": "Water", "color": L.MAP_WATER})
