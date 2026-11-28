class_name CityBlocks
extends RefCounted
## The city blocks east of Central Avenue, south of the Boulevard. City A is a
## three-storey brick row with storefronts on the Boulevard (pharmacy, convenience
## store, diner, laundromat) and apartments above. City B, on City Street, has a
## pawn shop under two floors of apartments. City C is Police Substation 9: front
## desk, holding cells, lockers and an armory, with offices and records upstairs.

const CA := Rect2(200, 62, 100, 26)
const CB := Rect2(200, 160, 50, 24)
const CC := Rect2(268, 160, 36, 24)

var z: ZonePerimeter
var pv: Paver
var root: Node3D
var a: CorridorBlock
var b: CorridorBlock
var c: CorridorBlock

func _init(zone: ZonePerimeter) -> void:
	z = zone

func build() -> void:
	root = Node3D.new()
	root.name = "CityBlocks"
	z.add_child(root)
	pv = Paver.new(root, "CityPaving", "concrete")
	_city_a()
	_city_b()
	_police()
	_grounds()
	_spawns()
	pv.finish()
	a.finish()
	b.finish()
	c.finish()

# ------------------------------------------------------------------ buildings

## A run of real apartments along `length` meters of corridor: two-bedroom, one-bedroom
## and studio units in turn from `start` in the mix. The last unit takes what is left.
func _apts(length: float, start := 0, tag := "") -> Array:
	const MIX := [[12.5, "unit_2bed"], [9.0, "unit_1bed"], [12.5, "unit_2bed"], [6.5, "unit_studio"], [9.0, "unit_1bed"]]
	var out := []
	var left := length
	var i := start
	while left > 0.01:
		var m: Array = MIX[i % MIX.size()]
		var w: float = m[0]
		var kind: String = m[1]
		if left - w < 6.5:
			w = 0.0
			kind = "unit_2bed" if left >= 11.5 else ("unit_1bed" if left >= 8.0 else "unit_studio")
		var e := [w, kind]
		if tag != "" and out.size() == 1:
			e.append({"tag": tag})
		out.append(e)
		if w == 0.0:
			break
		left -= w
		i += 1
	return out

