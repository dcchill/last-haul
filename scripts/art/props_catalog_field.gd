@tool
class_name PropsCatalogField
extends RefCounted
## Catalog props for the outdoors and its factions: military, survivor camps, nature, vehicles.
## Same conventions as PropsCatalog. Vehicles run along X with their nose toward +X.

static func draw(kind: String, mk: MeshKit, cols: Array, info: Dictionary) -> bool:
	match kind:
		# ---------------------------------------------------------- military and security
		"guard_desk": _guard_desk(mk, cols, info)
		"metal_detector": _metal_detector(mk, cols, info)
		"weapon_rack": _weapon_rack(mk, cols, info)
		"ammo_pallet": _ammo_pallet(mk, cols, info)
		"field_radio": _field_radio(mk, cols, info)
		"searchlight": _searchlight(mk, cols, info)
		"razor_wire": _razor_wire(mk, cols, info)
		"ballistic_shield": _ballistic_shield(mk, cols, info)
		"military_locker": _military_locker(mk, cols, info)
		"surveillance_station": _surveillance_station(mk, cols, info)
		"alarm_beacon": _alarm_beacon(mk, cols, info)
		# ---------------------------------------------------------- survivor camps
		"scavenger_tent": _scavenger_tent(mk, cols, info)
		"makeshift_stove": _makeshift_stove(mk, cols, info)
		"scavenger_workbench": _scavenger_workbench(mk, cols, info)
		"rainwater_collector": _rainwater_collector(mk, cols, info)
		"drying_rack": _drying_rack(mk, cols, info)
		"bedroll": _bedroll(mk, cols, info)
		"watch_post": _watch_post(mk, cols, info)
		"scrap_storage": _scrap_storage(mk, cols, info)
		"notice_board": _notice_board(mk, cols, info)
		"improvised_heater": _improvised_heater(mk, cols, info)
		"supply_stash": _supply_stash(mk, cols, info)
		# ---------------------------------------------------------- nature
		"climbing_vines": _climbing_vines(mk, cols, info)
		"root_growth": _root_growth(mk, cols, info)
		"fallen_trunk": _fallen_trunk(mk, cols, info)
		"stump": _stump(mk, cols, info)
		"mud_mound": _mud_mound(mk, cols, info)
		"contaminated_vegetation": _contaminated_vegetation(mk, cols, info)
		"leaf_litter": _leaf_litter(mk, cols, info)
		"pavement_slab": _pavement_slab(mk, cols, info)
		"puddle_overlay": _puddle(mk, cols, info)
		# ---------------------------------------------------------- vehicles
		"hatchback": _hatchback(mk, cols, info)
		"pickup_truck": _pickup_truck(mk, cols, info)
		"military_truck": _military_truck(mk, cols, info)
		"motorcycle": _motorcycle(mk, cols, info)
		"bicycle": _bicycle(mk, cols, info)
		"fuel_tanker": _fuel_tanker(mk, cols, info)
		"vehicle_chassis": _vehicle_chassis(mk, cols, info)
		"utility_trailer": _utility_trailer(mk, cols, info)
		_:
			return false
	return true

static func _s(info: Dictionary, surface: String, pen: float) -> void:
	info.surface = surface
	info.pen = pen

## Olive steel ammunition can, also used by the loot catalog. `c` is the centre of its base.
static func _ammo_can(mk: MeshKit, c: Vector3, k := 1.0) -> void:
	mk.box("metal_olive", c + Vector3(0, 0.075, 0) * k, Vector3(0.3, 0.15, 0.16) * k, 0.004 * k)
	mk.box("metal_olive", c + Vector3(0, 0.163, 0) * k, Vector3(0.31, 0.026, 0.17) * k, 0.004 * k)
	mk.box("steel_dark", c + Vector3(0, 0.148, 0) * k, Vector3(0.305, 0.004, 0.165) * k)
	mk.box("steel", c + Vector3(0.14, 0.12, 0.0) * k, Vector3(0.035, 0.09, 0.09) * k, 0.003 * k)
	mk.box("steel_dark", c + Vector3(0, 0.181, 0) * k, Vector3(0.12, 0.012, 0.03) * k, 0.002 * k)
	mk.box("paint_white", c + Vector3(-0.04, 0.08, 0.081) * k, Vector3(0.14, 0.03, 0.002) * k)

# ------------------------------------------------------------------ military and security

