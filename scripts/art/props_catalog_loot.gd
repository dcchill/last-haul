@tool
class_name PropsCatalogLoot
extends RefCounted
## Catalog props that hold loot. Same conventions as PropsCatalog: origin on the floor, front
## faces +Z, wall-mounted pieces have their back at z = 0.

static func draw(kind: String, mk: MeshKit, cols: Array, info: Dictionary) -> bool:
	match kind:
		"metal_crate": _metal_crate(mk, cols, info)
		"ammo_box": _ammo_box(mk, cols, info)
		"medical_case": _medical_case(mk, cols, info)
		"first_aid_cabinet": _first_aid_cabinet(mk, cols, info)
		"pharma_case": _pharma_case(mk, cols, info)
		"tool_chest": _tool_chest(mk, cols, info)
		"duffel_bag": _duffel_bag(mk, cols, info)
		"backpack": _backpack(mk, cols, info)
		"suitcase": _suitcase(mk, cols, info)
		"wall_safe": _wall_safe(mk, cols, info)
		"cash_register": _cash_register(mk, cols, info)
		"cash_drawer": _cash_drawer(mk, cols, info)
		"electronics_case": _electronics_case(mk, cols, info)
		"computer_tower": _computer_tower(mk, cols, info)
		"food_box": _food_box(mk, cols, info)
		"food_cooler": _food_cooler(mk, cols, info)
		"pantry_cabinet": _pantry_cabinet(mk, cols, info)
		"buried_cache": _buried_cache(mk, cols, info)
		"wall_compartment": _wall_compartment(mk, cols, info)
		"weapon_case": _weapon_case(mk, cols, info)
		"research_case": _research_case(mk, cols, info)
		"high_security_container": _high_security_container(mk, cols, info)
		_:
			return false
	return true

static func _s(info: Dictionary, surface: String, pen: float) -> void:
	info.surface = surface
	info.pen = pen

## Hard carrying case lying flat: shell, lid seam, front latches and a folding handle.
static func _hard_case(mk: MeshKit, shell: String, size: Vector3, latches: int, latch_mat := "steel") -> void:
	var seam := size.y * 0.58
	mk.box(shell, Vector3(0, seam * 0.5, 0), Vector3(size.x, seam, size.z), 0.012)
	mk.box(shell, Vector3(0, seam + (size.y - seam) * 0.5, 0), Vector3(size.x, size.y - seam, size.z), 0.014)
	mk.box("steel_dark", Vector3(0, seam, 0), Vector3(size.x + 0.004, 0.006, size.z + 0.004))
	for i in latches:
		var x := (float(i) + 0.5) / latches * size.x * 0.8 - size.x * 0.4
		if latches == 2:
			x = (-0.3 if i == 0 else 0.3) * size.x
		mk.box(latch_mat, Vector3(x, seam, size.z * 0.5 + 0.007), Vector3(0.05, 0.055, 0.014), 0.003)
		mk.box("steel_dark", Vector3(x, seam + 0.012, size.z * 0.5 + 0.016), Vector3(0.026, 0.012, 0.005))
	for x in [-0.07, 0.07]:
		mk.box("steel_dark", Vector3(x, seam - 0.02, size.z * 0.5 + 0.008), Vector3(0.024, 0.024, 0.018))
	mk.tube("polymer", Vector3(-0.08, seam - 0.042, size.z * 0.5 + 0.03), Vector3(0.08, seam - 0.042, size.z * 0.5 + 0.03), 0.012, 0.012, 6)
	for x in [-0.08, 0.08]:
		mk.tube("polymer", Vector3(x, seam - 0.024, size.z * 0.5 + 0.012), Vector3(x, seam - 0.042, size.z * 0.5 + 0.03), 0.007, 0.007, 4)

