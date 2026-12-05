@tool
class_name ModMachine
extends RefCounted
## One-off equipment that still shares the kit's parts: tabletop appliances, trolleys
## and lifts, the parts washer, robot arms, the reactor housing and coolant plant.
## Parameters in docs/modular_props.md.

static func build(k: ModKit) -> void:
	match k.s("type", "microwave"):
		"microwave": _microwave(k)
		"printer": _printer(k)
		"cooler": _cooler(k)
		"pallet_jack": _pallet_jack(k)
		"hand_truck": _hand_truck(k)
		"flatbed": _flatbed(k)
		"lift": _lift(k)
		"washer": _washer(k)
		"robot": _robot(k)
		"platform": _platform(k)
		"reactor": _reactor(k)
		"coolant": _coolant(k)
		"cable_rack": _cable_rack(k)
		var other: push_error("ModMachine: unknown type %s" % other)

static func _dead(k: ModKit) -> bool:
	return k.condition in ["damaged", "abandoned"]

## Tabletop; stands on whatever height it is placed at.
static func _microwave(k: ModKit) -> void:
	var w := k.f("w", 0.52)
	var h := k.f("h", 0.31)
	var d := k.f("d", 0.4)
	var zf := d * 0.5 - 0.022
	var split := w * 0.5 - 0.13
	k.span("steel_dark", Vector3(-w * 0.5, 0.012, -d * 0.5), Vector3(w * 0.5, 0.03, zf - 0.002))
	k.span("metal_white", Vector3(-w * 0.5, h - 0.02, -d * 0.5), Vector3(w * 0.5, h, zf), 0.006)
	for x in [-w * 0.5 + 0.009, split + 0.006]:
		k.span("metal_white", Vector3(x - 0.009, 0.032, -d * 0.5), Vector3(x + 0.009, h - 0.022, zf - 0.002))
	k.span("steel_dark", Vector3(-w * 0.5 + 0.02, 0.032, -d * 0.5), Vector3(split - 0.004, h - 0.022, -d * 0.5 + 0.012))
	k.span("metal_white", Vector3(split + 0.016, 0.032, -d * 0.5), Vector3(w * 0.5, h - 0.022, zf), 0.006)
	k.mark("status", Vector3(w * 0.5 - 0.058, h - 0.07, zf), 0.085)
	for j in 3:
		for i in 2:
			k.box("plastic_grey", Vector3(w * 0.5 - 0.078 + i * 0.04, 0.16 - j * 0.035, zf + 0.003), Vector3(0.028, 0.022, 0.006))
	var state := k.door_state(0)
	if state.x > 0.0:
		k.mk.cyl("glass", Vector3(-0.06, 0.04, 0), 0.13, 0.008, 14)
		k.goods("jars", -0.17, 0.05, 0.045, 0.0, 0.2, 0.13)
	k.door(-w * 0.5 + 0.002, split + 0.012, 0.014, h - 0.004, d * 0.5, -1.0, Vector2(state.x, 0.0), "glass", "polymer", "bar")
	for x in [-1.0, 1.0]:
		k.box("rubber", Vector3(x * (w * 0.5 - 0.05), 0.006, 0), Vector3(0.04, 0.012, d - 0.1))
	k.weather(Vector3(0, h, 0), Vector3.UP, Vector2(w * 0.45, d * 0.4))
	k.col(Vector3(0, h * 0.5, 0), Vector3(w, h, d))

## Tabletop visitor badge printer.
static func _printer(k: ModKit) -> void:
	var w := k.f("w", 0.38)
	var h := k.f("h", 0.26)
	var d := k.f("d", 0.3)
	k.span("plastic_grey", Vector3(-w * 0.5, 0, -d * 0.5), Vector3(w * 0.5, h * 0.62, d * 0.5), 0.025)
	var lid := -52.0 if _dead(k) else 0.0
	k.mk.push_at(Vector3(0, h * 0.62, -d * 0.5 + 0.01), Vector3(lid, 0, 0))
	k.span("polymer", Vector3(-w * 0.46, 0.002, 0), Vector3(w * 0.46, h * 0.38, d * 0.7), 0.025)
	k.mk.pop()
	k.box("steel_dark", Vector3(-w * 0.14, h * 0.28, d * 0.5 + 0.001), Vector3(w * 0.5, 0.016, 0.004))
	k.mark("status", Vector3(w * 0.3, h * 0.42, d * 0.5), w * 0.28)
	if k.condition != "damaged":
		k.box("paper", Vector3(-w * 0.14, h * 0.27, d * 0.5 + 0.036), Vector3(w * 0.28, 0.003, 0.07), 0.0, Vector3(14, 0, 0))
	for i in int({"clean": 1, "worn": 2, "damaged": 4, "abandoned": 5, "contaminated": 2}[k.condition]):
		k.box("paper" if i % 2 else "plastic_blue", Vector3(w * 0.5 + 0.03, 0.002 + i * 0.0028, d * 0.1 + i * 0.012), Vector3(0.054, 0.0022, 0.086), 0.0, Vector3(0, i * 27.0, 0))
	k.weather(Vector3(0, h * 0.3, d * 0.5 + 0.001), Vector3.BACK, Vector2(w * 0.42, h * 0.26))
	k.col(Vector3(0, h * 0.4, 0), Vector3(w, h * 0.8, d))

