@tool
class_name ModCabinet
extends RefCounted
## Storage cabinets: a carcass split into columns, each with doors or drawers, on
## interchangeable feet, with shelves and stock behind. Parameters in docs/modular_props.md.

static func build(k: ModKit) -> void:
	var w := k.f("w", 0.9)
	var h := k.f("h", 1.9)
	var d := k.f("d", 0.45)
	var wall := k.f("wall", 0.0) > 0.0
	var mat := k.s("mat", "metal_grey")
	var front := k.s("front", "door")
	var front_mat := k.s("front_mat", mat)
	var inner := k.s("inner_mat", mat)
	var grip := k.s("handle", "bar")
	var contents := k.s("contents", "none")
	var columns := maxi(int(k.f("columns", 2)), 1)
	var shelves := int(k.f("shelves", 3))
	var drawers := int(k.f("drawers", 0))
	var zc := d * 0.5 if wall else 0.0
	var z0 := zc - d * 0.5
	var zf := zc + d * 0.5
	var zi := zf - ModKit.T - 0.004
	var base := 0.0 if wall else k.feet(k.s("base", "plinth"), w, d, "steel_dark")
	var t := ModKit.T
	var cap := k.s("top", "flat")
	var top := h - (0.045 if cap == "cap" else (0.14 if cap == "slope" else 0.0))

	# carcass
	for x in [-1.0, 1.0]:
		k.span(mat, Vector3(minf(x * w * 0.5, x * (w * 0.5 - t)), base, z0), Vector3(maxf(x * w * 0.5, x * (w * 0.5 - t)), top, zi), 0.004)
		k.weather(Vector3(x * w * 0.5, (base + top) * 0.5, (z0 + zi) * 0.5), Vector3(x, 0, 0), Vector2(d * 0.42, (top - base) * 0.46))
	k.span(mat, Vector3(-w * 0.5 + t, top - t, z0), Vector3(w * 0.5 - t, top, zi))
	k.span(mat, Vector3(-w * 0.5 + t, base, z0), Vector3(w * 0.5 - t, base + t, zi))
	k.span(inner, Vector3(-w * 0.5 + t, base + t, z0 + 0.002), Vector3(w * 0.5 - t, top - t, z0 + 0.012))
	match cap:
		"cap":
			k.span(k.s("top_mat", mat), Vector3(-w * 0.5 - 0.015, top + 0.002, z0), Vector3(w * 0.5 + 0.015, h, zf + 0.015), 0.008)
		"slope":
			k.mk.push_at(Vector3(0, top + 0.001, zc), Vector3(0, 90, 0))
			k.mk.extrude(mat, PackedVector2Array([Vector2(-d * 0.5, 0), Vector2(d * 0.5, 0.139), Vector2(d * 0.5, 0)]), w)
			k.mk.pop()

	var cw := (w - t) / columns
	var inside := top - base - t * 2.0
	for c in columns:
		var x0 := -w * 0.5 + t * 0.5 + c * cw
		var x1 := x0 + cw
		if c > 0:
			k.span(mat, Vector3(x0 - 0.007, base + t, z0 + 0.012), Vector3(x0 + 0.007, top - t, zi - 0.002))
		var lx0 := x0 - t * 0.5 + 0.003 if c == 0 else x0 + 0.002
		var lx1 := x1 + t * 0.5 - 0.003 if c == columns - 1 else x1 - 0.002
		if front == "drawers":
			_drawer_stack(k, lx0, lx1, base + 0.004, top - 0.004, zf, d - 0.06, maxi(drawers, 2), c, front_mat, grip)
			continue
		var door_y0 := base + 0.004
		if drawers > 0:
			# Drawers below, doors or open shelves above.
			var split := base + minf(drawers * 0.19, inside * 0.55)
			_drawer_stack(k, lx0, lx1, door_y0, split, zf, d - 0.06, drawers, c, front_mat, grip)
			k.span(mat, Vector3(x0 + 0.008, split + 0.002, z0 + 0.012), Vector3(x1 - 0.008, split + 0.02, zi - 0.002))
			door_y0 = split + 0.006
		var state := Vector2.ZERO
		if front != "open":
			state = k.door_state(c)
		# A damaged cabinet loses the last of a row of doors altogether.
		var missing := k.condition == "damaged" and columns > 1 and c == columns - 1 and front != "open"
		var seen := front in ["open", "glass", "mesh"] or state.x > 0.0 or missing
		if seen:
			_shelves(k, x0 + 0.01, x1 - 0.01, door_y0 + 0.016, top - t, z0 + 0.014, zi - 0.012, shelves, contents, c, mat if inner == mat else inner)
		if front != "open" and not missing:
			var hinge := -1.0 if c % 2 == 0 else 1.0
			var marking := k.s("mark", "none") if c == int(k.f("mark_column", 0)) else "none"
			k.door(lx0, lx1, door_y0, top - 0.004, zf, hinge, state, front, front_mat, grip, marking)
	if front in ["open", "drawers"] and k.s("mark", "none") != "none":
		k.mark(k.s("mark", "none"), Vector3(0, top - 0.09, zf + 0.002), 0.1)
	var stripe := k.s("stripe", "")
	if stripe != "":
		for x in [-1.0, 1.0]:
			k.box(stripe, Vector3(x * (w * 0.5 + 0.002), top * 0.82, zc - 0.012), Vector3(0.003, 0.07, d - 0.05))
	k.col(Vector3(0, h * 0.5, zc), Vector3(w, h, d))
	k.ground_dressing(w, d)

static func _drawer_stack(k: ModKit, x0: float, x1: float, y0: float, y1: float, z: float, depth: float, count: int, column: int, mat: String, grip: String) -> void:
	var step := (y1 - y0) / count
	# A shadow line behind the fronts keeps the gaps dark.
	k.span("steel_dark", Vector3(x0 + 0.02, y0, z - ModKit.T - 0.012), Vector3(x1 - 0.02, y1, z - ModKit.T - 0.006))
	for i in count:
		k.drawer(x0, x1, y0 + i * step + 0.003, y0 + (i + 1) * step - 0.003, z, depth, k.drawer_out(i + column, depth), mat, "bar" if grip in ["lever", "keypad"] else grip)
	if column == 0 and k.s("handle", "bar") in ["keypad", "lever"]:
		k.handle(k.s("handle", "bar"), Vector3(x1 - 0.07, y1 - step * 0.5, z + 0.002))

static func _shelves(k: ModKit, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, count: int, contents: String, column: int, mat: String) -> void:
	var step := (y1 - y0) / (count + 1)
	var kinds := contents.split("+")
	for i in count + 1:
		var y := y0 + i * step
		var kind := kinds[(i + column) % kinds.size()]
		if i == 0:
			k.goods(kind, x0 + 0.01, x1 - 0.01, y, (z0 + z1) * 0.5, z1 - z0, step - 0.03)
			continue
		if k.condition == "damaged" and i == count and column == 0:
			# A shelf that has come off one of its pins: its stock is on the one below.
			var tilt := rad_to_deg(atan2(step * 0.6, x1 - x0))
			k.box(mat, Vector3((x0 + x1) * 0.5, y - step * 0.3, (z0 + z1) * 0.5), Vector3((x1 - x0) * 0.97, 0.016, z1 - z0), 0.0, Vector3(0, 0, -tilt))
			continue
		k.span(mat, Vector3(x0, y - 0.016, z0), Vector3(x1, y, z1))
		k.goods(kind, x0 + 0.01, x1 - 0.01, y, (z0 + z1) * 0.5, z1 - z0, step - 0.03)
