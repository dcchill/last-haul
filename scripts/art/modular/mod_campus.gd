@tool
class_name ModCampus
extends RefCounted
## Lobby and grounds pieces: queue barriers, turnstiles, bollards, wheel stops,
## planters, waste and recycling bins, flag stands and the company's own signs.
## Parameters in docs/modular_props.md.

## The Eidolon mark as polygons on the 1200 px drawing of the logo. The last is the
## orange diamond. tools/maps/eidolon/structures.gd holds the same shapes.
const MARK := [
	[68, 1051, 470, 354, 510, 421, 548, 491, 385, 774, 224, 1053, 145, 1053],
	[284, 1050, 578, 540, 874, 1051, 578, 1051],
	[932, 1051, 608, 489, 686, 353, 886, 699, 1089, 1053, 1010, 1053],
	[578, 437, 501, 303, 579, 167, 645, 280, 658, 302, 620, 369, 581, 437],
]

static func build(k: ModKit) -> void:
	match k.s("type", "bollard"):
		"queue": _queue(k)
		"turnstile": _turnstile(k)
		"bollard": _bollard(k)
		"wheel_stop": _wheel_stop(k)
		"planter": _planter(k)
		"bins": _bins(k)
		"flag": _flag(k)
		"logo": _logo(k)
		"monument": _monument(k)
		var other: push_error("ModCampus: unknown type %s" % other)

## The company mark, `width` wide, facing +Z. `lost` leaves a letter-piece off.
static func emblem(k: ModKit, c: Vector3, width: float, mat: String, accent: String, lost := -1) -> void:
	var s := width / 1021.0
	for n in MARK.size():
		if n == lost:
			continue
		var q: Array = MARK[n]
		var plan := PackedVector2Array()
		for i in range(0, q.size(), 2):
			plan.append(Vector2((q[i] - 578.0) * s, (610.0 - q[i + 1]) * s))
		var tris := Geometry2D.triangulate_polygon(plan)
		for i in range(0, tris.size(), 3):
			var pts := []
			for j in 3:
				pts.append(c + Vector3(plan[tris[i + j]].x, plan[tris[i + j]].y, 0))
			k.mk.poly(accent if n == 3 else mat, pts, Vector3.BACK)

static func _queue(k: ModKit) -> void:
	var w := k.f("w", 2.0)
	var h := k.f("h", 1.0)
	var posts := maxi(int(k.f("posts", 3)), 2)
	var step := (w - 0.34) / (posts - 1)
	var down := posts - 1 if k.condition in ["damaged", "abandoned"] else -1
	for i in posts:
		var x := -(w - 0.34) * 0.5 + i * step
		if i == down:
			# knocked over, lying forward
			k.mk.tube("chrome", Vector3(x, 0.03, 0.05), Vector3(x + 0.1, 0.03, h), 0.025, 0.025, 8)
			k.mk.cyl("steel_dark", Vector3(x, 0.17, 0), 0.17, 0.035, 14, Vector3.BACK)
			continue
		k.mk.cyl("steel_dark", Vector3(x, 0.018, 0), 0.17, 0.036, 14)
		k.mk.cyl("chrome", Vector3(x, h * 0.5, 0), 0.027, h - 0.04, 10)
		k.mk.cyl("polymer", Vector3(x, h - 0.04, 0), 0.04, 0.08, 10)
		k.col(Vector3(x, h * 0.5, 0), Vector3(0.1, h, 0.1))
		if i + 1 < posts and i + 1 != down:
			var sag := 0.02 if k.condition == "clean" else (0.07 if k.condition == "worn" else 0.2)
			var a := Vector3(x + 0.04, h - 0.04, 0)
			var b := Vector3(x + step - 0.04, h - 0.04, 0)
			var m := (a + b) * 0.5 - Vector3(0, sag, 0)
			for seg: Array in [[a, m], [m, b]]:
				k.mk.tube(k.s("belt", "police_blue"), seg[0], seg[1], 0.022, 0.022, 4)
	k.weather(Vector3(-(w - 0.34) * 0.5, 0.037, 0), Vector3.UP, Vector2(0.11, 0.11))
	k.ground_dressing(w, 0.34)