## Specimen transport cooler: a lidded insulated case.
static func _cooler(k: ModKit) -> void:
	var w := k.f("w", 0.62)
	var h := k.f("h", 0.42)
	var d := k.f("d", 0.4)
	var mat := k.s("mat", "plastic_white")
	var body := h * 0.72
	var state := k.door_state(0)
	var lift := state.x if state.x > 0.0 else 0.0
	k.span(mat, Vector3(-w * 0.5, 0, -d * 0.5), Vector3(w * 0.5, 0.05, d * 0.5), 0.016)
	for x in [-1.0, 1.0]:
		k.span(mat, Vector3(minf(x * w * 0.5, x * (w * 0.5 - 0.05)), 0.052, -d * 0.5), Vector3(maxf(x * w * 0.5, x * (w * 0.5 - 0.05)), body, d * 0.5), 0.012)
	for z in [-1.0, 1.0]:
		k.span(mat, Vector3(-w * 0.5 + 0.052, 0.052, minf(z * d * 0.5, z * (d * 0.5 - 0.05))), Vector3(w * 0.5 - 0.052, body - 0.002, maxf(z * d * 0.5, z * (d * 0.5 - 0.05))), 0.01)
	if lift > 0.0:
		k.goods("jars" if k.condition != "abandoned" else "bottles", -w * 0.5 + 0.07, w * 0.5 - 0.07, 0.052, 0.0, d - 0.14, body - 0.07)
	k.mk.push_at(Vector3(0, body + 0.002, -d * 0.5), Vector3(-lift, 0, 0))
	k.span(k.s("lid_mat", "plastic_blue"), Vector3(-w * 0.51, 0, 0), Vector3(w * 0.51, h - body - 0.03, d * 1.01), 0.016)
	k.box("polymer", Vector3(0, h - body - 0.012, d * 0.5), Vector3(w * 0.5, 0.024, 0.045), 0.01)
	for x in [-0.28, 0.28]:
		k.box("steel", Vector3(w * x, -0.016, d * 1.01 + 0.006), Vector3(0.045, 0.07, 0.012), 0.004)
	k.mk.pop()
	k.mark("bio", Vector3(0, body * 0.52, d * 0.5), body * 0.48)
	k.weather(Vector3(-w * 0.32, body * 0.45, d * 0.5), Vector3.BACK, Vector2(w * 0.14, body * 0.38))
	k.weather(Vector3(w * 0.32, body * 0.45, d * 0.5), Vector3.BACK, Vector2(w * 0.14, body * 0.38))
	k.col(Vector3(0, h * 0.5, 0), Vector3(w, h, d))
	k.ground_dressing(w, d)

static func _pallet_jack(k: ModKit) -> void:
	var w := k.f("w", 0.56)
	var h := k.f("h", 1.2)
	var d := k.f("d", 1.6)
	var mat := k.s("mat", "metal_yellow")
	var head := -d * 0.5 + 0.2
	for x in [-1.0, 1.0]:
		k.span(mat, Vector3(minf(x * w * 0.5, x * (w * 0.5 - 0.16)), 0.045, head + 0.14), Vector3(maxf(x * w * 0.5, x * (w * 0.5 - 0.16)), 0.1, d * 0.5), 0.014)
		k.mk.cyl("rubber", Vector3(x * (w * 0.5 - 0.08), 0.032, d * 0.5 - 0.12), 0.032, 0.1, 8, Vector3.RIGHT)
		k.weather(Vector3(x * (w * 0.5 - 0.08), 0.1, d * 0.16), Vector3.UP, Vector2(0.07, d * 0.28))
	k.span(mat, Vector3(-w * 0.5, 0.1, head), Vector3(w * 0.5, 0.24, head + 0.16), 0.02)
	k.mk.cyl("steel_dark", Vector3(0, 0.34, head + 0.06), 0.065, 0.2, 12)
	k.mk.cyl("rubber", Vector3(0, 0.09, head - 0.06), 0.09, 0.2, 12, Vector3.RIGHT)
	# the tiller: upright when parked, dropped when left
	var rest := Vector3(0, h - 0.06, head - 0.12)
	if _dead(k):
		rest = Vector3(0.12, 0.45, head - 0.75)
	var root := Vector3(0, 0.44, head + 0.04)
	k.mk.tube(mat, root, rest, 0.026, 0.026, 8)
	for x in [-1.0, 1.0]:
		k.mk.tube("polymer", rest, rest + Vector3(x * 0.15, 0.04, 0), 0.018, 0.018, 8)
	if k.f("load", 0.0) > 0.0:
		k.box("plywood", Vector3(0, 0.13, d * 0.16), Vector3(w + 0.12, 0.05, d * 0.62), 0.006)
		k.goods("boxes", -w * 0.5, w * 0.5, 0.156, d * 0.16, d * 0.55, 0.4)
		k.col(Vector3(0, 0.34, d * 0.16), Vector3(w, 0.4, d * 0.6))
	k.col(Vector3(0, 0.07, d * 0.1), Vector3(w, 0.12, d * 0.8))
	k.col(Vector3(0, 0.3, head + 0.06), Vector3(w, 0.6, 0.2))
	k.ground_dressing(w, d)

