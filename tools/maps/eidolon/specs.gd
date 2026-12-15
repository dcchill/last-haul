extends RefCounted
## Floor plans of the Eidolon buildings in the format of tools/maps/eidolon/shells.gd
## (read its header). All coordinates are WORLD x/z metres, N = -Z. Surface footprints
## and openings in the ground are repeated in layout.gd; keep the two in step.
## Brief: docs/development/eidolon/brief.md.
##
## Keys (data/items.json), placed by dressing.gd: key_eidolon_cache on the boardroom
## table, key_eidolon_security on the Security Operations desk, key_eidolon_proto on a
## bench in the R&D prototype hall.

const L := preload("res://tools/maps/eidolon/layout.gd")
const CoreHall := preload("res://tools/maps/eidolon/core_hall.gd")

## Where the keys lie (world x/z); dressing.gd adds the height.
const BOARD_TABLE := Vector2(139.5, 76.0)
const OPS_DESK := Vector2(214.0, 311.0)
const PROTO_BENCH := Vector2(306.0, 140.0)

static func buildings() -> Dictionary:
	return {
		"hq": _hq(),
		"rd": _rd(),
		"security": _security(),
		"stairhouse": _stair_house(),
		"sub": _sub(),
	}

# ------------------------------------------------------------------ furniture helpers

## `kind` repeated on a grid, in world positions.
static func _grid(kind: String, origin: Vector2, step: Vector2, cols: int, rows: int, yaw := 0.0, alternate := false) -> Array:
	var out := []
	for j in rows:
		for i in cols:
			var y := yaw + (180.0 if alternate and j % 2 == 1 else 0.0)
			out.append([kind, "A", origin + Vector2(i * step.x, j * step.y), y])
	return out

static func _a(kind: String, x: float, z: float, yaw := 0.0) -> Array:
	return [kind, "A", Vector2(x, z), yaw]

## A searchable piece at a world position.
static func _s(kind: String, x: float, z: float, yaw: float, label: String, table: String) -> Array:
	return ["#" + kind, "A", Vector2(x, z), yaw, [label, table]]

## A searchable piece against a wall.
static func _w(kind: String, side: String, at: float, label: String, table: String) -> Array:
	return ["#" + kind, side, at, [label, table]]

static func _loose(table: String, x: float, z: float, chance: float) -> Array:
	return ["$" + table, "A", Vector2(x, z), 0.0, chance]

## A desk with its chair, facing north unless turned.
static func _desk(x: float, z: float, yaw := 0.0, label := "", table := "office_desk") -> Array:
	var back := Vector2(0, 0.75).rotated(-deg_to_rad(yaw))
	var desk: Array = _a("desk", x, z, yaw) if label == "" else _s("desk", x, z, yaw, label, table)
	return [desk, ["chair", "A", Vector2(x, z) + back, yaw + 180.0]]

static func _join(parts: Array) -> Array:
	var out := []
	for p: Array in parts:
		if p.is_empty():
			continue
		if p[0] is Array:
			out.append_array(p)
		else:
			out.append(p)
	return out

## `n` of `kind` spread evenly from one world position to another, both included.
static func _run(kind: String, x0: float, z0: float, x1: float, z1: float, n: int, yaw := 0.0) -> Array:
	var out := []
	for i in n:
		var p := Vector2(x0, z0).lerp(Vector2(x1, z1), float(i) / maxi(1, n - 1))
		out.append([kind, "A", p, yaw])
	return out

## Two desks back to back, chairs outside.
static func _pod(x: float, z: float, label := "", table := "office_desk") -> Array:
	return _join([_desk(x, z + 0.46, 0.0, label, table), _desk(x, z - 0.46, 180.0)])

## A conference table running along X (yaw 0) or Z (yaw 90) with chairs down both sides.
static func _meet(x: float, z: float, yaw := 0.0) -> Array:
	var out: Array = [_a("conference_table", x, z, yaw)]
	for side: float in [-1.0, 1.0]:
		for i in 3:
			var off := Vector2(-1.3 + i * 1.3, side * 1.6).rotated(-deg_to_rad(yaw))
			out.append(["chair", "A", Vector2(x, z) + off, yaw + (0.0 if side < 0.0 else 180.0)])
	return out

## A cafe table with two chairs.
static func _table(x: float, z: float) -> Array:
	return [_a("dining_table", x, z), ["dining_chair", "A", Vector2(x, z - 1.1), 0.0], ["dining_chair", "A", Vector2(x, z + 1.1), 180.0]]

## Two sofas facing each other over a coffee table.
static func _seats(x: float, z: float) -> Array:
	return [_a("sofa", x, z - 1.5, 0), _a("coffee_table", x, z), _a("sofa", x, z + 1.5, 180)]

## Server racks shoulder to shoulder: solid rows `n` racks long running east from (x, z).
static func _racks(x: float, z: float, n: int, rows := 1, gap := 4.0) -> Array:
	return _grid("server_rack", Vector2(x, z), Vector2(0.66, gap), n, rows)

## Two rows of cubicles back to back, `n` wide running east from (x, z), open to the
## aisles north and south.
static func _bank(x: float, z: float, n: int) -> Array:
	return _grid("cubicle", Vector2(x, z), Vector2(2.5, 2.45), n, 2, 180.0, true)

## Columns on a grid.
static func _cols(x0: float, z0: float, dx: float, dz: float, nx: int, nz: int) -> Array:
	var out := []
	for j in nz:
		for i in nx:
			out.append(Vector2(x0 + i * dx, z0 + j * dz))
	return out

static func _room(r: Array, recipe: String, opts := {}) -> Array:
	return [r[0], r[1], r[2], r[3], recipe, opts]

## The two rack rows of every cold aisle in the core, facing into it.
static func _pods() -> Array:
	var out := []
	for p: Array in CoreHall.PODS:
		for side: float in [-1.0, 1.0]:
			for i in CoreHall.POD_RACKS:
				out.append(["server_rack", "A", Vector2(float(p[0]) + i * 0.66, float(p[1]) + side * CoreHall.POD_HALF), 0.0 if side < 0.0 else 180.0])
	return out

# ------------------------------------------------------------------ corporate HQ
# Ground floor is what visitors and staff used: reception, the atrium and gallery,
# the cafeteria, post and print, the clinic and open-plan teams. The first floor is
# engineering and its server room. The top floor is the executive suite. Staff tried
# to hold the doors during the lockdown, so barricades stand at the ways in.

