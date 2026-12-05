@tool
class_name ModChamber
extends RefCounted
## Containment and processing equipment: fume hoods, door-fronted appliances
## (incubator, autoclave, test chamber), specimen pods, walk-in isolation cells and
## waste processors. Parameters in docs/modular_props.md.

static func build(k: ModKit) -> void:
	match k.s("type", "appliance"):
		"hood": _hood(k)
		"appliance": _appliance(k)
		"pod": _pod(k)
		"cell": _cell(k)
		"waste": _waste(k)
		var other: push_error("ModChamber: unknown type %s" % other)

static func _hood(k: ModKit) -> void:
	var w := k.f("w", 1.5)
	var h := k.f("h", 2.35)
	var d := k.f("d", 0.85)
	var mat := k.s("mat", "metal_white")
	var bench := 0.9
	var top := h - 0.4
	var zf := d * 0.5
	# base cupboard
	k.span("steel_dark", Vector3(-w * 0.5 + 0.02, 0, -d * 0.5 + 0.02), Vector3(w * 0.5 - 0.02, 0.08, zf - 0.08))
	for x in [-1.0, 0.0, 1.0]:
		k.box(mat, Vector3(x * (w * 0.5 - 0.012), (0.08 + bench - 0.04) * 0.5, -0.025), Vector3(0.024, bench - 0.12, d - 0.07))
	k.span(mat, Vector3(-w * 0.5 + 0.025, 0.08, -d * 0.5 + 0.01), Vector3(w * 0.5 - 0.025, bench - 0.04, -d * 0.5 + 0.025))
	for i in 2:
		var x0 := -w * 0.5 + 0.004 + i * (w * 0.5 - 0.003)
		var state := k.door_state(i)
		if state.x > 0.0:
			k.goods("bottles" if i == 0 else "drums", x0 + 0.04, x0 + w * 0.5 - 0.05, 0.081, 0.0, d - 0.2, bench - 0.2)
		k.door(x0, x0 + w * 0.5 - 0.006, 0.085, bench - 0.045, zf - 0.04, -1.0 if i == 0 else 1.0, state, "vent", mat, "bar", "hazard" if i == 0 else "none", 0.14)
	k.span("plastic_grey", Vector3(-w * 0.5, bench - 0.038, -d * 0.5), Vector3(w * 0.5, bench, zf), 0.008)
	# work chamber
	for x in [-1.0, 1.0]:
		k.span(mat, Vector3(minf(x * w * 0.5, x * (w * 0.5 - 0.09)), bench + 0.002, -d * 0.5), Vector3(maxf(x * w * 0.5, x * (w * 0.5 - 0.09)), top, zf - 0.03), 0.01)
		k.weather(Vector3(x * w * 0.5, (bench + top) * 0.5, -0.015), Vector3(x, 0, 0), Vector2(d * 0.4, (top - bench) * 0.44))
		k.handle("knob", Vector3(x * (w * 0.5 - 0.045), bench + 0.14, zf - 0.03))
	k.span("steel", Vector3(-w * 0.5 + 0.092, bench + 0.002, -d * 0.5), Vector3(w * 0.5 - 0.092, top - 0.002, -d * 0.5 + 0.02))
	for i in 3:
		k.box("steel_dark", Vector3(0, bench + 0.16 + i * 0.3, -d * 0.5 + 0.022), Vector3(w - 0.4, 0.016, 0.004))
	k.goods("bottles", -w * 0.5 + 0.14, w * 0.12, bench + 0.001, -0.1, 0.24, 0.32)
	k.goods("jars", w * 0.14, w * 0.5 - 0.14, bench + 0.001, -0.08, 0.24, 0.32)
	if k.condition == "contaminated":
		for i in 10:
			var r := k.rng.randf_range(0.03, 0.08)
			k.mk.sphere("growth" if i % 3 else "bio_glow", Vector3(k.rng.randf_range(-0.4, 0.4), bench + r * 0.5, k.rng.randf_range(-0.2, 0.15)), Vector3(r, r * 0.6, r), 0)
	# sash: lowered, raised when opened, gone when damaged
	var sill := top - 0.24 if k.open or k.condition == "abandoned" else bench + 0.2
	if k.condition == "damaged":
		for i in 4:
			k.mk.poly("glass_dirty", [Vector3(-w * 0.4 + i * w * 0.22, top - 0.001, zf - 0.07), Vector3(-w * 0.28 + i * w * 0.22, top - 0.001, zf - 0.07), Vector3(-w * 0.36 + i * w * 0.22, top - 0.12 - (i % 3) * 0.08, zf - 0.07)], Vector3.BACK)
	else:
		k.span("glass" if k.condition == "clean" else "glass_dirty", Vector3(-w * 0.5 + 0.092, sill, zf - 0.075), Vector3(w * 0.5 - 0.092, top - 0.002, zf - 0.068))
		k.span("steel", Vector3(-w * 0.5 + 0.092, sill - 0.036, zf - 0.085), Vector3(w * 0.5 - 0.092, sill - 0.002, zf - 0.058), 0.006)
	# canopy and extract duct
	k.span(mat, Vector3(-w * 0.5, top + 0.002, -d * 0.5), Vector3(w * 0.5, h - 0.14, zf), 0.014)
	k.mark("status", Vector3(w * 0.26, top + 0.13, zf), 0.26)
	k.mark("label", Vector3(-w * 0.24, top + 0.13, zf), 0.2)
	k.mk.cyl("metal_galv", Vector3(0, h - 0.07, -0.08), 0.16, 0.14, 12)
	k.mk.cyl("steel", Vector3(0, h - 0.016, -0.08), 0.175, 0.03, 12)
	k.weather(Vector3(0, top + 0.13, zf), Vector3.BACK, Vector2(w * 0.45, 0.11))
	k.col(Vector3(0, bench * 0.5, 0), Vector3(w, bench, d))
	k.col(Vector3(0, (bench + h) * 0.5, -0.04), Vector3(w, h - bench, d - 0.08))
	k.ground_dressing(w, d)