static func _turnstile(k: ModKit) -> void:
	var w := k.f("w", 1.0)
	var h := k.f("h", 1.05)
	var d := k.f("d", 1.2)
	var x := -w * 0.5 + 0.13
	k.span("steel", Vector3(-w * 0.5, 0, -d * 0.5), Vector3(-w * 0.5 + 0.26, h - 0.06, d * 0.5), 0.05)
	k.span("polymer", Vector3(-w * 0.5, h - 0.058, -d * 0.5), Vector3(-w * 0.5 + 0.26, h, d * 0.5), 0.016)
	var dead := k.condition in ["damaged", "abandoned"]
	k.box("screen_off" if dead else ("light_red" if k.condition == "contaminated" else "light_green"), Vector3(x, h + 0.004, d * 0.36), Vector3(0.1, 0.008, 0.1))
	k.box("steel_dark", Vector3(x, h + 0.012, d * 0.12), Vector3(0.12, 0.024, 0.18), 0.006)
	var hub := Vector3(-w * 0.5 + 0.3, h - 0.28, 0)
	k.mk.cyl("steel_dark", hub, 0.07, 0.09, 12, Vector3.RIGHT)
	var reach := w - 0.34
	for i in 3:
		if k.condition == "damaged" and i == 0:
			k.mk.tube("chrome", Vector3(0.0, 0.025, d * 0.2), Vector3(w * 0.45, 0.025, d * 0.42), 0.022, 0.022, 8)
			continue
		var a := TAU * i / 3.0 + (0.35 if k.condition in ["abandoned", "contaminated"] else 0.0)
		var end := hub + Vector3(reach * (1.0 if i == 0 else 0.34), sin(a) * (0.0 if i == 0 else reach * 0.62), cos(a) * (reach * 0.5 if i > 0 else 0.0))
		end.y = maxf(end.y, 0.12)
		k.mk.tube("chrome", hub, end, 0.022, 0.022, 8)
	k.weather(Vector3(-w * 0.5 + 0.13, 0.34, d * 0.5), Vector3.BACK, Vector2(0.09, 0.3))
	k.weather(Vector3(-w * 0.5 + 0.26, 0.34, 0), Vector3.RIGHT, Vector2(d * 0.4, 0.3))
	k.col(Vector3(x, h * 0.5, 0), Vector3(0.26, h, d))
	k.col(hub + Vector3(reach * 0.5, 0, 0), Vector3(reach, 0.08, 0.08))
	k.ground_dressing(w, d)

static func _bollard(k: ModKit) -> void:
	var w := k.f("w", 0.24)
	var h := k.f("h", 0.95)
	var count := maxi(int(k.f("count", 1)), 1)
	var r := k.f("radius", 0.1)
	var step := 0.0 if count == 1 else (w - r * 2.4) / (count - 1)
	for i in count:
		var x := -step * (count - 1) * 0.5 + i * step
		var lean := 0.0
		if k.condition == "damaged" and i == 0:
			lean = 17.0
		elif k.condition == "abandoned" and i == count - 1:
			lean = -5.0
		k.mk.cyl("concrete_dark", Vector3(x, 0.012, 0), r * 1.2, 0.024, 12)
		k.mk.push_at(Vector3(x, 0.02, 0), Vector3(lean, 0, 0))
		k.mk.cyl(k.s("mat", "metal_yellow"), Vector3(0, (h - 0.07) * 0.5, 0), r, h - 0.07, 12)
		k.mk.tube(k.s("mat", "metal_yellow"), Vector3(0, h - 0.07, 0), Vector3(0, h - 0.025, 0), r, r * 0.45, 12)
		k.mk.cyl(k.s("band", "warning_stripe"), Vector3(0, h * 0.74, 0), r + 0.004, 0.1, 12)
		k.weather(Vector3(0, h * 0.3, r), Vector3.BACK, Vector2(r * 0.7, h * 0.26))
		k.mk.pop()
		k.col(Vector3(x, h * 0.5, 0), Vector3(r * 1.8, h, r * 1.8))
	k.ground_dressing(w, r * 2.0)