static func _guard_desk(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	mk.box("metal_grey", Vector3(0, 0.55, 0.32), Vector3(2.0, 1.1, 0.06), 0.008)
	mk.box("wood_dark", Vector3(0, 1.12, 0.34), Vector3(2.08, 0.04, 0.26), 0.008)
	mk.box("metal_blue", Vector3(0, 0.3, 0.352), Vector3(1.9, 0.2, 0.006))
	mk.box("metal_grey", Vector3(-0.97, 0.38, -0.25), Vector3(0.06, 0.76, 1.1), 0.006)
	mk.box("metal_grey", Vector3(0.97, 0.38, 0.0), Vector3(0.06, 0.76, 0.6), 0.006)
	mk.box("wood", Vector3(0, 0.76, 0.02), Vector3(2.0, 0.04, 0.62), 0.006)
	mk.box("wood", Vector3(-0.68, 0.76, -0.5), Vector3(0.62, 0.04, 0.62), 0.006)
	for k in 3:
		mk.box("metal_grey", Vector3(-0.68, 0.62 - k * 0.2, -0.77), Vector3(0.52, 0.18, 0.02), 0.003)
		mk.box("steel", Vector3(-0.68, 0.64 - k * 0.2, -0.785), Vector3(0.14, 0.014, 0.014))
	for x in [-0.34, 0.2]:
		mk.box("polymer", Vector3(x, 1.02, -0.02), Vector3(0.42, 0.3, 0.05), 0.006, Vector3(0, 180, 0))
		mk.box("screen_off", Vector3(x, 1.02, -0.047), Vector3(0.37, 0.25, 0.004))
		mk.box("polymer", Vector3(x, 0.83, 0.0), Vector3(0.05, 0.1, 0.05))
		mk.box("polymer", Vector3(x, 0.785, 0.0), Vector3(0.2, 0.012, 0.14))
	mk.box("plastic_grey", Vector3(0.68, 0.815, -0.04), Vector3(0.2, 0.07, 0.2), 0.012)
	mk.tube("polymer", Vector3(0.6, 0.87, -0.1), Vector3(0.76, 0.87, -0.1), 0.02, 0.02, 6)
	mk.box("paper", Vector3(-0.68, 0.782, -0.42), Vector3(0.22, 0.004, 0.3), 0.0, Vector3(0, 14, 0))
	cols.append([Vector3(0, 0.57, 0.33), Vector3(2.08, 1.14, 0.2)])
	cols.append([Vector3(-0.97, 0.39, -0.25), Vector3(0.1, 0.78, 1.1)])
	cols.append([Vector3(0.97, 0.39, 0), Vector3(0.1, 0.78, 0.6)])
	cols.append([Vector3(0, 0.76, 0.02), Vector3(2.0, 0.05, 0.62)])
	cols.append([Vector3(-0.68, 0.39, -0.5), Vector3(0.62, 0.78, 0.62)])
	_s(info, "metal", 12.0)

static func _metal_detector(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	for s in [-1.0, 1.0]:
		var x: float = s * 0.47
		mk.box("plastic_grey", Vector3(x, 1.02, 0), Vector3(0.09, 1.98, 0.5), 0.02)
		mk.box("polymer", Vector3(x, 0.03, 0), Vector3(0.2, 0.06, 0.62), 0.012)
		mk.box("steel_dark", Vector3(x - s * 0.048, 1.02, 0), Vector3(0.006, 1.8, 0.38))
		for k in 6:
			mk.box("light_green" if k < 2 else "screen_off", Vector3(x - s * 0.052, 1.45 - k * 0.09, 0.2), Vector3(0.004, 0.05, 0.05))
	mk.box("plastic_grey", Vector3(0, 2.05, 0), Vector3(1.05, 0.14, 0.52), 0.02)
	mk.box("polymer", Vector3(0, 2.05, 0.263), Vector3(0.42, 0.09, 0.006), 0.002)
	mk.box("screen", Vector3(-0.08, 2.05, 0.267), Vector3(0.2, 0.05, 0.003))
	mk.cyl("light_red", Vector3(0.12, 2.05, 0.267), 0.016, 0.005, 7, Vector3.BACK)
	mk.cyl("light_green", Vector3(0.17, 2.05, 0.267), 0.016, 0.005, 7, Vector3.BACK)
	mk.box("rubber", Vector3(0, 0.006, 0), Vector3(0.86, 0.012, 0.62))
	mk.tube("polymer", Vector3(0.52, 0.04, -0.28), Vector3(0.8, 0.012, -0.42), 0.009, 0.009, 4)
	for s in [-1.0, 1.0]:
		cols.append([Vector3(s * 0.47, 1.0, 0), Vector3(0.12, 2.0, 0.54)])
	cols.append([Vector3(0, 2.05, 0), Vector3(1.05, 0.14, 0.52)])
	_s(info, "metal", 6.0)

static func _weapon_rack(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var m := "metal_olive"
	var w := 1.3
	mk.box(m, Vector3(0, 0.05, 0), Vector3(w, 0.1, 0.42), 0.008)
	mk.box("rubber", Vector3(0, 0.105, 0.05), Vector3(w - 0.08, 0.016, 0.18))
	for k in 7:
		mk.box("steel_dark", Vector3(-0.54 + k * 0.18, 0.118, 0.05), Vector3(0.012, 0.012, 0.2))
	for s in [-1.0, 1.0]:
		mk.box(m, Vector3(s * (w * 0.5 - 0.02), 0.72, -0.14), Vector3(0.05, 1.32, 0.05), 0.004)
		mk.box(m, Vector3(s * (w * 0.5 - 0.02), 0.45, -0.04), Vector3(0.03, 0.04, 0.42), 0.0, Vector3(52, 0, 0))
	mk.box(m, Vector3(0, 0.5, -0.15), Vector3(w, 0.05, 0.025))
	# Notched retaining bar: one padded slot per rifle.
	mk.box(m, Vector3(0, 1.28, -0.08), Vector3(w, 0.05, 0.18), 0.005)
	for k in 7:
		mk.box("polymer", Vector3(-0.54 + k * 0.18, 1.28, 0.0), Vector3(0.05, 0.056, 0.1))
	mk.tube("steel", Vector3(-w * 0.5, 1.32, 0.03), Vector3(w * 0.5, 1.32, 0.03), 0.008, 0.008, 5)
	mk.box("steel_dark", Vector3(w * 0.5 - 0.02, 1.3, 0.04), Vector3(0.05, 0.08, 0.03), 0.004)
	mk.box("brass", Vector3(w * 0.5 - 0.02, 1.24, 0.055), Vector3(0.045, 0.05, 0.02), 0.004)
	cols.append([Vector3(0, 0.06, 0), Vector3(w, 0.12, 0.42)])
	cols.append([Vector3(0, 0.7, -0.14), Vector3(w, 1.3, 0.08)])
	cols.append([Vector3(0, 1.28, -0.06), Vector3(w, 0.08, 0.22)])
	_s(info, "metal", 10.0)

static func _ammo_pallet(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	for k in 7:
		mk.box("wood", Vector3(-0.51 + k * 0.17, 0.125, 0), Vector3(0.13, 0.022, 1.0))
	for z in [-0.42, 0.0, 0.42]:
		mk.box("wood_dark", Vector3(0, 0.055, z), Vector3(1.2, 0.11, 0.09))
	for y in 4:
		for r in 3:
			for c in 3:
				var x := -0.36 + c * 0.36
				var z := -0.3 + r * 0.3
				if y == 3 and (c + r * 2) % 4 == 3:
					continue
				PropsCatalogField._ammo_can(mk, Vector3(x, 0.137 + y * 0.2, z), 1.08)
	for z in [-0.2, 0.2]:
		mk.box("steel_dark", Vector3(0, 0.56, z), Vector3(1.16, 0.86, 0.018))
	cols.append([Vector3(0, 0.56, 0), Vector3(1.2, 1.1, 1.0)])
	_s(info, "metal", 40.0)

static func _field_radio(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	mk.box("metal_olive", Vector3(0, 0.14, 0), Vector3(0.42, 0.28, 0.24), 0.012)
	mk.box("steel_dark", Vector3(0, 0.145, 0.122), Vector3(0.38, 0.24, 0.006))
	mk.box("screen_off", Vector3(-0.1, 0.21, 0.127), Vector3(0.14, 0.05, 0.004))
	for k in 3:
		mk.cyl("polymer", Vector3(-0.14 + k * 0.1, 0.1, 0.135), 0.03, 0.025, 8, Vector3.BACK)
		mk.box("paint_white", Vector3(-0.14 + k * 0.1, 0.118, 0.149), Vector3(0.004, 0.018, 0.002))
	for r in 3:
		for c in 3:
			mk.box("polymer", Vector3(0.09 + c * 0.04, 0.2 - r * 0.03, 0.127), Vector3(0.026, 0.016, 0.004))
	mk.cyl("brass", Vector3(0.14, 0.08, 0.13), 0.022, 0.02, 7, Vector3.BACK)
	mk.cyl("light_red", Vector3(0.05, 0.21, 0.127), 0.008, 0.004, 6, Vector3.BACK)
	for s in [-1.0, 1.0]:
		mk.box("steel_dark", Vector3(s * 0.2, 0.14, 0), Vector3(0.024, 0.3, 0.26), 0.004)
		mk.box("fabric_olive", Vector3(s * 0.12, 0.285, 0), Vector3(0.035, 0.012, 0.25))
	# Handset on a coiled cord, clipped to the right side.
	mk.box("polymer", Vector3(0.235, 0.15, 0.03), Vector3(0.04, 0.2, 0.05), 0.012)
	mk.box("polymer", Vector3(0.245, 0.25, 0.03), Vector3(0.06, 0.05, 0.07), 0.012)
	mk.box("polymer", Vector3(0.245, 0.06, 0.03), Vector3(0.06, 0.05, 0.07), 0.012)
	for k in 7:
		var a := k * 1.9
		var b := (k + 1) * 1.9
		mk.tube("polymer", Vector3(0.24 + cos(a) * 0.012, 0.04 - k * 0.004, 0.1 + k * 0.012 + sin(a) * 0.012), Vector3(0.24 + cos(b) * 0.012, 0.04 - (k + 1) * 0.004, 0.1 + (k + 1) * 0.012 + sin(b) * 0.012), 0.003, 0.003, 3)
	mk.cyl("steel", Vector3(-0.17, 0.295, -0.08), 0.018, 0.03, 6)
	mk.tube("polymer", Vector3(-0.17, 0.3, -0.08), Vector3(-0.2, 1.3, -0.14), 0.005, 0.002, 4)
	cols.append([Vector3(0, 0.15, 0), Vector3(0.5, 0.3, 0.28)])
	_s(info, "metal", 4.0)

static func _searchlight(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	mk.tube("steel_dark", Vector3(0, 0.0, 0), Vector3(0, 0.06, 0), 0.36, 0.3, 10)
	mk.tube("metal_olive", Vector3(0, 0.06, 0), Vector3(0, 0.46, 0), 0.11, 0.08, 10)
	mk.cyl("steel_dark", Vector3(0, 0.48, 0), 0.2, 0.04, 12)
	mk.box("metal_olive", Vector3(0, 0.51, 0), Vector3(0.68, 0.04, 0.14), 0.008)
	for s in [-1.0, 1.0]:
		mk.box("metal_olive", Vector3(s * 0.33, 0.76, 0), Vector3(0.04, 0.5, 0.12), 0.005)
		mk.cyl("steel_dark", Vector3(s * 0.33, 0.86, 0), 0.05, 0.08, 8, Vector3.RIGHT)
	mk.push_at(Vector3(0, 0.86, 0), Vector3(-18, 0, 0))
	mk.cyl("metal_olive", Vector3(0, 0, -0.04), 0.3, 0.46, 18, Vector3.BACK)
	PropsCatalog._dome(mk, "metal_olive", Vector3(0, 0, -0.27), 0.3, 0.14, Vector3.FORWARD, 18)
	mk.cyl("steel_dark", Vector3(0, 0, 0.2), 0.33, 0.05, 18, Vector3.BACK)
	mk.cyl("metal_white", Vector3(0, 0, 0.215), 0.28, 0.03, 18, Vector3.BACK)
	mk.cyl("light_warm", Vector3(0, 0, 0.23), 0.08, 0.02, 10, Vector3.BACK)
	mk.cyl("glass", Vector3(0, 0, 0.232), 0.285, 0.006, 18, Vector3.BACK)
	for k in 4:
		mk.box("steel_dark", Vector3(-0.21 + k * 0.14, 0, 0.238), Vector3(0.008, 0.52, 0.006))
	for k in 5:
		mk.cyl("steel_dark", Vector3(0, 0, -0.2 + k * 0.05), 0.305, 0.012, 18, Vector3.BACK)
	mk.tube("steel", Vector3(-0.1, 0.31, -0.1), Vector3(0.1, 0.31, -0.1), 0.012, 0.012, 5)
	for s in [-1.0, 1.0]:
		mk.tube("steel", Vector3(s * 0.1, 0.29, -0.1), Vector3(s * 0.1, 0.31, -0.1), 0.01, 0.01, 4)
	mk.pop()
	mk.tube("polymer", Vector3(0.1, 0.5, -0.05), Vector3(0.22, 0.05, -0.26), 0.012, 0.012, 5)
	cols.append([Vector3(0, 0.25, 0), Vector3(0.22, 0.5, 0.22)])
	cols.append([Vector3(0, 0.86, 0), Vector3(0.72, 0.68, 0.64)])
	_s(info, "metal", 8.0)

static func _razor_wire(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var l := 3.0
	var r := 0.46
	var turns := 12
	var per := 12
	var total := turns * per
	var cy := r + 0.02
	for i in total:
		var t0 := float(i) / total
		var t1 := float(i + 1) / total
		var a0 := TAU * turns * t0
		var a1 := TAU * turns * t1
		var wob := 0.025 * sin(t0 * 37.0)
		var p0 := Vector3(-l * 0.5 + l * t0, cy + sin(a0) * (r + wob), cos(a0) * (r + wob))
		var p1 := Vector3(-l * 0.5 + l * t1, cy + sin(a1) * (r + wob), cos(a1) * (r + wob))
		mk.tube("metal_galv", p0, p1, 0.005, 0.005, 3, false)
		if i % 2 == 0:
			var d := (p1 - p0).normalized()
			var out := Vector3(0, sin(a0), cos(a0))
			mk.poly("steel", [p0 - d * 0.018, p0 + d * 0.018, p0 + out * 0.03], d.cross(out))
			mk.poly("steel", [p0 - d * 0.018, p0 + d * 0.018, p0 - out * 0.03], out.cross(d))
	for x in [-1.42, 0.0, 1.42]:
		for s in [-1.0, 1.0]:
			mk.tube("steel_dark", Vector3(x, 0.0, s * 0.42), Vector3(x, 0.98, -s * 0.42), 0.018, 0.018, 5)
			mk.box("steel_dark", Vector3(x, 0.012, s * 0.42), Vector3(0.12, 0.024, 0.14))
		mk.box("rust", Vector3(x, 0.49, 0), Vector3(0.05, 0.05, 0.05))
	mk.tube("steel_dark", Vector3(-1.42, 0.49, 0), Vector3(1.42, 0.49, 0), 0.01, 0.01, 4)
	cols.append([Vector3(0, 0.5, 0), Vector3(l, 1.0, 0.98)])
	_s(info, "metal", 0.5)

static func _ballistic_shield(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	mk.push_at(Vector3(0, 0.0, 0.0), Vector3(-9, 0, 0))
	mk.extrude("metal_black", PackedVector2Array([
		Vector2(-0.27, 0.03), Vector2(0.27, 0.03), Vector2(0.3, 0.1), Vector2(0.3, 1.04), Vector2(0.21, 1.2),
		Vector2(-0.21, 1.2), Vector2(-0.3, 1.04), Vector2(-0.3, 0.1)]), 0.04)
	mk.box("steel_dark", Vector3(0, 1.0, 0.016), Vector3(0.34, 0.15, 0.024), 0.004)
	mk.box("glass_blue", Vector3(0, 1.0, 0.03), Vector3(0.28, 0.1, 0.006))
	mk.box("plastic_grey", Vector3(0, 0.5, 0.022), Vector3(0.42, 0.08, 0.003))
	for x in [-0.27, 0.27]:
		mk.box("rubber", Vector3(x, 0.58, 0.0), Vector3(0.04, 1.0, 0.05))
	mk.box("rubber", Vector3(0, 0.045, 0), Vector3(0.56, 0.05, 0.05))
	# Rear grip, forearm pad and the folding stand hinge.
	mk.box("steel_dark", Vector3(0, 0.6, -0.04), Vector3(0.05, 0.3, 0.04))
	mk.tube("polymer", Vector3(-0.08, 0.6, -0.1), Vector3(0.08, 0.6, -0.1), 0.018, 0.018, 6)
	for x in [-0.08, 0.08]:
		mk.tube("steel_dark", Vector3(x, 0.6, -0.02), Vector3(x, 0.6, -0.1), 0.01, 0.01, 4)
	mk.box("fabric_grey", Vector3(0, 0.82, -0.05), Vector3(0.2, 0.12, 0.05), 0.012)
	mk.pop()
	mk.tube("steel_dark", Vector3(-0.15, 0.62, -0.13), Vector3(-0.2, 0.0, -0.46), 0.012, 0.012, 5)
	mk.tube("steel_dark", Vector3(0.15, 0.62, -0.13), Vector3(0.2, 0.0, -0.46), 0.012, 0.012, 5)
	mk.tube("steel_dark", Vector3(-0.2, 0.012, -0.46), Vector3(0.2, 0.012, -0.46), 0.012, 0.012, 5)
	cols.append([Vector3(0, 0.6, 0.095), Vector3(0.6, 1.2, 0.06), Vector3(-9, 0, 0)])
	_s(info, "metal", 90.0)

static func _military_locker(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var w := 0.62
	var d := 0.56
	var h := 1.86
	var m := "metal_olive"
	mk.box(m, Vector3(0, h * 0.5 + 0.04, 0), Vector3(w, h, d), 0.008)
	mk.box("steel_dark", Vector3(0, 0.03, 0), Vector3(w + 0.03, 0.06, d + 0.03), 0.006)
	mk.box(m, Vector3(0, 0.98, d * 0.5 + 0.012), Vector3(w - 0.05, 1.76, 0.024), 0.004)
	for k in 5:
		mk.box("steel_dark", Vector3(0, 1.74 - k * 0.035, d * 0.5 + 0.026), Vector3(0.32, 0.012, 0.004))
		mk.box("steel_dark", Vector3(0, 0.3 - k * 0.035, d * 0.5 + 0.026), Vector3(0.32, 0.012, 0.004))
	for s in [-1.0, 1.0]:
		for t in [0.08, 1.88]:
			mk.box("steel_dark", Vector3(s * (w * 0.5 - 0.005), t, d * 0.5 - 0.005), Vector3(0.05, 0.1, 0.05), 0.006)
	for y in [0.36, 1.0, 1.62]:
		mk.cyl("steel", Vector3(-w * 0.5 + 0.01, y, d * 0.5 + 0.024), 0.014, 0.1, 6)
	mk.box("steel", Vector3(0.22, 1.05, d * 0.5 + 0.03), Vector3(0.09, 0.14, 0.012), 0.003)
	mk.box("steel", Vector3(0.22, 1.1, d * 0.5 + 0.042), Vector3(0.1, 0.02, 0.016))
	mk.box("brass", Vector3(0.22, 1.0, d * 0.5 + 0.05), Vector3(0.06, 0.055, 0.024), 0.004)
	mk.tube("steel", Vector3(0.22, 1.03, d * 0.5 + 0.05), Vector3(0.22, 1.08, d * 0.5 + 0.05), 0.01, 0.01, 5)
	mk.box("paint_white", Vector3(-0.08, 1.38, d * 0.5 + 0.026), Vector3(0.28, 0.08, 0.002))
	mk.box("rust", Vector3(-0.12, 0.12, d * 0.5 + 0.026), Vector3(0.28, 0.05, 0.002))
	cols.append([Vector3(0, 0.95, 0), Vector3(w + 0.03, 1.9, d + 0.06)])
	_s(info, "metal", 16.0)

static func _surveillance_station(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var w := 1.8
	mk.box("metal_grey", Vector3(0, 0.37, -0.02), Vector3(w, 0.74, 0.7), 0.008)
	mk.box("wood_dark", Vector3(0, 0.76, 0.03), Vector3(w + 0.06, 0.04, 0.82), 0.008)
	for s in [-1.0, 1.0]:
		mk.box("steel_dark", Vector3(s * 0.54, 0.36, 0.336), Vector3(0.6, 0.62, 0.008))
		for k in 5:
			mk.box("metal_grey", Vector3(s * 0.54, 0.16 + k * 0.1, 0.342), Vector3(0.54, 0.05, 0.004))
	mk.box("steel_dark", Vector3(0, 1.17, -0.27), Vector3(w - 0.06, 0.8, 0.08), 0.008)
	for s in [-1.0, 1.0]:
		mk.box("steel_dark", Vector3(s * (w * 0.5 - 0.06), 0.98, -0.27), Vector3(0.06, 0.42, 0.06))
	for r in 2:
		for c in 3:
			var x := -0.56 + c * 0.56
			var y := 1.37 - r * 0.39
			mk.box("polymer", Vector3(x, y, -0.22), Vector3(0.53, 0.36, 0.05), 0.008)
			var on := (c + r) % 3 != 2
			mk.box("screen" if on else "screen_off", Vector3(x, y, -0.193), Vector3(0.47, 0.3, 0.004))
			if on:
				mk.box("screen_off", Vector3(x + 0.08, y - 0.06, -0.19), Vector3(0.18, 0.1, 0.002))
			mk.cyl("light_green" if on else "light_red", Vector3(x + 0.22, y - 0.165, -0.195), 0.005, 0.004, 5, Vector3.BACK)
	mk.box("polymer", Vector3(-0.1, 0.795, 0.14), Vector3(0.5, 0.03, 0.18), 0.006, Vector3(5, 0, 0))
	for c in 12:
		for r in 3:
			mk.box("plastic_grey", Vector3(-0.31 + c * 0.038, 0.815 - r * 0.003, 0.09 + r * 0.045), Vector3(0.03, 0.008, 0.035), 0.002)
	mk.box("polymer", Vector3(0.4, 0.805, 0.12), Vector3(0.3, 0.05, 0.22), 0.012)
	mk.tube("steel", Vector3(0.4, 0.83, 0.12), Vector3(0.42, 0.92, 0.12), 0.012, 0.016, 6)
	mk.sphere("polymer", Vector3(0.42, 0.93, 0.12), Vector3(0.026, 0.026, 0.026))
	mk.cyl("plastic_white", Vector3(-0.66, 0.84, 0.18), 0.04, 0.12, 8)
	cols.append([Vector3(0, 0.39, 0.02), Vector3(w + 0.06, 0.78, 0.82)])
	cols.append([Vector3(0, 1.17, -0.25), Vector3(w, 0.8, 0.14)])
	_s(info, "metal", 14.0)

static func _alarm_beacon(mk: MeshKit, _cols: Array, info: Dictionary) -> void:
	mk.box("metal_grey", Vector3(0, 0.16, 0.012), Vector3(0.16, 0.32, 0.024), 0.004)
	for y in [0.03, 0.29]:
		mk.cyl("steel", Vector3(0, y, 0.026), 0.008, 0.006, 6, Vector3.BACK)
	mk.box("steel_dark", Vector3(0, 0.23, 0.06), Vector3(0.05, 0.05, 0.08), 0.005)
	mk.cyl("metal_grey", Vector3(0, 0.255, 0.1), 0.055, 0.02, 10)
	mk.tube("light_red", Vector3(0, 0.265, 0.1), Vector3(0, 0.31, 0.1), 0.05, 0.05, 10)
	PropsCatalog._dome(mk, "light_red", Vector3(0, 0.31, 0.1), 0.05, 0.04, Vector3.UP, 10)
	for k in 4:
		var a := k * PI / 4.0
		mk.box("steel_dark", Vector3(0, 0.3, 0.1), Vector3(0.11, 0.08, 0.004), 0.0, Vector3(0, rad_to_deg(a), 0))
	mk.cyl("plastic_grey", Vector3(0, 0.11, 0.06), 0.07, 0.07, 12, Vector3.BACK)
	mk.tube("metal_grey", Vector3(0, 0.11, 0.09), Vector3(0, 0.11, 0.15), 0.05, 0.085, 12, false)
	mk.cyl("steel_dark", Vector3(0, 0.11, 0.1), 0.04, 0.02, 8, Vector3.BACK)
	info.shadow = false
	_s(info, "metal", 1.0)

# ------------------------------------------------------------------ survivor camps

static func _scavenger_tent(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var hw := 1.15
	var h := 1.5
	var l := 2.5
	mk.extrude("canvas", PackedVector2Array([Vector2(-hw, 0.02), Vector2(hw, 0.02), Vector2(0.05, h), Vector2(-0.05, h)]), l)
	var slope := Vector3(h, hw, 0).normalized()
	# Mismatched panels and stitched repairs lying on the roof.
	var pr := Vector3(hw * 0.55, h * 0.45, 0) + slope * 0.006
	mk.push_at(pr, Vector3(0, 0, -rad_to_deg(atan2(h, hw))))
	mk.box("tarp", Vector3(0, 0, -0.5), Vector3(0.7, 0.006, 0.9))
	mk.box("fabric_olive", Vector3(0.1, 0.002, 0.62), Vector3(0.48, 0.006, 0.5))
	for k in 5:
		mk.box("polymer", Vector3(-0.2 + k * 0.1, 0.008, 0.37), Vector3(0.012, 0.004, 0.05))
	mk.pop()
	var pl := Vector3(-hw * 0.5, h * 0.5, 0) + Vector3(-h, hw, 0).normalized() * 0.006
	mk.push_at(pl, Vector3(0, 0, rad_to_deg(atan2(h, hw))))
	mk.box("tarp_olive", Vector3(0.05, 0, 0.2), Vector3(0.9, 0.006, 1.2))
	mk.box("fabric_tan", Vector3(-0.1, 0.002, -0.76), Vector3(0.5, 0.006, 0.46))
	mk.pop()
	# Doorway with one flap tied back.
	var z := l * 0.5 + 0.004
	mk.poly("polymer", [Vector3(-0.55, 0.02, z), Vector3(0.55, 0.02, z), Vector3(0, 1.3, z)], Vector3.BACK)
	mk.poly("canvas", [Vector3(0.0, 1.3, z + 0.004), Vector3(0.55, 0.02, z + 0.004), Vector3(0.82, 0.02, z + 0.004)], Vector3.BACK)
	mk.poly("fabric_tan", [Vector3(-0.0, 1.3, z + 0.006), Vector3(-0.62, 0.02, z + 0.006), Vector3(-0.32, 0.02, z + 0.006)], Vector3.BACK)
	mk.tube("wood_dark", Vector3(0, 0, l * 0.5 + 0.03), Vector3(0, h + 0.06, l * 0.5 + 0.03), 0.018, 0.016, 5)
	mk.tube("wood_dark", Vector3(0, 0, -l * 0.5 - 0.03), Vector3(0, h + 0.06, -l * 0.5 - 0.03), 0.018, 0.016, 5)
	mk.tube("wood_dark", Vector3(0, h + 0.03, -l * 0.5 - 0.03), Vector3(0, h + 0.03, l * 0.5 + 0.03), 0.016, 0.016, 5)
	for s in [-1.0, 1.0]:
		for e in [-1.0, 0.0, 1.0]:
			var ez: float = e * (l * 0.5 - 0.05)
			var peg := Vector3(s * (hw + 0.5), 0.05, ez + e * 0.18)
			mk.tube("fabric_tan", Vector3(s * hw * 0.62, h * 0.42, ez), peg, 0.005, 0.005, 3)
			mk.tube("wood", peg + Vector3(0, -0.05, 0), peg + Vector3(s * 0.03, 0.05, 0), 0.016, 0.012, 4)
	for e in [-1.0, 1.0]:
		var peg := Vector3(0, 0.05, e * (l * 0.5 + 0.6))
		mk.tube("fabric_tan", Vector3(0, h + 0.05, e * (l * 0.5 + 0.03)), peg, 0.005, 0.005, 3)
		mk.tube("wood", peg + Vector3(0, -0.05, 0), peg + Vector3(0, 0.05, e * 0.03), 0.016, 0.012, 4)
	cols.append([Vector3(0, 0.36, 0), Vector3(hw * 1.75, 0.72, l)])
	cols.append([Vector3(0, 1.02, 0), Vector3(hw * 0.8, 0.62, l)])
	_s(info, "wood", 0.5)

static func _makeshift_stove(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var c := Vector3(0, 0.52, 0)
	var r := 0.27
	mk.cyl("rust", c, r, 0.8, 14, Vector3.RIGHT)
	for x in [-0.4, 0.4]:
		mk.cyl("steel_dark", c + Vector3(x, 0, 0), r + 0.012, 0.025, 14, Vector3.RIGHT)
	for x in [-0.14, 0.14]:
		mk.cyl("steel_dark", c + Vector3(x, 0, 0), r + 0.006, 0.014, 14, Vector3.RIGHT)
	for x in [-0.3, 0.3]:
		for s in [-1.0, 1.0]:
			mk.box("steel_dark", Vector3(x, 0.14, s * 0.2), Vector3(0.04, 0.3, 0.04), 0.0, Vector3(s * -14, 0, 0))
		mk.box("steel_dark", Vector3(x, 0.26, 0), Vector3(0.035, 0.035, 0.42))
	mk.box("steel_dark", Vector3(0, 0.1, 0), Vector3(0.62, 0.025, 0.035))
	# Door cut into the drum, on welded hinges, with a glow behind it.
	mk.box("fire", Vector3(0.0, 0.47, r - 0.008), Vector3(0.32, 0.14, 0.02))
	mk.box("steel_dark", Vector3(-0.12, 0.47, r + 0.012), Vector3(0.22, 0.22, 0.014), 0.003)
	mk.box("steel", Vector3(-0.04, 0.47, r + 0.026), Vector3(0.022, 0.09, 0.016), 0.003)
	for y in [0.4, 0.54]:
		mk.cyl("steel", Vector3(-0.235, y, r + 0.012), 0.009, 0.05, 5)
	# Flat cooking top made from welded rebar.
	mk.box("steel_dark", Vector3(-0.08, 0.81, 0), Vector3(0.6, 0.02, 0.38))
	for k in 9:
		mk.box("rust", Vector3(-0.32 + k * 0.06, 0.83, 0), Vector3(0.016, 0.02, 0.36))
	mk.cyl("metal_grey", Vector3(-0.18, 0.92, 0.02), 0.09, 0.16, 10)
	mk.tube("steel", Vector3(-0.1, 0.96, 0.02), Vector3(-0.0, 0.98, 0.08), 0.007, 0.007, 4)
	# Chimney with a bend and a rain cap.
	mk.tube("steel_dark", Vector3(0.3, 0.72, 0), Vector3(0.3, 1.5, 0), 0.06, 0.06, 8)
	mk.cyl("rust", Vector3(0.3, 1.12, 0), 0.066, 0.03, 8)
	mk.tube("steel", Vector3(0.3, 1.55, 0), Vector3(0.3, 1.63, 0), 0.12, 0.02, 8)
	for a in [0.0, 2.1, 4.2]:
		mk.tube("steel_dark", Vector3(0.3 + cos(a) * 0.055, 1.5, sin(a) * 0.055), Vector3(0.3 + cos(a) * 0.07, 1.56, sin(a) * 0.07), 0.004, 0.004, 3)
	cols.append([Vector3(0, 0.45, 0), Vector3(0.84, 0.9, 0.58)])
	cols.append([Vector3(0.3, 1.2, 0), Vector3(0.13, 0.7, 0.13)])
	_s(info, "metal", 8.0)

static func _scavenger_workbench(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	# Top is a salvaged door laid across two oil drums.
	for x in [-0.72, 0.72]:
		mk.cyl("rust" if x < 0 else "metal_blue", Vector3(x, 0.38, 0), 0.26, 0.76, 12)
		for y in [0.2, 0.52]:
			mk.cyl("steel_dark", Vector3(x, y, 0), 0.268, 0.02, 12)
		mk.cyl("steel_dark", Vector3(x, 0.76, 0), 0.25, 0.01, 12)
	mk.box("siding_green", Vector3(0, 0.8, 0), Vector3(2.04, 0.05, 0.84), 0.004)
	for s in [-1.0, 1.0]:
		mk.box("plaster_green", Vector3(s * 0.48, 0.828, 0), Vector3(0.82, 0.008, 0.62))
	mk.cyl("brass", Vector3(0.0, 0.83, 0.36), 0.03, 0.014, 8)
	mk.box("wood_dark", Vector3(0, 0.745, 0), Vector3(1.0, 0.06, 0.08))
	# Pegboard with tools on a scrap frame.
	for x in [-0.98, 0.98]:
		mk.box("wood", Vector3(x, 1.2, -0.39), Vector3(0.06, 0.82, 0.05))
	mk.box("plywood", Vector3(0, 1.3, -0.4), Vector3(2.0, 0.62, 0.016))
	mk.box("rust", Vector3(0.6, 1.2, -0.388), Vector3(0.6, 0.3, 0.004), 0.0, Vector3(0, 0, 3))
	mk.box("steel", Vector3(-0.68, 1.35, -0.38), Vector3(0.03, 0.34, 0.012))
	mk.box("wood", Vector3(-0.68, 1.2, -0.38), Vector3(0.05, 0.14, 0.02))
	mk.box("steel_dark", Vector3(-0.4, 1.42, -0.38), Vector3(0.05, 0.05, 0.02))
	mk.box("wood", Vector3(-0.4, 1.28, -0.38), Vector3(0.024, 0.22, 0.016))
	mk.box("metal_red", Vector3(-0.1, 1.38, -0.38), Vector3(0.28, 0.1, 0.02), 0.003)
	mk.box("polymer", Vector3(-0.2, 1.3, -0.38), Vector3(0.05, 0.1, 0.02))
	PropsCatalog._ring(mk, "polymer", Vector3(0.28, 1.34, -0.375), 0.12, 0.014, 12)
	# Vise, oil can and salvaged parts on the top.
	mk.box("metal_blue", Vector3(-0.72, 0.87, 0.26), Vector3(0.16, 0.08, 0.16), 0.006)
	mk.box("metal_blue", Vector3(-0.72, 0.93, 0.18), Vector3(0.18, 0.08, 0.06), 0.006)
	mk.box("metal_blue", Vector3(-0.72, 0.93, 0.32), Vector3(0.18, 0.08, 0.06), 0.006)
	mk.tube("steel", Vector3(-0.72, 0.92, 0.3), Vector3(-0.72, 0.92, 0.5), 0.012, 0.012, 5)
	mk.tube("steel", Vector3(-0.8, 0.92, 0.5), Vector3(-0.64, 0.92, 0.5), 0.007, 0.007, 4)
	mk.cyl("metal_red", Vector3(0.1, 0.9, 0.1), 0.05, 0.11, 8)
	mk.tube("metal_red", Vector3(0.1, 0.95, 0.1), Vector3(0.17, 1.03, 0.1), 0.02, 0.004, 5)
	mk.box("polymer", Vector3(0.54, 0.875, 0.08), Vector3(0.22, 0.09, 0.15), 0.008)
	mk.cyl("steel", Vector3(0.46, 0.93, 0.08), 0.012, 0.02, 6)
	mk.cyl("steel", Vector3(0.62, 0.93, 0.08), 0.012, 0.02, 6)
	cols.append([Vector3(0, 0.42, 0), Vector3(2.04, 0.84, 0.84)])
	cols.append([Vector3(0, 1.3, -0.4), Vector3(2.04, 0.62, 0.05)])
	_s(info, "wood", 10.0)

static func _rainwater_collector(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var hw := 0.42
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			mk.box("wood", Vector3(sx * hw, 0.84, sz * hw), Vector3(0.07, 1.68, 0.07))
	for y in [0.3, 1.66]:
		for s in [-1.0, 1.0]:
			mk.box("wood_dark", Vector3(0, y, s * hw), Vector3(hw * 2.0 + 0.1, 0.06, 0.04))
			mk.box("wood_dark", Vector3(s * hw, y, 0), Vector3(0.04, 0.06, hw * 2.0 + 0.1))
	for k in 5:
		mk.box("plywood", Vector3(-0.3 + k * 0.15, 0.335, 0), Vector3(0.13, 0.024, hw * 2.0))
	mk.tube("wood_dark", Vector3(-hw, 0.05, hw), Vector3(hw, 0.3, hw), 0.016, 0.016, 4)
	mk.tube("wood_dark", Vector3(hw, 0.05, -hw), Vector3(-hw, 0.3, -hw), 0.016, 0.016, 4)
	mk.cyl("plastic_blue", Vector3(0, 0.78, 0), 0.29, 0.86, 14)
	for y in [0.62, 0.94]:
		mk.cyl("plastic_blue", Vector3(0, y, 0), 0.303, 0.035, 14)
	mk.cyl("plastic_grey", Vector3(0, 1.21, 0), 0.3, 0.02, 14)
	# Spigot.
	mk.tube("brass", Vector3(0, 0.46, 0.28), Vector3(0, 0.46, 0.4), 0.016, 0.016, 6)
	mk.tube("brass", Vector3(0, 0.46, 0.4), Vector3(0, 0.41, 0.42), 0.014, 0.012, 5)
	mk.box("metal_red", Vector3(0, 0.5, 0.37), Vector3(0.06, 0.012, 0.02))
	# Tarp funnel strung inside the top of the frame, emptying into the barrel.
	var top := 1.7
	var low := 1.26
	var corners := [Vector3(-hw, top, -hw), Vector3(hw, top, -hw), Vector3(hw, top, hw), Vector3(-hw, top, hw)]
	for i in 4:
		var a: Vector3 = corners[i]
		var b: Vector3 = corners[(i + 1) % 4]
		var pa := Vector3(a.x * 0.3, low, a.z * 0.3)
		var pb := Vector3(b.x * 0.3, low, b.z * 0.3)
		var mid := (a + b) * 0.5
		var inward := (Vector3(0, top + 0.5, 0) - mid).normalized()
		mk.quad("tarp", a, b, pb, pa, inward)
		mk.quad("tarp_olive", a + Vector3(0, -0.006, 0), b + Vector3(0, -0.006, 0), pb + Vector3(0, -0.006, 0), pa + Vector3(0, -0.006, 0), -inward)
		mk.tube("fabric_tan", a, a + Vector3(0, 0.04, 0), 0.012, 0.012, 4)
	mk.cyl("polymer", Vector3(0, low - 0.012, 0), 0.13, 0.01, 8)
	cols.append([Vector3(0, 0.84, 0), Vector3(hw * 2.0 + 0.08, 1.68, hw * 2.0 + 0.08)])
	_s(info, "wood", 3.0)

static func _drying_rack(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var l := 2.0
	var top := 1.5
	for s in [-1.0, 1.0]:
		var x: float = s * l * 0.5
		mk.tube("wood", Vector3(x, 0, 0.5), Vector3(x + s * 0.02, top + 0.08, -0.05), 0.024, 0.02, 5)
		mk.tube("wood", Vector3(x, 0, -0.5), Vector3(x + s * 0.02, top + 0.08, 0.05), 0.024, 0.02, 5)
		mk.tube("wood_dark", Vector3(x, 0.55, 0.32), Vector3(x, 0.55, -0.32), 0.012, 0.012, 4)
		mk.cyl("fabric_tan", Vector3(x + s * 0.015, top, 0), 0.04, 0.04, 6, Vector3.RIGHT)
	mk.tube("wood_dark", Vector3(-l * 0.5 - 0.06, top, 0), Vector3(l * 0.5 + 0.06, top, 0), 0.022, 0.02, 6)
	for z in [0.3, -0.3]:
		mk.tube("wood", Vector3(-l * 0.5, 0.82, z), Vector3(l * 0.5, 0.82, z), 0.014, 0.014, 5)
	# Cloth hanging from the ridge pole and the lower rails.
	var cloths := [[-0.62, 0.42, 0.72, "fabric_blue"], [-0.12, 0.34, 0.54, "fabric_red"], [0.38, 0.5, 0.88, "canvas"]]
	for c in cloths:
		var x: float = c[0]
		var w: float = c[1]
		var h: float = c[2]
		mk.poly(c[3], [Vector3(x - w * 0.5, top, 0.012), Vector3(x + w * 0.5, top, 0.012), Vector3(x + w * 0.46, top - h, 0.03), Vector3(x + 0.04, top - h * 1.08, 0.04), Vector3(x - w * 0.5, top - h * 0.96, 0.03)], Vector3.BACK)
		mk.poly(c[3], [Vector3(x - w * 0.5, top, -0.012), Vector3(x + w * 0.5, top, -0.012), Vector3(x + w * 0.46, top - h, -0.03), Vector3(x + 0.04, top - h * 1.08, -0.04), Vector3(x - w * 0.5, top - h * 0.96, -0.03)], Vector3.FORWARD)
		for k in 2:
			mk.box("wood_dark", Vector3(x - w * 0.3 + k * w * 0.6, top + 0.02, 0), Vector3(0.016, 0.07, 0.05))
	for k in 3:
		mk.box("fabric_grey", Vector3(-0.5 + k * 0.48, 0.66, 0.3), Vector3(0.28, 0.32, 0.012))
	cols.append([Vector3(0, 0.78, 0), Vector3(l + 0.1, 1.56, 0.12)])
	_s(info, "wood", 0.5)

static func _bedroll(mk: MeshKit, _cols: Array, info: Dictionary) -> void:
	var c := Vector3(0, 0.15, 0)
	mk.cyl("fabric_olive", c, 0.15, 0.82, 12, Vector3.RIGHT)
	mk.cyl("canvas", c + Vector3(0.412, 0, 0), 0.128, 0.006, 12, Vector3.RIGHT)
	mk.cyl("fabric_grey", c - Vector3(0.412, 0, 0), 0.128, 0.006, 12, Vector3.RIGHT)
	for s in [-1.0, 1.0]:
		var e := c + Vector3(s * 0.415, 0, 0)
		var n := 16
		for k in n:
			var a0 := k * 0.72
			var a1 := (k + 1) * 0.72
			var r0 := 0.015 + k * 0.0068
			var r1 := 0.015 + (k + 1) * 0.0068
			mk.tube("fabric_tan", e + Vector3(0, sin(a0) * r0, cos(a0) * r0), e + Vector3(0, sin(a1) * r1, cos(a1) * r1), 0.003, 0.003, 3)
		mk.cyl("leather", c + Vector3(s * 0.22, 0, 0), 0.156, 0.04, 12, Vector3.RIGHT)
		mk.box("brass", c + Vector3(s * 0.22, 0.02, 0.152), Vector3(0.05, 0.035, 0.012), 0.002)
	mk.tube("leather", c + Vector3(-0.22, 0.156, 0), c + Vector3(-0.05, 0.22, 0.04), 0.008, 0.008, 4)
	mk.tube("leather", c + Vector3(0.22, 0.156, 0), c + Vector3(0.05, 0.22, 0.04), 0.008, 0.008, 4)
	mk.tube("leather", c + Vector3(-0.05, 0.22, 0.04), c + Vector3(0.05, 0.22, 0.04), 0.008, 0.008, 4)
	info.shadow = true
	_s(info, "wood", 0.5)

static func _watch_post(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var hw := 0.95
	var deck := 2.1
	var top := 3.15
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			mk.tube("wood_dark", Vector3(sx * (hw + 0.14), 0, sz * (hw + 0.14)), Vector3(sx * hw, top, sz * hw), 0.07, 0.055, 6)
			mk.box("concrete_dark", Vector3(sx * (hw + 0.14), 0.05, sz * (hw + 0.14)), Vector3(0.3, 0.1, 0.3), 0.01)
	for s in [-1.0, 1.0]:
		mk.tube("wood", Vector3(-hw - 0.12, 0.2, s * (hw + 0.12)), Vector3(hw + 0.04, deck - 0.1, s * (hw + 0.03)), 0.028, 0.028, 5)
		mk.tube("wood", Vector3(hw + 0.12, 0.2, s * (hw + 0.12)), Vector3(-hw - 0.04, deck - 0.1, s * (hw + 0.03)), 0.028, 0.028, 5)
		mk.tube("wood", Vector3(s * (hw + 0.12), 0.2, -hw - 0.12), Vector3(s * (hw + 0.03), deck - 0.1, hw + 0.04), 0.028, 0.028, 5)
		mk.tube("wood", Vector3(s * (hw + 0.12), 0.2, hw + 0.12), Vector3(s * (hw + 0.03), deck - 0.1, -hw - 0.04), 0.028, 0.028, 5)
		mk.box("wood_dark", Vector3(0, deck - 0.06, s * hw), Vector3(hw * 2.2, 0.12, 0.1))
		mk.box("wood_dark", Vector3(s * hw, deck - 0.06, 0), Vector3(0.1, 0.12, hw * 2.2))
	for k in 12:
		mk.box("plywood" if k % 3 == 0 else "wood", Vector3(-hw + 0.08 + k * 0.16, deck + 0.015, 0), Vector3(0.15, 0.03, hw * 2.2))
	# Waist-high walls from whatever was on hand, leaving an opening at the ladder.
	mk.box("metal_galv", Vector3(0, deck + 0.52, -hw - 0.02), Vector3(hw * 2.0, 0.96, 0.012))
	for k in 6:
		mk.box("steel_dark", Vector3(-hw + 0.16 + k * 0.33, deck + 0.52, -hw - 0.03), Vector3(0.02, 0.96, 0.006))
	mk.box("rust", Vector3(-hw - 0.02, deck + 0.52, 0), Vector3(0.012, 0.96, hw * 2.0))
	mk.box("metal_blue", Vector3(hw + 0.02, deck + 0.52, -0.1), Vector3(0.012, 0.96, hw * 1.7))
	mk.box("plywood", Vector3(-0.42, deck + 0.52, hw + 0.02), Vector3(hw * 1.1, 0.96, 0.02))
	mk.box("wood_dark", Vector3(0, deck + 1.0, hw), Vector3(hw * 2.05, 0.05, 0.06))
	# Corrugated roof, sloped toward the back.
	mk.push_at(Vector3(0, top + 0.08, 0), Vector3(7, 0, 0))
	for k in 16:
		mk.box("metal_galv" if k % 2 == 0 else "metal_grey", Vector3(-hw - 0.2 + k * 0.158, 0.012 * (k % 2), 0), Vector3(0.16, 0.02, hw * 2.5))
	mk.box("wood_dark", Vector3(0, -0.06, hw * 0.8), Vector3(hw * 2.4, 0.08, 0.08))
	mk.box("wood_dark", Vector3(0, -0.06, -hw * 0.8), Vector3(hw * 2.4, 0.08, 0.08))
	mk.pop()
	# Ladder up to the opening in the front wall.
	var lx := 0.56
	for s in [-1.0, 1.0]:
		mk.tube("wood", Vector3(lx + s * 0.22, 0, hw + 0.72), Vector3(lx + s * 0.22, deck + 0.55, hw + 0.04), 0.03, 0.03, 5)
	for k in 9:
		var t := (k + 1) / 10.0
		var p := Vector3(lx, (deck + 0.55) * t, lerpf(hw + 0.72, hw + 0.04, t))
		mk.tube("wood_dark", p - Vector3(0.22, 0, 0), p + Vector3(0.22, 0, 0), 0.02, 0.02, 4)
	cols.append([Vector3(0, deck, 0), Vector3(hw * 2.2, 0.12, hw * 2.2)])
	cols.append([Vector3(0, deck + 0.52, -hw - 0.02), Vector3(hw * 2.0, 0.96, 0.05)])
	cols.append([Vector3(-hw - 0.02, deck + 0.52, 0), Vector3(0.05, 0.96, hw * 2.0)])
	cols.append([Vector3(hw + 0.02, deck + 0.52, -0.1), Vector3(0.05, 0.96, hw * 1.7)])
	cols.append([Vector3(-0.42, deck + 0.52, hw + 0.02), Vector3(hw * 1.1, 0.96, 0.05)])
	cols.append([Vector3(0, top + 0.08, 0), Vector3(hw * 2.5, 0.06, hw * 2.5), Vector3(7, 0, 0)])
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			cols.append([Vector3(sx * (hw + 0.07), deck * 0.5, sz * (hw + 0.07)), Vector3(0.16, deck, 0.16)])
	_s(info, "wood", 8.0)

static func _scrap_storage(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var crates := [[Vector3(-0.42, 0, 0.0), "plastic_blue", 5.0], [Vector3(0.22, 0, -0.04), "plastic_grey", -7.0], [Vector3(-0.28, 0.32, -0.02), "plastic_red", -3.0]]
	for c in crates:
		var p: Vector3 = c[0]
		mk.push_at(p, Vector3(0, c[2], 0))
		mk.box(c[1], Vector3(0, 0.03, 0), Vector3(0.56, 0.05, 0.42))
		for s in [-1.0, 1.0]:
			mk.box(c[1], Vector3(s * 0.27, 0.17, 0), Vector3(0.022, 0.3, 0.42))
			mk.box(c[1], Vector3(0, 0.17, s * 0.2), Vector3(0.56, 0.3, 0.022))
			mk.box("polymer", Vector3(0, 0.22, s * 0.212), Vector3(0.14, 0.04, 0.004))
		for k in 3:
			mk.box("steel_dark", Vector3(-0.16 + k * 0.16, 0.13, 0.212), Vector3(0.06, 0.1, 0.003))
		mk.box("rust", Vector3(-0.1, 0.25, -0.03), Vector3(0.22, 0.09, 0.2), 0.008, Vector3(14, 22, -8))
		mk.box("metal_grey", Vector3(0.12, 0.26, 0.04), Vector3(0.18, 0.05, 0.14), 0.006, Vector3(-18, -14, 12))
		mk.cyl("steel", Vector3(0.05, 0.28, -0.1), 0.05, 0.05, 8, Vector3(0.4, 1, 0.2))
		mk.pop()
	# Car battery, cable coil and pipes stacked beside the crates.
	mk.box("polymer", Vector3(0.78, 0.11, 0.18), Vector3(0.28, 0.22, 0.18), 0.008)
	mk.box("plastic_grey", Vector3(0.78, 0.225, 0.18), Vector3(0.29, 0.014, 0.19))
	mk.cyl("medical_red", Vector3(0.68, 0.245, 0.14), 0.016, 0.03, 6)
	mk.cyl("steel", Vector3(0.88, 0.245, 0.14), 0.016, 0.03, 6)
	for k in 3:
		PropsCatalog._ring_y(mk, "plastic_red" if k == 1 else "polymer", 0.03 + k * 0.03, 0.15 - k * 0.006, 0.016, 12)
	for k in 4:
		var y := 0.04 + (0.08 if k == 3 else 0.0)
		var z := -0.5 - k * 0.0 + (k if k < 3 else 1) * -0.08
		mk.cyl("metal_grey" if k % 2 == 0 else "rust", Vector3(0.28, y, z), 0.04, 1.5, 8, Vector3.RIGHT)
		mk.cyl("polymer", Vector3(1.031, y, z), 0.025, 0.002, 8, Vector3.RIGHT)
	cols.append([Vector3(-0.1, 0.32, -0.02), Vector3(1.2, 0.64, 0.5)])
	cols.append([Vector3(0.78, 0.13, 0.18), Vector3(0.3, 0.26, 0.2)])
	cols.append([Vector3(0.28, 0.08, -0.58), Vector3(1.5, 0.16, 0.34)])
	_s(info, "metal", 8.0)

static func _notice_board(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var w := 1.6
	for s in [-1.0, 1.0]:
		mk.box("wood_dark", Vector3(s * (w * 0.5 + 0.05), 0.92, 0), Vector3(0.1, 1.84, 0.1), 0.012)
		mk.tube("wood", Vector3(s * (w * 0.5 + 0.05), 0.0, 0.34), Vector3(s * (w * 0.5 + 0.05), 0.46, 0.03), 0.024, 0.024, 5)
		mk.tube("wood", Vector3(s * (w * 0.5 + 0.05), 0.0, -0.34), Vector3(s * (w * 0.5 + 0.05), 0.46, -0.03), 0.024, 0.024, 5)
	for k in 6:
		mk.box("wood" if k % 2 == 0 else "plywood", Vector3(0, 0.72 + k * 0.16, 0), Vector3(w, 0.15, 0.03), 0.002)
	mk.box("wood_dark", Vector3(0, 0.62, 0.012), Vector3(w + 0.02, 0.06, 0.05))
	mk.box("wood_dark", Vector3(0, 1.62, 0.012), Vector3(w + 0.02, 0.05, 0.05))
	var papers := [[-0.55, 1.28, 0.34, 0.44, -4.0], [-0.14, 1.34, 0.28, 0.36, 3.0], [0.24, 1.24, 0.36, 0.5, -2.0], [0.6, 1.34, 0.24, 0.32, 6.0], [-0.4, 0.88, 0.42, 0.3, 2.0], [0.06, 0.9, 0.26, 0.34, -6.0], [0.48, 0.88, 0.36, 0.3, 3.0]]
	for i in papers.size():
		var p: Array = papers[i]
		var m := "paper" if i % 3 != 1 else "canvas"
		mk.box(m, Vector3(p[0], p[1], 0.018), Vector3(p[2], p[3], 0.003), 0.0, Vector3(0, 0, p[4]))
		mk.cyl("metal_red" if i % 2 == 0 else "steel", Vector3(float(p[0]), float(p[1]) + float(p[3]) * 0.42, 0.022), 0.009, 0.006, 5, Vector3.BACK)
		for l in 3:
			mk.box("steel_dark", Vector3(float(p[0]), float(p[1]) + 0.08 - l * 0.06, 0.0205), Vector3(float(p[2]) * 0.68, 0.008, 0.001), 0.0, Vector3(0, 0, p[4]))
	# Small pitched roof over the board.
	for s in [-1.0, 1.0]:
		mk.box("shingle", Vector3(0, 1.93, s * 0.19), Vector3(w + 0.36, 0.024, 0.46), 0.0, Vector3(s * 20, 0, 0))
	mk.box("wood_dark", Vector3(0, 2.0, 0), Vector3(w + 0.38, 0.05, 0.05))
	cols.append([Vector3(0, 0.98, 0), Vector3(w + 0.2, 1.96, 0.12)])
	_s(info, "wood", 3.0)

static func _improvised_heater(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	for a in [0.4, 2.0, 3.6, 5.2]:
		mk.box("brick", Vector3(cos(a) * 0.2, 0.05, sin(a) * 0.2), Vector3(0.22, 0.1, 0.11), 0.006, Vector3(0, -rad_to_deg(a), 0))
	mk.cyl("rust", Vector3(0, 0.54, 0), 0.29, 0.88, 14)
	for y in [0.1, 0.4, 0.68, 0.98]:
		mk.cyl("steel_dark", Vector3(0, y, 0), 0.298, 0.022, 14)
	mk.cyl("steel_dark", Vector3(0, 0.985, 0), 0.27, 0.01, 14)
	# Vent holes with embers behind them, and the feed door.
	for r in 2:
		for c in 7:
			var a := PI * 0.12 + c * PI * 0.127 + r * 0.09
			var y := 0.5 + r * 0.14
			mk.push_at(Vector3(cos(a) * 0.288, y, sin(a) * 0.288), Vector3(0, 90 - rad_to_deg(a), 0))
			mk.cyl("fire", Vector3.ZERO, 0.026, 0.008, 7, Vector3.BACK)
			mk.pop()
	mk.box("fire", Vector3(0, 0.25, 0.285), Vector3(0.2, 0.11, 0.012))
	mk.box("steel_dark", Vector3(-0.07, 0.25, 0.3), Vector3(0.14, 0.15, 0.012), 0.002, Vector3(0, -24, 0))
	mk.box("steel", Vector3(-0.01, 0.25, 0.32), Vector3(0.016, 0.06, 0.014))
	mk.tube("steel_dark", Vector3(0.1, 0.98, 0), Vector3(0.1, 1.5, 0), 0.05, 0.05, 8)
	mk.cyl("rust", Vector3(0.1, 1.25, 0), 0.056, 0.024, 8)
	mk.tube("steel", Vector3(0.1, 1.5, 0), Vector3(0.1, 1.55, 0.08), 0.05, 0.05, 8)
	cols.append([Vector3(0, 0.5, 0), Vector3(0.6, 1.0, 0.6)])
	_s(info, "metal", 8.0)

static func _supply_stash(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	mk.sphere("dirt", Vector3(0, 0, 0), Vector3(0.82, 0.14, 0.64))
	mk.box("wood_dark", Vector3(0, 0.2, 0), Vector3(0.86, 0.34, 0.54), 0.006, Vector3(0, 8, 0))
	mk.box("wood", Vector3(0, 0.385, 0), Vector3(0.9, 0.035, 0.58), 0.004, Vector3(0, 8, 0))
	mk.box("steel", Vector3(0.05, 0.33, 0.28), Vector3(0.08, 0.05, 0.012), 0.002, Vector3(0, 8, 0))
	# Camouflage net thrown over it, weighed down with branches and dead leaves.
	mk.poly("tarp_olive", [Vector3(-0.72, 0.1, 0.3), Vector3(-0.1, 0.43, 0.26), Vector3(0.48, 0.43, 0.3), Vector3(0.66, 0.08, 0.42), Vector3(-0.3, 0.05, 0.52)], Vector3(0, 0.7, 0.7))
	mk.poly("fabric_olive", [Vector3(-0.8, 0.08, -0.14), Vector3(-0.4, 0.43, -0.2), Vector3(0.2, 0.43, 0.25), Vector3(-0.5, 0.42, 0.28), Vector3(-0.8, 0.12, 0.26)], Vector3(-0.2, 1, 0.1))
	mk.poly("tarp_olive", [Vector3(-0.42, 0.43, -0.3), Vector3(0.6, 0.43, -0.3), Vector3(0.62, 0.43, 0.22), Vector3(-0.1, 0.43, 0.2)], Vector3.UP)
	var rng := RandomNumberGenerator.new()
	rng.seed = 140
	for i in 7:
		var a := rng.randf_range(0.0, TAU)
		var c := Vector3(cos(a) * rng.randf_range(0.1, 0.55), 0.46, sin(a) * rng.randf_range(0.05, 0.3))
		var d := Vector3(cos(a + 1.3), rng.randf_range(-0.2, 0.1), sin(a + 1.3)) * rng.randf_range(0.22, 0.4)
		mk.tube("bark", c - d, c + d, 0.016, 0.006, 4)
		mk.tube("bark", c + d * 0.3, c + d * 0.3 + Vector3(d.z, 0.1, -d.x) * 0.5, 0.008, 0.003, 3)
	for i in 34:
		var a := rng.randf_range(0.0, TAU)
		var r := rng.randf_range(0.05, 0.72)
		var p := Vector3(cos(a) * r, 0.0, sin(a) * r * 0.75)
		p.y = 0.46 if absf(p.x) < 0.44 and absf(p.z) < 0.27 else 0.11
		var m: String = ["grass_dry", "fabric_tan", "vegetation_dark", "cardboard"][i % 4]
		mk.sphere(m, p, Vector3(rng.randf_range(0.03, 0.07), 0.009, rng.randf_range(0.02, 0.05)), 0)
	cols.append([Vector3(0, 0.22, 0), Vector3(0.92, 0.44, 0.6), Vector3(0, 8, 0)])
	_s(info, "wood", 4.0)

# ------------------------------------------------------------------ nature

## One organic limb: a jittered chain of tapered tube segments.
static func _limb(mk: MeshKit, mat: String, rng: RandomNumberGenerator, start: Vector3, dir: Vector3, length: float, r0: float, r1: float, n: int, jitter: float, keep_y := -1.0) -> void:
	var p := start
	var d := dir.normalized()
	for i in n:
		var t0 := float(i) / n
		var t1 := float(i + 1) / n
		d = (d + Vector3(rng.randf_range(-jitter, jitter), rng.randf_range(-jitter, jitter) * 0.5, rng.randf_range(-jitter, jitter))).normalized()
		var q := p + d * (length / n)
		if keep_y >= 0.0:
			q.y = lerpf(start.y, keep_y, t1) + rng.randf_range(0.0, 0.015)
		mk.tube(mat, p, q, lerpf(r0, r1, t0), lerpf(r0, r1, t1), 6)
		p = q

static func _climbing_vines(mk: MeshKit, _cols: Array, info: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 145
	var w := 1.6
	var h := 2.2
	# Woody stems climbing the wall, branching as they rise.
	for i in 6:
		var x := -w * 0.5 + (i + 0.5) * w / 6.0 + rng.randf_range(-0.06, 0.06)
		var p := Vector3(x, 0, 0.03)
		var top := h * rng.randf_range(0.72, 1.0)
		var n := 8
		for k in n:
			var q := Vector3(p.x + rng.randf_range(-0.09, 0.09), (k + 1) * top / n, 0.025 + rng.randf_range(0.0, 0.015))
			mk.tube("bark", p, q, lerpf(0.018, 0.006, float(k) / n), lerpf(0.018, 0.006, float(k + 1) / n), 4)
			if k % 2 == 1:
				var side := -1.0 if rng.randf() < 0.5 else 1.0
				mk.tube("bark", q, q + Vector3(side * rng.randf_range(0.1, 0.2), rng.randf_range(0.04, 0.14), 0.005), 0.006, 0.002, 3)
			p = q
	# Overlapping leaf clumps, denser low and thinning into ragged tips at the top.
	for i in 150:
		var v := pow(rng.randf(), 1.45)
		var spread := lerpf(0.52, 0.42, v) * w
		var c := Vector3(rng.randf_range(-spread, spread) * 0.96, v * h * 0.98 + 0.03, rng.randf_range(0.04, 0.085))
		var r := rng.randf_range(0.05, 0.11) * lerpf(1.15, 0.7, v)
		var m := "vegetation" if i % 3 != 0 else "vegetation_dark"
		if i % 11 == 0:
			m = "grass"
		mk.sphere(m, c, Vector3(r, r * 0.86, 0.022), 0)
	info.shadow = false
	_s(info, "grass", 0.2)

static func _root_growth(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 146
	mk.tube("bark", Vector3(-0.1, 0, -0.05), Vector3(-0.08, 0.5, -0.08), 0.3, 0.2, 8)
	mk.tube("bark", Vector3(-0.08, 0.5, -0.08), Vector3(-0.04, 0.56, -0.06), 0.2, 0.15, 8)
	mk.cyl("fabric_tan", Vector3(-0.04, 0.565, -0.06), 0.14, 0.008, 8)
	for i in 8:
		var a := TAU * i / 8.0 + rng.randf_range(-0.2, 0.2)
		var d := Vector3(cos(a), 0, sin(a))
		var length := rng.randf_range(0.7, 1.35)
		var start := Vector3(-0.1, 0.2, -0.05) + d * 0.18
		_limb(mk, "bark", rng, start, d + Vector3(0, -0.22, 0), length, rng.randf_range(0.075, 0.11), 0.012, 7, 0.18, 0.015)
		if i % 2 == 0:
			var fork := start + d * length * 0.42
			fork.y = 0.06
			_limb(mk, "wood_dark", rng, fork, d + Vector3(-d.z, 0, d.x) * 0.8, length * 0.5, 0.04, 0.008, 5, 0.22, 0.012)
	for i in 10:
		var a := rng.randf_range(0.0, TAU)
		var r := rng.randf_range(0.3, 1.0)
		mk.sphere("dirt", Vector3(cos(a) * r, 0.0, sin(a) * r), Vector3(rng.randf_range(0.08, 0.2), 0.035, rng.randf_range(0.08, 0.16)), 0)
	cols.append([Vector3(-0.08, 0.28, -0.07), Vector3(0.48, 0.56, 0.48)])
	_s(info, "wood", 14.0)

static func _fallen_trunk(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 149
	var y := 0.31
	var l := 4.6
	var n := 6
	for i in n:
		var t0 := float(i) / n
		var t1 := float(i + 1) / n
		var a := Vector3(-l * 0.5 + l * t0, lerpf(y + 0.05, y - 0.08, t0), 0.04 * sin(t0 * 5.0))
		var b := Vector3(-l * 0.5 + l * t1, lerpf(y + 0.05, y - 0.08, t1), 0.04 * sin(t1 * 5.0))
		mk.tube("bark", a, b, lerpf(0.36, 0.22, t0), lerpf(0.36, 0.22, t1), 10)
	# Bark ridges along the log.
	for i in 12:
		var a := rng.randf_range(0.0, TAU)
		var t := rng.randf_range(0.04, 0.8)
		var x0 := -l * 0.5 + l * t
		var r := lerpf(0.36, 0.22, t) + 0.006
		var cy := lerpf(y + 0.05, y - 0.08, t)
		var x1 := x0 + rng.randf_range(0.25, 0.6)
		mk.tube("wood_dark", Vector3(x0, cy + sin(a) * r, cos(a) * r), Vector3(x1, cy + sin(a) * r * 0.94, cos(a) * r * 0.94), 0.016, 0.008, 4)
	# Snapped end: jagged splinters around a pale core.
	var e := Vector3(l * 0.5, y - 0.08, 0.04 * sin(5.0))
	mk.cyl("wood", e, 0.2, 0.012, 10, Vector3.RIGHT)
	for i in 9:
		var a := TAU * i / 9.0
		var base := e + Vector3(-0.02, sin(a) * 0.17, cos(a) * 0.17)
		mk.tube("wood", base, base + Vector3(rng.randf_range(0.1, 0.36), sin(a) * 0.02, cos(a) * 0.02), 0.055, 0.004, 4)
	# Torn root plate at the thick end.
	var rp := Vector3(-l * 0.5 - 0.02, y + 0.05, 0)
	mk.sphere("dirt", rp + Vector3(-0.08, 0.06, 0), Vector3(0.14, 0.72, 0.7))
	mk.sphere("bark", rp, Vector3(0.14, 0.42, 0.42))
	for i in 10:
		var a := TAU * i / 10.0 + rng.randf_range(-0.2, 0.2)
		_limb(mk, "bark", rng, rp + Vector3(-0.03, sin(a) * 0.26, cos(a) * 0.26), Vector3(-0.42, sin(a), cos(a)), rng.randf_range(0.42, 0.8), 0.06, 0.008, 4, 0.2)
	# Two stub branches.
	for b in [[-0.7, 1.1, 0.46, 0.6], [0.6, 2.1, -0.52, 0.42]]:
		var t: float = (float(b[0]) + l * 0.5) / l
		var o := Vector3(b[0], lerpf(y + 0.05, y - 0.08, t) + 0.1, 0)
		var q := o + Vector3(cos(float(b[1])) * 0.2, float(b[3]), float(b[2]))
		mk.tube("bark", o, q, 0.075, 0.03, 6)
		mk.cyl("wood", q, 0.028, 0.006, 6, (q - o).normalized())
		mk.tube("bark", o.lerp(q, 0.55), o.lerp(q, 0.55) + Vector3(0.18, 0.16, float(b[2]) * 0.3), 0.024, 0.006, 4)
	for i in 5:
		var t := rng.randf_range(0.05, 0.6)
		mk.sphere("vegetation_dark", Vector3(-l * 0.5 + l * t, lerpf(y + 0.05, y - 0.08, t) + lerpf(0.36, 0.22, t) * 0.92, rng.randf_range(-0.08, 0.1)), Vector3(rng.randf_range(0.12, 0.26), 0.035, rng.randf_range(0.08, 0.15)), 0)
	cols.append([Vector3(-0.8, 0.31, 0), Vector3(2.8, 0.62, 0.62)])
	cols.append([Vector3(1.2, 0.23, 0.02), Vector3(2.0, 0.46, 0.44)])
	cols.append([Vector3(-l * 0.5 - 0.06, 0.45, 0), Vector3(0.24, 0.9, 1.1)])
	_s(info, "wood", 45.0)

static func _stump(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 150
	mk.tube("bark", Vector3(0, 0.0, 0), Vector3(0, 0.15, 0), 0.46, 0.37, 12)
	mk.tube("bark", Vector3(0, 0.15, 0), Vector3(0, 0.55, 0), 0.37, 0.33, 12)
	# Rough rim and pale cut face with growth rings.
	mk.cyl("wood_dark", Vector3(0, 0.55, 0), 0.335, 0.016, 12)
	mk.cyl("plywood", Vector3(0, 0.56, 0), 0.3, 0.008, 12)
	for k in 3:
		PropsCatalog._ring_y(mk, "wood", 0.565, 0.08 + k * 0.08, 0.0035, 12)
	mk.box("crack", Vector3(0.07, 0.566, 0.02), Vector3(0.28, 0.002, 0.008), 0.0, Vector3(0, 28, 0))
	for i in 7:
		var a := TAU * i / 7.0 + rng.randf_range(-0.2, 0.2)
		var d := Vector3(cos(a), 0, sin(a))
		_limb(mk, "bark", rng, d * 0.3 + Vector3(0, 0.14, 0), d + Vector3(0, -0.3, 0), rng.randf_range(0.42, 0.7), 0.1, 0.012, 5, 0.16, 0.012)
	for i in 10:
		var a := rng.randf_range(0.0, TAU)
		var h := rng.randf_range(0.2, 0.52)
		var r := lerpf(0.37, 0.33, (h - 0.15) / 0.4) + 0.005
		mk.tube("wood_dark", Vector3(cos(a) * r, h, sin(a) * r), Vector3(cos(a) * r, h + rng.randf_range(0.06, 0.14), sin(a) * r), 0.018, 0.01, 4)
	mk.sphere("vegetation_dark", Vector3(-0.2, 0.2, 0.28), Vector3(0.2, 0.09, 0.09), 0)
	cols.append([Vector3(0, 0.28, 0), Vector3(0.72, 0.56, 0.72)])
	_s(info, "wood", 35.0)

static func _mud_mound(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 151
	mk.sphere("dirt", Vector3(0, 0, 0), Vector3(1.05, 0.28, 0.82), 2)
	for i in 12:
		var a := rng.randf_range(0.0, TAU)
		var r := rng.randf_range(0.1, 0.82)
		var p := Vector3(cos(a) * r, 0, sin(a) * r * 0.78)
		p.y = 0.27 * sqrt(maxf(1.0 - pow(p.x / 1.05, 2.0) - pow(p.z / 0.82, 2.0), 0.0)) - 0.015
		var m := "dirt" if i % 3 else "stain"
		mk.sphere(m, p, Vector3(rng.randf_range(0.09, 0.22), rng.randf_range(0.04, 0.08), rng.randf_range(0.08, 0.18)), 1)
	mk.sphere("puddle", Vector3(0.32, 0.012, 0.66), Vector3(0.34, 0.014, 0.18), 1)
	mk.sphere("puddle", Vector3(-0.62, 0.012, 0.44), Vector3(0.2, 0.012, 0.13), 1)
	for i in 3:
		mk.box("stain", Vector3(-0.18 + i * 0.12, 0.26 - i * 0.02, 0.14 + i * 0.2), Vector3(0.09, 0.006, 0.15), 0.0, Vector3(14, 12, 0))
	cols.append([Vector3(0, 0.09, 0), Vector3(1.5, 0.18, 1.15)])
	_s(info, "grass", 8.0)

static func _contaminated_vegetation(mk: MeshKit, _cols: Array, info: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 153
	mk.sphere("skin_dark", Vector3(0, 0, 0), Vector3(0.42, 0.06, 0.36), 1)
	var mats := ["growth", "vegetation_dark", "skin_infected", "growth", "grass_dry"]
	for i in 15:
		var a := TAU * i / 15.0 + rng.randf_range(-0.2, 0.2)
		var d := Vector3(cos(a), 0, sin(a))
		var h := rng.randf_range(0.34, 0.7)
		var reach := rng.randf_range(0.26, 0.56)
		var base := d * rng.randf_range(0.03, 0.12)
		var mid := base + d * reach * 0.46 + Vector3(0, h, 0)
		var tip := base + d * reach + Vector3(0, h * rng.randf_range(0.12, 0.42), 0)
		var side := Vector3(-d.z, 0, d.x) * rng.randf_range(0.05, 0.085)
		var m: String = mats[i % mats.size()]
		mk.tube("sinew", base, mid, 0.012, 0.005, 4)
		mk.poly(m, [base + Vector3(0, 0.05, 0), mid + side, mid - side], d)
		mk.poly(m, [base + Vector3(0, 0.05, 0), mid + side, mid - side], -d)
		mk.poly(m, [mid + side, tip, mid - side], Vector3.UP)
		mk.poly(m, [mid + side, tip, mid - side], Vector3.DOWN)
	for i in 6:
		var a := rng.randf_range(0.0, TAU)
		var r := rng.randf_range(0.05, 0.3)
		var p := Vector3(cos(a) * r, rng.randf_range(0.03, 0.09), sin(a) * r)
		var g := rng.randf_range(0.022, 0.05)
		mk.sphere("bio_glow" if i % 2 == 0 else "growth", p, Vector3(g, g * 0.86, g), 0)
	info.shadow = false
	_s(info, "grass", 0.2)

static func _leaf_litter(mk: MeshKit, _cols: Array, info: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 154
	mk.sphere("dirt", Vector3(0, 0, 0), Vector3(0.92, 0.1, 0.72), 1)
	mk.sphere("cardboard", Vector3(0.0, 0.0, 0), Vector3(0.62, 0.17, 0.5), 1)
	var mats := ["cardboard", "rust", "grass_dry", "fabric_tan", "wood_dark", "shingle_brown"]
	for i in 120:
		var a := rng.randf_range(0.0, TAU)
		var r := sqrt(rng.randf()) * 0.9
		var p := Vector3(cos(a) * r, 0, sin(a) * r * 0.76)
		var h := 0.19 * maxf(1.0 - r * r / 0.72, 0.0) + 0.04 + rng.randf_range(0.0, 0.015)
		var size := rng.randf_range(0.035, 0.07)
		mk.push_at(p + Vector3(0, h, 0), Vector3(rng.randf_range(-24, 24), rng.randf_range(0, 360), rng.randf_range(-24, 24)))
		var m: String = mats[i % mats.size()]
		mk.poly(m, [Vector3(-size, 0, 0), Vector3(0, 0.006, -size * 0.55), Vector3(size, 0, 0), Vector3(0, 0.006, size * 0.55)], Vector3.UP)
		mk.pop()
	for i in 4:
		var p := Vector3(rng.randf_range(-0.55, 0.55), 0.11, rng.randf_range(-0.38, 0.38))
		mk.box("paper", p, Vector3(0.14, 0.003, 0.18), 0.0, Vector3(rng.randf_range(-12, 12), rng.randf_range(0, 180), rng.randf_range(-12, 12)))
	for i in 5:
		var p := Vector3(rng.randf_range(-0.6, 0.6), 0.12, rng.randf_range(-0.4, 0.4))
		var d := Vector3(rng.randf_range(-0.2, 0.2), 0.02, rng.randf_range(-0.2, 0.2))
		mk.tube("bark", p - d, p + d, 0.009, 0.004, 3)
	info.shadow = false
	_s(info, "grass", 0.2)

static func _pavement_slab(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var outline := PackedVector2Array([
		Vector2(-0.82, -0.56), Vector2(-0.3, -0.64), Vector2(0.1, -0.52), Vector2(0.72, -0.6), Vector2(0.86, -0.1),
		Vector2(0.7, 0.14), Vector2(0.84, 0.5), Vector2(0.28, 0.6), Vector2(-0.14, 0.48), Vector2(-0.74, 0.58), Vector2(-0.88, 0.1)])
	mk.push_at(Vector3(0, 0.17, 0), Vector3(90 + 7, 0, 5))
	mk.extrude("concrete_dark", outline, 0.14, "sidewalk")
	mk.push_at(Vector3(0, 0, -0.072))
	mk.poly("crack", [Vector3(-0.1, -0.5, 0), Vector3(-0.03, -0.5, 0), Vector3(0.06, 0.0, 0), Vector3(0.0, 0.0, 0)], Vector3.FORWARD)
	mk.poly("crack", [Vector3(0.0, 0.0, 0), Vector3(0.06, 0.0, 0), Vector3(-0.08, 0.44, 0), Vector3(-0.12, 0.44, 0)], Vector3.FORWARD)
	mk.poly("crack", [Vector3(0.03, 0.0, 0), Vector3(0.56, 0.16, 0), Vector3(0.54, 0.19, 0), Vector3(0.01, 0.03, 0)], Vector3.FORWARD)
	mk.pop()
	for p in [Vector3(-0.56, 0.3, 0.08), Vector3(0.5, -0.32, 0.08), Vector3(-0.6, -0.32, 0.08), Vector3(0.42, 0.34, 0.08)]:
		mk.tube("rust", p + Vector3(-0.1, 0, 0), p + Vector3(0.1, 0, 0), 0.008, 0.008, 4)
	mk.pop()
	for p in [[Vector3(0.96, 0.02, 0.32), Vector3(0.09, 0.06, 0.07)], [Vector3(-0.98, 0.02, -0.2), Vector3(0.08, 0.05, 0.1)], [Vector3(0.3, 0.02, 0.76), Vector3(0.11, 0.05, 0.07)]]:
		mk.sphere("concrete_dark", p[0], p[1], 0)
	mk.sphere("grass", Vector3(-0.3, 0.015, -0.74), Vector3(0.22, 0.05, 0.08), 0)
	cols.append([Vector3(0, 0.17, 0), Vector3(1.66, 0.16, 1.14), Vector3(7, 0, 5)])
	_s(info, "concrete", 40.0)

## Flat surface overlay with an irregular outline. No collision.
static func _puddle(mk: MeshKit, _cols: Array, info: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 152
	for blob in [[Vector3(0, 0.006, 0), 0.72, 0.5], [Vector3(0.62, 0.005, 0.22), 0.3, 0.2], [Vector3(-0.56, 0.005, -0.26), 0.26, 0.18]]:
		var ring: Array = []
		for i in 14:
			var a := TAU * i / 14.0
			var k := rng.randf_range(0.82, 1.14)
			ring.append(Vector3(blob[0]) + Vector3(cos(a) * float(blob[1]) * k, 0, sin(a) * float(blob[2]) * k))
		mk.poly("puddle", ring, Vector3.UP)
	info.shadow = false
	_s(info, "concrete", 0.1)

# ------------------------------------------------------------------ vehicles

## Glass across the car from a to b in the side profile; give the lower-front edge first on a
## windscreen and the top edge first on a rear window, so the normal faces outward.
static func _screen(mk: MeshKit, a: Vector2, b: Vector2, hw: float) -> void:
	var e := b - a
	var n := Vector2(e.y, -e.x).normalized()
	var o := n * 0.012
	var hint := Vector3(n.x, n.y, 0)
	mk.quad("glass_dirty", Vector3(a.x + o.x, a.y + o.y, -hw), Vector3(a.x + o.x, a.y + o.y, hw), Vector3(b.x + o.x, b.y + o.y, hw * 0.94), Vector3(b.x + o.x, b.y + o.y, -hw * 0.94), hint)

static func _side_glass(mk: MeshKit, pts: Array, hw: float) -> void:
	for s in [-1.0, 1.0]:
		var ring := []
		for p in pts:
			ring.append(Vector3(p.x, p.y, s * (hw + 0.004)))
		mk.poly("glass_dirty", ring, Vector3(0, 0, s))

## Dark wheel arches and a pair of wheels at x.
static func _axle(mk: MeshKit, x: float, r: float, w: float, hw: float, rim := "steel_dark") -> void:
	for s in [-1.0, 1.0]:
		mk.cyl("steel_dark", Vector3(x, r + 0.02, s * (hw - 0.006)), r + 0.07, 0.03, 14, Vector3.BACK)
		PropsCatalog._wheel(mk, Vector3(x, r, s * (hw - w * 0.5 + 0.015)), r, w, Vector3.BACK, rim)

static func _hatchback(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var p := "metal_blue"
	var hw := 0.85
	mk.extrude(p, PackedVector2Array([
		Vector2(-1.9, 0.34), Vector2(1.9, 0.34), Vector2(1.96, 0.56), Vector2(1.86, 0.82), Vector2(1.02, 0.98),
		Vector2(0.42, 1.42), Vector2(-1.1, 1.46), Vector2(-1.76, 1.0), Vector2(-1.94, 0.86)]), hw * 2.0)
	mk.box("steel_dark", Vector3(0, 0.27, 0), Vector3(3.5, 0.16, hw * 1.7))
	_screen(mk, Vector2(1.0, 1.0), Vector2(0.44, 1.4), hw * 0.92)
	_screen(mk, Vector2(-1.14, 1.42), Vector2(-1.72, 1.03), hw * 0.88)
	_side_glass(mk, [Vector2(0.92, 1.02), Vector2(0.4, 1.38), Vector2(-0.14, 1.39), Vector2(-0.14, 1.02)], hw)
	_side_glass(mk, [Vector2(-0.22, 1.02), Vector2(-0.22, 1.39), Vector2(-1.04, 1.41), Vector2(-1.56, 1.02)], hw)
	for s in [-1.0, 1.0]:
		var z: float = s * (hw + 0.005)
		mk.box("steel_dark", Vector3(0.9, 0.7, z), Vector3(0.012, 0.62, 0.004))
		mk.box("steel_dark", Vector3(-0.18, 0.84, z), Vector3(0.012, 1.1, 0.004))
		mk.box("steel_dark", Vector3(-1.2, 0.72, z), Vector3(0.012, 0.6, 0.004))
		mk.box("polymer", Vector3(0.68, 0.92, s * (hw + 0.012)), Vector3(0.12, 0.024, 0.016), 0.004)
		mk.box("polymer", Vector3(-0.42, 0.92, s * (hw + 0.012)), Vector3(0.12, 0.024, 0.016), 0.004)
		mk.box("plastic_grey", Vector3(0, 0.42, s * (hw + 0.008)), Vector3(3.5, 0.08, 0.016), 0.004)
		mk.box("polymer", Vector3(0.86, 1.06, s * (hw + 0.07)), Vector3(0.08, 0.09, 0.13), 0.012)
		mk.box("glass_blue", Vector3(1.88, 0.72, s * 0.62), Vector3(0.12, 0.13, 0.28), 0.012)
		mk.box("light_red", Vector3(-1.94, 0.82, s * 0.68), Vector3(0.016, 0.2, 0.18))
	_axle(mk, 1.24, 0.31, 0.2, hw)
	_axle(mk, -1.24, 0.31, 0.2, hw)
	mk.box("plastic_grey", Vector3(1.95, 0.45, 0), Vector3(0.14, 0.2, hw * 2.0), 0.03)
	mk.box("plastic_grey", Vector3(-1.95, 0.46, 0), Vector3(0.12, 0.2, hw * 2.0), 0.03)
	mk.box("polymer", Vector3(1.965, 0.68, 0), Vector3(0.012, 0.09, 0.82))
	mk.box("steel", Vector3(-1.97, 0.5, 0.0), Vector3(0.006, 0.09, 0.36))
	mk.box("rust", Vector3(-1.04, 0.66, hw + 0.006), Vector3(0.24, 0.07, 0.002), 0.0, Vector3(0, 0, 10))
	cols.append([Vector3(0, 0.62, 0), Vector3(3.92, 0.72, hw * 2.0)])
	cols.append([Vector3(-0.34, 1.2, 0), Vector3(2.2, 0.5, hw * 2.0)])
	_s(info, "metal", 14.0)

static func _pickup_truck(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var p := "metal_red"
	var hw := 0.95
	mk.extrude(p, PackedVector2Array([
		Vector2(-0.72, 0.56), Vector2(2.72, 0.56), Vector2(2.78, 0.78), Vector2(2.68, 1.2), Vector2(1.54, 1.32),
		Vector2(0.92, 1.92), Vector2(-0.56, 1.94), Vector2(-0.72, 1.84)]), hw * 2.0)
	# Open bed: floor, walls, tailgate.
	mk.box(p, Vector3(-1.76, 0.66, 0), Vector3(2.08, 0.2, hw * 2.0), 0.006)
	for s in [-1.0, 1.0]:
		mk.box(p, Vector3(-1.76, 0.98, s * (hw - 0.04)), Vector3(2.08, 0.46, 0.08), 0.006)
		mk.box("steel_dark", Vector3(-1.76, 1.215, s * (hw - 0.04)), Vector3(2.08, 0.015, 0.09))
		mk.box("light_red", Vector3(-2.804, 1.0, s * 0.8), Vector3(0.012, 0.26, 0.13))
	mk.box("rubber", Vector3(-1.76, 0.765, 0), Vector3(2.0, 0.012, hw * 2.0 - 0.16))
	for k in 5:
		mk.box("steel_dark", Vector3(-1.76, 0.776, -0.56 + k * 0.28), Vector3(1.98, 0.01, 0.05))
	mk.box(p, Vector3(-2.77, 0.98, 0), Vector3(0.06, 0.46, hw * 2.0), 0.006)
	mk.box("polymer", Vector3(-2.805, 1.12, 0), Vector3(0.012, 0.05, 0.22))
	mk.box("steel_dark", Vector3(0, 0.42, 0), Vector3(5.2, 0.14, 1.2))
	_screen(mk, Vector2(1.5, 1.34), Vector2(0.94, 1.88), hw * 0.92)
	mk.box("glass_dirty", Vector3(-0.725, 1.56, 0), Vector3(0.012, 0.42, hw * 1.7))
	_side_glass(mk, [Vector2(1.42, 1.36), Vector2(0.92, 1.86), Vector2(0.42, 1.87), Vector2(0.42, 1.36)], hw)
	_side_glass(mk, [Vector2(0.34, 1.36), Vector2(0.34, 1.87), Vector2(-0.48, 1.88), Vector2(-0.56, 1.36)], hw)
	for s in [-1.0, 1.0]:
		var z: float = s * (hw + 0.005)
		for x in [1.46, 0.38, -0.62]:
			mk.box("steel_dark", Vector3(x, 1.0, z), Vector3(0.012, 0.86, 0.004))
		mk.box("polymer", Vector3(1.2, 1.26, s * (hw + 0.014)), Vector3(0.14, 0.03, 0.018), 0.004)
		mk.box("polymer", Vector3(0.14, 1.26, s * (hw + 0.014)), Vector3(0.14, 0.03, 0.018), 0.004)
		mk.box("polymer", Vector3(1.42, 1.5, s * (hw + 0.09)), Vector3(0.06, 0.2, 0.16), 0.012)
		mk.tube("steel_dark", Vector3(0.9, 0.5, s * (hw + 0.07)), Vector3(-0.6, 0.5, s * (hw + 0.07)), 0.03, 0.03, 6)
		mk.box("glass_blue", Vector3(2.71, 1.02, s * 0.72), Vector3(0.1, 0.18, 0.34), 0.012)
	_axle(mk, 1.88, 0.42, 0.28, hw)
	_axle(mk, -1.74, 0.42, 0.28, hw)
	# Grille and chrome bumpers.
	mk.box("polymer", Vector3(2.77, 0.96, 0), Vector3(0.05, 0.34, 1.0), 0.008)
	for k in 4:
		mk.box("chrome", Vector3(2.8, 0.84 + k * 0.08, 0), Vector3(0.008, 0.024, 0.94))
	mk.box("chrome", Vector3(2.82, 0.6, 0), Vector3(0.16, 0.2, hw * 2.04), 0.03)
	mk.box("chrome", Vector3(-2.86, 0.62, 0), Vector3(0.12, 0.16, hw * 2.04), 0.025)
	mk.box("rust", Vector3(-1.1, 0.8, hw + 0.004), Vector3(0.3, 0.09, 0.002), 0.0, Vector3(0, 0, -6))
	cols.append([Vector3(1.0, 0.86, 0), Vector3(3.56, 0.8, hw * 2.0)])
	cols.append([Vector3(0.2, 1.6, 0), Vector3(1.8, 0.68, hw * 2.0)])
	cols.append([Vector3(-1.78, 0.68, 0), Vector3(2.14, 0.24, hw * 2.0)])
	for s in [-1.0, 1.0]:
		cols.append([Vector3(-1.76, 0.98, s * (hw - 0.04)), Vector3(2.08, 0.46, 0.08)])
	cols.append([Vector3(-2.77, 0.98, 0), Vector3(0.06, 0.46, hw * 2.0)])
	_s(info, "metal", 16.0)

static func _military_truck(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var p := "metal_olive"
	var hw := 1.2
	# Ladder chassis.
	for s in [-1.0, 1.0]:
		mk.box("steel_dark", Vector3(0, 0.82, s * 0.48), Vector3(7.0, 0.22, 0.12))
	for x in [-3.0, -1.5, 0.0, 1.5, 3.0]:
		mk.box("steel_dark", Vector3(x, 0.82, 0), Vector3(0.1, 0.16, 0.96))
	# Cab: hood, cabin, open-frame windscreen.
	mk.extrude(p, PackedVector2Array([Vector2(1.22, 0.94), Vector2(3.46, 0.94), Vector2(3.52, 1.2), Vector2(3.42, 1.74), Vector2(2.42, 1.84), Vector2(2.02, 2.76), Vector2(1.3, 2.8), Vector2(1.22, 2.7)]), hw * 1.76)
	_screen(mk, Vector2(2.4, 1.88), Vector2(2.04, 2.72), hw * 0.8)
	_side_glass(mk, [Vector2(2.32, 1.92), Vector2(2.0, 2.68), Vector2(1.42, 2.7), Vector2(1.42, 1.92)], hw * 0.88)
	for s in [-1.0, 1.0]:
		var z: float = s * (hw * 0.88 + 0.006)
		mk.box("steel_dark", Vector3(1.36, 1.5, z), Vector3(0.014, 1.1, 0.004))
		mk.box("steel_dark", Vector3(2.38, 1.42, z), Vector3(0.014, 0.9, 0.004))
		mk.box("polymer", Vector3(2.1, 1.74, s * (hw * 0.88 + 0.016)), Vector3(0.16, 0.035, 0.022), 0.004)
		mk.box(p, Vector3(2.6, 1.3, s * (hw - 0.02)), Vector3(1.8, 0.05, 0.3))
		mk.box(p, Vector3(3.3, 1.14, s * (hw - 0.02)), Vector3(0.36, 0.34, 0.26), 0.012)
		mk.box("steel", Vector3(1.8, 1.05, s * (hw + 0.02)), Vector3(0.42, 0.04, 0.14))
		mk.box("polymer", Vector3(2.3, 2.2, s * (hw + 0.02)), Vector3(0.05, 0.3, 0.14), 0.01)
		mk.tube("steel_dark", Vector3(2.3, 2.34, s * (hw * 0.88)), Vector3(2.3, 2.3, s * (hw + 0.01)), 0.012, 0.012, 4)
		mk.box("glass_blue", Vector3(3.47, 1.46, s * 0.72), Vector3(0.06, 0.18, 0.22), 0.01)
	mk.box("polymer", Vector3(3.53, 1.42, 0), Vector3(0.03, 0.44, 0.9))
	for k in 6:
		mk.box("steel_dark", Vector3(3.55, 1.24 + k * 0.07, 0), Vector3(0.008, 0.03, 0.84))
	mk.box("steel_dark", Vector3(3.6, 0.92, 0), Vector3(0.18, 0.22, hw * 2.06), 0.02)
	for s in [-1.0, 1.0]:
		mk.tube("steel", Vector3(3.68, 1.0, s * 0.5), Vector3(3.76, 1.0, s * 0.5), 0.05, 0.05, 6)
	mk.tube("steel_dark", Vector3(1.26, 1.1, hw * 0.78), Vector3(1.26, 3.0, hw * 0.78), 0.05, 0.05, 7)
	mk.cyl("steel_dark", Vector3(1.26, 3.0, hw * 0.78), 0.075, 0.03, 7)
	mk.box("steel", Vector3(1.26, 1.75, hw * 0.78 + 0.05), Vector3(0.1, 0.5, 0.01))
	# Cargo bed with canvas over hoops.
	mk.box("wood_dark", Vector3(-1.72, 1.0, 0), Vector3(5.8 * 0.72 + 0.2, 0.1, hw * 2.0))
	for s in [-1.0, 1.0]:
		for k in 8:
			mk.box("wood", Vector3(-3.72 + k * 0.57, 1.3, s * (hw - 0.025)), Vector3(0.5, 0.48, 0.04))
		mk.box("steel_dark", Vector3(-1.72, 1.06, s * hw), Vector3(4.42, 0.06, 0.03))
	mk.box("wood", Vector3(-3.92, 1.3, 0), Vector3(0.05, 0.48, hw * 2.0))
	mk.box("polymer", Vector3(-3.95, 1.1, 0), Vector3(0.012, 0.05, 1.0))
	var canvas := PackedVector2Array()
	for k in 9:
		var a := PI * k / 8.0
		canvas.append(Vector2(cos(a) * (hw - 0.01), 1.54 + sin(a) * 1.3))
	canvas.append(Vector2(-(hw - 0.01), 1.5))
	canvas.append(Vector2(hw - 0.01, 1.5))
	mk.push_at(Vector3(-1.72, 0, 0), Vector3(0, 90, 0))
	mk.extrude("tarp_olive", canvas, 4.4, "fabric_olive")
	mk.pop()
	for k in 5:
		var x := -3.74 + k * 1.0
		var pts: Array[Vector3] = []
		for j in 9:
			var a := PI * j / 8.0
			pts.append(Vector3(x, 1.54 + sin(a) * 1.315, cos(a) * (hw + 0.002)))
		for j in 8:
			mk.tube("fabric_tan", pts[j], pts[j + 1], 0.012, 0.012, 3)
	mk.poly("polymer", [Vector3(-3.936, 1.56, -0.9), Vector3(-3.936, 1.56, 0.9), Vector3(-3.936, 2.5, 0.54), Vector3(-3.936, 2.72, 0.0), Vector3(-3.936, 2.5, -0.54)], Vector3.LEFT)
	# Three axles with big off-road tyres.
	_axle(mk, 2.64, 0.6, 0.42, hw, "metal_olive")
	_axle(mk, -1.26, 0.6, 0.42, hw, "metal_olive")
	_axle(mk, -2.74, 0.6, 0.42, hw, "metal_olive")
	for x in [2.64, -1.26, -2.74]:
		mk.tube("steel_dark", Vector3(x, 0.6, -hw + 0.1), Vector3(x, 0.6, hw - 0.1), 0.07, 0.07, 7)
	mk.box("metal_grey", Vector3(0.4, 0.74, hw - 0.2), Vector3(0.74, 0.42, 0.4), 0.02)
	mk.cyl("metal_olive", Vector3(0.4, 0.62, -hw + 0.28), 0.26, 0.92, 12, Vector3.RIGHT)
	cols.append([Vector3(2.36, 1.3, 0), Vector3(2.4, 1.0, hw * 1.86)])
	cols.append([Vector3(1.72, 2.26, 0), Vector3(0.96, 1.08, hw * 1.76)])
	cols.append([Vector3(-1.72, 2.0, 0), Vector3(4.42, 2.16, hw * 2.0)])
	cols.append([Vector3(-0.4, 0.68, 0), Vector3(7.4, 0.5, hw * 2.0)])
	_s(info, "metal", 24.0)

static func _motorcycle(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var r := 0.31
	var fw := Vector3(0.74, r, 0)
	var rw := Vector3(-0.72, r, 0)
	for c in [fw, rw]:
		mk.cyl("rubber", c, r, 0.11, 18, Vector3.BACK)
		mk.cyl("steel", c, r * 0.78, 0.07, 18, Vector3.BACK)
		mk.cyl("rubber", c, r * 0.72, 0.09, 18, Vector3.BACK)
		mk.cyl("chrome", c, 0.05, 0.12, 8, Vector3.BACK)
		for i in 12:
			var a := TAU * i / 12.0
			mk.tube("steel", c + Vector3(cos(a), sin(a), 0) * 0.04, c + Vector3(cos(a), sin(a), 0) * r * 0.72, 0.003, 0.003, 3)
	mk.cyl("steel", fw + Vector3(0, 0, 0.066), 0.14, 0.01, 12, Vector3.BACK)
	# Fenders.
	for k in 5:
		var a0 := 0.45 + k * 0.42
		var a1 := 0.45 + (k + 1) * 0.42
		mk.tube("metal_black", fw + Vector3(cos(a0), sin(a0), 0) * (r + 0.03), fw + Vector3(cos(a1), sin(a1), 0) * (r + 0.03), 0.045, 0.045, 4)
		mk.tube("metal_black", rw + Vector3(cos(a0 + 0.2), sin(a0 + 0.2), 0) * (r + 0.03), rw + Vector3(cos(a1 + 0.2), sin(a1 + 0.2), 0) * (r + 0.03), 0.05, 0.05, 4)
	# Frame.
	var head := Vector3(0.44, 0.92, 0)
	var seat := Vector3(-0.34, 0.76, 0)
	var low := Vector3(-0.1, 0.26, 0)
	mk.tube("metal_black", head, seat, 0.026, 0.026, 6)
	mk.tube("metal_black", head, Vector3(0.34, 0.3, 0), 0.026, 0.026, 6)
	mk.tube("metal_black", Vector3(0.34, 0.3, 0), low, 0.022, 0.022, 6)
	mk.tube("metal_black", low, seat, 0.022, 0.022, 6)
	for s in [-1.0, 1.0]:
		mk.tube("steel", low + Vector3(0, 0.02, s * 0.06), rw + Vector3(0, 0, s * 0.065), 0.018, 0.016, 5)
		mk.tube("metal_black", seat + Vector3(0, 0, s * 0.05), rw + Vector3(0.0, 0.0, s * 0.075), 0.012, 0.012, 5)
		mk.tube("chrome", head + Vector3(0.0, 0.08, s * 0.075), fw + Vector3(0, 0, s * 0.075), 0.019, 0.019, 6)
		mk.tube("chrome", head + Vector3(0.0, 0.14, s * 0.075), head + Vector3(0, 0.08, s * 0.075), 0.024, 0.024, 6)
	# Engine: crankcase, finned cylinders, carburettor, exhaust.
	mk.box("steel_dark", Vector3(0.1, 0.34, 0), Vector3(0.34, 0.2, 0.2), 0.03)
	mk.cyl("metal_grey", Vector3(0.1, 0.34, 0.115), 0.075, 0.03, 10, Vector3.BACK)
	for lean in [-22.0, 18.0]:
		mk.push_at(Vector3(0.1, 0.42, 0), Vector3(0, 0, lean))
		mk.cyl("steel_dark", Vector3(0, 0.14, 0), 0.062, 0.24, 8)
		for k in 5:
			mk.cyl("metal_grey", Vector3(0, 0.04 + k * 0.05, 0), 0.082, 0.012, 8)
		mk.pop()
	mk.box("polymer", Vector3(-0.06, 0.52, -0.09), Vector3(0.1, 0.1, 0.07), 0.012)
	mk.tube("chrome", Vector3(0.24, 0.44, 0.08), Vector3(0.14, 0.2, 0.15), 0.024, 0.024, 6)
	mk.tube("chrome", Vector3(0.14, 0.2, 0.15), Vector3(-0.42, 0.26, 0.17), 0.026, 0.026, 6)
	mk.tube("chrome", Vector3(-0.42, 0.26, 0.17), Vector3(-0.96, 0.34, 0.17), 0.045, 0.036, 8)
	# Tank, seat, tail, handlebars, headlight, stand.
	mk.sphere("metal_red", Vector3(0.14, 0.9, 0), Vector3(0.28, 0.12, 0.12), 2)
	mk.cyl("chrome", Vector3(0.2, 1.015, 0), 0.028, 0.014, 8)
	mk.box("leather", Vector3(-0.3, 0.84, 0), Vector3(0.56, 0.08, 0.2), 0.03, Vector3(0, 0, 4))
	mk.box("leather", Vector3(-0.58, 0.885, 0), Vector3(0.1, 0.1, 0.19), 0.03)
	mk.box("light_red", Vector3(-0.68, 0.82, 0), Vector3(0.05, 0.05, 0.1), 0.01)
	mk.tube("chrome", Vector3(0.45, 1.09, -0.32), Vector3(0.45, 1.09, 0.32), 0.012, 0.012, 5)
	for s in [-1.0, 1.0]:
		mk.tube("rubber", Vector3(0.42, 1.12, s * 0.28), Vector3(0.38, 1.12, s * 0.42), 0.019, 0.019, 6)
		mk.tube("chrome", Vector3(0.45, 1.09, s * 0.3), Vector3(0.42, 1.12, s * 0.28), 0.012, 0.012, 4)
		mk.tube("steel", Vector3(0.45, 1.09, s * 0.22), Vector3(0.48, 1.24, s * 0.26), 0.005, 0.005, 3)
		mk.cyl("chrome", Vector3(0.48, 1.26, s * 0.26), 0.038, 0.012, 8, Vector3.RIGHT)
		mk.tube("steel_dark", Vector3(-0.04, 0.2, s * 0.08), Vector3(-0.04, 0.2, s * 0.19), 0.012, 0.012, 4)
	mk.tube("chrome", Vector3(0.58, 0.96, 0), Vector3(0.6, 0.94, 0), 0.08, 0.08, 10)
	mk.cyl("glass_blue", Vector3(0.615, 0.945, 0), 0.07, 0.008, 10, Vector3.RIGHT)
	mk.tube("steel_dark", Vector3(-0.1, 0.22, -0.1), Vector3(-0.18, 0.006, -0.3), 0.012, 0.01, 4)
	cols.append([Vector3(0, 0.56, 0), Vector3(2.0, 1.1, 0.28)])
	_s(info, "metal", 4.0)

static func _bicycle(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var r := 0.34
	var f := Vector3(0.53, r + 0.018, 0)
	var b := Vector3(-0.53, r + 0.018, 0)
	var m := "plastic_green"
	for c in [f, b]:
		PropsCatalog._ring(mk, "rubber", c, r, 0.017, 22)
		PropsCatalog._ring(mk, "steel", c, r - 0.024, 0.009, 22)
		mk.cyl("steel", c, 0.024, 0.07, 7, Vector3.BACK)
		for i in 14:
			var a := TAU * i / 14.0
			mk.tube("steel", c + Vector3(cos(a), sin(a), 0) * 0.02, c + Vector3(cos(a + 0.24), sin(a + 0.24), 0) * (r - 0.024), 0.0018, 0.0018, 3, false)
	# Diamond frame.
	var bb := Vector3(-0.04, 0.3, 0)
	var seat := Vector3(-0.2, 0.78, 0)
	var head := Vector3(0.36, 0.8, 0)
	var head_lo := Vector3(0.39, 0.66, 0)
	mk.tube(m, bb, seat, 0.017, 0.017, 6)
	mk.tube(m, seat + Vector3(0.008, -0.03, 0), head, 0.016, 0.016, 6)
	mk.tube(m, bb, head_lo, 0.019, 0.019, 6)
	mk.tube(m, head, head_lo, 0.022, 0.022, 6)
	for s in [-1.0, 1.0]:
		mk.tube(m, bb + Vector3(0, 0, s * 0.02), b + Vector3(0, 0, s * 0.04), 0.008, 0.008, 4)
		mk.tube(m, seat + Vector3(0, -0.05, s * 0.012), b + Vector3(0, 0, s * 0.04), 0.007, 0.007, 4)
		mk.tube("chrome", head_lo + Vector3(0, 0, s * 0.012), f + Vector3(0, 0, s * 0.04), 0.012, 0.008, 5)
		mk.tube("steel", b + Vector3(0, 0.02, s * 0.05), Vector3(-0.42, 0.74, s * 0.1), 0.005, 0.005, 3)
	# Saddle, bars, rack, crank and chain.
	mk.tube("chrome", seat, seat + Vector3(-0.02, 0.1, 0), 0.012, 0.012, 5)
	mk.box("leather", seat + Vector3(-0.03, 0.12, 0), Vector3(0.24, 0.04, 0.1), 0.016)
	mk.box("leather", seat + Vector3(0.1, 0.115, 0), Vector3(0.12, 0.03, 0.05), 0.01)
	mk.tube("chrome", head, head + Vector3(-0.01, 0.13, 0), 0.012, 0.012, 5)
	mk.tube("chrome", head + Vector3(-0.01, 0.13, -0.26), head + Vector3(-0.01, 0.13, 0.26), 0.011, 0.011, 5)
	for s in [-1.0, 1.0]:
		mk.tube("rubber", head + Vector3(-0.01, 0.13, s * 0.2), head + Vector3(-0.05, 0.14, s * 0.3), 0.016, 0.016, 5)
	mk.box("steel", Vector3(-0.53, 0.74, 0), Vector3(0.34, 0.012, 0.14))
	for z in [-0.05, 0.0, 0.05]:
		mk.box("steel_dark", Vector3(-0.53, 0.75, z), Vector3(0.34, 0.006, 0.012))
	mk.cyl("steel_dark", bb, 0.075, 0.012, 12, Vector3.BACK)
	mk.cyl("steel", bb, 0.025, 0.08, 6, Vector3.BACK)
	mk.tube("steel_dark", bb + Vector3(0, 0.075, 0.03), b + Vector3(0, 0.04, 0.03), 0.004, 0.004, 3)
	mk.tube("steel_dark", bb + Vector3(0, -0.075, 0.03), b + Vector3(0, -0.04, 0.03), 0.004, 0.004, 3)
	for s in [-1.0, 1.0]:
		var ped := bb + Vector3(s * 0.08, -s * 0.13, s * 0.06)
		mk.tube("steel", bb + Vector3(0, 0, s * 0.05), ped, 0.009, 0.009, 4)
		mk.box("polymer", ped + Vector3(0, 0, s * 0.045), Vector3(0.09, 0.02, 0.09), 0.003)
	cols.append([Vector3(0, 0.53, 0), Vector3(1.75, 1.05, 0.14)])
	_s(info, "metal", 1.0)

static func _fuel_tanker(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var l := 9.6
	var cy := 2.28
	var rx := 1.2
	var ry := 1.02
	# Oval tank: a cylinder squashed vertically, closed with domed ends.
	mk.push_at(Vector3(0, cy, 0), Vector3.ZERO, Vector3(1, ry / rx, 1))
	mk.cyl("metal_galv", Vector3.ZERO, rx, l, 22, Vector3.RIGHT)
	PropsCatalog._dome(mk, "metal_galv", Vector3(l * 0.5, 0, 0), rx, 0.42, Vector3.RIGHT, 22)
	PropsCatalog._dome(mk, "metal_galv", Vector3(-l * 0.5, 0, 0), rx, 0.42, Vector3.LEFT, 22)
	for k in 5:
		mk.cyl("steel_dark", Vector3(-l * 0.5 + (k + 0.5) * l / 5.0, 0, 0), rx + 0.016, 0.07, 22, Vector3.RIGHT)
	mk.pop()
	mk.box("paint_white", Vector3(1.6, cy + 0.2, 1.17), Vector3(0.34, 0.24, 0.004), 0.0, Vector3(-12, 0, 0))
	mk.box("warning_yellow", Vector3(1.6, cy + 0.2, 1.174), Vector3(0.22, 0.22, 0.004), 0.0, Vector3(-12, 0, 45))
	# Top hatches and catwalk.
	for k in 4:
		var x := -3.6 + k * 2.4
		mk.cyl("steel", Vector3(x, cy + ry + 0.05, 0), 0.32, 0.1, 12)
		mk.cyl("steel_dark", Vector3(x, cy + ry + 0.11, 0), 0.26, 0.03, 12)
		mk.box("steel_dark", Vector3(x, cy + ry + 0.14, 0), Vector3(0.08, 0.03, 0.26))
	for s in [-1.0, 1.0]:
		mk.box("metal_galv", Vector3(0, cy + ry + 0.07, s * 0.46), Vector3(l * 0.86, 0.025, 0.24))
		mk.tube("steel_dark", Vector3(-l * 0.43, cy + ry + 0.42, s * 0.56), Vector3(l * 0.43, cy + ry + 0.42, s * 0.56), 0.016, 0.016, 5)
		for k in 9:
			var x := -l * 0.43 + k * l * 0.86 / 8.0
			mk.tube("steel_dark", Vector3(x, cy + ry - 0.04, s * 0.56), Vector3(x, cy + ry + 0.42, s * 0.56), 0.012, 0.012, 4)
	# Rear ladder.
	for s in [-1.0, 1.0]:
		mk.tube("steel_dark", Vector3(-l * 0.5 - 0.5, 1.0, s * 0.22), Vector3(-l * 0.5 - 0.14, cy + ry + 0.16, s * 0.22), 0.016, 0.016, 5)
	for k in 9:
		var t := (k + 0.6) / 9.0
		var p := Vector3(lerpf(-l * 0.5 - 0.5, -l * 0.5 - 0.14, t), lerpf(1.0, cy + ry + 0.16, t), 0)
		mk.tube("steel_dark", p - Vector3(0, 0, 0.22), p + Vector3(0, 0, 0.22), 0.012, 0.012, 4)
	# Trailer frame, cradle straps, axles, underride guard and landing gear.
	for s in [-1.0, 1.0]:
		mk.box("steel_dark", Vector3(0, 1.08, s * 0.5), Vector3(l + 0.4, 0.2, 0.14))
	for k in 5:
		var x := -l * 0.5 + (k + 0.5) * l / 5.0
		mk.box("metal_grey", Vector3(x, 1.2, 0), Vector3(0.1, 0.16, 1.5))
	for x in [-2.9, -4.2]:
		_axle(mk, x, 0.54, 0.34, 1.26)
		PropsCatalog._wheel(mk, Vector3(x, 0.54, 0.66), 0.54, 0.3)
		PropsCatalog._wheel(mk, Vector3(x, 0.54, -0.66), 0.54, 0.3)
		mk.tube("steel_dark", Vector3(x, 0.54, -1.26), Vector3(x, 0.54, 1.26), 0.06, 0.06, 7)
		mk.box("steel_dark", Vector3(x, 0.84, 0), Vector3(0.24, 0.26, 1.2))
	for s in [-1.0, 1.0]:
		mk.box("rubber", Vector3(-3.55, 0.96, s * 1.22), Vector3(2.6, 0.04, 0.02))
		mk.box("metal_yellow", Vector3(2.3, 0.56, s * 0.54), Vector3(0.12, 0.92, 0.12), 0.012)
		mk.box("steel_dark", Vector3(2.3, 0.05, s * 0.54), Vector3(0.36, 0.1, 0.32))
		mk.box("light_red", Vector3(-5.18, 0.8, s * 0.92), Vector3(0.02, 0.1, 0.22))
	mk.tube("metal_yellow", Vector3(2.3, 0.56, -0.54), Vector3(2.3, 0.56, 0.54), 0.024, 0.024, 5)
	mk.tube("metal_yellow", Vector3(2.3, 0.94, -0.54), Vector3(2.3, 0.3, 0.54), 0.016, 0.016, 4)
	mk.box("steel_dark", Vector3(-5.18, 0.62, 0), Vector3(0.1, 0.12, 2.3))
	for s in [-1.0, 1.0]:
		mk.box("steel_dark", Vector3(-5.08, 0.84, s * 0.8), Vector3(0.1, 0.44, 0.1))
	mk.box("steel", Vector3(4.6, 1.0, 0), Vector3(0.9, 0.05, 1.3))
	mk.cyl("steel_dark", Vector3(4.6, 0.93, 0), 0.05, 0.14, 8)
	# Discharge pipes along the belly with a valve box.
	for z in [-0.72, -0.4, 0.4, 0.72]:
		mk.tube("metal_grey", Vector3(-1.2, 1.22, z), Vector3(1.6, 1.22, z), 0.05, 0.05, 6)
	mk.box("steel_dark", Vector3(0.1, 1.08, 1.1), Vector3(1.2, 0.34, 0.2), 0.012)
	for k in 4:
		mk.cyl("metal_red", Vector3(-0.3 + k * 0.28, 1.12, 1.21), 0.05, 0.02, 7, Vector3.BACK)
	cols.append([Vector3(0, cy, 0), Vector3(l + 0.7, ry * 1.86, rx * 1.9)])
	cols.append([Vector3(-0.2, 1.05, 0), Vector3(l + 0.4, 0.34, 2.0)])
	cols.append([Vector3(-3.55, 0.52, 0), Vector3(2.4, 1.04, 2.5)])
	for s in [-1.0, 1.0]:
		cols.append([Vector3(2.3, 0.5, s * 0.54), Vector3(0.2, 1.0, 0.2)])
	_s(info, "metal", 16.0)

static func _vehicle_chassis(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var y := 0.42
	for s in [-1.0, 1.0]:
		mk.box("rust", Vector3(0, y, s * 0.46), Vector3(4.2, 0.13, 0.08), 0.008)
		mk.box("steel_dark", Vector3(0, y + 0.07, s * 0.46), Vector3(4.2, 0.012, 0.1))
		mk.box("steel_dark", Vector3(0, y - 0.07, s * 0.46), Vector3(4.2, 0.012, 0.1))
	for x in [-1.8, -0.7, 0.3, 1.9]:
		mk.box("rust", Vector3(x, y, 0), Vector3(0.09, 0.1, 0.9))
	mk.tube("steel_dark", Vector3(-0.7, y - 0.04, 0.42), Vector3(0.3, y - 0.04, -0.42), 0.03, 0.03, 5)
	mk.tube("steel_dark", Vector3(-0.7, y - 0.04, -0.42), Vector3(0.3, y - 0.04, 0.42), 0.03, 0.03, 5)
	# Engine block, head, flywheel, gearbox and driveshaft.
	mk.box("steel_dark", Vector3(1.22, 0.66, 0), Vector3(0.62, 0.38, 0.42), 0.03)
	mk.box("metal_grey", Vector3(1.22, 0.89, 0), Vector3(0.58, 0.12, 0.32), 0.02)
	mk.box("rust", Vector3(1.22, 0.97, 0), Vector3(0.48, 0.05, 0.22), 0.012)
	for k in 4:
		mk.tube("rust", Vector3(1.0 + k * 0.15, 0.8, 0.21), Vector3(1.0 + k * 0.15, 0.68, 0.3), 0.02, 0.02, 5)
	mk.tube("rust", Vector3(0.95, 0.68, 0.3), Vector3(1.5, 0.68, 0.3), 0.03, 0.03, 6)
	mk.tube("rust", Vector3(0.95, 0.68, 0.3), Vector3(0.6, 0.34, 0.3), 0.028, 0.028, 6)
	mk.cyl("steel", Vector3(1.56, 0.62, 0), 0.13, 0.03, 12, Vector3.RIGHT)
	mk.cyl("steel_dark", Vector3(1.6, 0.62, 0), 0.05, 0.05, 8, Vector3.RIGHT)
	mk.tube("steel_dark", Vector3(0.9, 0.62, 0), Vector3(0.4, 0.5, 0), 0.15, 0.09, 8)
	mk.tube("steel", Vector3(0.4, 0.5, 0), Vector3(-1.36, 0.34, 0), 0.03, 0.03, 6)
	mk.cyl("steel_dark", Vector3(-0.5, 0.42, 0), 0.05, 0.03, 8, Vector3.RIGHT)
	# Axles, springs, brake drums, two remaining wheels; the rear rests on cinder blocks.
	var ax := [1.42, -1.42]
	mk.tube("steel_dark", Vector3(1.42, 0.3, -0.82), Vector3(1.42, 0.3, 0.82), 0.035, 0.035, 6)
	mk.tube("rust", Vector3(-1.42, 0.32, -0.82), Vector3(-1.42, 0.32, 0.82), 0.05, 0.05, 7)
	mk.sphere("steel_dark", Vector3(-1.42, 0.32, 0), Vector3(0.15, 0.14, 0.15))
	for x in ax:
		for s in [-1.0, 1.0]:
			for k in 3:
				mk.box("steel", Vector3(x, y - 0.1 - k * 0.012, s * 0.46), Vector3(0.8 - k * 0.2, 0.012, 0.06))
	PropsCatalog._wheel(mk, Vector3(1.42, 0.31, 0.78), 0.31, 0.2)
	PropsCatalog._wheel(mk, Vector3(1.42, 0.31, -0.78), 0.31, 0.2, Vector3.BACK, "rust")
	for s in [-1.0, 1.0]:
		mk.cyl("rust", Vector3(-1.42, 0.32, s * 0.76), 0.14, 0.08, 10, Vector3.BACK)
		mk.box("concrete_dark", Vector3(-1.42, 0.09, s * 0.62), Vector3(0.4, 0.18, 0.2), 0.006)
		mk.box("concrete", Vector3(-1.42, 0.2, s * 0.68), Vector3(0.34, 0.04, 0.18), 0.004)
	# Bare seat frame and a leftover exhaust.
	mk.box("steel", Vector3(-0.2, 0.56, 0.24), Vector3(0.42, 0.02, 0.4))
	mk.box("steel", Vector3(-0.42, 0.78, 0.24), Vector3(0.02, 0.46, 0.4), 0.0, Vector3(0, 0, 8))
	mk.tube("rust", Vector3(0.8, 0.34, -0.3), Vector3(-1.2, 0.3, -0.3), 0.032, 0.032, 6)
	mk.tube("rust", Vector3(-1.2, 0.3, -0.3), Vector3(-2.2, 0.36, -0.34), 0.06, 0.05, 7)
	cols.append([Vector3(0, 0.42, 0), Vector3(4.2, 0.2, 1.0)])
	cols.append([Vector3(1.22, 0.7, 0), Vector3(0.74, 0.62, 0.62)])
	cols.append([Vector3(1.42, 0.31, 0), Vector3(0.62, 0.62, 1.76)])
	cols.append([Vector3(-1.42, 0.2, 0), Vector3(0.42, 0.4, 1.52)])
	_s(info, "metal", 18.0)

static func _utility_trailer(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var l := 2.5
	var hw := 0.75
	var deck := 0.56
	mk.box("wood", Vector3(0, deck, 0), Vector3(l, 0.03, hw * 2.0))
	for k in 6:
		mk.box("wood_dark", Vector3(0, deck + 0.017, -hw + 0.13 + k * 0.25), Vector3(l, 0.004, 0.012))
	for s in [-1.0, 1.0]:
		mk.box("steel_dark", Vector3(0, deck - 0.05, s * hw), Vector3(l, 0.08, 0.05))
		mk.box("steel_dark", Vector3(s * l * 0.5, deck - 0.05, 0), Vector3(0.05, 0.08, hw * 2.0))
		mk.tube("metal_grey", Vector3(-l * 0.5, deck + 0.46, s * hw), Vector3(l * 0.5, deck + 0.46, s * hw), 0.02, 0.02, 6)
		mk.box("chainlink", Vector3(0, deck + 0.24, s * hw), Vector3(l, 0.44, 0.008))
		for k in 6:
			var x := -l * 0.5 + k * l / 5.0
			mk.tube("metal_grey", Vector3(x, deck, s * hw), Vector3(x, deck + 0.46, s * hw), 0.014, 0.014, 5)
		# Fender above each wheel.
		for j in 5:
			var a0 := PI * j / 5.0
			var a1 := PI * (j + 1) / 5.0
			mk.box("metal_black", Vector3(cos((a0 + a1) * 0.5) * 0.38, 0.32 + sin((a0 + a1) * 0.5) * 0.38, s * (hw + 0.09)), Vector3(0.26, 0.012, 0.2), 0.0, Vector3(0, 0, rad_to_deg((a0 + a1) * 0.5) - 90.0))
		PropsCatalog._wheel(mk, Vector3(0, 0.3, s * (hw + 0.09)), 0.3, 0.17)
		mk.box("light_red", Vector3(-l * 0.5 - 0.03, deck - 0.03, s * (hw - 0.1)), Vector3(0.012, 0.05, 0.14))
		# Leaf spring.
		for k in 3:
			mk.box("steel", Vector3(0, deck - 0.13 - k * 0.014, s * (hw - 0.06)), Vector3(0.8 - k * 0.22, 0.012, 0.05))
	mk.tube("steel_dark", Vector3(0, 0.3, -hw - 0.05), Vector3(0, 0.3, hw + 0.05), 0.03, 0.03, 6)
	# Hinged ramp gate at the rear.
	mk.tube("metal_grey", Vector3(-l * 0.5, deck + 0.46, -hw), Vector3(-l * 0.5, deck + 0.46, hw), 0.02, 0.02, 6)
	mk.box("chainlink", Vector3(-l * 0.5, deck + 0.24, 0), Vector3(0.008, 0.44, hw * 2.0))
	mk.tube("metal_grey", Vector3(-l * 0.5, deck + 0.02, -hw), Vector3(-l * 0.5, deck + 0.02, hw), 0.016, 0.016, 5)
	# Front rail, V-tongue, coupler and jack stand.
	mk.tube("metal_grey", Vector3(l * 0.5, deck + 0.46, -hw), Vector3(l * 0.5, deck + 0.46, hw), 0.02, 0.02, 6)
	mk.box("chainlink", Vector3(l * 0.5, deck + 0.24, 0), Vector3(0.008, 0.44, hw * 2.0))
	var nose := Vector3(l * 0.5 + 1.08, deck - 0.04, 0)
	for s in [-1.0, 1.0]:
		mk.box("steel_dark", (Vector3(l * 0.5, deck - 0.05, s * hw * 0.82) + nose) * 0.5, Vector3(1.48, 0.07, 0.05), 0.0, Vector3(0, s * rad_to_deg(atan2(hw * 0.82, 1.08)), 0))
	mk.box("steel_dark", Vector3(nose.x + 0.08, deck - 0.03, 0), Vector3(0.28, 0.08, 0.09), 0.012)
	mk.sphere("steel", Vector3(nose.x + 0.2, deck - 0.05, 0), Vector3(0.05, 0.04, 0.05))
	mk.tube("metal_yellow", Vector3(nose.x - 0.3, deck + 0.14, 0.05), Vector3(nose.x - 0.3, 0.1, 0.05), 0.026, 0.026, 6)
	mk.tube("steel", Vector3(nose.x - 0.3, 0.14, 0.05), Vector3(nose.x - 0.3, 0.05, 0.05), 0.014, 0.014, 5)
	mk.box("steel_dark", Vector3(nose.x - 0.3, 0.018, 0.05), Vector3(0.16, 0.036, 0.16))
	mk.tube("steel", Vector3(nose.x - 0.3, deck + 0.14, 0.05), Vector3(nose.x - 0.2, deck + 0.14, 0.15), 0.008, 0.008, 4)
	cols.append([Vector3(0, deck - 0.03, 0), Vector3(l, 0.1, hw * 2.0)])
	for s in [-1.0, 1.0]:
		cols.append([Vector3(0, deck + 0.24, s * hw), Vector3(l, 0.5, 0.05)])
		cols.append([Vector3(0, 0.3, s * (hw + 0.09)), Vector3(0.6, 0.6, 0.18)])
		cols.append([Vector3(s * l * 0.5, deck + 0.24, 0), Vector3(0.05, 0.5, hw * 2.0)])
	cols.append([Vector3(l * 0.5 + 0.56, deck - 0.04, 0), Vector3(1.1, 0.1, 0.5)])
	_s(info, "metal", 2.0)
