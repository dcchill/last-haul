@tool
class_name ModBench
extends RefCounted
## Work surfaces: desks, lab and workshop benches, tables and carts. A top on one of
## several frames, an optional back structure, and a layout of equipment on top.
## Parameters in docs/modular_props.md.

static func build(k: ModKit) -> void:
	var w := k.f("w", 1.6)
	var d := k.f("d", 0.75)
	var h := k.f("h", 0.76)
	var t := k.f("top_t", 0.036)
	var frame := k.s("frame", "legs")
	var mat := k.s("mat", "metal_grey")
	var top_mat := k.s("top_mat", "plastic_grey")
	var under := h - t
	var front_z := d * 0.5 - 0.035

	k.box(top_mat, Vector3(0, h - t * 0.5, 0), Vector3(w, t, d), 0.008)
	k.col(Vector3(0, h - t * 0.5, 0), Vector3(w, t + 0.02, d))
	k.weather(Vector3(0, h, 0), Vector3.UP, Vector2(w * 0.46, d * 0.44))
	var broken := k.condition == "damaged"

	match frame:
		"legs":
			for x in [-1.0, 1.0]:
				for z in [-1.0, 1.0]:
					var lx: float = x * (w * 0.5 - 0.06)
					var lz: float = z * (d * 0.5 - 0.06)
					if broken and x > 0.0 and z > 0.0:
						# A buckled leg.
						k.mk.tube(mat, Vector3(lx, under, lz), Vector3(lx + 0.07, under * 0.5, lz + 0.03), 0.026, 0.026, 6)
						k.mk.tube(mat, Vector3(lx + 0.07, under * 0.5, lz + 0.03), Vector3(lx - 0.02, 0.0, lz), 0.026, 0.026, 6)
					else:
						k.box(mat, Vector3(lx, under * 0.5, lz), Vector3(0.05, under, 0.05), 0.008)
					k.col(Vector3(lx, under * 0.5, lz), Vector3(0.06, under, 0.06))
			for z in [-1.0, 1.0]:
				k.box(mat, Vector3(0, under - 0.035, z * (d * 0.5 - 0.06)), Vector3(w - 0.17, 0.06, 0.02))
		"panel":
			for x in [-1.0, 1.0]:
				k.box(mat, Vector3(x * (w * 0.5 - 0.05), under * 0.5, 0), Vector3(0.036, under, d - 0.06), 0.006)
				k.weather(Vector3(x * (w * 0.5 - 0.031), under * 0.5, 0), Vector3(x, 0, 0), Vector2(d * 0.4, under * 0.45))
				k.col(Vector3(x * (w * 0.5 - 0.05), under * 0.5, 0), Vector3(0.05, under, d - 0.06))
			k.span(mat, Vector3(-w * 0.5 + 0.072, under * 0.36, -d * 0.5 + 0.07), Vector3(w * 0.5 - 0.072, under - 0.004, -d * 0.5 + 0.088))
		"pedestal", "pedestals", "cupboard":
			var units: Array = []
			if frame == "cupboard":
				var n := maxi(roundi((w - 0.06) / 0.58), 1)
				var uw := (w - 0.06) / n
				for i in n:
					units.append([-w * 0.5 + 0.03 + uw * (i + 0.5), uw, i % 3 == 1])
			else:
				var uw := 0.44
				units.append([w * 0.5 - uw * 0.5 - 0.03, uw, false])
				if frame == "pedestals":
					units.append([-w * 0.5 + uw * 0.5 + 0.03, uw, false])
				else:
					k.box(mat, Vector3(-w * 0.5 + 0.05, under * 0.5, 0), Vector3(0.036, under, d - 0.06), 0.006)
					k.col(Vector3(-w * 0.5 + 0.05, under * 0.5, 0), Vector3(0.05, under, d - 0.06))
				k.span(mat, Vector3(-w * 0.5 + 0.072, under * 0.36, -d * 0.5 + 0.045), Vector3(w * 0.5 - 0.072, under - 0.004, -d * 0.5 + 0.06))
			var u := 0
			for unit: Array in units:
				_unit(k, float(unit[0]), float(unit[1]), under, d, bool(unit[2]), u, mat)
				u += 1
		"cart":
			for x in [-1.0, 1.0]:
				for z in [-1.0, 1.0]:
					var at := Vector3(x * (w * 0.5 - 0.045), 0, z * (d * 0.5 - 0.045))
					k.caster(at)
					k.mk.tube(mat, at + Vector3(0, 0.13, 0), at + Vector3(0, under, 0), 0.014, 0.014, 8)
			var tiers := int(k.f("tiers", 2))
			for i in tiers:
				var y := 0.2 + i * (under - 0.2) / tiers
				k.span(top_mat, Vector3(-w * 0.5 + 0.03, y - 0.018, -d * 0.5 + 0.03), Vector3(w * 0.5 - 0.03, y, d * 0.5 - 0.03))
				for z in [-1.0, 1.0]:
					k.span(mat, Vector3(-w * 0.5 + 0.045, y + 0.002, z * (d * 0.5 - 0.036) - 0.006), Vector3(w * 0.5 - 0.045, y + 0.035, z * (d * 0.5 - 0.036) + 0.006))
				k.goods(k.s("contents", "none"), -w * 0.5 + 0.07, w * 0.5 - 0.07, y + 0.001, 0.0, d - 0.12, (under - 0.2) / tiers - 0.05)
				k.col(Vector3(0, y, 0), Vector3(w - 0.06, 0.05, d - 0.06))
			k.mk.tube(mat, Vector3(-w * 0.5 - 0.05, h + 0.03, -d * 0.5 + 0.06), Vector3(-w * 0.5 - 0.05, h + 0.03, d * 0.5 - 0.06), 0.013, 0.013, 8)
			for z in [-1.0, 1.0]:
				k.mk.tube(mat, Vector3(-w * 0.5, h - 0.02, z * (d * 0.5 - 0.06)), Vector3(-w * 0.5 - 0.05, h + 0.03, z * (d * 0.5 - 0.06)), 0.011, 0.011, 6)
		"column":
			var spread := maxf(w * 0.28, 0.0)
			for x in ([-spread, spread] if w > 1.3 else [0.0]):
				k.box("steel_dark", Vector3(x, 0.02, 0), Vector3(0.1, 0.04, d * 0.72), 0.01)
				k.box("steel_dark", Vector3(x, 0.02, 0), Vector3(0.5, 0.036, 0.08), 0.008)
				k.mk.tube(mat, Vector3(x, 0.03, 0), Vector3(x, under, 0), 0.055, 0.05, 10)
				k.box(mat, Vector3(x, under - 0.014, 0), Vector3(0.3, 0.026, 0.3), 0.004)
				k.col(Vector3(x, under * 0.5, 0), Vector3(0.14, under, 0.14))

	if k.s("under", "none") == "shelf":
		var y := minf(0.2, under * 0.35)
		k.span(mat, Vector3(-w * 0.5 + 0.085, y - 0.02, -d * 0.5 + 0.085), Vector3(w * 0.5 - 0.085, y, d * 0.5 - 0.085))
		k.goods(k.s("contents", "boxes"), -w * 0.5 + 0.1, w * 0.5 - 0.1, y + 0.001, 0.0, d - 0.2, under - y - 0.12)

	_back(k, k.s("back", "none"), w, d, h, mat)
	var items := k.s("items", "")
	if items != "":
		_items(k, items.split(","), w, d, h)
	if k.s("mark", "none") != "none":
		k.mark(k.s("mark", "none"), Vector3(-w * 0.28, h - t * 0.5, d * 0.5 + 0.001), t * 0.8)
	k.ground_dressing(w, d)