func _city_a() -> void:
	var progs := [
		[
			[[20, "pharmacy_store", {"tag": "pharmacy_a", "street": [9.0, 2.2]}], [18, "convenience", {"tag": "convenience_a", "street": [8.0, 2.2]}],
				[14, "open", {"tag": "lobby_city_a", "recipe": "apt_lobby", "street": [5.8, 2.4]}], [24, "diner", {"tag": "diner_a", "street": [4.0, 2.2]}],
				[0, "laundromat", {"tag": "laundromat_a", "street": [11.0, 2.2]}]],
			[[16, "storage", {"tag": "pharmacy_stock", "door_mat": "metal"}], [12, "office"], [10, "restroom"], [14, "break", {"street": [4.0, 1.3], "street_kind": "door"}], [12, "storage"], [12, "supply", {"tag": "supply_city"}], [0, "storage"]],
		],
		[
			_apts(CA.size.x, 0, "apt_a1"),
			_apts(CA.size.x - 9.2, 1),
		],
		[
			_apts(CA.size.x, 2, "apt_a2"),
			_apts(CA.size.x - 9.2, 3),
		],
	]
	a = CorridorBlock.new(z, "City Block A", CA, 3, 6100, {
		"ext": "brick", "trim": "concrete_white", "front": "n", "core_side": "s",
		"inn": "plaster", "corr": "plaster_green", "floor_mat": "wood_floor", "ground_mat": "tile",
		"programs": progs, "win_spacing": 3.2, "win_w": 1.4, "boarded_every": 4,
		"light_color": Color(1.0, 0.85, 0.65),
	}).build()
	var k := a.b
	var fz := CA.position.y - 0.2
	# Shop signs over the storefronts (rot 180 faces north onto the Boulevard).
	k.sign("PHARMACY", Vector3(210, 3.1, fz), 180, 0.5, Color(0.2, 0.75, 0.35), "metal_white", Vector2(5.0, 0.8))
	k.block("medical_red", Vector3(204, 3.1, fz - 0.05), Vector3(0.7, 0.22, 0.06))
	k.block("medical_red", Vector3(204, 3.1, fz - 0.05), Vector3(0.22, 0.7, 0.06))
	k.sign("QUIK-STOP", Vector3(229, 3.1, fz), 180, 0.5, Color(0.95, 0.4, 0.1), "metal_white", Vector2(4.6, 0.8))
	k.sign("APARTMENTS 1100", Vector3(245, 3.0, fz), 180, 0.3, Color(0.9, 0.88, 0.8), "metal_black", Vector2(3.6, 0.5))
	k.sign("ROSE'S DINER", Vector3(264, 3.1, fz), 180, 0.55, Color(0.95, 0.3, 0.35), "metal_white", Vector2(6.0, 0.8))
	k.sign("SPIN CYCLE LAUNDRY", Vector3(288, 3.1, fz), 180, 0.42, Color(0.35, 0.6, 0.95), "metal_white", Vector2(6.4, 0.8))
	# Awnings
	for aw in [Vector2(210, 8.0), Vector2(229, 7.0), Vector2(264, 9.0), Vector2(288, 8.0)]:
		k.block("tarp" if int(aw.x) % 2 == 0 else "fabric_red", Vector3(aw.x, 2.75, fz - 0.9), Vector3(aw.y, 0.08, 1.8))
	k.sign("WE ARE STILL HERE  3RD FLOOR", Vector3(276, 8.6, fz), 180, 0.35, Color(0.92, 0.92, 0.9))
	# Set loot: the pharmacy stockroom keeps the last antibiotics.
	if a.tagged.has("pharmacy_stock"):
		var r: Interiors = a.tagged.pharmacy_stock
		z.loose(k.root, r.spot(Vector3(1.0, 0.03, 0.5)), "val_antibiotics", 0.45)
		z.landmarks["city_pharmacy_stock"] = r.center()
	if a.tagged.has("pharmacy_a"):
		var r: Interiors = a.tagged.pharmacy_a
		z.loose(k.root, r.spot(Vector3(-2.0, 0.03, 1.5)), "loose_med", 0.6)
		z.landmarks["city_pharmacy"] = r.center()
	if a.tagged.has("supply_city"):
		var r: Interiors = a.tagged.supply_city
		z.loose(k.root, r.spot(Vector3(0, 0.03, 0)), "ind_fuse", 0.25)
	if a.tagged.has("diner_a"):
		z.landmarks["city_diner"] = (a.tagged.diner_a as Interiors).center()
	if a.tagged.has("apt_a2"):
		var r: Interiors = a.tagged.apt_a2
		z.landmarks["city_a_f2"] = r.center()
	z.landmarks["city_a_lobby"] = Vector3(245, 0, CA.position.y + 4.0)
	z.landmarks["city_a_roof"] = Vector3(250, a.roof_y(), 70)
	z.poi("City Block A", Vector2(250, 75))

func _city_b() -> void:
	var progs := [
		[
			[[14, "pawn", {"tag": "pawn", "street": [5.0, 2.2]}], [18, "convenience", {"street": [7.0, 2.2]}], [0, "open", {"tag": "lobby_city_b", "recipe": "apt_lobby", "street": [7.0, 2.4]}]],
			[[12, "storage", {"tag": "pawn_back"}], [6, "restroom"], [14, "unit_2bed"], [0, "unit_2bed"]],
		],
		[
			_apts(CB.size.x, 0, "apt_b1"),
			_apts(CB.size.x - 4.65, 1),
		],
		[
			_apts(CB.size.x, 2, "apt_b2"),
			_apts(CB.size.x - 4.65, 3),
		],
	]
	b = CorridorBlock.new(z, "City Block B", CB, 3, 6200, {
		"ext": "brick_pale", "trim": "concrete_dark", "front": "n", "core_side": "s", "core_ends": ["w"],
		"inn": "plaster", "corr": "plaster", "floor_mat": "wood_floor", "ground_mat": "tile",
		"programs": progs, "win_spacing": 3.2, "win_w": 1.4, "boarded_every": 3,
		"light_color": Color(1.0, 0.85, 0.65),
	}).build()
	var k := b.b
	var fz := CB.position.y - 0.2
	k.sign("GOLD & GUN PAWN", Vector3(207, 3.1, fz), 180, 0.45, Color(0.95, 0.8, 0.25), "metal_black", Vector2(6.0, 0.8))
	k.sign("CORNER MART", Vector3(223, 3.1, fz), 180, 0.45, Color(0.3, 0.7, 0.4), "metal_white", Vector2(5.0, 0.8))
	k.sign("NO ENTRY — INFECTED INSIDE", Vector3(235.5, 1.8, fz - 0.05), 180, 0.22, Color(0.85, 0.12, 0.08))
	for aw in [Vector2(207, 8.0), Vector2(223, 9.0)]:
		k.block("fabric_green", Vector3(aw.x, 2.75, fz - 0.9), Vector3(aw.y, 0.08, 1.8))
	if b.tagged.has("pawn_back"):
		var r: Interiors = b.tagged.pawn_back
		r.loot("gun_safe", "Back Room Safe", "gun_safe")
	if b.tagged.has("pawn"):
		z.landmarks["city_pawn"] = (b.tagged.pawn as Interiors).center()
	if b.tagged.has("apt_b2"):
		z.landmarks["city_b_f2"] = (b.tagged.apt_b2 as Interiors).center()
	z.landmarks["city_b_roof"] = Vector3(238, b.roof_y(), 166)
	z.poi("City Block B", Vector2(225, 172))