## A two-wheeled delivery trolley.
static func _hand_truck(k: ModKit) -> void:
	var w := k.f("w", 0.5)
	var h := k.f("h", 1.2)
	var mat := k.s("mat", "metal_red")
	var flat := _dead(k) and k.condition == "abandoned"
	for x in [-1.0, 1.0]:
		k.mk.cyl("rubber", Vector3(x * (w * 0.5 - 0.035), 0.12, -0.1), 0.12, 0.07, 14, Vector3.RIGHT)
		k.mk.cyl("steel", Vector3(x * (w * 0.5 - 0.035), 0.12, -0.1), 0.045, 0.08, 10, Vector3.RIGHT)
		k.mk.tube(mat, Vector3(x * w * 0.27, 0.03, 0.02), Vector3(x * w * 0.27, h - 0.04, -0.2), 0.018, 0.018, 8)
		k.mk.tube("rubber", Vector3(x * w * 0.27, h - 0.04, -0.2), Vector3(x * w * 0.27, h - 0.02, -0.3), 0.024, 0.024, 8)
	k.mk.tube("steel_dark", Vector3(-w * 0.5, 0.12, -0.1), Vector3(w * 0.5, 0.12, -0.1), 0.012, 0.012, 6)
	for i in 4:
		var t := 0.18 + i * 0.25
		if k.condition == "damaged" and i == 2:
			continue
		k.mk.tube(mat, Vector3(-w * 0.27, t * h, 0.02 - 0.22 * t), Vector3(w * 0.27, t * h, 0.02 - 0.22 * t), 0.012, 0.012, 6)
	k.box("steel", Vector3(0, 0.014, 0.14), Vector3(w * 0.72, 0.022, 0.26), 0.006)
	if not flat:
		var stack := 2 if k.condition in ["clean", "worn", "contaminated"] else 1
		for i in stack:
			k.box("cardboard", Vector3(0.01 * i, 0.17 + i * 0.29, 0.12 - i * 0.05), Vector3(w * 0.66, 0.28, 0.24), 0.008, Vector3(-9, i * 7.0, 0))
	k.weather(Vector3(0, 0.026, 0.14), Vector3.UP, Vector2(w * 0.3, 0.11))
	k.col(Vector3(0, h * 0.5, -0.1), Vector3(w, h, 0.28))
	k.col(Vector3(0, 0.2, 0.14), Vector3(w * 0.7, 0.4, 0.26))
	k.ground_dressing(w, 0.5)

## A heavy transport cart: a deck on four wheels with a push frame.
static func _flatbed(k: ModKit) -> void:
	var w := k.f("w", 1.7)
	var h := k.f("h", 1.1)
	var d := k.f("d", 0.9)
	var mat := k.s("mat", "metal_blue")
	var deck := 0.42
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			var at := Vector3(x * (w * 0.5 - 0.18), 0.14, z * (d * 0.5 - 0.1))
			var off: bool = k.condition == "damaged" and x > 0.0 and z > 0.0
			if off:
				k.mk.cyl("rubber", Vector3(at.x + 0.14, 0.04, d * 0.5 + 0.2), 0.14, 0.08, 14)
				continue
			k.mk.cyl("rubber", at, 0.14, 0.09, 14, Vector3.BACK)
			k.mk.cyl("steel", at, 0.05, 0.1, 10, Vector3.BACK)
			k.box("steel_dark", at + Vector3(0, 0.16, 0), Vector3(0.1, 0.12, 0.12), 0.01)
	k.span(mat, Vector3(-w * 0.5, deck - 0.08, -d * 0.5), Vector3(w * 0.5, deck, d * 0.5), 0.016)
	k.span("steel", Vector3(-w * 0.5 + 0.05, deck + 0.001, -d * 0.5 + 0.05), Vector3(w * 0.5 - 0.05, deck + 0.012, d * 0.5 - 0.05))
	for z in [-1.0, 1.0]:
		k.mk.tube(mat, Vector3(-w * 0.5 + 0.04, deck, z * (d * 0.5 - 0.06)), Vector3(-w * 0.5 + 0.04, h - 0.025, z * (d * 0.5 - 0.06)), 0.025, 0.025, 8)
	k.mk.tube("rubber", Vector3(-w * 0.5 + 0.04, h - 0.025, -d * 0.5 + 0.06), Vector3(-w * 0.5 + 0.04, h - 0.025, d * 0.5 - 0.06), 0.025, 0.025, 8)
	k.goods(k.s("contents", "drums"), -w * 0.5 + 0.18, w * 0.5 - 0.08, deck + 0.013, 0.0, d - 0.2, 0.5)
	k.weather(Vector3(0, deck - 0.04, d * 0.5), Vector3.BACK, Vector2(w * 0.46, 0.035))
	k.weather(Vector3(0, deck + 0.013, 0), Vector3.UP, Vector2(w * 0.4, d * 0.4))
	k.col(Vector3(0, (0.1 + deck) * 0.5, 0), Vector3(w, deck - 0.1, d))
	k.col(Vector3(0.05, deck + 0.18, 0), Vector3(w * 0.75, 0.36, d * 0.6))
	k.col(Vector3(-w * 0.5 + 0.04, (deck + h) * 0.5, 0), Vector3(0.06, h - deck, d))
	k.ground_dressing(w, d)