static func _hq() -> Dictionary:
	var win := [2.6, 0.75, 2.9, 3.5, 0.6]
	var ground := {
		"y": 0.0, "h": 4.24, "win": win,
		"rooms": {
			# paper archive: long aisles with one cross aisle
			"archive": _room([79, 51, 101, 76], "storage", {"light": "off", "mess": ["papers", "mould"], "f": _join([
				_run("shelf_metal", 83.0, 55.5, 89.0, 55.5, 4), _run("shelf_metal", 93.5, 55.5, 97.5, 55.5, 3),
				_run("shelf_metal", 83.0, 59.8, 89.0, 59.8, 4), _run("shelf_metal", 93.5, 59.8, 97.5, 59.8, 3),
				_run("shelf_metal", 83.0, 64.1, 89.0, 64.1, 4), _run("shelf_metal", 93.5, 64.1, 97.5, 64.1, 3),
				_run("shelf_metal", 83.0, 68.4, 89.0, 68.4, 4), _run("shelf_metal", 93.5, 68.4, 95.5, 68.4, 2),
				_w("boxes", "N", 0.2, "Archive Boxes", "crate"), _a("boxes", 91.2, 62, 70), _a("tool_trolley", 85, 72.6, 20), _a("debris", 91.5, 72.5)]),
				"spawns": [[["stalker"], 0.35, true, Vector2(91, 62)]]}),
			"arch_desk": _room([79, 76, 101, 88], "office", {"light": "dim", "mess": ["papers", "mould"], "w": [[86.0, 80.4, 94.0, 80.4, "counter"]], "f": _join([
				_desk(87.5, 82.2, 0, "Archivist's Desk"), _desk(92.5, 82.2, 0), _run("filing_cabinet", 80.0, 79.0, 80.0, 82.5, 5, 90),
				_w("filing_cabinet", "W", 0.9, "Archive Index", "filing_drawer"), _table(96, 84), _a("copier", 83, 86.6, 180), _a("boxes", 98, 78, 30)])}),
			# staff cafeteria: columns, two seating halves and a servery counter before the kitchen
			"cafeteria": _room([101, 51, 147, 72], "break", {"light": "fluor", "grid": 11.0, "lit": 0.6, "floor": "lino", "mess": ["papers", "mould"],
				"p": _cols(112.5, 61.5, 11.5, 0, 3, 1), "w": [[142.6, 53.5, 142.6, 61.5, "counter"], [105.0, 61.5, 109.5, 61.5, "low"], [128.0, 61.5, 132.0, 61.5, "low"]], "f": _join([
				_table(106, 55.5), _table(117.5, 55.5), _table(123, 55.8), _table(129.5, 55.5), _table(135.5, 55.5),
				_table(106, 67), _table(112, 67), _table(118, 67.2), _table(124, 66.5), _table(130.5, 67),
				# a table barricade thrown across the way to the north door
				_a("vending", 109.6, 54.4, 35), _a("dining_table", 114.2, 54.8, 70), _a("boxes", 108.4, 52.6, 80),
				["fridge", "E", 0.9], _a("kitchen_counter", 145.9, 55.5, -90), _a("display_case", 141.4, 64.5, 90),
				_w("vending", "S", 0.04, "Vending Machine", "food_supply"), _w("vending", "S", 0.09, "Vending Machine", "food_supply"), ["water_cooler", "W", 0.8],
				_a("trash_can", 102, 52.2), _a("trash_can", 138, 70.6), _a("plant_pot", 120, 61.5), _a("shopping_cart", 137, 62, 40)]),
				"spawns": [[["drifter"], 0.6, false, Vector2(121, 62)]]}),
			"kitchen": _room([147, 51, 162, 65], "kitchen", {"light": "off", "floor": "tile", "mess": ["mould"], "w": [[151.0, 57.6, 157.5, 57.6, "counter"]], "f": [
				_w("fridge", "E", 0.15, "Staff Fridge", "food_supply"), ["fridge", "E", 0.35], ["stove", "N", 0.1], ["stove", "N", 0.22], ["kitchen_counter", "N", 0.85],
				["kitchen_counter", "S", 0.25], _a("tool_trolley", 154, 55.5, 15), _a("dining_table", 154, 60.8, 90), _w("kitchen_counter", "E", 0.8, "Cupboards", "house_kitchen"), ["trash_bags", "E", 0.6]]}),
			"pantry": _room([147, 65, 162, 72], "supply", {"light": "off", "floor": "tile", "mess": ["mould"], "f": _join([
				_run("shelf_metal", 151.0, 67.4, 157.0, 67.4, 3), _w("pantry_cabinet", "S", 0.8, "Pantry", "house_kitchen"), _a("food_box", 150, 70.5), _a("boxes", 159, 69.8, 90)])}),
			# post room: sorting tables in the middle, pigeonhole shelving round them
			"mail": _room([162, 51, 177, 72], "supply", {"light": "dim", "mess": ["papers"], "f": _join([
				_run("shelf_metal", 165, 55, 171, 55, 3), _a("workbench", 168, 59.5), _a("workbench", 172, 59.5), _a("workbench", 168, 64.5, 180),
				_a("boxes", 173.5, 64.5, 25), _a("boxes", 165, 68.5, -15), _w("boxes", "S", 0.3, "Undelivered Parcels", "crate"), _a("shopping_cart", 172, 68, 180),
				["tool_trolley", "W", 0.8], _a("pallet_stack", 174.8, 53.2, 10), _a("copier", 163.2, 58, 90)])}),
			# the stair lobby doubled as the staff security checkpoint
			"stair_ne": _room([177, 51, 199, 72], "hall", {"light": "red", "floor": "concrete", "w": [[179.0, 63.4, 183.4, 63.4, "low"], [192.8, 63.4, 196.4, 63.4, "low"]], "f": _join([
				_a("guard_desk", 181.5, 61.8, 0), _a("metal_detector", 185.6, 63.4), _a("metal_detector", 190.6, 63.4), _w("locker", "E", 0.35, "Staff Locker", "locker"), ["locker", "E", 0.15],
				_a("bench", 182, 70.5, 180), _a("sandbags", 189, 68, 15), _a("trash_can", 178, 52.2)])}),
			"corridor_n": _room([101, 72, 177, 77], "hall", {"light": "fluor", "grid": 9.0, "lit": 0.45, "floor": "lino", "mess": ["papers"], "f": [
				["water_cooler", "N", 0.1], ["plant_pot", "N", 0.65], ["bench", "S", 0.2], ["bench", "N", 0.42], ["vending", "S", 0.58],
				["filing_cabinet", "S", 0.86], ["trash_bags", "N", 0.92], _a("tool_trolley", 117, 75.2, 80), _a("boxes", 158, 73, 8)]}),
			"lounge": _room([101, 77, 129, 88], "living", {"light": "warm", "mess": ["mould", "papers"], "w": [[115.5, 79.2, 115.5, 84.4, "screen"]], "f": _join([
				_seats(107, 82.5), ["tv_stand", "W", 0.3], _a("armchair", 111, 82.5, -90), _table(120.5, 80), _table(125.5, 84),
				_w("vending", "N", 0.9, "Snack Machine", "food_supply"), ["bookshelf", "S", 0.3], ["bookshelf", "S", 0.38], ["water_cooler", "N", 0.45], _a("plant_pot", 127.8, 78.2)])}),
			"atrium_n": _room([129, 77, 150, 88], "hall", {"light": "off", "floor": "concrete", "mess": ["overgrown"], "w": [[132.0, 82.6, 135.6, 82.6, "low"], [143.4, 82.6, 147.0, 82.6, "low"]], "f": [
				_a("plant_pot", 132.8, 84.4), _a("plant_pot", 146, 84.4), _a("bench", 133.8, 81.6), _a("bench", 145.2, 81.6), _w("notice_board", "W", 0.3, "Evacuation Board", "filing_drawer"), ["trash_can", "E", 0.8]]}),
			"office_n": _room([150, 77, 163, 88], "office", {"light": "dim", "mess": ["papers"], "f": _join([
				_pod(153.4, 83, "Planner's Desk"), _pod(159.6, 83), _w("filing_cabinet", "W", 0.2, "Project Files", "filing_drawer"), ["filing_cabinet", "W", 0.3], ["bookshelf", "S", 0.5]])}),
			"huddle": _room([163, 77, 177, 88], "meeting", {"light": "off", "mess": ["papers"], "f": _join([
				_meet(170, 83), ["whiteboard", "E", 0.5], _w("electronics_case", "S", 0.1, "Conference Kit", "electronics_case"), ["plant_pot", "S", 0.95]])}),
			"copy": _room([177, 72, 199, 88], "supply", {"light": "off", "mess": ["papers", "cables"], "f": _join([
				_run("copier", 181, 73, 187.5, 73, 4), _run("shelf_metal", 182, 82.5, 188, 82.5, 4), _run("shelf_metal", 193, 76, 197, 76, 3),
				_a("computer_tower", 194.5, 84), _w("filing_cabinet", "E", 0.7, "Copy Room Files", "filing_drawer"), _a("boxes", 195, 80.5, 40), _a("tool_trolley", 191, 85, 90)])}),
			# huddle room, print point and the team lead's office along the north of the open floor
			"meet_w": _room([79, 88, 93, 100], "meeting", {"light": "off", "mess": ["papers", "mould"], "f": _join([
				_meet(85.5, 94), ["whiteboard", "W", 0.5], ["plant_pot", "S", 0.1]])}),
			"print_w": _room([93, 88, 105, 100], "supply", {"light": "dim", "mess": ["papers"], "f": _join([
				_a("copier", 95, 91.5, 90), _a("copier", 95, 97, 90), _run("shelf_metal", 101.5, 91.5, 101.5, 96.5, 3, 90), _w("boxes", "E", 0.9, "Paper Stock", "crate"), ["water_cooler", "N", 0.9]])}),
			"lead_w": _room([105, 88, 117, 100], "office", {"light": "warm", "floor": "wood_floor", "f": _join([
				_desk(110, 93.5, 180, "Team Lead's Desk"), _a("sofa", 108, 97.5, 180), ["bookshelf", "W", 0.3], _w("filing_cabinet", "N", 0.9, "Appraisals", "filing_drawer"), ["plant_pot", "N", 0.1]])}),
			# open plan: four blocks of cubicles, aisles between, screens and columns
			"open_w": _room([79, 100, 117, 134], "cubicles", {"light": "fluor", "grid": 11.0, "lit": 0.35, "mess": ["papers", "mould"],
				"p": [Vector2(92.4, 109), Vector2(104.6, 109), Vector2(92.4, 124), Vector2(104.6, 124)],
				"w": [[107.0, 109.5, 112.5, 109.5, "screen"], [107.0, 119.0, 112.5, 119.0, "screen"]], "f": _join([
				_bank(83.6, 103.4, 3), _bank(83.6, 111.4, 3), _bank(83.6, 124.0, 3), _bank(95.8, 103.4, 3), _bank(95.8, 119.0, 3),
				_seats(96.5, 112.5), _table(109, 114), _table(114, 114),
				_s("cubicle", 109.5, 128, 180, "Cluttered Cubicle", "office_desk"), _a("cubicle", 112, 128, 180), _a("cubicle", 110, 104, 90),
				_run("filing_cabinet", 80.0, 111.5, 80.0, 113.5, 3, 90), _w("filing_cabinet", "W", 0.9, "Team Files", "filing_drawer"),
				_a("water_cooler", 115.8, 124), _a("copier", 108, 115, 20), _a("boxes", 90, 101.5, 15), _a("shelf_metal", 115.9, 105, -90), _a("trash_bags", 105, 132.5)]),
				"spawns": [[["drifter"], 0.55, false, Vector2(93, 111.5)], [["stalker"], 0.35, true, Vector2(106, 124)]]}),
			"e1": _room([162, 88, 180, 103.3], "office", {"light": "off", "mess": ["papers", "mould"], "w": [[170.5, 91.0, 170.5, 97.0, "screen"]], "f": _join([
				_desk(174.5, 94, 90, "Manager's Desk"), _pod(166, 95), _w("filing_cabinet", "S", 0.2, "HR Files", "filing_drawer"), _run("filing_cabinet", 167, 102.6, 170, 102.6, 5, 180),
				["bookshelf", "N", 0.2], ["bookshelf", "N", 0.8], _a("sofa", 176, 101, 180), ["plant_pot", "E", 0.1]])}),
			"e2": _room([162, 103.3, 180, 118.6], "office", {"light": "warm", "lit": 1.0, "f": _join([
				_desk(166.5, 108, 90, "Facilities Desk"), _desk(166.5, 113.5, 90), _a("scavenger_workbench", 173, 105, 0), _w("tool_chest", "E", 0.8, "Facilities Tools", "tool_kit"),
				_run("shelf_metal", 171, 117.4, 175, 117.4, 3), ["notice_board", "N", 0.2], _a("cot", 176.5, 108, 0), _a("boxes", 171, 111, 35)])}),
			"e3": _room([162, 118.6, 180, 134], "office", {"light": "off", "mess": ["collapse", "papers"], "f": _join([
				_desk(166, 124, 90), _desk(175, 130, 90, "Buried Desk"), _a("debris", 171, 126, 20), _a("shelf_metal", 171, 122, 60), _a("debris", 174, 123.5, 100),
				["filing_cabinet", "N", 0.2], ["filing_cabinet", "N", 0.3], ["bookshelf", "S", 0.2], _a("sofa", 166, 131.5, 20)])}),
			"corridor_e": _room([180, 88, 184, 134], "hall", {"light": "fluor", "grid": 12.0, "lit": 0.4, "floor": "lino", "mess": ["papers"], "f": [
				["filing_cabinet", "E", 0.08], ["bench", "W", 0.3], ["water_cooler", "E", 0.46], ["boxes", "E", 0.86], ["plant_pot", "W", 0.7]]}),
			# finance: a records cage in accounts, banks of desks in sales
			"f1": _room([184, 88, 199, 111], "office", {"light": "off", "mess": ["mould"], "w": [[191.5, 104.2, 198.8, 104.2, "screen"]], "f": _join([
				_pod(190, 93.5, "Accounts Desk"), _pod(195, 93.5), _pod(190, 99.5), _pod(195, 99.5),
				_run("filing_cabinet", 192, 109.8, 196, 109.8, 6, 180), _w("wall_safe", "S", 0.95, "Petty Cash Safe", "safe_valuables"), ["filing_cabinet", "E", 0.9], ["bookshelf", "W", 0.9]])}),
			"f2": _room([184, 111, 199, 134], "office", {"light": "dim", "mess": ["papers"], "w": [[186.5, 122.4, 192.0, 122.4, "screen"]], "f": _join([
				_pod(189, 116), _pod(194, 116, "Sales Desk"), _pod(189, 128.5), _pod(194, 128.5), _a("copier", 196, 125, -90),
				_w("filing_cabinet", "S", 0.6, "Client Files", "filing_drawer"), ["bookshelf", "S", 0.2], ["whiteboard", "N", 0.4], ["water_cooler", "E", 0.7]])}),
			"stair_sw": _room([79, 134, 101, 152], "hall", {"light": "red", "floor": "concrete", "mess": ["mould"], "f": [
				_w("locker", "W", 0.3, "Cleaner's Locker", "locker"), ["locker", "W", 0.12], _a("tool_trolley", 96, 138, 30), _a("boxes", 97, 147, 10), _a("pallet_stack", 82.5, 149.5, 90)]}),
			# the staff clinic: triage bays screened from each other
			"medbay": _room([79, 152, 101, 171], "er", {"light": "dim", "floor": "tile_white", "mess": ["blood", "papers"],
				"w": [[86.5, 165.0, 86.5, 170.8, "screen"], [92.5, 165.0, 92.5, 170.8, "screen"], [91.0, 153.4, 91.0, 158.6, "screen"], [80.6, 163.4, 84.8, 163.4, "screen"]], "f": _join([
				_a("gurney", 83, 168.5, 0), _a("gurney", 89.5, 168.5, 0), _a("gurney", 96, 168.5, 15), _a("iv_stand", 84.5, 169.5), _a("gurney_tipped", 94, 160, 55),
				_w("med_cabinet", "E", 0.15, "Clinic Cabinet", "med_cabinet"), ["med_cabinet", "E", 0.28], _w("first_aid_cabinet", "N", 0.2, "First Aid Post", "med_cabinet"),
				_a("nurse_station", 84.5, 156.5, 90), _a("medical_cart", 90, 159, 30), _a("wheelchair", 92, 155.5, 120), _a("bench", 96, 153, 0), _a("body_bag", 98.5, 164, 10), _a("body_bag", 99.6, 164.4, -4), _a("biohazard_bin", 99.8, 169), _a("hospital_bed", 88.6, 154.5, 90), _a("hospital_bed", 88.6, 157.8, 90), _a("patient_monitor", 90.2, 156.2, -90), _a("bench", 98, 156.5, -90), _a("bench", 95.5, 156.5, 90), _a("medical_cart", 88, 163.5, 75), _a("cot", 96.5, 164.5, 90)])}),
			"south_office": _room([101, 134, 118, 152], "office", {"light": "fluor", "w": [[104.0, 144.2, 110.0, 144.2, "counter"]], "f": _join([
				_desk(106.5, 141.8, 180, "Security Liaison Desk"), _a("surveillance_station", 112, 135.4), _a("control_console", 115, 135.4), _w("locker", "E", 0.9, "Guard Locker", "locker"),
				["weapon_rack", "E", 0.75], ["filing_cabinet", "W", 0.2], ["whiteboard", "S", 0.15], _a("bench", 106, 149.5, 180), _a("ballistic_shield", 114.5, 146, 30)])}),
			"south_mail": _room([101, 152, 118, 171], "supply", {"light": "off", "mess": ["papers", "mould"], "f": _join([
				_run("shelf_metal", 104.5, 156.5, 112.5, 156.5, 4), _run("shelf_metal", 106.5, 161.2, 114.5, 161.2, 4), _run("shelf_metal", 104.5, 165.8, 110.5, 165.8, 3),
				_w("boxes", "S", 0.75, "Post Sacks", "crate"), _a("pallet_stack", 115.5, 168.5, 15), _a("shopping_cart", 104, 169, 180)])}),
			# the atrium: columns up to the courtyard glass, planters and the company showpiece
			"atrium": _room([118, 134, 162, 151], "hall", {"light": "fluor", "grid": 11.0, "lit": 0.5, "floor": "tile", "mess": ["papers", "overgrown"],
				"p": [Vector2(124, 142.6), Vector2(133, 142.6), Vector2(147, 142.6), Vector2(156, 142.6)],
				"w": [[137.0, 139.2, 143.0, 139.2, "low"], [137.0, 145.8, 143.0, 145.8, "low"], [120.0, 146.4, 123.0, 146.4, "low"], [157.0, 146.4, 160.0, 146.4, "low"]], "f": _join([
				_a("vehicle_chassis", 140, 142.5, 8), _a("plant_pot", 136.0, 140.0), _a("plant_pot", 144.0, 140.0), _a("plant_pot", 136.0, 145.0), _a("plant_pot", 144.0, 145.0),
				_a("bench", 125, 136.6, 0), _a("bench", 155, 136.6, 0), _seats(121, 139.6), _a("sofa", 159, 138.5, -90), _a("display_case", 128.5, 147.5, 25), _a("display_case", 151.5, 147.5, -25),
				_a("suitcase", 133.5, 147, 40), _a("suitcase", 134.5, 148.2, 100), _a("trash_bags", 160, 149.5)])}),
			# reception: the desk, a security line before the atrium, waiting areas either side
			"lobby": _room([118, 151, 162, 171], "office", {"light": "fluor", "grid": 10.0, "lit": 0.7, "floor": "tile", "mess": ["papers"],
				"p": [Vector2(128.5, 157), Vector2(151.5, 157), Vector2(128.5, 165.5), Vector2(151.5, 165.5)],
				"w": [[130.4, 154.4, 134.2, 154.4, "screen"], [145.8, 154.4, 149.6, 154.4, "screen"], [131.0, 160.8, 134.8, 160.8, "low"], [145.2, 160.8, 149.0, 160.8, "low"], [121.0, 164.4, 125.2, 164.4, "low"], [154.8, 164.4, 159.0, 164.4, "low"]], "f": _join([
				_s("reception_desk", 140, 157.6, 180, "Reception Desk", "office_desk"), _a("chair", 139.2, 159.4), _a("chair", 140.8, 159.4),
				_a("metal_detector", 136.0, 154.4), _a("metal_detector", 144.0, 154.4), _desk(121, 154, 180, "Concierge Desk"),
				_seats(122.5, 158.5), _seats(157.5, 158.5), _a("plant_pot", 119.2, 169.6), _a("plant_pot", 160.8, 169.6),
				# what the guards threw up behind the front doors
				_a("sandbags", 133.2, 167.4, 8), _a("sandbags", 146.8, 167.4, -8), _a("filing_cabinet", 150.4, 163.2, 90), _a("ballistic_shield", 134.8, 165.2, -20),
				_a("trash_bags", 155, 168.5, 20), _a("boxes", 121, 167.5, 40), _a("suitcase", 126, 163.5, 70), ["notice_board", "W", 0.35], ["water_cooler", "E", 0.8]]),
				"spawns": [[["drifter"], 0.5, false, Vector2(154, 164)]]}),
			# product gallery: exhibit cases in two rows, a briefing table at the far end
			"gallery": _room([162, 134, 180, 171], "meeting", {"light": "off", "floor": "wood_floor", "mess": ["papers", "mould"],
				"w": [[165.5, 146.2, 171.0, 146.2, "screen"], [171.0, 156.0, 176.5, 156.0, "screen"]], "f": _join([
				_a("display_case", 166.5, 139.5, 0), _a("display_case", 171, 139.5, 0), _a("display_case", 175.5, 139.5, 0), _a("display_case", 167, 143, 90), _a("display_case", 175, 143, 90),
				_a("vehicle_chassis", 175, 150.5, 80), _a("surveillance_station", 166, 151, 90), _a("display_case", 176.5, 160, 90), _a("display_case", 165, 156, 90),
				_meet(171, 164.5), ["whiteboard", "S", 0.5], _a("bench", 166.5, 159.5, 90), _a("debris", 170.5, 151, 40)])}),
			"records_se": _room([180, 134, 199, 150], "storage", {"light": "off", "mess": ["papers", "mould"], "f": _join([
				_run("shelf_metal", 184, 138, 188, 138, 3), _run("shelf_metal", 192, 138, 196, 138, 3), _run("shelf_metal", 184, 142.5, 188, 142.5, 3),
				_run("shelf_metal", 192, 142.5, 196, 142.5, 3), _run("filing_cabinet", 183, 147, 186.2, 147, 5), _w("filing_cabinet", "E", 0.8, "Personnel Records", "filing_drawer"), _a("boxes", 193, 147.5, 20)])}),
			"stair_se": _room([180, 150, 199, 171], "hall", {"light": "fluor", "lit": 0.5, "floor": "concrete", "w": [[182.4, 161.2, 186.6, 161.2, "low"]], "f": [
				_a("guard_desk", 183.5, 157, 90), _a("bench", 183, 169.8, 180), _a("vending", 196.5, 169.8, 180), _a("sandbags", 195, 162.5, 90), _a("trash_can", 181, 169)]}),
		},
		"doors": [
			["lobby", "S", {"at": 140.0}, "wide", 6.0], ["lobby", "S", {"at": 124.0}, "door"], ["lobby", "atrium", 0.5, "wide", 8.0],
			["atrium", "N", {"at": 129.0}, "arch", 3.2], ["atrium", "N", {"at": 151.0}, "arch", 3.2],
			["atrium", "south_office", 0.5, "door"], ["atrium", "gallery", 0.5, "door"],
			["south_office", "south_mail", 0.8, "door"], ["south_office", "stair_sw", 0.5, "door"], ["south_mail", "medbay", 0.5, "door"], ["stair_sw", "medbay", 0.7, "door"],
			["stair_sw", "open_w", 0.75, "arch", 2.4], ["medbay", "W", {"at": 161.0}, "door"],
			["open_w", "meet_w", 0.65, "door"], ["open_w", "print_w", 0.5, "arch", 2.4], ["open_w", "lead_w", 0.7, "door"], ["open_w", "E", {"at": 112.0}, "arch", 3.0], ["open_w", "W", {"at": 106.0}, "door"],
			["meet_w", "print_w", 0.5, "door"], ["lead_w", "E", {"at": 95.0}, "door"], ["print_w", "arch_desk", 0.5, "door"],
			["archive", "cafeteria", 0.4, "door"], ["archive", "arch_desk", 0.55, "door"], ["arch_desk", "lounge", 0.5, "door"],
			["cafeteria", "corridor_n", {"at": 140.0}, "wide", 6.0], ["cafeteria", "kitchen", 0.82, "door"], ["cafeteria", "pantry", 0.5, "door"], ["cafeteria", "N", {"at": 112.0}, "door"],
			["kitchen", "pantry", {"at": 160.0}, "door"], ["pantry", "corridor_n", 0.5, "door"], ["kitchen", "N", 0.6, "door"], ["mail", "corridor_n", 0.4, "door"], ["mail", "stair_ne", 0.8, "door"],
			["stair_ne", "copy", 0.3, "door"], ["stair_ne", "N", {"at": 194.0}, "door"],
			["corridor_n", "lounge", {"at": 122.0}, "door"], ["corridor_n", "atrium_n", 0.5, "arch", 5.0], ["corridor_n", "office_n", 0.5, "door"], ["corridor_n", "huddle", 0.5, "door"], ["office_n", "huddle", 0.3, "door"], ["corridor_n", "copy", 0.5, "arch", 2.4],
			["atrium_n", "S", {"at": 139.5}, "wide", 5.0],
			["copy", "f1", {"at": 192.0}, "door"], ["copy", "corridor_e", 0.5, "door"],
			["e1", "corridor_e", 0.5, "door"], ["e2", "corridor_e", 0.5, "door"], ["e3", "corridor_e", 0.5, "arch", 2.4], ["e1", "W", {"at": 96.0}, "door"],
			["f1", "corridor_e", 0.6, "door"], ["f2", "corridor_e", 0.3, "door"], ["f2", "E", {"at": 122.0}, "door"],
			["corridor_e", "records_se", 0.5, "door"], ["records_se", "gallery", 0.35, "door"], ["records_se", "stair_se", 0.1, "door"],
			["gallery", "stair_se", 0.8, "door"], ["gallery", "e3", {"at": 164.0}, "door"],
			["stair_se", "E", {"at": 165.0}, "door"],
		],
	}
	var first := {
		"y": 4.5, "h": 3.34, "win": win,
		"rooms": {
			"nw": _room([79, 51, 101, 76], "server", {"light": "dim", "floor": "concrete", "mess": ["cables", "overgrown", "papers"], "f": _join([
				_racks(83, 55, 10), _racks(92, 55, 9), _racks(83, 60, 10), _racks(92, 60, 9), _racks(83, 65, 10), _racks(92, 65, 7),
				_racks(83, 70, 6), _w("server_rack", "E", 0.9, "Dead Rack", "server_rack"), _a("battery_bank", 93, 73.5), _a("battery_bank", 95, 73.5), _a("computer_workstation", 89.5, 73, 0)]),
				"spawns": [[["stalker"], 0.5, true, Vector2(90.5, 62.5)]]}),
			"it_shop": _room([79, 76, 101, 88], "workshop", {"light": "fluor", "lit": 0.6, "floor": "concrete", "mess": ["cables"], "f": _join([
				_a("workbench", 83, 80), _a("workbench", 87, 80), _a("scavenger_workbench", 92.5, 84, 180), _w("tool_chest", "W", 0.8, "IT Tools", "tool_kit"),
				_run("shelf_metal", 95.5, 79.5, 99, 79.5, 2), _w("electronics_case", "S", 0.3, "Spare Boards", "electronics_case"), _a("computer_tower", 83, 85), _a("computer_tower", 83.8, 85.2, 30), _a("cable_spool", 97, 85)])}),
			"stair_nw": _room([101, 51, 117, 70], "hall", {"light": "red", "floor": "concrete", "mess": ["mould"], "f": [["boxes", "W", 0.9], _a("pallet_stack", 115, 68, 20), ["trash_can", "S", 0.1]]}),
			"helpdesk": _room([101, 70, 117, 88], "office", {"light": "off", "mess": ["papers", "cables"], "w": [[105.0, 79.0, 113.0, 79.0, "counter"]], "f": _join([
				_desk(106.5, 80.8, 0, "Helpdesk"), _desk(111, 80.8, 0), _pod(106, 84), _a("bench", 112, 86.2, 180), ["shelf_metal", "E", 0.9], ["whiteboard", "W", 0.8]])}),
			# engineering floor: cubicle pods, glass between the teams, the roof down in one corner
			"open_n": _room([117, 51, 162, 88], "cubicles", {"light": "fluor", "grid": 12.0, "lit": 0.25, "mess": ["papers", "collapse", "cables"],
				"p": [Vector2(128.5, 62), Vector2(139.5, 62), Vector2(150.5, 62), Vector2(128.5, 77), Vector2(139.5, 77), Vector2(150.5, 77)],
				"w": [[121.0, 69.5, 130.0, 69.5, "screen"], [135.0, 69.5, 143.0, 69.5, "screen"], [148.0, 69.5, 156.0, 69.5, "screen"]], "f": _join([
				_bank(120.8, 55.4, 3), _bank(120.8, 64.0, 3), _bank(131.5, 55.4, 3), _bank(131.5, 64.0, 3), _bank(142.5, 55.4, 3),
				_bank(120.8, 72.8, 3), _bank(120.8, 81.4, 3), _bank(131.5, 72.8, 3), _bank(131.5, 81.4, 3), _bank(142.5, 72.8, 3),
				_s("cubicle", 155.5, 83, 0, "Cubicle Drawers", "office_desk"), _a("debris", 156, 56, 30), _a("debris", 158.5, 60, 110), _a("shelf_metal", 154.5, 63, 35),
				_a("copier", 156.5, 76, -90), ["water_cooler", "S", 0.3], _a("filing_cabinet", 124, 85.8), _a("boxes", 137, 65.5, 25)]),
				"spawns": [[["drifter"], 0.55, false, Vector2(126, 66)], [["drifter"], 0.4, true, Vector2(152, 72.5)]]}),
			"mid_n": _room([162, 51, 177, 69], "office", {"light": "off", "mess": ["papers", "mould"], "f": _join([
				_desk(168, 55.5, 0, "Abandoned Desk"), _a("sofa", 168, 66.8, 180), ["bookshelf", "W", 0.2], ["bookshelf", "W", 0.3], ["filing_cabinet", "E", 0.95], _meet(169, 61.2)])}),
			"mid_s": _room([162, 69, 177, 88], "office", {"light": "dim", "mess": ["papers"], "w": [[169.5, 73.0, 169.5, 82.0, "screen"]], "f": _join([
				_desk(165, 74, 90), _desk(165, 80, 90), _desk(173, 76, -90, "Lead Engineer's Desk"), _desk(173, 83, -90), ["whiteboard", "S", 0.8], _w("filing_cabinet", "S", 0.1, "Design Reviews", "filing_drawer")])}),
			"stair_ne": _room([177, 51, 199, 72], "hall", {"light": "red", "floor": "concrete", "f": [["bench", "W", 0.8], ["locker", "E", 0.6], _a("boxes", 180, 53, 20), _a("pallet_stack", 196.5, 66, 80)]}),
			"break_ne": _room([177, 72, 199, 88], "break", {"light": "warm", "floor": "lino", "mess": ["mould"], "w": [[188.2, 79.0, 188.2, 84.5, "low"]], "f": _join([
				_w("fridge", "E", 0.2, "Break Room Fridge", "food_supply"), ["kitchen_counter", "E", 0.55], ["kitchen_counter", "E", 0.85], _table(181.5, 80), _table(185, 83.5), _a("sofa", 193, 87.2, 180), _a("armchair", 191.5, 82, 90), _w("vending", "N", 0.8, "Drinks Machine", "food_supply"), _a("water_cooler", 179, 73.2)])}),
			# the rotting west floor and the rooms cut out of it
			"west": _room([79, 88, 103, 134], "cubicles", {"light": "off", "floor": "concrete", "mess": ["overgrown", "mould", "papers", "collapse"],
				"p": [Vector2(91, 100), Vector2(91, 112), Vector2(91, 124)], "w": [[82.0, 105.0, 87.0, 105.0, "screen"], [94.5, 118.0, 99.5, 118.0, "screen"]], "f": _join([
				_bank(83.0, 93.2, 2), _bank(83.0, 99.4, 2), _bank(83.0, 119.4, 2), _bank(83.0, 126.6, 2), _bank(96.0, 93.2, 2), _bank(96.0, 108.5, 2), _bank(96.0, 122.6, 2),
				_s("cubicle", 99, 130, 0, "Mouldered Cubicle", "office_desk"), _a("debris", 85, 111, 20), _a("debris", 87.5, 114, 75), _a("shelf_metal", 97, 107.5, 55), _a("root_growth", 81, 128.5), _a("root_growth", 85, 116, 120)]),
				"spawns": [[["stalker"], 0.6, true, Vector2(96, 112)], [["drifter"], 0.4, false, Vector2(91, 129)]]}),
			"war": _room([103, 88, 117, 103], "meeting", {"light": "dim", "mess": ["papers"], "f": _join([
				_meet(110, 96, 90), ["whiteboard", "N", 0.25], ["whiteboard", "N", 0.75], _a("control_console", 104.5, 101.5, 180), _w("filing_cabinet", "S", 0.9, "Incident Binder", "filing_drawer")])}),
			"hub": _room([103, 103, 117, 119], "server", {"light": "red", "floor": "concrete", "mess": ["cables"], "f": _join([
				_racks(107, 107.5, 8, 3, 3.6), _a("battery_bank", 104.5, 117.8, 180), _s("server_rack", 115.8, 105, -90, "Floor Switch Rack", "server_rack"), _a("electrical_box", 115, 117)])}),
			"booths": _room([103, 119, 117, 134], "office", {"light": "off", "mess": ["mould", "papers"], "w": [[109.5, 127.5, 116.8, 127.5, "screen"], [112.0, 127.8, 112.0, 131.4, "screen"]], "f": _join([
				_desk(105.5, 123, 90), _desk(114, 122.5, 0), _desk(115, 131, -90, "Call Booth Desk"), _desk(109, 131.5, 90), _a("sofa", 104, 130, 90), ["plant_pot", "N", 0.9]])}),
			"stair_sw": _room([79, 134, 101, 152], "hall", {"light": "off", "floor": "concrete", "mess": ["mould"], "f": [["boxes", "W", 0.2], _a("bench", 97, 150.5, 180), _a("pallet_stack", 97, 138, 40)]}),
			"training": _room([79, 152, 101, 171], "meeting", {"light": "dim", "floor": "carpet", "mess": ["mould", "papers"], "f": _join([
				_meet(86, 158), _meet(86, 165.8), _meet(95, 165.8), ["whiteboard", "W", 0.5], _w("electronics_case", "E", 0.5, "Training Kit", "electronics_case"), _a("shelf_metal", 98.5, 154.5, -90)])}),
			"south1": _room([101, 134, 140, 171], "office", {"light": "fluor", "grid": 12.0, "lit": 0.25, "mess": ["mould", "papers", "overgrown"],
				"p": [Vector2(113.8, 144.5), Vector2(126.5, 144.5), Vector2(113.8, 162), Vector2(126.5, 162)],
				"w": [[105.0, 153.0, 111.0, 153.0, "screen"], [117.0, 153.0, 123.5, 153.0, "screen"], [130.0, 153.0, 136.0, 153.0, "screen"]], "f": _join([
				_pod(106, 141, "Mouldy Desk"), _pod(109.5, 141), _pod(118.5, 141), _pod(122, 141), _pod(131, 141), _pod(134.5, 141),
				_pod(106, 148.5), _pod(109.5, 148.5), _pod(118.5, 148.5), _pod(122, 148.5), _pod(106, 158, "Mouldy Desk"), _pod(109.5, 158), _pod(118.5, 158), _pod(122, 158),
				_pod(106, 166), _pod(109.5, 166), _a("sofa", 134, 169.5, 180), _seats(133, 160), _w("filing_cabinet", "S", 0.45, "Swollen Files", "filing_drawer"),
				_run("filing_cabinet", 117, 170, 121, 170, 6, 180), ["bookshelf", "S", 0.95], ["water_cooler", "N", 0.6]])}),
			"south2": _room([140, 134, 180, 171], "office", {"light": "off", "mess": ["mould", "flood", "papers"],
				"p": [Vector2(152.8, 144.5), Vector2(164, 144.5), Vector2(152.8, 162), Vector2(164, 162)],
				"w": [[144.0, 153.0, 150.5, 153.0, "screen"], [156.0, 153.0, 161.5, 153.0, "screen"], [168.0, 153.0, 175.0, 153.0, "screen"]], "f": _join([
				_pod(146, 141), _pod(149.5, 141, "Rain-soaked Desk"), _pod(156.5, 141), _pod(160, 141), _pod(168.5, 141), _pod(172, 141),
				_pod(146, 159), _pod(149.5, 159), _pod(156.5, 159, "Rain-soaked Desk"), _pod(160, 159), _pod(146, 167), _pod(149.5, 167),
				_run("shelf_metal", 168, 160, 176, 160, 4), _run("shelf_metal", 168, 165.5, 176, 165.5, 4), _a("debris", 170, 147.5, 40), _a("shelf_metal", 175.5, 147, 20),
				["filing_cabinet", "N", 0.95], ["plant_pot", "S", 0.5]]),
				"spawns": [[["drifter"], 0.5, false, Vector2(163, 149)]]}),
			"se_top": _room([180, 134, 199, 150], "supply", {"light": "off", "mess": ["collapse"], "f": _join([
				_run("shelf_metal", 184, 138, 188, 138, 3), _run("shelf_metal", 193, 139, 197, 139, 3), _run("shelf_metal", 184, 145, 187, 145, 2), _a("debris", 194, 145, 70), _w("boxes", "E", 0.9, "Stationery", "crate")])}),
			"stair_se": _room([180, 150, 199, 171], "hall", {"light": "fluor", "lit": 0.5, "floor": "concrete", "f": [_a("bench", 183, 169.8, 180), _a("filing_cabinet", 181, 154), _a("sandbags", 195.5, 167.5, 45), _a("boxes", 183, 157, 70)]}),
			"east_w": _room([162, 88, 182, 111], "cubicles", {"light": "fluor", "grid": 12.0, "lit": 0.3, "mess": ["papers"], "p": [Vector2(172, 99.5)], "w": [[165.0, 99.5, 169.5, 99.5, "screen"], [174.5, 99.5, 179.0, 99.5, "screen"]], "f": _join([
				_bank(165.5, 92.4, 2), _bank(175.5, 92.4, 2), _bank(165.5, 104.0, 2), _bank(175.5, 104.0, 2), ["water_cooler", "N", 0.5]])}),
			"east_w2": _room([162, 111, 182, 134], "cubicles", {"light": "off", "mess": ["papers", "mould"], "p": [Vector2(172, 122.5)], "w": [[165.0, 122.5, 169.5, 122.5, "screen"], [174.5, 122.5, 179.0, 122.5, "screen"]], "f": _join([
				_bank(165.5, 115.4, 2), _bank(175.5, 115.4, 2), _bank(165.5, 127.0, 2), _a("copier", 179.5, 129, -90), _a("boxes", 172, 113, 15)])}),
			"a1": _room([182, 88, 199, 103], "office", {"light": "off", "mess": ["papers", "mould"], "f": _join([
				_desk(194.5, 93, -90), _desk(194.5, 99, -90, "Analyst's Desk"), _pod(187, 96), ["bookshelf", "E", 0.5], ["whiteboard", "N", 0.7]])}),
			"a2": _room([182, 103, 199, 119], "meeting", {"light": "dim", "mess": ["papers"], "f": _join([
				_meet(190.5, 111, 90), ["whiteboard", "E", 0.5], _a("surveillance_station", 197, 105.5, -90), ["plant_pot", "S", 0.9]])}),
			"a3": _room([182, 119, 199, 134], "office", {"light": "off", "mess": ["papers"], "w": [[190.5, 122.0, 190.5, 130.0, "screen"]], "f": _join([
				_desk(194.5, 123, -90), _desk(194.5, 129.5, -90, "Analyst's Desk"), _desk(186, 123.5, 90), _desk(186, 129.5, 90), ["filing_cabinet", "S", 0.9], ["bookshelf", "E", 0.5]])}),
		},
		"doors": [
			["nw", "stair_nw", 0.5, "door"], ["nw", "helpdesk", 0.5, "door"], ["nw", "it_shop", 0.45, "door"], ["it_shop", "helpdesk", 0.5, "door"], ["it_shop", "west", 0.5, "arch", 2.4],
			["stair_nw", "open_n", 0.75, "arch", 2.4], ["stair_nw", "helpdesk", 0.2, "door"], ["helpdesk", "open_n", 0.35, "door"],
			["open_n", "mid_n", 0.3, "door"], ["open_n", "mid_s", 0.55, "gap", 1.6],
			["mid_n", "mid_s", 0.85, "door"], ["mid_n", "stair_ne", 0.5, "door"], ["mid_s", "break_ne", 0.6, "door"], ["stair_ne", "break_ne", 0.35, "door"],
			["break_ne", "a1", {"at": 190.0}, "door"], ["a1", "east_w", 0.5, "arch", 2.4], ["a1", "a2", 0.3, "door"], ["a2", "east_w2", 0.5, "door"], ["a2", "a3", 0.7, "door"], ["a3", "east_w2", 0.75, "door"],
			["east_w", "east_w2", 0.5, "arch", 3.0], ["east_w2", "south2", {"at": 172.0}, "door"], ["a3", "se_top", {"at": 190.0}, "door"],
			["se_top", "stair_se", 0.5, "door"], ["se_top", "south2", 0.5, "door"],
			["stair_se", "south2", 0.6, "door"], ["south2", "south1", 0.25, "arch", 2.4], ["south2", "south1", 0.65, "door"],
			["south1", "stair_sw", 0.4, "door"], ["south1", "training", 0.7, "door"], ["training", "stair_sw", 0.4, "door"], ["stair_sw", "west", 0.7, "arch", 2.4],
			["west", "war", 0.5, "door"], ["west", "hub", 0.5, "arch", 2.4], ["west", "booths", 0.4, "door"], ["war", "hub", 0.3, "door"], ["booths", "south1", {"at": 108.0}, "door"],
			["stair_se", "E", {"at": 163.5}, "arch", 3.0],
		],
	}
	var top := {
		"y": 8.1, "h": 3.34, "win": [2.9, 0.55, 3.0, 3.4, 0.7],
		"rooms": {
			"stair_nw": _room([101, 51, 117, 88], "hall", {"light": "red", "floor": "concrete", "f": _join([
				_seats(107, 74), _a("plant_pot", 102.5, 84), _a("display_case", 115.2, 70, -90), _w("vending", "W", 0.5, "Lounge Machine", "food_supply"), _a("boxes", 105, 66, 30)])}),
			"gallery_n": _room([117, 51, 162, 64], "hall", {"light": "fluor", "grid": 12.0, "lit": 0.35, "mess": ["mould", "papers"], "p": [Vector2(128.5, 57.5), Vector2(151.5, 57.5)], "f": _join([
				_run("display_case", 123, 53, 156, 53, 5), _a("bench", 123, 59, 180), _a("bench", 134, 59.5, 180), _a("bench", 145, 59.5, 180), _a("plant_pot", 118.5, 52.5), _a("plant_pot", 160.5, 52.5), _a("display_case", 134.5, 57, 90), _a("display_case", 156, 58.5, 90), _a("debris", 146, 56, 15)])}),
			"board_lounge": _room([117, 64, 127, 88], "living", {"light": "warm", "floor": "wood_floor", "f": _join([
				_seats(122, 70), ["tv_stand", "W", 0.8], _a("armchair", 122, 82, 180), ["bookshelf", "W", 0.45], _w("pantry_cabinet", "S", 0.2, "Hospitality Cabinet", "house_kitchen"), ["plant_pot", "S", 0.9]])}),
			"boardroom": _room([127, 64, 152, 88], "meeting", {"light": "warm", "grid": 12.0, "floor": "wood_floor", "mess": ["papers"],
				"p": [Vector2(130.5, 69), Vector2(148.5, 69), Vector2(130.5, 83.5), Vector2(148.5, 83.5)], "w": [[133.0, 83.2, 137.0, 83.2, "low"], [142.0, 83.2, 146.0, 83.2, "low"]], "f": _join([
				_a("conference_table", BOARD_TABLE.x, BOARD_TABLE.y), _a("conference_table", BOARD_TABLE.x - 4.1, BOARD_TABLE.y), _a("conference_table", BOARD_TABLE.x + 4.1, BOARD_TABLE.y),
				_grid("chair", Vector2(134, 73.9), Vector2(1.9, 4.2), 7, 2, 0, true), _a("whiteboard", 135, 65.2, 180), _a("whiteboard", 144, 65.2, 180),
				_a("surveillance_station", 150.8, 76, -90), _a("chair", 131, 72, 60), _a("chair", 147, 80.8, 200), _a("display_case", 135, 68.5), _a("display_case", 144, 68.5), _w("wall_safe", "E", 0.15, "Boardroom Safe", "safe_valuables"), ["plant_pot", "S", 0.05], ["plant_pot", "S", 0.95]])}),
			"av": _room([152, 64, 162, 88], "supply", {"light": "off", "mess": ["cables"], "f": _join([
				_a("shelf_metal", 157, 68, 0), _a("shelf_metal", 160.8, 73, -90), _a("shelf_metal", 160.8, 84, -90), _a("server_rack", 154, 85.5, 0), _a("server_rack", 154.7, 85.5, 0), _w("electronics_case", "E", 0.5, "AV Cabinet", "electronics_case"), _a("computer_tower", 155, 74), _a("cable_spool", 156, 79, 40)])}),
			"corridor": _room([162, 51, 177, 64], "hall", {"light": "off", "mess": ["papers"], "f": [["plant_pot", "N", 0.5], ["bench", "N", 0.15], ["display_case", "N", 0.85], _a("suitcase", 170, 59, 40)]}),
			"exec_n": _room([162, 64, 177, 88], "office", {"light": "warm", "floor": "wood_floor", "w": [[163.4, 77.0, 168.0, 77.0, "screen"]], "f": _join([
				_desk(173.5, 71, -90, "Director's Desk"), ["bookshelf", "W", 0.2], ["bookshelf", "W", 0.28], _a("sofa", 169, 85.8, 180), _a("coffee_table", 169, 83.8), _a("armchair", 166, 69, 60), _w("filing_cabinet", "E", 0.75, "Sealed Files", "filing_drawer"), ["plant_pot", "E", 0.1]])}),
			"stair_ne": _room([177, 51, 199, 72], "hall", {"light": "red", "floor": "concrete", "f": [_a("bench", 179.6, 65, 90), _a("plant_pot", 197.5, 66), _a("filing_cabinet", 197, 70.4, 180), _a("boxes", 182, 69.5, 10)]}),
			"copy2": _room([177, 72, 199, 88], "supply", {"light": "off", "mess": ["collapse", "papers"], "f": _join([
				_run("shelf_metal", 181, 77, 187, 77, 3), _run("shelf_metal", 181, 83, 186, 83, 3), _a("copier", 196, 77, -90), _a("copier", 196, 81, -90), _w("boxes", "S", 0.8, "Shred Bin", "crate"), _a("trash_bags", 193.5, 85)])}),
			"assist": _room([162, 88, 176, 111], "office", {"light": "dim", "floor": "carpet", "mess": ["papers"], "w": [[165.0, 99.0, 171.0, 99.0, "counter"]], "f": _join([
				_desk(166.5, 100.8, 0, "Assistant's Desk"), _desk(170, 100.8, 0), _seats(168, 104.5), _run("filing_cabinet", 162.7, 91, 162.7, 94, 5, 90), ["water_cooler", "S", 0.9], ["plant_pot", "N", 0.9]])}),
			"ceo": _room([176, 88, 199, 111], "office", {"light": "off", "floor": "wood_floor", "mess": ["mould", "overgrown"], "p": [Vector2(183, 99.5), Vector2(192, 99.5)], "w": [[185.5, 105.0, 189.5, 105.0, "low"]], "f": _join([
				_desk(188, 94, 0, "Executive Desk"), _a("bookshelf", 180, 89.2), _a("bookshelf", 181.2, 89.2), _a("display_case", 197.4, 96, -90), _seats(180.5, 106), _a("armchair", 195, 103, -90), _a("conference_table", 193, 108.5), _w("wall_safe", "N", 0.85, "Executive Safe", "safe_valuables"), ["plant_pot", "E", 0.6]]),
				"spawns": [[["stalker"], 0.5, true, Vector2(187.5, 98)]]}),
			"exdining": _room([162, 111, 180, 134], "meeting", {"light": "off", "floor": "wood_floor", "mess": ["collapse", "mould", "overgrown"], "w": [[166.0, 128.0, 174.0, 128.0, "counter"]], "f": _join([
				_meet(170.5, 117.5, 90), _table(165.5, 123.5), _table(175.5, 123.5), _a("kitchen_counter", 170, 132.8, 180), _a("pantry_cabinet", 177.5, 132.8, 180), _a("debris", 175.5, 116, 35)])}),
			"vault": _room([180, 111, 199, 134], "living", {"light": "warm", "floor": "wood_floor", "mess": ["papers"], "w": [[186.0, 119.0, 193.0, 119.0, "screen"]], "f": _join([
				_seats(184, 115), ["tv_stand", "E", 0.15], _a("armchair", 196, 130, -135), _a("sofa", 184, 130.5, 150), _a("display_case", 197.4, 123, -90), _a("bookshelf", 182, 132.9, 180), _a("bookshelf", 183.2, 132.9, 180), _w("weapon_case", "S", 0.8, "Private Collection", "weapon_crate"), _a("coffee_table", 189, 123.5)])}),
		},
		"doors": [
			["stair_nw", "gallery_n", 0.5, "door"], ["stair_nw", "board_lounge", 0.5, "door"], ["board_lounge", "gallery_n", 0.5, "door"], ["board_lounge", "boardroom", 0.65, "door"], ["boardroom", "gallery_n", 0.5, "wide", 3.0],
			["boardroom", "av", 0.3, "door"], ["av", "exec_n", 0.7, "door"], ["gallery_n", "corridor", 0.5, "arch", 3.0], ["corridor", "stair_ne", 0.5, "door"],
			["corridor", "exec_n", 0.4, "door"], ["exec_n", "assist", 0.5, "door"], ["stair_ne", "copy2", 0.35, "door"],
			["copy2", "ceo", {"at": 189.0}, "door"], ["assist", "ceo", 0.2, "door"], ["assist", "exdining", 0.5, "arch", 2.4], ["ceo", "vault", {"at": 182.5}, "door"], ["exdining", "vault", 0.8, "door"], ["ceo", "vault", {"at": 196.0}, "door"],
		],
	}
	return {
		"title": "Eidolon HQ", "realism": "auto", "wall": "concrete_panel", "inner": "plaster", "floor": "carpet", "roof": "roof_felt", "pilasters": 7.0,
		"levels": [ground, first, top],
		"stairs": [
			{"level": 0, "x": 188.0, "z": 53.0, "dir": Vector2(0, 1), "rise": 4.5},
			{"level": 1, "x": 188.0, "z": 53.0, "dir": Vector2(0, 1), "rise": 3.6},
			{"level": 0, "x": 88.0, "z": 140.0, "dir": Vector2(0, 1), "rise": 4.5},
			{"level": 0, "x": 188.0, "z": 151.5, "dir": Vector2(0, 1), "rise": 4.5},
			{"level": 1, "x": 108.0, "z": 53.0, "dir": Vector2(0, 1), "rise": 3.6},
		],
	}

