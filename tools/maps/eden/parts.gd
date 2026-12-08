extends RefCounted
## Reusable architectural parts for the campus: precast brutalist facade pieces, exposed
## structure, and the cast-iron details of the old conservatory. Everything draws into a
## Gen.Shell; only what a player can walk into collides.
##
## Facade parts work on a wall edge from the shared edge finder. `u` runs along the wall
## and `d` is the distance out from the wall's centre line (its outer face is at HALF).

const Gen := preload("res://tools/maps/everglades/gen.gd")
const HALF := 0.2   # half an exterior wall

static func outward(e: Dictionary) -> float:
	return -1.0 if e.low == "" else 1.0

static func is_exterior(e: Dictionary) -> bool:
	return e.low == "" or e.high == ""

static func face(shell: Gen.Shell, e: Dictionary, mat: String, u0: float, u1: float, y0: float, y1: float, d0: float, d1: float, preset := "") -> void:
	if u1 - u0 < 0.02:
		return
	var u := (u0 + u1) * 0.5
	var off := e.at + outward(e) * (d0 + d1) * 0.5 as float
	var centre := Vector3(u, (y0 + y1) * 0.5, off) if e.axis == "x" else Vector3(off, (y0 + y1) * 0.5, u)
	var size := Vector3(u1 - u0, y1 - y0, d1 - d0) if e.axis == "x" else Vector3(d1 - d0, y1 - y0, u1 - u0)
	if preset == "":
		shell.box(mat, centre, size)
	else:
		shell.solid(mat, centre, size, preset)

static func _point(e: Dictionary, u: float, y: float, d: float) -> Vector3:
	var off: float = e.at + outward(e) * d
	return Vector3(u, y, off) if e.axis == "x" else Vector3(off, y, u)

# ------------------------------------------------------------------ openings

## Precast surround of a recessed window: sill, two blades and a sun hood.
static func window(shell: Gen.Shell, e: Dictionary, o: Array, floor_y: float, hood: float) -> void:
	var lo: float = o[0]
	var hi: float = o[1]
	var head := floor_y + 3.1
	face(shell, e, "concrete_panel", lo - 0.12, hi + 0.12, floor_y + 0.82, floor_y + 0.915, HALF, HALF + 0.22)
	for u: float in [lo - 0.14, hi]:
		face(shell, e, "concrete", u, u + 0.14, floor_y + 0.8, head + 0.16, HALF, HALF + 0.34, "masonry")
	face(shell, e, "concrete", lo - 0.14, hi + 0.14, head, head + 0.14, HALF, HALF + hood)
	# Transom across the pane, which sits back at the inner face.
	face(shell, e, "metal_black", lo + 0.07, hi - 0.07, floor_y + 2.38, floor_y + 2.44, -0.14, -0.08)

## A deep portal round an outside door.
static func portal(shell: Gen.Shell, e: Dictionary, o: Array, floor_y: float) -> void:
	var lo: float = o[0]
	var hi: float = o[1]
	var head: float = floor_y + {"door": 2.14, "shut": 2.14, "arch": 2.8, "entry": 3.2, "dock": 3.1}[o[2]]
	for u: float in [lo - 0.22, hi]:
		face(shell, e, "concrete", u, u + 0.22, -0.03, head + 0.06, HALF, HALF + 0.42, "masonry")
	face(shell, e, "concrete_panel", lo - 0.34, hi + 0.34, head + 0.04, head + 0.26, HALF, HALF + 0.9)

## Architrave round an inside opening, on both faces of the wall.
static func door_frame(shell: Gen.Shell, e: Dictionary, o: Array, floor_y: float, wall: float) -> void:
	var lo: float = o[0]
	var hi: float = o[1]
	var arch: bool = o[2] == "arch"
	var head: float = floor_y + (2.8 if arch else 2.14)
	var mat := "concrete" if arch else "metal_black"
	var wide := 0.14 if arch else 0.07
	var d := wall * 0.5 + (0.035 if arch else 0.02)
	for u: float in [lo - wide, hi]:
		face(shell, e, mat, u, u + wide, floor_y, head, -d, d)
	face(shell, e, mat, lo - wide, hi + wide, head, head + wide, -d - 0.004, d + 0.004)