## A scissor maintenance lift, part raised.
static func _lift(k: ModKit) -> void:
	var w := k.f("w", 1.6)
	var h := k.f("h", 2.4)
	var d := k.f("d", 0.8)
	var raise: float = {"damaged": 0.35, "abandoned": 0.12}.get(k.condition, 0.75)
	if k.open:
		raise = 0.75
	# 0.75 is the parked height, where the control box reaches h
	var deck := 0.5 + (h - 1.66) * raise / 0.75
	k.span("metal_yellow", Vector3(-w * 0.5, 0.12, -d * 0.5), Vector3(w * 0.5, 0.4, d * 0.5), 0.03)
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			k.mk.cyl("rubber", Vector3(x * (w * 0.5 - 0.2), 0.13, z * (d * 0.5 + 0.01)), 0.13, 0.12, 14, Vector3.BACK)
	var tiers := 3
	var step := (deck - 0.4) / tiers
	for i in tiers:
		var y0 := 0.4 + i * step
		for z in [-1.0, 1.0]:
			k.mk.tube("steel", Vector3(-w * 0.4, y0, z * d * 0.34), Vector3(w * 0.4, y0 + step, z * d * 0.34), 0.022, 0.022, 6)
			k.mk.tube("steel_dark", Vector3(w * 0.4, y0, z * d * 0.3), Vector3(-w * 0.4, y0 + step, z * d * 0.3), 0.022, 0.022, 6)
	k.mk.tube("chrome", Vector3(-w * 0.2, 0.4, 0), Vector3(w * 0.1, 0.4 + step * 1.6, 0), 0.035, 0.03, 8)
	k.span("metal_yellow", Vector3(-w * 0.5, deck, -d * 0.5), Vector3(w * 0.5, deck + 0.09, d * 0.5), 0.016)
	var rail := deck + 0.09 + 0.95
	for x in [-1.0, 0.0, 1.0]:
		for z in [-1.0, 1.0]:
			k.mk.tube("metal_yellow", Vector3(x * (w * 0.5 - 0.03), deck + 0.09, z * (d * 0.5 - 0.03)), Vector3(x * (w * 0.5 - 0.03), rail, z * (d * 0.5 - 0.03)), 0.018, 0.018, 6)
	for y in [deck + 0.55, rail]:
		for z in [-1.0, 1.0]:
			if not (k.condition == "damaged" and z > 0.0 and y == rail):
				k.mk.tube("metal_yellow", Vector3(-w * 0.5 + 0.03, y, z * (d * 0.5 - 0.03)), Vector3(w * 0.5 - 0.03, y, z * (d * 0.5 - 0.03)), 0.018, 0.018, 6)
	k.box("polymer", Vector3(w * 0.34, rail + 0.06, d * 0.5 - 0.06), Vector3(0.22, 0.12, 0.1), 0.02)
	k.box("warning_stripe", Vector3(0, 0.2, d * 0.5 + 0.002), Vector3(w * 0.8, 0.07, 0.003))
	k.weather(Vector3(0, 0.3, d * 0.5 + 0.001), Vector3.BACK, Vector2(w * 0.45, 0.09))
	k.col(Vector3(0, 0.2, 0), Vector3(w, 0.4, d))
	k.col(Vector3(0, (0.4 + deck) * 0.5, 0), Vector3(w * 0.8, deck - 0.4, d * 0.7))
	k.col(Vector3(0, deck + 0.05, 0), Vector3(w, 0.1, d))
	k.ground_dressing(w, d)

