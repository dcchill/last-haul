@tool
class_name ModDisplay
extends RefCounted
## Screens and information points: wall monitors, video walls, kiosks, directory
## boards and operator consoles. Parameters in docs/modular_props.md.

static func build(k: ModKit) -> void:
	match k.s("type", "screen"):
		"screen": _screen(k)
		"kiosk": _kiosk(k)
		"directory": _directory(k)
		"console": _console(k)
		var other: push_error("ModDisplay: unknown type %s" % other)

## One monitor, framed, facing +Z with its face at z. `state` 0 live, 1 off, 2 smashed.
static func panel(k: ModKit, c: Vector3, w: float, h: float, state: int, feed: int) -> void:
	k.box("polymer", c + Vector3(0, 0, -0.022), Vector3(w, h, 0.044), 0.006)
	var iw := w - 0.036
	var ih := h - 0.036
	k.box("screen_off", c + Vector3(0, 0, 0.0015), Vector3(iw, ih, 0.003))
	if state == 0:
		# a dark glass with a lit picture on it: a whole lit pane glares in a dark room
		var z := c.z + 0.0058
		match feed % 4:
			0:
				for i in 5:
					k.box("screen", Vector3(c.x - iw * (0.14 + (i % 3) * 0.05), c.y + ih * (0.3 - i * 0.14), z), Vector3(iw * (0.6 - (i % 3) * 0.14), ih * 0.04, 0.002))
			1:
				# a corridor in perspective
				k.box("screen", Vector3(c.x, c.y, z), Vector3(iw * 0.2, ih * 0.34, 0.002))
				for x in [-1.0, 1.0]:
					k.box("screen", Vector3(c.x + x * iw * 0.26, c.y - ih * 0.24, z), Vector3(iw * 0.34, ih * 0.03, 0.002), 0.0, Vector3(0, 0, x * -24.0))
					k.box("screen", Vector3(c.x + x * iw * 0.26, c.y + ih * 0.24, z), Vector3(iw * 0.34, ih * 0.03, 0.002), 0.0, Vector3(0, 0, x * 24.0))
			2:
				for i in 7:
					var bar := ih * k.rng.randf_range(0.12, 0.62)
					k.box("screen", Vector3(c.x - iw * 0.36 + i * iw * 0.12, c.y - ih * 0.36 + bar * 0.5, z), Vector3(iw * 0.07, bar, 0.002))
			3:
				k.box("light_red", Vector3(c.x, c.y, z), Vector3(iw * 0.62, ih * 0.16, 0.002))
	elif state == 2:
		var at := c + Vector3(k.rng.randf_range(-iw, iw) * 0.2, k.rng.randf_range(-ih, ih) * 0.2, 0.0055)
		for i in 7:
			var a := TAU * i / 7.0 + k.rng.randf() * 0.5
			var to := at + Vector3(cos(a) * iw, sin(a) * ih, 0) * k.rng.randf_range(0.16, 0.3)
			to.x = clampf(to.x, c.x - iw * 0.49, c.x + iw * 0.49)
			to.y = clampf(to.y, c.y - ih * 0.49, c.y + ih * 0.49)
			k.mk.tube("plastic_grey", at + Vector3(0, 0, i * 0.0003), to, 0.0035, 0.001, 3, false)

static func _state(k: ModKit, index: int) -> int:
	var roll := k.rng.randf()
	match k.condition:
		"clean": return 0
		"worn": return 1 if roll < 0.12 else 0
		"damaged": return 2 if index == 0 or roll < 0.45 else 1
		"abandoned": return 1
		"contaminated": return 0 if roll < 0.45 else 1
	return 0

## One screen or a grid of them, on a wall.
static func _screen(k: ModKit) -> void:
	var w := k.f("w", 1.0)
	var h := k.f("h", 0.6)
	var columns := maxi(int(k.f("columns", 1)), 1)
	var rows := maxi(int(k.f("rows", 1)), 1)
	var cw := w / columns
	var ch := h / rows
	k.span("steel_dark", Vector3(-w * 0.32, h * 0.3, 0), Vector3(w * 0.32, h * 0.7, 0.03))
	for j in rows:
		for i in columns:
			var index := j * columns + i
			var state := _state(k, index)
			var c := Vector3(-w * 0.5 + cw * (i + 0.5), ch * (j + 0.5), 0.076)
			if k.condition == "damaged" and index == columns * rows - 1 and columns * rows > 1:
				# one has come off the wall: only its cables are left
				for n in 3:
					k.mk.tube("rubber" if n else "plastic_red", c + Vector3(-0.1 + n * 0.1, ch * 0.2, -0.06), c + Vector3(-0.06 + n * 0.09, -ch * 0.3, 0.0), 0.008, 0.008, 5)
				continue
			if k.condition == "damaged" and columns * rows == 1:
				# tilted on one fixing, never far enough to drop below the frame
				k.mk.push_at(c, Vector3(0, 0, -rad_to_deg(0.05 / cw)))
				panel(k, Vector3.ZERO, cw - 0.07, ch - 0.07, state, index)
				k.mk.pop()
			else:
				panel(k, c, cw - 0.012, ch - 0.012, state, index + int(k.f("feed", 0)))
			if k.condition != "clean" and index % 2 == 0:
				k.blotch("vegetation_dark" if k.condition == "contaminated" else "stain", Vector3(c.x - cw * 0.3, c.y - ch * 0.28, 0.0825), Vector3.BACK, minf(cw, ch) * (0.14 if k.condition != "worn" else 0.07))
	if k.condition == "abandoned":
		k.box("paper", Vector3(w * 0.12, h * 0.42, 0.0885), Vector3(0.16, 0.2, 0.002), 0.0, Vector3(0, 0, 8))
	ModFixture._creep(k, w, h, 0.06)

