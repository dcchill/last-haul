class_name NeighborhoodDressing
extends RefCounted
## Dresses the quarantined neighborhood with catalog props: abandoned traffic, a reinforced
## quarantine line, an outdoor aid station, two survivor camps, evacuation luggage and overgrowth.
## Each row is [key, x, z, rotation, variant]. A spot that is taken is nudged to the nearest
## free place, and house fronts, doorways and a lane down each street always stay clear.

const ROWS := [
	# Elm Street traffic, parked against the curbs.
	["hatchback", -286.0, 97.6, 2.0, 2], ["delivery_van", -226.0, 102.4, 178.0, 3], ["pickup_truck", -160.0, 97.7, -4.0, 2],
	["motorcycle", -146.0, 102.6, 20.0, 1], ["utility_trailer", -128.0, 102.6, 180.0, 1], ["hatchback", -92.0, 102.5, 182.0, 1],
	["bicycle", -52.0, 97.4, 15.0, 2], ["delivery_van", -14.0, 97.6, 3.0, 2], ["vehicle_chassis", 40.0, 102.5, 8.0, 1],
	["pickup_truck", 95.0, 102.5, 176.0, 1], ["shopping_cart", -255.0, 102.7, 40.0, 3],
	["traffic_cone", -168.0, 97.4, 0.0, 0], ["traffic_cone", -171.0, 97.6, 30.0, 1], ["traffic_cone", -174.0, 97.3, 70.0, 2],
	# Birch Court, Oak Street and Cedar Loop traffic.
	["hatchback", -305.0, 147.6, 4.0, 1], ["bicycle", -262.0, 152.5, 70.0, 0], ["delivery_van", -180.0, 152.4, 180.0, 2],
	["motorcycle", -128.0, 147.6, -30.0, 2], ["vehicle_chassis", -60.0, 152.4, 176.0, 2],
	["military_truck", -112.6, 72.0, 90.0, 0], ["utility_trailer", 2.6, 130.0, 90.0, 2],
	# Sidewalk litter.
	["newspaper_dispenser", -205.0, 94.4, 180.0, 0], ["newspaper_dispenser", 25.0, 105.6, 0.0, 1],
	["garbage_pile", -258.0, 105.6, 0.0, 0], ["garbage_pile", -96.0, 94.3, 40.0, 3], ["garbage_pile", 64.0, 105.7, 200.0, 2],
	["construction_fencing", -30.0, 94.5, 0.0, 2], ["pavement_slab", -222.0, 143.6, 20.0, 2], ["pavement_slab", -52.0, 105.6, 110.0, 1],
	["puddle_overlay", -200.0, 101.5, 30.0, 1], ["puddle_overlay", -70.0, 98.2, 100.0, 2], ["puddle_overlay", -150.0, 151.4, 12.0, 3],
	["puddle_overlay", 20.0, 99.0, 70.0, 1],
	# Maple checkpoint.
	["razor_wire", -262.0, 49.4, 0.0, 0], ["razor_wire", -265.2, 49.4, 0.0, 2], ["razor_wire", -218.0, 49.4, 0.0, 1],
	["searchlight", -231.0, 50.6, 160.0, 0], ["ballistic_shield", -234.0, 50.6, 175.0, 1], ["field_radio", -228.5, 54.5, 30.0, 0],
	["military_locker", -253.0, 53.5, 90.0, 2], ["ammo_box", -251.0, 56.0, 25.0, 0],
	# Oak checkpoint.
	["razor_wire", -132.0, 49.4, 0.0, 2], ["razor_wire", -88.0, 49.4, 0.0, 0], ["searchlight", -101.0, 50.6, 200.0, 1],
	["ammo_pallet", -128.5, 52.5, 10.0, 1], ["weapon_case", -126.0, 56.4, 20.0, 1], ["weapon_rack", -132.0, 54.0, 90.0, 2],
	# Aid station on the green.
	["medical_cart", 37.5, 149.0, 90.0, 0], ["instrument_tray", 37.0, 143.0, 40.0, 1], ["iv_stand", 38.0, 139.0, 0.0, 1],
	["biohazard_bin", 48.5, 150.0, -90.0, 1], ["oxygen_rack", 48.6, 135.0, -90.0, 1], ["medical_case", 44.5, 142.0, 15.0, 3],
	["pharma_case", 47.5, 144.0, -30.0, 0], ["surgical_table", 36.5, 153.5, 90.0, 1], ["sample_rack", 49.0, 146.0, 0.0, 2],
	# Survivor camp behind 3 Birch Court.
	["scavenger_tent", -281.0, 179.0, 90.0, 2], ["makeshift_stove", -274.0, 181.0, 20.0, 0], ["campfire_ring", -271.0, 176.5, 0.0, 1],
	["scavenger_workbench", -262.0, 174.5, 180.0, 0], ["rainwater_collector", -265.0, 186.0, 0.0, 0], ["drying_rack", -277.0, 186.0, 5.0, 1],
	["notice_board", -272.0, 172.5, 180.0, 1], ["bedroll", -277.5, 175.0, 30.0, 1], ["bedroll", -279.0, 173.8, -10.0, 0],
	["scrap_storage", -259.0, 181.0, -20.0, 0], ["watch_post", -252.0, 190.0, 0.0, 0], ["supply_stash", -292.0, 191.0, 30.0, 0],
	["improvised_heater", -267.0, 179.0, 0.0, 0], ["backpack", -269.0, 173.5, 40.0, 3], ["duffel_bag", -276.5, 189.0, 15.0, 3],
	["food_cooler", -266.5, 182.5, 60.0, 0], ["tool_box", -260.5, 177.0, 25.0, 3],
	# Smaller camp behind 9 Birch Court.
	["tarp_shelter", -92.0, 184.0, 0.0, 1], ["sleeping_cot", -92.5, 186.0, 90.0, 0], ["improvised_heater", -83.0, 183.0, 0.0, 2],
	["scrap_barricade", -78.0, 189.0, 0.0, 1], ["bedroll", -87.0, 179.0, 70.0, 2], ["food_box", -80.0, 177.0, 20.0, 1],
	# Abandoned evacuation luggage.
	["suitcase", -228.0, 144.8, 30.0, 0], ["duffel_bag", -223.0, 155.8, -40.0, 0], ["backpack", -140.0, 155.6, 110.0, 1],
	["suitcase", -136.0, 144.6, 200.0, 2],
	# Hidden caches off the main paths.
	["buried_cache", -192.0, 192.0, 0.0, 1], ["buried_cache", 104.0, 188.0, 0.0, 0],
	# Overgrowth.
	["climbing_vines", -290.0, 47.1, 0.0, 1], ["climbing_vines", -170.0, 47.1, 0.0, 0], ["climbing_vines", -20.0, 47.1, 0.0, 2],
	["climbing_vines", 20.0, 195.9, 180.0, 1], ["climbing_vines", -200.0, 195.9, 180.0, 0],
	["fallen_trunk", -175.0, 190.0, 25.0, 1], ["stump", -150.0, 189.0, 0.0, 2], ["root_growth", -140.0, 191.0, 40.0, 0],
	["root_growth", -232.0, 174.0, 200.0, 1], ["mud_mound", -225.0, 188.0, 0.0, 2], ["stump", 92.0, 176.0, 0.0, 1],
	["leaf_litter", -300.0, 60.0, 20.0, 0], ["leaf_litter", -190.0, 60.0, 90.0, 1], ["leaf_litter", -60.0, 58.0, 160.0, 2],
	["leaf_litter", 60.0, 60.0, 240.0, 0], ["leaf_litter", -210.0, 185.0, 300.0, 1],
	["mushroom_cluster", -172.0, 186.0, 0.0, 1], ["mushroom_cluster", -146.0, 187.0, 60.0, 2], ["mushroom_cluster", 96.0, 174.0, 120.0, 3],
	["contaminated_vegetation", 19.0, 118.0, 0.0, 0], ["contaminated_vegetation", 38.0, 112.0, 80.0, 1], ["contaminated_vegetation", 16.0, 150.0, 160.0, 2],
	["contaminated_vegetation", 45.0, 128.0, 240.0, 1], ["contaminated_vegetation", 22.0, 127.0, 300.0, 2],
]
## Props that hug a fence or lie flat may overlap their neighbours.
const NO_BLOCK := ["climbing_vines", "puddle_overlay", "leaf_litter"]
const CELL := 8.0
const NUDGE_RINGS := 7
const NUDGE_STEP := 0.7
## Lanes kept open down the middle of each street: x, z, width, depth.
const LANES := [
	Rect2(-331.0, 98.7, 449.0, 2.6), Rect2(-331.0, 148.7, 331.0, 2.6), Rect2(-241.3, 47.0, 2.6, 149.0),
	Rect2(-111.3, 47.0, 2.6, 149.0), Rect2(-1.3, 100.0, 2.6, 69.0), Rect2(56.7, 100.0, 2.6, 69.0),
]

