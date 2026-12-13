@tool
class_name ModKit
extends RefCounted
## Shared components of the modular prop families: panels, doors, drawers, handles,
## feet, shelf contents, condition dressing and the final shading pass. A family builder
## composes these into one MeshKit. Frame: origin on the floor (wall props: bottom
## edge, back at z = 0), front facing +Z. See docs/modular_props.md.

## Sheet thickness of carcass panels and door leaves.
const T := 0.02
## How far surface marks stand off the face under them.
const LIFT := 0.0025
## Accent materials that always share the palette surface.
const ACCENT_MATS := ["paper", "cardboard", "polymer", "rubber", "plastic_white", "plastic_grey", "plastic_blue", "plastic_yellow",
	"plastic_red", "plastic_green", "medical_red", "warning_yellow", "warning_stripe", "paint_red", "fabric_grey", "fabric_blue",
	"canvas", "leather", "sinew", "growth", "vegetation_dark", "stain", "scorch", "brass", "screen_off"]
## Any other opaque material smaller than this many vertices joins them.
const FOLD_BELOW := 260

var mk: MeshKit
var cols: Array
var p: Dictionary
var condition := "clean"
var open := false
var rng := RandomNumberGenerator.new()

func _init(mk_: MeshKit, cols_: Array, params: Dictionary, condition_: String, open_: bool, seed_key: String) -> void:
	mk = mk_
	cols = cols_
	p = params
	condition = condition_
	open = open_
	rng.seed = hash(seed_key)

func f(key: String, fallback: float) -> float:
	return float(p.get(key, fallback))

func s(key: String, fallback: String) -> String:
	return String(p.get(key, fallback))

func col(center: Vector3, size: Vector3) -> void:
	cols.append([center, size])

func box(mat: String, c: Vector3, size: Vector3, ch := 0.0, rot := Vector3.ZERO) -> void:
	mk.box(mat, c, size, ch, rot)

## A box given by its lower and upper corners.
func span(mat: String, lo: Vector3, hi: Vector3, ch := 0.0) -> void:
	mk.box(mat, (lo + hi) * 0.5, hi - lo, ch)

# ------------------------------------------------------------------ surface marks

## An irregular flat patch on a face: rust, mould, stains. `n` is the face normal.
func blotch(mat: String, c: Vector3, n: Vector3, radius: float, stretch := 1.0) -> void:
	var u := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := u.cross(n).normalized()
	var pts := []
	for k in 8:
		var a := TAU * k / 8.0
		var r := radius * rng.randf_range(0.45, 1.0)
		pts.append(c + n * LIFT + u * cos(a) * r + v * sin(a) * r * stretch)
	# Fan from the centre: the ragged outline is not convex.
	for k in 8:
		mk.poly(mat, [c + n * LIFT, pts[k], pts[(k + 1) % 8]], n)

## Condition marks for one rectangular face, centred on `c` with half extents `half`
## in the face's own plane (x across, y up).
func weather(c: Vector3, n: Vector3, half: Vector2) -> void:
	if condition == "clean" or half.x < 0.03 or half.y < 0.03:
		return
	var u := Vector3.UP.cross(n).normalized() if absf(n.y) < 0.9 else Vector3.RIGHT
	var v := n.cross(u).normalized()
	var plan := {"worn": [["rust", 2, 0.05]], "damaged": [["rust", 3, 0.08], ["scorch", 1, 0.07]],
		"abandoned": [["stain", 3, 0.1], ["rust", 1, 0.06]], "contaminated": [["stain", 3, 0.13], ["growth", 3, 0.07], ["vegetation_dark", 2, 0.035]]}
	var step := 0
	# Small faces get proportionally fewer marks, or a bank of drawers turns into polka dots.
	var share := clampf(half.x * half.y * 4.0 / 0.7, 0.12, 1.2)
	for row: Array in plan.get(condition, []):
		var count := int(float(row[1]) * share + rng.randf())
		for i in count:
			var r := minf(float(row[2]) * rng.randf_range(0.35, 1.3), minf(half.x, half.y) * 0.65)
			# Dirt, rust and mould start low.
			var y := -half.y + r + pow(rng.randf(), 2.0) * maxf(half.y * 2.0 - r * 2.0, 0.0)
			var x := rng.randf_range(-1.0, 1.0) * maxf(half.x - r, 0.0)
			# Each mark sits a hair higher than the last, so overlaps never share a plane.
			step += 1
			var at := c + u * x + v * y + n * 0.0021 * (step % 4)
			blotch(row[0], at, n, r, rng.randf_range(0.6, 1.5))
			# Mould spreads in colonies: a few spots break up each patch's outline.
			if row[0] == "growth":
				for spot in 3:
					var off := Vector2.from_angle(rng.randf() * TAU) * r * rng.randf_range(0.9, 1.5)
					off = off.clamp(-half * 0.9, half * 0.9)
					off += Vector2(x, y)
					off = off.clamp(-half * 0.9, half * 0.9) - Vector2(x, y)
					var q := at + u * off.x + v * off.y + n * LIFT * 1.3
					var e := r * 0.14
					mk.quad("vegetation_dark", q - u * e, q - v * e, q + u * e, q + v * e, n)

