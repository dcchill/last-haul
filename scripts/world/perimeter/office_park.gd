class_name OfficePark
extends RefCounted
## Northgate Office Park, east of Central Avenue between North Road and the
## Boulevard. Building A (four floors) faces south onto a surface parking plaza
## and Office Lane; Building B (podium parking plus two office floors) faces north
## across the lane, with a staff lot behind it on the Boulevard.

const A := Rect2(205, -150, 90, 30)
const B := Rect2(205, -52, 90, 30)

var z: ZonePerimeter
var pv: Paver
var root: Node3D
var a: CorridorBlock
var b: CorridorBlock

func _init(zone: ZonePerimeter) -> void:
	z = zone

func build() -> void:
	root = Node3D.new()
	root.name = "OfficePark"
	z.add_child(root)
	pv = Paver.new(root, "OfficeParkPaving", "concrete")
	_building_a()
	_building_b()
	_plaza_lot()
	_service_alley()
	_b_grounds()
	_spawns()
	pv.finish()
	a.finish()
	b.finish()

# ------------------------------------------------------------------ buildings

func _building_a() -> void:
	var progs := [
		[
			[[14, "break"], [10, "supply", {"tag": "supply_a0"}], [8, "restroom"], [12, "security", {"tag": "security_a"}], [12, "server", {"tag": "server_a0"}], [12.8, "office"], [0, "meeting"]],
			[[12, "office"], [10, "supply"], [8, "restroom"], [24, "open", {"tag": "lobby_a", "recipe": "office_lobby", "street": [10.0, 4.0]}], [14, "cubicles"], [10, "meeting"], [0, "office"]],
		],
		[
			[[16, "cubicles"], [8, "office"], [6, "restroom"], [8, "office"], [10, "meeting"], [16, "cubicles"], [8, "break"], [0, "supply"]],
			[[12, "meeting"], [10, "office"], [6, "restroom"], [18, "cubicles", {"tag": "cubes_a1"}], [8, "office"], [8, "office"], [20, "cubicles"], [0, "supply"]],
		],
		[
			[[16, "cubicles"], [8, "break"], [6, "restroom"], [12, "office"], [10, "meeting"], [16, "cubicles", {"tag": "cubes_a2"}], [0, "office"]],
			[[12, "meeting"], [10, "office"], [6, "restroom"], [14, "cubicles"], [10, "supply"], [22, "cubicles"], [0, "office"]],
		],
		[
			[[12, "exec", {"tag": "exec_a"}], [12, "exec"], [8, "restroom"], [10, "meeting"], [12, "records"], [10, "server", {"tag": "server_a3"}], [0, "office"]],
			[[14, "exec"], [8, "break"], [6, "restroom"], [16, "meeting", {"tag": "boardroom"}], [16, "cubicles"], [12, "office"], [10, "supply", {"tag": "supply_a3"}], [0, "office"]],
		],
	]
	a = CorridorBlock.new(z, "Northgate Building A", A, 4, 5100, {
		"ext": "panel_mauve", "trim": "concrete_dark", "front": "s", "core_side": "n",
		"floor_mat": "carpet", "ground_mat": "tile", "programs": progs, "win_spacing": 3.0, "win_w": 2.0,
	}).build()
	var k := a.b
	# Entrance canopy and signage over the lobby doors (x 245..249).
	k.block("concrete_dark", Vector3(247, 3.2, A.end.y + 1.8), Vector3(9.0, 0.25, 3.6))
	for xc in [243.2, 250.8]:
		k.column(xc, A.end.y + 3.3, 0, 3.1, 0.25, "steel")
	k.sign("NORTHGATE OFFICE PARK", Vector3(247, 4.6, A.end.y + 0.2), 0, 0.7, Color(0.9, 0.88, 0.84), "metal_grey", Vector2(8.6, 1.0))
	k.sign("BUILDING A", Vector3(247, 3.5, A.end.y + 3.62), 0, 0.3, Color(0.92, 0.9, 0.86))
	k.sign("ALL STAFF: REPORT TO MEDTAC FOR SCREENING", Vector3(238.5, 1.7, A.end.y + 0.2), 0, 0.2, Color(0.75, 0.12, 0.08))
	# Set loot
	if a.tagged.has("supply_a0"):
		var r: Interiors = a.tagged.supply_a0
		z.loose(k.root, r.spot(Vector3(0, 0.03, 0)), "ind_fuse", 0.3)
	if a.tagged.has("supply_a3"):
		var r: Interiors = a.tagged.supply_a3
		z.loose(k.root, r.spot(Vector3(0, 0.03, 0)), "ind_fuse", 0.2)
	if a.tagged.has("server_a3"):
		var r: Interiors = a.tagged.server_a3
		z.loose(k.root, r.spot(Vector3(0.6, 0.03, 0.4)), "loose_tech", 0.6)
	if a.tagged.has("exec_a"):
		var r: Interiors = a.tagged.exec_a
		z.loose(k.root, r.spot(Vector3(0, 0.03, 0)), "loose_valuable", 0.5)
	# Roof dressing: a survivor sniper roost on the south parapet.
	var ry := a.roof_y()
	z.prop(k.root, "sandbags", Vector3(232, ry, A.end.y - 1.6), 0)
	z.prop(k.root, "sandbags", Vector3(235, ry, A.end.y - 1.6), 0)
	z.container(k.root, "crate_mil", Vector3(233.5, ry, A.end.y - 3.6), 0, "Rooftop Stash", "survivor_stash")
	z.prop(k.root, "tarp_shelter", Vector3(238, ry, A.end.y - 4.5), 0)
	z.ground_mark(Vector3(236, ry, A.end.y - 3.0), "blood", 1.2)
	z.landmarks["office_a_lobby"] = Vector3(247, 0, A.end.y - 4.0)
	z.landmarks["office_a_f1"] = a.corridor_point(1, 0.3)
	z.landmarks["office_a_f3"] = a.corridor_point(3, 0.7)
	z.landmarks["office_a_roof"] = Vector3(250, ry, A.end.y - 6.0)
	z.poi("Office A", Vector2(250, -135))