func _police() -> void:
	var progs := [
		[
			[[18, "police_front", {"tag": "police_front", "street": [8.0, 2.0]}], [0, "office", {"tag": "police_office"}]],
			[[10, "cells", {"tag": "cells"}], [8, "lockers", {"tag": "police_lockers"}], [8, "armory", {"tag": "armory"}], [0, "restroom"]],
		],
		[
			[[12, "exec", {"tag": "chief"}], [12, "meeting"], [0, "break"]],
			[[12, "records", {"tag": "police_records"}], [10, "office"], [0, "supply"]],
		],
	]
	c = CorridorBlock.new(z, "Police Substation 9", CC, 2, 6300, {
		"ext": "concrete_white", "trim": "police_blue", "front": "n", "core_side": "s", "core_ends": ["e"],
		"inn": "plaster", "corr": "plaster_green", "floor_mat": "lino", "ground_mat": "lino",
		"programs": progs, "win_spacing": 3.0, "win_w": 1.4, "lit_every": 3,
	}).build()
	var k := c.b
	var fz := CC.position.y - 0.2
	k.sign("POLICE", Vector3(285, 4.6, fz), 180, 0.8, Color(0.92, 0.92, 0.95), "police_blue", Vector2(6.0, 1.2))
	k.sign("SUBSTATION 9", Vector3(285, 3.2, fz), 180, 0.3, Color(0.9, 0.9, 0.9))
	k.block("concrete_dark", Vector3(277, 3.0, fz - 1.4), Vector3(6.0, 0.22, 2.8))
	# Cell bars across the holding room.
	if c.tagged.has("cells"):
		var r: Interiors = c.tagged.cells
		z.landmarks["police_cells"] = r.center()
	if c.tagged.has("armory"):
		var r: Interiors = c.tagged.armory
		z.loose(k.root, r.spot(Vector3(0, 0.03, 0.8)), "loose_ammo", 0.7)
		z.landmarks["police_armory"] = r.center()
	if c.tagged.has("police_records"):
		var r: Interiors = c.tagged.police_records
		z.record(k.root, r.spot(Vector3(-1.5, 0.03, -1.0)), 20, "police_log", "paper")
		z.landmarks["police_f1"] = r.center()
	if c.tagged.has("chief"):
		var r: Interiors = c.tagged.chief
		z.loose(k.root, r.spot(Vector3(0.5, 0.03, 0)), "loose_valuable", 0.45)
	if c.tagged.has("police_front"):
		z.landmarks["police_front"] = (c.tagged.police_front as Interiors).center()
	# The last stand on the roof.
	var ry := c.roof_y()
	for sx in [276.0, 279.0, 282.0]:
		z.prop(k.root, "sandbags", Vector3(sx, ry, CC.position.y + 1.6), 0)
	z.container(k.root, "crate_mil", Vector3(279, ry, CC.position.y + 4.0), 0, "Rooftop Ammo Crate", "weapon_crate")
	z.prop(k.root, "body_bag", Vector3(284, ry, CC.position.y + 5.0), 80, false)
	z.ground_mark(Vector3(281, ry, CC.position.y + 3.0), "blood", 1.4)
	z.landmarks["police_roof"] = Vector3(282, ry, 176)
	z.poi("Police Substation", Vector2(286, 172))