## A cabinet unit under a top: a drawer pedestal, or a door when `has_door`.
static func _unit(k: ModKit, x: float, w: float, under: float, d: float, has_door: bool, index: int, mat: String) -> void:
	var zf := d * 0.5 - 0.035
	var back := -d * 0.5 + 0.062
	var base := 0.075
	var front_mat := k.s("front_mat", mat)
	k.span("steel_dark", Vector3(x - w * 0.5 + 0.02, 0, back + 0.02), Vector3(x + w * 0.5 - 0.02, base, zf - 0.06))
	for xs in [-1.0, 1.0]:
		var ex: float = x + xs * (w * 0.5 - 0.009)
		k.span(mat, Vector3(ex - 0.008, base, back), Vector3(ex + 0.008, under - 0.003, zf - ModKit.T - 0.004), 0.002)
		k.weather(Vector3(x + xs * (w * 0.5 - 0.001), under * 0.5, 0), Vector3(xs, 0, 0), Vector2(d * 0.36, under * 0.4))
	k.span(mat, Vector3(x - w * 0.5 + 0.018, base, back), Vector3(x + w * 0.5 - 0.018, base + 0.016, zf - ModKit.T - 0.004))
	k.span(mat, Vector3(x - w * 0.5 + 0.018, base + 0.018, back), Vector3(x + w * 0.5 - 0.018, under - 0.006, back + 0.01))
	if has_door:
		var state := k.door_state(index)
		if state.x > 0.0:
			var y := base + (under - base) * 0.5
			k.span(mat, Vector3(x - w * 0.5 + 0.018, y - 0.012, back + 0.012), Vector3(x + w * 0.5 - 0.018, y, zf - 0.04))
			k.goods(k.s("contents", "bottles"), x - w * 0.5 + 0.025, x + w * 0.5 - 0.025, y + 0.001, (back + zf - 0.03) * 0.5, zf - back - 0.07, under - y - 0.05)
		k.door(x - w * 0.5 + 0.004, x + w * 0.5 - 0.004, base + 0.004, under - 0.008, zf, -1.0, state, "door", front_mat, k.s("handle", "bar"))
	else:
		var n := maxi(int(k.f("drawers", 3)), 1)
		var step := (under - 0.008 - base) / n
		for i in n:
			k.drawer(x - w * 0.5 + 0.004, x + w * 0.5 - 0.004, base + i * step + 0.003, base + (i + 1) * step - 0.003, zf, zf - back - 0.04,
				k.drawer_out(i + index, d - 0.14), front_mat, k.s("handle", "bar"))
	k.col(Vector3(x, under * 0.5, (back + zf) * 0.5), Vector3(w, under, zf - back))