## A solvent parts washer: tub on legs with a raised lid and a spout.
static func _washer(k: ModKit) -> void:
	var w := k.f("w", 0.95)
	var h := k.f("h", 1.45)
	var d := k.f("d", 0.6)
	var mat := k.s("mat", "metal_red")
	var rim := 0.9
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			k.box("steel_dark", Vector3(x * (w * 0.5 - 0.05), 0.33, z * (d * 0.5 - 0.05)), Vector3(0.045, 0.66, 0.045), 0.008)
	k.mk.cyl("plastic_blue", Vector3(0.08, 0.24, 0), 0.19, 0.46, 12)
	k.span(mat, Vector3(-w * 0.5, 0.66, -d * 0.5), Vector3(w * 0.5, 0.7, d * 0.5), 0.008)
	for z in [-1.0, 1.0]:
		k.span(mat, Vector3(-w * 0.5, 0.702, minf(z * d * 0.5, z * (d * 0.5 - 0.03))), Vector3(w * 0.5, rim, maxf(z * d * 0.5, z * (d * 0.5 - 0.03))), 0.008)
		k.weather(Vector3(0, 0.8, z * d * 0.5), Vector3(0, 0, z), Vector2(w * 0.45, 0.09))
	for x in [-1.0, 1.0]:
		k.span(mat, Vector3(minf(x * w * 0.5, x * (w * 0.5 - 0.03)), 0.702, -d * 0.5 + 0.032), Vector3(maxf(x * w * 0.5, x * (w * 0.5 - 0.03)), rim - 0.003, d * 0.5 - 0.032), 0.006)
	k.span("oil" if k.condition != "abandoned" else "rust", Vector3(-w * 0.5 + 0.032, 0.702, -d * 0.5 + 0.032), Vector3(w * 0.5 - 0.032, 0.76, d * 0.5 - 0.032))
	k.goods("parts", -w * 0.4, w * 0.1, 0.761, 0.05, 0.3, 0.12)
	var lid := 100.0 if k.condition != "contaminated" else 55.0
	if k.condition == "damaged":
		lid = 128.0
	k.mk.push_at(Vector3(0, rim + 0.008, -d * 0.5 + 0.015), Vector3(-lid, 0, 0))
	k.span(mat, Vector3(-w * 0.5, 0, 0), Vector3(w * 0.5, 0.035, d - 0.05), 0.01)
	k.mk.pop()
	k.mk.tube("steel", Vector3(w * 0.28, 0.76, -d * 0.3), Vector3(w * 0.28, 1.12, -d * 0.3), 0.016, 0.016, 8)
	k.mk.tube("steel_dark", Vector3(w * 0.28, 1.12, -d * 0.3), Vector3(w * 0.1, 1.0, 0), 0.012, 0.012, 8)
	k.mark("hazard", Vector3(-w * 0.24, 0.8, d * 0.5), 0.14)
	k.col(Vector3(0, rim * 0.5, 0), Vector3(w, rim, d))
	k.col(Vector3(0, (rim + h) * 0.5, -d * 0.5), Vector3(w, h - rim, 0.1))
	k.ground_dressing(w, d)

## An articulated arm on a plinth. A powered one reaches; a dead one has slumped.
static func _arm(k: ModKit, root: Vector3, scale: float) -> void:
	var mat := k.s("mat", "paint_orange")
	var reach := Vector3(0.18, 0.82, 0.08)
	var wrist := Vector3(0.78, 0.2, 0.22)
	match k.condition:
		"damaged": reach = Vector3(0.5, 0.45, 0.2); wrist = Vector3(0.42, -0.62, 0.12)
		"abandoned": reach = Vector3(0.34, 0.68, 0.0); wrist = Vector3(0.66, -0.22, 0.1)
		"contaminated": reach = Vector3(-0.1, 0.8, 0.14); wrist = Vector3(0.74, -0.06, 0.24)
	k.mk.cyl("steel_dark", root + Vector3(0, 0.07, 0) * scale, 0.22 * scale, 0.14 * scale, 14)
	k.mk.cyl(mat, root + Vector3(0, 0.22, 0) * scale, 0.17 * scale, 0.18 * scale, 14)
	var shoulder := root + Vector3(0, 0.34, 0) * scale
	var elbow := shoulder + reach * scale
	var hand := elbow + wrist * scale
	k.mk.cyl("steel_dark", shoulder, 0.11 * scale, 0.28 * scale, 12, Vector3.BACK)
	k.mk.tube(mat, shoulder, elbow, 0.09 * scale, 0.07 * scale, 8)
	k.mk.cyl("steel_dark", elbow, 0.085 * scale, 0.22 * scale, 12, Vector3.BACK)
	k.mk.tube(mat, elbow, hand, 0.065 * scale, 0.045 * scale, 8)
	k.mk.sphere("steel_dark", hand, Vector3.ONE * 0.065 * scale, 1)
	var along := wrist.normalized()
	var side := along.cross(Vector3.BACK).normalized()
	for x in [-1.0, 1.0]:
		var knuckle: Vector3 = hand + (along * 0.09 + side * x * 0.07) * scale
		k.mk.tube("steel", hand, knuckle, 0.018 * scale, 0.016 * scale, 6)
		k.mk.tube("steel", knuckle, knuckle + (along * 0.1 - side * x * 0.03) * scale, 0.016 * scale, 0.006 * scale, 6)
	k.mk.tube("rubber", shoulder + Vector3(0, 0, 0.13) * scale, (shoulder + elbow) * 0.5 + Vector3(-0.1, 0.1, 0.13) * scale, 0.016 * scale, 0.016 * scale, 6)
	k.mk.tube("rubber", (shoulder + elbow) * 0.5 + Vector3(-0.1, 0.1, 0.13) * scale, elbow + Vector3(0, 0, 0.13) * scale, 0.016 * scale, 0.016 * scale, 6)