# ------------------------------------------------------------------ grounds

func _grounds() -> void:
	var rr := RandomNumberGenerator.new()
	rr.seed = 6401
	var kinds := ["car", "car_white", "car_red", "car_green", "car_rust", "car_burnt"]
	# City A storefront lot between the Boulevard sidewalk (z 42) and the shops (z 62).
	pv.slab("asphalt", Rect2(200, 42, 100, 17))
	pv.slab("concrete", Rect2(198, 59, 104, 3))
	z.keep_clear(Rect2(198, 42, 104, 20))
	pv.bays_x(204, 44, 34, 1.0)
	pv.bays_x(204, 59, 34, -1.0)
	var k := 0
	for i in 34:
		for side in [0, 1]:
			if rr.randf() > 0.3:
				continue
			var p := Vector3(204 + 2.7 * (i + 0.5), Paver.TOP, 46.5 if side == 0 else 56.5)
			var kind: String = kinds[rr.randi() % kinds.size()]
			k += 1
			if k % 4 == 0 and kind != "car_burnt":
				z.container(root, kind, p, (0.0 if side == 0 else 180.0) + rr.randf_range(-5, 5), "Parked Car", "vehicle")
			else:
				z.prop(root, kind, p, (0.0 if side == 0 else 180.0) + rr.randf_range(-5, 5))
			if kind == "car_burnt":
				z.ground_mark(p, "scorch", 2.6)
	for bx in [215.0, 255.0, 285.0]:
		z.prop(root, "bench", Vector3(bx, Paver.TOP, 60.4), 180)
	for tx in [222.0, 262.0]:
		z.prop(root, "trash_can", Vector3(tx, Paver.TOP, 60.6), 0)
	z.prop(root, "barricade", Vector3(229, Paver.TOP, 52.0), 10)
	z.prop(root, "debris", Vector3(212, Paver.TOP, 60.0), 40, false)
	z.ground_mark(Vector3(264, 0, 58), "blood", 1.6)
	# City A back alley and courtyard (City Street north sidewalk at z 132).
	pv.slab("asphalt", Rect2(200, 90, 100, 12))
	pv.slab("asphalt", Rect2(240, 102, 8, 30))
	z.keep_clear(Rect2(198, 88, 104, 15))
	z.keep_clear(Rect2(238, 102, 12, 30))
	for dx in [208.0, 226.0, 262.0, 290.0]:
		z.prop(root, "dumpster", Vector3(dx, Paver.TOP, 91.6), 0)
	z.prop(root, "trash_bags", Vector3(210.5, Paver.TOP, 91.2), 20, false)
	z.prop(root, "trash_bags", Vector3(264.5, Paver.TOP, 91.0), 80, false)
	z.container(root, "truck_box", Vector3(275, Paver.TOP, 96.5), 90, "Diner Supply Truck", "house_kitchen")
	z.prop(root, "pallet_stack", Vector3(218, Paver.TOP, 92.0), 0)
	z.container(root, "crate", Vector3(296.5, Paver.TOP, 92.0), 0, "Laundry Crates", "crate")
	# Courtyard: chain fence, a few trees, clotheslines of tarp.
	z.fence_line(Vector2(200, 104), Vector2(238, 104), 2.0)
	z.fence_line(Vector2(250, 104), Vector2(300, 104), 2.0)
	for t in [Vector2(212, 114), Vector2(226, 122), Vector2(266, 112), Vector2(284, 124), Vector2(292, 110)]:
		z.prop(root, "tree_oak", Vector3(t.x, 0, t.y), t.x * 3.0, true, 1.1)
	z.prop(root, "swing_set", Vector3(274, 0, 120), 0)
	z.prop(root, "tarp_shelter", Vector3(216, 0, 124), 90)
	z.prop(root, "campfire", Vector3(219, 0, 121), 0, false)
	z.add_machine_site(root, "campfire", Vector3(219, 0, 121))
	z.container(root, "crate", Vector3(213, 0, 126), 30, "Survivor Cache", "survivor_stash")
	z.landmarks["city_courtyard"] = Vector3(225, 0, 118)
	# City B and police forecourts on City Street (south sidewalk ends at z 148).
	pv.slab("concrete", Rect2(198, 148, 54, 12))
	pv.slab("asphalt", Rect2(266, 148, 40, 12))
	pv.slab("gravel", Rect2(252, 150, 14, 40))
	z.keep_clear(Rect2(196, 148, 112, 44))
	z.prop(root, "plant_pot", Vector3(204, Paver.TOP, 156), 0)
	z.prop(root, "plant_pot", Vector3(246, Paver.TOP, 156), 0)
	z.prop(root, "bench", Vector3(215, Paver.TOP, 151), 0)
	z.prop(root, "car_burnt", Vector3(258, Paver.TOP, 166), 15)
	z.ground_mark(Vector3(258, 0, 166), "scorch", 2.8)
	z.prop(root, "dumpster", Vector3(252.5, Paver.TOP, 180), 90)
	z.prop(root, "trash_bags", Vector3(253, Paver.TOP, 176), 0, false)
	# Police lot: cruisers, barriers and sandbags at the door.
	z.prop(root, "police_car", Vector3(271, Paver.TOP, 153.5), 92)
	z.container(root, "police_car", Vector3(295, Paver.TOP, 153.0), 84, "Patrol Car", "vehicle")
	z.prop(root, "police_car", Vector3(301, Paver.TOP, 156.0), 110)
	for sx in [272.0, 282.0]:
		z.prop(root, "sandbags", Vector3(sx, Paver.TOP, 158.4), 0)
	z.prop(root, "jersey", Vector3(285, Paver.TOP, 150.5), 0)
	z.prop(root, "road_barrier", Vector3(277, Paver.TOP, 150.0), 0)
	z.prop(root, "floodlight", Vector3(267.5, Paver.TOP, 158.0), 30)
	z.ground_mark(Vector3(280, 0, 156), "blood", 1.8)
	z.prop(root, "body_bag", Vector3(289, Paver.TOP, 157.5), 10, false)

