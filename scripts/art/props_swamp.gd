@tool
class_name PropsSwamp
extends RefCounted
## Everglades props. The wetland plants are drawn here; the boats, gear and freight are
## Blender models (tools/props/blender/kinds_everglades.py), so their branches only give
## collision and impact data.
## Floating plants are built to be placed on the water surface; rooted ones on the bed.

static func draw(kind: String, mk: MeshKit, cols: Array, info: Dictionary) -> bool:
	match kind:
		"skiff":
			cols.append([Vector3(0, 0.3, -0.3), Vector3(1.55, 0.6, 3.5)])
			cols.append([Vector3(0, 0.35, 1.75), Vector3(0.7, 0.7, 0.7)])
			_s(info, "metal", 15.0)
		"outboard_motor":
			cols.append([Vector3(0, 0.605, 0), Vector3(0.5, 1.21, 0.66)])
			_s(info, "metal", 20.0)
		"crab_trap":
			cols.append([Vector3(0, 0.23, 0), Vector3(0.65, 0.46, 0.65)])
			_s(info, "metal", 2.0)
		"fishing_net_rack":
			cols.append([Vector3(-1.15, 0.95, 0), Vector3(0.14, 1.9, 0.6)])
			cols.append([Vector3(1.15, 0.95, 0), Vector3(0.14, 1.9, 0.6)])
			cols.append([Vector3(0, 1.15, 0.02), Vector3(2.2, 1.4, 0.1)])
			_s(info, "wood", 4.0)
		"buoy":
			cols.append([Vector3(0, 0.37, 0), Vector3(0.45, 0.74, 0.45)])
			_s(info, "metal", 6.0)
		"shipping_container":
			cols.append([Vector3(0, 1.3, 0), Vector3(2.44, 2.6, 6.06)])
			_s(info, "metal", 40.0)
		"airboat":
			cols.append([Vector3(0, 0.28, 0), Vector3(2.35, 0.56, 4.8)])
			cols.append([Vector3(0, 1.3, -2.0), Vector3(2.0, 1.9, 0.6)])
			cols.append([Vector3(0, 1.3, -0.5), Vector3(0.7, 0.9, 0.65)])
			_s(info, "metal", 20.0)
		"lilypad_cluster":
			_lilypads(mk, 11, 1.5, 21, true)
			_plant(info)
		"lilypad_patch":
			_lilypads(mk, 7, 1.0, 34, false)
			_plant(info)
		"grass_raft":
			_raft(mk)
			_plant(info)
		"duckweed_mat":
			_duckweed(mk)
			_plant(info)
		"sawgrass_clump":
			_blades(mk, 46, 0.55, 1.0, 1.75, 51)
			_plant(info)
		"cattail_reeds":
			_cattails(mk)
			_plant(info)
		"palmetto":
			_palmetto(mk)
			_plant(info)
			info.shadow = true
		"cypress_knees":
			_cypress_knees(mk)
			_plant(info)
			info.shadow = true
		"driftwood":
			_driftwood(mk, cols)
			_s(info, "wood", 15.0)
		_:
			return false
	return true

static func _s(info: Dictionary, surface: String, pen: float) -> void:
	info.surface = surface
	info.pen = pen

static func _plant(info: Dictionary) -> void:
	info.shadow = false
	_s(info, "grass", 0.2)