## Loose litter and growth around the foot of a prop of footprint w x d.
func ground_dressing(w: float, d: float) -> void:
	# A wall unit has no floor under it to litter.
	match "" if f("wall", 0.0) > 0.0 and condition != "contaminated" else condition:
		"abandoned":
			for i in 5:
				box("paper", Vector3(rng.randf_range(-w, w) * 0.55, 0.004 + i * 0.0022, d * 0.5 + rng.randf_range(0.06, 0.42)),
					Vector3(0.21, 0.002, 0.297), 0.0, Vector3(0, rng.randf_range(0, 180), 0))
		"damaged":
			for i in 4:
				box("steel_dark" if i % 2 else "glass_dirty", Vector3(rng.randf_range(-w, w) * 0.5, 0.012, d * 0.5 + rng.randf_range(0.05, 0.35)),
					Vector3(rng.randf_range(0.04, 0.14), 0.012, rng.randf_range(0.02, 0.06)), 0.0, Vector3(0, rng.randf_range(0, 180), 0))
		"contaminated":
			var side := -1.0 if rng.randf() < 0.5 else 1.0
			for i in 12:
				var climb := pow(rng.randf(), 2.0)
				var r := lerpf(0.09, 0.025, climb)
				var at := Vector3(side * (w * 0.5 + rng.randf_range(-0.03, 0.05) * (1.0 - climb)), r * 0.4 + climb * minf(f("h", 1.0), 1.2),
					rng.randf_range(-0.5, 0.5) * d)
				if f("wall", 0.0) > 0.0:
					at.z = maxf(at.z + d * 0.5, r)
				mk.sphere("growth" if rng.randf() < 0.6 else "vegetation_dark", at, Vector3(r * 0.8, r * 0.55, r), 0)
				if i % 5 == 0:
					mk.sphere("bio_glow", at + Vector3(side * r * 0.6, r * 0.3, 0), Vector3.ONE * r * 0.24, 0)

# ------------------------------------------------------------------ hardware

## A handle on a front face at `c` (the face point). `axis_y` runs it vertically.
func handle(style: String, c: Vector3, axis_y := true) -> void:
	var along := Vector3(0, 1, 0) if axis_y else Vector3(1, 0, 0)
	match style:
		"bar":
			var h := 0.14
			# Dense drawer banks and instrument benches use pressed pulls.
			if f("columns", 1) * f("drawers", 0) > 8 or s("frame", "") == "cupboard":
				for sign_x in [-1.0, 1.0]:
					box("steel", c + along * sign_x * 0.056 + Vector3.BACK * 0.009, Vector3(0.016, 0.016, 0.018))
				box("steel", c + Vector3.BACK * 0.023, along * h + (Vector3.ONE - along) * 0.016)
				return
			for k in [-1.0, 1.0]:
				var mount: Vector3 = c + along * k * h * 0.4
				mk.cyl("steel", mount + Vector3.BACK * 0.002, 0.013, 0.004, 10, Vector3.BACK)
				mk.tube("steel", mount + Vector3.BACK * 0.004, mount + Vector3.BACK * 0.023, 0.007, 0.006, 8, false)
			box("steel", c + Vector3(0, 0, 0.023), along * h + (Vector3.ONE - along) * 0.016, 0.004)
		"knob":
			mk.cyl("brass", c + Vector3(0, 0, 0.016), 0.017, 0.032, 16, Vector3.BACK)
		"lever":
			mk.cyl("steel_dark", c + Vector3(0, 0, 0.012), 0.028, 0.024, 16, Vector3.BACK)
			box("steel", c + Vector3(0, -0.045, 0.032), Vector3(0.022, 0.11, 0.014), 0.004)
		"keypad":
			box("polymer", c + Vector3(0, 0, 0.011), Vector3(0.075, 0.12, 0.022), 0.006)
			for r in 3:
				for k in 3:
					box("plastic_grey", c + Vector3(-0.019 + k * 0.019, 0.012 - r * 0.021, 0.024), Vector3(0.012, 0.014, 0.004))
			box("light_red", c + Vector3(0, 0.042, 0.024), Vector3(0.032, 0.01, 0.004))
		"recess":
			box("steel_dark", c + Vector3(0, 0, 0.003), along * 0.11 + (Vector3.ONE - along) * 0.02 - Vector3(0, 0, 0.014))