var z: ZonePerimeter
var root: Node3D
var _grid: Dictionary = {}
var placed := 0
var skipped: Array = []
var loot := 0

func _init(zone: ZonePerimeter, parent: Node3D) -> void:
	z = zone
	root = parent

func build(houses: Array) -> void:
	_block_houses(houses)
	_block_existing()
	for r in LANES:
		_block(r)
	for row in ROWS:
		_place(row)
	z.dressing_stats = {"placed": placed, "total": ROWS.size(), "skipped": skipped, "loot": loot}

func _place(row: Array) -> void:
	var key: String = row[0]
	var d := PropRegistry.def(key)
	var box: AABB = Props.entry(PropRegistry.variant_kind(d, row[4])).mesh.get_aabb()
	var at := Vector2(row[1], row[2])
	var spot := at if key in NO_BLOCK else _free_spot(at, box, row[3])
	if spot == Vector2.INF:
		skipped.append(key)
		return
	var before := z.containers.size()
	z.catalog_prop(root, key, Vector3(spot.x, _ground_y(spot), spot.y), row[3], row[4])
	loot += mini(z.containers.size() - before, 1)
	placed += 1
	var rect := _footprint(spot, box, row[3])
	if not key in NO_BLOCK:
		_block(rect)
	z.keep_clear(rect)