# ------------------------------------------------------------------ infected

func _spawns() -> void:
	var h := a.H
	var za := (a.c0 + a.c1) * 0.5
	z.spawn(Vector3(264, 0, 68), ["runner"], "diner", [], true, 0.0, 0.55)
	z.spawn(Vector3(290, 0, 68), ["runner"], "laundromat", [], true, 0.0, 0.45)
	z.spawn(Vector3(250, 0, za), ["runner"], "city a", [Vector3(206, 0, za), Vector3(294, 0, za)], false, 0.0, 0.45)
	z.spawn(Vector3(225, h, za), ["runner"], "city a", [Vector3(206, h, za), Vector3(294, h, za)], false, 0.0, 0.5)
	z.spawn(Vector3(268, h, 68), ["runner"], "city a", [], true, 0.0, 0.45)
	z.spawn(Vector3(240, 2 * h, za), ["stalker"], "city a", [Vector3(206, 2 * h, za), Vector3(294, 2 * h, za)], false, 0.0, 0.45)
	z.spawn(Vector3(250, 0, 51.5), ["runner", "runner"], "boulevard shops", [Vector3(206, 0, 51.5), Vector3(296, 0, 51.5)], false, 0.0, 0.5)
	z.spawn(Vector3(250, 0, 96), ["runner"], "city alley", [Vector3(204, 0, 96), Vector3(296, 0, 96)], false, 0.0, 0.45)
	z.spawn(Vector3(208, 0, 166), ["runner"], "pawn shop", [], true, 0.0, 0.5)
	z.spawn(Vector3(225, 2 * b.H, 166), ["runner"], "city b", [], true, 0.0, 0.45)
	z.spawn(Vector3(274, 0, 177), ["runner"], "police cells", [], true, 0.0, 0.55)
	z.spawn(Vector3(286, 0, (c.c0 + c.c1) * 0.5), ["stalker"], "police", [], false, 0.0, 0.45)
	z.spawn(Vector3(284, c.H, 166), ["runner"], "police", [], true, 0.0, 0.4)
	z.spawn(Vector3(285, 0, 153), ["runner"], "police lot", [Vector3(270, 0, 153), Vector3(300, 0, 153)], false, 0.0, 0.45)