## A cabinet-like machine with one door (square or round) and a control strip.
static func _appliance(k: ModKit) -> void:
	var w := k.f("w", 0.75)
	var h := k.f("h", 1.7)
	var d := k.f("d", 0.7)
	var mat := k.s("mat", "metal_white")
	var door := k.s("door", "glass")
	var stand := k.f("stand", 0.1)
	var strip := k.f("strip", 0.26)
	var zf := d * 0.5 - 0.03
	if stand > 0.2:
		for x in [-1.0, 1.0]:
			for z in [-1.0, 1.0]:
				k.box("steel_dark", Vector3(x * (w * 0.5 - 0.05), stand * 0.5, z * (d * 0.5 - 0.08)), Vector3(0.05, stand, 0.05), 0.008)
		k.span("steel_dark", Vector3(-w * 0.5 + 0.08, stand * 0.35, -d * 0.5 + 0.1), Vector3(w * 0.5 - 0.08, stand * 0.35 + 0.02, d * 0.5 - 0.1))
	else:
		k.span("steel_dark", Vector3(-w * 0.5 + 0.03, 0, -d * 0.5 + 0.03), Vector3(w * 0.5 - 0.03, stand, zf - 0.04))
	var side := 0.07
	var y0 := stand + side
	var y1 := h - strip
	for x in [-1.0, 1.0]:
		k.span(mat, Vector3(minf(x * w * 0.5, x * (w * 0.5 - side)), stand, -d * 0.5), Vector3(maxf(x * w * 0.5, x * (w * 0.5 - side)), y1, zf - 0.024), 0.014)
		k.weather(Vector3(x * w * 0.5, (stand + y1) * 0.5, -0.027), Vector3(x, 0, 0), Vector2(d * 0.38, (y1 - stand) * 0.42))
	k.span(mat, Vector3(-w * 0.5 + side, stand, -d * 0.5), Vector3(w * 0.5 - side, y0, zf - 0.024))
	k.span(mat, Vector3(-w * 0.5, y1 + 0.002, -d * 0.5), Vector3(w * 0.5, h, zf), 0.018)
	k.span("steel", Vector3(-w * 0.5 + side + 0.002, y0 + 0.002, -d * 0.5 + 0.02), Vector3(w * 0.5 - side - 0.002, y1 - 0.002, -d * 0.5 + 0.04))
	# controls
	var cy := h - strip * 0.5
	k.mark("status", Vector3(-w * 0.2, cy, zf), minf(w * 0.4, 0.3))
	for i in 3:
		k.mk.cyl("steel_dark", Vector3(w * (0.12 + i * 0.12), cy, zf + 0.012), minf(0.028, w * 0.04), 0.024, 10, Vector3.BACK)
	k.weather(Vector3(0, cy, zf + 0.001), Vector3.BACK, Vector2(w * 0.45, strip * 0.42))
	var state := k.door_state(0)
	if stand < w * 0.18:
		state.y = 0.0
	var lost := k.condition == "damaged" and k.f("door_lost", 0.0) > 0.0
	if door != "solid" and door != "round" or state.x > 0.0 or lost:
		var shelves := int(k.f("shelves", 3))
		var step := (y1 - y0) / (shelves + 1)
		var kinds := k.s("contents", "jars").split("+")
		for i in shelves + 1:
			var y := y0 + i * step
			if i > 0:
				k.span("chrome", Vector3(-w * 0.5 + side + 0.004, y - 0.012, -d * 0.5 + 0.05), Vector3(w * 0.5 - side - 0.004, y, zf - 0.06))
			k.goods(kinds[i % kinds.size()], -w * 0.5 + side + 0.02, w * 0.5 - side - 0.02, y + 0.001, -0.03, d - 0.18, step - 0.03)
	if lost:
		pass
	elif door == "round":
		_round_door(k, w, y0, y1, zf, state)
	else:
		k.door(-w * 0.5 + 0.004, w * 0.5 - 0.004, stand + 0.006, y1 - 0.004, d * 0.5, -1.0, state, door, mat, "lever", k.s("mark", "none"), 0.16)
	if door == "round":
		# the fixed face the pressure door closes against
		k.span("steel", Vector3(-w * 0.5 + side, y0, zf - 0.05), Vector3(-w * 0.5 + side + 0.03, y1, zf - 0.024))
		k.span("steel", Vector3(w * 0.5 - side - 0.03, y0, zf - 0.05), Vector3(w * 0.5 - side, y1, zf - 0.024))
	if k.f("exhaust", 0.0) > 0.0:
		k.mk.tube("metal_galv", Vector3(w * 0.28, h, -d * 0.2), Vector3(w * 0.28, h + 0.22, -d * 0.2), 0.045, 0.045, 10)
	k.col(Vector3(0, h * 0.5, -0.01), Vector3(w, h, d - 0.02))
	k.ground_dressing(w, d)