## Windows and doors of one storey, plus a base course on the ground floor.
static func openings(shell: Gen.Shell, finder: RefCounted, cuts: Dictionary, floor_y: float, hood: float, base_course: bool) -> void:
	for i in finder.edges.size():
		var e: Dictionary = finder.edges[i]
		var ext := is_exterior(e)
		var gaps := []
		for o: Array in cuts[i]:
			if o[2] == "window":
				window(shell, e, o, floor_y, hood)
				continue
			if ext:
				portal(shell, e, o, floor_y)
			else:
				door_frame(shell, e, o, floor_y, 0.16)
			gaps.append(o)
		if ext and base_course:
			gaps.sort_custom(func(a, b): return a[0] < b[0])
			var from: float = e.lo - 0.06
			for o: Array in gaps:
				face(shell, e, "concrete_dark", from, o[0] - 0.222, -0.03, 0.42, HALF - 0.01, HALF + 0.07)
				from = o[1] + 0.222
			face(shell, e, "concrete_dark", from, e.hi + 0.06, -0.03, 0.42, HALF - 0.01, HALF + 0.07)

# ------------------------------------------------------------------ facade furniture

## Cantilevered planting trough, for upper floors and parapets.
static func trough(shell: Gen.Shell, e: Dictionary, u0: float, u1: float, y: float) -> void:
	face(shell, e, "concrete", u0, u1, y, y + 0.1, HALF, HALF + 0.75)
	face(shell, e, "concrete", u0, u1, y + 0.1, y + 0.56, HALF + 0.63, HALF + 0.752)
	for u: float in [u0, u1 - 0.1]:
		face(shell, e, "concrete", u - 0.002, u + 0.102, y + 0.1, y + 0.55, HALF, HALF + 0.63)
	face(shell, e, "dirt", u0 + 0.1, u1 - 0.1, y + 0.1, y + 0.46, HALF + 0.004, HALF + 0.626)

## Breeze-block lattice over an otherwise blind wall.
static func lattice(shell: Gen.Shell, e: Dictionary, u0: float, u1: float, y0: float, y1: float) -> void:
	var nu := maxi(1, int((u1 - u0) / 0.48))
	var nv := maxi(1, int((y1 - y0) / 0.48))
	for i in nu + 1:
		var u := lerpf(u0, u1, float(i) / nu)
		face(shell, e, "concrete", u - 0.045, u + 0.045, y0 - 0.05, y1 + 0.05, HALF, HALF + 0.17)
	for j in nv + 1:
		var y := lerpf(y0, y1, float(j) / nv)
		face(shell, e, "concrete_panel", u0 - 0.05, u1 + 0.05, y - 0.045, y + 0.045, HALF, HALF + 0.145)
	face(shell, e, "concrete_dark", u0, u1, y0, y1, HALF, HALF + 0.012)

## Rainwater pipe from a roof scupper to a gully.
static func downpipe(shell: Gen.Shell, e: Dictionary, u: float, top: float) -> void:
	face(shell, e, "metal_black", u - 0.16, u + 0.16, top - 0.02, top + 0.14, HALF + 0.4, HALF + 0.72)
	shell.mk.tube("metal_black", _point(e, u, top, HALF + 0.52), _point(e, u, top - 0.7, HALF + 0.13), 0.06, 0.06, 6)
	shell.mk.tube("metal_black", _point(e, u, top - 0.7, HALF + 0.13), _point(e, u, 0.12, HALF + 0.13), 0.06, 0.06, 6)
	face(shell, e, "metal_grey", u - 0.25, u + 0.25, 0.0, 0.07, HALF + 0.075, HALF + 0.5)

## Capping stone on a parapet whose top is at `y`.
static func coping(shell: Gen.Shell, e: Dictionary, y: float) -> void:
	face(shell, e, "concrete_panel", e.lo - 0.2, e.hi + 0.2, y - 0.01, y + 0.09, -0.15, 0.27)

# ------------------------------------------------------------------ structure