static func _wheel_stop(k: ModKit) -> void:
	var w := k.f("w", 1.8)
	var h := k.f("h", 0.14)
	var d := k.f("d", 0.22)
	var split := k.condition == "damaged"
	var parts := [[-w * 0.5, w * 0.05, 0.0], [w * 0.07, w * 0.5, 9.0]] if split else [[-w * 0.5, w * 0.5, 0.0]]
	for part: Array in parts:
		var x0: float = part[0]
		var x1: float = part[1]
		k.mk.push_at(Vector3((x0 + x1) * 0.5, 0, 0), Vector3(0, part[2], 0))
		k.mk.push_at(Vector3.ZERO, Vector3(0, 90, 0))
		k.mk.extrude("concrete", PackedVector2Array([Vector2(-d * 0.5, 0), Vector2(d * 0.5, 0), Vector2(d * 0.26, h), Vector2(-d * 0.26, h)]), x1 - x0)
		k.mk.pop()
		for i in 3:
			k.box("warning_yellow", Vector3(-(x1 - x0) * 0.32 + i * (x1 - x0) * 0.32, h + 0.002, 0), Vector3((x1 - x0) * 0.13, 0.004, d * 0.5))
		k.weather(Vector3(0, h + 0.0045, 0), Vector3.UP, Vector2((x1 - x0) * 0.45, d * 0.24))
		k.mk.pop()
	k.col(Vector3(0, h * 0.5, 0), Vector3(w, h, d))
	k.ground_dressing(w, d)

static func _planter(k: ModKit) -> void:
	var w := k.f("w", 1.4)
	var h := k.f("h", 0.55)
	var d := k.f("d", 0.55)
	var mat := k.s("mat", "concrete_panel")
	var wall := 0.07
	var broken := k.condition == "damaged"
	for z in [-1.0, 1.0]:
		var hh := h * (0.55 if broken and z > 0.0 else 1.0)
		k.span(mat, Vector3(-w * 0.5, 0, minf(z * d * 0.5, z * (d * 0.5 - wall))), Vector3(w * 0.5, hh, maxf(z * d * 0.5, z * (d * 0.5 - wall))), 0.016)
		k.weather(Vector3(0, hh * 0.45, z * d * 0.5), Vector3(0, 0, z), Vector2(w * 0.46, hh * 0.42))
	for x in [-1.0, 1.0]:
		k.span(mat, Vector3(minf(x * w * 0.5, x * (w * 0.5 - wall)), 0, -d * 0.5 + wall + 0.002), Vector3(maxf(x * w * 0.5, x * (w * 0.5 - wall)), h - 0.004, d * 0.5 - wall - 0.002), 0.012)
	var soil := h * (0.5 if broken else 0.84)
	k.span("dirt", Vector3(-w * 0.5 + wall, 0.02, -d * 0.5 + wall), Vector3(w * 0.5 - wall, soil, d * 0.5 - wall))
	var plant := k.s("plant", "shrub")
	var wild := k.condition in ["abandoned", "contaminated"]
	var n := int(w / 0.16) * (2 if wild else 1)
	for i in n:
		var x := -w * 0.5 + wall + 0.08 + (w - wall * 2.0 - 0.16) * (i + 0.5) / n
		var r := k.rng.randf_range(0.09, 0.15) * (1.35 if wild else 1.0)
		var at := Vector3(x, soil + r * 0.6, k.rng.randf_range(-0.07, 0.07))
		if k.condition == "damaged" and i % 3 == 0:
			continue
		if plant == "grass" or k.condition == "abandoned" and i % 2:
			for j in 5:
				var tip := at + Vector3(k.rng.randf_range(-0.12, 0.12), k.rng.randf_range(0.05, 0.28), k.rng.randf_range(-0.1, 0.1))
				k.mk.tube("sawgrass_dry" if k.condition == "abandoned" else "sawgrass", Vector3(x, soil, at.z), tip, 0.016, 0.002, 4, false)
		else:
			k.mk.sphere("vegetation" if i % 2 else "vegetation_dark", at, Vector3(r, r * 0.8, r), 0)
		if k.condition == "contaminated" and i % 4 == 0:
			k.mk.sphere("bio_glow", at + Vector3(0, r * 0.8, r * 0.3), Vector3.ONE * 0.026, 0)
	if broken:
		for i in 6:
			k.box("dirt" if i % 2 else mat, Vector3(k.rng.randf_range(-w, w) * 0.4, 0.03, d * 0.5 + k.rng.randf_range(0.05, 0.28)), Vector3(0.12, 0.06, 0.09), 0.02, Vector3(0, i * 37.0, 0))
	k.col(Vector3(0, h * 0.5, 0), Vector3(w, h, d))
	if k.condition != "damaged":
		k.ground_dressing(w, d)