static func _round_door(k: ModKit, w: float, y0: float, y1: float, z: float, state: Vector2) -> void:
	var r := minf(w * 0.5 - 0.06, (y1 - y0) * 0.5 - 0.01)
	var c := Vector3(0, (y0 + y1) * 0.5, z)
	k.mk.push_at(Vector3(-r, c.y, z), Vector3(0, -state.x, -state.y))
	var m := Vector3(r, 0, 0)
	k.mk.cyl("steel", m, r, 0.045, 20, Vector3.BACK)
	k.mk.cyl("steel_dark", m + Vector3(0, 0, 0.028), r * 0.78, 0.014, 20, Vector3.BACK)
	k.mk.cyl("steel", m + Vector3(0, 0, 0.04), r * 0.68, 0.012, 20, Vector3.BACK)
	for i in 3:
		k.box("chrome", m + Vector3(0, 0, 0.062 + i * 0.001), Vector3(r * 1.05, 0.022, 0.014), 0.004, Vector3(0, 0, i * 60.0 + 20.0))
	k.mk.cyl("polymer", m + Vector3(0, 0, 0.072), 0.045, 0.024, 10, Vector3.BACK)
	for i in 8:
		var a := TAU * i / 8.0
		k.mk.cyl("steel_dark", m + Vector3(cos(a) * r * 0.89, sin(a) * r * 0.89, 0.03), 0.016, 0.016, 6, Vector3.BACK)
	k.blotch("rust" if k.condition != "clean" else "steel", m + Vector3(r * 0.2, -r * 0.45, 0.047), Vector3.BACK, r * 0.14)
	k.mk.pop()

