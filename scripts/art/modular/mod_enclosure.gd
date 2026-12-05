@tool
class_name ModEnclosure
extends RefCounted
## Electrical and electronic enclosures: server racks, switch panels, control and
## cooling cabinets, junction boxes. A shell whose face is a stack of modules, with an
## optional door over them and fittings on top. Parameters in docs/modular_props.md.

static func build(k: ModKit) -> void:
	var w := k.f("w", 0.6)
	var h := k.f("h", 2.0)
	var d := k.f("d", 0.8)
	var wall := k.f("wall", 0.0) > 0.0
	var mat := k.s("mat", "metal_black")
	var door := k.s("door", "none")
	var zc := d * 0.5 if wall else 0.0
	var z0 := zc - d * 0.5
	var zf := zc + d * 0.5
	var base := 0.0 if wall else k.feet(k.s("base", "plinth"), w, d, "steel_dark")
	var t := 0.026
	# Modules sit behind the door, or just proud of the shell without one.
	var face := zf - (0.055 if door != "none" else 0.02)

	for x in [-1.0, 1.0]:
		k.span(mat, Vector3(minf(x * w * 0.5, x * (w * 0.5 - t)), base, z0), Vector3(maxf(x * w * 0.5, x * (w * 0.5 - t)), h, zf - (0.024 if door != "none" else 0.0)), 0.006)
		k.weather(Vector3(x * w * 0.5, (base + h) * 0.5, zc - 0.012), Vector3(x, 0, 0), Vector2(d * 0.4, (h - base) * 0.45))
		for i in 5:
			k.box("steel_dark", Vector3(x * (w * 0.5 + 0.001), base + 0.14 + i * 0.03, zc - 0.012), Vector3(0.002, 0.011, d * 0.5))
	k.span(mat, Vector3(-w * 0.5 + t, h - t, z0), Vector3(w * 0.5 - t, h, face + 0.004))
	k.span(mat, Vector3(-w * 0.5 + t, base, z0), Vector3(w * 0.5 - t, base + t, face + 0.004))
	k.span("steel_dark", Vector3(-w * 0.5 + t, base + t, z0 + 0.002), Vector3(w * 0.5 - t, h - t, face - 0.07))

	var state := Vector2.ZERO
	if door != "none":
		state = k.door_state(0)
	var missing := k.condition == "damaged" and door != "none" and k.f("door_lost", 0.0) > 0.0
	if door in ["none", "glass", "mesh"] or state.x > 0.0 or missing:
		_modules(k, -w * 0.5 + t + 0.004, w * 0.5 - t - 0.004, base + t + 0.004, h - t - 0.004, face)
	if door != "none" and not missing:
		k.door(-w * 0.5 + 0.003, w * 0.5 - 0.003, base + 0.004, h - 0.004, zf, -1.0, state, door, k.s("door_mat", mat), k.s("handle", "lever"), k.s("mark", "none"), 0.2)
	if door == "none":
		k.weather(Vector3(0, base + (h - base) * 0.3, face + 0.014), Vector3.BACK, Vector2(w * 0.42, (h - base) * 0.26))
	if door == "none" and k.s("mark", "none") != "none":
		k.mark(k.s("mark", "none"), Vector3(w * 0.26, base + (h - base) * 0.16, face + 0.012), minf(w * 0.26, 0.16))

	match k.s("fitting", "none"):
		"conduit":
			# Rises out of the top and turns back into the wall behind.
			var z := zc - d * 0.1
			for i in 2:
				var x := -w * 0.2 + i * w * 0.4
				var y := h + 0.09 + i * 0.05
				k.mk.tube("steel_dark", Vector3(x, h, z), Vector3(x, y, z), 0.016, 0.016, 6)
				k.mk.tube("steel_dark", Vector3(x, y, z), Vector3(x, y + 0.03, z0 + 0.018), 0.016, 0.016, 6)
				k.mk.cyl("steel", Vector3(x, h + 0.012, z), 0.025, 0.022, 8)
		"fan":
			var r := minf(w, d) * 0.34
			k.mk.cyl("steel_dark", Vector3(0, h + 0.035, zc), r, 0.068, 14)
			k.mk.cyl(mat, Vector3(0, h + 0.075, zc), r * 0.24, 0.016, 10)
			for i in 5:
				k.box("steel", Vector3(0, h + 0.0715 + i * 0.0004, zc), Vector3(r * 1.75, 0.003, r * 0.2), 0.0, Vector3(0, i * 36.0, 0))
		"duct":
			k.span("metal_galv", Vector3(-w * 0.32, h + 0.002, zc - d * 0.3), Vector3(w * 0.32, h + 0.28, zc + d * 0.2), 0.012)
			for y in [0.06, 0.22]:
				k.span("steel", Vector3(-w * 0.335, h + y, zc - d * 0.315), Vector3(w * 0.335, h + y + 0.016, zc + d * 0.215))
		"antenna":
			for x in [-1.0, 1.0]:
				k.mk.tube("steel_dark", Vector3(x * w * 0.34, h, zc), Vector3(x * w * 0.4, h + 0.4, zc), 0.009, 0.005, 6)
		"cables":
			for i in 4:
				var x := -w * 0.3 + i * w * 0.2
				k.mk.tube("rubber" if i % 3 else "plastic_blue", Vector3(x, h, zc - d * 0.25), Vector3(x + 0.04, h + 0.18, zc - d * 0.3), 0.012, 0.012, 6)
				k.mk.tube("rubber" if i % 3 else "plastic_blue", Vector3(x + 0.04, h + 0.18, zc - d * 0.3), Vector3(x + 0.06, h + 0.2, z0 + 0.012), 0.012, 0.012, 6)
	if k.condition in ["damaged", "abandoned"] and k.s("fitting", "none") != "fan":
		# Pulled wiring hanging out of the bottom.
		for i in 3:
			var x := -w * 0.2 + i * w * 0.18
			var y := base + (h - base) * 0.24
			k.mk.tube("rubber" if i != 1 else "plastic_red", Vector3(x, y, face), Vector3(x + 0.03, maxf(y - 0.12, 0.008), zf + 0.07), 0.007, 0.007, 5)
			k.mk.tube("rubber" if i != 1 else "plastic_red", Vector3(x + 0.03, maxf(y - 0.12, 0.008), zf + 0.07), Vector3(x + 0.09, maxf(y - 0.3, 0.008), zf + 0.1), 0.007, 0.007, 5)
	k.col(Vector3(0, h * 0.5, zc), Vector3(w, h, d))
	k.ground_dressing(w, d)