## Identifying marks on a face: the part that tells two cabinets of one shape apart.
func mark(kind: String, c: Vector3, size: float) -> void:
	var z := Vector3(0, 0, 0.003)
	match kind:
		"label":
			box("paper", c + z, Vector3(size, size * 0.42, 0.004))
			box("warning_stripe", c + z * 2.2, Vector3(size * 0.7, size * 0.06, 0.003))
		"hazard":
			var h := size * 0.55
			mk.poly("warning_yellow", [c + Vector3(-h, -h * 0.75, LIFT * 2), c + Vector3(h, -h * 0.75, LIFT * 2), c + Vector3(0, h, LIFT * 2)], Vector3.BACK)
			box("warning_stripe", c + Vector3(0, -h * 0.05, 0.006), Vector3(size * 0.09, size * 0.34, 0.002))
			box("warning_stripe", c + Vector3(0, -h * 0.52, 0.006), Vector3(size * 0.09, size * 0.09, 0.002))
		"cross":
			box("medical_red", c + z, Vector3(size, size * 0.3, 0.004))
			box("medical_red", c + z * 1.7, Vector3(size * 0.3, size, 0.004))
		"bio":
			box("warning_yellow", c + z, Vector3(size, size, 0.004))
			for k in 3:
				var a := TAU * k / 3.0 + PI * 0.5
				mk.cyl("warning_stripe", c + Vector3(cos(a) * size * 0.22, sin(a) * size * 0.22, 0.0072), size * 0.17, 0.003, 8, Vector3.BACK)
			mk.cyl("warning_yellow", c + Vector3(0, 0, 0.0098), size * 0.09, 0.003, 8, Vector3.BACK)
		"status":
			box("steel_dark", c + z, Vector3(size, size * 0.4, 0.004))
			box("screen_off" if condition in ["damaged", "abandoned"] else "screen", c + Vector3(-size * 0.14, 0, 0.0072), Vector3(size * 0.55, size * 0.26, 0.003))
			box("light_red" if condition == "contaminated" else "light_green", c + Vector3(size * 0.34, 0, 0.0072), Vector3(size * 0.09, size * 0.09, 0.003))

## What a floor piece stands on. Returns the height the body starts at.
func feet(style: String, w: float, d: float, mat: String) -> float:
	match style:
		"plinth":
			span("steel_dark", Vector3(-w * 0.5 + 0.015, 0, -d * 0.5 + 0.015), Vector3(w * 0.5 - 0.015, 0.07, d * 0.5 - 0.045))
			return 0.07
		"legs":
			for x in [-1.0, 1.0]:
				for z in [-1.0, 1.0]:
					mk.tube(mat, Vector3(x * (w * 0.5 - 0.04), 0, z * (d * 0.5 - 0.04)), Vector3(x * (w * 0.5 - 0.045), 0.14, z * (d * 0.5 - 0.045)), 0.016, 0.022, 6)
			return 0.14
		"casters":
			for x in [-1.0, 1.0]:
				for z in [-1.0, 1.0]:
					caster(Vector3(x * (w * 0.5 - 0.05), 0, z * (d * 0.5 - 0.05)))
			return 0.13
		"skids":
			for x in [-1.0, 1.0]:
				span("steel_dark", Vector3(x * w * 0.38 - 0.04, 0, -d * 0.5), Vector3(x * w * 0.38 + 0.04, 0.09, d * 0.5))
			return 0.09
	return 0.0