# ------------------------------------------------------------------ R&D
# A test works: the machine shop feeds the double-height prototype hall, where
# platforms ran in walled lanes watched from the observation booth; the chamber
# behind it, then dispatch. Offices and wet labs run down the west and south.
# The ground floor's wet lab, locker corridor, review room and loading dock are the art
# transition pilot ("kit" rooms, see realism.gd): same plans, PBR finishes and kit dressing.

static func _rd() -> Dictionary:
	var win := [2.2, 1.0, 2.8, 4.2, 0.55]
	var ground := {
		"y": 0.0, "h": 4.24, "win": win,
		"rooms": {
			"nw_shop": _room([234, 125, 261, 152], "workshop", {"light": "fluor", "grid": 11.0, "lit": 0.5, "floor": "concrete", "mess": ["cables"],
				"p": [Vector2(247.5, 139.5)], "w": [[251.0, 144.0, 257.0, 144.0, "blast"], [236.0, 138.5, 240.0, 138.5, "low"]], "f": _join([
				_w("workbench", "N", 0.8, "Machining Bench", "tool_cabinet"), ["workbench", "N", 0.93], ["workbench", "E", 0.15], _w("tool_trolley", "E", 0.4, "Tool Trolley", "tool_kit"),
				_a("industrial_lathe", 252, 132.5), _a("industrial_lathe", 252, 136.5, 0), _a("drill_press", 255.5, 134.5), _a("hydraulic_press", 244, 144), _a("hydraulic_press", 244, 148.5),
				_a("welding_station", 253, 148.5), _a("welding_station", 257, 148.5, 30), _a("scrap_metal_heap", 238, 149.5), _a("metal_crate", 236.5, 143, 70), _a("shelf_metal", 235.5, 130, 90), _a("shelf_metal", 235.5, 134, 90), _w("locker", "W", 0.97, "Technician Locker", "locker"), _a("compressor_unit", 256, 141)])}),
			# three test lanes between chest-high blast walls
			"proto": _room([261, 125, 327, 152], "warehouse", {"open_top": true, "h": 4.24, "light": "off", "floor": "concrete", "mess": ["cables", "papers"],
				"p": [Vector2(283.5, 133), Vector2(283.5, 145), Vector2(298, 133), Vector2(298, 145), Vector2(312.5, 133), Vector2(312.5, 145)],
				"w": [[268.0, 135.0, 275.5, 135.0, "blast"], [285.5, 137.5, 293.0, 137.5, "blast"], [301.0, 134.8, 309.0, 134.8, "blast"], [268.0, 146.0, 275.0, 146.0, "blast"], [302.0, 146.5, 309.0, 146.5, "blast"], [316.0, 139.5, 316.0, 147.0, "blast"]], "f": _join([
				_run("rack_pallet", 264.5, 126.5, 274, 126.5, 4), _a("rack_pallet", 292, 126.5), _a("rack_pallet", 295.5, 126.5), _a("pallet_stack", 318, 150, 20), _a("pallet_stack", 321, 149, 70), _a("pallet_stack", 264, 150),
				_s("lab_bench", PROTO_BENCH.x, PROTO_BENCH.y, 0, "Prototype Bench", "lab_bench"), _a("lab_bench", PROTO_BENCH.x - 3.4, PROTO_BENCH.y), _a("tool_trolley", 305, 142, 20),
				_a("vehicle_chassis", 271.5, 140.5, 25), _a("vehicle_chassis", 290, 148.5, -60), _a("vehicle_chassis", 290, 131, 5), _a("scrap_metal_heap", 278, 149.5), _a("debris", 279, 138, 40),
				_a("control_console", 325, 130, -90), _a("control_console", 325, 144, -90), _a("welding_station", 296, 150), _a("cable_spool", 266, 138, 80), _a("portable_generator", 314, 150), _a("battery_bank", 322, 126),
				_s("research_case", 319.5, 129, 0, "Platform Telemetry", "research_case"), _s("crate_mil", 265, 143.5, 15, "Platform Ordnance", "military_crate"), _a("forklift", 263, 131, 0)]),
				"spawns": [[["scavenger"], 0.8, false, Vector2(279, 132), "eidolon_rd"], [["scavenger"], 0.6, false, Vector2(312, 149), "eidolon_rd"]]}),
			"rd_lobby": _room([234, 152, 261, 176], "office", {"light": "fluor", "grid": 12.0, "lit": 0.5, "floor": "tile", "mess": ["papers"],
				"p": [Vector2(247.5, 158), Vector2(247.5, 170.5)], "w": [[252.5, 160.5, 252.5, 167.0, "screen"]], "f": _join([
				_s("reception_desk", 255.5, 157, 0, "Visitor Desk", "office_desk"), _a("metal_detector", 241, 161.5, 90), _a("guard_desk", 238, 156, 90), _desk(256.5, 174, 0, "Sign-in Desk"),
				_seats(240.5, 171.5), _a("display_case", 258, 171, 90), _a("display_case", 250, 153.2), ["notice_board", "W", 0.95], ["plant_pot", "S", 0.95], _a("sandbags", 243.5, 167, 70)])}),
			"review": _room([234, 176, 261, 191], "meeting", {"kit": {"finish": "office"}, "light": "dim", "floor": "lino", "mess": ["papers"], "w": [[247.5, 180.0, 247.5, 187.0, "screen"]], "f": _join([
				_meet(240.5, 183.5), _meet(253.5, 183.5, 90), _a("whiteboard", 234.3, 180, 90), ["bookshelf", "S", 0.97], _a("copier", 259.5, 177.5, -90)])}),
			"obs": _room([300, 152, 310, 191], "office", {"light": "dim", "floor": "concrete", "mess": ["papers"], "w": [[300.2, 166.0, 304.5, 166.0, "screen"], [305.5, 180.0, 309.8, 180.0, "screen"]], "f": _join([
				_desk(305, 157.5, 90, "Observer's Desk"), _desk(305, 162.5, 90), _a("surveillance_station", 309, 170, 90), _a("control_console", 309, 173, 90), _a("control_console", 309, 175.5, 90),
				_desk(303, 184.5, 90), _a("server_rack", 309, 184, 90), ["filing_cabinet", "W", 0.95], ["filing_cabinet", "W", 0.9]])}),
			"chamber": _room([310, 152, 327, 191], "lab", {"light": "red", "floor": "tile_white", "mess": ["blood", "cables"],
				"w": [[313.0, 164.0, 321.0, 164.0, "blast"], [315.0, 177.5, 323.0, 177.5, "blast"]], "f": [
				_w("lab_bench", "E", 0.15, "Chamber Bench", "lab_bench"), ["lab_bench", "E", 0.9], _a("decon_shower", 312.5, 154), _a("surgical_table", 318, 170, 20), _a("surgical_table", 313.5, 172, -10),
				_a("vehicle_chassis", 316.5, 184, 80), _a("chemical_tank", 325, 168), _a("chemical_tank", 325, 172.5), _a("plastic_chemical_barrel", 311, 189), _a("plastic_chemical_barrel", 311.8, 189.4),
				_a("biohazard_bin", 325.5, 154), _a("patient_monitor", 320, 170.5, -90), _w("sample_rack", "E", 0.8, "Sample Rack", "research_case"), _a("debris", 321, 157, 60)],
				"spawns": [[["stalker"], 0.6, true, Vector2(316, 159)]]}),
			"stair_s": _room([234, 191, 250, 218], "hall", {"kit": {"finish": "hall"}, "light": "fluor", "lit": 0.5, "floor": "concrete", "f": [
				_w("locker", "W", 0.9, "Lab Lockers", "locker"), ["locker", "W", 0.8], _a("bench", 236, 205, 90), _a("decon_shower", 247.5, 214.5), _a("trash_can", 235, 195)]}),
			"labs": _room([250, 191, 279, 218], "lab", {"kit": {"finish": "lab"}, "light": "fluor", "grid": 10.0, "lit": 0.4, "floor": "tile_white", "mess": ["papers", "mould"],
				"p": [Vector2(264.5, 204.5)], "w": [[254.0, 204.5, 261.0, 204.5, "screen"], [268.0, 204.5, 275.0, 204.5, "screen"]], "f": _join([
				_grid("lab_bench", Vector2(255, 197), Vector2(3.8, 3.8), 3, 2), _a("lab_bench", 275, 198, 90), _grid("lab_bench", Vector2(255, 209), Vector2(3.8, 4.2), 3, 2),
				_a("lab_bench", 269, 211, 90), _a("lab_bench", 274, 211, 90), _w("sample_rack", "E", 0.4, "Samples", "research_case"), _w("filing_cabinet", "W", 0.5, "Lab Notes", "filing_drawer"), ["pharma_fridge", "E", 0.65], ["biohazard_bin", "S", 0.95]])}),
			"loading": _room([279, 191, 327, 218], "dock", {"kit": {"finish": "utility"}, "light": "off", "floor": "concrete",
				"p": [Vector2(293, 202), Vector2(303.5, 202), Vector2(316, 207)], "w": [[282.5, 207.0, 287.0, 207.0, "low"]], "f": _join([
				_a("forklift", 287, 198.5, -40), _a("forklift", 321, 211.5, 150), _run("shelf_metal", 296, 193, 306, 193, 5), _run("shelf_metal", 311.5, 198, 318.5, 198, 4),
				_a("shipping_container", 298, 208, 90), _a("shipping_container", 324, 202, 0), _grid("pallet_stack", Vector2(307, 209.5), Vector2(1.4, 1.2), 3, 2), _a("pallet_stack", 285, 212, 20), _a("pallet_stack", 316, 214, 55),
				_s("crate", 309, 205, 10, "Shipping Crate", "crate"), _s("metal_crate", 284, 215.5, 0, "Parts Crate", "electronics_case"), _a("metal_crate", 297, 199, 80),
				_a("crate", 302, 213, 30), _a("boxes", 320, 207, 30), _a("barrel", 325.5, 193), _a("barrel", 324.7, 193.6), _a("cable_spool", 308, 215.5), _a("shipping_container", 310.5, 202.5, 90), _a("pallet_stack", 289.5, 204, 30), _a("pallet_stack", 296, 201.5, 75), _a("metal_crate", 320, 214, 10), _a("crate", 291, 212.5, 50), _a("jersey", 300, 213.5, 20)]),
				"spawns": [[["drifter"], 0.6, false, Vector2(300, 198)]]}),
		},
		"doors": [
			["rd_lobby", "W", {"at": 164.0}, "wide", 4.0], ["rd_lobby", "nw_shop", {"at": 242.0}, "door"], ["rd_lobby", "review", 0.35, "door"], ["rd_lobby", "E", {"at": 171.0}, "arch", 2.4],
			["review", "E", {"at": 184.0}, "arch", 2.4], ["review", "stair_s", 0.5, "door"],
			["nw_shop", "proto", 0.6, "wide", 4.0], ["nw_shop", "N", {"at": 252.0}, "door"],
			["proto", "N", {"at": 280.0}, "dock", 4.8], ["proto", "E", {"at": 136.0}, "dock", 4.8], ["proto", "obs", 0.5, "door"], ["proto", "S", {"at": 280.0}, "wide", 6.0],
			["obs", "W", {"at": 175.0}, "door"], ["obs", "chamber", {"at": 187.0}, "door"], ["obs", "loading", 0.5, "door"],
			["chamber", "E", {"at": 160.0}, "door"], ["chamber", "loading", 0.5, "door"],
			["loading", "S", {"at": 290.0}, "dock", 4.8], ["loading", "S", {"at": 312.0}, "dock", 4.8], ["loading", "labs", 0.35, "door"],
			["labs", "N", {"at": 270.0}, "door"], ["labs", "stair_s", 0.8, "door"], ["stair_s", "S", {"at": 244.0}, "door"],
		],
	}
	var first := {
		"y": 4.5, "h": 3.34, "win": win,
		"rooms": {
			"shop1": _room([234, 125, 261, 152], "server", {"light": "dim", "floor": "concrete", "mess": ["cables"], "f": _join([
				_racks(247, 129.5, 12), _racks(247, 134.5, 12), _racks(247, 139.5, 12), _racks(247, 148, 12),
				_a("computer_workstation", 237, 139, 90), _a("computer_workstation", 237, 142, 90), _a("control_console", 237, 148, 90), _a("battery_bank", 258, 151.4, 180), _w("server_rack", "E", 0.9, "Simulation Rack", "server_rack")])}),
			"proto": _room([261, 125, 327, 152], "void", {}),
			"hall1": _room([234, 152, 261, 191], "office", {"light": "fluor", "grid": 12.0, "lit": 0.35, "mess": ["papers", "mould"],
				"p": [Vector2(247.6, 161.5), Vector2(247.6, 181)], "w": [[238.0, 171.5, 244.0, 171.5, "screen"], [251.0, 171.5, 257.0, 171.5, "screen"]], "f": _join([
				_pod(240, 156.5, "Engineer's Desk"), _pod(243.5, 156.5), _pod(252, 156.5), _pod(255.5, 156.5), _pod(240, 167), _pod(243.5, 167), _pod(252, 167), _pod(255.5, 167),
				_pod(240, 177), _pod(243.5, 177), _meet(254, 178), _pod(240, 185.5), _pod(243.5, 185.5), _a("scavenger_workbench", 253, 189, 180), _a("vehicle_chassis", 255, 185, 10), ["whiteboard", "S", 0.4], ["bookshelf", "E", 0.5]]),
				"spawns": [[["drifter"], 0.45, false, Vector2(248, 172)]]}),
			"gal": _room([300, 152, 327, 191], "office", {"light": "off", "floor": "concrete", "mess": ["collapse", "papers"],
				"p": [Vector2(313.5, 164), Vector2(313.5, 180)], "w": [[304.0, 161.5, 309.0, 161.5, "screen"], [316.5, 172.0, 323.0, 172.0, "screen"]], "f": _join([
				_a("surveillance_station", 305, 153.2, 0), _a("surveillance_station", 308, 153.2, 0), _a("control_console", 319, 153.4), _a("control_console", 322, 153.4),
				_desk(322, 163.5, -90, "Test Director's Desk"), _desk(322, 168, -90), _meet(307, 182, 90), _pod(318.5, 178), _pod(322, 178), _a("debris", 306, 169, 60), _a("shelf_metal", 307, 173, 30),
				_w("electronics_case", "E", 0.95, "Recorder Cabinet", "electronics_case"), _run("filing_cabinet", 317, 190, 320, 190, 5, 180)])}),
			"stair": _room([234, 191, 250, 218], "hall", {"light": "red", "floor": "concrete", "f": [_a("locker", 235, 212, 90), _a("boxes", 247, 215, 20), _a("bench", 235, 203, 90)]}),
			"lab1": _room([250, 191, 270, 218], "lab", {"light": "off", "floor": "tile_white", "mess": ["mould", "overgrown"], "w": [[256.0, 204.5, 264.0, 204.5, "screen"]], "f": _join([
				_grid("lab_bench", Vector2(255, 197), Vector2(4.2, 4.0), 3, 2), _grid("lab_bench", Vector2(255, 209.5), Vector2(4.2, 4.5), 3, 2), _a("sample_rack", 251, 204.5), _a("pharma_fridge", 268.8, 216.5, -90)]),
				"spawns": [[["stalker"], 0.5, true, Vector2(260, 201.5)]]}),
			"lab2": _room([270, 191, 290, 218], "lab", {"light": "dim", "floor": "tile_white", "mess": ["mould"], "w": [[275.0, 204.5, 285.0, 204.5, "blast"]], "f": _join([
				_run("lab_bench", 275, 197, 285, 197, 3), _run("lab_bench", 275, 211, 285, 211, 3), _a("decon_shower", 287.5, 216), _a("chemical_tank", 272, 216), _w("research_case", "S", 0.5, "Research Archive", "research_case")])}),
			"store1": _room([290, 191, 327, 218], "supply", {"light": "off", "floor": "concrete", "mess": ["collapse"], "f": _join([
				_run("shelf_metal", 296, 196, 305, 196, 5), _run("shelf_metal", 311, 196, 320, 196, 5), _run("shelf_metal", 296, 202, 305, 202, 5), _run("shelf_metal", 311, 202, 318, 202, 4),
				_run("shelf_metal", 298, 208, 307, 208, 5), _run("shelf_metal", 313, 208, 320, 208, 4), _run("shelf_metal", 296, 214, 303, 214, 4), _a("metal_crate", 315, 214.5, 15), _a("debris", 322, 204.5, 20), _w("crate", "E", 0.7, "Spares Crate", "electronics_case")])}),
		},
		"doors": [
			["hall1", "shop1", 0.5, "door"], ["hall1", "stair", 0.5, "door"], ["stair", "lab1", 0.5, "door"], ["lab1", "lab2", 0.25, "door"], ["lab1", "lab2", 0.8, "door"], ["lab2", "store1", 0.5, "door"],
			["store1", "gal", 0.4, "door"], ["hall1", "W", {"at": 163.5}, "arch", 3.0],
		],
	}
	return {
		"title": "Eidolon R&D", "map_title": "R&D Prototype Hall", "realism": "auto", "wall": "metal_galv", "inner": "plaster", "floor": "lino", "roof": "roof_felt", "pilasters": 8.0,
		"levels": [ground, first],
		"stairs": [
			{"level": 0, "x": 243.0, "z": 193.0, "dir": Vector2(0, 1), "rise": 4.5},
			{"level": 0, "x": 240.0, "z": 128.0, "dir": Vector2(0, 1), "rise": 4.5},
		],
	}

