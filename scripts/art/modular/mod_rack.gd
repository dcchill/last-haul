@tool
class_name ModRack
extends RefCounted
## Open shelving: posts, decks, bracing and stock, over one or more bays.
## Collision follows the posts, decks and stock, so there are gaps to see and shoot
## through. Parameters in docs/modular_props.md.

static func build(k: ModKit) -> void:
	var w := k.f("w", 1.2)
	var h := k.f("h", 2.0)
	var d := k.f("d", 0.5)
	var bays := maxi(int(k.f("bays", 1)), 1)
	var levels := maxi(int(k.f("levels", 4)), 2)
	var post := k.s("post", "angle")
	var deck := k.s("deck", "steel")
	var post_mat := k.s("mat", "metal_grey")
	var deck_mat := k.s("deck_mat", "metal_galv")
	var contents := k.s("contents", "boxes")
	var pw: float = {"angle": 0.04, "upright": 0.08, "wire": 0.026}.get(post, 0.04)
	var bay := (w - pw) / bays
	var zp := d * 0.5 - pw * 0.5
	var lean := 0.0
	if k.condition == "damaged":
		lean = 2.2

	for b in bays + 1:
		var x := -w * 0.5 + pw * 0.5 + b * bay
		for zs in [-1.0, 1.0]:
			if post == "wire":
				k.mk.tube(post_mat, Vector3(x, 0.02, zs * zp), Vector3(x, h, zs * zp), pw * 0.5, pw * 0.5, 8)
				k.mk.cyl("polymer", Vector3(x, 0.012, zs * zp), 0.02, 0.024, 8)
			else:
				k.box(post_mat, Vector3(x, h * 0.5, zs * zp), Vector3(pw, h, pw), 0.004)
				k.box("steel_dark", Vector3(x, 0.006, zs * zp), Vector3(pw + 0.03, 0.012, pw + 0.03))
				var holes := int(h / 0.14)
				for i in holes:
					k.box("steel_dark", Vector3(x, 0.1 + i * 0.14, zs * (zp + pw * 0.5 + 0.001)), Vector3(0.012, 0.04, 0.002))
				k.weather(Vector3(x, h * 0.3, zs * (zp + pw * 0.5 + 0.003)), Vector3(0, 0, zs), Vector2(pw * 0.7, h * 0.28))
		k.col(Vector3(x, h * 0.5, 0), Vector3(pw, h, d))
	# end braces
	if post != "wire":
		for x in [-w * 0.5 + pw * 0.5, w * 0.5 - pw * 0.5]:
			for y in [0.18, h - 0.1]:
				k.box(post_mat, Vector3(x, y, 0), Vector3(pw * 0.5, 0.03, zp * 2.0 - pw))
			k.mk.tube(post_mat, Vector3(x, 0.2, -zp + pw * 0.4), Vector3(x, h - 0.12, zp - pw * 0.4), 0.008, 0.008, 4)

	var first := k.f("first", 0.12)
	var step := (h - first - k.f("headroom", 0.06)) / (levels - 1 if k.f("headroom", 0.06) < 0.2 else levels)
	var kinds := contents.split("+")
	for b in bays:
		var x0 := -w * 0.5 + pw + b * bay
		var x1 := x0 + bay - pw
		for i in levels:
			var y := first + i * step
			var collapsed := k.condition == "damaged" and i == 1 + b % 2 and b == 0
			var tilt := rad_to_deg(atan2(minf(step * 0.7, y - 0.05), x1 - x0)) if collapsed else 0.0
			var mid := Vector3((x0 + x1) * 0.5, y, 0)
			if collapsed:
				mid.y -= minf(step * 0.7, y - 0.05) * 0.5
			k.mk.push_at(mid, Vector3(0, 0, -tilt + (lean * 0.3 if k.condition == "damaged" else 0.0)))
			_deck(k, deck, deck_mat, post_mat, x1 - x0, d, pw)
			k.mk.pop()
			if collapsed:
				continue
			k.col(Vector3(mid.x, y - 0.025, 0), Vector3(x1 - x0, 0.05, d))
			var clear := (step if i < levels - 1 else k.f("headroom", 0.06) + 0.24) - 0.07
			var kind := kinds[(i + b * 2) % kinds.size()]
			k.goods(kind, x0 + 0.015, x1 - 0.015, y + 0.001, 0.0, d - pw, clear)
			if kind != "none" and k.stock() > 0.5:
				var solid_h := minf(clear * 0.6, 0.3)
				k.col(Vector3(mid.x, y + solid_h * 0.5, 0), Vector3((x1 - x0) * 0.85, solid_h, d * 0.7))
	match k.s("back", "none"):
		"cross":
			for b in bays:
				var x0 := -w * 0.5 + pw + b * bay
				var x1 := x0 + bay - pw
				k.mk.tube("steel_dark", Vector3(x0, first, -zp - 0.014), Vector3(x1, h - 0.1, -zp - 0.014), 0.007, 0.007, 4)
				if k.condition != "damaged":
					k.mk.tube("steel_dark", Vector3(x0, h - 0.1, -zp - 0.024), Vector3(x1, first, -zp - 0.024), 0.007, 0.007, 4)
		"panel":
			k.span(post_mat, Vector3(-w * 0.5 + pw, first, -d * 0.5 - 0.012), Vector3(w * 0.5 - pw, h - 0.02, -d * 0.5 - 0.004))
			k.col(Vector3(0, h * 0.5, -d * 0.5 - 0.008), Vector3(w, h, 0.016))
		"mesh":
			var bars := int(w / 0.1)
			for i in range(1, bars):
				k.box("steel_dark", Vector3(-w * 0.5 + w * i / bars, (h + first) * 0.5, -d * 0.5 - 0.008), Vector3(0.007, h - first, 0.007))
	var marking := k.s("mark", "none")
	if marking != "none":
		k.box(post_mat, Vector3(0, h - 0.02, zp + pw * 0.5 + 0.008), Vector3(0.24, 0.2, 0.012), 0.003)
		k.mark(marking, Vector3(0, h - 0.02, zp + pw * 0.5 + 0.015), 0.15)
	k.ground_dressing(w, d)
	if k.condition == "abandoned":
		k.goods("boxes", -w * 0.4, w * 0.1, 0.0, d * 0.5 + 0.26, 0.4, 0.28)