func _building_b() -> void:
	var progs := [
		[[], []],
		[
			[[14, "cubicles"], [8, "office"], [10, "meeting"], [6, "restroom"], [14, "cubicles", {"tag": "cubes_b1"}], [10, "break"], [10, "office"], [0, "supply"]],
			[[16, "cubicles"], [8, "office"], [8, "office"], [12, "meeting"], [6, "restroom"], [18, "cubicles"], [12, "server", {"tag": "server_b"}], [0, "supply", {"tag": "supply_b"}]],
		],
		[
			[[12, "exec", {"tag": "exec_b"}], [10, "meeting"], [10, "break"], [8, "restroom"], [12, "office"], [18, "cubicles"], [0, "records"]],
			[[12, "exec"], [10, "office"], [10, "meeting"], [12, "office"], [6, "restroom"], [14, "cubicles"], [16, "cubicles", {"tag": "cubes_b2"}], [0, "supply"]],
		],
	]
	b = CorridorBlock.new(z, "Northgate Building B", B, 3, 5200, {
		"ext": "panel_mauve", "trim": "concrete_dark", "front": "n", "core_side": "n", "podium": true,
		"floor_mat": "carpet", "programs": progs, "win_spacing": 3.0, "win_w": 2.0,
	}).build()
	var k := b.b
	k.sign("NORTHGATE OFFICE PARK — BUILDING B", Vector3(250, 4.2, B.position.y - 0.2), 180, 0.55, Color(0.9, 0.88, 0.84), "metal_grey", Vector2(12.0, 0.9))
	k.sign("P1 PARKING", Vector3(B.position.x - 0.2, 3.1, -34.0), -90, 0.4, Color(0.95, 0.85, 0.3), "metal_black", Vector2(2.6, 0.6))
	k.sign("ELEVATORS OUT — USE STAIRS", Vector3(207.45, 2.6, b.c0 + 0.12), 0, 0.16, Color(0.9, 0.88, 0.8))
	# Podium dressing: parked cars along both long sides, keeping the middle aisle clear.
	var rr := RandomNumberGenerator.new()
	rr.seed = 5207
	var kinds := ["car", "car_white", "car_red", "car_green", "car_rust", "car_burnt"]
	var n := 0
	var x := B.position.x + 7.4
	while x < B.end.x - 7.0:
		for side in [0, 1]:
			if rr.randf() > 0.5:
				continue
			var zc: float = B.position.y + 2.9 if side == 0 else B.end.y - 2.9
			var p := Vector3(x, 0.03, zc)
			if _near_column(p):
				continue
			var kind: String = kinds[rr.randi() % kinds.size()]
			var rot := (0.0 if side == 0 else 180.0) + rr.randf_range(-5, 5)
			n += 1
			if n % 4 == 0 and kind != "car_burnt":
				z.container(k.root, kind, p, rot, "Commuter Car", "vehicle")
			else:
				z.prop(k.root, kind, p, rot)
		x += 2.8
	z.prop(k.root, "barrel", Vector3(B.end.x - 6.0, 0.03, B.end.y - 6.5), 0)
	z.prop(k.root, "trash_bags", Vector3(230, 0.03, b.c0 + 0.6), 0, false)
	z.prop(k.root, "barricade", Vector3(262, 0.03, b.c1 + 1.0), 15)
	z.ground_mark(Vector3(255, 0.03, (B.position.y + B.end.y) * 0.5), "drag", 1.6)
	z.ground_mark(Vector3(240, 0.03, (B.position.y + B.end.y) * 0.5 + 1.0), "blood", 1.4)
	if b.tagged.has("supply_b"):
		var r: Interiors = b.tagged.supply_b
		z.loose(k.root, r.spot(Vector3(0, 0.03, 0)), "ind_fuse", 0.25)
	if b.tagged.has("server_b"):
		var r: Interiors = b.tagged.server_b
		z.loose(k.root, r.spot(Vector3(0.5, 0.03, -0.4)), "loose_tech", 0.5)
	z.landmarks["office_b_podium"] = Vector3(250, 0, (B.position.y + B.end.y) * 0.5)
	z.landmarks["office_b_f1"] = b.corridor_point(1, 0.4)
	z.landmarks["office_b_f2"] = b.corridor_point(2, 0.6)
	z.landmarks["office_b_roof"] = Vector3(262, b.roof_y(), B.end.y - 5.0)
	z.poi("Office B", Vector2(250, -37))