static func _metal_crate(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var w := 1.3
	var d := 0.9
	var h := 0.72
	var m := "metal_grey"
	mk.box(m, Vector3(0, 0.1 + h * 0.5, 0), Vector3(w, h, d), 0.008)
	for k in 7:
		var x := -w * 0.5 + 0.13 + k * (w - 0.26) / 6.0
		for s in [-1.0, 1.0]:
			mk.box(m, Vector3(x, 0.1 + h * 0.45, s * (d * 0.5 + 0.008)), Vector3(0.05, h * 0.74, 0.016), 0.004)
	for k in 4:
		var z := -d * 0.5 + 0.15 + k * (d - 0.3) / 3.0
		for s in [-1.0, 1.0]:
			mk.box(m, Vector3(s * (w * 0.5 + 0.008), 0.1 + h * 0.45, z), Vector3(0.016, h * 0.74, 0.05), 0.004)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			mk.box("steel_dark", Vector3(sx * (w * 0.5 - 0.02), 0.1 + h * 0.5, sz * (d * 0.5 - 0.02)), Vector3(0.09, h + 0.03, 0.09), 0.006)
	for s in [-1.0, 1.0]:
		mk.box("steel_dark", Vector3(s * 0.4, 0.05, 0), Vector3(0.14, 0.1, d + 0.02), 0.006)
	mk.box("steel_dark", Vector3(0, 0.11, 0), Vector3(w + 0.02, 0.03, d + 0.02))
	mk.box(m, Vector3(0, 0.1 + h + 0.03, 0), Vector3(w + 0.04, 0.06, d + 0.04), 0.008)
	mk.box("steel_dark", Vector3(0, 0.1 + h + 0.002, 0), Vector3(w + 0.03, 0.008, d + 0.03))
	for s in [-1.0, 1.0]:
		mk.box("steel", Vector3(s * 0.34, 0.1 + h - 0.015, d * 0.5 + 0.03), Vector3(0.11, 0.13, 0.024), 0.004)
		mk.box("steel_dark", Vector3(s * 0.34, 0.1 + h + 0.02, d * 0.5 + 0.044), Vector3(0.06, 0.03, 0.01))
		mk.tube("steel", Vector3(s * (w * 0.5 + 0.034), 0.56, -0.13), Vector3(s * (w * 0.5 + 0.034), 0.56, 0.13), 0.012, 0.012, 5)
	mk.box("warning_yellow", Vector3(0.0, 0.46, d * 0.5 + 0.018), Vector3(0.28, 0.14, 0.003))
	mk.box("rust", Vector3(-0.4, 0.18, d * 0.5 + 0.018), Vector3(0.34, 0.05, 0.003))
	cols.append([Vector3(0, (0.1 + h + 0.06) * 0.5, 0), Vector3(w + 0.04, 0.1 + h + 0.06, d + 0.06)])
	_s(info, "metal", 30.0)

static func _ammo_box(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	PropsCatalogField._ammo_can(mk, Vector3.ZERO, 1.15)
	for x in [-0.07, 0.07]:
		mk.tube("steel", Vector3(x, 0.218, 0), Vector3(x, 0.232, 0), 0.006, 0.006, 4)
	mk.tube("steel", Vector3(-0.07, 0.235, 0), Vector3(0.07, 0.235, 0), 0.008, 0.008, 5)
	cols.append([Vector3(0, 0.11, 0), Vector3(0.36, 0.22, 0.2)])
	_s(info, "metal", 6.0)

static func _medical_case(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var size := Vector3(0.56, 0.24, 0.36)
	_hard_case(mk, "plastic_white", size, 2)
	mk.box("medical_red", Vector3(0, 0.2, size.z * 0.5 + 0.002), Vector3(0.12, 0.034, 0.003))
	mk.box("medical_red", Vector3(0, 0.2, size.z * 0.5 + 0.002), Vector3(0.034, 0.06, 0.003))
	mk.box("medical_red", Vector3(0, 0.243, 0.0), Vector3(0.2, 0.004, 0.06))
	mk.box("medical_red", Vector3(0, 0.243, 0.0), Vector3(0.06, 0.004, 0.2))
	for s in [-1.0, 1.0]:
		mk.box("plastic_grey", Vector3(s * (size.x * 0.5 - 0.02), 0.12, size.z * 0.5 - 0.02), Vector3(0.05, 0.245, 0.05), 0.006)
		mk.box("plastic_grey", Vector3(s * (size.x * 0.5 - 0.02), 0.12, -size.z * 0.5 + 0.02), Vector3(0.05, 0.245, 0.05), 0.006)
	cols.append([Vector3(0, 0.12, 0), Vector3(size.x, size.y, size.z + 0.04)])
	_s(info, "wood", 2.0)

static func _first_aid_cabinet(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var w := 0.46
	var h := 0.56
	mk.box("metal_white", Vector3(0, h * 0.5, 0.07), Vector3(w, h, 0.14), 0.008)
	mk.box("metal_white", Vector3(0, h * 0.5, 0.15), Vector3(w - 0.02, h - 0.02, 0.018), 0.004)
	mk.box("steel_dark", Vector3(0, h * 0.5, 0.142), Vector3(w + 0.002, h + 0.002, 0.003))
	mk.box("plastic_green", Vector3(0, 0.32, 0.161), Vector3(0.22, 0.22, 0.003), 0.003)
	mk.box("paint_white", Vector3(0, 0.32, 0.164), Vector3(0.16, 0.05, 0.002))
	mk.box("paint_white", Vector3(0, 0.32, 0.164), Vector3(0.05, 0.16, 0.002))
	mk.box("paper", Vector3(0, 0.1, 0.161), Vector3(0.22, 0.06, 0.002))
	for y in [0.1, 0.46]:
		mk.cyl("steel", Vector3(-w * 0.5 + 0.005, y, 0.152), 0.008, 0.05, 6)
	mk.box("steel", Vector3(w * 0.5 - 0.04, 0.28, 0.166), Vector3(0.024, 0.08, 0.014), 0.003)
	mk.cyl("polymer", Vector3(w * 0.5 - 0.04, 0.3, 0.175), 0.008, 0.005, 6, Vector3.BACK)
	cols.append([Vector3(0, h * 0.5, 0.08), Vector3(w, h, 0.16)])
	_s(info, "metal", 3.0)

static func _pharma_case(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var w := 0.62
	var d := 0.42
	mk.box("plastic_white", Vector3(0, 0.15, 0), Vector3(w, 0.3, d), 0.022)
	mk.box("plastic_blue", Vector3(0, 0.05, 0), Vector3(w + 0.006, 0.05, d + 0.006), 0.008)
	mk.box("plastic_blue", Vector3(0, 0.355, 0), Vector3(w + 0.03, 0.09, d + 0.03), 0.022)
	mk.box("rubber", Vector3(0, 0.305, 0), Vector3(w + 0.012, 0.012, d + 0.012))
	mk.box("plastic_white", Vector3(0, 0.403, 0), Vector3(w - 0.14, 0.012, d - 0.12), 0.004)
	for s in [-1.0, 1.0]:
		mk.box("steel", Vector3(s * 0.2, 0.31, d * 0.5 + 0.018), Vector3(0.07, 0.11, 0.016), 0.004)
		mk.box("steel_dark", Vector3(s * 0.2, 0.345, d * 0.5 + 0.028), Vector3(0.05, 0.016, 0.008))
		mk.tube("polymer", Vector3(s * (w * 0.5 + 0.02), 0.2, -0.09), Vector3(s * (w * 0.5 + 0.02), 0.2, 0.09), 0.012, 0.012, 5)
		for z in [-0.09, 0.09]:
			mk.tube("polymer", Vector3(s * (w * 0.5), 0.2, z), Vector3(s * (w * 0.5 + 0.02), 0.2, z), 0.01, 0.01, 4)
	mk.box("polymer", Vector3(0, 0.17, d * 0.5 + 0.002), Vector3(0.16, 0.09, 0.006), 0.002)
	mk.box("screen", Vector3(0, 0.175, d * 0.5 + 0.006), Vector3(0.12, 0.05, 0.003))
	mk.cyl("light_green", Vector3(0.06, 0.135, d * 0.5 + 0.006), 0.005, 0.004, 5, Vector3.BACK)
	cols.append([Vector3(0, 0.2, 0), Vector3(w + 0.03, 0.4, d + 0.05)])
	_s(info, "wood", 3.0)

static func _tool_chest(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var b := "metal_blue"
	var w := 1.04
	var d := 0.5
	# Roll cab.
	mk.box(b, Vector3(0, 0.51, 0), Vector3(w, 0.76, d), 0.01)
	var heights := [0.21, 0.15, 0.12, 0.09, 0.09, 0.09]
	var y := 0.15
	for i in 6:
		var h: float = heights[i]
		mk.box(b, Vector3(-0.17, y + h * 0.5, d * 0.5 + 0.007), Vector3(0.66, h - 0.008, 0.014), 0.003)
		mk.box("steel", Vector3(-0.17, y + h - 0.022, d * 0.5 + 0.022), Vector3(0.56, 0.014, 0.016), 0.004)
		y += h
	for i in 2:
		var h := 0.37
		mk.box(b, Vector3(0.34, 0.15 + i * h + h * 0.5, d * 0.5 + 0.007), Vector3(0.32, h - 0.008, 0.014), 0.003)
		mk.box("steel", Vector3(0.34, 0.15 + i * h + h - 0.03, d * 0.5 + 0.022), Vector3(0.24, 0.014, 0.016), 0.004)
	mk.box("steel_dark", Vector3(0, 0.89, 0), Vector3(w + 0.03, 0.02, d + 0.03), 0.004)
	# Top chest with a hinged lid.
	mk.box(b, Vector3(0, 1.03, -0.02), Vector3(w - 0.04, 0.24, d - 0.06), 0.008)
	for k in 3:
		mk.box(b, Vector3(-0.3 + k * 0.3, 1.0, d * 0.5 - 0.043), Vector3(0.28, 0.13, 0.012), 0.003)
		mk.box("steel", Vector3(-0.3 + k * 0.3, 1.04, d * 0.5 - 0.032), Vector3(0.18, 0.012, 0.012), 0.003)
	mk.box("steel_dark", Vector3(0, 1.153, -0.02), Vector3(w - 0.03, 0.006, d - 0.05))
	mk.box(b, Vector3(0, 1.2, -0.02), Vector3(w - 0.02, 0.09, d - 0.04), 0.014)
	mk.box("rubber", Vector3(0, 1.248, -0.02), Vector3(w - 0.14, 0.006, d - 0.14))
	mk.box("steel", Vector3(0, 1.17, d * 0.5 - 0.022), Vector3(0.1, 0.05, 0.012), 0.003)
	# Side handle and casters.
	mk.tube("steel", Vector3(-w * 0.5 - 0.06, 0.82, -0.16), Vector3(-w * 0.5 - 0.06, 0.82, 0.16), 0.014, 0.014, 6)
	for z in [-0.16, 0.16]:
		mk.tube("steel", Vector3(-w * 0.5, 0.82, z), Vector3(-w * 0.5 - 0.06, 0.82, z), 0.012, 0.012, 5)
	for x in [-0.44, 0.44]:
		for z in [-0.18, 0.18]:
			PropsCatalog._caster(mk, Vector3(x, 0.135, z), 0.055)
	mk.box("rust", Vector3(0.28, 0.17, d * 0.5 + 0.015), Vector3(0.22, 0.03, 0.002))
	cols.append([Vector3(0, 0.46, 0), Vector3(w + 0.03, 0.92, d + 0.05)])
	cols.append([Vector3(0, 1.08, -0.02), Vector3(w - 0.02, 0.34, d - 0.04)])
	_s(info, "metal", 18.0)

static func _duffel_bag(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var r := 0.17
	var l := 0.86
	var c := Vector3(0, r, 0)
	var m := "fabric_olive"
	mk.push_at(c, Vector3.ZERO, Vector3(1, 0.96, 1.18))
	mk.tube(m, Vector3(-l * 0.5, 0, 0), Vector3(l * 0.5, 0, 0), r, r, 12)
	PropsCatalog._dome(mk, m, Vector3(l * 0.5, 0, 0), r, 0.09, Vector3.RIGHT, 12)
	PropsCatalog._dome(mk, m, Vector3(-l * 0.5, 0, 0), r, 0.09, Vector3.LEFT, 12)
	for s in [-1.0, 1.0]:
		mk.cyl("leather", Vector3(s * l * 0.5, 0, 0), r + 0.004, 0.022, 12, Vector3.RIGHT)
		mk.cyl("fabric_tan", Vector3(s * 0.2, 0, 0), r + 0.004, 0.05, 12, Vector3.RIGHT)
	mk.pop()
	# Zipper along the top.
	mk.box("polymer", Vector3(0, r * 1.92, 0), Vector3(l * 0.86, 0.008, 0.024))
	mk.box("steel", Vector3(0.22, r * 1.95, 0), Vector3(0.024, 0.012, 0.018), 0.002)
	mk.box("steel", Vector3(0.24, r * 1.94, 0.018), Vector3(0.012, 0.004, 0.03))
	# Carry handles and a shoulder strap draped to the floor.
	for s in [-1.0, 1.0]:
		var side: float = s * 0.15
		mk.tube("fabric_tan", Vector3(-0.2, r * 1.86, side), Vector3(-0.08, r * 2.14, side * 0.3), 0.012, 0.012, 4)
		mk.tube("fabric_tan", Vector3(0.2, r * 1.86, side), Vector3(0.08, r * 2.14, side * 0.3), 0.012, 0.012, 4)
		mk.tube("fabric_tan", Vector3(-0.08, r * 2.14, side * 0.3), Vector3(0.08, r * 2.14, side * 0.3), 0.012, 0.012, 4)
	mk.box("leather", Vector3(0, r * 2.14, 0.0), Vector3(0.14, 0.024, 0.08), 0.006)
	mk.tube("fabric_tan", Vector3(0.42, r * 1.4, 0.16), Vector3(0.28, 0.012, 0.36), 0.012, 0.012, 4)
	mk.tube("fabric_tan", Vector3(0.28, 0.012, 0.36), Vector3(-0.3, 0.012, 0.38), 0.012, 0.012, 4)
	mk.tube("fabric_tan", Vector3(-0.3, 0.012, 0.38), Vector3(-0.42, r * 1.4, 0.16), 0.012, 0.012, 4)
	mk.box("fabric_tan", Vector3(0.0, r, r * 1.14), Vector3(0.3, 0.16, 0.022), 0.006)
	cols.append([Vector3(0, r, 0), Vector3(l + 0.16, r * 2.0, r * 2.3)])
	_s(info, "wood", 1.0)

static func _backpack(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var m := "fabric_green"
	mk.box(m, Vector3(0, 0.27, -0.015), Vector3(0.36, 0.46, 0.2), 0.05)
	mk.box("fabric_olive", Vector3(0, 0.46, -0.01), Vector3(0.33, 0.1, 0.19), 0.04)
	# Top flap with buckles.
	mk.box("fabric_olive", Vector3(0, 0.51, 0.0), Vector3(0.37, 0.07, 0.23), 0.03)
	mk.box("fabric_olive", Vector3(0, 0.44, 0.105), Vector3(0.3, 0.14, 0.022), 0.008, Vector3(-6, 0, 0))
	for s in [-1.0, 1.0]:
		mk.box("leather", Vector3(s * 0.09, 0.38, 0.113), Vector3(0.028, 0.2, 0.006))
		mk.box("steel", Vector3(s * 0.09, 0.34, 0.118), Vector3(0.042, 0.03, 0.006), 0.002)
	# Front and side pockets.
	mk.box("fabric_olive", Vector3(0, 0.16, 0.1), Vector3(0.28, 0.2, 0.07), 0.024)
	mk.box("polymer", Vector3(0, 0.235, 0.135), Vector3(0.22, 0.006, 0.006))
	mk.box("steel", Vector3(0.08, 0.232, 0.138), Vector3(0.016, 0.018, 0.005))
	for s in [-1.0, 1.0]:
		mk.box("fabric_olive", Vector3(s * 0.198, 0.15, -0.01), Vector3(0.05, 0.2, 0.14), 0.016)
		mk.box("leather", Vector3(s * 0.2, 0.3, -0.01), Vector3(0.012, 0.022, 0.15))
	# Rear pad, straps, grab loop and a rolled mat.
	mk.box("fabric_grey", Vector3(0, 0.28, -0.125), Vector3(0.3, 0.38, 0.03), 0.012)
	for s in [-1.0, 1.0]:
		mk.tube("polymer", Vector3(s * 0.11, 0.47, -0.135), Vector3(s * 0.13, 0.25, -0.18), 0.02, 0.02, 4)
		mk.tube("polymer", Vector3(s * 0.13, 0.25, -0.18), Vector3(s * 0.13, 0.07, -0.13), 0.014, 0.014, 4)
	mk.tube("leather", Vector3(-0.05, 0.545, -0.08), Vector3(0, 0.585, -0.08), 0.008, 0.008, 4)
	mk.tube("leather", Vector3(0.05, 0.545, -0.08), Vector3(0, 0.585, -0.08), 0.008, 0.008, 4)
	mk.cyl("fabric_tan", Vector3(0, 0.03, 0.0), 0.05, 0.34, 9, Vector3.RIGHT)
	cols.append([Vector3(0, 0.28, 0), Vector3(0.42, 0.56, 0.34)])
	_s(info, "wood", 0.5)

static func _suitcase(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var w := 0.46
	var h := 0.62
	var d := 0.26
	var y0 := 0.06
	mk.box("plastic_blue", Vector3(0, y0 + h * 0.5, 0), Vector3(w, h, d), 0.035)
	mk.box("steel_dark", Vector3(0, y0 + h * 0.5, 0), Vector3(w + 0.004, h + 0.004, 0.012))
	for s in [-1.0, 1.0]:
		for k in 5:
			mk.box("plastic_blue", Vector3(-0.16 + k * 0.08, y0 + h * 0.5, s * (d * 0.5 + 0.004)), Vector3(0.036, h - 0.1, 0.01), 0.004)
		mk.box("polymer", Vector3(s * (w * 0.5 - 0.04), 0.03, -d * 0.5 + 0.03), Vector3(0.05, 0.03, 0.05), 0.006)
		mk.cyl("rubber", Vector3(s * (w * 0.5 - 0.04), 0.028, -d * 0.5 + 0.03), 0.028, 0.03, 8, Vector3.RIGHT)
		mk.box("polymer", Vector3(s * (w * 0.5 - 0.04), 0.03, d * 0.5 - 0.03), Vector3(0.05, 0.03, 0.05), 0.006)
		mk.cyl("rubber", Vector3(s * (w * 0.5 - 0.04), 0.028, d * 0.5 - 0.03), 0.028, 0.03, 8, Vector3.RIGHT)
		mk.box("steel", Vector3(s * 0.13, y0 + h + 0.004, d * 0.5 - 0.08), Vector3(0.05, 0.012, 0.03), 0.003)
		mk.tube("steel", Vector3(s * 0.08, y0 + h, -d * 0.5 + 0.03), Vector3(s * 0.08, y0 + h + 0.26, -d * 0.5 + 0.03), 0.01, 0.01, 5)
	mk.box("polymer", Vector3(0, y0 + h + 0.27, -d * 0.5 + 0.03), Vector3(0.21, 0.034, 0.036), 0.008)
	mk.box("polymer", Vector3(0, y0 + h + 0.018, 0.02), Vector3(0.14, 0.022, 0.024), 0.006)
	mk.box("paper", Vector3(0.1, y0 + h * 0.64, d * 0.5 + 0.012), Vector3(0.09, 0.06, 0.002), 0.0, Vector3(0, 0, -7))
	cols.append([Vector3(0, (y0 + h) * 0.5, 0), Vector3(w, y0 + h, d + 0.02)])
	_s(info, "wood", 2.0)

static func _wall_safe(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var w := 0.46
	var h := 0.5
	mk.box("metal_grey", Vector3(0, h * 0.5, 0.08), Vector3(w, h, 0.16), 0.008)
	mk.box("steel_dark", Vector3(0, h * 0.5, 0.15), Vector3(w + 0.06, h + 0.06, 0.016), 0.004)
	mk.box("metal_grey", Vector3(0, h * 0.5, 0.18), Vector3(w - 0.04, h - 0.04, 0.05), 0.008)
	mk.box("steel_dark", Vector3(0, h * 0.5, 0.206), Vector3(w - 0.11, h - 0.11, 0.004))
	for y in [0.1, 0.4]:
		mk.cyl("steel", Vector3(-w * 0.5 + 0.015, y, 0.18), 0.02, 0.09, 7)
	mk.cyl("steel", Vector3(0.0, 0.3, 0.215), 0.08, 0.016, 14, Vector3.BACK)
	mk.cyl("polymer", Vector3(0.0, 0.3, 0.228), 0.058, 0.02, 12, Vector3.BACK)
	for k in 12:
		var a := TAU * k / 12.0
		mk.box("paint_white", Vector3(cos(a) * 0.068, 0.3 + sin(a) * 0.068, 0.224), Vector3(0.004, 0.01, 0.002), 0.0, Vector3(0, 0, rad_to_deg(a) + 90.0))
	mk.box("chrome", Vector3(0, 0.3, 0.24), Vector3(0.014, 0.05, 0.012))
	mk.cyl("steel", Vector3(0.0, 0.135, 0.22), 0.026, 0.03, 8, Vector3.BACK)
	mk.box("chrome", Vector3(0.05, 0.135, 0.242), Vector3(0.12, 0.022, 0.016), 0.005)
	for x in [-0.17, 0.17]:
		for y in [0.075, 0.425]:
			mk.cyl("steel", Vector3(x, y, 0.207), 0.009, 0.006, 6, Vector3.BACK)
	cols.append([Vector3(0, h * 0.5, 0.105), Vector3(w + 0.06, h + 0.06, 0.21)])
	_s(info, "metal", 60.0)

static func _cash_register(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var m := "plastic_grey"
	mk.box("polymer", Vector3(0, 0.05, 0), Vector3(0.42, 0.1, 0.44), 0.006)
	mk.box("steel_dark", Vector3(0, 0.055, 0.222), Vector3(0.38, 0.076, 0.006))
	mk.box("steel", Vector3(0, 0.055, 0.228), Vector3(0.08, 0.018, 0.008), 0.002)
	mk.push_at(Vector3.ZERO, Vector3(0, -90, 0))
	mk.extrude(m, PackedVector2Array([Vector2(0.2, 0.1), Vector2(0.2, 0.15), Vector2(-0.02, 0.26), Vector2(-0.2, 0.27), Vector2(-0.2, 0.1)]), 0.4)
	mk.pop()
	mk.push_at(Vector3(0, 0.205, 0.1), Vector3(-63, 0, 0))
	mk.box("polymer", Vector3.ZERO, Vector3(0.36, 0.22, 0.004))
	for r in 4:
		for c in 7:
			var mat := "plastic_white" if c < 5 else ("plastic_red" if r == 0 else "plastic_yellow")
			mk.box(mat, Vector3(-0.15 + c * 0.05, 0.075 - r * 0.05, 0.008), Vector3(0.04, 0.04, 0.012), 0.002)
	mk.pop()
	mk.box("polymer", Vector3(-0.08, 0.34, -0.08), Vector3(0.22, 0.13, 0.06), 0.006, Vector3(-8, 0, 0))
	mk.box("screen", Vector3(-0.08, 0.345, -0.048), Vector3(0.18, 0.06, 0.003), 0.0, Vector3(-8, 0, 0))
	mk.box("polymer", Vector3(-0.08, 0.29, -0.08), Vector3(0.05, 0.04, 0.04))
	mk.box(m, Vector3(0.13, 0.3, -0.12), Vector3(0.12, 0.08, 0.14), 0.01)
	mk.box("polymer", Vector3(0.13, 0.342, -0.08), Vector3(0.09, 0.004, 0.012))
	mk.box("paper", Vector3(0.13, 0.385, -0.09), Vector3(0.07, 0.09, 0.003), 0.0, Vector3(-14, 0, 0))
	cols.append([Vector3(0, 0.15, 0), Vector3(0.42, 0.3, 0.44)])
	_s(info, "metal", 5.0)

static func _cash_drawer(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var w := 0.42
	mk.box("metal_black", Vector3(0, 0.05, -0.06), Vector3(w, 0.1, 0.32), 0.005)
	# Drawer pulled partway out, with its bill slots and coin cups.
	var open := 0.16
	mk.box("steel_dark", Vector3(0, 0.05, open), Vector3(w - 0.03, 0.07, 0.32))
	mk.box("polymer", Vector3(0, 0.083, open), Vector3(w - 0.05, 0.006, 0.3))
	mk.box("metal_black", Vector3(0, 0.05, open + 0.165), Vector3(w - 0.01, 0.09, 0.016), 0.003)
	mk.box("steel", Vector3(0, 0.05, open + 0.176), Vector3(0.1, 0.014, 0.006), 0.002)
	for k in 5:
		mk.box("metal_black", Vector3(-0.16 + k * 0.08, 0.092, open + 0.03), Vector3(0.006, 0.014, 0.16))
	for k in 2:
		mk.box("paper", Vector3(-0.12 + k * 0.08, 0.1, open + 0.035), Vector3(0.06, 0.012, 0.14), 0.0, Vector3(0, k * 5.0, 0))
	for k in 4:
		var x := -0.14 + k * 0.094
		mk.cyl("polymer", Vector3(x, 0.09, open - 0.095), 0.036, 0.012, 9)
		mk.cyl("brass" if k % 2 == 0 else "steel", Vector3(x, 0.094, open - 0.095), 0.024, 0.008, 8)
	cols.append([Vector3(0, 0.05, 0.05), Vector3(w, 0.1, 0.54)])
	_s(info, "metal", 4.0)

static func _electronics_case(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var size := Vector3(0.52, 0.22, 0.38)
	_hard_case(mk, "polymer", size, 2, "metal_yellow")
	for k in 6:
		mk.box("plastic_grey", Vector3(-0.2 + k * 0.08, 0.222, 0), Vector3(0.024, 0.006, size.z - 0.08), 0.002)
	for k in 3:
		mk.box("plastic_grey", Vector3(0, 0.07 + k * 0.016, size.z * 0.5 + 0.002), Vector3(0.22, 0.006, 0.004))
	mk.cyl("metal_yellow", Vector3(-size.x * 0.5 + 0.055, 0.13, size.z * 0.5 + 0.004), 0.02, 0.008, 8, Vector3.BACK)
	mk.box("paper", Vector3(0.17, 0.2, 0.0), Vector3(0.1, 0.002, 0.14))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			mk.box("steel_dark", Vector3(sx * (size.x * 0.5 - 0.016), size.y * 0.5, sz * (size.z * 0.5 - 0.016)), Vector3(0.042, size.y + 0.006, 0.042), 0.006)
	cols.append([Vector3(0, 0.11, 0), Vector3(size.x, size.y, size.z + 0.04)])
	_s(info, "wood", 3.0)

static func _computer_tower(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var m := "polymer_tan"
	var w := 0.19
	var h := 0.44
	var d := 0.44
	mk.box(m, Vector3(0, h * 0.5 + 0.012, 0), Vector3(w, h, d), 0.008)
	for x in [-0.07, 0.07]:
		for z in [-0.17, 0.17]:
			mk.box("rubber", Vector3(x, 0.006, z), Vector3(0.03, 0.012, 0.03))
	mk.box("plastic_grey", Vector3(0, h * 0.5 + 0.012, d * 0.5 + 0.006), Vector3(w - 0.006, h - 0.006, 0.012), 0.003)
	for k in 2:
		mk.box(m, Vector3(0, 0.39 - k * 0.055, d * 0.5 + 0.014), Vector3(w - 0.04, 0.048, 0.006), 0.002)
	mk.box("polymer", Vector3(0, 0.39, d * 0.5 + 0.018), Vector3(0.11, 0.006, 0.004))
	mk.box(m, Vector3(0, 0.27, d * 0.5 + 0.014), Vector3(w - 0.08, 0.034, 0.006), 0.002)
	mk.box("polymer", Vector3(0, 0.27, d * 0.5 + 0.018), Vector3(0.06, 0.006, 0.003))
	mk.cyl("plastic_white", Vector3(-0.035, 0.21, d * 0.5 + 0.015), 0.016, 0.008, 8, Vector3.BACK)
	mk.cyl("plastic_white", Vector3(0.03, 0.21, d * 0.5 + 0.014), 0.008, 0.006, 6, Vector3.BACK)
	mk.cyl("light_green", Vector3(0.06, 0.225, d * 0.5 + 0.014), 0.004, 0.004, 5, Vector3.BACK)
	mk.cyl("light_amber", Vector3(0.06, 0.2, d * 0.5 + 0.014), 0.004, 0.004, 5, Vector3.BACK)
	for k in 7:
		mk.box("steel_dark", Vector3(0, 0.05 + k * 0.016, d * 0.5 + 0.013), Vector3(w - 0.05, 0.007, 0.002))
	for k in 6:
		mk.box("steel_dark", Vector3(w * 0.5 + 0.001, 0.16 + k * 0.022, -0.06), Vector3(0.002, 0.008, 0.14))
	mk.box("stain", Vector3(0.0, h + 0.013, 0.1), Vector3(0.11, 0.002, 0.16))
	cols.append([Vector3(0, (h + 0.012) * 0.5, 0.005), Vector3(w, h + 0.012, d + 0.02)])
	_s(info, "metal", 2.0)

static func _food_box(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var w := 0.54
	var h := 0.34
	var d := 0.38
	mk.box("cardboard", Vector3(0, h * 0.5, 0), Vector3(w, h, d), 0.004)
	# Closed flaps meeting along the middle, sealed with tape.
	mk.box("cardboard", Vector3(0, h + 0.003, -d * 0.25), Vector3(w - 0.004, 0.006, d * 0.49))
	mk.box("cardboard", Vector3(0, h + 0.003, d * 0.25), Vector3(w - 0.004, 0.006, d * 0.49))
	mk.box("polymer_tan", Vector3(0, h + 0.008, 0), Vector3(w + 0.004, 0.003, 0.08))
	for s in [-1.0, 1.0]:
		mk.box("polymer_tan", Vector3(s * (w * 0.5 + 0.002), h - 0.05, 0), Vector3(0.003, 0.11, 0.08))
		mk.box("wood_dark", Vector3(s * (w * 0.5 + 0.002), h * 0.62, 0), Vector3(0.002, 0.04, 0.12), 0.0)
	mk.box("paper", Vector3(-0.12, 0.16, d * 0.5 + 0.002), Vector3(0.2, 0.15, 0.002))
	for k in 3:
		mk.box("steel_dark", Vector3(-0.12, 0.2 - k * 0.035, d * 0.5 + 0.004), Vector3(0.15, 0.008, 0.001))
	mk.box("wood_dark", Vector3(0.14, 0.2, d * 0.5 + 0.002), Vector3(0.12, 0.012, 0.002))
	mk.poly("wood_dark", [Vector3(0.1, 0.1, d * 0.5 + 0.002), Vector3(0.18, 0.1, d * 0.5 + 0.002), Vector3(0.14, 0.17, d * 0.5 + 0.002)], Vector3.BACK)
	mk.box("stain", Vector3(0.2, 0.02, d * 0.5 + 0.002), Vector3(0.1, 0.04, 0.002))
	cols.append([Vector3(0, (h + 0.01) * 0.5, 0), Vector3(w, h + 0.01, d)])
	_s(info, "wood", 0.5)

static func _food_cooler(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var w := 0.72
	var d := 0.4
	mk.box("plastic_blue", Vector3(0, 0.17, 0), Vector3(w, 0.32, d), 0.03)
	mk.box("plastic_grey", Vector3(0, 0.015, 0), Vector3(w - 0.04, 0.03, d - 0.04), 0.006)
	mk.box("plastic_white", Vector3(0, 0.36, 0), Vector3(w + 0.02, 0.09, d + 0.02), 0.024)
	mk.box("plastic_grey", Vector3(0, 0.313, 0), Vector3(w + 0.006, 0.01, d + 0.006))
	mk.box("plastic_white", Vector3(0, 0.408, 0), Vector3(w - 0.14, 0.012, d - 0.12), 0.004)
	for s in [-1.0, 1.0]:
		mk.cyl("polymer", Vector3(s * 0.28, 0.41, 0.12), 0.024, 0.012, 8)
		mk.box("plastic_white", Vector3(s * 0.18, 0.31, d * 0.5 + 0.012), Vector3(0.09, 0.09, 0.022), 0.006)
		mk.box("plastic_blue", Vector3(s * (w * 0.5 + 0.01), 0.26, 0), Vector3(0.018, 0.09, 0.2), 0.004)
		mk.tube("polymer", Vector3(s * (w * 0.5 + 0.026), 0.25, -0.1), Vector3(s * (w * 0.5 + 0.026), 0.25, 0.1), 0.012, 0.012, 5)
		for z in [-0.1, 0.1]:
			mk.tube("polymer", Vector3(s * (w * 0.5), 0.25, z), Vector3(s * (w * 0.5 + 0.026), 0.25, z), 0.01, 0.01, 4)
	mk.cyl("polymer", Vector3(-w * 0.5 + 0.08, 0.05, d * 0.5 + 0.006), 0.022, 0.02, 7, Vector3.BACK)
	mk.box("stain", Vector3(0.14, 0.12, d * 0.5 + 0.001), Vector3(0.26, 0.09, 0.002))
	cols.append([Vector3(0, 0.205, 0), Vector3(w + 0.06, 0.41, d + 0.04)])
	_s(info, "wood", 2.0)

static func _pantry_cabinet(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var w := 0.9
	var d := 0.48
	var h := 2.0
	mk.box("wood", Vector3(0, h * 0.5 + 0.03, 0), Vector3(w, h - 0.02, d), 0.008)
	mk.box("wood_dark", Vector3(0, 0.05, 0), Vector3(w + 0.03, 0.1, d + 0.03), 0.008)
	mk.box("wood_dark", Vector3(0, h + 0.035, 0), Vector3(w + 0.06, 0.05, d + 0.06), 0.012)
	var z := d * 0.5 + 0.01
	for s in [-1.0, 1.0]:
		var x: float = s * (w * 0.25 - 0.002)
		# Tall upper doors, short lower doors, each framed around a recessed panel.
		for door in [[1.34, 1.2], [0.5, 0.74]]:
			var cy: float = door[0]
			var dh: float = door[1]
			mk.box("wood", Vector3(x, cy, z), Vector3(w * 0.5 - 0.016, dh - 0.016, 0.02), 0.004)
			mk.box("wood_dark", Vector3(x, cy, z + 0.011), Vector3(w * 0.5 - 0.12, dh - 0.13, 0.003))
			mk.box("wood", Vector3(x, cy, z + 0.014), Vector3(w * 0.5 - 0.15, dh - 0.16, 0.004))
		mk.sphere("brass", Vector3(s * 0.05, 0.98, z + 0.022), Vector3(0.016, 0.016, 0.016), 0)
		mk.sphere("brass", Vector3(s * 0.05, 0.72, z + 0.022), Vector3(0.016, 0.016, 0.016), 0)
		for y in [0.26, 0.82, 1.82]:
			mk.cyl("steel_dark", Vector3(s * (w * 0.5 + 0.002), y, z), 0.007, 0.06, 5)
	mk.box("stain", Vector3(-0.2, 0.14, z + 0.012), Vector3(0.2, 0.05, 0.002))
	cols.append([Vector3(0, (h + 0.06) * 0.5, 0), Vector3(w + 0.06, h + 0.06, d + 0.06)])
	_s(info, "wood", 10.0)

static func _buried_cache(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 196
	mk.sphere("dirt", Vector3(0, 0, 0), Vector3(0.6, 0.27, 0.52), 2)
	for i in 16:
		var a := TAU * i / 16.0 + rng.randf_range(-0.16, 0.16)
		var r := rng.randf_range(0.4, 0.66)
		mk.sphere("gravel" if i % 3 == 0 else "dirt", Vector3(cos(a) * r, 0.04, sin(a) * r * 0.88), Vector3(rng.randf_range(0.09, 0.18), rng.randf_range(0.05, 0.1), rng.randf_range(0.08, 0.15)), 0)
	# Barrel sunk at an angle with only its lid and upper shoulder showing.
	mk.push_at(Vector3(0.04, 0.03, 0.06), Vector3(14, 0, -10))
	mk.cyl("plastic_blue", Vector3(0, 0.08, 0), 0.22, 0.3, 14)
	mk.cyl("plastic_blue", Vector3(0, 0.15, 0), 0.232, 0.03, 14)
	mk.tube("plastic_blue", Vector3(0, 0.23, 0), Vector3(0, 0.255, 0), 0.22, 0.19, 14)
	mk.cyl("polymer", Vector3(0, 0.27, 0), 0.2, 0.05, 14)
	for k in 12:
		var a := TAU * k / 12.0
		mk.box("plastic_grey", Vector3(cos(a) * 0.2, 0.27, sin(a) * 0.2), Vector3(0.018, 0.04, 0.012), 0.0, Vector3(0, -rad_to_deg(a), 0))
	mk.box("steel", Vector3(0, 0.298, 0), Vector3(0.2, 0.012, 0.03))
	mk.pop()
	for i in 14:
		var a := rng.randf_range(0.0, TAU)
		var r := rng.randf_range(0.24, 0.56)
		mk.sphere("grass_dry" if i % 2 else "cardboard", Vector3(cos(a) * r, 0.16 * (1.0 - r * r / 0.4) + 0.02, sin(a) * r * 0.88), Vector3(rng.randf_range(0.03, 0.06), 0.008, rng.randf_range(0.02, 0.05)), 0)
	mk.tube("bark", Vector3(-0.5, 0.05, 0.2), Vector3(-0.12, 0.2, 0.34), 0.016, 0.006, 4)
	cols.append([Vector3(0, 0.12, 0), Vector3(0.8, 0.24, 0.72)])
	_s(info, "grass", 6.0)

static func _wall_compartment(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var w := 0.9
	var h := 1.1
	var t := 0.12
	var ow := 0.46
	var oh := 0.44
	var cy := 0.56
	# Plaster wall section built around a square opening.
	var side := (w - ow) * 0.5
	for s in [-1.0, 1.0]:
		mk.box("plaster", Vector3(s * (ow * 0.5 + side * 0.5), h * 0.5, t * 0.5), Vector3(side, h, t))
	mk.box("plaster", Vector3(0, (cy - oh * 0.5) * 0.5, t * 0.5), Vector3(ow, cy - oh * 0.5, t))
	var top_h := h - (cy + oh * 0.5)
	mk.box("plaster", Vector3(0, cy + oh * 0.5 + top_h * 0.5, t * 0.5), Vector3(ow, top_h, t))
	mk.box("wood_dark", Vector3(0, cy, 0.006), Vector3(ow, oh, 0.012))
	mk.box("wood", Vector3(0, cy - oh * 0.5 + 0.01, t * 0.5), Vector3(ow, 0.02, t))
	for s in [-1.0, 1.0]:
		mk.box("wood", Vector3(s * (ow * 0.5 - 0.01), cy, t * 0.5), Vector3(0.02, oh, t))
	mk.box("wood", Vector3(0, cy + oh * 0.5 - 0.01, t * 0.5), Vector3(ow, 0.02, t))
	# Metal box hidden inside.
	mk.box("metal_olive", Vector3(-0.05, cy - oh * 0.5 + 0.1, 0.06), Vector3(0.28, 0.16, 0.09), 0.005)
	mk.box("steel_dark", Vector3(-0.05, cy - oh * 0.5 + 0.13, 0.106), Vector3(0.29, 0.006, 0.004))
	mk.box("steel", Vector3(-0.05, cy - oh * 0.5 + 0.115, 0.108), Vector3(0.05, 0.04, 0.006), 0.002)
	mk.box("paper", Vector3(0.15, cy - oh * 0.5 + 0.05, 0.06), Vector3(0.1, 0.05, 0.08), 0.0, Vector3(0, 12, 0))
	# The removed panel leaning on the wall below the opening.
	mk.box("plaster", Vector3(0.2, 0.25, t + 0.06), Vector3(ow, 0.5, 0.02), 0.0, Vector3(-9, 0, 4))
	mk.box("wood", Vector3(0.2, 0.25, t + 0.045), Vector3(ow - 0.06, 0.03, 0.02), 0.0, Vector3(-9, 0, 4))
	for p in [Vector3(-0.28, cy + 0.26, t + 0.001), Vector3(0.28, cy - 0.26, t + 0.001)]:
		mk.box("crack", p, Vector3(0.012, 0.15, 0.002), 0.0, Vector3(0, 0, 32))
	for i in 5:
		mk.sphere("plaster", Vector3(-0.34 + i * 0.1, 0.012, t + 0.1 + (i % 2) * 0.05), Vector3(0.035, 0.016, 0.028), 0)
	cols.append([Vector3(0, h * 0.5, t * 0.5), Vector3(w, h, t)])
	cols.append([Vector3(0.2, 0.25, t + 0.06), Vector3(ow, 0.5, 0.05)])
	_s(info, "concrete", 5.0)

static func _weapon_case(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var size := Vector3(1.26, 0.15, 0.4)
	_hard_case(mk, "metal_black", size, 4, "steel")
	for k in 7:
		mk.box("plastic_grey", Vector3(-0.51 + k * 0.17, 0.152, 0), Vector3(0.022, 0.006, size.z - 0.08), 0.002)
	for s in [-1.0, 1.0]:
		mk.box("steel_dark", Vector3(0, 0.1, s * (size.z * 0.5 + 0.002)), Vector3(size.x - 0.1, 0.012, 0.004))
		for t in [-1.0, 1.0]:
			mk.box("steel_dark", Vector3(s * (size.x * 0.5 - 0.024), size.y * 0.5, t * (size.z * 0.5 - 0.024)), Vector3(0.06, size.y + 0.006, 0.06), 0.006)
	mk.cyl("steel", Vector3(-size.x * 0.5 + 0.09, 0.07, size.z * 0.5 + 0.004), 0.018, 0.008, 8, Vector3.BACK)
	mk.tube("polymer", Vector3(size.x * 0.5 + 0.004, 0.05, -0.05), Vector3(size.x * 0.5 + 0.004, 0.05, 0.05), 0.012, 0.012, 5)
	cols.append([Vector3(0, size.y * 0.5, 0), Vector3(size.x, size.y, size.z + 0.04)])
	_s(info, "metal", 8.0)

static func _research_case(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var size := Vector3(0.58, 0.28, 0.42)
	_hard_case(mk, "plastic_white", size, 2, "steel_dark")
	mk.box("plastic_green", Vector3(0, 0.06, 0), Vector3(size.x + 0.006, 0.05, size.z + 0.006), 0.004)
	mk.box("plastic_green", Vector3(0, 0.282, 0), Vector3(size.x - 0.12, 0.006, size.z - 0.12), 0.002)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			mk.box("steel", Vector3(sx * (size.x * 0.5 - 0.018), size.y * 0.5, sz * (size.z * 0.5 - 0.018)), Vector3(0.05, size.y + 0.012, 0.05), 0.006)
	# Keypad lock on the lid, plain label plate, status lights.
	mk.box("polymer", Vector3(0.1, 0.292, 0.04), Vector3(0.16, 0.012, 0.2), 0.004)
	mk.box("screen", Vector3(0.1, 0.3, -0.03), Vector3(0.11, 0.002, 0.035))
	for r in 3:
		for c in 3:
			mk.box("plastic_grey", Vector3(0.065 + c * 0.035, 0.301, 0.01 + r * 0.035), Vector3(0.026, 0.005, 0.026), 0.001)
	mk.cyl("light_red", Vector3(0.158, 0.3, -0.03), 0.006, 0.004, 6)
	mk.box("steel", Vector3(-0.15, 0.287, 0.0), Vector3(0.16, 0.003, 0.1))
	mk.box("paint_white", Vector3(-0.15, 0.29, -0.02), Vector3(0.12, 0.001, 0.012))
	mk.box("paint_white", Vector3(-0.15, 0.29, 0.015), Vector3(0.09, 0.001, 0.012))
	mk.box("warning_yellow", Vector3(-size.x * 0.5 + 0.12, 0.22, size.z * 0.5 + 0.002), Vector3(0.07, 0.07, 0.003), 0.0, Vector3(0, 0, 45))
	cols.append([Vector3(0, 0.15, 0), Vector3(size.x, 0.3, size.z + 0.04)])
	_s(info, "metal", 14.0)

static func _high_security_container(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var w := 1.5
	var h := 1.06
	var d := 1.1
	var y0 := 0.14
	var m := "metal_grey"
	mk.box(m, Vector3(0, y0 + h * 0.5, 0), Vector3(w, h, d), 0.01)
	# Reinforced frame around every edge.
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			mk.box("steel_dark", Vector3(sx * (w * 0.5 - 0.02), y0 + h * 0.5, sz * (d * 0.5 - 0.02)), Vector3(0.12, h + 0.04, 0.12), 0.008)
	for sy in [0.0, 1.0]:
		var y: float = y0 + sy * h
		for s in [-1.0, 1.0]:
			mk.box("steel_dark", Vector3(0, y, s * (d * 0.5 - 0.02)), Vector3(w + 0.03, 0.11, 0.12), 0.008)
			mk.box("steel_dark", Vector3(s * (w * 0.5 - 0.02), y, 0), Vector3(0.12, 0.11, d + 0.03), 0.008)
	# Armoured door with a central locking wheel and throw bolts.
	var fz := d * 0.5 + 0.02
	var cy := y0 + h * 0.5
	mk.box(m, Vector3(0, cy, fz), Vector3(w - 0.3, h - 0.26, 0.05), 0.012)
	mk.box("steel_dark", Vector3(0, cy, fz + 0.028), Vector3(w - 0.42, h - 0.38, 0.006))
	for s in [-1.0, 1.0]:
		mk.box("steel", Vector3(s * 0.46, cy, fz + 0.034), Vector3(0.2, 0.05, 0.03), 0.006)
		for t in [-1.0, 1.0]:
			mk.box("steel", Vector3(s * 0.3, cy + t * 0.25, fz + 0.034), Vector3(0.05, 0.16, 0.03), 0.006)
	for y in [cy - 0.3, cy + 0.3]:
		mk.box("steel", Vector3(-w * 0.5 + 0.13, y, fz + 0.02), Vector3(0.1, 0.17, 0.09), 0.012)
		mk.cyl("steel_dark", Vector3(-w * 0.5 + 0.14, y, fz + 0.06), 0.022, 0.2, 7)
	PropsCatalog._handwheel(mk, Vector3(0, cy, fz + 0.09), 0.2, Vector3.BACK)
	mk.cyl("steel", Vector3(0, cy, fz + 0.045), 0.1, 0.05, 12, Vector3.BACK)
	mk.box("polymer", Vector3(0.42, cy + 0.26, fz + 0.034), Vector3(0.16, 0.16, 0.02), 0.004)
	mk.box("screen", Vector3(0.42, cy + 0.29, fz + 0.045), Vector3(0.11, 0.05, 0.003))
	for r in 2:
		for c in 3:
			mk.box("plastic_grey", Vector3(0.385 + c * 0.035, cy + 0.235 - r * 0.03, fz + 0.046), Vector3(0.026, 0.02, 0.004), 0.001)
	mk.box("warning_yellow", Vector3(-0.42, cy + 0.26, fz + 0.03), Vector3(0.22, 0.09, 0.003))
	mk.box("warning_stripe", Vector3(-0.42, cy + 0.26, fz + 0.033), Vector3(0.22, 0.025, 0.002))
	# Forklift skids, lifting eyes, scuffs.
	for s in [-1.0, 1.0]:
		mk.box("steel_dark", Vector3(s * 0.48, 0.07, 0), Vector3(0.2, 0.14, d + 0.05), 0.008)
		for t in [-1.0, 1.0]:
			PropsCatalog._ring(mk, "steel", Vector3(s * 0.56, y0 + h + 0.1, t * 0.4), 0.05, 0.012, 8)
			mk.box("steel_dark", Vector3(s * 0.56, y0 + h + 0.05, t * 0.4), Vector3(0.09, 0.04, 0.06))
	mk.box("rust", Vector3(0.34, y0 + 0.11, fz - 0.008), Vector3(0.42, 0.04, 0.03))
	cols.append([Vector3(0, (y0 + h + 0.06) * 0.5, 0.03), Vector3(w + 0.03, y0 + h + 0.06, d + 0.16)])
	_s(info, "metal", 85.0)