## A column with a footing block and a drop panel under the slab.
static func column(shell: Gen.Shell, x: float, z: float, side: float, h: float, base: float) -> void:
	shell.solid("concrete_in", Vector3(x, base + h * 0.5, z), Vector3(side, h, side), "masonry")
	shell.box("concrete_dark", Vector3(x, base + 0.07, z), Vector3(side + 0.14, 0.13, side + 0.14))
	shell.box("panel_in", Vector3(x, base + h - 0.33, z), Vector3(side + 0.3, 0.16, side + 0.3))
	shell.box("panel_in", Vector3(x, base + h - 0.14, z), Vector3(side + 0.62, 0.22, side + 0.62))

## Finished soffit under a slab at `y`, with beams across the short span below it.
static func ceiling(shell: Gen.Shell, r: Rect2, y: float, beams := true, soffit := "panel_in") -> void:
	var c := r.get_center()
	shell.box(soffit, Vector3(c.x, y - 0.012, c.y), Vector3(r.size.x - 0.02, 0.016, r.size.y - 0.02))
	if not beams or minf(r.size.x, r.size.y) < 4.5:
		return
	var along_x := r.size.x >= r.size.y
	var long := r.size.x if along_x else r.size.y
	var n := int(long / 3.4)
	for k in range(1, n):
		var t := float(k) / n
		var at := Vector3(lerpf(r.position.x, r.end.x, t), y - 0.21, c.y) if along_x else Vector3(c.x, y - 0.21, lerpf(r.position.y, r.end.y, t))
		shell.box("concrete_in", at, Vector3(0.28, 0.4, r.size.y) if along_x else Vector3(r.size.x, 0.4, 0.28))

## Sloped soffit, side strings and nosings for a flight built along z.
static func stair_trim(shell: Gen.Shell, x: float, width: float, z0: float, y0: float, z1: float, y1: float) -> void:
	var rise := y1 - y0
	var run := z1 - z0
	var angle := atan2(rise if run < 0.0 else -rise, absf(run))
	var basis := Basis(Vector3.RIGHT, angle)
	var mid := Vector3(x, (y0 + y1) * 0.5, (z0 + z1) * 0.5)
	var length := Vector2(run, rise).length()
	var rot := Vector3(rad_to_deg(angle), 0, 0)
	var steps := maxi(2, roundi(absf(rise) / 0.175))
	for i in steps:
		var t := (i + 1.0) / steps if rise > 0.0 else float(i) / steps
		var top := y0 + rise * (i + 0.5) / steps
		var z := z0 + run * (t - (1.0 / steps if rise > 0.0 else 0.0))
		shell.box("metal_black", Vector3(x, top + 0.002, z), Vector3(width - 0.1, 0.012, 0.05))
	if absf(rise) < 1.5:
		return
	shell.box("concrete", mid - basis * Vector3.UP * 0.34, Vector3(width - 0.06, 0.16, length - 0.5), rot)
	for side: float in [-1.0, 1.0]:
		shell.box("concrete_panel", mid + Vector3(side * (width * 0.5 + 0.015), 0, 0) - basis * Vector3.UP * 0.2, Vector3(0.07, 0.42, length), rot)

# ------------------------------------------------------------------ rooftop

static func plant_unit(shell: Gen.Shell, x: float, z: float, sx: float, sz: float, h: float, base: float) -> void:
	for dz: float in [-sz * 0.35, sz * 0.35]:
		shell.box("concrete_dark", Vector3(x, base + 0.14, z + dz), Vector3(sx + 0.2, 0.28, 0.3))
	shell.box("metal_grey", Vector3(x, base + 0.28 + h * 0.5, z), Vector3(sx, h, sz))
	shell.box("metal_black", Vector3(x, base + 0.28 + h * 0.5, z), Vector3(sx + 0.03, h * 0.45, sz * 0.6))
	shell.mk.cyl("metal_black", Vector3(x, base + 0.34 + h, z), minf(sx, sz) * 0.3, 0.1, 10)

static func duct(shell: Gen.Shell, a: Vector3, b: Vector3, side := 0.5) -> void:
	var c := (a + b) * 0.5
	var d := (b - a).abs()
	shell.box("metal_grey", c, Vector3(maxf(d.x, side), maxf(d.y, side), maxf(d.z, side)))