## One or more litter bins side by side; each colour in `colors` is one.
static func _bins(k: ModKit) -> void:
	var w := k.f("w", 0.5)
	var h := k.f("h", 1.0)
	var d := k.f("d", 0.5)
	var colors := k.s("colors", "metal_grey").split(",")
	var bw := w / colors.size()
	for i in colors.size():
		var x := -w * 0.5 + bw * (i + 0.5)
		var fallen := k.condition == "damaged" and i == colors.size() - 1
		if fallen:
			k.mk.push_at(Vector3(x - h * 0.2, (d - 0.04) * 0.5, d * 0.55), Vector3(0, 12, -90))
		else:
			k.mk.push_at(Vector3(x, 0, 0))
		k.box("steel_dark", Vector3(0, 0.025, 0), Vector3(bw - 0.06, 0.05, d - 0.08))
		k.box(colors[i], Vector3(0, h * 0.44, 0), Vector3(bw - 0.03, h * 0.78, d - 0.04), 0.03)
		for x2 in [-1.0, 1.0]:
			k.box("steel", Vector3(x2 * (bw * 0.5 - 0.05), h * 0.88, 0), Vector3(0.04, h * 0.1, d - 0.12))
		if not (k.condition in ["abandoned", "contaminated"] and i == 0):
			k.box("steel", Vector3(0, h - 0.035, 0), Vector3(bw - 0.03, 0.07, d - 0.04), 0.024)
		k.mark("label", Vector3(0, h * 0.62, d * 0.5 - 0.02), (bw - 0.03) * 0.6)
		k.box("paper", Vector3(0.02, h * 0.84, 0.03), Vector3(bw * 0.4, 0.05, d * 0.3), 0.016, Vector3(8, 20, 6))
		k.weather(Vector3(0, h * 0.34, d * 0.5 - 0.019), Vector3.BACK, Vector2(bw * 0.4, h * 0.26))
		k.mk.pop()
		if not fallen:
			k.col(Vector3(x, h * 0.5, 0), Vector3(bw - 0.03, h, d - 0.04))
		else:
			k.col(Vector3(x - h * 0.2 + h * 0.5, (d - 0.04) * 0.5, d * 0.55), Vector3(h * 0.9, d - 0.06, bw))
	k.ground_dressing(w, d)

static func _flag(k: ModKit) -> void:
	var w := k.f("w", 0.9)
	var h := k.f("h", 2.3)
	var x := -w * 0.5 + 0.2
	k.mk.cyl("brass", Vector3(x, 0.03, 0), 0.19, 0.06, 14)
	k.mk.cyl("brass", Vector3(x, 0.075, 0), 0.07, 0.03, 12)
	k.mk.tube("steel", Vector3(x, 0.08, 0), Vector3(x, h - 0.07, 0), 0.018, 0.018, 8)
	k.mk.sphere("brass", Vector3(x, h - 0.035, 0), Vector3.ONE * 0.034, 1)
	# the cloth hangs in folds; a torn one has lost its lower fly
	var cloth := k.s("cloth", "police_blue")
	var folds := 6
	var fw := (w - 0.22) / folds
	for i in folds:
		var drop := 0.75 + i * 0.07
		if k.condition == "damaged" and i > 2:
			drop *= 0.5
		elif k.condition == "abandoned":
			drop += 0.22
		var x0 := x + 0.02 + i * fw
		var z0 := 0.045 if i % 2 else -0.045
		var y1 := h - 0.1 - i * 0.035
		k.mk.quad(cloth, Vector3(x0, y1, -z0), Vector3(x0 + fw, y1 - 0.035, z0), Vector3(x0 + fw, y1 - drop, z0), Vector3(x0, y1 - drop + 0.04, -z0), Vector3(z0, 0, fw))
		k.mk.quad(cloth, Vector3(x0, y1, -z0 - 0.003), Vector3(x0 + fw, y1 - 0.035, z0 - 0.003), Vector3(x0 + fw, y1 - drop, z0 - 0.003), Vector3(x0, y1 - drop + 0.04, -z0 - 0.003), Vector3(-z0, 0, -fw))
	emblem(k, Vector3(x + 0.02 + fw * 3.0, h - 0.5, 0.075), 0.24, "paint_white", "paint_orange")
	k.col(Vector3(x, h * 0.5, 0), Vector3(0.2, h, 0.2))
	k.ground_dressing(w, 0.4)