static func _rng(seed_: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	return r

## Notched round leaves lying flat, with a couple of faded blooms.
static func _lilypads(mk: MeshKit, count: int, spread: float, seed_: int, bloom: bool) -> void:
	var r := _rng(seed_)
	var placed: Array = []
	var tries := 0
	while placed.size() < count and tries < 200:
		tries += 1
		var a := r.randf_range(0.0, TAU)
		var d := sqrt(r.randf()) * spread
		var radius := r.randf_range(0.13, 0.34)
		var c := Vector2(cos(a), sin(a)) * d
		if placed.any(func(q): return (q[0] as Vector2).distance_to(c) < (q[1] + radius) * 0.85):
			continue
		placed.append([c, radius])
		# Each leaf sits a hair higher than the last, so overlaps never fight.
		var y := 0.001 * placed.size()
		var turn := r.randf_range(0.0, TAU)
		var mat := "lilypad" if r.randf() < 0.75 else "lilypad_brown"
		var sides := 9
		var span := TAU * 0.9
		for k in sides:
			var a0 := turn + span * k / sides
			var a1 := turn + span * (k + 1) / sides
			mk.poly(mat, [Vector3(c.x, y, c.y), Vector3(c.x + cos(a0) * radius, y + 0.004, c.y + sin(a0) * radius), Vector3(c.x + cos(a1) * radius, y + 0.004, c.y + sin(a1) * radius)], Vector3.UP)
	if bloom:
		for i in mini(2, placed.size()):
			var c2: Vector2 = placed[i * 3 % placed.size()][0]
			for k in 7:
				var a := TAU * k / 7.0
				var side := Vector3(-sin(a), 0, cos(a)) * 0.028
				var base := Vector3(c2.x, 0.025, c2.y)
				mk.poly("lily_bloom", [base - side, base + Vector3(cos(a) * 0.11, 0.05, sin(a) * 0.11), base + side], Vector3.UP)
			mk.sphere("warning_yellow", Vector3(c2.x, 0.045, c2.y), Vector3(0.022, 0.016, 0.022), 0)

## A floating mat of grass: low tussocks standing out of a skin of weed.
static func _raft(mk: MeshKit) -> void:
	var r := _rng(63)
	for t in 5:
		var c := Vector3(r.randf_range(-0.9, 0.9), 0, r.randf_range(-0.6, 0.6))
		mk.push(Transform3D(Basis.IDENTITY, c))
		_blades(mk, 13, 0.24, 0.22, 0.62, 200 + t)
		mk.pop()
	for i in 90:
		var a := r.randf_range(0.0, TAU)
		var d := sqrt(r.randf()) * 1.25
		var c := Vector3(cos(a) * d, r.randf_range(0.001, 0.006), sin(a) * d * 0.7)
		var size := r.randf_range(0.04, 0.1)
		var turn := r.randf_range(0.0, TAU)
		var pts := []
		for k in 3:
			pts.append(c + Vector3(cos(turn + k * TAU / 3.0), 0, sin(turn + k * TAU / 3.0)) * size)
		mk.poly("duckweed", pts, Vector3.UP)

static func _duckweed(mk: MeshKit) -> void:
	var r := _rng(77)
	for i in 230:
		var a := r.randf_range(0.0, TAU)
		var d := pow(r.randf(), 0.8) * 1.7
		var c := Vector3(cos(a) * d, r.randf_range(0.0, 0.006), sin(a) * d * 0.75)
		var s := r.randf_range(0.025, 0.07)
		var t := r.randf_range(0.0, TAU)
		var pts := []
		for k in 3:
			pts.append(c + Vector3(cos(t + k * TAU / 3.0), 0, sin(t + k * TAU / 3.0)) * s)
		mk.poly("duckweed", pts, Vector3.UP)

## Arching grass blades, each two tapering triangles. The material draws both sides.
static func _blades(mk: MeshKit, count: int, spread: float, h0: float, h1: float, seed_: int) -> void:
	var r := _rng(seed_)
	for i in count:
		var a := r.randf_range(0.0, TAU)
		var d := sqrt(r.randf()) * spread
		var base := Vector3(cos(a) * d, 0, sin(a) * d)
		var h := r.randf_range(h0, h1)
		var lean := Vector3(cos(a + r.randf_range(-0.7, 0.7)), 0, sin(a + r.randf_range(-0.7, 0.7)))
		var side := Vector3(-lean.z, 0, lean.x) * r.randf_range(0.012, 0.024)
		var mid := base + Vector3.UP * h * 0.65 + lean * h * 0.12
		var tip := base + Vector3.UP * h * r.randf_range(0.82, 1.0) + lean * h * r.randf_range(0.28, 0.5)
		var mat := "sawgrass" if i % 5 else "sawgrass_dry"
		mk.poly(mat, [base - side, base + side, mid + side * 0.6, mid - side * 0.6], lean)
		mk.poly(mat, [mid - side * 0.6, mid + side * 0.6, tip], lean)

## The knobbed roots a bald cypress pushes up through wet ground around it.
static func _cypress_knees(mk: MeshKit) -> void:
	var r := _rng(121)
	for i in 11:
		var a := r.randf_range(0.0, TAU)
		var d := sqrt(r.randf()) * 1.1
		var foot := Vector3(cos(a) * d, -0.3, sin(a) * d)
		var h := r.randf_range(0.2, 0.75) * (1.0 - d * 0.3)
		var head := Vector3(foot.x + r.randf_range(-0.07, 0.07), h, foot.z + r.randf_range(-0.07, 0.07))
		var thick := r.randf_range(0.06, 0.13)
		mk.tube("bark_cypress", foot, head, thick, thick * 0.35, 6)
		mk.sphere("bark_cypress", head, Vector3(thick * 0.42, thick * 0.35, thick * 0.42), 0)

static func _cattails(mk: MeshKit) -> void:
	_blades(mk, 20, 0.45, 0.8, 1.4, 91)
	var r := _rng(92)
	for i in 8:
		var base := Vector3(r.randf_range(-0.35, 0.35), 0, r.randf_range(-0.35, 0.35))
		var top := base + Vector3(r.randf_range(-0.12, 0.12), r.randf_range(1.3, 1.85), r.randf_range(-0.12, 0.12))
		mk.tube("sawgrass_dry", base, top, 0.009, 0.006, 3)
		var head := base.lerp(top, 0.86)
		mk.tube("bark", head, base.lerp(top, 0.97), 0.024, 0.022, 5)

## A low fan palm: pleated fans on short stalks.
static func _palmetto(mk: MeshKit) -> void:
	var r := _rng(113)
	for i in 9:
		var a := TAU * i / 9.0 + r.randf_range(-0.3, 0.3)
		var out := Vector3(cos(a), 0, sin(a))
		var hub := out * r.randf_range(0.2, 0.45) + Vector3.UP * r.randf_range(0.35, 0.85)
		mk.tube("sawgrass_dry", Vector3(out.x * 0.05, 0, out.z * 0.05), hub, 0.022, 0.012, 4)
		var side := Vector3(-out.z, 0, out.x)
		var mat := "needles_palm" if i % 4 else "needles_palm_dry"
		for k in 11:
			var f := (k - 5) / 5.0
			var dir := (out + side * f * 1.25 + Vector3.UP * (0.35 - absf(f) * 0.3)).normalized()
			var len_ := r.randf_range(0.45, 0.68) * (1.0 - absf(f) * 0.25)
			var w := side.rotated(Vector3.UP, -f) * 0.035
			mk.poly(mat, [hub, hub + dir * len_ * 0.5 + w, hub + dir * len_ + Vector3.DOWN * 0.1, hub + dir * len_ * 0.5 - w], Vector3.UP)

static func _driftwood(mk: MeshKit, cols: Array) -> void:
	var r := _rng(131)
	mk.tube("driftwood", Vector3(-1.3, 0.13, 0.0), Vector3(0.1, 0.2, 0.12), 0.13, 0.17, 7)
	mk.tube("driftwood", Vector3(0.1, 0.2, 0.12), Vector3(1.4, 0.12, -0.18), 0.17, 0.09, 7)
	for i in 5:
		var t := r.randf_range(-0.9, 1.0)
		var base := Vector3(t, 0.2, 0.05)
		mk.tube("driftwood", base, base + Vector3(r.randf_range(-0.4, 0.4), r.randf_range(0.15, 0.5), r.randf_range(-0.5, 0.5)), 0.05, 0.012, 5)
	cols.append([Vector3(0.05, 0.17, 0), Vector3(2.6, 0.34, 0.4)])