static func _robot(k: ModKit) -> void:
	var w := k.f("w", 0.9)
	var h := k.f("h", 1.9)
	var d := k.f("d", 0.7)
	var top := 0.62
	k.span("metal_grey", Vector3(-w * 0.5, 0, -d * 0.5), Vector3(-w * 0.5 + 0.6, top, d * 0.5), 0.025)
	k.box("warning_stripe", Vector3(-w * 0.5 + 0.3, top - 0.08, d * 0.5 + 0.002), Vector3(0.52, 0.07, 0.003))
	k.mark("status", Vector3(-w * 0.5 + 0.3, 0.3, d * 0.5), 0.3)
	k.weather(Vector3(-w * 0.5 + 0.3, 0.14, d * 0.5 + 0.001), Vector3.BACK, Vector2(0.26, 0.12))
	_arm(k, Vector3(-w * 0.5 + 0.3, top, 0), (h - top) / 1.28)
	k.col(Vector3(-w * 0.5 + 0.3, top * 0.5, 0), Vector3(0.6, top, d))
	k.col(Vector3(-w * 0.5 + 0.35, (top + h) * 0.5, 0), Vector3(0.45, h - top, 0.35))
	k.ground_dressing(w, d)

## A service platform: a railed deck with two arms working over a cradle.
static func _platform(k: ModKit) -> void:
	var w := k.f("w", 3.0)
	var h := k.f("h", 2.1)
	var d := k.f("d", 1.8)
	k.span("steel_dark", Vector3(-w * 0.5, 0, -d * 0.5), Vector3(w * 0.5, 0.18, d * 0.5), 0.02)
	k.span("metal_galv", Vector3(-w * 0.5 + 0.08, 0.182, -d * 0.5 + 0.08), Vector3(w * 0.5 - 0.08, 0.2, d * 0.5 - 0.08))
	for x in [-1.0, 1.0]:
		k.box("warning_stripe", Vector3(x * w * 0.3, 0.09, d * 0.5 + 0.002), Vector3(w * 0.3, 0.09, 0.003))
		k.span("metal_grey", Vector3(minf(x * (w * 0.5 - 0.62), x * (w * 0.5 - 0.1)), 0.202, -d * 0.4), Vector3(maxf(x * (w * 0.5 - 0.62), x * (w * 0.5 - 0.1)), 0.62, d * 0.02), 0.02)
		k.col(Vector3(x * (w * 0.5 - 0.36), 0.8, -d * 0.19), Vector3(0.52, 1.2, d * 0.42))
		k.mk.push_at(Vector3(x * (w * 0.5 - 0.36), 0, -d * 0.19), Vector3(0, 0.0 if x < 0.0 else 180.0, 0))
		_arm(k, Vector3(0, 0.62, 0), (h - 0.62) / 1.32)
		k.mk.pop()
	# the cradle and what was on it
	for x in [-0.28, 0.28]:
		k.box("metal_yellow", Vector3(x, 0.36, 0.12), Vector3(0.1, 0.32, 0.5), 0.016)
	if k.condition != "abandoned":
		k.mk.tube("steel", Vector3(-0.5, 0.64, 0.12), Vector3(0.5, 0.64, 0.12), 0.14, 0.14, 12)
		for x in [-0.42, 0.0, 0.42]:
			k.mk.cyl("steel_dark", Vector3(x, 0.64, 0.12), 0.17, 0.08, 12, Vector3.RIGHT)
		k.col(Vector3(0, 0.5, 0.12), Vector3(1.0, 0.6, 0.5))
	for x in [-1.0, 1.0]:
		for z in [-1.0, 0.0, 1.0]:
			k.mk.tube("metal_yellow", Vector3(x * (w * 0.5 - 0.04), 0.18, z * (d * 0.5 - 0.04)), Vector3(x * (w * 0.5 - 0.04), 1.1, z * (d * 0.5 - 0.04)), 0.022, 0.022, 6)
		k.mk.tube("metal_yellow", Vector3(x * (w * 0.5 - 0.04), 1.1, -d * 0.5 + 0.04), Vector3(x * (w * 0.5 - 0.04), 1.1, d * 0.5 - 0.04), 0.022, 0.022, 6)
		k.col(Vector3(x * (w * 0.5 - 0.04), 0.65, 0), Vector3(0.05, 0.95, d))
		k.weather(Vector3(x * w * 0.5, 0.09, 0), Vector3(x, 0, 0), Vector2(d * 0.45, 0.08))
	k.col(Vector3(0, 0.1, 0), Vector3(w, 0.2, d))
	k.ground_dressing(w, d)