# ------------------------------------------------------------------ security operations
# A duty desk behind a counter, the briefing end of the ops floor, recordings, the
# armoury behind its cage line, and the vehicle bay where the last stand was made.

static func _security() -> Dictionary:
	var ground := {
		"y": 0.0, "h": 3.94, "win": [1.4, 1.1, 2.4, 4.0, 0.5],
		"rooms": {
			"ops": _room([205, 300, 232, 322], "office", {"light": "fluor", "grid": 10.0, "lit": 0.6, "floor": "concrete", "mess": ["papers"],
				"w": [[209.0, 313.4, 216.0, 313.4, "counter"], [220.0, 303.0, 220.0, 308.5, "screen"]], "p": [Vector2(220.5, 315.0)], "f": _join([
				_desk(OPS_DESK.x, OPS_DESK.y, 180, "Duty Officer's Desk"), _a("surveillance_station", 208.5, 301), _a("surveillance_station", 211, 301), _a("surveillance_station", 213.5, 301), _a("control_console", 216, 301),
				_meet(225.8, 317, 90), _a("whiteboard", 231.7, 317, -90), _w("filing_cabinet", "W", 0.8, "Incident Files", "filing_drawer"), ["filing_cabinet", "W", 0.9], ["notice_board", "S", 0.15], _a("bench", 208, 320, 90), _a("ballistic_shield", 216.8, 314.6), _a("sandbags", 208.5, 304.5, 80)]),
				"spawns": [[["scavenger"], 0.8, false, Vector2(213, 317.5), "eidolon_ramp"]]}),
			"bay": _room([232, 300, 246, 340], "dock", {"light": "off", "floor": "concrete", "w": [[238.5, 312.0, 245.8, 312.0, "low"], [232.2, 328.5, 238.0, 328.5, "low"]], "f": _join([
				_a("forklift", 242.5, 305, 20), _a("pallet_stack", 242.5, 336.5, 10), _a("pallet_stack", 234, 301.8), _s("crate_mil", 235.5, 336, 80, "Security Crate", "military_crate"), _a("jersey", 238.5, 318, 40), _a("metal_crate", 244.5, 316, 0), _a("crate", 234, 325.5, 15), _a("sandbags", 242.5, 331, -10), _a("barrel", 245, 301), _a("barrel", 245, 302), _a("military_locker", 232.9, 303.5, 90), _a("military_locker", 232.9, 304.5, 90)]),
				"spawns": [[["scavenger"], 0.6, false, Vector2(239, 322), "eidolon_ramp"]]}),
			"records": _room([205, 322, 219, 340], "server", {"light": "dim", "floor": "concrete", "mess": ["cables"], "f": _join([
				_racks(208.5, 327, 8), _racks(208.5, 331.5, 8), _racks(208.5, 336, 4), _w("server_rack", "E", 0.9, "Recording Rack", "server_rack"), _a("computer_workstation", 215.5, 324, 180)])}),
			"armory": _room([219, 322, 232, 340], "armory", {"light": "red", "floor": "concrete", "w": [[221.0, 330.8, 224.4, 330.8, "screen"], [227.0, 330.8, 231.8, 330.8, "screen"]], "f": [
				_w("locker", "W", 0.2, "Guard Lockers", "locker"), ["locker", "W", 0.35], _w("gun_safe", "W", 0.75, "Duty Safe", "gun_safe"), ["gun_safe", "W", 0.9], ["weapon_rack", "E", 0.1], ["weapon_rack", "E", 0.25],
				_a("workbench", 224, 326.8), _a("crate_mil", 222.5, 337, 5), _a("ammo_pallet", 228, 334.5), _a("tool_trolley", 230.8, 327, 90), _w("weapon_case", "S", 0.6, "Weapon Case", "weapon_crate")]}),
		},
		"doors": [
			["ops", "W", {"at": 308.0}, "door"], ["ops", "N", {"at": 222.0}, "door"], ["ops", "bay", 0.65, "door"], ["ops", "records", 0.5, "door"], ["ops", "armory", 0.5, "door"],
			["bay", "E", {"at": 320.0}, "dock", 4.8], ["bay", "S", 0.5, "dock", 4.8], ["records", "armory", 0.3, "door"], ["armory", "bay", 0.75, "door"], ["records", "S", 0.5, "door"],
		],
	}
	var first := {
		"y": 4.2, "h": 3.34, "win": [3.0, 0.9, 2.7, 3.6, 0.65],
		"rooms": {
			# one watch floor: a console arc to the north, bunks and lockers behind a screen
			"monitor": _room([205, 300, 232, 322], "office", {"light": "dim", "grid": 10.0, "floor": "concrete", "mess": ["cables", "papers"],
				"w": [[208.0, 310.8, 212.8, 310.8, "low"], [217.4, 310.8, 223.0, 310.8, "low"], [220.5, 316.0, 220.5, 321.8, "screen"]], "f": _join([
				_desk(210.5, 308.6, 180, "Watch Commander's Desk"), _desk(215, 308.6, 180), _desk(219.5, 308.6, 180), _run("surveillance_station", 208, 301, 218, 301, 5), _a("control_console", 222, 301),
				_a("cot", 223, 320, 90), _a("cot", 226.5, 320, 90), _a("cot", 230, 320, 90), _w("weapon_case", "S", 0.4, "Marksman Case", "weapon_crate"), _w("locker", "E", 0.85, "Watch Locker", "locker"), _a("military_locker", 222, 317, 90), _table(209, 317.5), _a("water_cooler", 205.6, 321), _a("server_rack", 205.8, 303, 90), _a("server_rack", 205.8, 303.8, 90)])}),
		},
		"doors": [],
	}
	return {
		"title": "Security Operations", "realism": "auto", "wall": "concrete_panel", "inner": "plaster", "floor": "concrete", "roof": "roof_felt", "pilasters": 5.0, "metal_doors": true,
		"levels": [ground, first],
		"stairs": [{"level": 0, "x": 230.0, "z": 302.0, "dir": Vector2(0, 1), "rise": 4.2}],
	}