func _near_column(p: Vector3) -> bool:
	var gx := fposmod(p.x - (B.position.x + 0.4), 9.0)
	return gx < 1.9 or gx > 7.1

# ------------------------------------------------------------------ grounds

## Surface parking plaza between Building A and Office Lane, split by a walkway
## from the lobby doors to the lane.
func _plaza_lot() -> void:
	var zt := A.end.y            # -120 (A's south facade)
	pv.slab("concrete", Rect2(203, zt, 94, 4.0))
	pv.slab("concrete", Rect2(244, zt + 4.0, 6, 26.5))
	pv.slab("asphalt", Rect2(201, zt + 4.0, 43, 24))
	pv.slab("asphalt", Rect2(250, zt + 4.0, 49, 24))
	pv.slab("asphalt", Rect2(212, zt + 28.0, 8, 2.5))
	pv.slab("asphalt", Rect2(280, zt + 28.0, 8, 2.5))
	z.keep_clear(Rect2(200, zt, 100, 31))
	var rr := RandomNumberGenerator.new()
	rr.seed = 5301
	var kinds := ["car", "car_white", "car_red", "car_green", "car_rust", "car_burnt"]
	var k := 0
	for seg in [[203.0, 15], [252.0, 17]]:
		var sx: float = seg[0]
		var cnt: int = seg[1]
		pv.bays_x(sx, zt + 4.5, cnt, 1.0)
		pv.bays_x(sx, zt + 27.5, cnt, -1.0)
		for i in cnt:
			for side in [0, 1]:
				if rr.randf() > 0.45:
					continue
				var p := Vector3(sx + 2.7 * (i + 0.5), Paver.TOP, zt + 7.0 if side == 0 else zt + 25.0)
				var kind: String = kinds[rr.randi() % kinds.size()]
				var rot := (0.0 if side == 0 else 180.0) + rr.randf_range(-6, 6)
				k += 1
				if k % 5 == 0 and kind != "car_burnt":
					z.container(root, kind, p, rot, "Commuter Car", "vehicle")
				else:
					z.prop(root, kind, p, rot)
				if kind == "car_burnt":
					z.ground_mark(p, "scorch", 2.6)
	# Lot lights, planters, benches on the apron.
	for lx in [222.0, 272.0]:
		z.prop(root, "streetlight", Vector3(lx, Paver.TOP, zt + 16.0), 0)
	for px in [214.0, 226.0, 238.0, 256.0, 268.0, 280.0]:
		z.prop(root, "plant_pot", Vector3(px, Paver.TOP, zt + 2.6), 0)
	z.prop(root, "bench", Vector3(232, Paver.TOP, zt + 2.8), 0)
	z.prop(root, "bench", Vector3(262, Paver.TOP, zt + 2.8), 0)
	z.prop(root, "trash_can", Vector3(242.5, Paver.TOP, zt + 3.0), 0)
	z.prop(root, "flag_pole", Vector3(241.5, Paver.TOP, zt + 1.6), 0)
	z.prop(root, "flag_pole", Vector3(252.5, Paver.TOP, zt + 1.6), 0)
	z.prop(root, "barricade", Vector3(236, Paver.TOP, zt + 16.0), 20)
	z.ground_mark(Vector3(246, 0, zt + 12.0), "blood", 1.3)
	# East side lot beside Building A.
	pv.slab("asphalt", Rect2(298, A.position.y, 18, 30))
	z.keep_clear(Rect2(296, A.position.y, 22, 30))
	pv.bays_z(303, A.position.y + 1.5, 10, -1.0)
	for i in 10:
		if i % 3 == 1:
			continue
		var p := Vector3(300.5, Paver.TOP, A.position.y + 1.5 + 2.7 * (i + 0.5))
		if i == 4:
			z.container(root, "car_white", p, 90, "Manager's Car", "vehicle")
		else:
			z.prop(root, kinds[i % 5], p, 90 + rr.randf_range(-5, 5))
	z.prop(root, "dumpster", Vector3(313, Paver.TOP, A.position.y + 3.0), 0)