func _free_spot(at: Vector2, box: AABB, rot: float) -> Vector2:
	if not _hits(_footprint(at, box, rot)):
		return at
	for ring in range(1, NUDGE_RINGS + 1):
		var n := ring * 8
		for i in n:
			var a := TAU * i / n
			var p := at + Vector2(cos(a), sin(a)) * ring * NUDGE_STEP
			if not _hits(_footprint(p, box, rot)):
				return p
	return Vector2.INF

## Top-down bounds of a rotated prop, with a little walking room.
func _footprint(p: Vector2, box: AABB, rot: float) -> Rect2:
	var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(rot)), Vector3(p.x, 0, p.y))
	var w: AABB = xf * box
	return Rect2(w.position.x, w.position.z, w.size.x, w.size.z).grow(0.15)

func _ground_y(p: Vector2) -> float:
	var y := 0.0
	for r in z.streets.roads:
		for s in r.segments:
			var rect: Rect2 = z.streets._rect(r, s.x, s.y, r.lo, r.hi)
			if rect.has_point(p):
				return PerimeterStreets.ROAD_TOP
			if r.walks and rect.grow(PerimeterStreets.SW).has_point(p):
				y = PerimeterStreets.WALK_TOP
	return y

# ------------------------------------------------------------------ occupancy

func _block(r: Rect2) -> void:
	for cx in range(floori(r.position.x / CELL), floori(r.end.x / CELL) + 1):
		for cz in range(floori(r.position.y / CELL), floori(r.end.y / CELL) + 1):
			var k := Vector2i(cx, cz)
			if not _grid.has(k):
				_grid[k] = []
			_grid[k].append(r)

func _hits(r: Rect2) -> bool:
	for cx in range(floori(r.position.x / CELL), floori(r.end.x / CELL) + 1):
		for cz in range(floori(r.position.y / CELL), floori(r.end.y / CELL) + 1):
			for o in _grid.get(Vector2i(cx, cz), []):
				if r.intersects(o):
					return true
	return false

## House footprints with room around the doors, plus each front yard.
func _block_houses(houses: Array) -> void:
	for i in mini(houses.size(), Neighborhood.LOTS.size()):
		var l: Array = Neighborhood.LOTS[i]
		var h: HouseBuilder = houses[i]
		var ax := Neighborhood._axes(l[3])
		var c := Vector2(l[1], l[2])
		var r: Vector2 = ax[0]
		var f: Vector2 = ax[1]
		_block(_rect(c - r * h.W * 0.5 - f * h.D * 0.5, c + r * h.W * 0.5 + f * h.D * 0.5).grow(1.6))
		var yard: float = l[8]
		var lot: float = l[10]
		_block(_rect(c - r * lot * 0.5 + f * h.D * 0.5, c + r * lot * 0.5 + f * (h.D * 0.5 + yard)))

func _rect(a: Vector2, b: Vector2) -> Rect2:
	return Rect2(minf(a.x, b.x), minf(a.y, b.y), absf(b.x - a.x), absf(b.y - a.y))

func _block_existing() -> void:
	for key in z.batch._groups:
		var g: Dictionary = z.batch._groups[key]
		var box: AABB = Props.entry(g.kind).mesh.get_aabb()
		for xf: Transform3D in g.xforms:
			if xf.origin.z < Neighborhood.FZ0 - 4.0 or xf.origin.x > Neighborhood.FX1 + 4.0:
				continue
			var w: AABB = xf * box
			_block(Rect2(w.position.x, w.position.z, w.size.x, w.size.z))
	for c in z.containers:
		var parent := (c as Node).get_parent() as Node3D
		var p := z._rel_xform(parent)
		var mi := parent.get_child(0) as MeshInstance3D
		if mi != null and mi.mesh != null:
			var w: AABB = p * mi.mesh.get_aabb()
			_block(Rect2(w.position.x, w.position.z, w.size.x, w.size.z))