## A swivel wheel standing on the floor at `at`; its stem reaches y = 0.13.
func caster(at: Vector3) -> void:
	mk.cyl("rubber", at + Vector3(0, 0.045, 0), 0.045, 0.03, 8, Vector3.RIGHT)
	for x in [-0.021, 0.021]:
		box("steel", at + Vector3(x, 0.075, 0), Vector3(0.006, 0.07, 0.035))
	box("steel", at + Vector3(0, 0.118, 0), Vector3(0.05, 0.024, 0.05))

## A fire extinguisher standing on `at`, `h` tall to the top of its handle. A used one
## has lost its pin and its hose hangs loose.
func extinguisher(at: Vector3, h: float, co2: bool, used := false) -> void:
	var r := minf(h * 0.13, 0.08)
	var body := "metal_black" if co2 else "metal_red"
	var neck := h * 0.8
	mk.tube(body, at, at + Vector3(0, neck, 0), r, r, 10)
	mk.tube(body, at + Vector3(0, neck, 0), at + Vector3(0, neck + h * 0.07, 0), r, r * 0.35, 10)
	mk.cyl("brass", at + Vector3(0, neck + h * 0.1, 0), r * 0.32, h * 0.06, 8)
	box("steel_dark", at + Vector3(r * 0.35, h * 0.955, 0), Vector3(r * 1.5, h * 0.03, r * 0.34), 0.004)
	box("steel_dark", at + Vector3(r * 0.35, h * 0.895, 0), Vector3(r * 1.3, h * 0.02, r * 0.3), 0.0, Vector3(0, 0, -14))
	if not used:
		mk.tube("warning_yellow", at + Vector3(0, h * 0.928, -r * 0.35), at + Vector3(0, h * 0.928, r * 0.35), 0.005, 0.005, 4)
	var elbow := at + Vector3(-r * 1.2, neck * (0.45 if used else 0.82), r * 0.5)
	var end := at + Vector3(-r * (1.25 if used else 0.2), neck * (0.16 if used else 0.42), r * 1.12)
	mk.tube("rubber", at + Vector3(-r * 0.2, h * 0.9, 0), elbow, 0.009, 0.009, 5)
	mk.tube("rubber", elbow, end, 0.009, 0.009, 5)
	if co2:
		mk.tube("polymer", end, end + Vector3(0, -h * 0.1, 0.012), 0.012, 0.028, 8)
	box("paper", at + Vector3(0, neck * 0.55, r * 0.985), Vector3(r * 1.1, neck * 0.3, 0.004))

# ------------------------------------------------------------------ doors and drawers

## How far a door stands open, and how far it has dropped off its top hinge.
func door_state(index: int) -> Vector2:
	var state := _door_state(index)
	# A sagging door would hang below a wall unit's bottom edge.
	return Vector2(state.x, 0.0) if f("wall", 0.0) > 0.0 else state

func _door_state(index: int) -> Vector2:
	var roll := rng.randf()
	if open:
		return Vector2(100.0 + roll * 14.0, 0.0)
	match condition:
		"damaged":
			return Vector2(48.0, 7.0) if index == 0 else Vector2(0.0 if roll < 0.6 else 14.0, 0.0)
		"abandoned":
			return Vector2(lerpf(25.0, 80.0, roll), 0.0) if index % 2 == 0 else Vector2.ZERO
		"contaminated":
			return Vector2(18.0, 0.0) if index == 0 else Vector2.ZERO
	return Vector2.ZERO