## Service alley behind Building A off North Road.
func _service_alley() -> void:
	var zn := A.position.y
	pv.slab("asphalt", Rect2(200, zn - 10.0, 100, 8.0))
	pv.slab("asphalt", Rect2(222, zn - 12.0, 8, 2.0))
	z.keep_clear(Rect2(200, zn - 12.0, 100, 12.0))
	for dx in [214.0, 236.0, 266.0, 288.0]:
		z.prop(root, "dumpster", Vector3(dx, Paver.TOP, zn - 3.4), 0)
	z.prop(root, "trash_bags", Vector3(216.5, Paver.TOP, zn - 3.0), 30, false)
	z.prop(root, "trash_bags", Vector3(268.5, Paver.TOP, zn - 2.8), 70, false)
	z.container(root, "truck_box", Vector3(250, Paver.TOP, zn - 6.0), 90, "Delivery Van", "crate")
	z.prop(root, "generator", Vector3(280, Paver.TOP, zn - 2.6), 0)
	z.prop(root, "pallet_stack", Vector3(258, Paver.TOP, zn - 2.8), 0)
	z.container(root, "locker", Vector3(296.6, Paver.TOP, zn - 3.0), -90, "Maintenance Locker", "tool_cabinet")
	z.landmarks["office_alley"] = Vector3(240, 0, zn - 6.0)

## Building B forecourt on Office Lane, podium drives and the staff lot behind it.
func _b_grounds() -> void:
	var zn := B.position.y
	var zs := B.end.y
	# Forecourt (Office Lane south sidewalk is at z -77.5 .. -74.5).
	pv.slab("concrete", Rect2(228, -74.5, 44, zn + 74.5))
	pv.slab("concrete", Rect2(203, zn - 3.0, 94, 3.0))
	z.keep_clear(Rect2(226, -74.5, 48, zn + 74.5))
	z.keep_clear(Rect2(200, zn - 3.0, 100, 3.0))
	for px in [232.0, 240.0, 260.0, 268.0]:
		z.prop(root, "plant_pot", Vector3(px, Paver.TOP, -66.0), 0)
	z.prop(root, "bench", Vector3(236, Paver.TOP, -60.0), 180)
	z.prop(root, "bench", Vector3(264, Paver.TOP, -60.0), 180)
	z.prop(root, "sign_board", Vector3(250, Paver.TOP, -71.0), 0)
	z.prop(root, "flag_pole", Vector3(244, Paver.TOP, -63.0), 0)
	z.prop(root, "flag_pole", Vector3(256, Paver.TOP, -63.0), 0)
	z.prop(root, "tent_mil", Vector3(282, 0, -66.0), 0)
	z.container(root, "crate_mil", Vector3(286, 0, -62.0), 0, "Screening Supplies", "medical_cabinet")
	for i in 3:
		z.prop(root, "tree_fir", Vector3(212.0 + i * 6.0, 0, -66.0), i * 70.0, true, 1.1)
	# Drives into the podium from Central Avenue and the East Ring Road.
	var dz := b.c0 + 1.5
	pv.slab("asphalt", Rect2(160, dz, B.position.x - 160 + 0.2, 6.0))
	pv.slab("asphalt", Rect2(B.end.x - 0.2, dz, 318.0 - B.end.x + 0.2, 6.0))
	z.keep_clear(Rect2(160, dz - 1.0, 45, 8.0))
	z.keep_clear(Rect2(295, dz - 1.0, 23, 8.0))
	z.prop(root, "boom_gate", Vector3(200, Paver.TOP, dz + 0.4), 0)
	z.prop(root, "booth", Vector3(201.5, 0, dz - 2.0), 0)
	# Staff lot behind Building B (Boulevard north sidewalk at z 20).
	pv.slab("asphalt", Rect2(201, zs + 2.0, 98, 34.0))
	z.keep_clear(Rect2(200, zs + 1.0, 100, 41.0))
	var rr := RandomNumberGenerator.new()
	rr.seed = 5401
	var kinds := ["car", "car_white", "car_red", "car_green", "car_rust", "car_burnt", "truck_box"]
	var k := 0
	# Bays at +3..+8, +14..+19 | +19..+24, +30..+35 (from the facade), 6 m aisles between.
	for row in [zs + 3.0, zs + 19.0]:
		pv.bays_x(204, row, 34, 1.0)
		pv.bays_x(204, row + 16.0, 34, -1.0)
		for i in 34:
			for side in [0, 1]:
				if rr.randf() > 0.3:
					continue
				var p := Vector3(204 + 2.7 * (i + 0.5), Paver.TOP, row + 2.5 if side == 0 else row + 13.5)
				var kind: String = kinds[rr.randi() % kinds.size()]
				if kind == "truck_box" and side == 0:
					kind = "car"
				var rot := (0.0 if side == 0 else 180.0) + rr.randf_range(-6, 6)
				k += 1
				if k % 6 == 0 and not kind in ["car_burnt", "truck_box"]:
					z.container(root, kind, p, rot, "Staff Car", "vehicle")
				else:
					z.prop(root, kind, p, rot)
	for lp in [Vector2(225, zs + 11.0), Vector2(275, zs + 27.0)]:
		z.prop(root, "streetlight", Vector3(lp.x, Paver.TOP, lp.y), 90)
	z.prop(root, "dumpster", Vector3(299.5, Paver.TOP, zs + 4.0), -90)
	z.landmarks["office_b_lot"] = Vector3(250, 0, zs + 11.0)