## A freestanding touch point: foot, column and a tilted screen; `roof` for outdoors.
static func _kiosk(k: ModKit) -> void:
	var w := k.f("w", 0.6)
	var h := k.f("h", 1.4)
	var d := k.f("d", 0.45)
	var mat := k.s("mat", "metal_grey")
	var roof := k.f("roof", 0.0) > 0.0
	var head := h - (0.24 if roof else 0.0)
	k.span("steel_dark", Vector3(-w * 0.42, 0, -d * 0.5), Vector3(w * 0.42, 0.05, d * 0.5), 0.012)
	k.span(mat, Vector3(-w * 0.28, 0.052, -0.09), Vector3(w * 0.28, head - 0.5, 0.07), 0.02)
	k.mark(k.s("mark", "label"), Vector3(0, head * 0.42, 0.07), w * 0.34)
	k.weather(Vector3(0, head * 0.27, 0.071), Vector3.BACK, Vector2(w * 0.25, head * 0.2))
	var lean := -18.0 if k.condition != "damaged" else -42.0
	k.mk.push_at(Vector3(0, head - 0.27, 0.02), Vector3(lean, 0, 9.0 if k.condition == "damaged" else 0.0))
	k.box(mat, Vector3(0, 0, 0), Vector3(w, 0.5, 0.09), 0.02)
	var state := _state(k, 0)
	panel(k, Vector3(0, 0.02, 0.092), w - 0.08, 0.38, state, 0)
	ModFixture.text(k, "paint_white", [k.s("title", "INFO")], Vector3(0, 0.02, 0.099), w * 0.6, 0.1, 0.0 if state == 0 else 1.0)
	k.weather(Vector3(0, -0.21, 0.046), Vector3.BACK, Vector2(w * 0.4, 0.035))
	k.mk.pop()
	if roof:
		for x in [-1.0, 1.0]:
			k.box("steel_dark", Vector3(x * w * 0.42, (0.05 + h - 0.07) * 0.5, -d * 0.3), Vector3(0.045, h - 0.12, 0.045), 0.008)
		k.span(mat, Vector3(-w * 0.6, h - 0.068, -d * 0.55), Vector3(w * 0.6, h, d * 0.55), 0.014)
		k.weather(Vector3(0, h, 0), Vector3.UP, Vector2(w * 0.5, d * 0.45))
	k.col(Vector3(0, head * 0.5, 0), Vector3(w * 0.62, head, 0.22))
	k.ground_dressing(w, d)

## A lettered board, on the wall or on two legs.
static func _directory(k: ModKit) -> void:
	var w := k.f("w", 1.2)
	var h := k.f("h", 1.0)
	var legs := k.f("wall", 1.0) <= 0.0
	var d := k.f("d", 0.06)
	var board_h := k.f("board", h)
	var y0 := h - board_h
	var z := 0.0 if legs else 0.025
	if legs:
		for x in [-1.0, 1.0]:
			k.box("steel", Vector3(x * (w * 0.5 - 0.06), y0 * 0.5, 0), Vector3(0.06, y0, 0.06), 0.01)
			k.box("steel_dark", Vector3(x * (w * 0.5 - 0.06), 0.012, 0), Vector3(0.14, 0.024, d), 0.006)
	k.box(k.s("mat", "police_blue"), Vector3(0, y0 + board_h * 0.5, z), Vector3(w, board_h, 0.048), 0.01)
	var front := z + 0.0265
	var header := k.s("header", "")
	var top := h - 0.04
	if header != "":
		k.span("paint_orange", Vector3(-w * 0.5 + 0.03, h - 0.2, front - 0.001), Vector3(w * 0.5 - 0.03, h - 0.04, front))
		ModFixture.text(k, "paint_white", [header], Vector3(0, h - 0.12, front + 0.0025), w * 0.8, 0.1)
		top = h - 0.22
	var lines: Array = k.p.get("lines", [])
	var lost: float = {"damaged": 0.3, "worn": 0.04, "abandoned": 0.12}.get(k.condition, 0.0)
	var room := top - y0 - 0.08
	ModFixture.text(k, "paint_white", lines, Vector3(0, y0 + 0.04 + room * 0.5, front + 0.0025), w * 0.82, room * 0.92, lost)
	k.weather(Vector3(0, y0 + board_h * 0.24, front + 0.004), Vector3.BACK, Vector2(w * 0.45, board_h * 0.2))
	k.col(Vector3(0, y0 + board_h * 0.5, z), Vector3(w, board_h, 0.06))
	if legs:
		for x in [-1.0, 1.0]:
			k.col(Vector3(x * (w * 0.5 - 0.06), y0 * 0.5, 0), Vector3(0.08, y0, 0.08))
		k.ground_dressing(w, d)
	else:
		ModFixture._creep(k, w, h, 0.05)