## The face, bottom to top. "stack" is a list of "module:weight".
static func _modules(k: ModKit, x0: float, x1: float, y0: float, y1: float, z: float) -> void:
	var rows := k.s("stack", "blank:1").split(",")
	var total := 0.0
	for r in rows:
		total += maxf(r.get_slice(":", 1).to_float(), 0.1)
	var y := y0
	var index := 0
	for r in rows:
		var mh := (y1 - y0) * maxf(r.get_slice(":", 1).to_float(), 0.1) / total
		# On a damaged unit the top plate has torn loose and hangs forward off its lower edge.
		var torn := k.condition == "damaged" and index == rows.size() - 1 and index > 0
		if torn:
			k.mk.push_at(Vector3(0, y, z))
			k.mk.push_at(Vector3.ZERO, Vector3(24, 0, 0))
			k.mk.push_at(Vector3(0, -y, -z))
		_module(k, r.get_slice(":", 0), x0, x1, y + 0.004, y + mh - 0.004, z, index)
		if torn:
			for i in 3:
				k.mk.pop()
		y += mh
		index += 1

static func _module(k: ModKit, kind: String, x0: float, x1: float, y0: float, y1: float, z: float, index: int) -> void:
	var w := x1 - x0
	var h := y1 - y0
	var c := Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, z)
	var plate := k.s("face_mat", "metal_grey")
	var dead := k.condition in ["damaged", "abandoned"]
	if kind == "gap":
		return
	if kind == "units":
		# A column of 1U-4U chassis; some have been pulled.
		var y := y0
		while y < y1 - 0.04:
			var uh := minf(0.044 * (1 + k.rng.randi() % 3), y1 - y)
			var gone := k.rng.randf() > k.stock() + 0.06
			var loose := dead and k.rng.randf() < 0.18
			if not gone:
				var at := Vector3(c.x, y + uh * 0.5, z + (0.07 if loose else 0.0))
				k.box("steel_dark" if k.rng.randf() < 0.65 else "metal_grey", at + Vector3(0, 0, -0.03), Vector3(w, uh - 0.006, 0.075), 0.0, Vector3(7, 0, 0) if loose else Vector3.ZERO)
				for i in 4:
					k.box("polymer", at + Vector3(-w * 0.36 + i * w * 0.1, 0, 0.009), Vector3(w * 0.08, maxf(uh * 0.55, 0.016), 0.004))
				if not dead and k.rng.randf() < 0.75:
					var led := "light_green"
					if k.condition == "contaminated" or k.rng.randf() < 0.12:
						led = "light_amber"
					k.box(led, at + Vector3(w * 0.38, 0, 0.01), Vector3(0.012, 0.008, 0.004))
			y += uh
		return
	k.box(plate, c + Vector3(0, 0, -0.01), Vector3(w, h, 0.02), 0.004)
	var front := z + 0.001
	match kind:
		"vent":
			var n := maxi(int(h / 0.034), 2)
			for i in n:
				k.box("steel_dark", Vector3(c.x, y0 + h * (i + 0.5) / n, front), Vector3(w * 0.82, h / n * 0.42, 0.006))
		"switches", "breakers":
			var cw := 0.12 if kind == "switches" else 0.075
			var nx := maxi(int(w * 0.86 / cw), 1)
			var ny := maxi(int(h * 0.86 / 0.15), 1)
			for j in ny:
				for i in nx:
					var at := Vector3(x0 + w * 0.07 + w * 0.86 * (i + 0.5) / nx, y0 + h * 0.07 + h * 0.86 * (j + 0.5) / ny, front + 0.004)
					if k.rng.randf() > k.stock() + 0.1:
						k.box("steel_dark", at, Vector3(0.026, 0.05, 0.004))
						continue
					if kind == "breakers":
						k.box("polymer", at, Vector3(0.048, 0.085, 0.012))
						k.box("plastic_white" if k.rng.randf() < 0.8 else "plastic_red", at + Vector3(0, 0.012 if k.rng.randf() < 0.7 else -0.012, 0.012), Vector3(0.018, 0.022, 0.012))
					else:
						k.mk.cyl("steel_dark", at, 0.026, 0.01, 6, Vector3.BACK)
						k.mk.tube("chrome", at, at + Vector3(0, 0.022 if (i + j) % 3 else -0.022, 0.026), 0.008, 0.008, 4)
						if j == ny - 1:
							var lamp := "screen_off" if dead else ("light_red" if k.rng.randf() < 0.2 else "light_green")
							k.box(lamp, at + Vector3(0, 0.045, 0), Vector3(0.016, 0.016, 0.006))
		"gauges":
			var n := maxi(int(w / 0.17), 1)
			var r := minf(minf(w / n, h) * 0.38, 0.075)
			for i in n:
				var at := Vector3(x0 + w * (i + 0.5) / n, c.y, front + 0.01)
				k.mk.cyl("steel", at, r, 0.022, 12, Vector3.BACK)
				k.mk.cyl("paper", at + Vector3(0, 0, 0.0135), r * 0.8, 0.003, 12, Vector3.BACK)
				var a := deg_to_rad(k.rng.randf_range(35.0, 145.0) if not dead else 180.0)
				k.mk.tube("paint_red", at + Vector3(0, 0, 0.018), at + Vector3(cos(a) * r * 0.66, sin(a) * r * 0.66, 0.018), 0.003, 0.002, 4)
		"screen":
			var sw := minf(w * 0.84, h * 1.7)
			var sh := h * 0.8
			k.box("polymer", Vector3(c.x, c.y, front + 0.008), Vector3(sw, sh, 0.016), 0.006)
			k.box("screen_off" if dead else "screen", Vector3(c.x, c.y, front + 0.0185), Vector3(sw - 0.04, sh - 0.04, 0.003))
			if not dead:
				for i in 4:
					k.box("screen_off", Vector3(c.x - sw * 0.14, c.y + sh * 0.24 - i * sh * 0.15, front + 0.0215), Vector3(sw * (0.4 - (i % 3) * 0.08), sh * 0.035, 0.002))
		"keypad":
			k.handle("keypad", Vector3(c.x - w * 0.2, c.y, front))
			k.box("steel_dark", Vector3(c.x + w * 0.2, c.y, front + 0.006), Vector3(minf(w * 0.3, 0.12), 0.012, 0.012))
			k.box("light_red" if k.condition != "clean" else "light_green", Vector3(c.x + w * 0.2, c.y + 0.035, front + 0.003), Vector3(0.016, 0.016, 0.006))
		"keyboard":
			k.box("polymer", Vector3(c.x, y0 + h * 0.4, front + 0.09), Vector3(w * 0.82, 0.03, 0.18), 0.008, Vector3(12, 0, 0))
			for i in 4:
				k.box("plastic_grey", Vector3(c.x, y0 + h * 0.4 + 0.031 - i * 0.0075, front + 0.045 + i * 0.037), Vector3(w * 0.74, 0.008, 0.026), 0.0, Vector3(12, 0, 0))
		"patch":
			var ny := maxi(int(h / 0.07), 1)
			var nx := maxi(int(w * 0.85 / 0.04), 4)
			for j in ny:
				var py := y0 + h * (j + 0.5) / ny
				for i in nx:
					k.box("polymer", Vector3(x0 + w * 0.075 + w * 0.85 * (i + 0.5) / nx, py, front + 0.002), Vector3(0.022, 0.02, 0.006))
			var cables := ["plastic_blue", "plastic_yellow", "rubber", "plastic_red"]
			for i in 7:
				var a := Vector3(x0 + w * k.rng.randf_range(0.1, 0.9), y0 + h * k.rng.randf_range(0.5, 0.9), front + 0.006)
				var b := Vector3(x0 + w * k.rng.randf_range(0.1, 0.9), y0 + h * k.rng.randf_range(0.1, 0.5), front + 0.006)
				var mid := (a + b) * 0.5 + Vector3(0, -0.03, 0.022)
				k.mk.tube(cables[i % 4], a, mid, 0.006, 0.006, 4, false)
				k.mk.tube(cables[i % 4], mid, b, 0.006, 0.006, 4, false)
		"fan":
			var r := minf(w, h) * 0.42
			k.mk.cyl("steel_dark", Vector3(c.x, c.y, front + 0.004), r, 0.012, 16, Vector3.BACK)
			for i in 6:
				k.box("metal_galv", Vector3(c.x, c.y, front + 0.012 + i * 0.0004), Vector3(r * 1.7, r * 0.16, 0.003), 0.0, Vector3(0, 0, i * 30.0 + 8.0))
			k.mk.cyl("steel", Vector3(c.x, c.y, front + 0.022), r * 0.2, 0.014, 10, Vector3.BACK)
			for i in 5:
				k.box("steel_dark", Vector3(c.x, c.y - r + r * 0.5 * i, front + 0.034), Vector3(r * 2.1, 0.008, 0.008))
		"hazard":
			k.box("warning_yellow", Vector3(c.x, c.y, front + 0.002), Vector3(w, h * 0.7, 0.004))
			var n := int(w / 0.09)
			for i in n:
				k.box("warning_stripe", Vector3(x0 + w * (i + 0.5) / n, c.y, front + 0.0062), Vector3(0.028, h * 0.62, 0.002), 0.0, Vector3(0, 0, -28))
		_:
			for x in [x0 + 0.025, x1 - 0.025]:
				for py in [y0 + minf(0.025, h * 0.3), y1 - minf(0.025, h * 0.3)]:
					k.mk.cyl("steel", Vector3(x, py, front + 0.003), 0.008, 0.006, 6, Vector3.BACK)
			if index % 2 == 0 and h > 0.1:
				k.mark("label", Vector3(c.x, c.y, front), minf(w * 0.3, 0.14))