## A door leaf covering x0..x1, y0..y1 with its outer face at z. `style` is
## "door", "vent", "glass" or "mesh"; `hinge` is -1 (left) or 1 (right).
func door(x0: float, x1: float, y0: float, y1: float, z: float, hinge: float, state: Vector2, style: String, mat: String, grip: String, marking := "none", mark_size := 0.18) -> void:
	var w := x1 - x0
	var h := y1 - y0
	var hx := x0 if hinge < 0.0 else x1
	mk.push_at(Vector3(hx, y0, z - T * 0.5), Vector3(0, hinge * state.x, hinge * state.y))
	var cx := -hinge * w * 0.5
	var face := T * 0.5
	if style in ["glass", "mesh"]:
		var rim := 0.045
		for y in [rim * 0.5, h - rim * 0.5]:
			box(mat, Vector3(cx, y, 0), Vector3(w, rim, T), 0.004)
		for x in [-1.0, 1.0]:
			box(mat, Vector3(cx + x * (w - rim) * 0.5, h * 0.5, 0), Vector3(rim, h - rim * 2.0, T), 0.004)
		if style == "mesh":
			var bars := maxi(int((w - rim * 2.0) / 0.07), 2)
			for i in range(1, bars):
				box("steel_dark", Vector3(cx - w * 0.5 + rim + (w - rim * 2.0) * i / bars, h * 0.5, 0), Vector3(0.006, h - rim * 2.0, 0.006))
			var rails := maxi(int((h - rim * 2.0) / 0.11), 2)
			for i in range(1, rails):
				box("steel_dark", Vector3(cx, rim + (h - rim * 2.0) * i / rails, 0.006), Vector3(w - rim * 2.0, 0.006, 0.006))
		elif not (condition == "damaged" and state.y > 0.0):
			box("glass_dirty" if condition != "clean" else "glass", Vector3(cx, h * 0.5, 0), Vector3(w - rim * 2.0 + 0.006, h - rim * 2.0 + 0.006, 0.005))
		weather(Vector3(cx, rim * 0.5, face), Vector3.BACK, Vector2(w * 0.4, rim * 0.5))
	else:
		box(mat, Vector3(cx, h * 0.5, 0), Vector3(w, h, T), 0.005)
		if style == "vent":
			for k in 5:
				for y in [h - 0.12 - k * 0.032, 0.1 + k * 0.032]:
					box("steel_dark", Vector3(cx, y, face), Vector3(w * 0.55, 0.012, 0.006))
		weather(Vector3(cx, h * 0.5, face), Vector3.BACK, Vector2(w * 0.46, h * 0.47))
	var gx := -hinge * (w - 0.055)
	var gy := clampf(1.05 - y0, h * 0.2, h * 0.82)
	handle(grip, Vector3(gx, gy, face))
	if marking != "none":
		mark(marking, Vector3(cx, clampf(1.42 - y0, h * 0.3, h * 0.72), face), minf(mark_size, w * 0.55))
	# Hinge knuckles stay with the edge.
	for y in [h * 0.14, h * 0.86]:
		mk.cyl("steel_dark", Vector3(0, y, face), 0.008, 0.07, 6)
	mk.pop()

## A drawer front covering x0..x1, y0..y1 with its outer face at z. `out` slides it
## forward and shows the tray behind.
func drawer(x0: float, x1: float, y0: float, y1: float, z: float, depth: float, out: float, mat: String, grip: String) -> void:
	var cx := (x0 + x1) * 0.5
	var w := x1 - x0
	var h := y1 - y0
	mk.push_at(Vector3(cx, y0, z + out))
	box(mat, Vector3(0, h * 0.5, -T * 0.5), Vector3(w, h, T), 0.005)
	handle(grip, Vector3(0, h * 0.68, 0), false)
	if h > 0.14:
		box("paper", Vector3(0, h * 0.4, 0.002), Vector3(minf(w * 0.3, 0.11), 0.04, 0.003))
	weather(Vector3(0, h * 0.5, 0), Vector3.BACK, Vector2(w * 0.45, h * 0.45))
	if out > 0.02:
		var back := -minf(depth, out + 0.12)
		span("steel_dark", Vector3(-w * 0.5 + 0.025, 0.012, back), Vector3(w * 0.5 - 0.025, 0.022, -T - 0.002))
		for x in [-1.0, 1.0]:
			span("steel", Vector3(x * (w * 0.5 - 0.033) - 0.006, 0.024, back), Vector3(x * (w * 0.5 - 0.033) + 0.006, h * 0.7, -T - 0.002))
		if condition != "damaged":
			for i in 4:
				box("paper" if i % 3 else "cardboard", Vector3(-w * 0.3 + i * w * 0.2, h * 0.4, back * 0.5), Vector3(0.012, h * 0.62, absf(back) * 0.6), 0.0, Vector3(rng.randf_range(-7, 7), 0, 0))
	mk.pop()

## How far drawer `index` of a stack stands out.
func drawer_out(index: int, depth: float) -> float:
	var roll := rng.randf()
	if open:
		return depth * (0.35 + 0.3 * fmod(index * 0.62, 1.0))
	match condition:
		"worn": return 0.015 if index == 1 else 0.0
		"damaged": return depth * 0.3 if index == 0 else 0.0
		"abandoned": return depth * roll * 0.5 if roll > 0.45 else 0.0
		"contaminated": return 0.04 if index == 2 else 0.0
	return 0.0