## A specimen tank: pedestal, glass column, cap and feed pipes.
static func _pod(k: ModKit) -> void:
	var w := k.f("w", 1.0)
	var h := k.f("h", 2.4)
	var mat := k.s("mat", "metal_grey")
	var r := w * 0.5
	var base := 0.42
	var top := h - 0.34
	var broken := k.condition == "damaged"
	var drained := broken or k.condition == "abandoned"
	k.mk.cyl("steel_dark", Vector3(0, 0.05, 0), r, 0.1, 16)
	k.mk.cyl(mat, Vector3(0, (0.1 + base) * 0.5, 0), r * 0.9, base - 0.1, 16)
	k.mk.cyl("steel", Vector3(0, base + 0.03, 0), r * 0.84, 0.06, 16)
	k.mark("status", Vector3(0, base * 0.58, r * 0.9), r * 0.7)
	k.mk.cyl(mat, Vector3(0, top + 0.13, 0), r * 0.9, 0.26, 16)
	k.mk.cyl("steel_dark", Vector3(0, h - 0.04, 0), r * 0.55, 0.08, 12)
	var gr := r * 0.74
	var sides := 14
	for i in sides:
		var a := TAU * i / sides
		var b := TAU * (i + 1) / sides
		var p := Vector3(cos(a) * gr, 0, sin(a) * gr)
		var q := Vector3(cos(b) * gr, 0, sin(b) * gr)
		var high := top - 0.002
		if broken and sin(a + 0.2) > 0.25:
			# the front is smashed in: jagged stumps at the foot
			high = base + 0.12 + k.rng.randf() * 0.28
		k.mk.quad("glass_dirty" if k.condition != "clean" else "glass", p + Vector3(0, base + 0.062, 0), q + Vector3(0, base + 0.062, 0), q + Vector3(0, high, 0), p + Vector3(0, high, 0), p + q)
	for i in 4:
		var a := TAU * (i + 0.5) / 4.0 + PI * 0.25
		if sin(a) < 0.5:
			k.box("steel", Vector3(cos(a) * (gr + 0.02), (base + top) * 0.5 + 0.03, sin(a) * (gr + 0.02)), Vector3(0.036, top - base - 0.064, 0.036), 0.006)
	var fill := 0.12 if drained else (top - base) * 0.82
	k.mk.cyl("bio_glow" if not drained else "puddle", Vector3(0, base + 0.062 + fill * (0.04 if not drained else 0.1), 0), gr * 0.92, fill * (0.08 if not drained else 0.2), 14)
	if not drained:
		# the specimen, hanging in the tank, and the bubbles around it
		var mid := base + (top - base) * 0.48
		k.mk.sphere("sinew", Vector3(0, mid, 0), Vector3(0.13, 0.28, 0.12), 1)
		k.mk.sphere("sinew", Vector3(0.02, mid + 0.34, 0.02), Vector3(0.09, 0.11, 0.09), 1)
		for x in [-1.0, 1.0]:
			k.mk.tube("sinew", Vector3(x * 0.1, mid + 0.14, 0), Vector3(x * 0.19, mid - 0.2, 0.05), 0.035, 0.018, 6)
			k.mk.tube("sinew", Vector3(x * 0.07, mid - 0.2, 0), Vector3(x * 0.1, mid - 0.55, -0.04), 0.045, 0.02, 6)
		k.mk.tube("rubber", Vector3(0.02, mid + 0.4, 0), Vector3(0.06, top, 0), 0.014, 0.014, 6)
		for i in 12:
			k.mk.sphere("bio_glow", Vector3(k.rng.randf_range(-0.22, 0.22), base + 0.2 + k.rng.randf() * (top - base - 0.3), k.rng.randf_range(-0.18, 0.18)), Vector3.ONE * 0.012, 0)
	else:
		k.mk.tube("rubber", Vector3(0.06, top, 0), Vector3(0.12, top - 0.7, 0.06), 0.014, 0.014, 6)
	if broken:
		for i in 7:
			k.box("glass_dirty", Vector3(k.rng.randf_range(-r, r) * 0.9, 0.006 + i * 0.001, r + k.rng.randf_range(0.02, 0.4)), Vector3(k.rng.randf_range(0.05, 0.16), 0.006, k.rng.randf_range(0.03, 0.1)), 0.0, Vector3(0, k.rng.randf_range(0, 180), 0))
	for x in [-1.0, 1.0]:
		k.mk.tube("metal_galv", Vector3(x * r * 0.5, h - 0.34 + 0.2, -r * 0.7), Vector3(x * r * 0.82, h - 0.24, -r * 0.6), 0.035, 0.035, 8)
		k.mk.tube("metal_galv", Vector3(x * r * 0.82, h - 0.24, -r * 0.6), Vector3(x * r * 0.82, 0.1, -r * 0.6), 0.035, 0.035, 8)
	k.weather(Vector3(0, top + 0.13, r * 0.9), Vector3.BACK, Vector2(r * 0.3, 0.11))
	k.col(Vector3(0, h * 0.5, 0), Vector3(w * 0.82, h, w * 0.82))
	k.ground_dressing(w, w)