## The housing of the experimental reactor: a banded vessel in a bolted frame.
static func _reactor(k: ModKit) -> void:
	var w := k.f("w", 2.6)
	var h := k.f("h", 3.2)
	var r := w * 0.34
	var mat := k.s("mat", "metal_grey")
	var cold := k.condition in ["damaged", "abandoned"]
	k.mk.cyl("steel_dark", Vector3(0, 0.13, 0), w * 0.46, 0.26, 20)
	k.mk.cyl(mat, Vector3(0, 0.62, 0), r, 0.72, 20)
	var window_y0 := 0.98
	var window_y1 := h - 1.2
	k.mk.cyl("screen_off" if cold else "bio_glow", Vector3(0, (window_y0 + window_y1) * 0.5, 0), r * 0.6, window_y1 - window_y0, 16)
	for i in 10:
		var a := TAU * (i + 0.5) / 10.0
		if k.condition == "damaged" and (i == 1 or i == 2):
			k.mk.tube("steel", Vector3(cos(a) * r * 0.9, window_y0, sin(a) * r * 0.9), Vector3(cos(a) * r * 1.3, window_y0 + 0.45, sin(a) * r * 1.3), 0.045, 0.045, 6)
			continue
		k.mk.tube("steel", Vector3(cos(a) * r * 0.9, window_y0, sin(a) * r * 0.9), Vector3(cos(a) * r * 0.9, window_y1, sin(a) * r * 0.9), 0.045, 0.045, 6)
	k.mk.cyl("brass", Vector3(0, (window_y0 + window_y1) * 0.5, 0), r * 0.95, 0.09, 20)
	k.mk.cyl(mat, Vector3(0, window_y1 + 0.26, 0), r, 0.52, 20)
	k.mk.tube(mat, Vector3(0, window_y1 + 0.52, 0), Vector3(0, h - 0.34, 0), r, r * 0.4, 20)
	k.mk.cyl("steel_dark", Vector3(0, h - 0.17, 0), r * 0.4, 0.34, 14)
	for y in [0.98, window_y1]:
		k.mk.cyl("steel", Vector3(0, y, 0), r * 1.09, 0.12, 20)
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			var c := Vector3(x * w * 0.32, 0, z * w * 0.32)
			k.box("metal_yellow", c + Vector3(0, (0.26 + window_y1 + 0.5) * 0.5, 0), Vector3(0.14, window_y1 + 0.24, 0.14), 0.02)
			k.mk.tube("metal_yellow", c + Vector3(0, window_y1 + 0.42, 0), Vector3(x * r * 0.62, window_y1 + 0.42, z * r * 0.62), 0.05, 0.05, 6)
			k.weather(c + Vector3(0, 0.6, z * 0.071), Vector3(0, 0, z), Vector2(0.06, 0.32))
	for x in [-1.0, 1.0]:
		k.mk.tube("metal_galv", Vector3(x * r * 0.8, 0.5, -r * 0.5), Vector3(x * w * 0.46, 0.5, -r * 0.5), 0.1, 0.1, 10)
		k.mk.tube("metal_galv", Vector3(x * w * 0.46, 0.5, -r * 0.5), Vector3(x * w * 0.46, h - 0.5, -r * 0.5), 0.1, 0.1, 10)
	k.mark("hazard", Vector3(0, 0.66, r + 0.002), 0.36)
	k.mark("status", Vector3(0, window_y1 + 0.26, r + 0.002), 0.5)
	k.weather(Vector3(0, 0.38, r + 0.003), Vector3.BACK, Vector2(r * 0.4, 0.1))
	if k.condition == "contaminated":
		for i in 18:
			var a := k.rng.randf() * TAU
			var size := k.rng.randf_range(0.07, 0.17)
			k.mk.sphere("growth" if i % 3 else "vegetation_dark", Vector3(cos(a) * r, 0.3 + pow(k.rng.randf(), 1.6) * window_y1, sin(a) * r), Vector3.ONE * size, 0)
	k.col(Vector3(0, 0.13, 0), Vector3(w * 0.9, 0.26, w * 0.9))
	k.col(Vector3(0, h * 0.5, 0), Vector3(r * 1.8, h - 0.26, r * 1.8))
	k.ground_dressing(w * 0.9, w * 0.9)