# ------------------------------------------------------------------ contents

## Share of the stock left behind.
func stock() -> float:
	return {"clean": 0.92, "worn": 0.78, "damaged": 0.4, "abandoned": 0.3, "contaminated": 0.6}.get(condition, 0.9)

## Fills a shelf running x0..x1 at height y, `depth` deep around z, under `clear` of air.
func goods(kind: String, x0: float, x1: float, y: float, z: float, depth: float, clear: float) -> void:
	if kind == "none" or clear < 0.06:
		return
	var width: float = {"binders": 0.088, "bottles": 0.14, "jars": 0.21, "boxes": 0.36, "bins": 0.3, "drums": 0.5,
		"parts": 0.26, "spools": 0.34, "extinguishers": 0.24, "masks": 0.26, "towels": 0.34, "cases": 0.44, "ammo": 0.2}.get(kind, 0.3)
	var n := int((x1 - x0) / width)
	if n < 1:
		n = 1
		width = x1 - x0
	var pad := ((x1 - x0) - n * width) * 0.5
	for i in n:
		var keep := rng.randf() < stock()
		var jitter := rng.randf()
		var size := rng.randf_range(0.72, 1.0)
		if not keep:
			continue
		var x := x0 + pad + width * (i + 0.5)
		var fallen := condition in ["damaged", "abandoned"] and jitter < 0.28
		_good(kind, Vector3(x, y, z), width * 0.9, minf(depth * 0.86, 0.5), clear * 0.92, size, jitter, fallen)