## Lattice radio mast with two dishes: the campus's tallest landmark.
static func mast(shell: Gen.Shell, x: float, z: float, base: float, h: float) -> void:
	var feet := [Vector3(-0.5, 0, -0.5), Vector3(0.5, 0, -0.5), Vector3(0.5, 0, 0.5), Vector3(-0.5, 0, 0.5)]
	var at := Vector3(x, base, z)
	for i in 4:
		shell.mk.tube("metal_grey", at + feet[i], at + feet[i] * 0.3 + Vector3.UP * h, 0.05, 0.035, 5)
		for k in 6:
			var y0 := h * k / 6.0
			var y1 := h * (k + 1) / 6.0
			shell.mk.tube("metal_grey", at + feet[i] * (1.0 - 0.7 * y0 / h) + Vector3.UP * y0, at + feet[(i + 1) % 4] * (1.0 - 0.7 * y1 / h) + Vector3.UP * y1, 0.018, 0.018, 4)
	for def: Array in [[0.55, 0.62, 0.0], [0.78, 0.45, PI * 0.65]]:
		var dir := Vector3(sin(def[2]), 0, cos(def[2]))
		var hub := at + Vector3.UP * h * float(def[0]) + dir * 0.45
		shell.mk.tube("concrete_white", hub, hub + dir * 0.22, 0.1, def[1], 12)

# ------------------------------------------------------------------ conservatory ironwork

## A half-round of iron between two springing points on the same height.
static func arch(shell: Gen.Shell, mat: String, a: Vector3, b: Vector3, rise: float, radius := 0.028, segments := 7) -> void:
	var last := a
	for i in range(1, segments + 1):
		var t := float(i) / segments
		var p := a.lerp(b, t) + Vector3.UP * sin(PI * t) * rise
		shell.mk.tube(mat, last, p, radius, radius, 4, false)
		last = p

## Spike-and-knop finial standing on `at`.
static func finial(shell: Gen.Shell, at: Vector3, h := 0.7) -> void:
	shell.mk.tube("rust", at, at + Vector3.UP * h * 0.45, 0.07, 0.03, 6)
	shell.mk.sphere("rust", at + Vector3.UP * h * 0.55, Vector3(0.09, 0.09, 0.09))
	shell.mk.tube("rust", at + Vector3.UP * h * 0.6, at + Vector3.UP * h, 0.025, 0.004, 5)

## Ridge cresting: a rail of small spikes with a finial at each end.
static func cresting(shell: Gen.Shell, a: Vector3, b: Vector3) -> void:
	shell.mk.tube("rust", a + Vector3.UP * 0.18, b + Vector3.UP * 0.18, 0.018, 0.018, 4)
	var n := maxi(1, int(a.distance_to(b) / 0.32))
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		shell.mk.tube("rust", p, p + Vector3.UP * (0.3 if i % 2 == 0 else 0.22), 0.016, 0.004, 4)
	finial(shell, a)
	finial(shell, b)

## Brick pier with a stone cap, closing a run of plinth.
static func pier(shell: Gen.Shell, x: float, z: float) -> void:
	shell.solid("brick", Vector3(x, 0.55, z), Vector3(0.52, 1.1, 0.52), "masonry")
	shell.box("concrete_panel", Vector3(x, 1.14, z), Vector3(0.64, 0.12, 0.64))
	shell.box("concrete_panel", Vector3(x, 1.23, z), Vector3(0.42, 0.08, 0.42))

## Slender iron column with a capital and two curved brackets along `axis`.
static func iron_column(shell: Gen.Shell, x: float, z: float, h: float, axis: Vector3) -> void:
	shell.mk.tube("rust", Vector3(x, 0.0, z), Vector3(x, 0.35, z), 0.13, 0.09, 8)
	shell.mk.tube("rust", Vector3(x, 0.35, z), Vector3(x, h - 0.2, z), 0.065, 0.055, 8)
	shell.mk.tube("rust", Vector3(x, h - 0.2, z), Vector3(x, h, z), 0.07, 0.14, 8)
	shell.collide("metal", Vector3(x, h * 0.5, z), Vector3(0.18, h, 0.18))
	for s: float in [-1.0, 1.0]:
		var last := Vector3(x, h - 0.8, z)
		for i in range(1, 6):
			var t := i / 5.0 * PI * 0.5
			var p := Vector3(x, h - 0.8 + 0.75 * sin(t), z) + axis * s * 0.75 * (1.0 - cos(t))
			shell.mk.tube("rust", last, p, 0.028, 0.028, 4, false)
			last = p