## Coolant processing skid: two vessels, a pump and the pipework between them.
static func _coolant(k: ModKit) -> void:
	var w := k.f("w", 2.4)
	var h := k.f("h", 2.0)
	var d := k.f("d", 1.1)
	k.feet("skids", w, d, "steel_dark")
	k.span("metal_galv", Vector3(-w * 0.5, 0.092, -d * 0.5), Vector3(w * 0.5, 0.15, d * 0.5), 0.01)
	var r := d * 0.27
	for i in 2:
		var x := -w * 0.32 + i * (r * 2.0 + 0.14)
		var tall := h - 0.2 - i * 0.28
		k.mk.cyl(k.s("mat", "metal_blue"), Vector3(x, (0.16 + tall) * 0.5, -0.06), r, tall - 0.16, 14)
		k.mk.sphere("steel", Vector3(x, tall, -0.06), Vector3(r, 0.12, r), 1)
		for y in [0.45, tall - 0.28]:
			k.mk.cyl("steel", Vector3(x, y, -0.06), r + 0.018, 0.05, 14)
		k.mark("label", Vector3(x, 0.95, -0.06 + r + 0.002), r * 1.1)
		k.weather(Vector3(x, 0.46, -0.06 + r + 0.003), Vector3.BACK, Vector2(r * 0.55, 0.24))
		k.col(Vector3(x, tall * 0.5, -0.06), Vector3(r * 1.8, tall, r * 1.8))
	k.mk.tube("steel_dark", Vector3(w * 0.18, 0.34, 0.1), Vector3(w * 0.42, 0.34, 0.1), 0.17, 0.17, 14)
	k.mk.cyl("metal_red", Vector3(w * 0.16, 0.34, 0.1), 0.2, 0.14, 14, Vector3.RIGHT)
	var pipes := [[Vector3(-w * 0.32, h - 0.2, -0.06), Vector3(-w * 0.32, h - 0.05, -0.06)], [Vector3(-w * 0.32, h - 0.05, -0.06), Vector3(w * 0.3, h - 0.05, -0.06)],
		[Vector3(w * 0.3, h - 0.05, -0.06), Vector3(w * 0.3, 0.48, -0.06)], [Vector3(w * 0.16, 0.34, 0.1), Vector3(-w * 0.1, 0.34, 0.16)], [Vector3(-w * 0.32, 0.3, 0.16), Vector3(-w * 0.1, 0.34, 0.16)]]
	var i := 0
	for p: Array in pipes:
		if not (k.condition == "damaged" and i == 3):
			k.mk.tube("metal_galv", p[0], p[1], 0.045, 0.045, 8)
			k.mk.sphere("steel", p[1], Vector3.ONE * 0.058, 0)
		i += 1
	k.mk.cyl("metal_red", Vector3(w * 0.3, 1.05, 0.02), 0.09, 0.018, 12, Vector3.BACK)
	for n in 3:
		k.box("metal_red", Vector3(w * 0.3, 1.05, 0.034 + n * 0.001), Vector3(0.17, 0.016, 0.008), 0.0, Vector3(0, 0, n * 60.0))
	k.span("metal_grey", Vector3(w * 0.3, 0.152, -d * 0.48), Vector3(w * 0.48, 1.2, -d * 0.24), 0.018)
	k.mark("status", Vector3(w * 0.39, 1.02, -d * 0.24), 0.28)
	if k.condition != "clean":
		k.blotch("puddle" if k.condition != "contaminated" else "growth", Vector3(0.0, 0.152, d * 0.3), Vector3.UP, 0.26)
	k.col(Vector3(w * 0.3, 0.34, 0.1), Vector3(w * 0.32, 0.4, 0.4))
	k.col(Vector3(0, 0.08, 0), Vector3(w, 0.15, d))
	k.ground_dressing(w, d)

## Open cable management frame with ring guides and looms.
static func _cable_rack(k: ModKit) -> void:
	var w := k.f("w", 0.8)
	var h := k.f("h", 2.1)
	var d := k.f("d", 0.45)
	for x in [-1.0, 1.0]:
		k.box("metal_black", Vector3(x * (w * 0.5 - 0.03), h * 0.5, 0), Vector3(0.06, h, 0.08), 0.008)
		k.box("steel_dark", Vector3(x * (w * 0.5 - 0.03), 0.012, 0), Vector3(0.08, 0.024, d), 0.006)
		k.weather(Vector3(x * (w * 0.5 - 0.03), h * 0.35, 0.041), Vector3.BACK, Vector2(0.032, h * 0.3))
		k.col(Vector3(x * (w * 0.5 - 0.03), h * 0.5, 0), Vector3(0.08, h, 0.12))
	var bars := 6
	for i in bars:
		var y := 0.28 + i * (h - 0.31) / (bars - 1)
		k.box("metal_black", Vector3(0, y, 0), Vector3(w - 0.122, 0.05, 0.05), 0.006)
		for x in [-0.22, 0.22]:
			k.box("steel", Vector3(w * x, y, 0.07), Vector3(0.012, 0.07, 0.09))
		k.col(Vector3(0, y, 0.03), Vector3(w - 0.12, 0.06, 0.12))
	var colors := ["plastic_blue", "plastic_yellow", "rubber", "plastic_red", "plastic_grey"]
	for i in 11:
		if k.rng.randf() > k.stock() + 0.12:
			continue
		var x := -w * 0.34 + i * w * 0.068
		var loose := _dead(k) and i % 3 == 0
		var a := Vector3(x, h - 0.03, 0.09)
		var b := Vector3(x + k.rng.randf_range(-0.08, 0.08), h * k.rng.randf_range(0.35, 0.65), 0.1 + k.rng.randf() * 0.03)
		var c := Vector3(x + k.rng.randf_range(-0.14, 0.14), 0.03, d * (0.45 if loose else 0.12))
		k.mk.tube(colors[i % 5], a, b, 0.011, 0.011, 5, false)
		k.mk.tube(colors[i % 5], b, c, 0.011, 0.011, 5, false)
	k.ground_dressing(w, d)