## The company mark and name on the wall, backed by a plate.
static func _logo(k: ModKit) -> void:
	var w := k.f("w", 2.4)
	var h := k.f("h", 0.8)
	var name_ := k.s("title", "EIDOLON")
	k.box(k.s("mat", "metal_black"), Vector3(0, h * 0.5, 0.022), Vector3(w, h, 0.044), 0.008)
	var z := 0.048
	var mw := minf(h * 0.82, w * (0.8 if name_ == "" else 0.3))
	var x := 0.0 if name_ == "" else -w * 0.5 + mw * 0.5 + 0.1
	var lit := "paint_white"
	emblem(k, Vector3(x, h * 0.5, z), mw, lit, "paint_orange", 2 if k.condition == "damaged" else -1)
	if name_ != "":
		var left := x + mw * 0.5 + 0.1
		var right := w * 0.5 - 0.08
		var lost: float = {"damaged": 0.34, "worn": 0.03, "abandoned": 0.1}.get(k.condition, 0.0)
		ModFixture.text(k, lit, [name_], Vector3((left + right) * 0.5, h * 0.5, z), right - left, h * 0.48, lost)
	if k.condition != "clean":
		var mat: String = {"worn": "stain", "damaged": "scorch", "abandoned": "stain", "contaminated": "vegetation_dark"}[k.condition]
		for i in 7:
			k.blotch(mat, Vector3(k.rng.randf_range(-w * 0.45, w * 0.45), h * k.rng.randf_range(0.1, 0.55), z + 0.002 + i * 0.001), Vector3.BACK, h * k.rng.randf_range(0.03, 0.09), 1.8)
	ModFixture._creep(k, w, h, 0.05)

## A freestanding stone with the mark and directions.
static func _monument(k: ModKit) -> void:
	var w := k.f("w", 1.5)
	var h := k.f("h", 2.2)
	var d := k.f("d", 0.4)
	k.span("concrete_dark", Vector3(-w * 0.5, 0, -d * 0.5), Vector3(w * 0.5, 0.2, d * 0.5), 0.02)
	k.span("concrete_panel", Vector3(-w * 0.5 + 0.09, 0.202, -0.12), Vector3(w * 0.5 - 0.09, h, 0.12), 0.03)
	k.span("metal_black", Vector3(-w * 0.5 + 0.17, 0.35, 0.121), Vector3(w * 0.5 - 0.17, h - 0.1, 0.134))
	var z := 0.137
	emblem(k, Vector3(0, h - 0.44, z), minf(w * 0.4, 0.55), "paint_white", "paint_orange", 0 if k.condition == "damaged" else -1)
	var lines: Array = k.p.get("lines", [])
	var lost: float = {"damaged": 0.3, "worn": 0.04, "abandoned": 0.12}.get(k.condition, 0.0)
	ModFixture.text(k, "paint_white", lines, Vector3(0, (0.45 + h - 0.8) * 0.5, z), w - 0.44, h - 1.3, lost)
	k.weather(Vector3(0, 0.1, d * 0.5), Vector3.BACK, Vector2(w * 0.46, 0.09))
	for x in [-1.0, 1.0]:
		k.weather(Vector3(x * (w * 0.5 - 0.09), h * 0.4, 0), Vector3(x, 0, 0), Vector2(0.1, h * 0.35))
	k.col(Vector3(0, h * 0.5, 0), Vector3(w, h, d))
	k.ground_dressing(w, d)