# ------------------------------------------------------------------ underground stair house

static func _stair_house() -> Dictionary:
	var r: Rect2 = L.STAIR_HOUSE
	return {
		"title": "Substructure Access", "realism": "auto", "wall": "concrete_panel", "inner": "", "floor": "concrete", "roof": "concrete", "metal_doors": true,
		"levels": [{
			"y": 0.0, "h": 3.4, "win": [],
			# the floor stops at the head of the stair; the rest of the house is its shaft
			"holes": [Rect2(294.2, r.position.y, r.end.x - 294.2, r.size.y)],
			"rooms": {"head": _room([r.position.x, r.position.y, r.end.x, r.end.y], "hall", {"light": "red"})},
			"doors": [["head", "W", {"at": 107.6}, "door", 2.0]],
		}],
	}

# ------------------------------------------------------------------ the substructure (one level, floor -8)

static func _sub() -> Dictionary:
	var rooms := {
		# --- north-west: cooling, flickering (infrastructure.jpg)
		"cool_w": _room([54, 59.1, 118, 103.5], "cooling", {"p": [Vector2(74, 83.5), Vector2(87, 83.5), Vector2(100, 83.5)], "w": [[60.0, 72.0, 75.0, 72.0, "blast"], [82.0, 72.0, 100.0, 72.0, "blast"], [70.0, 96.5, 82.0, 96.5, "low"], [104.0, 78.0, 104.0, 86.0, "low"]], "h": 6.2, "light": "service", "grid": 13.0, "lit": 0.7, "mess": ["cables"], "f": _join([
			_grid("generator", Vector2(66, 66), Vector2(8, 1), 5, 1), _grid("compressor_unit", Vector2(66, 90), Vector2(6, 1), 6, 1), _run("pipe_section", 63, 77.5, 69.4, 77.5, 3), _run("pipe_section", 90, 77.5, 96.4, 77.5, 3),
			_a("pressure_vessel", 56, 76), _a("pressure_vessel", 56, 80), _a("pressure_vessel", 80, 81), _a("pressure_vessel", 81.4, 81), _a("valve_assembly", 56, 85, 90), _a("chemical_tank", 109, 68), _a("chemical_tank", 112.5, 68), _a("industrial_fan", 114, 92, -90),
			_w("electronics_case", "W", 0.9, "Cooling Spares", "electronics_case"), _w("tool_chest", "S", 0.1, "Maintenance Chest", "tool_kit"), _a("boxes", 108, 99, 20), _a("cable_spool", 64, 99), _a("portable_generator", 94, 85, 30)]),
			"spawns": [[["drifter"], 0.6, false, Vector2(86, 78)]]}),
		"cool_e": _room([118, 59.1, 182, 103.5], "cooling", {"p": [Vector2(131, 80), Vector2(144, 80), Vector2(157, 80), Vector2(170, 80)], "w": [[122.0, 72.0, 139.0, 72.0, "blast"], [148.0, 73.5, 154.0, 73.5, "blast"], [136.0, 96.0, 150.0, 96.0, "low"], [163.0, 87.0, 170.0, 87.0, "low"]], "h": 6.2, "light": "service", "grid": 13.0, "lit": 0.7, "mess": ["cables"], "f": _join([
			_grid("transformer", Vector2(128, 65), Vector2(5, 1), 4, 1), _grid("water_pump", Vector2(124, 90), Vector2(7, 1), 6, 1), _run("switchgear_cab", 154, 61, 175, 61, 8),
			_run("switchgear_cab", 157, 68, 165, 68, 4), _run("pipe_section", 123, 83, 129.4, 83, 3), _run("pipe_section", 148, 84.5, 154.4, 84.5, 3), _a("battery_bank", 121, 61, 0), _a("battery_bank", 122.4, 61),
			_a("control_console", 170, 94, 0), _a("terminal", 178, 78, -90), _a("electrical_box", 181, 86, -90), _a("cable_spool", 141, 87, 30), _a("tool_trolley", 167, 79, 60),
			_s("server_rack", 180, 66, -90, "Cooling Controller", "server_rack")]),
			"spawns": [[["stalker"], 0.5, true, Vector2(150, 82)]]}),
		# --- west: dark and flooded
		"west_corr": _room([80.1, 103.5, 103.2, 152.1], "flooded", {"w": [[80.3, 116.0, 92.0, 116.0, "low"], [91.5, 131.0, 103.0, 131.0, "low"], [80.3, 143.0, 91.0, 143.0, "low"]], "light": "red", "grid": 22.0, "lit": 0.4, "mess": ["flood", "papers"], "f": [["pipe_section", "W", 0.12], ["pipe_section", "E", 0.42], ["barrel", "E", 0.2], ["barrel", "E", 0.23], ["boxes", "W", 0.8], ["pallet_stack", "E", 0.7], _a("metal_crate", 84, 123, 20), _a("cable_spool", 99, 138, 70), _a("shelf_metal", 81.0, 134, 90), _a("debris", 97, 110, 40), _a("sandbags", 91, 149, 0)]}),
		"cross": _room([80.1, 152.1, 123, 173.4], "flooded", {"p": [Vector2(89, 159), Vector2(89, 168), Vector2(113, 159)], "w": [[95.0, 166.5, 102.0, 166.5, "low"]], "light": "red", "lit": 0.3, "mess": ["flood", "blood"], "f": _join([
			_a("jersey", 98, 156, 30), _a("vehicle_chassis", 112, 168, 15), _a("barrel", 82, 170.5), _a("barrel", 82.8, 171.4), _a("debris", 106, 155.5), _a("metal_crate", 108, 162.5, 75), _a("pallet_stack", 83, 155, 10), _a("sandbags", 117, 169, 80), _a("sandbags", 117, 156, 100), _a("body_bag", 93, 171, 80), _a("shopping_cart", 105, 171, 20)]),
			"spawns": [[["drifter"], 0.6, false, Vector2(104, 163)]]}),
		"nook": _room([54, 152.1, 80.1, 173.4], "storage", {"w": [[72.0, 152.4, 72.0, 158.0, "screen"]], "light": "off", "mess": ["flood", "mould"], "f": _join([
			_run("shelf_metal", 58, 154, 66, 154, 4), _run("shelf_metal", 58, 159.5, 64, 159.5, 3), _s("crate", 56.5, 168, 20, "Forgotten Crate", "crate"), _s("duffel_bag", 61, 171.5, -30, "Left Duffel", "quick_bag"),
			_w("supply_stash", "S", 0.6, "Dead-drop Cache", "survivor_stash"), _a("mattress", 76, 170, 90), _a("bedroll", 66, 171.8), _a("improvised_heater", 69, 167), _a("makeshift_stove", 77.5, 156), _a("pallet_stack", 58, 164.5, 25), _loose("loose_med", 66, 168.5, 0.6)])}),
		"crawl": _room([87.4, 173.4, 89.2, 198.9], "crawlway", {"h": 1.9, "light": "off", "mess": ["flood"], "f": [
			# the cooling main, squeezed through the crawl: too big to have gone in by the ends
			_a("pipe_section", 88.3, 181.2, 90), _a("pipe_section", 88.3, 184.4, 90)]}),
		"depot_w": _room([32.4, 198.9, 72, 256.5], "nest", {"p": [Vector2(43, 214), Vector2(61, 214), Vector2(43, 228), Vector2(61, 228), Vector2(43, 242), Vector2(61, 242)], "h": 5.5, "light": "off", "mess": ["flood", "blood", "overgrown"], "f": _join([
			_run("rack_pallet", 36, 205, 46, 205, 4), _run("rack_pallet", 54, 205, 64, 205, 4), _run("rack_pallet", 36, 236, 41, 236, 2), _a("forklift", 47, 247, -30), _a("forklift", 66, 221, 100),
			_a("shipping_container", 35, 218, 0), _a("shipping_container", 68, 248, 0), _a("shipping_container", 53, 253, 90),
			_grid("pallet_stack", Vector2(47, 219), Vector2(1.4, 1.2), 2, 2), _a("pallet_stack", 52, 241, 15), _a("pallet_stack", 55, 243, 70), _a("pallet_stack", 66, 210, 30),
			_s("high_security_container", 36, 252, 0, "Depot Sealed Crate", "high_security"), _a("military_truck", 53, 222, 80), _a("garbage_pile", 58, 236), _a("garbage_pile", 38, 211, 90), _a("garbage_pile", 47, 231, 40),
			_a("body_bag", 50, 233.5, 30), _a("body_bag", 51.5, 234.5, 70), _a("metal_crate", 69, 232, 15), _a("barrel", 38, 246), _a("barrel", 38.8, 246.8), _a("scrap_metal_heap", 64, 237)]),
			"spawns": [[["brute"], 0.7, true, Vector2(44, 230), "eidolon_nest"], [["drifter"], 0.8, true, Vector2(60, 241), "eidolon_nest"]]}),
		"depot_e": _room([72, 198.9, 112.2, 256.5], "nest", {"p": [Vector2(86, 211), Vector2(102, 211), Vector2(88, 228), Vector2(104, 228), Vector2(86, 242), Vector2(102, 242)], "w": [[75.5, 227.0, 82.0, 227.0, "low"], [91.0, 249.0, 98.0, 249.0, "low"]], "h": 5.5, "light": "red", "grid": 25.0, "lit": 0.3, "mess": ["flood", "cables"], "f": _join([
			_a("delivery_van", 97, 219, 80), _a("pickup_truck", 80, 236, -75), _a("military_truck", 95, 235, 8), _grid("barrel", Vector2(106, 202), Vector2(1.1, 1.1), 3, 3), _s("crate", 90, 204, 0, "Depot Crate", "crate"),
			_run("rack_pallet", 110.5, 216, 110.5, 231, 5, 90), _run("rack_pallet", 76, 202, 83, 202, 3), _a("shipping_container", 75.5, 216, 0), _a("shipping_container", 107, 250, 90),
			_grid("pallet_stack", Vector2(81, 218), Vector2(1.4, 1.2), 2, 2), _a("metal_crate", 94, 208, 40), _a("crate", 109, 238, 20), _a("crate", 76, 244, 65), _a("forklift", 85, 252, 90),
			_s("crate_mil", 78, 253, 0, "Motor Pool Crate", "military_crate")]),
			"spawns": [[["drifter"], 0.7, false, Vector2(92, 228), "eidolon_nest"], [["stalker"], 0.5, true, Vector2(102, 248)]]}),
		"north_leg": _room([66.6, 256.5, 82.5, 279], "flooded", {"h": 5.0, "light": "off", "mess": ["flood"], "f": [["barrel", "W", 0.3], ["jersey", "E", 0.7], ["pallet_stack", "W", 0.75], ["metal_crate", "E", 0.25], ["pipe_section", "W", 0.55]]}),
		"corner": _room([66.6, 279, 82.5, 294.9], "flooded", {"h": 5.0, "light": "red", "mess": ["flood"], "f": [["boxes", "W", 0.8], ["dumpster", "S", 0.5], ["barrel", "W", 0.3], ["pallet_stack", "E", 0.55], _a("sandbags", 77, 284, 45), _a("cable_spool", 70, 291)]}),
		"ramp_w": _room([82.5, 279, 146, 294.9], "flooded", {"p": [Vector2(112, 287), Vector2(132, 287)], "h": 5.0, "light": "off", "mess": ["flood", "cables"], "f": _join([
			_a("truck_box", 94, 290.5, 90), _a("jersey", 106, 283.5, 90), _a("jersey", 121, 290.5, 90), _a("car_burnt", 138, 283, 75), _a("pickup_truck", 89, 282, 6),
			# the pumps that kept this leg dry until the flood took them
			_a("water_pump", 101, 293.5), _a("water_pump", 104.5, 293.5), _a("pallet_stack", 118, 281), _a("metal_crate", 126, 281.5, 30), _a("barrel", 103, 293), _a("barrel", 103.8, 292.2), _a("debris", 142, 292), _loose("loose_ammo", 108, 282, 0.5)]),
			"spawns": [[["drifter"], 0.5, false, Vector2(116, 287)]]}),
		"ramp_e": _room([146, 279, 209.7, 294.9], "service", {"p": [Vector2(168, 287), Vector2(188, 287)], "w": [[199.0, 279.3, 199.0, 283.8, "blast"], [199.0, 290.2, 199.0, 294.6, "blast"]], "h": 5.0, "light": "off", "mess": ["cables"], "f": _join([
			_a("jersey", 154, 283, 90), _a("jersey", 178, 291.5, 90), _a("car_rust", 160, 291, 100), _a("military_truck", 178, 282, 4), _a("sandbags", 196, 291, 90), _a("sandbags", 196, 283, 90),
			_a("ammo_pallet", 205, 293), _a("searchlight", 204, 283, -90), _a("metal_crate", 150, 293, 20), _a("traffic_cone", 197, 285), _a("traffic_cone", 197.5, 289),
			# the checkpoint's power and signal cabinets, and the pipe run feeding them
			_a("electrical_box", 152, 279.6, 0), _a("electrical_box", 153.0, 279.6, 0), _a("pipe_section", 158.2, 294.3, 0), _a("pipe_section", 161.4, 294.3, 0),
			_s("crate_mil", 207, 280.5, 0, "Checkpoint Crate", "military_crate")])}),
		# --- the live heart (datacenter.jpg, servers.jpg, data_library.jpg). One hall, four
		# places: glazed cold aisles and the gutted trunks in the west, the compute column
		# and its operations ring in the middle, an operator's camp north of it, and the
		# tape library in the east. The baked parts are in core_hall.gd.
		"core_w": _room([123, 117.6, 172, 196.8], "core", {"p": [Vector2(137, 146), Vector2(152, 151), Vector2(167, 146), Vector2(137, 172), Vector2(155, 174.5), Vector2(167, 171)], "w": [[127.0, 156.0, 132.0, 156.0, "blast"], [139.0, 169.5, 145.0, 169.5, "screen"], [155.0, 155.5, 160.0, 155.5, "blast"], [161.5, 171.5, 161.5, 175.5, "low"]], "h": 6.2, "light": "core", "grid": 13.0, "lit": 0.7, "gain": 1.9, "floor": "concrete_dark", "mess": ["cables"], "f": _join([
			_pods(),
			_grid("server_rack", Vector2(143, 143.5), Vector2(1, 0.66), 1, 8, 90.0), _grid("server_rack", Vector2(157.5, 163.5), Vector2(1, 0.66), 1, 9, 90.0), _grid("server_rack", Vector2(130, 164.5), Vector2(1, 0.66), 1, 7, 90.0),
			_a("battery_bank", 169, 152), _a("battery_bank", 169, 153.5), _a("computer_workstation", 150, 172, 15), _a("cable_spool", 134, 146, 40), _a("cable_spool", 148.5, 154, 100), _a("tool_trolley", 156, 160, 10), _a("tool_trolley", 142, 153.5, 75), _a("workbench", 164, 175, 0), _a("portable_generator", 126, 171, 35), _a("electrical_box", 124, 140, 90), _a("debris", 148, 146, 20),
			_s("server_rack", 168.5, 193, 180, "Core Rack", "server_rack"), _s("electronics_case", 125, 193, 0, "Core Electronics", "electronics_case")]),
			"spawns": [[["stalker"], 0.7, false, Vector2(150, 150), "eidolon_core"]]}),
		"core_mid": _room([172, 117.6, 234, 196.8], "core", {"p": [Vector2(186, 148), Vector2(220, 147), Vector2(186, 170.5), Vector2(220, 172)], "w": [[196.0, 153.5, 200.5, 153.5, "screen"], [205.5, 153.5, 210.0, 153.5, "screen"], [193.5, 155.5, 193.5, 159.5, "screen"], [193.5, 166.5, 193.5, 170.5, "screen"], [212.5, 155.5, 212.5, 159.5, "screen"], [212.5, 166.0, 212.5, 170.0, "screen"], [195.0, 173.5, 200.5, 173.5, "blast"], [206.0, 175.0, 211.0, 175.0, "blast"], [194.0, 187.0, 199.0, 187.0, "low"], [208.5, 183.5, 214.0, 183.5, "low"], [196.0, 135.0, 200.5, 135.0, "screen"], [208.5, 122.0, 208.5, 130.0, "screen"], [180.0, 154.5, 180.0, 159.0, "blast"], [226.0, 166.5, 226.0, 171.0, "blast"]], "h": 6.2, "light": "core", "grid": 15.0, "lit": 0.6, "gain": 1.9, "floor": "concrete_dark", "mess": ["cables"], "f": _join([
			# north: rows stepping back from the column like an auditorium
			_racks(176, 123, 12), _racks(187, 123, 12), _racks(176, 129, 12), _racks(187, 129, 8), _racks(176, 135, 12), _racks(187, 135, 4), _racks(176, 141, 7),
			_racks(212, 123, 10), _racks(221, 123, 12), _racks(216, 129.5, 6), _racks(222, 129.5, 10), _racks(222, 136, 11), _racks(226, 142, 5),
			_racks(175, 175, 12), _racks(175, 180, 9), _racks(175, 185, 12), _racks(175, 190.5, 6), _racks(222, 175, 12), _racks(224, 180, 9), _racks(226, 185, 6),
			# the operations ring, facing the column
			_a("control_console", 198, 155.8, 180), _a("control_console", 208, 155.8, 180), _a("surveillance_station", 205.6, 156, 180), _a("control_console", 196, 159.2, -90), _a("control_console", 196, 166.8, -90), _a("computer_workstation", 210, 159.2, 90), _a("computer_workstation", 210, 166.8, 90),
			_a("chair", 198.6, 154.8, 30), _a("chair", 195, 167.6, -70), _a("chair", 207.5, 170.5, 140),
			_s("research_case", 203, 159.1, 180, "Core Archive", "research_case"),
			# the operator who stayed
			_a("mattress", 206.5, 123.5, 0), _a("bedroll", 199, 123, 80), _desk(204.8, 129, 90), _a("water_cooler", 207.8, 128.6), _a("makeshift_stove", 199.6, 128.4), _a("boxes", 197.5, 121, 25), _a("trash_bags", 207, 132, 60), _a("whiteboard", 200.5, 118.4, 180),
			# approaches
			_a("jersey", 189, 192, 70), _a("jersey", 219, 191, -70), _a("sandbags", 202, 180, 12), _a("tool_trolley", 217, 180.5, 40), _a("battery_bank", 231.8, 158, -90), _a("battery_bank", 174.2, 167.5, 90), _a("metal_crate", 190, 150.5, 35), _a("metal_crate", 216.5, 142.5, 65)]),
			"spawns": [[["scavenger"], 0.4, false, Vector2(188, 182.5), "eidolon_core"]]}),
		"core_e": _room([234, 117.6, 272.1, 196.8], "core", {"p": [Vector2(236.5, 146), Vector2(236.5, 180)], "w": [[240.0, 159.5, 240.0, 164.0, "blast"], [251.5, 157.5, 251.5, 162.0, "blast"], [262.0, 163.8, 262.0, 168.0, "blast"], [243.5, 166.0, 247.0, 166.0, "screen"]], "h": 6.2, "light": "core", "grid": 13.0, "lit": 0.4, "gain": 1.9, "floor": "concrete_dark", "mess": ["papers"], "f": _join([
			_a("computer_workstation", 236, 156, 90), _a("control_console", 236, 170, 90), _a("computer_workstation", 256, 189, 180), _a("cable_spool", 267.5, 169, 20), _a("tool_trolley", 244, 135, 60), _a("boxes", 250.2, 131, 25), _a("boxes", 262, 148, 110), _a("metal_crate", 256.4, 177, 15), _a("debris", 250, 151.5, 40), _a("battery_bank", 270.8, 141, -90),
			_s("server_rack", 269, 193, 180, "Core Rack", "server_rack"), _s("research_case", 268, 120, 0, "Training Set Archive", "research_case")]),
			"spawns": [[["stalker"], 0.5, true, Vector2(250, 162)]]}),
		# --- the north service run and east ring: flickering
		"ne1": _room([182, 78.6, 234, 94.5], "service", {"w": [[196.0, 78.8, 196.0, 85.0, "low"], [212.0, 88.0, 212.0, 94.3, "low"], [225.0, 78.8, 225.0, 85.0, "low"]], "h": 4.4, "light": "service", "grid": 13.0, "lit": 0.6, "f": _join([_a("pipe_section", 189, 80), _a("electrical_box", 214, 79), _a("cable_spool", 229, 92), _a("water_pump", 202, 93, 180), _a("metal_crate", 218, 81, 20), _a("barrel", 232, 80), _a("shelf_metal", 186, 93.5, 180)])}),
		"ne2": _room([234, 78.6, 286.8, 94.5], "service", {"w": [[244.0, 88.0, 244.0, 94.3, "low"], [261.0, 78.8, 261.0, 85.0, "low"], [275.0, 88.0, 275.0, 94.3, "low"]], "h": 4.4, "light": "service", "grid": 13.0, "lit": 0.5, "mess": ["cables"], "f": _join([_a("jersey", 253, 84, 20), _s("tool_chest", 270, 93, 180, "Run Locker", "tool_kit"), _a("boxes", 284, 80), _a("pipe_section", 240, 80), _a("compressor_unit", 250, 93, 180), _a("pallet_stack", 266, 80.5, 30), _a("battery_bank", 281, 93.5, 180)]),
			"spawns": [[["drifter"], 0.5, false, Vector2(262, 87)]]}),
		"north_down": _room([278.4, 94.5, 286.8, 152.1], "service", {"w": [[278.6, 108.0, 283.6, 108.0, "low"], [281.6, 124.0, 286.6, 124.0, "low"], [278.6, 140.0, 283.6, 140.0, "low"]], "h": 4.4, "light": "service", "grid": 14.0, "lit": 0.5, "f": [["pipe_section", "W", 0.02], ["pipe_section", "E", 0.4], ["boxes", "E", 0.72], ["electrical_box", "W", 0.42], ["barrel", "E", 0.15], ["pallet_stack", "W", 0.9], ["metal_crate", "E", 0.62]]}),
		"junction_e": _room([272.1, 152.1, 294.3, 173.4], "service", {"p": [Vector2(277.5, 157.5), Vector2(289, 168)], "h": 4.4, "light": "service", "mess": ["papers"], "f": _join([
			_a("jersey", 283, 159.5, 90), _s("locker", 280, 172.5, 180, "Junction Locker", "locker"), _a("sandbags", 283, 167, 0), _a("metal_crate", 290, 154.5, 35), _a("barrel", 273.5, 171.5),
			# the junction cabinets where the run's power splits
			_a("electrical_box", 293.7, 160, -90), _a("electrical_box", 293.7, 161, -90), _a("pipe_section", 275.2, 172.8, 0), _a("pipe_section", 278.4, 172.8, 0)]),
			"spawns": [[["drifter"], 0.5, false, Vector2(288, 166)]]}),
		"stair_entry": _room([290.7, 98.4, 312, 110.7], "stairwell", {"h": 7.93, "open_top": true, "light": ""}),
		"run_a": _room([294.3, 110.7, 307.8, 152.1], "service", {"w": [[294.5, 122.0, 299.5, 122.0, "low"], [302.6, 138.0, 307.6, 138.0, "low"]], "h": 4.4, "light": "service", "grid": 14.0, "lit": 0.6, "f": [["electrical_box", "E", 0.12], ["pipe_section", "W", 0.8], ["boxes", "E", 0.9], ["metal_crate", "E", 0.45], ["barrel", "W", 0.45], _a("cable_spool", 296, 131, 90)]}),
		"run_b": _room([294.3, 152.1, 307.8, 196.8], "service", {"w": [[294.5, 157.0, 299.5, 157.0, "low"], [302.6, 178.0, 307.6, 178.0, "low"]], "h": 4.4, "light": "service", "grid": 14.0, "lit": 0.4, "mess": ["papers"], "f": _join([
			_s("crate", 305, 189, 15, "Landing Crate", "crate"), _a("jersey", 301, 170, 80), _a("sandbags", 305, 193.5, 0), _a("pallet_stack", 305.5, 155, 20), _a("water_pump", 306.8, 166, -90),
			_a("electrical_box", 295.0, 186, 90), _a("pipe_section", 300.2, 193.5, 0), _a("pipe_section", 303.4, 193.5, 0)]),
			"spawns": [[["stalker"], 0.4, false, Vector2(301, 182)]]}),
		"run_c": _room([294.3, 196.8, 307.8, 239.4], "service", {"w": [[302.6, 208.0, 307.6, 208.0, "low"], [294.5, 224.0, 299.5, 224.0, "low"]], "h": 4.4, "light": "service", "grid": 14.0, "lit": 0.3, "mess": ["cables"], "f": [["barrel", "E", 0.12], ["dumpster", "E", 0.62], ["boxes", "W", 0.93], ["pipe_section", "W", 0.1], ["metal_crate", "W", 0.4], _a("pallet_stack", 305, 232, 10), _a("shelf_metal", 295.0, 214, 90),
			_a("electrical_box", 307.0, 220, -90), _a("pipe_section", 300.2, 236.8, 0), _a("pipe_section", 303.4, 236.8, 0)]}),
		"run_d": _room([294.3, 239.4, 307.8, 256.5], "service", {"h": 4.4, "light": "red", "mess": ["blood"], "f": [["trash_bags", "E", 0.5], ["garbage_pile", "S", 0.8], ["electrical_box", "W", 0.35], ["pipe_section", "E", 0.28], _a("jersey", 299, 245, 70), _a("barrel", 306.8, 242), _a("body_bag", 297, 251, 30)]}),
		# --- the south: wide AI-core approach, keyed rooms and the bottom lane
		"ante": _room([272.1, 173.4, 294.3, 196.8], "office", {"w": [[272.4, 184.0, 278.0, 184.0, "screen"]], "h": 4.4, "light": "dim", "floor": "concrete", "mess": ["papers"], "f": _join([
			_desk(277, 177.5, 0, "Test Observer's Desk"), _desk(286, 177.5, 0), _a("control_console", 285.5, 195.5, 0), _a("control_console", 275, 195.5, 0), _w("filing_cabinet", "N", 0.85, "Trial Logs", "filing_drawer"), _a("surveillance_station", 273.5, 190, 0), _a("server_rack", 293.4, 188, -90), _a("server_rack", 293.4, 188.8, -90), _a("locker", 289, 175.0, 180), _a("tool_trolley", 291.5, 183, 90)])}),
		"proto": _room([228.6, 196.8, 294.3, 239.4], "lab", {"kit": {"finish": "utility"}, "p": [Vector2(245, 207), Vector2(262, 205), Vector2(279, 207), Vector2(245, 229), Vector2(262, 231), Vector2(279, 229)], "w": [[252.0, 211.0, 259.5, 211.0, "screen"], [264.5, 211.0, 272.0, 211.0, "screen"], [252.0, 224.5, 258.0, 224.5, "blast"], [266.0, 224.5, 272.0, 224.5, "blast"], [252.0, 214.0, 252.0, 221.5, "screen"], [272.0, 214.0, 272.0, 221.5, "screen"], [235.0, 216.0, 242.0, 216.0, "blast"], [282.0, 220.0, 289.0, 220.0, "blast"]], "h": 6.0, "light": "dim", "grid": 14.0, "lit": 0.7, "floor": "concrete", "mess": ["overgrown", "mould", "cables"], "f": _join([
			_run("lab_bench", 240, 237.5, 274, 237.5, 5), _s("research_case", 230, 202, 90, "Prototype Archive", "research_case"), _s("research_case", 230, 208, 90, "Prototype Archive", "research_case"),
			_s("electronics_case", 292.5, 232, -90, "Prototype Parts", "electronics_case"), _s("high_security_container", 291.5, 201, -90, "Prototype Vault", "high_security"), _a("surgical_table", 232, 224, 90), _a("surgical_table", 232, 229, 90),
			# the broken containment pen and what was in it
			_a("vehicle_chassis", 263, 217.5, 35), _a("debris", 256, 218, 10), _a("debris", 268, 208, 70), _a("scrap_metal_heap", 276, 213),
			_a("vehicle_chassis", 238, 205, -10), _a("vehicle_chassis", 284, 233, 80), _a("welding_station", 236, 233), _a("industrial_lathe", 286, 211, 90), _a("control_console", 251, 199, 0), _a("control_console", 269, 199, 0), _a("chemical_tank", 292, 214), _a("cable_spool", 249, 231)]),
			"spawns": [[["brute"], 0.7, true, Vector2(262, 218), "eidolon_proto"]]}),
		"south_hall": _room([180.9, 196.8, 228.6, 239.4], "service", {"p": [Vector2(188, 202), Vector2(221, 202), Vector2(188, 232), Vector2(221, 232)], "w": [[190.0, 209.5, 197.0, 209.5, "blast"], [211.0, 215.0, 218.0, 215.0, "blast"], [195.0, 228.0, 200.5, 228.0, "blast"], [208.5, 228.0, 214.0, 228.0, "blast"]], "h": 5.2, "light": "service", "grid": 16.0, "lit": 0.35, "mess": ["cables", "papers"], "f": _join([
			_a("guard_desk", 185, 216, 90), _a("metal_detector", 202.5, 228), _a("metal_detector", 206.5, 228), _a("jersey", 199, 216, 70), _a("sandbags", 193.5, 211, 0), _a("sandbags", 214.5, 216.5, 0), _a("sandbags", 205, 221, 15),
			_a("ammo_pallet", 183, 199), _a("crate_mil", 187, 224, 25), _a("metal_crate", 217, 206, 40), _a("forklift", 224, 236, 140), _a("pallet_stack", 183, 236), _a("pallet_stack", 184.5, 236.2, 40), _a("shipping_container", 226, 214, 0), _a("portable_generator", 183, 205), _a("searchlight", 197.5, 232, 0),
			# the detector's power and the door circuit
			_a("electrical_box", 227.9, 200, -90), _a("pipe_section", 190.2, 238.2, 0), _a("pipe_section", 193.4, 238.2, 0),
			# the south door winch, dead with the rest of the lane
			_a("electrical_box", 181.7, 220, 90), _a("pipe_section", 186.2, 226.8, 0)]),
			"spawns": [[["drifter"], 0.6, false, Vector2(202, 215)]]}),
		"security": _room([136.8, 196.8, 158.8, 229.5], "armory", {"w": [[139.0, 208.0, 145.0, 208.0, "screen"], [150.0, 208.0, 156.5, 208.0, "screen"], [141.0, 221.5, 146.0, 221.5, "low"]], "h": 4.4, "light": "red", "floor": "concrete", "f": [
			_w("locker", "W", 0.45, "Weapon Lockers", "locker"), _w("locker", "W", 0.62, "Weapon Lockers", "locker"), _w("gun_safe", "W", 0.82, "Security Safe", "gun_safe"), ["weapon_rack", "E", 0.45], ["weapon_rack", "E", 0.6], ["locker", "W", 0.95],
			_s("crate_mil", 142, 214.5, 0, "Ammo Crate", "military_crate"), _s("crate_mil", 153, 217, 90, "Ammo Crate", "military_crate"), ["ammo_pallet", "E", 0.8], _w("weapon_case", "N", 0.8, "Sidearm Case", "weapon_crate"),
			_a("control_console", 141, 198.6, 180), _a("surveillance_station", 145, 198.6, 180), _a("surveillance_station", 150, 198.6, 180), _a("guard_desk", 153.5, 224.5, -90), _a("ballistic_shield", 148.5, 213), _a("military_locker", 137.9, 225.5, 90), _a("workbench", 156.2, 202.5, -90)]}),
		"security_stub": _room([146, 229.5, 150, 239.4], "airlock", {"kit": {"finish": "utility", "dress": "none"}, "h": 4.4, "light": "red"}),
		"cache": _room([158.8, 196.8, 180.9, 229.5], "storage", {"w": [[161.0, 209.0, 167.0, 209.0, "screen"], [172.5, 209.0, 178.5, 209.0, "screen"]], "h": 4.4, "light": "off", "floor": "concrete", "f": _join([
			_s("high_security_container", 170, 199.5, 0, "Security Cache", "high_security"), _w("wall_safe", "N", 0.85, "Cache Safe", "safe_valuables"), _s("weapon_case", 163, 204.5, 20, "Cache Case", "weapon_crate"),
			_w("supply_stash", "E", 0.6, "Buried Allotment", "survivor_stash"), _s("research_case", 178.5, 204, -90, "Sealed Research", "research_case"),
			_run("shelf_metal", 162, 214.5, 166, 214.5, 3), _run("shelf_metal", 174, 214.5, 178, 214.5, 3), _run("shelf_metal", 162, 220.5, 166, 220.5, 3), _run("shelf_metal", 174, 220.5, 178, 220.5, 3),
			_a("ammo_pallet", 163, 226.5), _a("metal_crate", 176.5, 226.5, 25), _a("gun_safe", 160, 201, 90)])}),
		"cache_stub": _room([168, 229.5, 172, 239.4], "airlock", {"h": 4.4, "light": "off"}),
		"lane_w": _room([112.2, 239.4, 180.9, 256.5], "flooded", {"p": [Vector2(148, 248)], "h": 4.4, "light": "red", "grid": 22.0, "lit": 0.4, "mess": ["flood"], "f": _join([
			_a("jersey", 128, 244, 90), _a("jersey", 138, 253, 90), _a("jersey", 159, 244, 90), _a("jersey", 173.5, 253, 90), _a("barrel", 116, 255.5), _a("barrel", 116.8, 254.8), _a("boxes", 164, 255), _a("metal_crate", 122, 242, 10), _a("pallet_stack", 154, 255), _a("car_burnt", 134, 242.5, 80), _a("sandbags", 177, 242, 90)]),
			"spawns": [[["drifter"], 0.5, false, Vector2(134, 249)]]}),
		"lane_mid": _room([180.9, 239.4, 228.6, 256.5], "service", {"w": [[193.0, 239.6, 193.0, 244.8, "blast"], [215.0, 251.2, 215.0, 256.3, "blast"]], "h": 4.4, "light": "service", "grid": 16.0, "lit": 0.4, "f": _join([
			_a("jersey", 187, 252, 90), _a("jersey", 202, 243, 90), _a("jersey", 224, 244, 90), _a("pallet_stack", 200, 255), _a("sandbags", 209, 252, 90), _a("metal_crate", 221, 255, 70), _a("ammo_pallet", 211, 241), _a("barrel", 184, 241),
			# the lane's lighting circuit, tapped off the security room
			_a("electrical_box", 182, 254.8, 90), _a("pipe_section", 226.5, 240.2, 0), _a("pipe_section", 223.3, 240.2, 0)])}),
		"lane_e": _room([228.6, 239.4, 294.3, 256.5], "service", {"p": [Vector2(264, 248)], "w": [[246.0, 251.2, 246.0, 256.3, "blast"], [286.5, 239.6, 286.5, 244.6, "blast"]], "h": 4.4, "light": "service", "grid": 16.0, "lit": 0.45, "mess": ["papers"], "f": _join([
			_a("jersey", 236, 252, 90), _a("jersey", 255, 243, 90), _a("jersey", 272, 253, 90), _a("jersey", 291, 252, 90), _s("duffel_bag", 258, 255.5, 0, "Dropped Duffel", "quick_bag"), _a("sandbags", 242, 243, 90), _a("metal_crate", 252, 255, 15), _a("pallet_stack", 268, 241), _a("forklift", 232, 242, -80), _a("shelf_metal", 276, 240.3),
			_a("electrical_box", 293.6, 248, -90), _a("pipe_section", 230.2, 255.2, 0), _a("pipe_section", 233.4, 255.2, 0)]),
			"spawns": [[["scavenger"], 0.4, false, Vector2(250, 249)]]}),
	}
	var doors := [
		["cool_w", "cool_e", 0.5, "merge"],
		["cool_w", "west_corr", 0.5, "wide", 6.0], ["cool_e", "ne1", 0.5, "arch", 3.4],
		["west_corr", "cross", 0.5, "arch", 4.0], ["cross", "nook", 0.5, "arch", 2.4],
		["cross", "crawl", 0.5, "merge"], ["crawl", "depot_e", 0.5, "merge"],
		["depot_w", "depot_e", 0.5, "merge"], ["depot_e", "lane_w", 0.5, "wide", 8.0],
		["depot_e", "north_leg", 0.5, "wide", 7.0], ["north_leg", "corner", 0.5, "merge"], ["corner", "ramp_w", 0.5, "merge"], ["ramp_w", "ramp_e", 0.5, "merge"],
		["ramp_e", "E", 0.5, "wide", 11.6],
		# the AI core: exactly three entrances, west, east and the wide south one
		["cross", "core_w", 0.5, "arch", 3.2], ["core_e", "junction_e", 0.5, "arch", 3.2], ["core_mid", "south_hall", 0.5, "wide", 20.0],
		["core_w", "core_mid", 0.5, "merge"], ["core_mid", "core_e", 0.5, "merge"],
		["ne1", "ne2", 0.5, "merge"], ["ne2", "north_down", 0.5, "merge"], ["north_down", "junction_e", 0.5, "arch", 4.0],
		["junction_e", "run_b", 0.5, "arch", 3.4], ["stair_entry", "run_a", 0.5, "wide", 8.0],
		["run_a", "run_b", 0.5, "merge"], ["run_b", "run_c", 0.5, "merge"], ["run_c", "run_d", 0.5, "merge"],
		["run_d", "lane_e", 0.5, "merge"], ["lane_e", "lane_mid", 0.5, "merge"], ["lane_mid", "lane_w", 0.5, "merge"],
		["south_hall", "lane_mid", 0.5, "wide", 20.0],
		["security", "security_stub", 0.5, "merge"], ["security_stub", "lane_w", 0.5, "door", 1.8, "key_eidolon_security"],
		["cache", "cache_stub", 0.5, "merge"], ["cache_stub", "lane_w", 0.5, "door", 1.8, "key_eidolon_cache"],
		# the prototype room: keyed from the stair run (through its observation room) and the lane
		["ante", "run_b", 0.5, "door", 1.8, "key_eidolon_proto"], ["proto", "lane_e", {"at": 281.0}, "door", 1.8, "key_eidolon_proto"],
		["ante", "proto", {"at": 281.0}, "observe", 11.0], ["ante", "proto", {"at": 291.5}, "door"],
	]
	return {
		"title": "Eidolon Substructure", "map_title": "", "realism": "auto", "wall": "concrete_panel", "inner": "", "floor": "concrete_dark", "roof": "concrete", "ceiling": "concrete_dark",
		"tall": true, "no_roof": true, "metal_doors": true, "facade_leaks": false,
		"levels": [{"y": L.SUB, "h": 4.4, "win": [], "rooms": rooms, "doors": doors}],
	}