func _good(kind: String, at: Vector3, w: float, d: float, clear: float, size: float, jitter: float, fallen: bool) -> void:
	var yaw := (jitter - 0.5) * (34.0 if fallen else 8.0)
	match kind:
		"binders":
			var h := minf(0.31, clear) * lerpf(0.9, 1.0, size)
			var mats := ["plastic_blue", "plastic_grey", "cardboard", "fabric_grey", "plastic_white"]
			var m: String = mats[int(jitter * 4.99)]
			if fallen:
				box(m, at + Vector3(0, w * 0.5 + 0.001, 0), Vector3(h * 0.9, w * 0.9, d * 0.8), 0.0, Vector3(0, yaw * 2.0, 0))
				return
			box(m, at + Vector3(0, h * 0.5 + 0.001, 0), Vector3(w * 0.9, h, d * 0.8))
			if jitter < 0.6:
				box("paper", at + Vector3(0, h * 0.72, d * 0.4 + 0.003), Vector3(w * 0.6, h * 0.16, 0.003))
		"bottles", "jars":
			var r := minf(w * 0.42, 0.07) * size
			var h := minf(r * (3.6 if kind == "bottles" else 2.8), clear - 0.04)
			var mats := ["plastic_white", "plastic_blue", "glass_dirty", "plastic_green", "plastic_white"] if kind == "bottles" else ["glass", "glass_dirty", "glass"]
			var m: String = mats[int(jitter * (mats.size() - 0.01))]
			var a := at + Vector3(0, 0.002, (jitter - 0.5) * d * 0.3)
			if fallen:
				mk.tube(m, a + Vector3(-h * 0.5, r, 0), a + Vector3(h * 0.5, r, d * 0.1), r, r, 8)
				return
			mk.tube(m, a, a + Vector3(0, h, 0), r, r, 6)
			box("polymer" if kind == "bottles" else "steel", a + Vector3(0, h + 0.014, 0), Vector3(r, 0.026, r))
			if kind == "jars":
				mk.cyl("sinew" if jitter < 0.5 else "growth", a + Vector3(0, h * 0.34, 0), r * 0.55, h * 0.45, 6)
		"boxes":
			var s3 := Vector3(w * size, minf(w * 0.75, clear) * lerpf(0.6, 1.0, jitter), d * lerpf(0.7, 0.95, size))
			if fallen:
				box("cardboard", at + Vector3(0, s3.y * 0.5 + 0.02, d * 0.12), s3, 0.0, Vector3(0, yaw, 0))
				return
			box("cardboard", at + Vector3(0, s3.y * 0.5 + 0.001, 0), s3, 0.0, Vector3(0, yaw * 0.6, 0))
			box("paper", at + Vector3(0, s3.y * 0.6, s3.z * 0.5 + 0.006), Vector3(s3.x * 0.45, s3.y * 0.22, 0.003), 0.0, Vector3(0, yaw * 0.6, 0))
		"bins":
			var h := minf(0.18, clear)
			var m := "plastic_blue" if jitter < 0.55 else ("plastic_grey" if jitter < 0.85 else "plastic_yellow")
			var o := at + Vector3(0, 0, d * 0.14 if fallen else 0.0)
			span(m, o + Vector3(-w * 0.5, 0.001, -d * 0.5), o + Vector3(w * 0.5, 0.016, d * 0.5))
			for x in [-1.0, 1.0]:
				span(m, o + Vector3(x * (w * 0.5 - 0.008) - 0.007, 0.018, -d * 0.5), o + Vector3(x * (w * 0.5 - 0.008) + 0.007, h, d * 0.5))
			span(m, o + Vector3(-w * 0.5 + 0.018, 0.018, -d * 0.5), o + Vector3(w * 0.5 - 0.018, h, -d * 0.5 + 0.014))
			span(m, o + Vector3(-w * 0.5 + 0.018, 0.018, d * 0.5 - 0.014), o + Vector3(w * 0.5 - 0.018, h * 0.55, d * 0.5))
			box("steel", o + Vector3(0, h * 0.28, -d * 0.05), Vector3(w * 0.6, h * 0.35, d * 0.55), 0.0, Vector3(0, yaw, 0))
		"drums":
			var r := minf(w * 0.44, d * 0.5)
			var h := minf(r * 2.5, clear)
			var m := "plastic_blue" if jitter < 0.5 else "plastic_yellow"
			mk.cyl(m, at + Vector3(0, h * 0.5 + 0.001, 0), r, h, 10)
			for y in [h * 0.28, h * 0.74]:
				mk.cyl("polymer", at + Vector3(0, y, 0), r + 0.006, 0.022, 10)
			mk.cyl("polymer", at + Vector3(r * 0.45, h + 0.016, 0), r * 0.2, 0.028, 8)
		"parts":
			var h := minf(0.16, clear) * size
			if jitter < 0.4:
				mk.cyl("steel", at + Vector3(0, h * 0.5 + 0.002, 0), minf(w * 0.4, 0.09), h, 10)
				mk.cyl("steel_dark", at + Vector3(0, h + 0.02, 0), minf(w * 0.22, 0.05), 0.035, 8)
			elif jitter < 0.7:
				box("metal_olive", at + Vector3(0, h * 0.5 + 0.002, 0), Vector3(w * 0.85, h, d * 0.6), 0.008, Vector3(0, yaw, 0))
				box("steel_dark", at + Vector3(0, h + 0.012, 0), Vector3(w * 0.4, 0.018, 0.03), 0.0, Vector3(0, yaw, 0))
			else:
				for k in 3:
					mk.tube("metal_galv", at + Vector3(-w * 0.45, 0.025 + k * 0.012, -0.08 + k * 0.08), at + Vector3(w * 0.45, 0.025 + k * 0.012, -0.06 + k * 0.08), 0.022, 0.022, 6)
		"spools":
			var r := minf(w * 0.42, clear * 0.5)
			var c := at + Vector3(0, r + 0.001, 0)
			for x in [-1.0, 1.0]:
				mk.cyl("plywood", c + Vector3(x * w * 0.3, 0, 0), r, 0.02, 10, Vector3.RIGHT)
			mk.cyl("rubber" if jitter < 0.6 else "plastic_yellow", c, r * 0.72, w * 0.55, 10, Vector3.RIGHT)
		"extinguishers":
			extinguisher(at + Vector3(0, 0.001, 0), minf(0.56, clear * 0.96), jitter > 0.6, fallen)
		"masks":
			var h := minf(0.2, clear)
			mk.sphere("rubber", at + Vector3(0, h * 0.5, 0), Vector3(w * 0.34, h * 0.5, w * 0.34), 1)
			box("glass_dirty", at + Vector3(0, h * 0.62, w * 0.31), Vector3(w * 0.36, h * 0.22, 0.02), 0.004)
			mk.cyl("metal_olive", at + Vector3(0, h * 0.3, w * 0.34), w * 0.12, 0.05, 8, Vector3.BACK)
		"towels":
			var m := "canvas" if jitter < 0.6 else "fabric_blue"
			var layers := 2 + int(jitter * 3.0)
			for k in layers:
				var h := minf(0.045, clear / layers)
				box(m, at + Vector3((k % 2) * 0.008, h * (k + 0.5) + 0.001, 0), Vector3(w * 0.95, h - 0.005, d * 0.8), minf(h * 0.3, 0.012))
		"cases":
			var h := minf(0.19, clear) * size
			var m := "metal_olive" if jitter < 0.5 else ("polymer" if jitter < 0.8 else "plastic_white")
			box(m, at + Vector3(0, h * 0.5 + 0.001, 0), Vector3(w * 0.94, h, d * 0.82), 0.02, Vector3(0, yaw * 0.5, 0))
			for x in [-0.25, 0.25]:
				box("steel", at + Vector3(x * w, h * 0.68, d * 0.42), Vector3(0.04, 0.045, 0.014))
		"ammo":
			var h := minf(0.19, clear)
			box("metal_olive", at + Vector3(0, h * 0.5 + 0.001, 0), Vector3(w * 0.8, h, d * 0.6), 0.008, Vector3(0, yaw, 0))
			box("steel_dark", at + Vector3(0, h + 0.014, 0), Vector3(w * 0.12, 0.02, d * 0.35), 0.0, Vector3(0, yaw, 0))
			box("warning_yellow", at + Vector3(0, h * 0.5, d * 0.3 + 0.004), Vector3(w * 0.45, h * 0.2, 0.003), 0.0, Vector3(0, yaw, 0))