# ------------------------------------------------------------------ infected

func _spawns() -> void:
	var ya := a.H
	var zc := (a.c0 + a.c1) * 0.5
	# Building A
	z.spawn(Vector3(247, 0, A.end.y - 5.0), ["runner"], "office a", [], true, 0.0, 0.6)
	z.spawn(Vector3(240, 0, A.end.y - 6.0), ["runner"], "office a", [], true, 0.0, 0.45)
	z.spawn(Vector3(222, 0, zc), ["runner"], "office a", [Vector3(212, 0, zc), Vector3(288, 0, zc)], false, 0.0, 0.5)
	z.spawn(Vector3(270, ya, zc), ["runner"], "office a", [Vector3(214, ya, zc), Vector3(286, ya, zc)], false, 0.0, 0.55)
	z.spawn(Vector3(217, ya, A.end.y - 5.0), ["runner"], "office a", [], true, 0.0, 0.45)
	z.spawn(Vector3(268, 2 * ya, A.position.y + 6.0), ["stalker"], "office a", [], false, 0.0, 0.45)
	z.spawn(Vector3(230, 2 * ya, zc), ["runner"], "office a", [], true, 0.0, 0.45)
	z.spawn(Vector3(250, 3 * ya, zc), ["stalker"], "office a", [Vector3(214, 3 * ya, zc), Vector3(286, 3 * ya, zc)], false, 0.0, 0.5)
	z.spawn(Vector3(262, 4 * ya, A.end.y - 6.0), ["runner"], "office a roof", [], true, 0.0, 0.35)
	# Building B: a brute holds the podium.
	var bz := (B.position.y + B.end.y) * 0.5
	z.spawn(Vector3(250, 0, bz), ["brute"], "office podium", [], false, 14.0, 0.6)
	z.spawn(Vector3(228, 0, bz), ["runner"], "office podium", [Vector3(214, 0, bz), Vector3(286, 0, bz)], false, 0.0, 0.5)
	z.spawn(Vector3(240, b.H, (b.c0 + b.c1) * 0.5), ["runner"], "office b", [], true, 0.0, 0.5)
	z.spawn(Vector3(275, 2 * b.H, B.end.y - 5.0), ["stalker"], "office b", [], false, 0.0, 0.45)
	# Lots
	z.spawn(Vector3(225, 0, A.end.y + 16.0), ["runner"], "office plaza", [Vector3(206, 0, A.end.y + 16.0), Vector3(296, 0, A.end.y + 16.0)], false, 0.0, 0.55)
	z.spawn(Vector3(260, 0, B.end.y + 11.0), ["runner"], "office lot", [Vector3(210, 0, B.end.y + 11.0), Vector3(290, 0, B.end.y + 11.0)], false, 0.0, 0.45)
