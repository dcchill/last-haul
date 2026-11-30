@tool
class_name PropsCatalog
extends RefCounted
## Hand-modelled props from the 200-prop catalog (tools/props/catalog.py), keyed by catalog key.
## Same conventions as Props: origin on the floor, front faces +Z (vehicles and long machines run
## along X), collision boxes are [center, size, (rot_deg)]. Returns false for unknown kinds.

static func draw(kind: String, mk: MeshKit, cols: Array, info: Dictionary) -> bool:
	match kind:
		# ---------------------------------------------------------- streets
		"highway_guardrail": _guardrail(mk, cols, info)
		"newspaper_dispenser": _newspaper_dispenser(mk, cols, info)
		"parking_meter": _parking_meter(mk, cols, info)
		"garbage_pile": _garbage_pile(mk, cols, info)
		"concrete_roadblock": _concrete_roadblock(mk, cols, info)
		"construction_fencing": _construction_fencing(mk, cols, info)
		"drainage_grate": _drainage_grate(mk, cols, info)
		"shopping_cart": _shopping_cart(mk, cols, info)
		"scrap_metal_heap": _scrap_heap(mk, cols, info)
		# ---------------------------------------------------------- exteriors (wall-mounted: back at z = 0)
		"metal_exterior_door": _metal_door(mk, cols, info)
		"wooden_exterior_door": _wooden_door(mk, cols, info)
		"rollup_garage_door": _slatted_door(mk, cols, info, 3.0, 2.9, 0.14, "metal_galv", "steel_dark", false)
		"storefront_shutter": _slatted_door(mk, cols, info, 2.6, 2.5, 0.07, "metal_grey", "steel_dark", true)
		"window_frame": _window(mk, cols, info)
		"exterior_air_conditioner": _air_conditioner(mk, cols, info)
		"rain_gutter": _rain_gutter(mk, cols, info)
		"drainpipe": _drainpipe(mk, cols, info)
		"fire_escape_ladder": _fire_ladder(mk, cols, info)
		"exterior_staircase": _exterior_stairs(mk, cols, info)
		"building_awning": _awning(mk, cols, info)
		"shop_sign": _shop_sign(mk, cols, info)
		"security_camera": _security_camera(mk, cols, info)
		"electrical_box": _electrical_box(mk, cols, info)
		"fence_gate": _fence_gate(mk, cols, info)
		"satellite_dish": _satellite_dish(mk, cols, info)
		"window_barricade": _window_barricade(mk, cols, info)
		"entrance_canopy": _entrance_canopy(mk, cols, info)
		# ---------------------------------------------------------- interiors
		"dining_chair": _dining_chair(mk, cols, info)
		"bathroom_sink": _bathroom_sink(mk, cols, info)
		"television": _television(mk, cols, info)
		"computer_workstation": _computer_workstation(mk, cols, info)
		"wall_clock": _wall_clock(mk, cols, info)
		# ---------------------------------------------------------- industrial
		"industrial_lathe": _lathe(mk, cols, info)
		"tool_trolley": _tool_trolley(mk, cols, info)
		"welding_station": _welding_station(mk, cols, info)
		"drill_press": _drill_press(mk, cols, info)
		"hydraulic_press": _hydraulic_press(mk, cols, info)
		"conveyor_section": _conveyor(mk, cols, info)
		"compressor_unit": _compressor(mk, cols, info)
		"chemical_tank": _chemical_tank(mk, cols, info)
		"pipe_section": _pipe_section(mk, cols, info)
		"valve_assembly": _valve_assembly(mk, cols, info)
		"control_console": _control_console(mk, cols, info)
		"industrial_fan": _industrial_fan(mk, cols, info)
		"crane_hook": _crane_hook(mk, cols, info)
		"chain_assembly": _chain_assembly(mk, cols, info)
		"pressure_vessel": _pressure_vessel(mk, cols, info)
		# ---------------------------------------------------------- utilities
		"junction_panel": _junction_panel(mk, cols, info)
		"portable_generator": _portable_generator(mk, cols, info)
		"cable_spool": _cable_spool(mk, cols, info)
		"cable_bundle": _cable_bundle(mk, cols, info)
		"water_pump": _water_pump(mk, cols, info)
		"water_filtration": _water_filtration(mk, cols, info)
		"plastic_chemical_barrel": _plastic_barrel(mk, cols, info)
		"propane_cylinder": _propane_cylinder(mk, cols, info)
		"ventilation_duct": _ventilation_duct(mk, cols, info)
		"battery_bank": _battery_bank(mk, cols, info)
		"radio_cabinet": _radio_cabinet(mk, cols, info)
		# ---------------------------------------------------------- medical
		"medical_cart": _medical_cart(mk, cols, info)
		"patient_monitor": _patient_monitor(mk, cols, info)
		"oxygen_rack": _oxygen_rack(mk, cols, info)
		"surgical_table": _surgical_table(mk, cols, info)
		"instrument_tray": _instrument_tray(mk, cols, info)
		"pharma_fridge": _pharma_fridge(mk, cols, info)
		"sample_rack": _sample_rack(mk, cols, info)
		"biohazard_bin": _biohazard_bin(mk, cols, info)
		# ---------------------------------------------------------- other categories
		"mushroom_cluster": _mushrooms(mk, cols, info)
		"delivery_van": _delivery_van(mk, cols, info)
		"tool_box": _tool_box(mk, cols, info)
		_:
			return PropsCatalogField.draw(kind, mk, cols, info) or PropsCatalogLoot.draw(kind, mk, cols, info)
	return true

# ------------------------------------------------------------------ shared parts

static func _surface(info: Dictionary, surface: String, pen: float) -> void:
	info.surface = surface
	info.pen = pen

## Tyre with a rim, axle along Z unless told otherwise.
static func _wheel(mk: MeshKit, c: Vector3, r: float, w: float, axis := Vector3.BACK, rim := "steel_dark") -> void:
	mk.cyl("rubber", c, r, w, 14, axis)
	mk.cyl(rim, c, r * 0.58, w * 1.08, 8, axis)
	mk.cyl("steel", c, r * 0.18, w * 1.14, 6, axis)

static func _caster(mk: MeshKit, top: Vector3, r: float) -> void:
	var hub := top + Vector3(0, -(top.y - r), 0)
	mk.box("steel_dark", top + Vector3(0, -0.012, 0), Vector3(r * 1.3, 0.024, r * 1.3))
	for s in [-1.0, 1.0]:
		mk.tube("steel_dark", top + Vector3(s * r * 0.5, -0.02, 0), hub + Vector3(s * r * 0.5, 0, 0), 0.007, 0.007, 4)
	mk.cyl("rubber", hub, r, r * 0.75, 10, Vector3.RIGHT)
	mk.cyl("steel", hub, r * 0.35, r * 0.85, 6, Vector3.RIGHT)