# ------------------------------------------------------------------ shading

## Paints facing, edge wear and floor dirt into vertex colours, matching the Blender
## props (tools/props/blender/propkit.py). Lights and glass are left alone.
func shade(top: float) -> void:
	var foot := clampf(top * 0.4, 0.05, 0.35)
	var dull: float = {"worn": 0.95, "damaged": 0.9, "abandoned": 0.9, "contaminated": 0.88}.get(condition, 1.0)
	for key in mk._surfaces:
		if Mats.EMISSIVE.has(key) or String(key).begins_with("glass"):
			continue
		var surf: Dictionary = mk._surfaces[key]
		var v: PackedVector3Array = surf.v
		var n: PackedVector3Array = surf.n
		var c := PackedColorArray()
		c.resize(v.size())
		for i in v.size():
			var nn := n[i]
			var base := 0.86 + 0.09 * maxf(nn.y, 0.0) - 0.16 * maxf(-nn.y, 0.0)
			# Faces between the axes are chamfers: their edges catch wear.
			if maxf(absf(nn.x), maxf(absf(nn.y), absf(nn.z))) < 0.9:
				base = lerpf(base, 1.0, 0.5 if nn.y < -0.1 else 1.0)
			# Dirt gathers near the floor; a wall piece's bottom edge is nowhere near it.
			var floor_dirt := 1.0 if f("wall", 0.0) > 0.0 else 0.84 + 0.16 * clampf(v[i].y / foot, 0.0, 1.0)
			var g := base * dull * floor_dirt
			c[i] = Color(g, g, g)
		surf.c = c

## Moves accents and tiny surfaces onto one shared "palette" surface, carrying their
## colour in the vertices, so a detailed prop costs only a handful of draw calls. Runs
## after shade(). Lights and glass keep their own materials.
func fold() -> void:
	var host := Mats.tint("palette").srgb_to_linear()
	for key: String in mk._surfaces.keys():
		if key == "palette" or key.begins_with("glass") or (Mats.EMISSIVE.has(key) and key != "screen_off"):
			continue
		var src: Dictionary = mk._surfaces[key]
		if not key in ACCENT_MATS and src.v.size() >= FOLD_BELOW:
			continue
		var tint: Color = Mats.tint(key) if Mats.DEFS.has(key) else Mats.EMISSIVE[key][0]
		tint = tint.srgb_to_linear()
		var ratio := Color(minf(tint.r / host.r, 1.0), minf(tint.g / host.g, 1.0), minf(tint.b / host.b, 1.0))
		var c: PackedColorArray = src.c
		MeshKit._fill_white(c, src.v.size())
		for i in c.size():
			c[i] *= ratio
		MeshKit.append(mk._surf("palette"), src.v, src.n, c)
		mk._surfaces.erase(key)