## The structure standing along the back edge.
static func _back(k: ModKit, style: String, w: float, d: float, h: float, mat: String) -> void:
	var z := -d * 0.5
	match style:
		"splash":
			k.span(mat, Vector3(-w * 0.5, h + 0.001, z), Vector3(w * 0.5, h + 0.16, z + 0.022), 0.004)
		"shelf":
			for x in [-1.0, 1.0]:
				k.box(mat, Vector3(x * (w * 0.5 - 0.04), h + 0.36, z + 0.03), Vector3(0.034, 0.72, 0.034), 0.004)
			for row in 2:
				var y := h + 0.4 + row * 0.3
				k.span(mat, Vector3(-w * 0.5 + 0.02, y - 0.018, z + 0.002), Vector3(w * 0.5 - 0.02, y, z + 0.24))
				k.span(mat, Vector3(-w * 0.5 + 0.06, y + 0.001, z + 0.226), Vector3(w * 0.5 - 0.06, y + 0.028, z + 0.236))
				k.goods("bottles" if row == 0 else k.s("shelf_goods", "binders"), -w * 0.5 + 0.07, w * 0.5 - 0.07, y + 0.001, z + 0.12, 0.2, 0.24)
			k.col(Vector3(0, h + 0.55, z + 0.12), Vector3(w, 0.4, 0.24))
		"pegboard":
			for x in [-1.0, 1.0]:
				k.box("steel_dark", Vector3(x * (w * 0.5 - 0.03), h + 0.45, z + 0.02), Vector3(0.04, 0.9, 0.04), 0.004)
			k.span(mat, Vector3(-w * 0.5 + 0.05, h + 0.16, z + 0.012), Vector3(w * 0.5 - 0.05, h + 0.86, z + 0.026))
			var n := int((w - 0.2) / 0.16)
			for i in n:
				if k.rng.randf() > k.stock():
					continue
				_tool(k, Vector3(-w * 0.5 + 0.18 + i * (w - 0.36) / maxi(n - 1, 1), h + 0.52 + (i % 3) * 0.07, z + 0.038), i)
			k.col(Vector3(0, h + 0.5, z + 0.02), Vector3(w, 0.8, 0.04))
		"screen":
			var panel := k.s("screen_mat", "fabric_grey")
			k.span(panel, Vector3(-w * 0.5, h - 0.2, z - 0.045), Vector3(w * 0.5, h + 0.45, z - 0.012), 0.008)
			k.span("steel", Vector3(-w * 0.5 - 0.006, h + 0.452, z - 0.05), Vector3(w * 0.5 + 0.006, h + 0.472, z - 0.007), 0.004)
			for i in 3:
				if k.rng.randf() < k.stock():
					k.box("paper", Vector3(-w * 0.3 + i * w * 0.22, h + 0.28 - (i % 2) * 0.05, z - 0.009), Vector3(0.14, 0.19, 0.002), 0.0, Vector3(0, 0, k.rng.randf_range(-6, 6)))
			k.col(Vector3(0, h + 0.12, z - 0.028), Vector3(w, 0.68, 0.04))