static func _handwheel(mk: MeshKit, c: Vector3, r: float, axis: Vector3) -> void:
	var a := axis.normalized()
	var u := a.cross(Vector3.UP if absf(a.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := a.cross(u).normalized()
	var n := 10
	for i in n:
		var t0 := TAU * i / n
		var t1 := TAU * (i + 1) / n
		mk.tube("steel_dark", c + (u * cos(t0) + v * sin(t0)) * r, c + (u * cos(t1) + v * sin(t1)) * r, r * 0.11, r * 0.11, 5)
	for i in 3:
		var t := TAU * i / 3.0
		mk.tube("steel_dark", c, c + (u * cos(t) + v * sin(t)) * r, r * 0.07, r * 0.07, 4)
	mk.cyl("steel", c, r * 0.2, r * 0.34, 7, a)
	mk.tube("polymer", c + u * r, c + u * r + a * r * 0.55, r * 0.09, r * 0.09, 5)

# ------------------------------------------------------------------ streets

static func _guardrail(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var w := PackedVector2Array([
		Vector2(0.0, -0.17), Vector2(0.05, -0.12), Vector2(0.05, -0.05), Vector2(0.015, 0.0),
		Vector2(0.05, 0.05), Vector2(0.05, 0.12), Vector2(0.0, 0.17), Vector2(-0.02, 0.165),
		Vector2(0.025, 0.115), Vector2(0.025, 0.06), Vector2(-0.015, 0.0), Vector2(0.025, -0.06),
		Vector2(0.025, -0.115), Vector2(-0.02, -0.165)])
	mk.push_at(Vector3(0, 0.6, 0.09), Vector3(0, 90, 0))
	mk.extrude("metal_galv", w, 3.8)
	mk.pop()
	# Bent terminal section on the right end.
	mk.push_at(Vector3(2.08, 0.6, 0.03), Vector3(0, 66, 0))
	mk.extrude("rust", w, 0.42)
	mk.pop()
	for x in [-1.75, 0.0, 1.75]:
		mk.box("steel_dark", Vector3(x, 0.36, -0.02), Vector3(0.1, 0.76, 0.1), 0.006)
		mk.box("wood_dark", Vector3(x, 0.6, 0.05), Vector3(0.09, 0.2, 0.09))
		for y in [0.54, 0.66]:
			mk.cyl("steel", Vector3(x, y, 0.145), 0.016, 0.02, 6, Vector3.BACK)
	cols.append([Vector3(0.05, 0.39, 0.03), Vector3(4.2, 0.78, 0.2)])
	_surface(info, "metal", 8.0)

static func _newspaper_dispenser(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	mk.box("metal_blue", Vector3(0, 0.66, 0), Vector3(0.52, 0.72, 0.44), 0.012)
	mk.push_at(Vector3(0, 1.08, 0), Vector3(0, 90, 0))
	mk.extrude("metal_blue", PackedVector2Array([Vector2(-0.22, -0.06), Vector2(0.22, -0.06), Vector2(0.22, 0.0), Vector2(-0.22, 0.06)]), 0.54)
	mk.pop()
	mk.box("steel_dark", Vector3(0, 0.72, 0.224), Vector3(0.44, 0.5, 0.012))
	mk.box("glass_dirty", Vector3(0, 0.76, 0.232), Vector3(0.36, 0.3, 0.006))
	mk.box("paper", Vector3(0, 0.72, 0.205), Vector3(0.28, 0.32, 0.012), 0.0, Vector3(-5, 0, 2))
	mk.box("chrome", Vector3(0, 0.55, 0.245), Vector3(0.2, 0.025, 0.03), 0.006)
	mk.box("steel", Vector3(0.18, 0.98, 0.232), Vector3(0.1, 0.1, 0.02), 0.005)
	mk.box("steel_dark", Vector3(0.18, 1.0, 0.244), Vector3(0.035, 0.006, 0.004))
	mk.box("rust", Vector3(-0.12, 0.33, 0.223), Vector3(0.2, 0.05, 0.004), 0.0, Vector3(0, 0, 8))
	for x in [-0.23, 0.23]:
		for z in [-0.18, 0.18]:
			mk.box("steel_dark", Vector3(x, 0.16, z), Vector3(0.035, 0.32, 0.035))
			mk.box("rubber", Vector3(x, 0.012, z), Vector3(0.06, 0.024, 0.06))
	mk.box("steel_dark", Vector3(0, 0.1, 0.18), Vector3(0.44, 0.02, 0.02))
	mk.box("steel_dark", Vector3(0, 0.1, -0.18), Vector3(0.44, 0.02, 0.02))
	cols.append([Vector3(0, 0.57, 0), Vector3(0.54, 1.14, 0.46)])
	_surface(info, "metal", 8.0)

static func _parking_meter(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	mk.cyl("concrete_dark", Vector3(0, 0.02, 0), 0.13, 0.04, 10)
	mk.cyl("steel_dark", Vector3(0, 0.06, 0), 0.06, 0.05, 8)
	mk.tube("metal_grey", Vector3(0, 0.08, 0), Vector3(0, 1.12, 0), 0.032, 0.032, 8)
	mk.cyl("steel_dark", Vector3(0, 1.1, 0), 0.05, 0.05, 8)
	var head := PackedVector2Array([
		Vector2(-0.075, 0.0), Vector2(0.075, 0.0), Vector2(0.115, 0.05), Vector2(0.125, 0.2),
		Vector2(0.105, 0.27), Vector2(0.06, 0.32), Vector2(0.0, 0.335), Vector2(-0.06, 0.32),
		Vector2(-0.105, 0.27), Vector2(-0.125, 0.2), Vector2(-0.115, 0.05)])
	mk.push_at(Vector3(0, 1.13, 0))
	mk.extrude("metal_grey", head, 0.16, "steel_dark")
	mk.pop()
	mk.box("steel", Vector3(0, 1.36, 0.083), Vector3(0.15, 0.09, 0.006))
	mk.box("glass_dirty", Vector3(0, 1.36, 0.088), Vector3(0.125, 0.07, 0.006))
	mk.box("paint_white", Vector3(-0.02, 1.36, 0.085), Vector3(0.06, 0.012, 0.003), 0.0, Vector3(0, 0, 30))
	mk.box("steel", Vector3(0.0, 1.25, 0.084), Vector3(0.1, 0.05, 0.01), 0.003)
	mk.box("polymer", Vector3(0.0, 1.25, 0.09), Vector3(0.04, 0.006, 0.004))
	mk.cyl("chrome", Vector3(0.0, 1.19, 0.086), 0.022, 0.018, 8, Vector3.BACK)
	cols.append([Vector3(0, 0.56, 0), Vector3(0.08, 1.12, 0.08)])
	cols.append([Vector3(0, 1.3, 0), Vector3(0.25, 0.34, 0.17)])
	_surface(info, "metal", 8.0)

static func _garbage_pile(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	mk.sphere("stain", Vector3(0, 0.0, 0), Vector3(0.98, 0.04, 0.78))
	var bags := [
		[Vector3(-0.42, 0.26, 0.05), Vector3(0.42, 0.34, 0.38), "polymer"],
		[Vector3(0.28, 0.24, -0.2), Vector3(0.46, 0.32, 0.42), "polymer"],
		[Vector3(-0.05, 0.54, -0.12), Vector3(0.36, 0.3, 0.34), "plastic_grey"],
		[Vector3(0.55, 0.18, 0.32), Vector3(0.28, 0.22, 0.26), "polymer"],
		[Vector3(-0.72, 0.16, -0.32), Vector3(0.26, 0.2, 0.26), "plastic_blue"]]
	for b in bags:
		var c: Vector3 = b[0]
		var r: Vector3 = b[1]
		mk.sphere(b[2], c, r)
		mk.tube(b[2], c + Vector3(0, r.y * 0.85, 0), c + Vector3(0.03, r.y * 1.28, 0.02), 0.045, 0.02, 5)
	mk.box("cardboard", Vector3(0.16, 0.2, 0.42), Vector3(0.5, 0.36, 0.38), 0.005, Vector3(4, 24, -7))
	mk.box("cardboard", Vector3(0.28, 0.4, 0.5), Vector3(0.42, 0.012, 0.16), 0.0, Vector3(38, 24, 0))
	mk.box("cardboard", Vector3(-0.42, 0.05, 0.56), Vector3(0.62, 0.025, 0.44), 0.0, Vector3(3, -18, 4))
	mk.tube("wood", Vector3(-0.22, 0.42, 0.26), Vector3(-0.72, 0.78, 0.1), 0.024, 0.02, 5)
	mk.box("wood_dark", Vector3(-0.42, 0.57, 0.2), Vector3(0.34, 0.03, 0.04), 0.0, Vector3(0, 12, 34))
	for p in [[Vector3(0.72, 0.035, 0.05), 20.0], [Vector3(-0.08, 0.035, 0.8), -50.0], [Vector3(0.62, 0.035, -0.52), 75.0]]:
		mk.push_at(p[0], Vector3(0, p[1], 90))
		mk.cyl("plastic_white", Vector3.ZERO, 0.034, 0.17, 6)
		mk.cyl("plastic_blue", Vector3(0, 0.1, 0), 0.016, 0.035, 6)
		mk.pop()
	cols.append([Vector3(-0.05, 0.3, 0.05), Vector3(1.5, 0.6, 1.05)])
	_surface(info, "wood", 4.0)

static func _concrete_roadblock(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	mk.box("concrete", Vector3(0, 0.5, 0), Vector3(1.2, 0.8, 1.0), 0.05)
	mk.box("concrete_dark", Vector3(0, 0.05, 0), Vector3(1.3, 0.1, 1.1), 0.025)
	for x in [-0.34, 0.34]:
		mk.box("asphalt", Vector3(x, 0.05, 0), Vector3(0.22, 0.07, 1.12))
	mk.box("concrete_panel", Vector3(0, 0.91, 0), Vector3(1.06, 0.03, 0.86), 0.012)
	for x in [-0.36, 0.36]:
		for k in 5:
			var t := PI * k / 4.0
			var t2 := PI * (k + 1) / 4.0
			if k < 4:
				mk.tube("rust", Vector3(x + cos(t) * 0.09, 0.925 + sin(t) * 0.09, 0), Vector3(x + cos(t2) * 0.09, 0.925 + sin(t2) * 0.09, 0), 0.016, 0.016, 5)
	mk.box("paint_orange", Vector3(-0.3, 0.56, 0.503), Vector3(0.5, 0.12, 0.004))
	mk.box("crack", Vector3(0.28, 0.56, 0.503), Vector3(0.018, 0.56, 0.003), 0.0, Vector3(0, 0, 13))
	mk.box("concrete_dark", Vector3(0.56, 0.84, 0.46), Vector3(0.16, 0.12, 0.12), 0.02, Vector3(20, 30, 15))
	cols.append([Vector3(0, 0.47, 0), Vector3(1.3, 0.94, 1.1)])
	_surface(info, "concrete", 80.0)

static func _construction_fencing(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var hw := 1.72
	mk.box("chainlink", Vector3(0, 1.06, 0), Vector3(hw * 2.0, 1.78, 0.012))
	for x in [-hw, hw]:
		mk.tube("metal_galv", Vector3(x, 0.14, 0), Vector3(x, 2.0, 0), 0.024, 0.024, 6)
	for y in [0.16, 2.0]:
		mk.tube("metal_galv", Vector3(-hw, y, 0), Vector3(hw, y, 0), 0.02, 0.02, 6)
	for i in 15:
		var x := -hw + (i + 1) * (hw * 2.0) / 16.0
		mk.tube("metal_galv", Vector3(x, 0.17, 0), Vector3(x, 1.99, 0), 0.004, 0.004, 3)
	for k in 8:
		var y := 0.36 + k * 0.22
		mk.tube("metal_galv", Vector3(-hw, y, 0), Vector3(hw, y, 0), 0.004, 0.004, 3)
	for x in [-hw, hw]:
		mk.box("concrete", Vector3(x, 0.07, 0), Vector3(0.22, 0.14, 0.66), 0.018)
		mk.box("concrete_dark", Vector3(x, 0.145, 0), Vector3(0.08, 0.018, 0.09))
		for y in [0.7, 1.55]:
			mk.box("steel_dark", Vector3(x, y, 0), Vector3(0.09, 0.05, 0.07), 0.008)
	mk.box("plastic_yellow", Vector3(-0.5, 1.12, 0.012), Vector3(0.74, 0.42, 0.006))
	mk.box("warning_stripe", Vector3(-0.5, 1.12, 0.017), Vector3(0.74, 0.05, 0.003))
	cols.append([Vector3(0, 1.0, 0), Vector3(hw * 2.0 + 0.05, 2.0, 0.06)])
	for x in [-hw, hw]:
		cols.append([Vector3(x, 0.07, 0), Vector3(0.22, 0.14, 0.66)])
	_surface(info, "metal", 2.0)

static func _drainage_grate(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	mk.push_at(Vector3.ZERO, Vector3.ZERO, Vector3(0.62, 1.0, 0.62))
	for s in [-1.0, 1.0]:
		mk.box("concrete_dark", Vector3(s * 0.46, 0.04, 0), Vector3(0.12, 0.08, 1.04), 0.012)
		mk.box("concrete_dark", Vector3(0, 0.04, s * 0.46), Vector3(0.8, 0.08, 0.12), 0.012)
		mk.box("steel_dark", Vector3(s * 0.385, 0.07, 0), Vector3(0.035, 0.03, 0.8))
		mk.box("steel_dark", Vector3(0, 0.07, s * 0.385), Vector3(0.8, 0.03, 0.035))
	mk.box("polymer", Vector3(0, 0.012, 0), Vector3(0.78, 0.016, 0.78))
	for i in 11:
		mk.box("steel_dark", Vector3(-0.33 + i * 0.066, 0.06, 0), Vector3(0.034, 0.05, 0.75), 0.005)
	# Two cross ribs under the bars, with rust collected along them.
	mk.box("steel_dark", Vector3(0, 0.03, -0.14), Vector3(0.74, 0.03, 0.035))
	mk.box("steel_dark", Vector3(0, 0.03, 0.16), Vector3(0.74, 0.03, 0.035))
	mk.box("rust", Vector3(-0.12, 0.047, 0.16), Vector3(0.36, 0.006, 0.05))
	mk.pop()
	cols.append([Vector3(0, 0.045, 0), Vector3(0.645, 0.09, 0.645)])
	_surface(info, "metal", 40.0)

## A point on the cart basket: side -1/+1, u front to rear, v bottom to top.
static func _cart_p(s: float, u: float, v: float) -> Vector3:
	var hw := lerpf(0.2, 0.27, u) + 0.018 * v
	return Vector3(s * hw, lerpf(0.5, 0.9, v) + 0.015 * u, lerpf(0.42 + 0.05 * v, -0.42 - 0.02 * v, u))

static func _shopping_cart(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var m := "metal_galv"
	for s in [-1.0, 1.0]:
		for k in 10:
			var u := k / 9.0
			mk.tube(m, _cart_p(s, u, 0.0), _cart_p(s, u, 1.0), 0.0045, 0.0045, 4)
		for v in [0.0, 0.34, 0.68, 1.0]:
			mk.tube(m, _cart_p(s, 0.0, v), _cart_p(s, 1.0, v), 0.012 if v == 1.0 else 0.005, 0.012 if v == 1.0 else 0.005, 5)
	for u in [0.0, 1.0]:
		for k in 9:
			var f := k / 8.0
			var a := _cart_p(-1.0, u, 0.0).lerp(_cart_p(1.0, u, 0.0), f)
			var b := _cart_p(-1.0, u, 1.0).lerp(_cart_p(1.0, u, 1.0), f)
			mk.tube(m, a, b, 0.0045, 0.0045, 4)
		for v in [0.0, 0.34, 0.68, 1.0]:
			mk.tube(m, _cart_p(-1.0, u, v), _cart_p(1.0, u, v), 0.012 if v == 1.0 else 0.005, 0.012 if v == 1.0 else 0.005, 5)
	for k in 7:
		var u := (k + 1) / 8.0
		mk.tube(m, _cart_p(-1.0, u, 0.0), _cart_p(1.0, u, 0.0), 0.004, 0.004, 3)
	for k in 5:
		var f := (k + 1) / 6.0
		mk.tube(m, _cart_p(-1.0, 0.0, 0.0).lerp(_cart_p(1.0, 0.0, 0.0), f), _cart_p(-1.0, 1.0, 0.0).lerp(_cart_p(1.0, 1.0, 0.0), f), 0.004, 0.004, 3)
	# Fold-down child seat flap against the rear of the basket.
	mk.box("plastic_red", Vector3(0, 0.74, -0.37), Vector3(0.38, 0.24, 0.012), 0.004, Vector3(14, 0, 0))
	# Frame, lower rack and casters.
	for s in [-1.0, 1.0]:
		var rear := Vector3(s * 0.25, 0.16, -0.45)
		var front := Vector3(s * 0.17, 0.16, 0.45)
		mk.tube("steel", rear, front, 0.014, 0.014, 6)
		mk.tube("steel", rear, _cart_p(s, 1.0, 0.0), 0.014, 0.014, 6)
		mk.tube("steel", Vector3(s * 0.24, 0.16, -0.26), _cart_p(s, 0.72, 0.0), 0.009, 0.009, 5)
		mk.tube("steel", _cart_p(s, 1.0, 0.0), Vector3(s * 0.285, 1.04, -0.53), 0.013, 0.013, 6)
		_caster(mk, rear, 0.058)
		_caster(mk, front, 0.058)
	mk.tube("steel", Vector3(-0.25, 0.16, -0.45), Vector3(0.25, 0.16, -0.45), 0.012, 0.012, 5)
	mk.tube("steel", Vector3(-0.17, 0.16, 0.45), Vector3(0.17, 0.16, 0.45), 0.012, 0.012, 5)
	for k in 7:
		var f := (k + 1) / 8.0
		mk.tube(m, Vector3(lerpf(-0.25, 0.25, f), 0.17, -0.44), Vector3(lerpf(-0.17, 0.17, f), 0.17, 0.44), 0.004, 0.004, 3)
	mk.tube("plastic_red", Vector3(-0.3, 1.04, -0.53), Vector3(0.3, 1.04, -0.53), 0.021, 0.021, 7)
	cols.append([Vector3(0, 0.71, -0.01), Vector3(0.58, 0.44, 0.96)])
	cols.append([Vector3(0, 0.25, 0), Vector3(0.5, 0.5, 0.92)])
	_surface(info, "metal", 2.0)

static func _scrap_heap(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	# Core of the heap: crushed lumps of metal rather than one smooth mound.
	for l in [[Vector3(-0.42, 0.2, 0.12), Vector3(0.5, 0.3, 0.42), "rust"], [Vector3(0.36, 0.17, 0.18), Vector3(0.48, 0.26, 0.4), "steel_dark"],
			[Vector3(0.1, 0.24, -0.3), Vector3(0.56, 0.34, 0.4), "rust"], [Vector3(-0.2, 0.42, -0.08), Vector3(0.44, 0.32, 0.36), "steel_dark"],
			[Vector3(0.62, 0.1, -0.22), Vector3(0.3, 0.16, 0.26), "metal_grey"], [Vector3(-0.74, 0.09, -0.26), Vector3(0.26, 0.15, 0.24), "rust"]]:
		mk.sphere(l[2], l[0], l[1], 0)
	var sheets := [
		[Vector3(0.28, 0.48, 0.14), Vector3(1.05, 0.018, 0.68), Vector3(22, 18, -28), "metal_grey"],
		[Vector3(-0.42, 0.52, 0.2), Vector3(0.82, 0.018, 0.62), Vector3(-30, -24, 34), "rust"],
		[Vector3(0.05, 0.7, -0.26), Vector3(0.7, 0.016, 0.54), Vector3(52, 8, 12), "metal_blue"],
		[Vector3(0.68, 0.24, -0.28), Vector3(0.62, 0.016, 0.46), Vector3(-18, 42, 38), "rust"]]
	for sh in sheets:
		mk.box(sh[3], sh[0], sh[1], 0.0, sh[2])
	for p in [[Vector3(-0.92, 0.1, 0.4), Vector3(0.3, 0.72, -0.34), 0.04], [Vector3(0.8, 0.1, 0.5), Vector3(-0.28, 0.86, -0.1), 0.03], [Vector3(-0.56, 0.06, -0.7), Vector3(0.5, 0.44, 0.1), 0.05]]:
		mk.tube("steel_dark", p[0], p[1], p[2], p[2], 7)
		mk.cyl("polymer", p[1], p[2] * 0.62, 0.01, 7, (p[1] - p[0]).normalized())
	mk.push_at(Vector3(0.62, 0.4, 0.55), Vector3(62, 26, 0))
	mk.cyl("steel", Vector3.ZERO, 0.24, 0.13, 12)
	mk.cyl("steel_dark", Vector3.ZERO, 0.16, 0.14, 8)
	mk.cyl("rust", Vector3.ZERO, 0.05, 0.16, 6)
	mk.pop()
	mk.push_at(Vector3(-0.2, 0.84, 0.0), Vector3(14, 48, 22))
	mk.box("rust", Vector3.ZERO, Vector3(0.9, 0.012, 0.09))
	mk.box("rust", Vector3(0, 0.05, 0), Vector3(0.9, 0.1, 0.012))
	mk.box("rust", Vector3(0, 0.1, 0), Vector3(0.9, 0.012, 0.09))
	mk.pop()
	cols.append([Vector3(0, 0.26, 0), Vector3(1.8, 0.52, 1.4)])
	cols.append([Vector3(-0.05, 0.66, -0.05), Vector3(0.9, 0.3, 0.7)])
	_surface(info, "metal", 22.0)

# ------------------------------------------------------------------ exteriors

## Rectangular frame around an opening of w x h whose lower edge is at c.y.
static func _frame(mk: MeshKit, mat: String, c: Vector3, w: float, h: float, t: float, d: float) -> void:
	for s in [-1.0, 1.0]:
		mk.box(mat, c + Vector3(s * (w + t) * 0.5, h * 0.5, 0), Vector3(t, h + t, d), 0.004)
	mk.box(mat, c + Vector3(0, h + t * 0.5, 0), Vector3(w + t * 2.0, t, d), 0.004)

static func _ring(mk: MeshKit, mat: String, c: Vector3, r: float, thick: float, n := 16) -> void:
	for i in n:
		var a := TAU * i / n
		var b := TAU * (i + 1) / n
		mk.tube(mat, c + Vector3(cos(a), sin(a), 0) * r, c + Vector3(cos(b), sin(b), 0) * r, thick, thick, 4)

static func _metal_door(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	_frame(mk, "steel_dark", Vector3(0, 0, 0.05), 1.0, 2.1, 0.08, 0.1)
	mk.box("metal_grey", Vector3(0, 1.05, 0.05), Vector3(0.98, 2.09, 0.05), 0.005)
	mk.box("steel_dark", Vector3(0.18, 1.62, 0.078), Vector3(0.3, 0.42, 0.012))
	mk.box("glass_dirty", Vector3(0.18, 1.62, 0.086), Vector3(0.25, 0.37, 0.006))
	for k in 3:
		mk.box("steel", Vector3(0.18, 1.5 + k * 0.12, 0.09), Vector3(0.25, 0.004, 0.002))
	mk.box("steel", Vector3(0, 1.0, 0.115), Vector3(0.82, 0.05, 0.035), 0.008)
	for x in [-0.39, 0.39]:
		mk.box("steel_dark", Vector3(x, 1.0, 0.09), Vector3(0.06, 0.1, 0.04), 0.006)
	mk.box("steel_dark", Vector3(0, 0.13, 0.079), Vector3(0.96, 0.24, 0.006))
	mk.box("rust", Vector3(-0.22, 0.08, 0.084), Vector3(0.42, 0.11, 0.003))
	for y in [0.3, 1.05, 1.85]:
		mk.cyl("steel", Vector3(-0.5, y, 0.09), 0.018, 0.12, 6)
	mk.box("steel_dark", Vector3(-0.22, 2.03, 0.095), Vector3(0.34, 0.07, 0.07), 0.008)
	mk.tube("steel", Vector3(-0.1, 2.03, 0.13), Vector3(0.22, 2.01, 0.14), 0.012, 0.012, 5)
	cols.append([Vector3(0, 1.09, 0.05), Vector3(1.16, 2.18, 0.1)])
	_surface(info, "metal", 18.0)

static func _wooden_door(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	_frame(mk, "paint_white", Vector3(0, 0, 0.05), 0.92, 2.04, 0.09, 0.11)
	mk.box("wood_dark", Vector3(0, 0.025, 0.09), Vector3(1.14, 0.05, 0.2), 0.006)
	mk.box("siding_green", Vector3(0, 1.04, 0.05), Vector3(0.9, 2.02, 0.05), 0.004)
	for row in 3:
		var h := 0.5 if row < 2 else 0.34
		var y := [1.62, 1.04, 0.42][row] as float
		for s in [-1.0, 1.0]:
			mk.box("plaster_green", Vector3(s * 0.2, y, 0.078), Vector3(0.3, h, 0.008), 0.003)
			mk.box("siding_green", Vector3(s * 0.2, y, 0.084), Vector3(0.22, h - 0.09, 0.008), 0.003)
	mk.box("brass", Vector3(0, 0.76, 0.083), Vector3(0.28, 0.05, 0.008), 0.002)
	mk.box("polymer", Vector3(0, 0.76, 0.088), Vector3(0.2, 0.012, 0.003))
	mk.box("brass", Vector3(0.37, 1.02, 0.08), Vector3(0.05, 0.16, 0.008), 0.002)
	mk.sphere("brass", Vector3(0.37, 1.02, 0.125), Vector3(0.032, 0.032, 0.032))
	mk.tube("brass", Vector3(0.37, 1.02, 0.08), Vector3(0.37, 1.02, 0.11), 0.01, 0.01, 5)
	mk.box("wood", Vector3(-0.28, 0.1, 0.078), Vector3(0.34, 0.09, 0.004), 0.0, Vector3(0, 0, 5))
	cols.append([Vector3(0, 1.07, 0.05), Vector3(1.1, 2.14, 0.12)])
	_surface(info, "wood", 7.0)

## Shared build for garage doors and shop shutters: horizontal slats between guide rails.
static func _slatted_door(mk: MeshKit, cols: Array, info: Dictionary, w: float, h: float, pitch: float, a: String, b: String, padlock: bool) -> void:
	var n := int(h / pitch)
	var step := h / n
	for i in n:
		var y := (i + 0.5) * step
		mk.box(a, Vector3(0, y, 0.055), Vector3(w, step * 0.74, 0.035))
		mk.box(b, Vector3(0, y + step * 0.44, 0.045), Vector3(w, step * 0.16, 0.02))
	for s in [-1.0, 1.0]:
		mk.box("steel_dark", Vector3(s * (w * 0.5 + 0.05), h * 0.5, 0.06), Vector3(0.1, h, 0.12), 0.006)
		mk.box("steel", Vector3(s * (w * 0.5 + 0.1), h * 0.5, 0.06), Vector3(0.012, h - 0.1, 0.05))
	mk.box("metal_grey", Vector3(0, h + 0.17, 0.16), Vector3(w + 0.26, 0.36, 0.32), 0.02)
	mk.box("steel_dark", Vector3(0, h - 0.015, 0.2), Vector3(w + 0.22, 0.03, 0.1))
	for s in [-1.0, 1.0]:
		mk.box("steel_dark", Vector3(s * (w * 0.5 + 0.13), h + 0.17, 0.16), Vector3(0.012, 0.37, 0.33))
	mk.box("steel_dark", Vector3(0, 0.05, 0.075), Vector3(w, 0.1, 0.05), 0.006)
	mk.box("rubber", Vector3(0, 0.012, 0.07), Vector3(w, 0.024, 0.07))
	mk.box("steel", Vector3(0.25, 0.14, 0.1), Vector3(0.22, 0.035, 0.03), 0.006)
	if padlock:
		mk.box("steel", Vector3(-w * 0.32, 0.08, 0.108), Vector3(0.12, 0.05, 0.02))
		mk.box("brass", Vector3(-w * 0.32, 0.055, 0.124), Vector3(0.055, 0.05, 0.022), 0.004)
		mk.tube("steel", Vector3(-w * 0.32, 0.075, 0.124), Vector3(-w * 0.32, 0.11, 0.124), 0.011, 0.011, 5)
	# Wear follows the construction: rust creeps up from the bottom bar and along the guide rails.
	mk.box("rust", Vector3(w * 0.14, 0.125, 0.076), Vector3(w * 0.5, 0.05, 0.003))
	mk.box("rust", Vector3(w * 0.5 + 0.05, 0.3, 0.121), Vector3(0.07, 0.6, 0.002))
	cols.append([Vector3(0, h * 0.5, 0.07), Vector3(w + 0.2, h, 0.14)])
	cols.append([Vector3(0, h + 0.17, 0.16), Vector3(w + 0.26, 0.36, 0.32)])
	_surface(info, "metal", 8.0)

static func _window(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	_frame(mk, "paint_white", Vector3(0, 0.07, 0.05), 0.92, 1.36, 0.08, 0.1)
	mk.box("paint_white", Vector3(0, 0.04, 0.09), Vector3(1.2, 0.05, 0.2), 0.008)
	mk.box("wood", Vector3(0, 0.012, 0.05), Vector3(1.1, 0.03, 0.09))
	mk.box("glass_dirty", Vector3(0, 0.75, 0.04), Vector3(0.9, 1.34, 0.008))
	_frame(mk, "plaster", Vector3(0, 0.08, 0.06), 0.8, 0.6, 0.05, 0.035)
	_frame(mk, "plaster", Vector3(0, 0.74, 0.05), 0.8, 0.6, 0.05, 0.035)
	mk.box("plaster", Vector3(0, 0.1, 0.06), Vector3(0.86, 0.05, 0.035))
	mk.box("plaster", Vector3(0, 0.74, 0.05), Vector3(0.86, 0.05, 0.035))
	mk.box("brass", Vector3(0, 0.79, 0.075), Vector3(0.08, 0.018, 0.018), 0.003)
	cols.append([Vector3(0, 0.75, 0.05), Vector3(1.1, 1.5, 0.12)])
	_surface(info, "wood", 3.0)

static func _air_conditioner(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var m := "plastic_white"
	mk.box(m, Vector3(0, 0.42, 0), Vector3(0.9, 0.68, 0.36), 0.012)
	mk.box("metal_grey", Vector3(0, 0.78, 0), Vector3(0.94, 0.03, 0.4), 0.006)
	mk.cyl("steel_dark", Vector3(-0.12, 0.42, 0.178), 0.285, 0.012, 16, Vector3.BACK)
	for i in 3:
		var a := TAU * i / 3.0 + 0.3
		mk.push_at(Vector3(-0.12, 0.42, 0.19), Vector3(0, 0, rad_to_deg(a)))
		mk.box("metal_grey", Vector3(0.14, 0, 0), Vector3(0.24, 0.12, 0.006), 0.0, Vector3(16, 0, 0))
		mk.pop()
	mk.cyl("steel", Vector3(-0.12, 0.42, 0.2), 0.045, 0.03, 8, Vector3.BACK)
	for r in [0.1, 0.17, 0.235, 0.29]:
		_ring(mk, "steel", Vector3(-0.12, 0.42, 0.214), r, 0.004, 18)
	for k in 4:
		var t := TAU * k / 8.0
		mk.tube("steel", Vector3(-0.12 - cos(t) * 0.29, 0.42 - sin(t) * 0.29, 0.214), Vector3(-0.12 + cos(t) * 0.29, 0.42 + sin(t) * 0.29, 0.214), 0.004, 0.004, 3)
	for k in 9:
		mk.box("metal_grey", Vector3(0.32, 0.17 + k * 0.058, 0.183), Vector3(0.18, 0.012, 0.012))
	mk.box("metal_grey", Vector3(0.32, 0.67, 0.184), Vector3(0.16, 0.05, 0.008))
	mk.tube("brass", Vector3(0.46, 0.2, 0.08), Vector3(0.58, 0.2, 0.08), 0.014, 0.014, 6)
	mk.tube("brass", Vector3(0.58, 0.2, 0.08), Vector3(0.58, 0.72, 0.03), 0.014, 0.014, 6)
	mk.tube("polymer", Vector3(0.46, 0.27, 0.0), Vector3(0.54, 0.27, 0.0), 0.024, 0.024, 6)
	mk.tube("polymer", Vector3(0.54, 0.27, 0.0), Vector3(0.54, 0.74, -0.02), 0.024, 0.024, 6)
	for x in [-0.34, 0.34]:
		mk.box("steel_dark", Vector3(x, 0.05, 0), Vector3(0.09, 0.1, 0.44), 0.006)
		mk.box("rubber", Vector3(x, 0.012, 0), Vector3(0.1, 0.024, 0.46))
	mk.box("rust", Vector3(-0.3, 0.12, 0.183), Vector3(0.36, 0.07, 0.003))
	cols.append([Vector3(0.05, 0.4, 0), Vector3(1.05, 0.8, 0.42)])
	_surface(info, "metal", 6.0)

static func _rain_gutter(mk: MeshKit, _cols: Array, info: Dictionary) -> void:
	var u := PackedVector2Array([
		Vector2(0.0, 0.14), Vector2(0.012, 0.14), Vector2(0.012, 0.05), Vector2(0.04, 0.018), Vector2(0.09, 0.018),
		Vector2(0.118, 0.05), Vector2(0.126, 0.13), Vector2(0.142, 0.13), Vector2(0.13, 0.04), Vector2(0.098, 0.0),
		Vector2(0.03, 0.0), Vector2(0.0, 0.04)])
	mk.push_at(Vector3(0, 0, 0.0), Vector3(0, -90, 0))
	mk.extrude("metal_grey", u, 3.0)
	mk.pop()
	for s in [-1.0, 1.0]:
		mk.box("steel_dark", Vector3(s * 1.5, 0.075, 0.066), Vector3(0.012, 0.15, 0.14))
	for x in [-1.2, -0.4, 0.4, 1.2]:
		mk.box("steel_dark", Vector3(x, 0.145, 0.07), Vector3(0.025, 0.008, 0.15))
		mk.box("steel_dark", Vector3(x, 0.09, 0.006), Vector3(0.035, 0.11, 0.012))
	mk.tube("metal_grey", Vector3(1.1, 0.01, 0.07), Vector3(1.1, -0.1, 0.07), 0.035, 0.035, 8)
	mk.box("stain", Vector3(-0.55, 0.019, 0.066), Vector3(0.9, 0.003, 0.06))
	mk.box("rust", Vector3(0.35, 0.05, 0.127), Vector3(0.3, 0.05, 0.004), 0.0, Vector3(-8, 0, 0))
	_surface(info, "metal", 1.0)
	info.shadow = false

static func _drainpipe(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var m := "metal_grey"
	var r := 0.042
	mk.tube(m, Vector3(0, 0.14, 0.075), Vector3(0, 2.62, 0.075), r, r, 8)
	mk.tube(m, Vector3(0, 2.62, 0.075), Vector3(0.14, 2.8, 0.14), r, r, 8)
	mk.tube(m, Vector3(0.14, 2.8, 0.14), Vector3(0.14, 3.0, 0.14), r, r, 8)
	mk.tube(m, Vector3(0, 0.14, 0.075), Vector3(0, 0.05, 0.19), r, r * 1.2, 8)
	mk.cyl("steel_dark", Vector3(0, 0.04, 0.2), r * 1.35, 0.018, 8, Vector3(0, 0.6, 0.8))
	for y in [0.45, 1.3, 2.15]:
		mk.cyl("steel_dark", Vector3(0, y, 0.075), r + 0.008, 0.035, 8)
		mk.box("steel_dark", Vector3(0, y, 0.018), Vector3(0.14, 0.03, 0.036))
		for s in [-1.0, 1.0]:
			mk.cyl("steel", Vector3(s * 0.055, y, 0.04), 0.006, 0.012, 5, Vector3.BACK)
	mk.cyl("steel_dark", Vector3(0, 1.72, 0.075), r + 0.005, 0.05, 8)
	mk.box("rust", Vector3(0.02, 0.56, 0.116), Vector3(0.04, 0.22, 0.003))
	cols.append([Vector3(0, 1.5, 0.08), Vector3(0.1, 3.0, 0.1)])
	_surface(info, "metal", 1.0)

static func _fire_ladder(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var m := "metal_black"
	var deck := 3.0
	for s in [-1.0, 1.0]:
		mk.box(m, Vector3(s * 0.26, deck * 0.5, 0.74), Vector3(0.05, deck, 0.018))
		mk.tube(m, Vector3(s * 0.26, deck, 0.74), Vector3(s * 0.26, deck + 0.42, 0.74), 0.012, 0.012, 5)
		mk.box("steel_dark", Vector3(s * 0.26, 0.02, 0.74), Vector3(0.07, 0.04, 0.04))
		mk.box(m, Vector3(s * 0.62, deck, 0.45), Vector3(0.04, 0.09, 0.9))
		mk.tube(m, Vector3(s * 0.62, deck + 0.05, 0.86), Vector3(s * 0.62, deck + 0.98, 0.86), 0.014, 0.014, 5)
		mk.tube(m, Vector3(s * 0.62, deck + 0.05, 0.06), Vector3(s * 0.62, deck + 0.98, 0.06), 0.014, 0.014, 5)
		mk.tube(m, Vector3(s * 0.62, deck + 0.98, 0.86), Vector3(s * 0.62, deck + 0.98, 0.0), 0.016, 0.016, 5)
		mk.tube(m, Vector3(s * 0.62, deck + 0.52, 0.86), Vector3(s * 0.62, deck + 0.52, 0.0), 0.01, 0.01, 4)
		mk.tube(m, Vector3(s * 0.62, deck - 0.03, 0.82), Vector3(s * 0.62, deck - 0.45, 0.02), 0.014, 0.014, 5)
	for i in 11:
		mk.tube("steel_dark", Vector3(-0.26, 0.24 + i * 0.27, 0.74), Vector3(0.26, 0.24 + i * 0.27, 0.74), 0.012, 0.012, 5)
	for k in 12:
		mk.box("steel_dark", Vector3(-0.56 + k * 0.102, deck + 0.01, 0.45), Vector3(0.05, 0.03, 0.86))
	mk.box(m, Vector3(0, deck, 0.89), Vector3(1.28, 0.09, 0.04))
	mk.box(m, Vector3(0, deck, 0.02), Vector3(1.28, 0.09, 0.04))
	for x in [-0.62, -0.32, 0.32, 0.62]:
		mk.tube(m, Vector3(x, deck + 0.05, 0.86), Vector3(x, deck + 0.98, 0.86), 0.01, 0.01, 4)
	for y in [deck + 0.52, deck + 0.98]:
		mk.tube(m, Vector3(-0.62, y, 0.86), Vector3(-0.3, y, 0.86), 0.012, 0.012, 4)
		mk.tube(m, Vector3(0.3, y, 0.86), Vector3(0.62, y, 0.86), 0.012, 0.012, 4)
	mk.box("rust", Vector3(0.26, 1.3, 0.75), Vector3(0.054, 0.5, 0.004))
	cols.append([Vector3(0, deck, 0.45), Vector3(1.28, 0.09, 0.92)])
	cols.append([Vector3(0, deck * 0.5, 0.74), Vector3(0.58, deck, 0.05)])
	for s in [-1.0, 1.0]:
		cols.append([Vector3(s * 0.62, deck + 0.5, 0.45), Vector3(0.04, 1.0, 0.9)])
	_surface(info, "metal", 3.0)

## Climbs toward -Z. The single slanted collision box lets players and infected walk up it.
static func _exterior_stairs(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var rise := 3.0
	var run := 3.6
	var deg := rad_to_deg(atan2(rise, run))
	var length := sqrt(rise * rise + run * run)
	var steps := 16
	var mid := Vector3(0, rise * 0.5 - 0.02, 0)
	for s in [-1.0, 1.0]:
		mk.box("metal_grey", mid + Vector3(s * 0.56, -0.04, 0), Vector3(0.05, 0.26, length), 0.004, Vector3(deg, 0, 0))
		mk.tube("steel_dark", Vector3(s * 0.56, 0.98, run * 0.5), Vector3(s * 0.56, rise + 0.98, -run * 0.5), 0.022, 0.022, 6)
		for k in 6:
			var t := k / 5.0
			var b := Vector3(s * 0.56, t * rise + 0.05, run * 0.5 - t * run)
			mk.tube("steel_dark", b, b + Vector3(0, 0.93, 0), 0.016, 0.016, 5)
		mk.tube("steel_dark", Vector3(s * 0.56, 0.52, run * 0.5), Vector3(s * 0.56, rise + 0.52, -run * 0.5), 0.01, 0.01, 4)
		mk.box("concrete_dark", Vector3(s * 0.56, 0.05, run * 0.5 + 0.02), Vector3(0.2, 0.1, 0.24), 0.01)
	for i in steps:
		var t := (i + 0.5) / steps
		var c := Vector3(0, t * rise, run * 0.5 - t * run)
		mk.box("steel_dark", c, Vector3(1.08, 0.025, 0.25), 0.004)
		mk.box("metal_galv", c + Vector3(0, 0.016, 0.095), Vector3(1.06, 0.01, 0.05))
	mk.box("rust", mid + Vector3(0.56, 0.1, 0), Vector3(0.054, 0.05, 1.2), 0.0, Vector3(deg, 0, 0))
	cols.append([mid, Vector3(1.16, 0.12, length), Vector3(deg, 0, 0)])
	for s in [-1.0, 1.0]:
		cols.append([mid + Vector3(s * 0.585, 0.55, 0), Vector3(0.03, 1.1, length), Vector3(deg, 0, 0)])
	_surface(info, "metal", 8.0)

static func _awning(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var w := 3.0
	var d := 1.15
	var drop := 0.55
	var deg := rad_to_deg(atan2(drop, d))
	var slope := sqrt(d * d + drop * drop)
	var n := 12
	for i in n:
		var x := -w * 0.5 + (i + 0.5) * w / n
		var m := "fabric_red" if i % 2 == 0 else "canvas"
		mk.box(m, Vector3(x, 1.1 - drop * 0.5, d * 0.5), Vector3(w / n, 0.012, slope), 0.0, Vector3(deg, 0, 0))
		mk.box(m, Vector3(x, 0.5, d), Vector3(w / n, 0.1, 0.012))
		mk.poly(m, [Vector3(x - w / n * 0.5, 0.45, d), Vector3(x + w / n * 0.5, 0.45, d), Vector3(x, 0.37, d)], Vector3.BACK)
	mk.tube("steel_dark", Vector3(-w * 0.5, 0.55, d), Vector3(w * 0.5, 0.55, d), 0.018, 0.018, 6)
	mk.box("steel_dark", Vector3(0, 1.11, 0.02), Vector3(w + 0.06, 0.06, 0.04))
	for s in [-1.0, 1.0]:
		var x: float = s * (w * 0.5 - 0.02)
		mk.tube("steel_dark", Vector3(x, 1.1, 0.02), Vector3(x, 0.55, d), 0.014, 0.014, 5)
		mk.tube("steel_dark", Vector3(x, 0.32, 0.02), Vector3(x, 0.55, d), 0.014, 0.014, 5)
		mk.box("steel_dark", Vector3(x, 0.32, 0.012), Vector3(0.06, 0.1, 0.024))
	cols.append([Vector3(0, 0.83, d * 0.5), Vector3(w, 0.05, slope), Vector3(deg, 0, 0)])
	_surface(info, "wood", 0.5)

static func _shop_sign(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	mk.box("metal_black", Vector3(0, 0.5, 0.62), Vector3(0.2, 0.86, 0.98), 0.012)
	for s in [-1.0, 1.0]:
		mk.box("paper", Vector3(s * 0.102, 0.5, 0.62), Vector3(0.005, 0.74, 0.86))
		mk.box("metal_red", Vector3(s * 0.105, 0.72, 0.62), Vector3(0.004, 0.13, 0.7))
		mk.box("stain", Vector3(s * 0.106, 0.32, 0.5), Vector3(0.002, 0.3, 0.05))
	mk.tube("steel_dark", Vector3(0, 0.96, 0.02), Vector3(0, 0.96, 1.05), 0.018, 0.018, 6)
	mk.tube("steel_dark", Vector3(0, 0.56, 0.02), Vector3(0, 0.95, 0.74), 0.014, 0.014, 5)
	for z in [0.32, 0.92]:
		mk.tube("steel_dark", Vector3(0, 0.93, z), Vector3(0, 0.96, z), 0.008, 0.008, 4)
	mk.box("steel_dark", Vector3(0, 0.76, 0.012), Vector3(0.14, 0.5, 0.024))
	cols.append([Vector3(0, 0.5, 0.62), Vector3(0.2, 0.86, 0.98)])
	_surface(info, "metal", 2.0)

static func _security_camera(mk: MeshKit, _cols: Array, info: Dictionary) -> void:
	mk.box("plastic_grey", Vector3(0, 0.12, 0.012), Vector3(0.1, 0.14, 0.024), 0.004)
	mk.tube("plastic_white", Vector3(0, 0.12, 0.02), Vector3(0, 0.15, 0.12), 0.017, 0.017, 6)
	mk.sphere("plastic_grey", Vector3(0, 0.15, 0.12), Vector3(0.028, 0.028, 0.028))
	mk.push_at(Vector3(0, 0.2, 0.17), Vector3(18, 12, 0))
	mk.box("plastic_white", Vector3.ZERO, Vector3(0.09, 0.09, 0.25), 0.012)
	mk.box("plastic_grey", Vector3(0, 0.05, 0.03), Vector3(0.11, 0.012, 0.3), 0.003)
	mk.cyl("polymer", Vector3(0, 0, 0.13), 0.034, 0.03, 10, Vector3.BACK)
	mk.cyl("glass_blue", Vector3(0, 0, 0.147), 0.024, 0.004, 10, Vector3.BACK)
	mk.cyl("light_red", Vector3(0.03, -0.03, 0.127), 0.005, 0.004, 5, Vector3.BACK)
	mk.tube("polymer", Vector3(0, -0.02, -0.126), Vector3(0, -0.07, -0.16), 0.006, 0.006, 4)
	mk.pop()
	info.shadow = false
	_surface(info, "metal", 1.0)

static func _electrical_box(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	mk.box("metal_grey", Vector3(0, 0.42, 0.1), Vector3(0.6, 0.76, 0.2), 0.008)
	mk.box("metal_grey", Vector3(0, 0.42, 0.205), Vector3(0.56, 0.72, 0.016), 0.004)
	mk.box("steel_dark", Vector3(0, 0.8, 0.14), Vector3(0.66, 0.025, 0.28), 0.004, Vector3(6, 0, 0))
	for y in [0.2, 0.64]:
		mk.cyl("steel", Vector3(-0.29, y, 0.21), 0.012, 0.075, 6)
	mk.box("steel_dark", Vector3(0.21, 0.42, 0.216), Vector3(0.05, 0.13, 0.012), 0.003)
	mk.box("polymer", Vector3(0.21, 0.4, 0.229), Vector3(0.022, 0.08, 0.018), 0.004)
	mk.box("warning_yellow", Vector3(0, 0.6, 0.214), Vector3(0.14, 0.12, 0.002))
	mk.poly("warning_stripe", [Vector3(-0.04, 0.565, 0.216), Vector3(0.04, 0.565, 0.216), Vector3(0, 0.635, 0.216)], Vector3.BACK)
	for k in 4:
		mk.box("steel_dark", Vector3(-0.08, 0.14 + k * 0.03, 0.214), Vector3(0.26, 0.01, 0.002))
	mk.tube("steel", Vector3(0.12, 0.06, 0.1), Vector3(0.12, -0.0, 0.1), 0.035, 0.035, 8)
	mk.cyl("steel_dark", Vector3(0.12, 0.05, 0.1), 0.046, 0.024, 8)
	mk.tube("steel", Vector3(-0.14, 0.06, 0.08), Vector3(-0.14, 0.0, 0.08), 0.022, 0.022, 7)
	mk.box("rust", Vector3(-0.18, 0.09, 0.2052), Vector3(0.2, 0.09, 0.002))
	cols.append([Vector3(0, 0.42, 0.11), Vector3(0.62, 0.8, 0.23)])
	_surface(info, "metal", 8.0)

static func _fence_gate(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var w := 1.4
	var h := 1.9
	var m := "metal_galv"
	mk.tube("steel_dark", Vector3(-w * 0.5 - 0.09, 0, 0), Vector3(-w * 0.5 - 0.09, h + 0.2, 0), 0.05, 0.05, 8)
	mk.sphere("steel_dark", Vector3(-w * 0.5 - 0.09, h + 0.22, 0), Vector3(0.056, 0.04, 0.056))
	mk.cyl("concrete_dark", Vector3(-w * 0.5 - 0.09, 0.03, 0), 0.13, 0.06, 8)
	mk.tube("steel_dark", Vector3(w * 0.5 + 0.09, 0, 0), Vector3(w * 0.5 + 0.09, h + 0.2, 0), 0.05, 0.05, 8)
	mk.sphere("steel_dark", Vector3(w * 0.5 + 0.09, h + 0.22, 0), Vector3(0.056, 0.04, 0.056))
	mk.cyl("concrete_dark", Vector3(w * 0.5 + 0.09, 0.03, 0), 0.13, 0.06, 8)
	var hw := w * 0.5
	for p in [[Vector3(-hw, 0.08, 0), Vector3(hw, 0.08, 0)], [Vector3(-hw, h, 0), Vector3(hw, h, 0)], [Vector3(-hw, 0.08, 0), Vector3(-hw, h, 0)], [Vector3(hw, 0.08, 0), Vector3(hw, h, 0)], [Vector3(-hw, 0.08, 0), Vector3(hw, h, 0)]]:
		mk.tube(m, p[0], p[1], 0.024, 0.024, 6)
	mk.tube(m, Vector3(-hw, 0.99, 0), Vector3(hw, 0.99, 0), 0.016, 0.016, 5)
	mk.box("chainlink", Vector3(0, (h + 0.08) * 0.5, 0), Vector3(w, h - 0.08, 0.01))
	for y in [0.32, 1.66]:
		mk.cyl("steel", Vector3(-hw - 0.03, y, 0), 0.03, 0.07, 6)
		mk.box("steel_dark", Vector3(-hw - 0.01, y, 0), Vector3(0.09, 0.03, 0.03))
	mk.box("steel_dark", Vector3(hw + 0.015, 1.04, 0), Vector3(0.12, 0.05, 0.04), 0.006)
	mk.tube("steel", Vector3(hw - 0.1, 1.08, 0.03), Vector3(hw + 0.1, 1.08, 0.03), 0.009, 0.009, 4)
	for k in 5:
		mk.sphere("steel_dark", Vector3(hw + 0.02 - k * 0.018, 0.98 - k * 0.012, 0.045), Vector3(0.017, 0.012, 0.007), 0)
	mk.box("brass", Vector3(hw - 0.06, 0.9, 0.05), Vector3(0.05, 0.05, 0.022), 0.004)
	cols.append([Vector3(0, h * 0.5, 0), Vector3(w + 0.28, h + 0.1, 0.1)])
	_surface(info, "metal", 2.0)

static func _satellite_dish(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	for a in [0.0, 2.09, 4.19]:
		var f := Vector3(cos(a), 0, sin(a)) * 0.42
		mk.tube("steel_dark", Vector3(0, 0.46, 0), f + Vector3(0, 0.02, 0), 0.018, 0.018, 5)
		mk.box("concrete_dark", f + Vector3(0, 0.035, 0), Vector3(0.2, 0.07, 0.2), 0.012)
	mk.tube("steel", Vector3(0, 0.02, 0), Vector3(0, 0.74, 0), 0.03, 0.03, 8)
	mk.push_at(Vector3(0, 0.78, 0.04), Vector3(58, 0, 0))
	var radius := 0.5
	var depth := 0.16
	var rings := 5
	var sides := 16
	for j in rings:
		var t0 := float(j) / rings
		var t1 := float(j + 1) / rings
		var r0 := radius * t0
		var r1 := radius * t1
		var y0 := depth * t0 * t0
		var y1 := depth * t1 * t1
		for k in sides:
			var a := TAU * k / sides
			var b := TAU * (k + 1) / sides
			var p0 := Vector3(cos(a) * r0, y0, sin(a) * r0)
			var p1 := Vector3(cos(b) * r0, y0, sin(b) * r0)
			var p2 := Vector3(cos(b) * r1, y1, sin(b) * r1)
			var p3 := Vector3(cos(a) * r1, y1, sin(a) * r1)
			var mid_dir := Vector3(cos((a + b) * 0.5), 0, sin((a + b) * 0.5))
			var inward := Vector3.UP - mid_dir * (2.0 * depth * (t0 + t1) * 0.5 / radius)
			mk.quad("plastic_white", p0, p1, p2, p3, inward)
			var down := Vector3(0, -0.012, 0)
			mk.quad("metal_grey", p0 + down, p1 + down, p2 + down, p3 + down, -inward)
	_ring_y(mk, "steel_dark", depth, radius, 0.012, sides)
	mk.tube("steel_dark", Vector3(0, -0.012, -radius * 0.82), Vector3(0, 0.46, -0.03), 0.012, 0.012, 5)
	mk.box("polymer", Vector3(0, 0.47, 0), Vector3(0.07, 0.08, 0.09), 0.008)
	mk.cyl("plastic_white", Vector3(0, 0.42, 0), 0.03, 0.02, 8)
	mk.cyl("steel_dark", Vector3(0, -0.03, 0), 0.07, 0.05, 8)
	mk.pop()
	cols.append([Vector3(0, 0.38, 0), Vector3(0.12, 0.76, 0.12)])
	cols.append([Vector3(0, 0.86, 0.06), Vector3(0.96, 0.62, 0.34), Vector3(58, 0, 0)])
	_surface(info, "metal", 1.0)

static func _ring_y(mk: MeshKit, mat: String, y: float, r: float, thick: float, n: int) -> void:
	for i in n:
		var a := TAU * i / n
		var b := TAU * (i + 1) / n
		mk.tube(mat, Vector3(cos(a) * r, y, sin(a) * r), Vector3(cos(b) * r, y, sin(b) * r), thick, thick, 4)

static func _window_barricade(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	_frame(mk, "plaster", Vector3(0, 0.07, 0.04), 0.92, 1.36, 0.08, 0.08)
	mk.box("plaster", Vector3(0, 0.04, 0.07), Vector3(1.18, 0.05, 0.16), 0.006)
	mk.box("polymer", Vector3(0, 0.75, 0.01), Vector3(0.94, 1.38, 0.01))
	var boards := [
		[0.26, 1.24, -2.0, "wood"], [0.56, 1.3, 3.0, "plywood"], [0.84, 1.22, -4.0, "wood_dark"],
		[1.12, 1.3, 2.0, "wood"], [1.38, 1.2, -3.0, "plywood"]]
	for b in boards:
		mk.box(b[3], Vector3(0.02, b[0], 0.1), Vector3(b[1], 0.2, 0.028), 0.003, Vector3(0, 0, b[2]))
		for s in [-1.0, 1.0]:
			mk.cyl("steel", Vector3(s * 0.54, float(b[0]) + s * deg_to_rad(float(b[2])) * 0.54 + 0.05, 0.116), 0.007, 0.006, 5, Vector3.BACK)
			mk.cyl("steel", Vector3(s * 0.54, float(b[0]) + s * deg_to_rad(float(b[2])) * 0.54 - 0.05, 0.116), 0.007, 0.006, 5, Vector3.BACK)
	mk.box("wood_dark", Vector3(0, 0.78, 0.132), Vector3(1.58, 0.17, 0.03), 0.003, Vector3(0, 0, 49))
	for t in [-0.62, 0.62]:
		mk.cyl("steel", Vector3(t * 0.66, 0.78 + t * 0.755, 0.15), 0.008, 0.006, 5, Vector3.BACK)
	cols.append([Vector3(0, 0.75, 0.07), Vector3(1.28, 1.5, 0.16)])
	_surface(info, "wood", 9.0)

static func _entrance_canopy(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var w := 3.6
	var d := 2.2
	var top := 3.2
	mk.box("concrete", Vector3(0, top - 0.14, d * 0.5), Vector3(w, 0.28, d), 0.02)
	mk.box("concrete_panel", Vector3(0, top + 0.03, d * 0.5 - 0.01), Vector3(w - 0.12, 0.06, d - 0.14), 0.008)
	mk.box("concrete_dark", Vector3(0, top - 0.3, d * 0.5), Vector3(w - 0.22, 0.04, d - 0.22))
	mk.box("steel_dark", Vector3(0, top - 0.14, d + 0.004), Vector3(w - 0.1, 0.06, 0.006))
	for x in [-0.9, 0.0, 0.9]:
		mk.box("metal_white", Vector3(x, top - 0.33, d * 0.55), Vector3(0.5, 0.03, 0.14), 0.004)
		mk.box("screen_off", Vector3(x, top - 0.35, d * 0.55), Vector3(0.44, 0.008, 0.1))
	for s in [-1.0, 1.0]:
		var x: float = s * (w * 0.5 - 0.24)
		mk.box("concrete_white", Vector3(x, (top - 0.28) * 0.5, d - 0.26), Vector3(0.32, top - 0.28, 0.32), 0.02)
		mk.box("concrete_dark", Vector3(x, 0.09, d - 0.26), Vector3(0.42, 0.18, 0.42), 0.02)
		mk.box("concrete_panel", Vector3(x, top - 0.34, d - 0.26), Vector3(0.4, 0.12, 0.4), 0.015)
	mk.tube("metal_grey", Vector3(w * 0.5 - 0.1, top + 0.01, 0.2), Vector3(w * 0.5 - 0.1, 0.02, 0.2), 0.04, 0.04, 7)
	mk.box("crack", Vector3(-0.7, top - 0.14, d + 0.008), Vector3(0.012, 0.26, 0.002), 0.0, Vector3(0, 0, 18))
	cols.append([Vector3(0, top - 0.11, d * 0.5), Vector3(w, 0.34, d)])
	for s in [-1.0, 1.0]:
		cols.append([Vector3(s * (w * 0.5 - 0.24), (top - 0.28) * 0.5, d - 0.26), Vector3(0.42, top - 0.28, 0.42)])
	_surface(info, "concrete", 60.0)

# ------------------------------------------------------------------ industrial

static func _lathe(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var g := "plaster_green"
	# Cast pedestals with a chip tray between them.
	for x in [-0.82, 0.82]:
		mk.push_at(Vector3(x, 0, 0), Vector3(0, 90, 0))
		mk.extrude(g, PackedVector2Array([Vector2(-0.3, 0.0), Vector2(0.3, 0.0), Vector2(0.3, 0.07), Vector2(0.22, 0.1), Vector2(0.16, 0.84), Vector2(-0.16, 0.84), Vector2(-0.22, 0.1), Vector2(-0.3, 0.07)]), 0.44)
		mk.pop()
		mk.box("steel_dark", Vector3(x, 0.45, 0.112), Vector3(0.22, 0.34, 0.012), 0.004)
	mk.box("steel_dark", Vector3(0, 0.74, 0.03), Vector3(1.5, 0.05, 0.52))
	mk.box("rust", Vector3(0, 0.77, 0.03), Vector3(1.4, 0.012, 0.44))
	# Bed and ways.
	mk.box(g, Vector3(0.06, 0.93, 0), Vector3(2.3, 0.2, 0.42), 0.012)
	for z in [-0.14, 0.14]:
		mk.box("steel", Vector3(0.12, 1.05, z), Vector3(2.1, 0.04, 0.08), 0.012)
	mk.box("steel_dark", Vector3(0.1, 0.9, 0.222), Vector3(2.0, 0.018, 0.018))
	mk.tube("steel", Vector3(-0.8, 0.86, 0.226), Vector3(1.12, 0.86, 0.226), 0.011, 0.011, 6)
	# Headstock.
	mk.push_at(Vector3(-0.78, 1.03, 0), Vector3(0, 90, 0))
	mk.extrude(g, PackedVector2Array([Vector2(-0.25, 0.0), Vector2(0.25, 0.0), Vector2(0.25, 0.3), Vector2(0.18, 0.44), Vector2(-0.18, 0.44), Vector2(-0.25, 0.3)]), 0.62)
	mk.pop()
	mk.box("steel_dark", Vector3(-0.78, 1.3, 0.252), Vector3(0.46, 0.2, 0.008))
	for i in 3:
		var x := -0.93 + i * 0.15
		mk.cyl("polymer", Vector3(x, 1.3, 0.268), 0.032, 0.03, 8, Vector3.BACK)
		mk.tube("steel", Vector3(x, 1.3, 0.28), Vector3(x + 0.03, 1.355, 0.335), 0.007, 0.007, 4)
		mk.sphere("polymer", Vector3(x + 0.03, 1.36, 0.34), Vector3(0.017, 0.017, 0.017))
	# Spindle and three-jaw chuck.
	mk.cyl("steel_dark", Vector3(-0.42, 1.25, 0), 0.085, 0.1, 12, Vector3.RIGHT)
	mk.cyl("steel", Vector3(-0.32, 1.25, 0), 0.135, 0.11, 14, Vector3.RIGHT)
	for i in 3:
		var a := TAU * i / 3.0 + 0.5
		mk.push_at(Vector3(-0.255, 1.25 + sin(a) * 0.07, cos(a) * 0.07), Vector3(rad_to_deg(-a), 0, 0))
		mk.box("steel_dark", Vector3.ZERO, Vector3(0.05, 0.03, 0.09), 0.004)
		mk.pop()
	mk.tube("steel", Vector3(-0.25, 1.25, 0), Vector3(0.14, 1.25, 0), 0.024, 0.024, 8)
	# Carriage, apron, cross slide and tool post.
	mk.box(g, Vector3(0.22, 1.09, 0), Vector3(0.42, 0.05, 0.56), 0.008)
	mk.box(g, Vector3(0.22, 0.88, 0.25), Vector3(0.46, 0.34, 0.08), 0.01)
	_handwheel(mk, Vector3(0.1, 0.88, 0.34), 0.075, Vector3.BACK)
	mk.cyl("steel_dark", Vector3(0.33, 0.95, 0.3), 0.024, 0.03, 7, Vector3.BACK)
	mk.tube("steel", Vector3(0.33, 0.95, 0.31), Vector3(0.37, 0.87, 0.37), 0.007, 0.007, 4)
	mk.box("steel_dark", Vector3(0.22, 1.135, 0.02), Vector3(0.2, 0.04, 0.44), 0.006)
	mk.box("steel", Vector3(0.22, 1.175, -0.02), Vector3(0.15, 0.04, 0.2), 0.005)
	mk.box("steel_dark", Vector3(0.22, 1.235, -0.03), Vector3(0.11, 0.08, 0.11), 0.005)
	mk.box("steel", Vector3(0.2, 1.235, 0.05), Vector3(0.022, 0.018, 0.16))
	mk.tube("steel", Vector3(0.22, 1.275, -0.03), Vector3(0.3, 1.33, 0.08), 0.008, 0.008, 4)
	mk.sphere("polymer", Vector3(0.3, 1.335, 0.085), Vector3(0.021, 0.021, 0.021))
	_handwheel(mk, Vector3(0.22, 1.135, 0.31), 0.052, Vector3.BACK)
	# Tailstock.
	mk.box(g, Vector3(0.96, 1.1, 0), Vector3(0.26, 0.06, 0.34), 0.008)
	mk.box(g, Vector3(0.96, 1.2, 0), Vector3(0.24, 0.16, 0.2), 0.012)
	mk.cyl(g, Vector3(0.96, 1.25, 0), 0.075, 0.26, 10, Vector3.RIGHT)
	mk.tube("steel", Vector3(0.82, 1.25, 0), Vector3(0.74, 1.25, 0), 0.028, 0.006, 8)
	mk.tube("steel", Vector3(1.08, 1.25, 0), Vector3(1.16, 1.25, 0), 0.016, 0.016, 6)
	_handwheel(mk, Vector3(1.17, 1.25, 0), 0.07, Vector3.RIGHT)
	cols.append([Vector3(0.06, 0.52, 0), Vector3(2.3, 1.04, 0.62)])
	cols.append([Vector3(-0.78, 1.25, 0), Vector3(0.62, 0.44, 0.5)])
	cols.append([Vector3(0.22, 1.18, 0), Vector3(0.3, 0.26, 0.5)])
	cols.append([Vector3(0.98, 1.2, 0), Vector3(0.36, 0.24, 0.3)])
	_surface(info, "metal", 45.0)

## Rounded tank end: base circle at `base`, bulging along `axis`.
static func _dome(mk: MeshKit, mat: String, base: Vector3, r: float, h: float, axis := Vector3.UP, sides := 16) -> void:
	for j in 4:
		var a0 := (j / 4.0) * PI * 0.5
		var a1 := ((j + 1) / 4.0) * PI * 0.5
		mk.tube(mat, base + axis * h * sin(a0), base + axis * h * sin(a1), r * cos(a0), maxf(r * cos(a1), 0.001), sides)

## Bolted pipe flange.
static func _flange(mk: MeshKit, c: Vector3, r: float, t: float, axis: Vector3, mat := "steel_dark") -> void:
	mk.cyl(mat, c, r, t, 12, axis)
	var a := axis.normalized()
	var u := a.cross(Vector3.UP if absf(a.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := a.cross(u).normalized()
	for i in 8:
		var ang := TAU * i / 8.0
		mk.cyl("steel", c + (u * cos(ang) + v * sin(ang)) * r * 0.8, r * 0.08, t * 1.35, 6, a)

## Round dial facing +Z.
static func _gauge(mk: MeshKit, c: Vector3, r: float) -> void:
	mk.cyl("steel", c, r, r * 0.5, 10, Vector3.BACK)
	mk.cyl("paper", c + Vector3(0, 0, r * 0.27), r * 0.8, 0.002, 10, Vector3.BACK)
	mk.box("medical_red", c + Vector3(r * 0.22, r * 0.2, r * 0.29), Vector3(r * 0.7, r * 0.09, 0.002), 0.0, Vector3(0, 0, 42))

## Vertical chain hanging from `top`; links alternate between the X and Z planes.
static func _chain(mk: MeshKit, mat: String, top: Vector3, n: int, pitch: float, w: float, t: float) -> void:
	for i in n:
		var c := top - Vector3(0, (i + 0.5) * pitch, 0)
		var side := Vector3(w, 0, 0) if i % 2 == 0 else Vector3(0, 0, w)
		var up := Vector3(0, pitch * 0.62, 0)
		mk.tube(mat, c + up + side * 0.55, c - up + side * 0.55, t, t, 4)
		mk.tube(mat, c + up - side * 0.55, c - up - side * 0.55, t, t, 4)
		mk.tube(mat, c + up + side * 0.55, c + up - side * 0.55, t, t, 4)
		mk.tube(mat, c - up + side * 0.55, c - up - side * 0.55, t, t, 4)

## Forged hook in the XY plane, tapering to its tip. `c` is the centre of the throat.
static func _hook(mk: MeshKit, mat: String, c: Vector3, r: float, thick: float) -> void:
	var n := 10
	mk.tube(mat, c + Vector3(0.0, r * 1.75, 0), c + Vector3(r, r * 0.2, 0), thick * 0.8, thick, 7)
	mk.tube(mat, c + Vector3(r, r * 0.2, 0), c + Vector3(r, 0, 0), thick, thick, 7)
	for i in n:
		var t0 := float(i) / n
		var t1 := float(i + 1) / n
		var a0 := -t0 * deg_to_rad(215.0)
		var a1 := -t1 * deg_to_rad(215.0)
		mk.tube(mat, c + Vector3(cos(a0), sin(a0), 0) * r, c + Vector3(cos(a1), sin(a1), 0) * r, lerpf(thick, thick * 0.3, t0), lerpf(thick, thick * 0.3, t1), 7)

# ------------------------------------------------------------------ interiors

static func _dining_chair(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	for s in [-1.0, 1.0]:
		mk.tube("wood", Vector3(s * 0.2, 0, 0.2), Vector3(s * 0.19, 0.45, 0.19), 0.016, 0.024, 6)
		mk.tube("wood", Vector3(s * 0.19, 0, -0.23), Vector3(s * 0.18, 0.92, -0.2), 0.018, 0.022, 6)
		mk.tube("wood_dark", Vector3(s * 0.195, 0.2, 0.2), Vector3(s * 0.185, 0.2, -0.22), 0.009, 0.009, 4)
	mk.tube("wood_dark", Vector3(-0.19, 0.28, 0.19), Vector3(0.19, 0.28, 0.19), 0.009, 0.009, 4)
	mk.tube("wood_dark", Vector3(-0.19, 0.28, -0.22), Vector3(0.19, 0.28, -0.22), 0.009, 0.009, 4)
	mk.box("wood_dark", Vector3(0, 0.425, -0.01), Vector3(0.39, 0.05, 0.4), 0.004)
	mk.box("wood", Vector3(0, 0.46, 0), Vector3(0.43, 0.03, 0.44), 0.012)
	mk.box("wood", Vector3(0, 0.89, -0.205), Vector3(0.38, 0.09, 0.024), 0.008)
	mk.box("wood", Vector3(0, 0.62, -0.215), Vector3(0.36, 0.035, 0.018))
	for k in 3:
		mk.box("wood_dark", Vector3(-0.1 + k * 0.1, 0.75, -0.21), Vector3(0.036, 0.26, 0.012))
	cols.append([Vector3(0, 0.24, 0), Vector3(0.43, 0.48, 0.46)])
	cols.append([Vector3(0, 0.7, -0.21), Vector3(0.4, 0.46, 0.05)])
	_surface(info, "wood", 3.0)

static func _bathroom_sink(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var m := "tile_white"
	mk.tube(m, Vector3(0, 0, -0.04), Vector3(0, 0.08, -0.04), 0.14, 0.105, 10)
	mk.tube(m, Vector3(0, 0.08, -0.04), Vector3(0, 0.66, -0.06), 0.085, 0.115, 10)
	mk.tube(m, Vector3(0, 0.62, -0.04), Vector3(0, 0.77, -0.02), 0.13, 0.25, 12)
	for s in [-1.0, 1.0]:
		mk.box(m, Vector3(s * 0.25, 0.81, -0.01), Vector3(0.08, 0.075, 0.46), 0.014)
	mk.box(m, Vector3(0, 0.81, 0.195), Vector3(0.58, 0.075, 0.06), 0.014)
	mk.box(m, Vector3(0, 0.82, -0.2), Vector3(0.58, 0.095, 0.1), 0.012)
	mk.box("plaster", Vector3(0, 0.775, 0.0), Vector3(0.44, 0.012, 0.34))
	mk.cyl("steel_dark", Vector3(0, 0.783, 0.02), 0.024, 0.004, 8)
	mk.tube("chrome", Vector3(0, 0.865, -0.2), Vector3(0, 0.95, -0.2), 0.016, 0.014, 7)
	mk.tube("chrome", Vector3(0, 0.95, -0.2), Vector3(0, 0.97, -0.1), 0.012, 0.012, 6)
	mk.tube("chrome", Vector3(0, 0.97, -0.1), Vector3(0, 0.93, -0.06), 0.012, 0.01, 6)
	for s in [-1.0, 1.0]:
		mk.cyl("chrome", Vector3(s * 0.13, 0.885, -0.2), 0.022, 0.04, 8)
		mk.box("chrome", Vector3(s * 0.13, 0.915, -0.2), Vector3(0.07, 0.012, 0.016))
	mk.tube("steel", Vector3(0, 0.62, -0.1), Vector3(0, 0.46, -0.26), 0.016, 0.016, 5)
	mk.box("stain", Vector3(0.03, 0.776, 0.07), Vector3(0.05, 0.003, 0.11))
	cols.append([Vector3(0, 0.42, -0.04), Vector3(0.24, 0.84, 0.24)])
	cols.append([Vector3(0, 0.8, 0), Vector3(0.58, 0.12, 0.5)])
	_surface(info, "concrete", 4.0)

static func _television(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	mk.push_at(Vector3(0, 0.03, 0), Vector3(0, -90, 0))
	mk.extrude("plastic_grey", PackedVector2Array([Vector2(0.24, 0.0), Vector2(0.24, 0.5), Vector2(0.14, 0.5), Vector2(-0.24, 0.39), Vector2(-0.26, 0.1), Vector2(-0.14, 0.0)]), 0.66)
	mk.pop()
	mk.box("polymer", Vector3(0, 0.28, 0.245), Vector3(0.68, 0.51, 0.03), 0.012)
	mk.box("steel_dark", Vector3(-0.08, 0.3, 0.262), Vector3(0.47, 0.41, 0.006), 0.003)
	mk.box("screen_off", Vector3(-0.08, 0.3, 0.268), Vector3(0.43, 0.37, 0.008), 0.004)
	for y in [0.42, 0.29]:
		mk.cyl("plastic_grey", Vector3(0.25, y, 0.27), 0.04, 0.025, 10, Vector3.BACK)
		mk.box("paint_white", Vector3(0.25, y + 0.024, 0.284), Vector3(0.006, 0.026, 0.002))
	for k in 5:
		mk.box("steel_dark", Vector3(0.25, 0.14 + k * 0.016, 0.262), Vector3(0.1, 0.006, 0.002))
	for x in [-0.25, 0.25]:
		mk.box("rubber", Vector3(x, 0.015, 0.0), Vector3(0.07, 0.03, 0.34))
	mk.cyl("steel_dark", Vector3(0, 0.54, -0.04), 0.04, 0.02, 8)
	mk.tube("steel", Vector3(0, 0.55, -0.04), Vector3(-0.24, 0.92, -0.06), 0.005, 0.003, 4)
	mk.tube("steel", Vector3(0, 0.55, -0.04), Vector3(0.3, 0.84, -0.03), 0.005, 0.003, 4)
	for k in 5:
		mk.box("polymer", Vector3(-0.2 + k * 0.1, 0.42, -0.2), Vector3(0.05, 0.008, 0.08), 0.0, Vector3(16, 0, 0))
	cols.append([Vector3(0, 0.28, 0), Vector3(0.68, 0.54, 0.54)])
	_surface(info, "metal", 3.0)

static func _computer_workstation(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var m := "polymer_tan"
	mk.box("plastic_grey", Vector3(-0.1, 0.012, -0.12), Vector3(0.26, 0.024, 0.2), 0.006)
	mk.tube(m, Vector3(-0.1, 0.024, -0.13), Vector3(-0.1, 0.09, -0.13), 0.035, 0.028, 7)
	mk.box(m, Vector3(-0.1, 0.3, -0.19), Vector3(0.44, 0.36, 0.3), 0.016)
	mk.box(m, Vector3(-0.1, 0.3, -0.03), Vector3(0.46, 0.38, 0.04), 0.01)
	mk.box("steel_dark", Vector3(-0.1, 0.31, -0.008), Vector3(0.38, 0.3, 0.006))
	mk.box("screen_off", Vector3(-0.1, 0.31, -0.003), Vector3(0.36, 0.28, 0.006), 0.002)
	mk.cyl("light_green", Vector3(0.09, 0.135, -0.008), 0.006, 0.004, 5, Vector3.BACK)
	mk.box(m, Vector3(-0.1, 0.022, 0.2), Vector3(0.46, 0.03, 0.17), 0.006, Vector3(5, 0, 0))
	for r in 4:
		for c in 13:
			mk.box("plastic_white", Vector3(-0.3 + c * 0.033, 0.04 - r * 0.003, 0.15 + r * 0.033), Vector3(0.027, 0.012, 0.027), 0.002)
	mk.box("polymer_tan", Vector3(0.21, 0.015, 0.2), Vector3(0.065, 0.03, 0.11), 0.012)
	mk.box("polymer", Vector3(0.21, 0.032, 0.17), Vector3(0.006, 0.003, 0.04))
	mk.tube("polymer", Vector3(0.21, 0.01, 0.145), Vector3(0.24, 0.008, -0.1), 0.003, 0.003, 3)
	# Tower beside the screen.
	mk.box(m, Vector3(0.37, 0.215, -0.08), Vector3(0.19, 0.43, 0.42), 0.008)
	mk.box("plastic_grey", Vector3(0.37, 0.215, 0.135), Vector3(0.18, 0.42, 0.012), 0.003)
	for k in 2:
		mk.box(m, Vector3(0.37, 0.38 - k * 0.055, 0.143), Vector3(0.15, 0.045, 0.006), 0.002)
	mk.box("polymer", Vector3(0.37, 0.27, 0.143), Vector3(0.12, 0.012, 0.004))
	mk.cyl("plastic_white", Vector3(0.33, 0.2, 0.143), 0.016, 0.008, 8, Vector3.BACK)
	mk.cyl("light_green", Vector3(0.41, 0.2, 0.143), 0.005, 0.006, 5, Vector3.BACK)
	for k in 6:
		mk.box("steel_dark", Vector3(0.37, 0.05 + k * 0.016, 0.143), Vector3(0.14, 0.006, 0.003))
	cols.append([Vector3(-0.1, 0.25, -0.11), Vector3(0.48, 0.5, 0.36)])
	cols.append([Vector3(0.37, 0.215, -0.07), Vector3(0.2, 0.43, 0.44)])
	_surface(info, "metal", 2.0)

static func _wall_clock(mk: MeshKit, _cols: Array, info: Dictionary) -> void:
	var c := Vector3(0, 0.18, 0.025)
	mk.cyl("metal_black", c, 0.18, 0.05, 20, Vector3.BACK)
	mk.cyl("paper", c + Vector3(0, 0, 0.026), 0.16, 0.002, 20, Vector3.BACK)
	for i in 12:
		var a := TAU * i / 12.0
		var big := i % 3 == 0
		mk.push_at(c + Vector3(sin(a) * 0.135, cos(a) * 0.135, 0.028), Vector3(0, 0, -rad_to_deg(a)))
		mk.box("metal_black", Vector3.ZERO, Vector3(0.012 if big else 0.006, 0.035 if big else 0.02, 0.002))
		mk.pop()
	mk.push_at(c + Vector3(0, 0, 0.031), Vector3(0, 0, -305))
	mk.box("metal_black", Vector3(0, 0.04, 0), Vector3(0.012, 0.09, 0.002))
	mk.pop()
	mk.push_at(c + Vector3(0, 0, 0.034), Vector3(0, 0, -42))
	mk.box("metal_black", Vector3(0, 0.058, 0), Vector3(0.008, 0.13, 0.002))
	mk.pop()
	mk.cyl("steel", c + Vector3(0, 0, 0.035), 0.01, 0.006, 8, Vector3.BACK)
	mk.cyl("glass", c + Vector3(0, 0, 0.04), 0.162, 0.002, 20, Vector3.BACK)
	info.shadow = false
	_surface(info, "metal", 1.0)

# ------------------------------------------------------------------ industrial machines

static func _tool_trolley(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	mk.box("metal_red", Vector3(0, 0.53, 0), Vector3(0.72, 0.68, 0.46), 0.01)
	mk.box("steel_dark", Vector3(0, 0.89, 0), Vector3(0.76, 0.035, 0.5), 0.008)
	mk.box("rubber", Vector3(0, 0.91, 0), Vector3(0.7, 0.008, 0.44))
	var heights := [0.09, 0.09, 0.12, 0.15, 0.17]
	var y := 0.215
	for i in 5:
		var h: float = heights[4 - i]
		mk.box("metal_red", Vector3(0, y + h * 0.5, 0.232), Vector3(0.67, h - 0.01, 0.014), 0.003)
		mk.box("steel", Vector3(0, y + h - 0.025, 0.247), Vector3(0.56, 0.018, 0.018), 0.004)
		y += h
	mk.box("steel_dark", Vector3(0.34, 0.53, 0.238), Vector3(0.012, 0.64, 0.006))
	for z in [-0.17, 0.17]:
		mk.tube("steel", Vector3(-0.36, 0.76, z), Vector3(-0.45, 0.76, z), 0.012, 0.012, 5)
	mk.tube("steel", Vector3(-0.45, 0.76, -0.17), Vector3(-0.45, 0.76, 0.17), 0.014, 0.014, 6)
	for x in [-0.3, 0.3]:
		for z in [-0.17, 0.17]:
			_caster(mk, Vector3(x, 0.19, z), 0.065)
	mk.box("rust", Vector3(-0.22, 0.22, 0.234), Vector3(0.2, 0.03, 0.003))
	mk.box("steel", Vector3(0.14, 0.925, 0.05), Vector3(0.22, 0.018, 0.035), 0.004, Vector3(0, 24, 0))
	cols.append([Vector3(0, 0.46, 0), Vector3(0.76, 0.92, 0.5)])
	_surface(info, "metal", 16.0)

static func _welding_station(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	mk.box("steel_dark", Vector3(0, 0.2, 0), Vector3(0.56, 0.035, 0.86), 0.005)
	mk.box("steel_dark", Vector3(0, 0.56, 0.12), Vector3(0.5, 0.025, 0.56), 0.004)
	for s in [-1.0, 1.0]:
		mk.tube("steel_dark", Vector3(s * 0.25, 0.2, 0.38), Vector3(s * 0.25, 0.56, 0.38), 0.012, 0.012, 5)
		mk.tube("steel", Vector3(s * 0.25, 0.2, -0.4), Vector3(s * 0.25, 1.12, -0.42), 0.016, 0.016, 6)
		_wheel(mk, Vector3(s * 0.32, 0.14, -0.3), 0.14, 0.05, Vector3.RIGHT)
		_caster(mk, Vector3(s * 0.22, 0.185, 0.34), 0.06)
	mk.tube("steel", Vector3(-0.25, 1.12, -0.42), Vector3(0.25, 1.12, -0.42), 0.016, 0.016, 6)
	mk.tube("steel_dark", Vector3(-0.3, 0.14, -0.3), Vector3(0.3, 0.14, -0.3), 0.012, 0.012, 5)
	# Welder.
	mk.box("metal_blue", Vector3(0, 0.74, 0.12), Vector3(0.36, 0.33, 0.52), 0.012)
	mk.box("polymer", Vector3(0, 0.74, 0.385), Vector3(0.33, 0.3, 0.012), 0.004)
	_gauge(mk, Vector3(-0.08, 0.81, 0.395), 0.034)
	mk.cyl("plastic_grey", Vector3(0.08, 0.81, 0.397), 0.032, 0.025, 8, Vector3.BACK)
	mk.cyl("steel", Vector3(-0.09, 0.66, 0.397), 0.018, 0.022, 7, Vector3.BACK)
	mk.cyl("brass", Vector3(0.09, 0.66, 0.397), 0.018, 0.022, 7, Vector3.BACK)
	for k in 5:
		mk.box("steel_dark", Vector3(0.183, 0.66 + k * 0.035, 0.12), Vector3(0.004, 0.012, 0.3))
	mk.tube("polymer", Vector3(-0.12, 0.915, 0.12), Vector3(0.12, 0.915, 0.12), 0.012, 0.012, 5)
	# Gas cylinder chained to the frame.
	mk.cyl("metal_olive", Vector3(0, 0.67, -0.3), 0.105, 0.9, 12)
	_dome(mk, "metal_olive", Vector3(0, 1.12, -0.3), 0.105, 0.09, Vector3.UP, 12)
	mk.cyl("brass", Vector3(0, 1.235, -0.3), 0.024, 0.05, 7)
	mk.cyl("steel_dark", Vector3(0, 1.265, -0.3), 0.04, 0.012, 7)
	_gauge(mk, Vector3(0.05, 1.255, -0.25), 0.024)
	mk.tube("steel", Vector3(-0.25, 0.92, -0.42), Vector3(0, 0.92, -0.18), 0.006, 0.006, 3)
	mk.tube("steel", Vector3(0.25, 0.92, -0.42), Vector3(0, 0.92, -0.18), 0.006, 0.006, 3)
	# Coiled lead and torch on the side hook.
	mk.push_at(Vector3(0.23, 0.74, 0.14), Vector3(0, 90, 0))
	_ring(mk, "polymer", Vector3.ZERO, 0.11, 0.011, 12)
	_ring(mk, "polymer", Vector3(0, -0.012, 0.018), 0.1, 0.011, 12)
	mk.pop()
	mk.tube("polymer", Vector3(0.24, 0.63, 0.14), Vector3(0.27, 0.42, 0.26), 0.009, 0.009, 4)
	mk.tube("metal_yellow", Vector3(0.27, 0.42, 0.26), Vector3(0.28, 0.32, 0.31), 0.015, 0.015, 6)
	mk.tube("brass", Vector3(0.28, 0.32, 0.31), Vector3(0.29, 0.25, 0.39), 0.008, 0.004, 5)
	cols.append([Vector3(0, 0.46, 0.0), Vector3(0.62, 0.92, 0.9)])
	cols.append([Vector3(0, 0.85, -0.31), Vector3(0.26, 0.82, 0.26)])
	_surface(info, "metal", 14.0)

static func _drill_press(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var g := "metal_blue"
	mk.box(g, Vector3(0, 0.04, 0.03), Vector3(0.42, 0.08, 0.58), 0.015)
	mk.box("steel_dark", Vector3(0, 0.083, 0.14), Vector3(0.24, 0.006, 0.24))
	mk.cyl(g, Vector3(0, 0.1, -0.13), 0.075, 0.05, 10)
	mk.tube("chrome", Vector3(0, 0.1, -0.13), Vector3(0, 1.38, -0.13), 0.04, 0.04, 10)
	# Work table on its collar.
	mk.cyl(g, Vector3(0, 0.72, -0.13), 0.065, 0.13, 10)
	mk.box(g, Vector3(0, 0.74, -0.02), Vector3(0.1, 0.06, 0.2), 0.008)
	mk.cyl(g, Vector3(0, 0.75, 0.13), 0.04, 0.06, 8)
	mk.box("steel", Vector3(0, 0.79, 0.15), Vector3(0.32, 0.025, 0.32), 0.006)
	for k in 3:
		mk.box("steel_dark", Vector3(-0.09 + k * 0.09, 0.803, 0.15), Vector3(0.016, 0.002, 0.26))
	mk.tube("steel", Vector3(0.05, 0.72, -0.13), Vector3(0.14, 0.72, -0.13), 0.009, 0.009, 4)
	mk.sphere("polymer", Vector3(0.15, 0.72, -0.13), Vector3(0.018, 0.018, 0.018))
	# Head, belt guard, motor.
	mk.box(g, Vector3(0, 1.32, -0.03), Vector3(0.22, 0.28, 0.46), 0.03)
	mk.box(g, Vector3(0, 1.53, -0.09), Vector3(0.28, 0.13, 0.62), 0.04)
	mk.box("steel_dark", Vector3(0, 1.462, -0.09), Vector3(0.285, 0.008, 0.625))
	mk.cyl("metal_grey", Vector3(0, 1.32, -0.34), 0.11, 0.26, 12, Vector3.UP)
	for a in 4:
		mk.box("steel_dark", Vector3(0, 1.32, -0.34), Vector3(0.234, 0.18, 0.012), 0.0, Vector3(0, a * 45.0, 0))
	mk.cyl("steel", Vector3(0, 1.17, 0.13), 0.035, 0.1, 8)
	mk.tube("steel", Vector3(0, 1.12, 0.13), Vector3(0, 1.04, 0.13), 0.03, 0.022, 8)
	mk.tube("steel_dark", Vector3(0, 1.04, 0.13), Vector3(0, 0.98, 0.13), 0.026, 0.012, 7)
	mk.tube("steel", Vector3(0, 0.98, 0.13), Vector3(0, 0.86, 0.13), 0.005, 0.002, 5)
	# Three-spoke feed handle on the right side.
	mk.cyl("steel_dark", Vector3(0.14, 1.28, 0.05), 0.035, 0.06, 8, Vector3.RIGHT)
	for i in 3:
		var a := TAU * i / 3.0 + 0.5
		var tip := Vector3(0.16, 1.28 + sin(a) * 0.16, 0.05 + cos(a) * 0.16)
		mk.tube("steel", Vector3(0.16, 1.28, 0.05), tip, 0.008, 0.008, 5)
		mk.sphere("polymer", tip, Vector3(0.018, 0.018, 0.018))
	mk.box("paint_white", Vector3(0.112, 1.36, -0.03), Vector3(0.002, 0.05, 0.14))
	mk.box("rust", Vector3(0.18, 0.05, -0.12), Vector3(0.06, 0.05, 0.16))
	cols.append([Vector3(0, 0.05, 0.03), Vector3(0.42, 0.1, 0.58)])
	cols.append([Vector3(0, 0.7, -0.13), Vector3(0.1, 1.3, 0.1)])
	cols.append([Vector3(0, 0.79, 0.12), Vector3(0.32, 0.06, 0.36)])
	cols.append([Vector3(0, 1.38, -0.09), Vector3(0.3, 0.42, 0.64)])
	_surface(info, "metal", 22.0)

static func _hydraulic_press(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var m := "metal_red"
	for s in [-1.0, 1.0]:
		mk.box(m, Vector3(s * 0.52, 1.0, 0.055), Vector3(0.09, 2.0, 0.035))
		mk.box(m, Vector3(s * 0.52, 1.0, -0.055), Vector3(0.09, 2.0, 0.035))
		mk.box("steel_dark", Vector3(s * 0.52, 0.03, 0), Vector3(0.2, 0.06, 0.72), 0.008)
		mk.box(m, Vector3(s * 0.52, 0.2, 0.17), Vector3(0.03, 0.34, 0.3), 0.0, Vector3(-38, 0, 0))
		mk.box(m, Vector3(s * 0.52, 0.2, -0.17), Vector3(0.03, 0.34, 0.3), 0.0, Vector3(38, 0, 0))
		for k in 6:
			mk.cyl("steel_dark", Vector3(s * 0.52, 0.55 + k * 0.2, 0), 0.016, 0.16, 6, Vector3.BACK)
	for z in [-0.075, 0.075]:
		mk.box(m, Vector3(0, 1.91, z), Vector3(1.12, 0.14, 0.04), 0.004)
		mk.box(m, Vector3(0, 0.86, z), Vector3(1.0, 0.11, 0.035), 0.004)
	mk.box("steel_dark", Vector3(0, 1.84, 0), Vector3(0.18, 0.025, 0.2))
	for s in [-1.0, 1.0]:
		mk.tube("steel", Vector3(s * 0.52, 0.76, 0.1), Vector3(s * 0.52, 0.76, -0.1), 0.02, 0.02, 7)
	mk.box("steel", Vector3(0, 0.93, 0), Vector3(0.5, 0.035, 0.2), 0.006)
	mk.box("steel_dark", Vector3(0.05, 0.955, 0.02), Vector3(0.18, 0.016, 0.11), 0.003, Vector3(0, 22, 0))
	# Bottle jack hung under the top beam, with its ram and return springs.
	mk.cyl("steel_dark", Vector3(0, 1.8, 0), 0.085, 0.035, 10)
	mk.cyl("metal_yellow", Vector3(0, 1.62, 0), 0.075, 0.34, 10)
	mk.cyl("steel_dark", Vector3(0, 1.45, 0), 0.085, 0.03, 10)
	mk.tube("chrome", Vector3(0, 1.44, 0), Vector3(0, 1.17, 0), 0.04, 0.04, 9)
	mk.cyl("steel_dark", Vector3(0, 1.15, 0), 0.075, 0.05, 10)
	for s in [-1.0, 1.0]:
		mk.tube("steel", Vector3(s * 0.2, 1.84, 0), Vector3(s * 0.08, 1.16, 0), 0.008, 0.008, 4)
	mk.box("steel_dark", Vector3(0, 1.16, 0), Vector3(0.44, 0.025, 0.06))
	# Pump, hose and lever on the right post.
	mk.box("steel_dark", Vector3(0.68, 1.12, 0), Vector3(0.12, 0.2, 0.14), 0.012)
	mk.cyl("steel", Vector3(0.68, 1.26, 0), 0.03, 0.08, 7)
	mk.tube("steel", Vector3(0.68, 1.28, 0), Vector3(0.93, 1.47, 0.05), 0.012, 0.01, 5)
	mk.tube("polymer", Vector3(0.93, 1.47, 0.05), Vector3(1.0, 1.52, 0.06), 0.018, 0.018, 6)
	mk.tube("polymer", Vector3(0.63, 1.2, 0.07), Vector3(0.2, 1.64, 0.08), 0.009, 0.009, 4)
	_gauge(mk, Vector3(0.68, 1.44, 0.04), 0.052)
	mk.tube("steel", Vector3(0.68, 1.22, 0.03), Vector3(0.68, 1.39, 0.03), 0.006, 0.006, 4)
	mk.box("rust", Vector3(-0.52, 0.45, 0.073), Vector3(0.09, 0.3, 0.002))
	cols.append([Vector3(-0.52, 1.0, 0), Vector3(0.12, 2.0, 0.16)])
	cols.append([Vector3(0.52, 1.0, 0), Vector3(0.12, 2.0, 0.16)])
	cols.append([Vector3(0, 1.9, 0), Vector3(1.14, 0.18, 0.2)])
	cols.append([Vector3(0, 0.88, 0), Vector3(1.0, 0.16, 0.2)])
	cols.append([Vector3(0, 1.48, 0), Vector3(0.18, 0.7, 0.18)])
	cols.append([Vector3(0.68, 1.25, 0), Vector3(0.14, 0.34, 0.15)])
	for s in [-1.0, 1.0]:
		cols.append([Vector3(s * 0.52, 0.03, 0), Vector3(0.2, 0.06, 0.72)])
	_surface(info, "metal", 40.0)

static func _conveyor(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var l := 3.0
	var hw := 0.38
	var y := 0.86
	mk.box("rubber", Vector3(0, y + 0.03, 0), Vector3(l - 0.04, 0.012, hw * 2.0 - 0.05))
	mk.box("rubber", Vector3(0, y - 0.1, 0), Vector3(l - 0.1, 0.01, hw * 2.0 - 0.05))
	for s in [-1.0, 1.0]:
		mk.cyl("steel", Vector3(s * (l * 0.5 - 0.02), y - 0.035, 0), 0.07, hw * 2.0 - 0.04, 10, Vector3.BACK)
		mk.cyl("steel_dark", Vector3(s * (l * 0.5 - 0.02), y - 0.035, 0), 0.03, hw * 2.0 + 0.06, 8, Vector3.BACK)
		mk.box("metal_yellow", Vector3(0, y + 0.0, s * hw), Vector3(l, 0.13, 0.035), 0.004)
		mk.box("steel_dark", Vector3(0, y + 0.075, s * (hw - 0.012)), Vector3(l, 0.015, 0.06))
		for k in 7:
			mk.cyl("steel", Vector3(-l * 0.5 + 0.22 + k * 0.43, y, s * (hw + 0.022)), 0.01, 0.008, 6, Vector3.BACK)
	for k in 7:
		mk.cyl("steel_dark", Vector3(-l * 0.5 + 0.24 + k * 0.42, y + 0.005, 0), 0.03, hw * 2.0 - 0.05, 8, Vector3.BACK)
	for x in [-1.2, 1.2]:
		for s in [-1.0, 1.0]:
			mk.box("steel_dark", Vector3(x, 0.4, s * (hw + 0.005)), Vector3(0.05, 0.8, 0.05), 0.004)
			mk.box("steel", Vector3(x, 0.012, s * (hw + 0.005)), Vector3(0.12, 0.024, 0.12))
		mk.box("steel_dark", Vector3(x, 0.26, 0), Vector3(0.035, 0.035, hw * 2.0))
		mk.tube("steel_dark", Vector3(x, 0.08, -hw), Vector3(x, 0.72, hw), 0.01, 0.01, 4)
	mk.box("steel_dark", Vector3(0, 0.26, -hw), Vector3(2.4, 0.03, 0.03))
	# Drive motor under the right end.
	mk.cyl("metal_blue", Vector3(1.02, 0.56, hw + 0.13), 0.09, 0.22, 10, Vector3.BACK)
	mk.box("metal_blue", Vector3(1.02, 0.56, hw + 0.03), Vector3(0.2, 0.2, 0.05), 0.008)
	mk.tube("steel_dark", Vector3(1.02, 0.56, hw + 0.03), Vector3(1.46, 0.82, hw + 0.03), 0.008, 0.008, 4)
	mk.box("rust", Vector3(-0.4, y - 0.03, hw + 0.019), Vector3(0.56, 0.05, 0.002))
	mk.box("cardboard", Vector3(-0.72, y + 0.14, 0.04), Vector3(0.34, 0.21, 0.3), 0.004, Vector3(0, 12, 0))
	cols.append([Vector3(0, y - 0.02, 0), Vector3(l, 0.2, hw * 2.0 + 0.06)])
	for x in [-1.2, 1.2]:
		cols.append([Vector3(x, 0.38, 0), Vector3(0.1, 0.76, hw * 2.0 + 0.06)])
	cols.append([Vector3(-0.72, y + 0.14, 0.04), Vector3(0.34, 0.21, 0.3)])
	_surface(info, "metal", 8.0)

static func _compressor(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var c := Vector3(0, 0.4, 0)
	var r := 0.25
	var m := "metal_red"
	mk.cyl(m, c, r, 1.25, 16, Vector3.RIGHT)
	_dome(mk, m, c + Vector3(0.625, 0, 0), r, 0.11, Vector3.RIGHT)
	_dome(mk, m, c - Vector3(0.625, 0, 0), r, 0.11, Vector3.LEFT)
	for x in [-0.45, 0.45]:
		mk.cyl("steel_dark", c + Vector3(x, 0, 0), r + 0.006, 0.03, 16, Vector3.RIGHT)
		mk.box("steel_dark", Vector3(x, 0.1, 0), Vector3(0.09, 0.2, 0.36))
		mk.box("steel", Vector3(x, 0.015, 0), Vector3(0.16, 0.03, 0.48))
	mk.tube("steel", Vector3(0.68, 0.17, 0), Vector3(0.68, 0.08, 0.02), 0.012, 0.012, 5)
	mk.box("brass", Vector3(0.68, 0.075, 0.02), Vector3(0.04, 0.03, 0.04))
	# Deck with motor, flywheel guard and twin-cylinder pump.
	mk.box("steel_dark", Vector3(0, 0.665, 0), Vector3(0.95, 0.025, 0.42))
	mk.cyl("metal_grey", Vector3(-0.28, 0.79, 0), 0.115, 0.3, 12, Vector3.RIGHT)
	mk.box("metal_grey", Vector3(-0.28, 0.69, 0), Vector3(0.2, 0.03, 0.22))
	for k in 5:
		mk.cyl("steel_dark", Vector3(-0.38 + k * 0.05, 0.79, 0), 0.119, 0.012, 12, Vector3.RIGHT)
	mk.box("metal_yellow", Vector3(0.0, 0.81, 0.17), Vector3(0.62, 0.25, 0.05), 0.022)
	mk.box("steel_dark", Vector3(0, 0.81, 0.196), Vector3(0.54, 0.16, 0.003))
	mk.box("metal_blue", Vector3(0.28, 0.75, -0.01), Vector3(0.22, 0.14, 0.2), 0.012)
	for z in [-0.07, 0.06]:
		mk.tube("steel_dark", Vector3(0.28, 0.82, z), Vector3(0.28, 1.02, z), 0.062, 0.058, 10)
		for k in 4:
			mk.cyl("steel", Vector3(0.28, 0.86 + k * 0.04, z), 0.074, 0.009, 10)
		mk.box("metal_grey", Vector3(0.28, 1.045, z), Vector3(0.13, 0.03, 0.12), 0.004)
	mk.tube("steel", Vector3(0.28, 1.05, -0.07), Vector3(0.48, 1.05, -0.12), 0.011, 0.011, 5)
	mk.tube("steel", Vector3(0.48, 1.05, -0.12), Vector3(0.55, 0.64, -0.12), 0.011, 0.011, 5)
	mk.cyl("steel_dark", Vector3(0.28, 1.08, 0.06), 0.045, 0.05, 8)
	mk.tube("steel", Vector3(0.6, 0.64, 0.14), Vector3(0.6, 0.76, 0.14), 0.012, 0.012, 5)
	_gauge(mk, Vector3(0.6, 0.8, 0.14), 0.045)
	mk.box("rust", Vector3(-0.2, 0.2, 0.2), Vector3(0.34, 0.04, 0.02), 0.0, Vector3(36, 0, 0))
	cols.append([Vector3(0, 0.33, 0), Vector3(1.5, 0.66, 0.52)])
	cols.append([Vector3(0, 0.86, 0), Vector3(1.02, 0.44, 0.42)])
	_surface(info, "metal", 18.0)

static func _chemical_tank(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var r := 0.8
	var base := 0.28
	var body := 1.72
	mk.box("steel_dark", Vector3(0, 0.05, 0), Vector3(1.9, 0.1, 1.9), 0.01)
	for s in [-1.0, 1.0]:
		mk.box("metal_yellow", Vector3(s * 0.74, 0.17, 0), Vector3(0.12, 0.16, 1.82), 0.008)
		mk.box("metal_yellow", Vector3(0, 0.17, s * 0.74), Vector3(1.6, 0.14, 0.11), 0.008)
	mk.cyl("plastic_white", Vector3(0, base + body * 0.5, 0), r, body, 20)
	_dome(mk, "plastic_white", Vector3(0, base + body, 0), r, 0.36, Vector3.UP, 20)
	mk.tube("plastic_grey", Vector3(0, base + 0.02, 0), Vector3(0, base - 0.05, 0), r, r * 0.86, 20)
	for y in [0.42, 0.98, 1.54]:
		mk.cyl("steel_dark", Vector3(0, base + y, 0), r + 0.012, 0.05, 20)
	mk.push_at(Vector3(0, 1.26, r + 0.002), Vector3.ZERO)
	mk.box("warning_yellow", Vector3(0, 0, 0), Vector3(0.42, 0.42, 0.004), 0.0, Vector3(0, 0, 45))
	mk.box("warning_stripe", Vector3(0, 0, 0.003), Vector3(0.08, 0.2, 0.002))
	mk.pop()
	# Top hatch with its clamps.
	mk.cyl("steel", Vector3(0, base + body + 0.37, 0), 0.24, 0.05, 12)
	mk.cyl("steel_dark", Vector3(0, base + body + 0.405, 0), 0.2, 0.025, 12)
	mk.tube("steel", Vector3(0.45, base + body + 0.28, 0), Vector3(0.45, base + body + 0.42, 0), 0.03, 0.03, 7)
	mk.tube("steel", Vector3(0.45, base + body + 0.42, 0), Vector3(0.45, base + body + 0.42, 0.18), 0.03, 0.03, 7)
	# Side ladder.
	var lx := -0.42
	var lz := 0.72
	for s in [-1.0, 1.0]:
		mk.tube("steel_dark", Vector3(lx + s * 0.2, 0.2, lz + 0.14), Vector3(lx + s * 0.2, 2.25, lz + 0.14), 0.014, 0.014, 5)
		for y in [0.55, 1.45, 2.05]:
			mk.tube("steel_dark", Vector3(lx + s * 0.2, y, lz + 0.14), Vector3(lx + s * 0.2, y, lz - 0.02), 0.009, 0.009, 4)
	for k in 12:
		mk.tube("steel_dark", Vector3(lx - 0.2, 0.34 + k * 0.16, lz + 0.14), Vector3(lx + 0.2, 0.34 + k * 0.16, lz + 0.14), 0.01, 0.01, 4)
	# Outlet pipe, valve and drip stain.
	mk.tube("steel", Vector3(0.5, 0.42, 0.56), Vector3(0.72, 0.42, 0.86), 0.04, 0.04, 8)
	_flange(mk, Vector3(0.6, 0.42, 0.7), 0.07, 0.025, Vector3(0.6, 0, 0.8))
	mk.cyl("metal_red", Vector3(0.68, 0.5, 0.8), 0.05, 0.016, 8)
	mk.tube("steel", Vector3(0.68, 0.42, 0.8), Vector3(0.68, 0.5, 0.8), 0.012, 0.012, 4)
	cols.append([Vector3(0, 1.17, 0), Vector3(1.42, 2.3, 1.42)])
	cols.append([Vector3(0, 0.12, 0), Vector3(1.9, 0.24, 1.9)])
	cols.append([Vector3(lx, 1.22, lz + 0.1), Vector3(0.44, 2.05, 0.1)])
	_surface(info, "metal", 22.0)

static func _pipe_section(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var y := 0.62
	mk.cyl("metal_grey", Vector3(0, y, 0), 0.22, 3.0, 14, Vector3.RIGHT)
	for x in [-1.5, 0.0, 1.5]:
		_flange(mk, Vector3(x, y, 0), 0.3, 0.05, Vector3.RIGHT)
	for x in [-0.82, 0.82]:
		mk.cyl("steel_dark", Vector3(x, y, 0), 0.228, 0.07, 14, Vector3.RIGHT)
		mk.box("steel_dark", Vector3(x, 0.2, 0), Vector3(0.1, 0.4, 0.34), 0.006)
		mk.box("steel", Vector3(x, 0.02, 0), Vector3(0.24, 0.04, 0.56), 0.006)
		mk.box("steel_dark", Vector3(x, 0.39, 0), Vector3(0.18, 0.03, 0.46))
	mk.box("paint_white", Vector3(0.4, y + 0.05, 0.216), Vector3(0.4, 0.09, 0.002), 0.0, Vector3(-13, 0, 0))
	mk.box("warning_yellow", Vector3(-0.45, y, 0), Vector3(0.1, 0.45, 0.45))
	mk.box("rust", Vector3(-0.04, y - 0.1, 0.2), Vector3(0.1, 0.12, 0.08), 0.0, Vector3(-28, 0, 0))
	cols.append([Vector3(0, y, 0), Vector3(3.05, 0.6, 0.6)])
	for x in [-0.82, 0.82]:
		cols.append([Vector3(x, 0.17, 0), Vector3(0.24, 0.34, 0.56)])
	_surface(info, "metal", 30.0)

static func _valve_assembly(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var y := 0.34
	mk.cyl("metal_grey", Vector3(-0.62, y, 0), 0.11, 0.7, 12, Vector3.RIGHT)
	mk.cyl("metal_grey", Vector3(0.62, y, 0), 0.11, 0.7, 12, Vector3.RIGHT)
	for x in [-0.26, 0.26, -0.96, 0.96]:
		_flange(mk, Vector3(x, y, 0), 0.19, 0.04, Vector3.RIGHT)
	mk.cyl("metal_blue", Vector3(0, y, 0), 0.17, 0.48, 12, Vector3.RIGHT)
	mk.tube("metal_blue", Vector3(0, y, 0), Vector3(0, y + 0.3, 0), 0.19, 0.12, 10)
	_flange(mk, Vector3(0, y + 0.31, 0), 0.15, 0.035, Vector3.UP)
	mk.tube("metal_blue", Vector3(0, y + 0.33, 0), Vector3(0, y + 0.47, 0), 0.08, 0.05, 8)
	mk.tube("chrome", Vector3(0, y + 0.47, 0), Vector3(0, y + 0.72, 0), 0.016, 0.016, 7)
	for s in [-1.0, 1.0]:
		mk.tube("metal_blue", Vector3(s * 0.11, y + 0.33, 0), Vector3(s * 0.08, y + 0.5, 0), 0.016, 0.014, 5)
		mk.box("steel_dark", Vector3(s * 0.34, 0.08, 0), Vector3(0.05, 0.16, 0.26))
		mk.box("steel", Vector3(s * 0.34, 0.012, 0), Vector3(0.14, 0.024, 0.34))
		mk.tube("steel_dark", Vector3(s * 0.34, 0.16, 0), Vector3(s * 0.34, y - 0.1, 0), 0.03, 0.03, 6)
	mk.push_at(Vector3(0, y + 0.66, 0), Vector3.ZERO)
	var r := 0.17
	for i in 12:
		var a0 := TAU * i / 12.0
		var a1 := TAU * (i + 1) / 12.0
		mk.tube("metal_red", Vector3(cos(a0) * r, 0, sin(a0) * r), Vector3(cos(a1) * r, 0, sin(a1) * r), 0.018, 0.018, 5)
	for i in 3:
		var a := TAU * i / 3.0 + 0.3
		mk.tube("metal_red", Vector3.ZERO, Vector3(cos(a) * r, 0, sin(a) * r), 0.013, 0.013, 4)
	mk.cyl("metal_red", Vector3.ZERO, 0.035, 0.05, 8)
	mk.pop()
	mk.box("rust", Vector3(0.0, y - 0.1, 0.13), Vector3(0.3, 0.1, 0.03), 0.0, Vector3(-32, 0, 0))
	mk.tube("paint_white", Vector3(0.45, y + 0.11, 0.02), Vector3(0.45, y - 0.11, 0.02), 0.002, 0.002, 3)
	cols.append([Vector3(0, y, 0), Vector3(1.96, 0.36, 0.38)])
	cols.append([Vector3(0, y + 0.3, 0), Vector3(0.3, 0.4, 0.3)])
	cols.append([Vector3(0, y + 0.66, 0), Vector3(0.38, 0.1, 0.38)])
	_surface(info, "metal", 30.0)

static func _control_console(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var w := 1.5
	mk.push_at(Vector3.ZERO, Vector3(0, -90, 0))
	mk.extrude("metal_grey", PackedVector2Array([Vector2(-0.4, 0.08), Vector2(0.4, 0.08), Vector2(0.42, 0.9), Vector2(0.14, 1.26), Vector2(-0.1, 1.42), Vector2(-0.4, 1.42)]), w, "metal_blue")
	mk.pop()
	mk.box("steel_dark", Vector3(0, 0.04, 0), Vector3(w + 0.04, 0.08, 0.76), 0.006)
	mk.box("steel_dark", Vector3(0, 1.43, -0.25), Vector3(w + 0.04, 0.03, 0.34), 0.006)
	# Lower service doors with vents.
	for s in [-1.0, 1.0]:
		mk.box("metal_grey", Vector3(s * 0.36, 0.48, 0.408), Vector3(0.68, 0.72, 0.012), 0.003)
		mk.box("steel", Vector3(s * 0.1, 0.5, 0.42), Vector3(0.02, 0.12, 0.02))
		for k in 5:
			mk.box("steel_dark", Vector3(s * 0.42, 0.26 + k * 0.035, 0.416), Vector3(0.4, 0.012, 0.003))
	mk.push_at(Vector3(0, 1.08, 0.285), Vector3(-52, 0, 0))
	mk.box("steel_dark", Vector3.ZERO, Vector3(w - 0.08, 0.42, 0.012))
	mk.box("polymer", Vector3(-0.42, 0.03, 0.01), Vector3(0.46, 0.3, 0.008), 0.003)
	mk.box("screen", Vector3(-0.42, 0.03, 0.016), Vector3(0.41, 0.25, 0.004))
	for k in 4:
		mk.box("light_green", Vector3(-0.56 + k * 0.09, -0.04 + k * 0.025, 0.02), Vector3(0.06, 0.008, 0.002))
	for r in 2:
		for c in 4:
			var m := "plastic_green" if c == 0 else ("plastic_red" if c == 3 else "plastic_yellow")
			mk.cyl("steel", Vector3(0.05 + c * 0.11, 0.09 - r * 0.13, 0.012), 0.036, 0.012, 8, Vector3.BACK)
			mk.cyl(m, Vector3(0.05 + c * 0.11, 0.09 - r * 0.13, 0.024), 0.026, 0.016, 8, Vector3.BACK)
	mk.cyl("metal_yellow", Vector3(0.62, 0.0, 0.012), 0.07, 0.01, 10, Vector3.BACK)
	mk.cyl("metal_red", Vector3(0.62, 0.0, 0.035), 0.05, 0.035, 10, Vector3.BACK)
	mk.pop()
	mk.push_at(Vector3(0, 1.34, 0.02), Vector3(-34, 0, 0))
	for i in 4:
		_gauge(mk, Vector3(-0.5 + i * 0.33, 0, 0.02), 0.058)
	mk.pop()
	# Top stack light and a conduit to the floor.
	mk.tube("steel", Vector3(0.62, 1.44, -0.25), Vector3(0.62, 1.56, -0.25), 0.012, 0.012, 5)
	mk.cyl("light_red", Vector3(0.62, 1.59, -0.25), 0.035, 0.05, 8)
	mk.cyl("light_amber", Vector3(0.62, 1.64, -0.25), 0.035, 0.05, 8)
	mk.cyl("light_green", Vector3(0.62, 1.69, -0.25), 0.035, 0.05, 8)
	mk.tube("steel", Vector3(-0.68, 1.44, -0.34), Vector3(-0.68, 1.75, -0.34), 0.026, 0.026, 7)
	mk.box("rust", Vector3(-0.42, 0.14, 0.416), Vector3(0.5, 0.05, 0.003))
	cols.append([Vector3(0, 0.46, 0), Vector3(w, 0.92, 0.84)])
	cols.append([Vector3(0, 1.17, -0.11), Vector3(w, 0.56, 0.58)])
	_surface(info, "metal", 22.0)

static func _industrial_fan(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var c := Vector3(0, 0.82, 0)
	var r := 0.6
	# Drum shell, open at both ends.
	var n := 20
	for i in n:
		var a := TAU * i / n
		var b := TAU * (i + 1) / n
		var p0 := Vector3(cos(a) * r, sin(a) * r, -0.14) + c
		var p1 := Vector3(cos(b) * r, sin(b) * r, -0.14) + c
		var p2 := Vector3(cos(b) * r, sin(b) * r, 0.14) + c
		var p3 := Vector3(cos(a) * r, sin(a) * r, 0.14) + c
		var out := Vector3(cos((a + b) * 0.5), sin((a + b) * 0.5), 0)
		mk.quad("metal_grey", p0, p1, p2, p3, out)
		mk.quad("steel_dark", p0, p1, p2, p3, -out)
	for z in [-0.14, 0.14]:
		_ring(mk, "steel_dark", c + Vector3(0, 0, z), r, 0.018, 20)
		for gr in [0.16, 0.3, 0.44, 0.56]:
			_ring(mk, "steel", c + Vector3(0, 0, z), gr, 0.0045, 16)
		for k in 4:
			var t := TAU * k / 8.0
			mk.tube("steel", c + Vector3(-cos(t) * r, -sin(t) * r, z), c + Vector3(cos(t) * r, sin(t) * r, z), 0.006, 0.006, 3)
	# Rotor.
	mk.cyl("polymer", c + Vector3(0, 0, -0.05), 0.15, 0.2, 12, Vector3.BACK)
	mk.cyl("steel", c + Vector3(0, 0, 0.07), 0.06, 0.05, 10, Vector3.BACK)
	for i in 5:
		var a := 72.0 * i + 12.0
		mk.push_at(c + Vector3(0, 0, 0.03), Vector3(0, 0, a))
		mk.push_at(Vector3(0.32, 0, 0), Vector3(28, 0, 0))
		mk.extrude("metal_galv", PackedVector2Array([Vector2(-0.2, -0.05), Vector2(0.14, -0.14), Vector2(0.24, -0.08), Vector2(0.24, 0.1), Vector2(-0.2, 0.05)]), 0.012)
		mk.pop()
		mk.pop()
	# Yoke and wheeled base.
	for s in [-1.0, 1.0]:
		mk.box("metal_yellow", Vector3(s * (r + 0.05), 0.5, 0), Vector3(0.05, 0.92, 0.08), 0.006)
		mk.cyl("steel_dark", c + Vector3(s * (r + 0.03), 0, 0), 0.05, 0.12, 8, Vector3.RIGHT)
		mk.cyl("polymer", c + Vector3(s * (r + 0.1), 0, 0), 0.04, 0.05, 8, Vector3.RIGHT)
		_wheel(mk, Vector3(s * (r + 0.05), 0.08, -0.34), 0.08, 0.05, Vector3.RIGHT)
		mk.box("steel_dark", Vector3(s * (r + 0.05), 0.06, 0.05), Vector3(0.07, 0.04, 0.9), 0.005)
		mk.box("rubber", Vector3(s * (r + 0.05), 0.02, 0.44), Vector3(0.08, 0.04, 0.1))
	mk.box("metal_yellow", Vector3(0, 0.08, 0.05), Vector3(r * 2.0 + 0.1, 0.05, 0.07), 0.006)
	mk.tube("steel", Vector3(-r - 0.05, 0.48, -0.04), Vector3(-r - 0.05, 0.5, -0.46), 0.012, 0.012, 5)
	mk.tube("polymer", Vector3(-r - 0.05, 0.08, 0.2), Vector3(-r - 0.05, 0.42, 0.04), 0.011, 0.011, 4)
	cols.append([c, Vector3(r * 2.0 + 0.04, r * 2.0 + 0.04, 0.3)])
	for s in [-1.0, 1.0]:
		cols.append([Vector3(s * (r + 0.05), 0.46, 0.05), Vector3(0.08, 0.92, 0.9)])
	_surface(info, "metal", 6.0)

## Origin at the hook's lowest point; hang it from a beam or ceiling.
static func _crane_hook(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	_hook(mk, "metal_yellow", Vector3(0, 0.17, 0), 0.13, 0.05)
	mk.cyl("steel_dark", Vector3(0, 0.46, 0), 0.05, 0.06, 8)
	mk.cyl("steel", Vector3(0, 0.51, 0), 0.075, 0.03, 10)
	# Block: two cheek plates around two rope sheaves.
	for z in [-0.1, 0.1]:
		mk.push_at(Vector3(0, 0.56, z))
		mk.extrude("metal_yellow", PackedVector2Array([Vector2(-0.2, 0.0), Vector2(0.2, 0.0), Vector2(0.26, 0.08), Vector2(0.26, 0.26), Vector2(0.15, 0.36), Vector2(-0.15, 0.36), Vector2(-0.26, 0.26), Vector2(-0.26, 0.08)]), 0.024, "metal_yellow")
		mk.pop()
		# One central axle nut and a row of plate bolts along the bottom edge.
		mk.cyl("steel", Vector3(0, 0.77, z + (0.014 if z > 0 else -0.014)), 0.05, 0.014, 6, Vector3.BACK)
		for k in 4:
			mk.cyl("steel_dark", Vector3(-0.15 + k * 0.1, 0.6, z + (0.014 if z > 0 else -0.014)), 0.011, 0.008, 6, Vector3.BACK)
	for x in [-0.12, 0.12]:
		mk.cyl("steel_dark", Vector3(x, 0.77, 0), 0.135, 0.07, 14, Vector3.BACK)
		mk.cyl("steel", Vector3(x, 0.77, 0), 0.075, 0.08, 10, Vector3.BACK)
		mk.tube("polymer", Vector3(x * 1.5, 0.82, 0), Vector3(x * 1.5, 1.22, 0), 0.016, 0.016, 5)
	for x in [-0.2, 0.2]:
		mk.cyl("steel_dark", Vector3(x, 0.61, 0), 0.016, 0.24, 6, Vector3.BACK)
	mk.box("rust", Vector3(0.17, 0.59, 0.114), Vector3(0.1, 0.03, 0.002))
	cols.append([Vector3(0, 0.72, 0), Vector3(0.52, 0.42, 0.24)])
	cols.append([Vector3(0, 0.27, 0), Vector3(0.32, 0.52, 0.11)])
	_surface(info, "metal", 30.0)

## Origin below the hook; the hoist body is the top of the prop.
static func _chain_assembly(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	_hook(mk, "metal_yellow", Vector3(0, 0.1, 0), 0.075, 0.028)
	mk.cyl("steel_dark", Vector3(0, 0.27, 0), 0.03, 0.05, 7)
	_chain(mk, "steel", Vector3(0, 1.72, 0), 28, 0.052, 0.026, 0.006)
	# Hand chain loop off to the side.
	_chain(mk, "steel_dark", Vector3(0.17, 1.72, 0.03), 18, 0.042, 0.016, 0.004)
	_chain(mk, "steel_dark", Vector3(0.28, 1.72, 0.03), 22, 0.042, 0.016, 0.004)
	for k in 5:
		var t := k / 4.0
		var a := PI * t
		mk.tube("steel_dark", Vector3(0.225 - cos(a) * 0.055, 0.8 - sin(a) * 0.04, 0.03), Vector3(0.225 - cos(a + PI / 4.0) * 0.055, 0.8 - sin(a + PI / 4.0) * 0.04, 0.03), 0.006, 0.006, 3)
	# Hoist body with hand wheel.
	mk.box("metal_yellow", Vector3(0, 1.82, 0), Vector3(0.24, 0.24, 0.2), 0.03)
	mk.cyl("metal_yellow", Vector3(0.11, 1.82, 0), 0.13, 0.05, 12, Vector3.RIGHT)
	mk.cyl("steel_dark", Vector3(0.18, 1.82, 0.0), 0.16, 0.025, 14, Vector3.RIGHT)
	mk.cyl("steel", Vector3(0.2, 1.82, 0), 0.05, 0.02, 8, Vector3.RIGHT)
	for k in 3:
		mk.box("steel_dark", Vector3(-0.122, 1.74 + k * 0.08, 0), Vector3(0.005, 0.05, 0.16))
	mk.cyl("steel_dark", Vector3(0, 1.95, 0), 0.03, 0.05, 8)
	_ring(mk, "steel", Vector3(0, 2.01, 0), 0.04, 0.009, 10)
	mk.box("rust", Vector3(-0.05, 1.7, 0.102), Vector3(0.12, 0.05, 0.003))
	cols.append([Vector3(0.03, 1.82, 0), Vector3(0.36, 0.34, 0.24)])
	_surface(info, "metal", 22.0)

static func _pressure_vessel(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var r := 0.42
	var bot := 0.46
	var body := 0.92
	var m := "plaster_green"
	mk.cyl(m, Vector3(0, bot + body * 0.5, 0), r, body, 18)
	_dome(mk, m, Vector3(0, bot + body, 0), r, 0.24, Vector3.UP, 18)
	_dome(mk, m, Vector3(0, bot, 0), r, 0.22, Vector3.DOWN, 18)
	for y in [bot, bot + body * 0.5, bot + body]:
		mk.cyl("steel_dark", Vector3(0, y, 0), r + 0.008, 0.028, 18)
	for i in 3:
		var a := TAU * i / 3.0 + PI / 2.0
		var d := Vector3(cos(a), 0, sin(a))
		mk.tube("steel_dark", d * (r - 0.05) + Vector3(0, bot + 0.1, 0), d * (r + 0.03) + Vector3(0, 0.03, 0), 0.032, 0.032, 6)
		mk.box("steel", d * (r + 0.03) + Vector3(0, 0.012, 0), Vector3(0.16, 0.024, 0.16))
		mk.box("steel_dark", d * (r - 0.01) + Vector3(0, bot + 0.1, 0), Vector3(0.1, 0.16, 0.1))
	# Bolted manway on the front.
	mk.push_at(Vector3(0, bot + body * 0.55, r - 0.02))
	mk.cyl("steel_dark", Vector3(0, 0, 0.04), 0.2, 0.09, 14, Vector3.BACK)
	_flange(mk, Vector3(0, 0, 0.1), 0.235, 0.035, Vector3.BACK, "metal_grey")
	mk.cyl("plaster_green", Vector3(0, 0, 0.13), 0.17, 0.03, 12, Vector3.BACK)
	mk.tube("steel", Vector3(-0.09, 0, 0.17), Vector3(0.09, 0, 0.17), 0.012, 0.012, 5)
	for s in [-1.0, 1.0]:
		mk.tube("steel", Vector3(s * 0.09, 0, 0.14), Vector3(s * 0.09, 0, 0.17), 0.012, 0.012, 5)
	mk.pop()
	# Instruments on top.
	mk.tube("steel", Vector3(0, bot + body + 0.2, 0), Vector3(0, bot + body + 0.32, 0), 0.03, 0.03, 8)
	_flange(mk, Vector3(0, bot + body + 0.31, 0), 0.07, 0.02, Vector3.UP)
	mk.tube("brass", Vector3(0, bot + body + 0.33, 0), Vector3(0, bot + body + 0.4, 0), 0.028, 0.02, 7)
	mk.tube("brass", Vector3(0.0, bot + body + 0.38, 0), Vector3(0.09, bot + body + 0.38, 0), 0.016, 0.016, 6)
	mk.tube("steel", Vector3(-0.12, bot + body + 0.17, 0.1), Vector3(-0.17, bot + body + 0.3, 0.14), 0.012, 0.012, 5)
	_gauge(mk, Vector3(-0.17, bot + body + 0.34, 0.15), 0.06)
	mk.tube("steel", Vector3(r - 0.04, bot + 0.16, 0.16), Vector3(r + 0.16, bot + 0.16, 0.16), 0.028, 0.028, 7)
	_flange(mk, Vector3(r + 0.16, bot + 0.16, 0.16), 0.065, 0.022, Vector3.RIGHT)
	mk.box("warning_yellow", Vector3(0.2, bot + body * 0.3, 0.37), Vector3(0.14, 0.09, 0.003), 0.0, Vector3(0, 28, 0))
	mk.box("rust", Vector3(-0.28, bot + 0.04, 0.3), Vector3(0.22, 0.06, 0.03), 0.0, Vector3(0, -42, 0))
	cols.append([Vector3(0, bot + body * 0.5, 0), Vector3(0.74, body + 0.34, 0.74)])
	cols.append([Vector3(0, 0.25, 0), Vector3(0.82, 0.5, 0.82)])
	cols.append([Vector3(0, bot + body * 0.55, r + 0.09), Vector3(0.44, 0.44, 0.2)])
	_surface(info, "metal", 35.0)

# ------------------------------------------------------------------ utilities

static func _junction_panel(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var m := "metal_grey"
	mk.box("steel_dark", Vector3(0, 0.5, 0.008), Vector3(0.72, 1.0, 0.016))
	for s in [-1.0, 1.0]:
		mk.box(m, Vector3(s * 0.35, 0.5, 0.08), Vector3(0.02, 1.0, 0.16))
		mk.box(m, Vector3(0, 0.5 + s * 0.49, 0.08), Vector3(0.72, 0.02, 0.16))
	mk.box("metal_white", Vector3(0, 0.5, 0.02), Vector3(0.66, 0.94, 0.008))
	# Three rows of breakers on DIN rails.
	for r in 3:
		var y := 0.76 - r * 0.21
		mk.box("steel", Vector3(0, y, 0.03), Vector3(0.58, 0.035, 0.012))
		for c in 9:
			var x := -0.26 + c * 0.065
			mk.box("polymer", Vector3(x, y, 0.06), Vector3(0.056, 0.13, 0.05), 0.004)
			var tripped := (c + r * 2) % 7 == 3
			mk.box("plastic_red" if tripped else "plastic_white", Vector3(x, y + (-0.012 if tripped else 0.012), 0.09), Vector3(0.022, 0.03, 0.016), 0.002)
	# Cable bundles rising from the bottom gland to each row.
	var wires := ["plastic_red", "polymer", "plastic_blue", "plastic_yellow", "plastic_green"]
	for i in wires.size():
		var x := -0.2 + i * 0.1
		mk.tube(wires[i], Vector3(x * 0.3, 0.0, 0.08), Vector3(x, 0.2, 0.09), 0.011, 0.011, 5)
		mk.tube(wires[i], Vector3(x, 0.2, 0.09), Vector3(x + 0.02, 0.3, 0.075), 0.009, 0.009, 4)
	mk.cyl("steel_dark", Vector3(0, 0.015, 0.08), 0.075, 0.04, 8)
	mk.tube("steel", Vector3(0, 0.0, 0.08), Vector3(0, -0.12, 0.08), 0.06, 0.06, 8)
	# Door swung open on the left hinges.
	mk.push_at(Vector3(-0.36, 0.5, 0.16), Vector3(0, -112, 0))
	mk.box(m, Vector3(0.35, 0, 0), Vector3(0.7, 0.98, 0.018), 0.003)
	mk.box("metal_white", Vector3(0.35, 0.14, -0.012), Vector3(0.42, 0.5, 0.003))
	mk.box("steel_dark", Vector3(0.63, 0, 0.016), Vector3(0.04, 0.12, 0.016), 0.003)
	mk.pop()
	for y in [0.2, 0.8]:
		mk.cyl("steel", Vector3(-0.36, y, 0.16), 0.012, 0.07, 6)
	mk.box("rust", Vector3(0.1, 0.03, 0.161), Vector3(0.4, 0.03, 0.003))
	cols.append([Vector3(0, 0.5, 0.08), Vector3(0.72, 1.0, 0.16)])
	_surface(info, "metal", 8.0)

static func _portable_generator(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var f := "metal_black"
	for s in [-1.0, 1.0]:
		var z: float = s * 0.26
		mk.tube(f, Vector3(-0.38, 0.1, z), Vector3(0.38, 0.1, z), 0.016, 0.016, 6)
		mk.tube(f, Vector3(-0.38, 0.1, z), Vector3(-0.38, 0.6, z), 0.016, 0.016, 6)
		mk.tube(f, Vector3(0.38, 0.1, z), Vector3(0.38, 0.6, z), 0.016, 0.016, 6)
		mk.tube(f, Vector3(-0.38, 0.6, z), Vector3(0.38, 0.6, z), 0.016, 0.016, 6)
		_wheel(mk, Vector3(-0.34, 0.1, s * 0.34), 0.1, 0.06)
		mk.box("rubber", Vector3(0.34, 0.03, z), Vector3(0.06, 0.06, 0.05))
	for x in [-0.38, 0.38]:
		mk.tube(f, Vector3(x, 0.6, -0.26), Vector3(x, 0.6, 0.26), 0.016, 0.016, 6)
		mk.tube(f, Vector3(x, 0.1, -0.26), Vector3(x, 0.1, 0.26), 0.016, 0.016, 6)
	mk.tube(f, Vector3(0.38, 0.5, -0.2), Vector3(0.56, 0.56, -0.2), 0.014, 0.014, 5)
	mk.tube(f, Vector3(0.38, 0.5, 0.2), Vector3(0.56, 0.56, 0.2), 0.014, 0.014, 5)
	mk.tube("rubber", Vector3(0.56, 0.56, -0.2), Vector3(0.56, 0.56, 0.2), 0.02, 0.02, 6)
	# Fuel tank, cap and fuel gauge.
	mk.box("metal_red", Vector3(0, 0.51, 0), Vector3(0.62, 0.15, 0.4), 0.05)
	mk.cyl("polymer", Vector3(0.12, 0.6, 0), 0.05, 0.03, 10)
	mk.cyl("paper", Vector3(-0.14, 0.587, 0.05), 0.026, 0.004, 8)
	# Engine with recoil starter, air filter and muffler.
	mk.box("steel_dark", Vector3(0.14, 0.26, 0), Vector3(0.24, 0.24, 0.26), 0.02)
	for k in 5:
		mk.box("metal_grey", Vector3(0.14, 0.18 + k * 0.04, 0.0), Vector3(0.27, 0.01, 0.29))
	mk.cyl("metal_red", Vector3(0.14, 0.26, 0.15), 0.1, 0.05, 12, Vector3.BACK)
	mk.box("polymer", Vector3(0.14, 0.26, 0.18), Vector3(0.07, 0.02, 0.018), 0.003)
	mk.box("polymer", Vector3(0.3, 0.33, 0.06), Vector3(0.09, 0.12, 0.14), 0.012)
	mk.cyl("steel", Vector3(0.3, 0.17, -0.12), 0.06, 0.14, 8, Vector3.RIGHT)
	mk.tube("steel_dark", Vector3(0.37, 0.17, -0.12), Vector3(0.43, 0.17, -0.12), 0.016, 0.016, 5)
	# Alternator and outlet panel.
	mk.cyl("metal_grey", Vector3(-0.16, 0.26, 0), 0.13, 0.26, 12, Vector3.RIGHT)
	mk.cyl("metal_red", Vector3(-0.3, 0.26, 0), 0.135, 0.025, 12, Vector3.RIGHT)
	mk.box("polymer", Vector3(-0.17, 0.27, 0.15), Vector3(0.26, 0.18, 0.02), 0.004)
	for x in [-0.24, -0.1]:
		mk.cyl("plastic_grey", Vector3(x, 0.29, 0.163), 0.03, 0.008, 8, Vector3.BACK)
	mk.box("plastic_red", Vector3(-0.17, 0.215, 0.163), Vector3(0.05, 0.022, 0.012), 0.002)
	cols.append([Vector3(0.02, 0.33, 0), Vector3(0.84, 0.62, 0.6)])
	_surface(info, "metal", 12.0)

static func _cable_spool(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var c := Vector3(0, 0.55, 0)
	for s in [-1.0, 1.0]:
		var o := c + Vector3(0, 0, s * 0.3)
		mk.cyl("wood", o, 0.55, 0.045, 16, Vector3.BACK)
		for k in 5:
			mk.box("wood_dark", o + Vector3(-0.4 + k * 0.2, 0, s * 0.024), Vector3(0.008, 0.9 - absf(k - 2.0) * 0.18, 0.003))
		mk.cyl("steel_dark", o + Vector3(0, 0, s * 0.024), 0.1, 0.012, 10, Vector3.BACK)
		mk.cyl("polymer", o + Vector3(0, 0, s * 0.028), 0.052, 0.012, 8, Vector3.BACK)
		for i in 6:
			var a := TAU * i / 6.0
			mk.cyl("steel", o + Vector3(cos(a) * 0.3, sin(a) * 0.3, s * 0.026), 0.014, 0.01, 6, Vector3.BACK)
	mk.cyl("wood_dark", c, 0.2, 0.56, 10, Vector3.BACK)
	# Cable wound in visible turns.
	for k in 9:
		mk.cyl("rubber", c + Vector3(0, 0, -0.24 + k * 0.06), 0.43 + (0.012 if k % 2 == 0 else 0.0), 0.056, 16, Vector3.BACK)
	mk.tube("rubber", Vector3(0.38, 0.72, 0.18), Vector3(0.62, 0.3, 0.26), 0.026, 0.026, 6)
	mk.tube("rubber", Vector3(0.62, 0.3, 0.26), Vector3(0.82, 0.03, 0.42), 0.026, 0.026, 6)
	mk.tube("rubber", Vector3(0.82, 0.03, 0.42), Vector3(1.12, 0.03, 0.34), 0.026, 0.026, 6)
	mk.cyl("brass", Vector3(1.14, 0.03, 0.335), 0.016, 0.03, 5, Vector3.RIGHT)
	cols.append([c, Vector3(1.1, 1.1, 0.65)])
	_surface(info, "wood", 14.0)

static func _cable_bundle(mk: MeshKit, _cols: Array, info: Dictionary) -> void:
	var t := 0.024
	for k in 5:
		var r := 0.2 + (0.014 if k % 2 == 0 else -0.012)
		_ring_y(mk, "rubber", 0.026 + k * 0.036, r, t, 14)
	for k in 3:
		_ring_y(mk, "polymer", 0.05 + k * 0.05, 0.155, t * 0.85, 12)
	for a in [0.5, 3.7]:
		var d := Vector3(cos(a), 0, sin(a))
		mk.push_at(d * 0.2 + Vector3(0, 0.1, 0), Vector3(0, -rad_to_deg(a), 0))
		mk.box("plastic_red", Vector3.ZERO, Vector3(0.078, 0.21, 0.06), 0.004)
		mk.pop()
	mk.tube("rubber", Vector3(0.2, 0.17, 0.06), Vector3(0.36, 0.18, 0.2), t, t, 5)
	mk.tube("rubber", Vector3(0.36, 0.18, 0.2), Vector3(0.5, 0.02, 0.26), t, t, 5)
	mk.tube("brass", Vector3(0.5, 0.02, 0.26), Vector3(0.54, 0.02, 0.28), 0.012, 0.012, 4)
	mk.tube("rubber", Vector3(-0.18, 0.03, -0.12), Vector3(-0.42, 0.024, -0.26), t, t, 5)
	mk.box("steel", Vector3(-0.45, 0.026, -0.28), Vector3(0.07, 0.032, 0.05), 0.004, Vector3(0, 30, 0))
	info.shadow = false
	_surface(info, "wood", 1.0)

static func _water_pump(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var y := 0.34
	mk.box("steel_dark", Vector3(0, 0.03, 0), Vector3(1.3, 0.06, 0.46), 0.008)
	for k in 3:
		mk.box("steel", Vector3(-0.5 + k * 0.5, 0.065, 0.19), Vector3(0.05, 0.012, 0.05))
	# Motor.
	mk.cyl("metal_grey", Vector3(-0.3, y, 0), 0.19, 0.5, 14, Vector3.RIGHT)
	for k in 9:
		mk.cyl("steel_dark", Vector3(-0.5 + k * 0.05, y, 0), 0.198, 0.012, 14, Vector3.RIGHT)
	_dome(mk, "metal_grey", Vector3(-0.55, y, 0), 0.18, 0.08, Vector3.LEFT, 14)
	mk.box("steel_dark", Vector3(-0.3, 0.1, 0), Vector3(0.36, 0.08, 0.34), 0.006)
	mk.box("metal_grey", Vector3(-0.26, y + 0.2, 0.06), Vector3(0.14, 0.1, 0.14), 0.008)
	mk.tube("steel", Vector3(-0.26, y + 0.24, 0.13), Vector3(-0.26, 0.08, 0.26), 0.012, 0.012, 5)
	# Coupling guard.
	mk.box("metal_yellow", Vector3(0.05, y, 0), Vector3(0.2, 0.2, 0.2), 0.03)
	for k in 3:
		mk.box("steel_dark", Vector3(-0.02 + k * 0.07, y, 0.102), Vector3(0.03, 0.13, 0.004))
	# Volute casing with flanged suction and discharge.
	mk.cyl("metal_blue", Vector3(0.3, y, 0), 0.24, 0.18, 16, Vector3.RIGHT)
	mk.cyl("metal_blue", Vector3(0.2, y, 0), 0.16, 0.08, 12, Vector3.RIGHT)
	mk.box("metal_blue", Vector3(0.3, y + 0.17, 0.14), Vector3(0.17, 0.2, 0.2), 0.012)
	mk.tube("metal_blue", Vector3(0.3, y + 0.2, 0.16), Vector3(0.3, y + 0.42, 0.16), 0.08, 0.075, 10)
	_flange(mk, Vector3(0.3, y + 0.43, 0.16), 0.13, 0.03, Vector3.UP)
	mk.tube("metal_blue", Vector3(0.38, y, 0), Vector3(0.52, y, 0), 0.1, 0.095, 10)
	_flange(mk, Vector3(0.54, y, 0), 0.15, 0.03, Vector3.RIGHT)
	mk.box("steel_dark", Vector3(0.3, 0.09, 0), Vector3(0.14, 0.08, 0.3))
	_gauge(mk, Vector3(0.14, y + 0.3, 0.16), 0.042)
	mk.tube("steel", Vector3(0.14, y + 0.27, 0.16), Vector3(0.24, y + 0.22, 0.16), 0.007, 0.007, 4)
	mk.box("rust", Vector3(0.3, y - 0.18, 0.15), Vector3(0.18, 0.05, 0.05))
	cols.append([Vector3(-0.03, 0.27, 0), Vector3(1.3, 0.54, 0.46)])
	cols.append([Vector3(0.3, 0.6, 0.12), Vector3(0.28, 0.42, 0.28)])
	_surface(info, "metal", 22.0)

static func _water_filtration(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var w := 1.5
	var d := 0.32
	for s in [-1.0, 1.0]:
		mk.box("steel_dark", Vector3(0, 0.08, s * d), Vector3(w + 0.1, 0.08, 0.06), 0.006)
		mk.box("steel_dark", Vector3(s * w * 0.5, 0.92, -d), Vector3(0.05, 1.7, 0.05))
		mk.box("steel_dark", Vector3(s * w * 0.5, 0.08, 0), Vector3(0.06, 0.08, d * 2.0))
	mk.box("steel_dark", Vector3(0, 1.75, -d), Vector3(w, 0.05, 0.05))
	mk.box("steel_dark", Vector3(0, 0.9, -d), Vector3(w, 0.035, 0.035))
	for i in 3:
		var x := -0.5 + i * 0.5
		var c := Vector3(x, 0.92, 0)
		mk.cyl("plastic_blue", c, 0.2, 1.14, 14)
		_dome(mk, "plastic_blue", c + Vector3(0, 0.57, 0), 0.2, 0.1, Vector3.UP, 14)
		_dome(mk, "plastic_blue", c - Vector3(0, 0.57, 0), 0.2, 0.1, Vector3.DOWN, 14)
		for y in [0.55, 1.3]:
			mk.cyl("steel", Vector3(x, y, 0), 0.206, 0.03, 14)
		mk.tube("steel_dark", Vector3(x, 0.12, 0), Vector3(x, 0.26, 0), 0.045, 0.045, 7)
		mk.tube("plastic_white", Vector3(x, 1.58, 0), Vector3(x, 1.7, 0), 0.03, 0.03, 7)
		mk.tube("plastic_white", Vector3(x, 1.7, 0), Vector3(x, 1.7, 0.27), 0.03, 0.03, 7)
		mk.tube("plastic_white", Vector3(x, 0.2, 0.0), Vector3(x, 0.2, 0.27), 0.03, 0.03, 7)
		for y in [0.2, 1.7]:
			mk.cyl("metal_blue", Vector3(x, y, 0.15), 0.045, 0.075, 8, Vector3.BACK)
			mk.tube("steel", Vector3(x, y + 0.04, 0.15), Vector3(x, y + 0.09, 0.15), 0.008, 0.008, 4)
			mk.box("metal_red", Vector3(x, y + 0.095, 0.15), Vector3(0.1, 0.014, 0.022), 0.003)
		_gauge(mk, Vector3(x + 0.13, 1.46, 0.17), 0.04)
	for y in [0.2, 1.7]:
		mk.tube("plastic_white", Vector3(-0.72, y, 0.27), Vector3(0.72, y, 0.27), 0.038, 0.038, 8)
		for x in [-0.5, 0.0, 0.5]:
			mk.cyl("plastic_grey", Vector3(x, y, 0.27), 0.046, 0.05, 8, Vector3.RIGHT)
	_flange(mk, Vector3(0.74, 0.2, 0.27), 0.07, 0.022, Vector3.RIGHT)
	_flange(mk, Vector3(-0.74, 1.7, 0.27), 0.07, 0.022, Vector3.RIGHT)
	mk.box("metal_white", Vector3(0.62, 1.0, -0.26), Vector3(0.24, 0.34, 0.1), 0.008)
	mk.box("screen_off", Vector3(0.62, 1.07, -0.208), Vector3(0.15, 0.09, 0.004))
	for k in 3:
		mk.cyl("plastic_green", Vector3(0.56 + k * 0.06, 0.94, -0.208), 0.014, 0.008, 6, Vector3.BACK)
	cols.append([Vector3(0, 0.92, -0.02), Vector3(w + 0.1, 1.84, 0.72)])
	_surface(info, "metal", 16.0)

static func _plastic_barrel(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var m := "plastic_blue"
	var r := 0.29
	mk.tube(m, Vector3(0, 0, 0), Vector3(0, 0.03, 0), r * 0.92, r, 14)
	mk.tube(m, Vector3(0, 0.03, 0), Vector3(0, 0.88, 0), r, r, 14)
	mk.tube(m, Vector3(0, 0.88, 0), Vector3(0, 0.915, 0), r, r * 0.9, 14)
	for y in [0.32, 0.62]:
		mk.tube(m, Vector3(0, y - 0.03, 0), Vector3(0, y, 0), r, r + 0.016, 14)
		mk.tube(m, Vector3(0, y, 0), Vector3(0, y + 0.03, 0), r + 0.016, r, 14)
	mk.cyl(m, Vector3(0, 0.925, 0), r + 0.008, 0.03, 14)
	mk.cyl("plastic_grey", Vector3(0, 0.915, 0), r - 0.035, 0.03, 12)
	for p in [Vector3(0.14, 0.94, 0.06), Vector3(-0.15, 0.94, -0.06)]:
		mk.cyl("plastic_white", p, 0.04, 0.025, 6)
		mk.box("plastic_grey", p + Vector3(0, 0.014, 0), Vector3(0.05, 0.01, 0.012))
	mk.box("paper", Vector3(0, 0.47, r - 0.008), Vector3(0.24, 0.2, 0.02))
	mk.box("warning_yellow", Vector3(-0.06, 0.5, r + 0.003), Vector3(0.08, 0.08, 0.002), 0.0, Vector3(0, 0, 45))
	mk.box("stain", Vector3(0.14, 0.78, r - 0.012), Vector3(0.05, 0.2, 0.02))
	cols.append([Vector3(0, 0.47, 0), Vector3(0.54, 0.94, 0.54)])
	_surface(info, "wood", 3.0)

static func _propane_cylinder(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var m := "plastic_white"
	var r := 0.16
	mk.cyl("metal_grey", Vector3(0, 0.05, 0), r * 0.92, 0.1, 12)
	for a in 3:
		mk.box("steel_dark", Vector3(cos(a * TAU / 3.0) * r * 0.93, 0.05, sin(a * TAU / 3.0) * r * 0.93), Vector3(0.06, 0.05, 0.012), 0.0, Vector3(0, -a * 120.0 + 90.0, 0))
	_dome(mk, m, Vector3(0, 0.2, 0), r, 0.1, Vector3.DOWN, 14)
	mk.cyl(m, Vector3(0, 0.39, 0), r, 0.38, 14)
	_dome(mk, m, Vector3(0, 0.58, 0), r, 0.1, Vector3.UP, 14)
	mk.cyl("steel_dark", Vector3(0, 0.39, 0), r + 0.004, 0.012, 14)
	# Protective collar with a hand cut-out on the front.
	var n := 14
	var cr := 0.098
	for i in n:
		var a := TAU * i / n
		var b := TAU * (i + 1) / n
		var mid := (a + b) * 0.5
		var cut := absf(wrapf(mid - PI * 0.5, -PI, PI)) < 0.6
		var top := 0.72 if not cut else 0.68
		var p0 := Vector3(cos(a) * cr, 0.62, sin(a) * cr)
		var p1 := Vector3(cos(b) * cr, 0.62, sin(b) * cr)
		var p2 := Vector3(cos(b) * cr, top, sin(b) * cr)
		var p3 := Vector3(cos(a) * cr, top, sin(a) * cr)
		var out := Vector3(cos(mid), 0, sin(mid))
		mk.quad("metal_grey", p0, p1, p2, p3, out)
		mk.quad("steel_dark", p0, p1, p2, p3, -out)
	mk.cyl("brass", Vector3(0, 0.67, 0), 0.024, 0.09, 7)
	mk.cyl("metal_red", Vector3(0, 0.73, 0), 0.04, 0.012, 8)
	mk.tube("brass", Vector3(0, 0.66, 0), Vector3(0.06, 0.66, 0.03), 0.012, 0.01, 5)
	mk.box("rust", Vector3(0.1, 0.17, 0.12), Vector3(0.08, 0.05, 0.02), 0.0, Vector3(0, 40, 0))
	cols.append([Vector3(0, 0.37, 0), Vector3(0.3, 0.74, 0.3)])
	_surface(info, "metal", 3.0)

static func _ventilation_duct(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var l := 2.0
	var w := 0.6
	var h := 0.42
	var y := 0.23
	mk.box("metal_galv", Vector3(0, y, 0), Vector3(l, h, w), 0.006)
	for x in [-1.0, -0.33, 0.33, 1.0]:
		mk.box("steel", Vector3(x, y, 0), Vector3(0.04, h + 0.05, w + 0.05), 0.004)
		for s in [-1.0, 1.0]:
			for t in [-1.0, 1.0]:
				mk.cyl("steel_dark", Vector3(x, y + t * (h * 0.5 + 0.005), s * (w * 0.5 + 0.005)), 0.012, 0.05, 5, Vector3.RIGHT)
	for s in [-1.0, 1.0]:
		mk.box("polymer", Vector3(s * (l * 0.5 + 0.022), y, 0), Vector3(0.004, h - 0.03, w - 0.03))
	for k in 3:
		var xc := -0.66 + k * 0.66
		mk.poly("metal_grey", [Vector3(xc - 0.3, y + h * 0.5 + 0.002, -w * 0.5 + 0.01), Vector3(xc + 0.3, y + h * 0.5 + 0.002, w * 0.5 - 0.01), Vector3(xc + 0.3, y + h * 0.5 + 0.002, w * 0.5 - 0.03), Vector3(xc - 0.28, y + h * 0.5 + 0.002, -w * 0.5 + 0.01)], Vector3.UP)
	# Access panel and a louvred outlet on the side.
	mk.box("metal_grey", Vector3(-0.66, y, w * 0.5 + 0.004), Vector3(0.36, 0.26, 0.008), 0.002)
	for s in [-1.0, 1.0]:
		mk.box("steel_dark", Vector3(-0.66 + s * 0.14, y, w * 0.5 + 0.011), Vector3(0.018, 0.05, 0.006))
	mk.box("steel_dark", Vector3(0.66, y, w * 0.5 + 0.006), Vector3(0.36, 0.26, 0.012))
	for k in 5:
		mk.box("metal_white", Vector3(0.66, y - 0.1 + k * 0.05, w * 0.5 + 0.014), Vector3(0.33, 0.028, 0.012), 0.0, Vector3(28, 0, 0))
	# Hanger straps.
	for x in [-0.66, 0.66]:
		for s in [-1.0, 1.0]:
			mk.box("steel_dark", Vector3(x, y + h * 0.5 + 0.09, s * (w * 0.5 + 0.005)), Vector3(0.03, 0.2, 0.004))
		mk.box("steel_dark", Vector3(x, y - h * 0.5 - 0.004, 0), Vector3(0.03, 0.004, w + 0.01))
	mk.box("rust", Vector3(0.1, y - h * 0.5 + 0.01, w * 0.5 + 0.002), Vector3(0.4, 0.03, 0.002))
	cols.append([Vector3(0, y, 0), Vector3(l + 0.04, h + 0.05, w + 0.05)])
	_surface(info, "metal", 3.0)

static func _battery_bank(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var w := 1.2
	var d := 0.42
	for x in [-w * 0.5, w * 0.5]:
		for z in [-d * 0.5, d * 0.5]:
			mk.box("steel_dark", Vector3(x, 0.74, z), Vector3(0.05, 1.48, 0.05), 0.004)
			mk.box("steel", Vector3(x, 0.012, z), Vector3(0.1, 0.024, 0.1))
	for y in [0.1, 0.56, 1.02, 1.46]:
		mk.box("metal_grey", Vector3(0, y, 0), Vector3(w + 0.04, 0.03, d + 0.04), 0.004)
	for r in 3:
		var y: float = [0.115, 0.575, 1.035][r]
		for i in 4:
			var x := -0.42 + i * 0.28
			mk.box("plastic_grey", Vector3(x, y + 0.14, 0), Vector3(0.25, 0.26, 0.32), 0.008)
			mk.box("polymer", Vector3(x, y + 0.28, 0), Vector3(0.255, 0.026, 0.325), 0.004)
			mk.box("paper", Vector3(x, y + 0.14, 0.162), Vector3(0.15, 0.08, 0.002))
			mk.box("plastic_green" if (i + r) % 3 != 2 else "plastic_red", Vector3(x, y + 0.23, 0.162), Vector3(0.05, 0.016, 0.003))
			mk.cyl("metal_red", Vector3(x - 0.08, y + 0.305, 0.1), 0.018, 0.03, 6)
			mk.cyl("polymer", Vector3(x + 0.08, y + 0.305, 0.1), 0.018, 0.03, 6)
			if i < 3:
				mk.tube("plastic_red", Vector3(x + 0.08, y + 0.32, 0.1), Vector3(x + 0.2, y + 0.32, 0.1), 0.009, 0.009, 4)
	for r in 2:
		var y0: float = [0.45, 0.91][r]
		mk.tube("plastic_red", Vector3(0.5, y0 - 0.02, 0.1), Vector3(0.58, y0 + 0.2, 0.18), 0.012, 0.012, 5)
		mk.tube("plastic_red", Vector3(0.58, y0 + 0.2, 0.18), Vector3(0.5, y0 + 0.44, 0.1), 0.012, 0.012, 5)
		mk.tube("polymer", Vector3(-0.5, y0 - 0.02, 0.1), Vector3(-0.58, y0 + 0.2, 0.18), 0.012, 0.012, 5)
		mk.tube("polymer", Vector3(-0.58, y0 + 0.2, 0.18), Vector3(-0.5, y0 + 0.44, 0.1), 0.012, 0.012, 5)
	mk.box("metal_white", Vector3(0.4, 1.49 + 0.09, 0.0), Vector3(0.28, 0.18, 0.14), 0.006)
	mk.box("screen", Vector3(0.4, 1.6, 0.072), Vector3(0.16, 0.07, 0.003))
	cols.append([Vector3(0, 0.74, 0), Vector3(w + 0.05, 1.48, d + 0.05)])
	_surface(info, "metal", 25.0)

static func _radio_cabinet(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var w := 0.7
	var d := 0.62
	var h := 1.85
	mk.box("metal_black", Vector3(0, h * 0.5, -0.03), Vector3(w, h, d - 0.06), 0.008)
	mk.box("steel_dark", Vector3(0, 0.04, 0), Vector3(w + 0.03, 0.08, d + 0.02), 0.006)
	mk.box("steel_dark", Vector3(0, h - 0.01, 0), Vector3(w + 0.03, 0.04, d + 0.02), 0.006)
	for s in [-1.0, 1.0]:
		mk.box("metal_grey", Vector3(s * (w * 0.5 - 0.022), h * 0.5, d * 0.5 - 0.02), Vector3(0.04, h - 0.1, 0.04))
		for k in 10:
			mk.cyl("steel", Vector3(s * (w * 0.5 - 0.022), 0.18 + k * 0.165, d * 0.5 + 0.002), 0.006, 0.006, 5, Vector3.BACK)
	var z := d * 0.5 - 0.02
	# Stacked units, top to bottom: transceivers, patch panel, speaker, power supply.
	for i in 3:
		var y := 1.58 - i * 0.25
		mk.box("metal_olive", Vector3(0, y, z), Vector3(w - 0.09, 0.22, 0.04), 0.004)
		mk.box("screen" if i == 0 else "screen_off", Vector3(-0.17, y + 0.04, z + 0.022), Vector3(0.18, 0.07, 0.003))
		for k in 3:
			mk.cyl("polymer", Vector3(0.02 + k * 0.09, y + 0.03, z + 0.03), 0.028, 0.022, 8, Vector3.BACK)
			mk.box("paint_white", Vector3(0.02 + k * 0.09, y + 0.048, z + 0.042), Vector3(0.004, 0.018, 0.002))
		for k in 5:
			mk.cyl("light_green" if k < 2 else "steel_dark", Vector3(-0.24 + k * 0.05, y - 0.07, z + 0.022), 0.008, 0.004, 5, Vector3.BACK)
		mk.cyl("steel", Vector3(0.22, y - 0.05, z + 0.024), 0.014, 0.012, 6, Vector3.BACK)
	mk.box("metal_grey", Vector3(0, 0.85, z), Vector3(w - 0.09, 0.14, 0.03), 0.003)
	for r in 2:
		for c in 12:
			mk.cyl("polymer", Vector3(-0.25 + c * 0.045, 0.88 - r * 0.06, z + 0.017), 0.011, 0.006, 5, Vector3.BACK)
	for c in 4:
		var x := -0.2 + c * 0.13
		mk.tube("plastic_yellow" if c % 2 == 0 else "plastic_blue", Vector3(x, 0.88, z + 0.025), Vector3(x + 0.05, 0.8, z + 0.05), 0.004, 0.004, 3)
	mk.box("steel_dark", Vector3(0, 0.59, z), Vector3(w - 0.09, 0.32, 0.03), 0.004)
	for r in 6:
		for c in 11:
			mk.box("polymer", Vector3(-0.24 + c * 0.048, 0.48 + r * 0.044, z + 0.017), Vector3(0.024, 0.016, 0.002))
	mk.box("metal_grey", Vector3(0, 0.26, z), Vector3(w - 0.09, 0.28, 0.035), 0.004)
	mk.box("plastic_red", Vector3(-0.2, 0.3, z + 0.022), Vector3(0.05, 0.08, 0.008), 0.002)
	_gauge(mk, Vector3(0.14, 0.28, z + 0.022), 0.06)
	mk.cyl("steel_dark", Vector3(0.2, h + 0.02, -0.15), 0.035, 0.03, 7)
	mk.tube("steel", Vector3(0.2, h + 0.03, -0.15), Vector3(0.2, h + 0.62, -0.15), 0.008, 0.003, 4)
	mk.tube("polymer", Vector3(-0.24, h + 0.01, -0.2), Vector3(-0.24, h + 0.18, -0.2), 0.024, 0.024, 6)
	cols.append([Vector3(0, h * 0.5, 0), Vector3(w + 0.03, h, d + 0.02)])
	_surface(info, "metal", 16.0)

# ------------------------------------------------------------------ medical

static func _medical_cart(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	mk.box("metal_white", Vector3(0, 0.53, 0), Vector3(0.72, 0.7, 0.5), 0.012)
	mk.box("plastic_blue", Vector3(0, 0.915, 0), Vector3(0.78, 0.035, 0.56), 0.012)
	mk.box("plastic_white", Vector3(0, 0.937, 0), Vector3(0.7, 0.012, 0.48))
	var colors := ["medical_red", "plastic_yellow", "plastic_blue", "plastic_green", "plastic_grey"]
	for i in 5:
		var y := 0.81 - i * 0.135
		mk.box(colors[i], Vector3(0, y, 0.256), Vector3(0.66, 0.122, 0.014), 0.004)
		mk.box("steel", Vector3(0, y + 0.02, 0.27), Vector3(0.3, 0.016, 0.018), 0.004)
		mk.box("paper", Vector3(-0.23, y, 0.264), Vector3(0.1, 0.05, 0.002))
	for s in [-1.0, 1.0]:
		mk.tube("steel", Vector3(s * 0.3, 0.86, -0.25), Vector3(s * 0.3, 0.86, -0.34), 0.012, 0.012, 5)
		for z in [-0.19, 0.19]:
			_caster(mk, Vector3(s * 0.29, 0.18, z), 0.07)
	mk.tube("steel", Vector3(-0.3, 0.86, -0.34), Vector3(0.3, 0.86, -0.34), 0.014, 0.014, 6)
	# Items on top: sharps bin, glove box and a small bottle.
	mk.box("plastic_yellow", Vector3(-0.22, 1.02, -0.08), Vector3(0.16, 0.16, 0.14), 0.01)
	mk.box("medical_red", Vector3(-0.22, 1.105, -0.08), Vector3(0.17, 0.018, 0.15), 0.004)
	mk.box("plastic_white", Vector3(0.14, 0.98, -0.1), Vector3(0.24, 0.08, 0.13), 0.004)
	mk.box("plastic_blue", Vector3(0.14, 1.021, -0.1), Vector3(0.12, 0.003, 0.05))
	mk.cyl("plastic_white", Vector3(0.05, 0.98, 0.12), 0.03, 0.08, 7)
	mk.cyl("plastic_blue", Vector3(0.05, 1.03, 0.12), 0.018, 0.022, 6)
	mk.box("stain", Vector3(0.2, 0.3, 0.252), Vector3(0.16, 0.08, 0.004))
	cols.append([Vector3(0, 0.48, 0), Vector3(0.78, 0.96, 0.56)])
	_surface(info, "metal", 10.0)

static func _patient_monitor(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	for i in 5:
		var a := TAU * i / 5.0 + 0.3
		var tip := Vector3(cos(a) * 0.28, 0.13, sin(a) * 0.28)
		mk.tube("metal_grey", Vector3(0, 0.15, 0), tip, 0.022, 0.016, 5)
		_caster(mk, tip, 0.045)
	mk.cyl("metal_grey", Vector3(0, 0.15, 0), 0.05, 0.06, 8)
	mk.tube("steel", Vector3(0, 0.16, 0), Vector3(0, 1.0, 0), 0.022, 0.022, 7)
	mk.cyl("steel_dark", Vector3(0, 0.62, 0), 0.03, 0.05, 7)
	mk.box("metal_white", Vector3(0, 0.72, 0.08), Vector3(0.28, 0.018, 0.2), 0.004)
	mk.box("plastic_grey", Vector3(0, 0.77, 0.08), Vector3(0.22, 0.08, 0.15), 0.008)
	mk.push_at(Vector3(0, 1.17, 0.03), Vector3(-6, 0, 0))
	mk.box("plastic_white", Vector3.ZERO, Vector3(0.44, 0.36, 0.14), 0.02)
	mk.box("polymer", Vector3(-0.03, 0.0, 0.072), Vector3(0.33, 0.28, 0.006), 0.003)
	mk.box("screen_off", Vector3(-0.03, 0.0, 0.076), Vector3(0.31, 0.26, 0.003))
	# ECG trace and readouts.
	var pts := [[-0.17, 0.07], [-0.1, 0.07], [-0.08, 0.1], [-0.06, 0.03], [-0.04, 0.07], [0.03, 0.07], [0.05, 0.11], [0.07, 0.03], [0.09, 0.07], [0.12, 0.07]]
	for i in pts.size() - 1:
		var a := Vector3(pts[i][0], pts[i][1], 0.08)
		var b := Vector3(pts[i + 1][0], pts[i + 1][1], 0.08)
		mk.tube("light_green", a, b, 0.003, 0.003, 3, false)
	for k in 3:
		mk.box("light_amber" if k == 1 else "screen", Vector3(-0.11 + k * 0.08, -0.07, 0.08), Vector3(0.06, 0.05, 0.002))
	mk.box("light_red", Vector3(0.09, -0.07, 0.08), Vector3(0.04, 0.05, 0.002))
	for k in 5:
		mk.cyl("plastic_grey", Vector3(0.18, 0.11 - k * 0.055, 0.074), 0.016, 0.012, 7, Vector3.BACK)
	mk.tube("plastic_grey", Vector3(-0.14, 0.19, 0), Vector3(0.14, 0.19, 0), 0.012, 0.012, 5)
	for s in [-1.0, 1.0]:
		mk.tube("plastic_grey", Vector3(s * 0.14, 0.17, 0), Vector3(s * 0.14, 0.19, 0), 0.01, 0.01, 4)
	mk.pop()
	mk.tube("polymer", Vector3(0.2, 1.05, 0.02), Vector3(0.28, 0.82, 0.08), 0.005, 0.005, 3)
	mk.tube("polymer", Vector3(0.28, 0.82, 0.08), Vector3(0.14, 0.72, 0.14), 0.005, 0.005, 3)
	cols.append([Vector3(0, 0.7, 0), Vector3(0.1, 1.4, 0.1)])
	cols.append([Vector3(0, 1.17, 0.03), Vector3(0.44, 0.38, 0.16)])
	_surface(info, "metal", 5.0)

static func _oxygen_rack(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var w := 1.1
	mk.box("steel_dark", Vector3(0, 0.03, 0), Vector3(w + 0.08, 0.06, 0.36), 0.006)
	for s in [-1.0, 1.0]:
		mk.box("metal_grey", Vector3(s * w * 0.5, 0.72, -0.14), Vector3(0.05, 1.38, 0.05), 0.004)
		mk.box("metal_grey", Vector3(s * w * 0.5, 0.5, 0.0), Vector3(0.03, 0.04, 0.3), 0.0, Vector3(38, 0, 0))
		mk.box("steel", Vector3(s * w * 0.5, 0.012, 0.02), Vector3(0.11, 0.024, 0.32))
	for y in [0.46, 1.1]:
		mk.box("metal_grey", Vector3(0, y, -0.14), Vector3(w, 0.04, 0.03))
	for i in 4:
		var x := -0.39 + i * 0.26
		var c := Vector3(x, 0.71, 0.0)
		mk.cyl("plastic_green", c, 0.105, 1.1, 12)
		_dome(mk, "plastic_green", c + Vector3(0, 0.55, 0), 0.105, 0.075, Vector3.UP, 12)
		mk.cyl("plastic_white", c + Vector3(0, 0.46, 0), 0.107, 0.11, 12)
		mk.cyl("brass", Vector3(x, 1.36, 0), 0.022, 0.05, 7)
		mk.cyl("steel_dark", Vector3(x, 1.39, 0), 0.038, 0.012, 7)
		mk.tube("brass", Vector3(x, 1.36, 0), Vector3(x + 0.04, 1.36, 0.03), 0.012, 0.01, 5)
		mk.box("paper", Vector3(x, 0.84, 0.104), Vector3(0.09, 0.14, 0.004))
	for y in [0.46, 1.08]:
		var n := 14
		for k in n:
			var x0 := -w * 0.5 + (w * k) / n
			var x1 := -w * 0.5 + (w * (k + 1)) / n
			var bow0 := 0.12 + (0.012 if k % 2 == 0 else -0.004)
			var bow1 := 0.12 + (0.012 if (k + 1) % 2 == 0 else -0.004)
			mk.tube("steel", Vector3(x0, y, bow0), Vector3(x1, y, bow1), 0.005, 0.005, 3)
	cols.append([Vector3(0, 0.7, -0.01), Vector3(w + 0.08, 1.4, 0.36)])
	_surface(info, "metal", 10.0)

static func _surgical_table(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	mk.box("steel", Vector3(0, 0.045, 0), Vector3(0.62, 0.09, 1.1), 0.02)
	mk.box("steel_dark", Vector3(0, 0.094, 0), Vector3(0.5, 0.008, 0.94))
	mk.tube("metal_white", Vector3(0, 0.09, 0), Vector3(0, 0.26, 0), 0.17, 0.13, 10)
	mk.tube("chrome", Vector3(0, 0.26, 0), Vector3(0, 0.66, 0), 0.085, 0.085, 10)
	mk.cyl("metal_white", Vector3(0, 0.45, 0), 0.098, 0.02, 10)
	mk.box("metal_white", Vector3(0, 0.71, 0), Vector3(0.4, 0.09, 0.5), 0.015)
	mk.box("steel", Vector3(0, 0.78, 0), Vector3(0.5, 0.05, 1.8), 0.008)
	# Padded sections; the head section tilts slightly.
	mk.box("fabric_blue", Vector3(0, 0.83, 0.56), Vector3(0.5, 0.07, 0.68), 0.018)
	mk.box("fabric_blue", Vector3(0, 0.83, -0.2), Vector3(0.5, 0.07, 0.78), 0.018)
	mk.box("fabric_blue", Vector3(0, 0.85, -0.82), Vector3(0.28, 0.07, 0.34), 0.018, Vector3(-8, 0, 0))
	mk.box("steel", Vector3(0, 0.795, -0.82), Vector3(0.3, 0.02, 0.36), 0.003, Vector3(-8, 0, 0))
	for s in [-1.0, 1.0]:
		mk.box("chrome", Vector3(s * 0.27, 0.78, 0), Vector3(0.012, 0.03, 1.74))
		for z in [-0.7, 0.7]:
			mk.box("steel_dark", Vector3(s * 0.262, 0.78, z), Vector3(0.018, 0.05, 0.03))
		mk.cyl("polymer", Vector3(s * 0.18, 0.1, 0.0 + s * 0.42), 0.05, 0.022, 8)
	mk.box("steel_dark", Vector3(0.25, 0.6, 0.0), Vector3(0.1, 0.16, 0.05), 0.008)
	mk.tube("polymer", Vector3(0.25, 0.54, 0.0), Vector3(0.3, 0.14, 0.2), 0.005, 0.005, 3)
	mk.cyl("metal_yellow", Vector3(0, 0.1, 0.48), 0.05, 0.02, 8)
	cols.append([Vector3(0, 0.82, -0.02), Vector3(0.54, 0.16, 1.84)])
	cols.append([Vector3(0, 0.38, 0), Vector3(0.3, 0.76, 0.3)])
	cols.append([Vector3(0, 0.05, 0), Vector3(0.62, 0.1, 1.1)])
	_surface(info, "metal", 16.0)

static func _instrument_tray(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	for s in [-1.0, 1.0]:
		mk.tube("steel", Vector3(s * 0.25, 0.1, -0.28), Vector3(s * 0.25, 0.1, 0.34), 0.016, 0.016, 6)
		_caster(mk, Vector3(s * 0.25, 0.09, -0.26), 0.04)
		_caster(mk, Vector3(s * 0.25, 0.09, 0.32), 0.04)
	mk.tube("steel", Vector3(-0.25, 0.1, -0.28), Vector3(0.25, 0.1, -0.28), 0.016, 0.016, 6)
	mk.tube("steel", Vector3(0, 0.1, -0.28), Vector3(0, 0.62, -0.28), 0.024, 0.024, 7)
	mk.cyl("polymer", Vector3(0, 0.62, -0.28), 0.032, 0.05, 8)
	mk.tube("chrome", Vector3(0, 0.62, -0.28), Vector3(0, 0.96, -0.28), 0.015, 0.015, 7)
	mk.cyl("polymer", Vector3(0.04, 0.62, -0.28), 0.014, 0.05, 6, Vector3.RIGHT)
	mk.tube("steel", Vector3(0, 0.95, -0.28), Vector3(0, 0.96, -0.08), 0.014, 0.014, 6)
	# Tray with a raised lip.
	var y := 0.975
	mk.box("steel", Vector3(0, y, 0.05), Vector3(0.62, 0.012, 0.44))
	for s in [-1.0, 1.0]:
		mk.box("steel", Vector3(s * 0.31, y + 0.015, 0.05), Vector3(0.012, 0.035, 0.45))
		mk.box("steel", Vector3(0, y + 0.015, 0.05 + s * 0.22), Vector3(0.63, 0.035, 0.012))
	mk.box("fabric_blue", Vector3(0, y + 0.008, 0.05), Vector3(0.55, 0.004, 0.38))
	# Chunky instruments laid out in a row.
	for i in 4:
		var x := -0.21 + i * 0.05
		mk.box("chrome", Vector3(x, y + 0.016, 0.1), Vector3(0.012, 0.008, 0.2))
		mk.box("chrome", Vector3(x, y + 0.016, -0.02), Vector3(0.022, 0.008, 0.05))
	for s in [-1.0, 1.0]:
		mk.tube("chrome", Vector3(0.06 + s * 0.016, y + 0.016, -0.08), Vector3(0.06 - s * 0.012, y + 0.016, 0.16), 0.005, 0.003, 4)
		mk.cyl("chrome", Vector3(0.06 + s * 0.024, y + 0.016, -0.1), 0.019, 0.006, 7)
	mk.cyl("steel", Vector3(0.2, y + 0.03, 0.03), 0.06, 0.04, 10)
	mk.cyl("polymer", Vector3(0.2, y + 0.046, 0.03), 0.05, 0.003, 10)
	mk.box("paper", Vector3(0.14, y + 0.012, 0.2), Vector3(0.12, 0.004, 0.05), 0.0, Vector3(0, 8, 0))
	cols.append([Vector3(0, 0.5, -0.28), Vector3(0.08, 1.0, 0.08)])
	cols.append([Vector3(0, y + 0.015, 0.05), Vector3(0.63, 0.05, 0.46)])
	cols.append([Vector3(0, 0.08, 0.03), Vector3(0.56, 0.16, 0.7)])
	_surface(info, "metal", 3.0)

static func _pharma_fridge(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var w := 0.68
	var h := 1.82
	var d := 0.68
	mk.box("metal_white", Vector3(0, h * 0.5 + 0.04, -0.03), Vector3(w, h, d - 0.06), 0.012)
	mk.box("steel_dark", Vector3(0, 0.03, 0), Vector3(w - 0.04, 0.06, d - 0.06))
	mk.box("polymer", Vector3(0, 0.98, d * 0.5 - 0.045), Vector3(w - 0.09, 1.56, 0.012))
	for r in 5:
		var y := 0.34 + r * 0.31
		mk.box("steel", Vector3(0, y, d * 0.5 - 0.1), Vector3(w - 0.12, 0.012, 0.1))
		for c in 5:
			var x := -0.23 + c * 0.115
			var hh := 0.11 + 0.05 * float((c + r) % 3) / 2.0
			var m := "plastic_white" if (c + r) % 3 == 0 else ("plastic_blue" if (c + r) % 3 == 1 else "paper")
			mk.box(m, Vector3(x, y + hh * 0.5 + 0.006, d * 0.5 - 0.1), Vector3(0.095, hh, 0.08), 0.003)
	_frame(mk, "metal_white", Vector3(0, 0.16, d * 0.5 - 0.02), w - 0.1, 1.58, 0.05, 0.04)
	mk.box("metal_white", Vector3(0, 0.14, d * 0.5 - 0.02), Vector3(w, 0.05, 0.04))
	mk.box("glass_blue", Vector3(0, 0.95, d * 0.5 - 0.02), Vector3(w - 0.1, 1.58, 0.012))
	mk.box("steel", Vector3(w * 0.5 - 0.03, 1.0, d * 0.5 + 0.03), Vector3(0.022, 0.46, 0.022), 0.004)
	for y in [0.86, 1.14]:
		mk.box("steel", Vector3(w * 0.5 - 0.03, y, d * 0.5 + 0.012), Vector3(0.018, 0.018, 0.04))
	mk.box("polymer", Vector3(0, 1.86, d * 0.5 - 0.058), Vector3(w - 0.05, 0.1, 0.012), 0.002)
	mk.box("screen", Vector3(-0.18, 1.86, d * 0.5 - 0.05), Vector3(0.14, 0.06, 0.003))
	mk.cyl("light_green", Vector3(0.14, 1.86, d * 0.5 - 0.05), 0.012, 0.004, 6, Vector3.BACK)
	mk.cyl("light_red", Vector3(0.2, 1.86, d * 0.5 - 0.05), 0.012, 0.004, 6, Vector3.BACK)
	for k in 6:
		mk.box("steel_dark", Vector3(0, 0.07 + k * 0.015, d * 0.5 - 0.058), Vector3(w - 0.1, 0.007, 0.003))
	mk.box("rubber", Vector3(0, 0.012, 0), Vector3(w - 0.06, 0.024, d - 0.08))
	cols.append([Vector3(0, 0.95, 0), Vector3(w, 1.9, d)])
	_surface(info, "metal", 10.0)

static func _sample_rack(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var w := 0.38
	mk.box("plastic_white", Vector3(0, 0.008, 0), Vector3(w, 0.016, 0.14), 0.003)
	for y in [0.07, 0.15]:
		mk.box("plastic_white", Vector3(0, y, 0), Vector3(w, 0.012, 0.14), 0.003)
	for s in [-1.0, 1.0]:
		mk.box("plastic_white", Vector3(s * (w * 0.5 - 0.006), 0.08, 0), Vector3(0.012, 0.16, 0.14), 0.002)
	var caps := ["plastic_red", "plastic_blue", "plastic_yellow", "plastic_green", "polymer"]
	for r in 2:
		for c in 8:
			var x := -0.147 + c * 0.042
			var z := -0.034 + r * 0.068
			if (c * 3 + r) % 7 == 5:
				continue
			mk.tube("glass", Vector3(x, 0.018, z), Vector3(x, 0.2, z), 0.014, 0.014, 7)
			var fill := 0.07 + float((c + r * 3) % 4) * 0.022
			mk.tube("bio_glow" if (c + r) % 5 == 0 else "paint_red", Vector3(x, 0.02, z), Vector3(x, 0.02 + fill, z), 0.0115, 0.0115, 6)
			mk.cyl(caps[(c + r * 2) % caps.size()], Vector3(x, 0.208, z), 0.0165, 0.024, 7)
	mk.box("paper", Vector3(0, 0.11, 0.071), Vector3(0.12, 0.03, 0.002))
	cols.append([Vector3(0, 0.11, 0), Vector3(w, 0.22, 0.14)])
	_surface(info, "wood", 0.5)
	info.shadow = false

static func _biohazard_bin(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var m := "plastic_red"
	mk.poly(m, [Vector3(-0.2, 0.08, 0.22), Vector3(0.2, 0.08, 0.22), Vector3(0.25, 0.84, 0.28), Vector3(-0.25, 0.84, 0.28)], Vector3.BACK)
	mk.poly(m, [Vector3(-0.2, 0.08, -0.22), Vector3(0.2, 0.08, -0.22), Vector3(0.25, 0.84, -0.28), Vector3(-0.25, 0.84, -0.28)], Vector3.FORWARD)
	mk.poly(m, [Vector3(0.2, 0.08, -0.22), Vector3(0.2, 0.08, 0.22), Vector3(0.25, 0.84, 0.28), Vector3(0.25, 0.84, -0.28)], Vector3.RIGHT)
	mk.poly(m, [Vector3(-0.2, 0.08, -0.22), Vector3(-0.2, 0.08, 0.22), Vector3(-0.25, 0.84, 0.28), Vector3(-0.25, 0.84, -0.28)], Vector3.LEFT)
	mk.box("polymer", Vector3(0, 0.08, 0), Vector3(0.4, 0.02, 0.44))
	mk.box("metal_red", Vector3(0, 0.84, 0), Vector3(0.54, 0.03, 0.6), 0.008)
	for s in [-1.0, 1.0]:
		mk.box(m, Vector3(s * 0.21, 0.45, 0.255), Vector3(0.012, 0.74, 0.012), 0.0, Vector3(0, 0, s * -3.8))
	mk.box(m, Vector3(0, 0.89, -0.01), Vector3(0.53, 0.05, 0.58), 0.018)
	mk.box("metal_red", Vector3(0, 0.92, -0.01), Vector3(0.46, 0.012, 0.5), 0.004)
	mk.box("polymer", Vector3(0, 0.88, 0.3), Vector3(0.18, 0.026, 0.05), 0.006)
	for x in [-0.15, 0.15]:
		mk.cyl("steel_dark", Vector3(x, 0.875, -0.3), 0.016, 0.1, 6, Vector3.RIGHT)
	# Warning label with a plain three-lobed mark.
	mk.box("warning_yellow", Vector3(0, 0.5, 0.262), Vector3(0.24, 0.24, 0.004), 0.0, Vector3(4.5, 0, 0))
	for i in 3:
		var a := TAU * i / 3.0 + PI * 0.5
		mk.cyl("warning_stripe", Vector3(cos(a) * 0.04, 0.5 + sin(a) * 0.04, 0.267 + sin(a) * 0.003), 0.03, 0.003, 8, Vector3(0, -0.08, 1))
	mk.cyl("warning_yellow", Vector3(0, 0.5, 0.269), 0.014, 0.003, 8, Vector3(0, -0.08, 1))
	# Foot pedal and rear wheels.
	mk.box("steel_dark", Vector3(0, 0.05, 0.28), Vector3(0.2, 0.018, 0.12), 0.003, Vector3(-10, 0, 0))
	mk.tube("steel_dark", Vector3(0, 0.05, 0.22), Vector3(0, 0.05, -0.16), 0.009, 0.009, 4)
	mk.tube("steel_dark", Vector3(0.24, 0.1, -0.26), Vector3(0.24, 0.82, -0.3), 0.007, 0.007, 4)
	for s in [-1.0, 1.0]:
		_wheel(mk, Vector3(s * 0.2, 0.075, -0.24), 0.075, 0.04, Vector3.RIGHT)
		mk.box("rubber", Vector3(s * 0.17, 0.02, 0.18), Vector3(0.05, 0.04, 0.05))
	mk.tube("steel_dark", Vector3(-0.2, 0.075, -0.24), Vector3(0.2, 0.075, -0.24), 0.008, 0.008, 4)
	cols.append([Vector3(0, 0.46, 0), Vector3(0.54, 0.92, 0.6)])
	_surface(info, "wood", 3.0)

# ------------------------------------------------------------------ nature

static func _mushrooms(mk: MeshKit, _cols: Array, info: Dictionary) -> void:
	mk.push_at(Vector3.ZERO, Vector3.ZERO, Vector3.ONE * 0.5)
	mk.sphere("vegetation_dark", Vector3(0, 0.0, 0), Vector3(0.27, 0.07, 0.23))
	mk.sphere("dirt", Vector3(0.1, 0.0, 0.08), Vector3(0.17, 0.05, 0.13))
	var caps := [
		[Vector3(-0.04, 0, -0.03), 0.22, 0.095, Vector3(-4, 0, 5)],
		[Vector3(0.12, 0, 0.07), 0.14, 0.065, Vector3(14, 0, -18)],
		[Vector3(-0.16, 0, 0.09), 0.105, 0.05, Vector3(16, 0, 24)],
		[Vector3(0.17, 0, -0.1), 0.085, 0.04, Vector3(-18, 0, -26)],
		[Vector3(-0.02, 0, 0.17), 0.055, 0.032, Vector3(30, 0, 6)]]
	for c in caps:
		var h: float = c[1]
		var r: float = c[2]
		mk.push_at(c[0], c[3])
		mk.tube("bone", Vector3.ZERO, Vector3(0, h, 0), r * 0.42, r * 0.28, 7)
		mk.cyl("skin_pale", Vector3(0, h * 0.72, 0), r * 0.4, 0.006, 8)
		mk.tube("sinew", Vector3(0, h - 0.002, 0), Vector3(0, h + r * 0.1, 0), r, r * 0.9, 10)
		mk.sphere("polymer_tan", Vector3(0, h + r * 0.1, 0), Vector3(r, r * 0.68, r))
		mk.pop()
	mk.pop()
	info.shadow = false
	_surface(info, "grass", 0.5)

# ------------------------------------------------------------------ vehicles

static func _delivery_van(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var p := "metal_white"
	var hz := 0.98
	mk.extrude(p, PackedVector2Array([
		Vector2(-2.62, 0.42), Vector2(2.58, 0.42), Vector2(2.66, 0.62), Vector2(2.62, 1.02),
		Vector2(2.22, 1.22), Vector2(1.72, 1.32), Vector2(1.02, 2.28), Vector2(0.72, 2.38),
		Vector2(-2.48, 2.4), Vector2(-2.62, 2.28)]), hz * 2.0)
	mk.box("steel_dark", Vector3(0, 0.34, 0), Vector3(4.9, 0.18, 1.72))
	# Windscreen and cab glass.
	var ws := Vector3(0.012, 0.009, 0)
	mk.quad("glass_dirty", Vector3(1.7, 1.36, -0.88) + ws, Vector3(1.7, 1.36, 0.88) + ws, Vector3(1.02, 2.24, 0.84) + ws, Vector3(1.02, 2.24, -0.84) + ws, Vector3(0.8, 0.6, 0))
	for s in [-1.0, 1.0]:
		var z: float = s * (hz + 0.004)
		mk.poly("glass_dirty", [Vector3(1.58, 1.42, z), Vector3(0.62, 1.42, z), Vector3(0.62, 2.14, z), Vector3(1.02, 2.14, z)], Vector3(0, 0, s))
		# Door seams, handles, sliding door rail.
		mk.box("steel_dark", Vector3(0.52, 1.28, z), Vector3(0.018, 1.7, 0.006))
		mk.box("steel_dark", Vector3(1.66, 0.9, z), Vector3(0.018, 0.95, 0.006))
		mk.box("steel_dark", Vector3(-0.72, 1.3, z), Vector3(0.018, 1.72, 0.006))
		mk.box("steel_dark", Vector3(-0.1, 2.16, z), Vector3(1.24, 0.018, 0.006))
		mk.box("steel_dark", Vector3(-1.45, 1.42, z), Vector3(1.75, 0.028, 0.012))
		mk.box("polymer", Vector3(0.74, 1.3, s * (hz + 0.018)), Vector3(0.16, 0.035, 0.03), 0.006)
		mk.box("polymer", Vector3(0.36, 1.3, s * (hz + 0.018)), Vector3(0.16, 0.035, 0.03), 0.006)
		mk.box("plastic_grey", Vector3(0, 0.56, s * (hz + 0.012)), Vector3(4.9, 0.17, 0.025), 0.006)
		# Mirror on an arm.
		mk.box("polymer", Vector3(1.56, 1.6, s * (hz + 0.09)), Vector3(0.05, 0.24, 0.16), 0.012)
		mk.tube("polymer", Vector3(1.56, 1.5, z), Vector3(1.56, 1.52, s * (hz + 0.07)), 0.012, 0.012, 4)
		for wx in [1.62, -1.62]:
			mk.cyl("steel_dark", Vector3(wx, 0.42, s * (hz - 0.005)), 0.46, 0.03, 14, Vector3.BACK)
			_wheel(mk, Vector3(wx, 0.37, s * 0.86), 0.37, 0.25, Vector3.BACK, "metal_grey")
		mk.box("light_amber", Vector3(2.5, 0.98, s * 0.8), Vector3(0.14, 0.05, 0.14))
		mk.box("glass_blue", Vector3(2.6, 0.94, s * 0.66), Vector3(0.09, 0.18, 0.34), 0.012)
		mk.box("light_red", Vector3(-2.625, 1.02, s * 0.84), Vector3(0.016, 0.42, 0.14))
	# Grille and bumpers.
	mk.box("polymer", Vector3(2.65, 0.84, 0), Vector3(0.05, 0.22, 0.92), 0.006)
	for k in 3:
		mk.box("steel_dark", Vector3(2.677, 0.78 + k * 0.06, 0), Vector3(0.006, 0.018, 0.84))
	mk.box("plastic_grey", Vector3(2.66, 0.47, 0), Vector3(0.16, 0.2, 1.94), 0.03)
	mk.box("plastic_grey", Vector3(-2.66, 0.46, 0), Vector3(0.12, 0.17, 1.94), 0.025)
	# Rear doors, handle and roof rack bars.
	mk.box("steel_dark", Vector3(-2.625, 1.36, 0), Vector3(0.008, 1.76, 0.018))
	mk.box("polymer", Vector3(-2.64, 1.3, 0.08), Vector3(0.025, 0.04, 0.14), 0.006)
	for s in [-1.0, 1.0]:
		mk.box("glass_dirty", Vector3(-2.625, 1.82, s * 0.45), Vector3(0.008, 0.46, 0.68))
	for x in [-1.9, -0.8, 0.3]:
		mk.box("steel_dark", Vector3(x, 2.43, 0), Vector3(0.05, 0.04, 1.72), 0.006)
	# Weathering: road grime and a rust bloom over the rear arch.
	mk.box("rust", Vector3(-1.1, 0.74, hz + 0.005), Vector3(0.28, 0.1, 0.004), 0.0, Vector3(0, 0, -6))
	mk.box("stain", Vector3(0.1, 0.72, -hz - 0.005), Vector3(1.2, 0.1, 0.004))
	cols.append([Vector3(-0.8, 1.36, 0), Vector3(3.64, 2.08, 1.96)])
	cols.append([Vector3(1.72, 0.82, 0), Vector3(1.9, 1.04, 1.96)])
	cols.append([Vector3(1.38, 1.62, 0), Vector3(0.75, 0.82, 1.96), Vector3(0, 0, 24)])
	_surface(info, "metal", 14.0)

# ------------------------------------------------------------------ loot containers

static func _tool_box(mk: MeshKit, cols: Array, info: Dictionary) -> void:
	var r := "metal_red"
	mk.box(r, Vector3(0, 0.08, 0), Vector3(0.5, 0.16, 0.22), 0.006)
	mk.box("steel_dark", Vector3(0, 0.165, 0), Vector3(0.505, 0.012, 0.225))
	mk.push_at(Vector3(0, 0.17, 0), Vector3(0, 90, 0))
	mk.extrude(r, PackedVector2Array([Vector2(-0.11, 0.0), Vector2(0.11, 0.0), Vector2(0.11, 0.035), Vector2(0.035, 0.08), Vector2(-0.035, 0.08), Vector2(-0.11, 0.035)]), 0.5)
	mk.pop()
	mk.box("steel_dark", Vector3(0, 0.252, 0), Vector3(0.06, 0.008, 0.05))
	for x in [-0.09, 0.09]:
		mk.box("steel", Vector3(x, 0.268, 0), Vector3(0.018, 0.034, 0.018))
	mk.tube("polymer", Vector3(-0.1, 0.286, 0), Vector3(0.1, 0.286, 0), 0.014, 0.014, 6)
	for x in [-0.17, 0.17]:
		mk.box("steel", Vector3(x, 0.16, 0.114), Vector3(0.05, 0.075, 0.012), 0.003)
		mk.box("steel_dark", Vector3(x, 0.18, 0.122), Vector3(0.024, 0.018, 0.006))
	mk.box("steel_dark", Vector3(0, 0.17, -0.114), Vector3(0.42, 0.016, 0.012))
	mk.box("rust", Vector3(0.2, 0.025, 0.111), Vector3(0.09, 0.03, 0.003))
	mk.box("steel", Vector3(-0.12, 0.1, 0.111), Vector3(0.05, 0.012, 0.002), 0.0, Vector3(0, 0, 18))
	cols.append([Vector3(0, 0.125, 0), Vector3(0.5, 0.25, 0.22)])
	_surface(info, "metal", 6.0)