## A walk-in isolation cell: framed glass walls, a door in front, an air unit on the roof.
static func _cell(k: ModKit) -> void:
	var w := k.f("w", 2.4)
	var h := k.f("h", 2.7)
	var d := k.f("d", 2.2)
	var mat := k.s("mat", "metal_white")
	var wall := h - 0.36
	var hx := w * 0.5
	var hz := d * 0.5
	var glass := "glass" if k.condition == "clean" else "glass_dirty"
	var door_w := 1.0
	k.span("steel", Vector3(-hx, 0, -hz), Vector3(hx, 0.03, hz), 0.008)
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			k.box(mat, Vector3(x * (hx - 0.04), (0.032 + wall) * 0.5, z * (hz - 0.04)), Vector3(0.08, wall - 0.032, 0.08), 0.01)
	k.span(mat, Vector3(-hx, wall + 0.002, -hz), Vector3(hx, wall + 0.14, hz), 0.016)
	k.col(Vector3(0, wall + 0.07, 0), Vector3(w, 0.14, d))
	# side and back walls: a solid skirt with glazing above
	var walls := [[Vector3(-hx + 0.03, 0, 0), Vector3(0.04, 0, d - 0.16)], [Vector3(hx - 0.03, 0, 0), Vector3(0.04, 0, d - 0.16)], [Vector3(0, 0, -hz + 0.03), Vector3(w - 0.16, 0, 0.04)]]
	var seg := (w - door_w) * 0.5
	for x in [-1.0, 1.0]:
		walls.append([Vector3(x * (door_w * 0.5 + seg * 0.5 - 0.02), 0, hz - 0.03), Vector3(seg - 0.1, 0, 0.04)])
	var i := 0
	for run: Array in walls:
		var c: Vector3 = run[0]
		var s: Vector3 = run[1]
		k.box(mat, c + Vector3(0, 0.47, 0), s + Vector3(0, 0.87, 0), 0.006)
		var gone := k.condition == "damaged" and i == 3
		if not gone:
			k.box(glass, c + Vector3(0, (0.92 + wall) * 0.5, 0), s * Vector3(1, 1, 1) * Vector3(1.0 if s.x > 0.1 else 0.15, 1, 1.0 if s.z > 0.1 else 0.15) + Vector3(0, wall - 0.93, 0))
		k.col(c + Vector3(0, wall * 0.5 if not gone else 0.47, 0), s + Vector3(0, wall if not gone else 0.9, 0))
		if i >= 3:
			k.box("warning_stripe", c + Vector3(0, 0.78, 0.022), Vector3(s.x, 0.08, 0.003))
			k.weather(c + Vector3(0, 0.45, 0.021), Vector3.BACK, Vector2(s.x * 0.45, 0.4))
		i += 1
	for x in [-1.0, 1.0]:
		k.box(mat, Vector3(x * (door_w * 0.5 + 0.03), (0.032 + wall) * 0.5, hz - 0.03), Vector3(0.06, wall - 0.032, 0.062), 0.008)
		k.weather(Vector3(x * (hx - 0.01), 0.5, 0), Vector3(x, 0, 0), Vector2(d * 0.4, 0.4))
	var state := Vector2(k.door_state(0).x, 0.0)
	k.door(-door_w * 0.5, door_w * 0.5, 0.04, wall - 0.004, hz - 0.012, -1.0, state, "glass", mat, "lever", "bio", 0.2)
	if state.x < 20.0:
		k.col(Vector3(0, wall * 0.5, hz - 0.03), Vector3(door_w, wall, 0.05))
	# inside: a cot, a drip pole and what is left on the floor
	k.span("steel", Vector3(-hx + 0.16, 0.36, -hz + 0.14), Vector3(-hx + 0.9, 0.4, hz - 0.5), 0.006)
	k.span("mattress", Vector3(-hx + 0.18, 0.402, -hz + 0.16), Vector3(-hx + 0.88, 0.5, hz - 0.52), 0.03)
	for x in [-hx + 0.2, -hx + 0.86]:
		for z in [-hz + 0.18, hz - 0.54]:
			k.box("steel_dark", Vector3(x, 0.196, z), Vector3(0.04, 0.328, 0.04))
	k.col(Vector3(-hx + 0.53, 0.25, -0.18), Vector3(0.74, 0.5, d - 0.64))
	k.mk.tube("steel", Vector3(0.1, 0.03, -hz + 0.25), Vector3(0.1, 1.8, -hz + 0.25), 0.012, 0.012, 6)
	k.box("plastic_white", Vector3(0.1, 1.66, -hz + 0.27), Vector3(0.12, 0.2, 0.04), 0.014)
	if k.condition in ["contaminated", "damaged"]:
		for n in 5:
			k.blotch("blood", Vector3(k.rng.randf_range(-0.2, 0.7), 0.031 + n * 0.001, k.rng.randf_range(-0.6, 0.6)), Vector3.UP, k.rng.randf_range(0.08, 0.24))
	# air handling on the roof
	k.span("metal_galv", Vector3(-hx + 0.3, wall + 0.142, -hz + 0.2), Vector3(0.2, h, -hz + 1.0), 0.02)
	k.mk.cyl("steel_dark", Vector3(-0.35, h + 0.005, -hz + 0.6), 0.22, 0.01, 14)
	k.mk.tube("metal_galv", Vector3(0.2, wall + 0.25, -hz + 0.6), Vector3(hx - 0.2, wall + 0.25, -hz + 0.6), 0.09, 0.09, 10)
	k.box("light_red" if k.condition in ["contaminated", "damaged"] else ("screen_off" if k.condition == "abandoned" else "light_green"), Vector3(door_w * 0.5 + 0.2, wall + 0.072, hz + 0.006), Vector3(0.12, 0.06, 0.012))
	k.mark("status", Vector3(door_w * 0.5 + 0.28, 1.35, hz - 0.006), 0.3)
	k.ground_dressing(w, d)