static func _tool(k: ModKit, at: Vector3, i: int) -> void:
	match i % 4:
		0:
			k.box("wood", at, Vector3(0.028, 0.24, 0.018), 0.006)
			k.box("steel_dark", at + Vector3(0, 0.13, 0), Vector3(0.1, 0.035, 0.026), 0.006)
		1:
			k.box("steel", at, Vector3(0.022, 0.26, 0.008))
			k.mk.cyl("steel", at + Vector3(0, 0.14, 0), 0.032, 0.01, 8, Vector3.BACK)
		2:
			k.mk.tube("plastic_red", at + Vector3(0, -0.11, 0), at + Vector3(0, -0.01, 0), 0.016, 0.016, 6)
			k.mk.tube("steel", at + Vector3(0, -0.01, 0), at + Vector3(0, 0.13, 0), 0.005, 0.005, 6)
		3:
			k.box("metal_yellow", at, Vector3(0.1, 0.06, 0.03), 0.01)
			k.box("steel", at + Vector3(0.1, -0.012, 0), Vector3(0.12, 0.035, 0.004))

## Equipment on the top, spread left to right in the order listed.
static func _items(k: ModKit, items: PackedStringArray, w: float, d: float, h: float) -> void:
	var slot := (w - 0.16) / items.size()
	var dead := k.condition in ["damaged", "abandoned"]
	for i in items.size():
		var x := -w * 0.5 + 0.08 + slot * (i + 0.5)
		var yaw := k.rng.randf_range(-9.0, 9.0) * (1.0 if k.condition == "clean" else 3.0)
		var gone := k.rng.randf() > k.stock() + 0.2
		if gone:
			continue
		var wide := minf(slot * 0.92, 0.6)
		k.mk.push_at(Vector3(x, h, -d * 0.08), Vector3(0, yaw, 0))
		match items[i]:
			"monitor":
				var mw := minf(wide, 0.52)
				if k.condition == "damaged":
					# Knocked flat on its face.
					k.box("polymer", Vector3(0, 0.02, 0.02), Vector3(mw, 0.035, 0.31), 0.006)
				else:
					k.box("polymer", Vector3(0, 0.008, -0.05), Vector3(0.2, 0.014, 0.17), 0.004)
					k.box("polymer", Vector3(0, 0.09, -0.07), Vector3(0.045, 0.15, 0.025))
					k.box("polymer", Vector3(0, 0.29, -0.05), Vector3(mw, 0.31, 0.035), 0.006)
					k.box("screen_off" if dead or k.condition == "contaminated" else "screen", Vector3(0, 0.29, -0.0305), Vector3(mw - 0.03, 0.275, 0.003))
				k.box("polymer", Vector3(0, 0.011, 0.19), Vector3(minf(wide, 0.4), 0.018, 0.14), 0.004)
				for r in 3:
					k.box("plastic_grey", Vector3(0, 0.0215, 0.15 + r * 0.04), Vector3(minf(wide, 0.4) - 0.03, 0.003, 0.026))
			"papers":
				for n in 5:
					k.box("paper", Vector3((n % 2) * 0.02 + (n * 0.045 if dead else 0.0), 0.002 + n * 0.0035, n * 0.012), Vector3(0.21, 0.0022, 0.27), 0.0, Vector3(0, k.rng.randf_range(-30, 30) if dead else n * 3.0, 0))
				k.mk.cyl("plastic_white", Vector3(0.14, 0.048, -0.12), 0.038, 0.092, 10)
			"tray":
				k.box("steel", Vector3(0, 0.007, 0.05), Vector3(wide * 0.9, 0.012, 0.28), 0.004)
				for n in 6:
					k.box("steel_dark" if n % 3 == 0 else "chrome", Vector3(-wide * 0.3 + n * wide * 0.12, 0.02, 0.05), Vector3(0.012, 0.008, 0.16), 0.0, Vector3(0, k.rng.randf_range(-25, 25) if dead else 0.0, 0))
			"microscope":
				k.box("metal_white", Vector3(0, 0.022, 0), Vector3(0.18, 0.04, 0.24), 0.012)
				k.mk.tube("metal_white", Vector3(0, 0.04, -0.08), Vector3(0, 0.3, -0.05), 0.03, 0.026, 8)
				k.box("metal_white", Vector3(0, 0.3, -0.005), Vector3(0.06, 0.06, 0.12), 0.012)
				k.mk.tube("polymer", Vector3(0, 0.33, 0.04), Vector3(0, 0.39, 0.09), 0.02, 0.024, 8)
				k.mk.tube("steel", Vector3(0, 0.27, 0.035), Vector3(0, 0.19, 0.035), 0.022, 0.012, 8)
				k.box("steel_dark", Vector3(0, 0.15, 0.025), Vector3(0.13, 0.012, 0.12), 0.003)
			"flasks":
				k.box("plastic_blue", Vector3(0, 0.035, -0.07), Vector3(wide * 0.8, 0.07, 0.09), 0.008)
				for n in 5:
					var fx := -wide * 0.32 + n * wide * 0.16
					k.mk.tube("glass", Vector3(fx, 0.071, -0.07), Vector3(fx, 0.17, -0.07), 0.012, 0.012, 6)
				for n in 2:
					var c := Vector3(-0.08 + n * 0.17, 0, 0.09)
					k.mk.tube("glass", c + Vector3(0, 0.001, 0), c + Vector3(0, 0.11, 0), 0.055, 0.016, 8)
					k.mk.tube("glass", c + Vector3(0, 0.11, 0), c + Vector3(0, 0.16, 0), 0.016, 0.016, 8)
					k.mk.tube("bio_glow" if k.condition == "contaminated" else "growth", c + Vector3(0, 0.004, 0), c + Vector3(0, 0.045, 0), 0.045, 0.032, 8)
			"centrifuge":
				var r := minf(wide * 0.45, 0.19)
				k.box("metal_white", Vector3(0, 0.11, 0), Vector3(r * 2.1, 0.22, r * 2.1), 0.05)
				k.mk.cyl("plastic_grey", Vector3(0, 0.236, -0.01), r * 0.82, 0.032, 12)
				k.mk.cyl("glass_dirty", Vector3(0, 0.262, -0.01), r * 0.4, 0.016, 12)
				k.mark("status", Vector3(0, 0.1, r * 1.05), r * 1.3)
			"analyzer":
				var aw := minf(wide, 0.5)
				k.box("metal_white", Vector3(0, 0.17, -0.04), Vector3(aw, 0.34, 0.36), 0.025)
				k.box("plastic_grey", Vector3(-aw * 0.2, 0.2, 0.144), Vector3(aw * 0.45, 0.2, 0.006))
				k.mark("status", Vector3(aw * 0.22, 0.27, 0.141), aw * 0.38)
				k.box("steel_dark", Vector3(aw * 0.22, 0.12, 0.143), Vector3(aw * 0.34, 0.05, 0.006))
				k.box("steel", Vector3(0, 0.015, 0.18), Vector3(aw * 0.7, 0.02, 0.08), 0.004)
			"sink":
				k.box("steel", Vector3(0, 0.004, 0.06), Vector3(wide * 0.92, 0.006, 0.42), 0.002)
				k.box("steel_dark", Vector3(0, 0.0085, 0.08), Vector3(wide * 0.7, 0.003, 0.3))
				k.mk.tube("chrome", Vector3(0, 0.005, -0.17), Vector3(0, 0.27, -0.17), 0.017, 0.017, 8)
				k.mk.tube("chrome", Vector3(0, 0.27, -0.17), Vector3(0, 0.24, 0.02), 0.014, 0.014, 8)
				for x2 in [-0.09, 0.09]:
					k.mk.cyl("chrome", Vector3(x2, 0.035, -0.17), 0.018, 0.06, 8)
			"vise":
				k.box("steel_dark", Vector3(0, 0.025, 0.2), Vector3(0.14, 0.048, 0.14), 0.008)
				k.box("metal_blue", Vector3(0, 0.095, 0.18), Vector3(0.12, 0.09, 0.05), 0.012)
				k.box("metal_blue", Vector3(0, 0.095, 0.27), Vector3(0.12, 0.09, 0.035), 0.01)
				k.mk.tube("steel", Vector3(0, 0.085, 0.27), Vector3(0, 0.085, 0.36), 0.015, 0.015, 8)
				k.mk.tube("steel", Vector3(-0.07, 0.085, 0.355), Vector3(0.07, 0.085, 0.355), 0.007, 0.007, 6)
			"tools":
				for n in 4:
					_tool_flat(k, Vector3(-wide * 0.35 + n * wide * 0.23, 0, 0.08), n)
				k.box("metal_red", Vector3(0, 0.07, -0.16), Vector3(minf(wide, 0.4), 0.13, 0.17), 0.014)
				k.box("steel", Vector3(0, 0.15, -0.16), Vector3(minf(wide, 0.4) * 0.6, 0.016, 0.022))
			"pad":
				k.box("leather", Vector3(0, 0.036, 0.04), Vector3(slot * 0.96, 0.07, d * 0.86), 0.03)
			"pillow":
				k.box("canvas", Vector3(0, 0.1, 0.07), Vector3(minf(wide, 0.34), 0.06, d * 0.6), 0.028)
			"binders":
				k.goods("binders", -wide * 0.4, wide * 0.4, 0.001, -d * 0.2, 0.28, 0.34)
			"meal":
				k.box("plastic_grey", Vector3(0, 0.008, 0.18), Vector3(0.36, 0.014, 0.27), 0.004)
				k.mk.cyl("plastic_white", Vector3(-0.06, 0.024, 0.18), 0.09, 0.018, 12)
				k.mk.cyl("plastic_red", Vector3(0.11, 0.06, 0.14), 0.032, 0.09, 10)
		k.mk.pop()

static func _tool_flat(k: ModKit, at: Vector3, i: int) -> void:
	var yaw := k.rng.randf_range(-50.0, 50.0)
	k.box("steel" if i % 2 == 0 else "steel_dark", at + Vector3(0, 0.008, 0), Vector3(0.025, 0.014, 0.22), 0.004, Vector3(0, yaw, 0))
	k.box("plastic_red" if i < 2 else "wood", at + Vector3(0, 0.022, 0), Vector3(0.032, 0.012, 0.09), 0.004, Vector3(0, yaw, 0))