## An operator's desk: pedestals, a sloped control deck and a bank of monitors.
static func _console(k: ModKit) -> void:
	var w := k.f("w", 2.0)
	var h := k.f("h", 1.4)
	var d := k.f("d", 0.95)
	var mat := k.s("mat", "metal_grey")
	var screens := maxi(int(k.f("screens", 3)), 1)
	var deck := 0.76
	for x in [-1.0, 1.0]:
		k.span(mat, Vector3(minf(x * w * 0.5, x * (w * 0.5 - 0.3)), 0, -d * 0.5), Vector3(maxf(x * w * 0.5, x * (w * 0.5 - 0.3)), deck - 0.04, d * 0.5 - 0.14), 0.018)
		for i in 5:
			k.box("steel_dark", Vector3(x * (w * 0.5 - 0.15), 0.16 + i * 0.04, d * 0.5 - 0.139), Vector3(0.2, 0.014, 0.004))
		k.weather(Vector3(x * w * 0.5, 0.36, -0.07), Vector3(x, 0, 0), Vector2(d * 0.34, 0.32))
		k.weather(Vector3(x * (w * 0.5 - 0.15), 0.55, d * 0.5 - 0.138), Vector3.BACK, Vector2(0.13, 0.15))
	k.span(mat, Vector3(-w * 0.5 + 0.302, 0.3, -d * 0.5), Vector3(w * 0.5 - 0.302, deck - 0.04, -d * 0.5 + 0.03))
	k.span("polymer", Vector3(-w * 0.5, deck - 0.038, -d * 0.5), Vector3(w * 0.5, deck, d * 0.5), 0.012)
	# sloped deck with switches
	k.mk.push_at(Vector3(0, deck + 0.075, -d * 0.12), Vector3(22, 0, 0))
	k.box("metal_grey", Vector3(0, 0, 0), Vector3(w - 0.06, 0.035, 0.34), 0.006)
	var n := int((w - 0.2) / 0.11)
	for i in n:
		var x := -(w - 0.2) * 0.5 + (i + 0.5) * (w - 0.2) / n
		for j in 2:
			if k.rng.randf() > k.stock() + 0.1:
				continue
			var lamp := "screen_off" if k.condition in ["damaged", "abandoned"] else ("light_red" if k.rng.randf() < (0.5 if k.condition == "contaminated" else 0.1) else ("light_green" if j == 0 else "plastic_white"))
			k.box(lamp, Vector3(x, 0.024, -0.08 + j * 0.13), Vector3(0.045, 0.014, 0.045))
	k.mk.pop()
	k.box("polymer", Vector3(0, deck + 0.012, d * 0.34), Vector3(0.46, 0.022, 0.15), 0.004)
	var mw := (w - 0.1) / screens
	var mh := minf(h - deck - 0.2, mw * 0.68)
	for i in screens:
		var x := -w * 0.5 + 0.05 + mw * (i + 0.5)
		var yaw := -(i - (screens - 1) * 0.5) * 9.0
		k.box("steel_dark", Vector3(x, (deck + h - mh) * 0.5, -d * 0.4), Vector3(0.05, h - mh - deck, 0.04))
		k.mk.push_at(Vector3(x, h - mh * 0.5, -d * 0.36), Vector3(0, yaw, 7.0 if k.condition == "damaged" and i == 0 else 0.0))
		panel(k, Vector3.ZERO, mw - 0.04, mh - 0.01, _state(k, i), i)
		k.mk.pop()
	if k.condition == "abandoned":
		k.box("paper", Vector3(-w * 0.2, deck + 0.004, d * 0.3), Vector3(0.21, 0.003, 0.29), 0.0, Vector3(0, 24, 0))
	k.col(Vector3(0, deck * 0.5, 0), Vector3(w, deck, d))
	k.col(Vector3(0, (deck + h) * 0.5, -d * 0.36), Vector3(w - 0.1, h - deck, 0.12))
	k.ground_dressing(w, d)