## A biological waste processor: loading hopper, heated drum, discharge and controls.
static func _waste(k: ModKit) -> void:
	var w := k.f("w", 2.0)
	var h := k.f("h", 1.8)
	var d := k.f("d", 1.0)
	var mat := k.s("mat", "metal_olive")
	k.feet("skids", w, d, "steel_dark")
	k.span("steel_dark", Vector3(-w * 0.5, 0.092, -d * 0.45), Vector3(w * 0.5, 0.16, d * 0.45), 0.01)
	var r := d * 0.38
	k.mk.tube(mat, Vector3(-w * 0.46, 0.2 + r, 0), Vector3(w * 0.16, 0.2 + r, 0), r, r, 16)
	for x in [-0.4, -0.16, 0.08]:
		k.mk.cyl("steel", Vector3(w * x, 0.2 + r, 0), r + 0.02, 0.07, 16, Vector3.RIGHT)
	for x in [-0.38, 0.06]:
		k.box("steel_dark", Vector3(w * x, 0.2, 0), Vector3(0.14, 0.14, d * 0.7), 0.01)
	var hy := 0.2 + r * 2.0
	var tipped := 55.0 if k.open or k.condition in ["damaged", "abandoned"] else 0.0
	k.span(mat, Vector3(-w * 0.34, hy - 0.06, -0.24), Vector3(-w * 0.08, h - 0.08, 0.24), 0.03)
	k.mk.push_at(Vector3(-w * 0.21, h - 0.074, -0.26), Vector3(-tipped, 0, 0))
	k.box("warning_yellow", Vector3(0, 0.02, 0.27), Vector3(w * 0.3, 0.04, 0.54), 0.012)
	k.handle("bar", Vector3(0, 0.02, 0.54), false)
	k.mk.pop()
	k.span("metal_grey", Vector3(w * 0.22, 0.162, -d * 0.4), Vector3(w * 0.49, h - 0.32, d * 0.34), 0.024)
	var z := d * 0.34
	k.mark("status", Vector3(w * 0.355, h - 0.55, z), 0.34)
	k.mark("bio", Vector3(w * 0.355, h - 0.9, z), 0.2)
	for i in 3:
		k.mk.cyl("steel", Vector3(w * (0.28 + i * 0.075), 0.55, z + 0.012), 0.04, 0.024, 10, Vector3.BACK)
		k.mk.cyl("paper", Vector3(w * (0.28 + i * 0.075), 0.55, z + 0.026), 0.03, 0.004, 10, Vector3.BACK)
	k.mk.tube("metal_galv", Vector3(w * 0.16, 0.2 + r, -r * 0.4), Vector3(w * 0.28, h - 0.2, -d * 0.2), 0.06, 0.06, 10)
	k.mk.tube("metal_galv", Vector3(w * 0.28, h - 0.2, -d * 0.2), Vector3(w * 0.28, h, -d * 0.2), 0.06, 0.06, 10)
	# discharge chute and bin
	k.box("steel", Vector3(-w * 0.42, 0.2 + r * 0.6, r + 0.05), Vector3(0.18, 0.04, 0.26), 0.006, Vector3(32, 0, 0))
	if k.condition != "damaged":
		k.goods("drums", -w * 0.5, -w * 0.28, 0.161, r + 0.12, 0.24, 0.3)
	k.weather(Vector3(w * 0.355, 0.9, z + 0.001), Vector3.BACK, Vector2(w * 0.12, 0.55))
	k.weather(Vector3(-w * 0.21, hy + 0.14, 0.241), Vector3.BACK, Vector2(w * 0.11, 0.14))
	for x in [-0.28, -0.04]:
		k.weather(Vector3(w * x, 0.2 + r, r + 0.002), Vector3.BACK, Vector2(w * 0.07, r * 0.35))
	k.col(Vector3(-w * 0.15, 0.2 + r * 0.5, 0), Vector3(w * 0.7, 0.4 + r, d * 0.8))
	k.col(Vector3(-w * 0.21, (hy + h) * 0.5, 0), Vector3(w * 0.3, h - hy, 0.52))
	k.col(Vector3(w * 0.355, (h - 0.32) * 0.5, -d * 0.03), Vector3(w * 0.27, h - 0.32, d * 0.74))
	k.ground_dressing(w, d)