## One shelf, centred on the current frame with its upper face at y = 0.
static func _deck(k: ModKit, style: String, mat: String, rail: String, w: float, d: float, pw: float) -> void:
	var zr := d * 0.5 - pw * 0.5
	for zs in [-1.0, 1.0]:
		k.box(rail, Vector3(0, -0.032, zs * zr), Vector3(w, 0.05 if style != "wire" else 0.018, minf(pw, 0.03)), 0.003)
	match style:
		"wire":
			var n := maxi(int(d / 0.06), 3)
			for i in n:
				k.box(mat, Vector3(0, -0.006, -zr + zr * 2.0 * i / (n - 1)), Vector3(w, 0.008, 0.008))
			for x in [-0.49, 0.0, 0.49]:
				k.box(mat, Vector3(x * w, -0.016, 0), Vector3(0.012, 0.012, zr * 2.0))
		"plywood":
			k.box("plywood", Vector3(0, -0.012, 0), Vector3(w + 0.004, 0.022, d - 0.012))
		"grate":
			var n := maxi(int(w / 0.14), 2)
			for i in n + 1:
				k.box(mat, Vector3(-w * 0.49 + w * 0.98 * i / n, -0.008, 0), Vector3(0.026, 0.014, zr * 2.0))
		_:
			k.box(mat, Vector3(0, -0.008, 0), Vector3(w, 0.014, d - pw * 1.2))
			k.box(rail, Vector3(0, -0.022, d * 0.5 - 0.004), Vector3(w, 0.03, 0.004))
