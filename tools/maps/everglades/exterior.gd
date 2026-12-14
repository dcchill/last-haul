extends RefCounted
## The outside of a camp building: lapped siding, cased windows, crimped roofing, porch
## framing, drainage and fittings. Opt in with the spec key "exterior" (exterior_specs.gd).
## Walls, roof sheets, porch decks and posts keep the collision the plain building has:
## shells.gd still places it, and this only draws over it.
##
## Two outputs: the shell mesh, and a separate "Exterior" scene with the close detail
## (drawn near only, no shadow), the new solid objects and their collision.
##
## Keys of "exterior":
##   siding, trim, core:  material keys of the boards, the trim and the wall behind them
##   decay:     0 to 1, how many boards are short, slipped, replaced or gone
##   shutters:  {room id: "side" | "flap" | ""}
##   gutters:   [[roof index, "N" or "S", from, to, downpipe at from?, at to?]]
##   hoods:     [[side of the building, u, width]] tin hoods over doors without a porch
##   sign:      a framed board on the roof: text, at, width, y, foot, back, board, ink,
##              slip (letter index -> [degrees, drop]), fish
##   yard:      [[method of exterior_yard.gd, arguments...]] fittings and new solids

const Gen := preload("res://tools/maps/everglades/gen.gd")
const Boards := preload("res://tools/maps/everglades/boards.gd")
const Metalwork := preload("res://tools/maps/everglades/metalwork.gd")

const LAP := 0.15
const EXT_T := 0.3
const FOOT := 0.3
const FACE := 0.03
const GALV := "pbr_steel_galvanised@weathered"
const IRON := "pbr_steel_dark@rusted"

var b: RefCounted
var spec: Dictionary
var x: Dictionary
var mk: MeshKit
var wood: Boards
var metal: Metalwork
var siding: String
var trim: String
var core: String
var decay: float
## Close detail by stretch of wall: name -> {"mk", "wood", "metal"}
var near := {}
## New objects outside, with collision. They cast shadows and draw as far as the yard.
var solids := Gen.Shell.new()
var yard_wood: Boards
var yard_metal: Metalwork
## Nodes to hang in the Exterior scene: [node, name].
var extra: Array = []
## What the building casts its shadow with: plain blocks inside the drawn shell, so the sun's
## cascades never draw the boards.
var shade := MeshKit.new()

func _init(builder: RefCounted) -> void:
	b = builder
	spec = b.spec
	x = spec.exterior
	mk = b.shell.mk
	wood = Boards.new(mk, hash(b.name_ + "wood"))
	metal = Metalwork.new(mk, hash(b.name_ + "metal"))
	yard_wood = Boards.new(solids.mk, hash(b.name_ + "yard"))
	yard_metal = Metalwork.new(solids.mk, hash(b.name_ + "yard") + 1)
	siding = x.get("siding", "pbr_planks_grey@silvered")
	trim = x.get("trim", "pbr_wood_dark@silvered")
	core = x.get("core", "pbr_planks_dark@silvered")
	decay = x.get("decay", 0.4)
	b.shell.skins.append(wood)
	solids.skins.append(yard_wood)

func stream(salt: String) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash(b.name_ + "/" + salt)
	return r

## Where the close detail of one stretch of wall goes.
func close_up(cluster: String) -> Dictionary:
	if not near.has(cluster):
		var kit := MeshKit.new()
		near[cluster] = {"mk": kit, "wood": Boards.new(kit, hash(cluster)), "metal": Metalwork.new(kit, hash(cluster) + 1)}
	return near[cluster]

# ------------------------------------------------------------------ places on a wall

static func out_of(e: Dictionary) -> float:
	return -1.0 if e.low == "" else 1.0

## A point `u` along the wall, `y` up and `off` metres out from its outside face.
static func on(e: Dictionary, u: float, y: float, off: float) -> Vector3:
	var d: float = float(e.at) + out_of(e) * (EXT_T * 0.5 + off)
	return Vector3(u, y, d) if e.axis == "x" else Vector3(d, y, u)

static func normal(e: Dictionary) -> Vector3:
	return Vector3(0, 0, out_of(e)) if e.axis == "x" else Vector3(out_of(e), 0, 0)

static func along(e: Dictionary) -> Vector3:
	return Vector3.RIGHT if e.axis == "x" else Vector3.BACK

static func side_of(e: Dictionary) -> String:
	if e.axis == "x":
		return "S" if out_of(e) > 0.0 else "N"
	return "E" if out_of(e) > 0.0 else "W"

static func cluster_of(e: Dictionary) -> String:
	return "%s%d" % [side_of(e), roundi(absf(e.at) * 10.0)]

## A board against the wall, upright grain if `stand`. `tilt` turns it in the wall's plane.
func plate(w: Boards, e: Dictionary, u0: float, u1: float, y0: float, y1: float, o0: float, o1: float, key: String, stand := false, tone := 1.0, tilt := 0.0, bevel := 0.004) -> void:
	var c := on(e, (u0 + u1) * 0.5, (y0 + y1) * 0.5, (o0 + o1) * 0.5)
	var basis := Basis(normal(e), deg_to_rad(tilt))
	var size := Vector3(u1 - u0, y1 - y0, o1 - o0) if e.axis == "x" else Vector3(o1 - o0, y1 - y0, u1 - u0)
	w.board(key, Transform3D(basis, c), size, 1 if stand else (0 if e.axis == "x" else 2), tone, bevel, -normal(e) if absf(o0) < 0.002 else Vector3.ZERO)

## A plain block against the wall, in world-projected material.
func block(m: MeshKit, e: Dictionary, u0: float, u1: float, y0: float, y1: float, o0: float, o1: float, key: String, chamfer := 0.0) -> void:
	var size := Vector3(u1 - u0, y1 - y0, o1 - o0) if e.axis == "x" else Vector3(o1 - o0, y1 - y0, u1 - u0)
	m.box(key, on(e, (u0 + u1) * 0.5, (y0 + y1) * 0.5, (o0 + o1) * 0.5), size, chamfer)

## +1 where the wall ends in an outside corner, -1 in an inside one, 0 where it runs on.
func corner(e: Dictionary, end: int) -> int:
	var u: float = (e.lo if end == 0 else e.hi) + (end * 2.0 - 1.0) * 0.4
	if _indoors(e, u, 0.3):
		return -1
	return 0 if _indoors(e, u, -0.6) else 1

func _indoors(e: Dictionary, u: float, off: float) -> bool:
	var p := on(e, u, 0.0, off)
	for r: Dictionary in b.rooms.values():
		if (r.rect as Rect2).has_point(Vector2(p.x, p.z)):
			return true
	return false

## Where the wall's finished face ends: past an outside corner, short of an inside one.
func reach(e: Dictionary, end: int) -> float:
	return (e.lo if end == 0 else e.hi) + (end * 2.0 - 1.0) * corner(e, end) * EXT_T * 0.5

func outside() -> Array:
	return b.edges.filter(func(e): return b._exterior(e))

func openings_of(e: Dictionary) -> Array:
	return b.openings.filter(func(o): return o.edge == e)

func head_of(o: Dictionary) -> float:
	match String(o.kind):
		"window":
			return b.HEAD
		"dock":
			return minf(b.DOCK_H, float(spec.h) + 0.06 - 0.35)
		"arch":
			return 2.5
	return b.DOOR_H

# ------------------------------------------------------------------ siding

## Height the wall boards run to: under the rafters on an eave side.
func wall_top() -> float:
	return float(spec.h) + 0.24

## Lapped boards over every outside wall, with the openings left clear.
func walls() -> void:
	for e: Dictionary in outside():
		var holes := []
		for o: Dictionary in openings_of(e):
			if o.kind == "window":
				holes.append([o.lo - 0.1, o.hi + 0.1, b.SILL - 0.12, b.HEAD + 0.13])
			else:
				var side := 0.14 if o.kind == "dock" else 0.1
				holes.append([o.lo - side, o.hi + side, -1.0, head_of(o) + (0.3 if o.kind == "dock" else 0.13)])
		laps(e, reach(e, 0), reach(e, 1), FOOT, wall_top(), holes, Callable())

## `clip` gives the [from, to] a gable allows at a height; empty for a plain wall.
func laps(e: Dictionary, lo: float, hi: float, y0: float, y1: float, holes: Array, clip: Callable) -> void:
	var line := "%s%.2f%+d" % [e.axis, e.at, int(out_of(e))]
	for k in range(int(floor(y0 / LAP + 0.001)), int(ceil(y1 / LAP - 0.001))):
		var foot := k * LAP
		# Courses are seeded by wall line, so boards run on where the rooms behind change.
		var rng := stream("%s#%d" % [line, k])
		var boards := []
		var at := -60.0 - rng.randf() * 4.0
		while at < hi:
			var length := rng.randi_range(4, 8) * 0.61
			var roll := rng.randf()
			var bd := {"lo": at, "hi": at + length, "tone": rng.randf_range(0.74, 1.0), "uv": Vector2(rng.randf() * 3.0, (rng.randi_range(0, 11) + 0.5) * Boards.pitch(siding)),
				"key": siding, "state": "", "lift": rng.randf_range(0.0, 0.003), "cut": rng.randf_range(0.25, 0.8), "warm": rng.randf_range(-0.03, 0.04)}
			if roll < 0.008 * decay:
				bd.state = "gone"
			elif roll < 0.03 * decay:
				bd.state = "short"
			elif roll < 0.1 * decay:
				bd.state = "slipped"
			elif roll < 0.16 * decay:
				bd.key = x.get("patch", "pbr_planks_bare@silvered")
			boards.append(bd)
			at += length
		# A course splits where an opening starts or ends part way up it.
		var first := maxf(foot, y0)
		var last := minf(foot + LAP, y1)
		var cuts := [first, last]
		for h: Array in holes:
			for y: float in [h[2], h[3]]:
				if y > first + 0.004 and y < last - 0.004 and not cuts.has(y):
					cuts.append(y)
		cuts.sort()
		for c in cuts.size() - 1:
			_course(e, boards, k, cuts[c], cuts[c + 1], lo, hi, holes, clip, cuts.size() == 2)

func _course(e: Dictionary, boards: Array, k: int, ya: float, yb: float, lo: float, hi: float, holes: Array, clip: Callable, whole: bool) -> void:
	if yb - ya < 0.004:
		return
	var foot := k * LAP
	var mid := (ya + yb) * 0.5
	var free := [[lo, hi]]
	for h: Array in holes:
		if h[2] < mid and h[3] > mid:
			var next := []
			for f: Array in free:
				if h[1] <= f[0] or h[0] >= f[1]:
					next.append(f)
					continue
				next.append([f[0], h[0]])
				next.append([h[1], f[1]])
			free = next.filter(func(f): return f[1] - f[0] > 0.01)
	var ca := [lo, hi]
	var cb := [lo, hi]
	if clip.is_valid():
		ca = clip.call(ya)
		cb = clip.call(yb)
	if ca[1] - ca[0] < 0.05:
		return
	for bd: Dictionary in boards:
		if bd.state == "gone":
			continue
		for f: Array in free:
			var p0 := maxf(f[0], bd.lo + 0.0004)
			var p1 := minf(f[1], bd.hi - 0.0004)
			var ragged := 0.0
			if bd.state == "short" and p1 - p0 > 1.2:
				p1 -= 0.25 + 0.45 * float(bd.cut)
				ragged = 0.09 * (1.0 if k % 2 == 0 else -1.0)
			var a0 := maxf(p0, ca[0])
			var a1 := minf(p1, ca[1])
			if a1 - a0 < 0.015:
				continue
			var t0 := clampf(p0, cb[0], cb[1])
			var t1 := clampf(p1 + ragged, cb[0], cb[1])
			var sag := 0.0
			if bd.state == "slipped" and p1 - p0 > 1.5 and whole and not clip.is_valid():
				sag = 0.02 + 0.03 * float(bd.cut)
			_lap(e, bd, foot, ya, yb, a0, a1, t0, t1, sag)

## How far out a lapped board's face is at height `y`.
func _proud(bd: Dictionary, foot: float, y: float, sag: float) -> float:
	return lerpf(FACE, 0.011, (y - foot) / LAP) + float(bd.lift) + sag * 0.35

## Splash and algae near the ground, and the shadow each lap throws on the one below.
func _weather(bd: Dictionary, foot: float, y: float) -> Color:
	var t: float = float(bd.tone) * lerpf(1.0, 0.8, clampf((y - foot) / LAP, 0.0, 1.0))
	var warm: float = bd.warm
	var c := Color(t + warm * 0.5, t, t - warm)
	c = c.lerp(Color(t * 0.62, t * 0.68, t * 0.5), smoothstep(1.15, 0.28, y) * 0.75)
	return Color(clampf(c.r, 0.0, 1.0), clampf(c.g, 0.0, 1.0), clampf(c.b, 0.0, 1.0))

func _lap(e: Dictionary, bd: Dictionary, foot: float, ya: float, yb: float, a0: float, a1: float, t0: float, t1: float, sag: float) -> void:
	var dir := along(e)
	var oa := _proud(bd, foot, ya, sag)
	var ob := _proud(bd, foot, yb, sag)
	var low := _weather(bd, foot, ya)
	var high := _weather(bd, foot, yb)
	var mid := on(e, 0.0, foot + LAP * 0.5, 0.02)
	var pts := [on(e, a0, ya, oa), on(e, a1, ya - sag, oa), on(e, t1, yb - sag, ob), on(e, t0, yb, ob)]
	wood.face(bd.key, pts, normal(e), dir, mid, bd.uv, LAP, [low, low, high, high])
	if ya > foot + 0.004:
		return
	# The lower edge, which throws the shadow line.
	var lip := [on(e, a0, ya, oa), on(e, a1, ya - sag, oa), on(e, a1, ya - sag, 0.004), on(e, a0, ya, 0.004)]
	wood.face(bd.key, lip, Vector3.DOWN, dir, mid, bd.uv, FACE, [Color(low.r * 0.5, low.g * 0.5, low.b * 0.5)], normal(e) + Vector3.DOWN * 0.35)

## Nail heads where the boards cross a stud, close up only.
func nails(e: Dictionary, holes: Array) -> void:
	var kit: MeshKit = close_up(cluster_of(e)).mk
	var rng := stream("nails%s%.2f%.2f" % [e.axis, e.at, e.lo])
	var n := normal(e)
	var r := 0.0055
	var d := along(e) * r
	var up := Vector3.UP * r
	for i in range(int(ceil(reach(e, 0) / 0.61)), int(floor(reach(e, 1) / 0.61)) + 1):
		for k in range(2, int(2.6 / LAP)):
			var u := i * 0.61 + rng.randf_range(-0.008, 0.008)
			var y := k * LAP + 0.028
			var hidden := rng.randf() < 0.12
			for h: Array in holes:
				hidden = hidden or (u > h[0] - 0.02 and u < h[1] + 0.02 and y > h[2] - 0.02 and y < h[3] + 0.02)
			if hidden:
				continue
			var c := on(e, u, y, FACE + 0.0015)
			kit.quad(IRON, c - d - up, c + d - up, c + d + up, c - d + up, n)

# ------------------------------------------------------------------ foot, corners

func base() -> void:
	var concrete := "pbr_concrete@abandoned"
	for e: Dictionary in outside():
		var from := reach(e, 0)
		var to := reach(e, 1)
		# One wall of each corner runs past the other, so their ends never share a plane.
		var wrap := 1.0 if e.axis == "x" else 0.0
		var runs := []
		var at := from - (0.05 * wrap if corner(e, 0) > 0 else 0.0)
		var doors := openings_of(e).filter(func(o): return o.kind != "window")
		doors.sort_custom(func(p, q): return p.lo < q.lo)
		for o: Dictionary in doors:
			var side := 0.13 if o.kind == "dock" else 0.1
			runs.append([at, o.lo - side])
			at = o.hi + side
		runs.append([at, to + (0.05 * wrap if corner(e, 1) > 0 else 0.0)])
		for r: Array in runs:
			if r[1] - r[0] < 0.08:
				continue
			block(mk, e, r[0], r[1], -0.3, 0.245, -0.01, 0.05, concrete, 0.012)
			# Water table that throws the rain clear of the slab.
			plate(wood, e, r[0], r[1], 0.247, 0.3, 0.0, 0.062, trim, false, 0.8)
		for end in 2:
			var kind := corner(e, end)
			var u := from if end == 0 else to
			var s := end * 2.0 - 1.0
			if kind > 0:
				var past := u + s * 0.044 * wrap
				plate(wood, e, minf(u - s * 0.105, past), maxf(u - s * 0.105, past), FOOT + 0.001, wall_top() + 0.02, 0.0, 0.044, upright(), true)
			elif kind < 0 and e.axis == "x":
				plate(wood, e, minf(u, u - s * 0.05), maxf(u, u - s * 0.05), FOOT + 0.001, wall_top(), 0.0, 0.05, upright(), true)

## Stock for posts and corner boards.
func upright() -> String:
	return x.get("corner", trim)

# ------------------------------------------------------------------ windows

## `state` is "boarded", "glazed" or "open", as the building always rolled it.
func window(e: Dictionary, o: Dictionary, state: String) -> void:
	var lo: float = o.lo
	var hi: float = o.hi
	var sill: float = b.SILL
	var head: float = b.HEAD
	var rng := stream("win%s%.2f/%.2f" % [e.axis, e.at, lo])
	# Through the wall: the liner both sides see. Its outside edge sits behind the casing.
	for part: Array in [[lo, hi, sill, sill + 0.06, false], [lo, hi, head - 0.06, head, false], [lo, lo + 0.06, sill + 0.06, head - 0.06, true], [hi - 0.06, hi, sill + 0.06, head - 0.06, true]]:
		plate(wood, e, part[0], part[1], part[2], part[3], -EXT_T - 0.02, 0.0, "pbr_wood_dark@silvered", part[4], 0.95)
	# Casing, capped so the rain runs off, over a sill with horns and an apron.
	for side: float in [-1.0, 1.0]:
		var edge := lo if side < 0.0 else hi
		plate(wood, e, minf(edge - side * 0.012, edge + side * 0.112), maxf(edge - side * 0.012, edge + side * 0.112), sill, head, 0.0, 0.045, trim, true)
	plate(wood, e, lo - 0.135, hi + 0.135, head, head + 0.125, 0.0, 0.048, trim)
	plate(wood, e, lo - 0.155, hi + 0.155, head + 0.125, head + 0.147, 0.0, 0.082, trim, false, 0.85)
	plate(wood, e, lo - 0.15, hi + 0.15, sill - 0.042, sill, -0.03, 0.092, trim, false, 0.95)
	plate(wood, e, lo - 0.11, hi + 0.11, sill - 0.125, sill - 0.042, 0.0, 0.036, trim, false, 0.8)
	if state != "open":
		var mid := (sill + head) * 0.5
		sash(e, lo + 0.06, hi - 0.06, mid - 0.02, head - 0.06, -0.075, rng, 0.1 if state == "glazed" else 0.55)
		sash(e, lo + 0.06, hi - 0.06, sill + 0.06, mid + 0.02, -0.112, rng, 0.2 if state == "glazed" else 0.7)
	else:
		# The sashes are out and only their channels are left.
		plate(wood, e, lo + 0.06, lo + 0.1, sill + 0.06, head - 0.06, -0.11, -0.04, trim, true, 0.7)
		plate(wood, e, hi - 0.1, hi - 0.06, sill + 0.06, head - 0.06, -0.11, -0.04, trim, true, 0.7)
	if state == "boarded":
		block(shade, e, lo, hi, sill, head, -0.02, 0.02, trim)
		_boarded(e, lo, hi, rng)
		return
	match String(x.get("shutters", {}).get(o.a, "side")):
		"side":
			for side: float in [-1.0, 1.0]:
				if rng.randf() >= 0.2:
					shutter(e, lo if side < 0.0 else hi, side, sill - 0.02, head + 0.02, rng)
		"flap":
			flap(e, lo - 0.08, hi + 0.08, head + 0.1, rng)

## One sash: stiles, rails and a middle bar around two lights, some of them broken.
func sash(e: Dictionary, u0: float, u1: float, y0: float, y1: float, off: float, rng: RandomNumberGenerator, broken: float) -> void:
	var key: String = x.get("sash", "pbr_planks_white@silvered")
	for side: float in [-1.0, 1.0]:
		var u := u0 if side < 0.0 else u1
		plate(wood, e, minf(u, u - side * 0.045), maxf(u, u - side * 0.045), y0, y1, off, off + 0.034, key, true, 0.9, 0.0, 0.003)
	plate(wood, e, u0 + 0.045, u1 - 0.045, y0, y0 + 0.055, off, off + 0.034, key, false, 0.85, 0.0, 0.003)
	plate(wood, e, u0 + 0.045, u1 - 0.045, y1 - 0.042, y1, off, off + 0.034, key, false, 0.9, 0.0, 0.003)
	var mid := (u0 + u1) * 0.5
	plate(wood, e, mid - 0.011, mid + 0.011, y0 + 0.055, y1 - 0.042, off + 0.004, off + 0.03, key, true, 0.9, 0.0, 0.0)
	var glass := "pbr_glass_clear@dirty"
	for light: Array in [[u0 + 0.045, mid - 0.011], [mid + 0.011, u1 - 0.045]]:
		var a := on(e, light[0], y0 + 0.055, off + 0.017)
		var across := along(e) * (float(light[1]) - float(light[0]))
		var up := Vector3.UP * (y1 - y0 - 0.097)
		if rng.randf() >= broken:
			mk.quad(glass, a, a + across, a + across + up, a + up, normal(e))
			continue
		# Shards still held by the putty.
		for q: Array in [[a, across, up], [a + across, -across, up], [a + across + up, -across, -up], [a + up, across, -up]]:
			if rng.randf() >= 0.3:
				mk.poly(glass, [q[0], q[0] + q[1] * rng.randf_range(0.25, 0.85), q[0] + q[1] * rng.randf_range(0.05, 0.2) + q[2] * rng.randf_range(0.12, 0.3), q[0] + q[2] * rng.randf_range(0.2, 0.75)], normal(e))

## Storm boards nailed over the casing in a hurry.
func _boarded(e: Dictionary, lo: float, hi: float, rng: RandomNumberGenerator) -> void:
	var kit: MeshKit = close_up(cluster_of(e)).mk
	var y: float = b.SILL + rng.randf_range(0.0, 0.06)
	var i := 0
	while y < b.HEAD - 0.1:
		var wide := rng.randf_range(0.17, 0.24)
		var from := lo - rng.randf_range(0.03, 0.17)
		var to := hi + rng.randf_range(0.03, 0.17)
		var tilt := rng.randf_range(-2.5, 2.5)
		if i == 2:
			# One board has split off its nails at one end.
			tilt = 12.0 if rng.randf() < 0.5 else -12.0
		var key := "pbr_planks_bare@silvered" if i % 3 else "pbr_planks_grey@silvered"
		var o := 0.049 + 0.021 * (i % 2)
		plate(wood, e, from, to, y, y + wide, o, o + 0.02, key, false, 0.95, tilt)
		# Nails follow the board as it tilts about its middle.
		var turn := Basis(normal(e), deg_to_rad(tilt))
		var c := on(e, (from + to) * 0.5, y + wide * 0.5, o + 0.022)
		for side: float in [-1.0, 1.0]:
			for dy: float in [-0.22, 0.22]:
				var u := (lo if side < 0.0 else hi) + side * 0.02 - (from + to) * 0.5
				kit.cyl(IRON, c + turn * (along(e) * u + Vector3.UP * wide * dy), 0.007, 0.006, 6, normal(e))
		y += wide + rng.randf_range(0.03, 0.14)
		i += 1

## A ledged and braced board shutter folded back on the wall.
func shutter(e: Dictionary, edge: float, side: float, y0: float, y1: float, rng: RandomNumberGenerator) -> void:
	var width := 0.6
	var hinge := edge + side * 0.118
	# Only where there is bare wall to fold against.
	var far := hinge + side * (width + 0.03)
	if far < reach(e, 0) + 0.12 or far > reach(e, 1) - 0.12:
		return
	for o: Dictionary in openings_of(e):
		if o.lo - 0.13 < maxf(hinge, far) and o.hi + 0.13 > minf(hinge, far):
			return
	var key: String = x.get("shutter", "pbr_planks_green@aged")
	var sag := rng.randf_range(-0.6, 0.6)
	if rng.randf() < 0.3 * decay + 0.08:
		# The bottom hinge has gone, so the free edge drops.
		sag = rng.randf_range(3.0, 6.0) * signf((normal(e).cross(along(e) * side)).dot(Vector3.DOWN))
	var pivot := on(e, hinge, y1 - 0.2, 0.0)
	var swing := Transform3D(Basis(normal(e), deg_to_rad(sag)), pivot) * Transform3D(Basis.IDENTITY, -pivot)
	mk.push(swing)
	var n := 4
	for i in n:
		var u := hinge + side * (i + 0.5) * width / n
		var short := rng.randf_range(0.2, 0.5) if rng.randf() < 0.08 * decay else 0.0
		plate(wood, e, u - width / n * 0.5 + 0.002, u + width / n * 0.5 - 0.002, y0 + short, y1, 0.05, 0.072, key, true, 0.97)
	var a := minf(hinge, hinge + side * width)
	for y: float in [y0 + 0.2, y1 - 0.2]:
		plate(wood, e, a + 0.02, a + width - 0.02, y - 0.05, y + 0.05, 0.072, 0.095, key, false, 0.88)
	wood.beam(key, on(e, hinge + side * 0.06, y0 + 0.25, 0.0835), on(e, hinge + side * (width - 0.06), y1 - 0.25, 0.0835), 0.022, 0.09, Vector3.UP, 0.85)
	mk.pop()
	var kit: MeshKit = close_up(cluster_of(e)).mk
	kit.push(swing)
	for y: float in [y0 + 0.2, y1 - 0.2]:
		var h0 := minf(hinge - side * 0.07, hinge + side * 0.34)
		block(kit, e, h0, h0 + 0.41, y - 0.016, y + 0.016, 0.0952, 0.1, IRON)
		kit.cyl(IRON, on(e, hinge, y, 0.1), 0.012, 0.07, 8)
		for d: float in [0.08, 0.2, 0.31]:
			kit.cyl(IRON, on(e, hinge + side * d, y, 0.101), 0.007, 0.006, 6, normal(e))
	kit.pop()

## A storm flap hinged along its top and propped open with two sticks, like an awning.
func flap(e: Dictionary, lo: float, hi: float, top: float, rng: RandomNumberGenerator) -> void:
	var key: String = x.get("shutter", "pbr_planks_green@aged")
	var length: float = top - b.SILL - 0.02
	var open := rng.randf_range(68.0, 75.0)
	var n := normal(e)
	var hinge := on(e, (lo + hi) * 0.5, top + 0.06, 0.1)
	var turn := Basis(Vector3.DOWN.cross(n).normalized(), deg_to_rad(open))
	var down := turn * Vector3.DOWN
	var face := turn * n
	var d := along(e)
	var count := maxi(6, int((hi - lo) / 0.17))
	var w := (hi - lo) / count
	var frame := Basis(d, -down, d.cross(-down))
	for i in count:
		var u := -(hi - lo) * 0.5 + (i + 0.5) * w
		var short := rng.randf_range(0.0, 0.015)
		wood.board(key, Transform3D(frame, hinge + d * u + down * (length - short) * 0.5), Vector3(w - 0.004, length - short, 0.022), 1, 0.5)
	for t: float in [0.16, 0.84]:
		wood.board(key, Transform3D(frame, hinge + down * length * t - face * 0.022), Vector3(hi - lo - 0.06, 0.1, 0.022), 0, 0.8)
	for side: float in [-1.0, 1.0]:
		var u := side * ((hi - lo) * 0.5 - 0.1)
		wood.beam(trim, on(e, (lo + hi) * 0.5 + u, b.SILL, 0.07), hinge + d * u + down * length * 0.84 - face * 0.04, 0.035, 0.035, n)
	var kit: MeshKit = close_up(cluster_of(e)).mk
	for side: float in [-1.0, 1.0]:
		var c := hinge + d * side * (hi - lo) * 0.36
		kit.cyl(IRON, c, 0.013, 0.1, 8, d)
		kit.push(Transform3D(frame, c + down * 0.17 + face * 0.014))
		kit.box(IRON, Vector3.ZERO, Vector3(0.04, 0.34, 0.005))
		kit.pop()

# ------------------------------------------------------------------ doors

func door(e: Dictionary, o: Dictionary) -> void:
	var lo: float = o.lo
	var hi: float = o.hi
	var head := head_of(o)
	if o.kind == "dock":
		roller(e, lo, hi, head)
		return
	# Liner on the weather side of the leaf, casing, cap and a worn sill.
	plate(wood, e, lo, lo + 0.02, 0.06, head, -0.12, 0.0, trim, true, 0.85)
	plate(wood, e, hi - 0.02, hi, 0.06, head, -0.12, 0.0, trim, true, 0.85)
	plate(wood, e, lo + 0.02, hi - 0.02, head - 0.02, head, -0.12, 0.0, trim, false, 0.8)
	for side: float in [-1.0, 1.0]:
		var edge := lo if side < 0.0 else hi
		plate(wood, e, minf(edge - side * 0.01, edge + side * 0.115), maxf(edge - side * 0.01, edge + side * 0.115), 0.02, head, 0.0, 0.047, trim, true)
	plate(wood, e, lo - 0.14, hi + 0.14, head, head + 0.13, 0.0, 0.05, trim)
	plate(wood, e, lo - 0.165, hi + 0.165, head + 0.13, head + 0.152, 0.0, 0.09, trim, false, 0.85)
	plate(wood, e, lo - 0.06, hi + 0.06, 0.012, 0.064, -0.13, 0.15, "pbr_wood_oak@silvered", false, 0.8, 0.0, 0.01)
	var kit: MeshKit = close_up(cluster_of(e)).mk
	block(kit, e, lo + 0.02, hi - 0.02, 0.0642, 0.07, -0.03, 0.05, "pbr_steel_plain@weathered")
	for side: float in [-1.0, 1.0]:
		for y: float in [0.3, 1.1, 1.9]:
			kit.cyl(IRON, on(e, (lo if side < 0.0 else hi) + side * 0.055, y, 0.048), 0.007, 0.006, 6, normal(e))

## A slatted roller door run up into its hood, with side guides and a scarred apron.
func roller(e: Dictionary, lo: float, hi: float, head: float) -> void:
	var paint: String = x.get("roller", "pbr_metal_painted_green@rusted")
	var n := normal(e)
	var d := along(e)
	for side: float in [-1.0, 1.0]:
		var u := lo if side < 0.0 else hi
		# Liner and casing, then a folded channel the curtain runs in.
		plate(wood, e, minf(u, u - side * 0.03), maxf(u, u - side * 0.03), 0.06, head, -0.28, 0.0, trim, true, 0.8)
		plate(wood, e, minf(u, u + side * 0.14), maxf(u, u + side * 0.14), 0.05, head, 0.0, 0.045, trim, true)
		var strip := func(a: float, c: float, o0: float, o1: float, y1: float, key: String) -> void:
			block(mk, e, minf(u + side * a, u + side * c), maxf(u + side * a, u + side * c), 0.05, y1, o0, o1, key)
		strip.call(-0.036, 0.036, 0.0455, 0.051, head, GALV)
		strip.call(-0.036, -0.03, 0.0512, 0.105, head, GALV)
		strip.call(0.03, 0.036, 0.0512, 0.105, head, GALV)
		# Plate where boats have caught the jamb.
		strip.call(0.04, 0.125, 0.0455, 0.056, 0.95, IRON)
	# Hood: a rolled sheet box with a round front, closed at both ends.
	var r := 0.17
	var c := head + 0.13
	var prof := [[0.0, c + r], [0.1, c + r]]
	for k in 9:
		var a := PI * 0.5 - PI * k / 8.0
		prof.append([0.1 + r * cos(a), c + r * sin(a)])
	prof.append([0.0, c - r])
	var u0 := lo - 0.14
	var u1 := hi + 0.14
	for k in prof.size() - 1:
		var p: Array = prof[k]
		var q: Array = prof[k + 1]
		var hint := n * (float(p[1]) - float(q[1])) + Vector3.UP * (float(q[0]) - float(p[0]))
		var t := lerpf(1.0, 0.45, k / float(prof.size()))
		metal.skin(paint, [on(e, u0, p[1], p[0]), on(e, u1, p[1], p[0]), on(e, u1, q[1], q[0]), on(e, u0, q[1], q[0])], hint, [Color(t, t, t)])
	for u: float in [u0, u1]:
		var fan := []
		for p: Array in prof:
			fan.append(on(e, u, p[1], p[0]))
		mk.poly(paint, fan, d * (1.0 if u == u1 else -1.0))
	# The last slats of the curtain hang below it. Each is a shallow curve.
	var low := head
	for k in 5:
		for j in 3:
			var f0 := j / 3.0
			var f1 := (j + 1) / 3.0
			var o0 := 0.062 + 0.014 * sin(PI * f0)
			var o1 := 0.062 + 0.014 * sin(PI * f1)
			var t := 0.95 - 0.3 * f0
			for face: float in [1.0, -1.0]:
				var g := t * (1.0 if face > 0.0 else 0.6)
				metal.skin(paint, [on(e, lo + 0.005, low - f0 * 0.062, o0), on(e, hi - 0.005, low - f0 * 0.062, o0), on(e, hi - 0.005, low - f1 * 0.062, o1), on(e, lo + 0.005, low - f1 * 0.062, o1)], n * face, [Color(g, g, g)])
		low -= 0.062
	block(mk, e, lo + 0.005, hi - 0.005, low - 0.07, low, 0.052, 0.09, GALV, 0.006)
	block(mk, e, lo + 0.01, hi - 0.01, low - 0.1, low - 0.07, 0.062, 0.08, "pbr_rubber_black@weathered", 0.004)
	# Broom-finished apron in front of the door.
	block(mk, e, lo - 0.3, hi + 0.3, -0.15, 0.034, 0.0, 1.35, "pbr_concrete@abandoned", 0.012)
	block(mk, e, lo, hi, -0.15, 0.052, -EXT_T - 0.02, 0.004, "pbr_concrete@abandoned", 0.008)
	var kit: MeshKit = close_up(cluster_of(e)).mk
	var m: Metalwork = close_up(cluster_of(e)).metal
	var mid := (lo + hi) * 0.5
	m.sweep(IRON, Metalwork.bend([on(e, mid - 0.1, low - 0.03, 0.09), on(e, mid - 0.1, low - 0.03, 0.14), on(e, mid + 0.1, low - 0.03, 0.14), on(e, mid + 0.1, low - 0.03, 0.09)], 0.02), 0.007, 8)
	# Endless chain down one jamb.
	var chain := [on(e, hi + 0.065, head, 0.11), on(e, hi + 0.061, 0.74, 0.112), on(e, hi + 0.066, 0.68, 0.112), on(e, hi + 0.104, 0.68, 0.112), on(e, hi + 0.109, 0.74, 0.112), on(e, hi + 0.105, head, 0.11)]
	m.sweep("pbr_steel_galvanised@rusted", Metalwork.bend(chain, 0.03), 0.005, 5)
	for side: float in [-1.0, 1.0]:
		for y: float in [0.4, 1.2, 2.0, 2.8]:
			kit.cyl(IRON, on(e, (lo if side < 0.0 else hi) + side * 0.016, y, 0.054), 0.009, 0.008, 6, n)

## A small tin hood on brackets over a door that has no porch.
func hood(e: Dictionary, u: float, width: float) -> void:
	var n := normal(e)
	var d := along(e)
	var depth := 0.85
	var y := 2.62
	var fall := 0.24
	var top := on(e, u, y, 0.0)
	var up := (Vector3.UP * depth + n * fall).normalized()
	var back := (Vector3.UP * fall - n * depth).normalized()
	for s: float in [-1.0, 1.0]:
		var c := d * s * (width * 0.5 - 0.12)
		wood.beam(trim, top + c - Vector3.UP * 0.07, top + c - Vector3.UP * (0.07 + fall) + n * depth, 0.06, 0.075)
		wood.beam(trim, on(e, u, y - 0.62, 0.03) + c, top + c + n * depth * 0.7 - Vector3.UP * (fall * 0.7 + 0.1), 0.055, 0.06)
		wood.beam(trim, on(e, u, y - 0.72, 0.028) + c, on(e, u, y + 0.02, 0.028) + c, 0.07, 0.056, n)
	plate(wood, e, u - width * 0.5, u + width * 0.5, y - 0.03, y + 0.09, 0.0, 0.052, trim)
	var front := top + n * depth - Vector3.UP * (fall + 0.045)
	wood.beam(trim, front - d * width * 0.5, front + d * width * 0.5, 0.03, 0.12)
	var xf := Transform3D(Basis(up.cross(back), up, back), top + n * depth * 1.06 - Vector3.UP * fall * 1.06)
	var count := maxi(2, roundi(width / 0.6))
	var w := width / count
	for i in count:
		metal.sheet(x.get("tin", GALV), xf, -width * 0.5 + i * w, -width * 0.5 + (i + 1) * w, 0.0, Vector2(depth, fall).length() * 1.06, Color(0.85, 0.74, 0.62), Color(0.95, 0.93, 0.9), true)

# ------------------------------------------------------------------ roofs

## Gable roofs. The sheets block exactly as Timber.roofs' do, drawn as crimped sheet over
## boarded eaves, rafter tails, fascia, barge boards and a folded ridge.
func roofs() -> void:
	var index := 0
	for rr: Array in spec.roofs:
		index += 1
		_roof(rr, index)

## [present, material roll] per sheet of collision, from the same rolls as Timber.roofs.
func _roof_rolls(index: int, panels: int, ruin: bool) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(b.name_ + "roof%d" % index)
	var out := [[], []]
	for s in 2:
		for i in panels:
			if ruin and rng.randf() < 0.45:
				out[s].append([false, 0.0])
				continue
			var roll := rng.randf()
			if rng.randf() < 0.35:
				rng.randf()
			if rng.randf() < 0.14:
				for k in 6:
					rng.randf()
			out[s].append([true, roll])
	return out

func _roof(rr: Array, index: int) -> void:
	var ruin: bool = spec.get("ruin", false)
	var r := Rect2(rr[0], rr[1], rr[2] - rr[0], rr[3] - rr[1])
	var along_x := r.size.x >= r.size.y
	var length := (r.size.x if along_x else r.size.y) + 0.7
	var span := r.size.y if along_x else r.size.x
	var rise := clampf(span * 0.19, 0.8, 2.8)
	var eave: float = float(spec.h) + 0.13
	var c := r.get_center()
	var half := span * 0.5 + 0.55
	var slope := Vector2(half, rise).length()
	var angle := atan2(rise, half)
	var panels := maxi(2, int(length / 2.4))
	var pw := length / panels
	var rolls := _roof_rolls(index, panels, ruin)
	var rng := stream("sheets%d" % index)
	# Ends buried in another part of the building get no gable, barge boards or overhang.
	var shown := []
	for end: float in [-1.0, 1.0]:
		var at: float = (c.x if along_x else c.y) + end * (length * 0.5 - 0.35)
		var axis := "z" if along_x else "x"
		var free := outside().any(func(e): return e.axis == axis and absf(e.at - at) < 0.01 and out_of(e) == end)
		shown.append(free)
		if free:
			_gable(at, end, axis, c.y if along_x else c.x, span, rise, half, eave)
	b.shell.push(Transform3D(Basis.IDENTITY if along_x else Basis(Vector3.UP, PI * 0.5), Vector3(c.x, 0, c.y)))
	var x0: float = -length * 0.5 + (0.0 if shown[0] else 0.5)
	var x1: float = length * 0.5 - (0.0 if shown[1] else 0.5)
	for s in 2:
		var side := s * 2.0 - 1.0
		for i in panels:
			if rolls[s][i][0]:
				b.shell.collide("sheet", Vector3(-length * 0.5 + pw * (i + 0.5), eave + rise * 0.5 + 0.008 * (i % 2), side * half * 0.5), Vector3(pw + 0.02, 0.05, slope), Vector3(side * rad_to_deg(angle), 0, 0))
		# X runs left seen from this side's eave, Y off the roof, Z up the slope.
		var up := Vector3(0, half, side * rise).normalized()
		var left := Vector3(-side, 0, 0)
		var foot := Transform3D(Basis(left, up, left.cross(up)), Vector3(0, eave, side * half))
		_sheets(foot, side, length, slope, panels, rolls[s], rng)
		_eaves(foot, side, x0, x1, span, half, slope, x0 + (0.2 if shown[0] else 0.0), x1 - (0.2 if shown[1] else 0.0))
		# Wall behind the frieze, up to the sheets.
		var top: float = b._under(span * 0.5 + EXT_T * 0.5, rise, half, eave)
		b.shell.box(core, Vector3(0, (float(spec.h) + 0.045 + top) * 0.5, side * span * 0.5), Vector3(length - 0.7 + EXT_T - 0.004, top - float(spec.h) - 0.045, EXT_T))
		shade.push(b.shell.mk.xform)
		shade.box(trim, Vector3(0, (float(spec.h) + top) * 0.5, side * span * 0.5), Vector3(length - 0.7, top - float(spec.h), EXT_T - 0.04))
		shade.pop()
	_ridge(x0, x1, eave + rise, angle, rng)
	for end in 2:
		if shown[end]:
			_barge(end * 2.0 - 1.0, length, rise, half, eave, angle, slope)
	b.shell.pop()

func _sheets(foot: Transform3D, side: float, length: float, slope: float, panels: int, rolls: Array, rng: RandomNumberGenerator) -> void:
	var cover := 3
	var w := length / (panels * cover)
	for i in panels * cover:
		# Panels are counted along +X; this frame's X runs the other way on the +Z side.
		var at := i if side < 0.0 else panels * cover - 1 - i
		var roll: Array = rolls[at / cover]
		if not roll[0]:
			continue
		var key: String = spec.roof
		if float(roll[1]) < 0.18:
			key = x.get("tin", GALV)
		elif float(roll[1]) < 0.27 and rng.randf() < 0.7:
			key = x.get("tin_patch", "pbr_metal_painted_red@weathered")
		var a := -length * 0.5 + i * w
		var t := rng.randf_range(0.8, 1.0)
		var top := Color(t, t * 0.97, t * 0.93)
		var low := Color(t * 0.86, t * 0.72, t * 0.58)
		var split := slope * rng.randf_range(0.46, 0.5)
		var slip := rng.randf_range(0.0, 0.03)
		var lift := Transform3D.IDENTITY
		if rng.randf() < 0.05 * decay:
			# Wind has got under the foot of this one.
			lift = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(rng.randf_range(0.6, 1.6))), Vector3(0, 0.05, 0))
			slip = rng.randf_range(0.03, 0.09)
		metal.sheet(key, foot * Transform3D(Basis.IDENTITY, Vector3(0, 0.02, 0)) * lift, a, a + w, -0.03 - slip, split + 0.12, low, top)
		metal.sheet(key, foot * Transform3D(Basis.IDENTITY, Vector3(0, 0.027, 0)), a, a + w, split, slope, Color(t * 0.9, t * 0.8, t * 0.7), top)

func _eaves(foot: Transform3D, side: float, x0: float, x1: float, span: float, half: float, slope: float, wx0: float, wx1: float) -> void:
	# How far up the slope the outside face of the wall is.
	var wall := slope * (half - span * 0.5 - EXT_T * 0.5) / half
	var rng := stream("eave%.1f%.1f" % [side, span])
	var flip := foot.basis.x.x
	var lo := minf(x0 * flip, x1 * flip)
	var hi := maxf(x0 * flip, x1 * flip)
	var deck := "pbr_planks_bare@silvered"
	b.shell.push(foot)
	# Deck boards seen from below.
	for k in 4:
		var z0 := k * (wall + 0.1) / 4.0
		var z1 := (k + 1) * (wall + 0.1) / 4.0 - 0.004
		var at := lo
		while at < hi:
			var to := minf(at + rng.randf_range(2.4, 4.8), hi)
			wood.face(deck, [Vector3(at, -0.006, z0), Vector3(to - 0.003, -0.006, z0), Vector3(to - 0.003, -0.006, z1), Vector3(at, -0.006, z1)], Vector3.DOWN, Vector3.RIGHT, Vector3(0, 0, (z0 + z1) * 0.5), wood.pick(deck), z1 - z0, [Boards.grey(rng.randf_range(0.5, 0.75))])
			at = to
	# Rafter tails, run back into the wall.
	var n := int((hi - lo - 0.3) / 0.61)
	for k in n + 1:
		var u := lo + 0.15 + (hi - lo - 0.3) * k / n
		wood.board(trim, Transform3D(Basis.IDENTITY, Vector3(u, -0.076, (wall + 0.15) * 0.5 + 0.02)), Vector3(0.044, 0.135, wall + 0.11), 2, 0.8, 0.0)
	b.shell.pop()
	# Fascia and a folded drip edge under the sheets.
	var z := side * (half - 0.018)
	var eave: float = foot.origin.y
	var at := x0
	while at < x1 - 0.01:
		var to := minf(at + rng.randf_range(3.6, 5.4), x1)
		if x1 - to < 1.0:
			to = x1
		wood.board(trim, Transform3D(Basis.IDENTITY, Vector3((at + to) * 0.5, eave - 0.082, z)), Vector3(to - at - 0.003, 0.155, 0.03), 0, 0.95)
		at = to
	mk.box(GALV, Vector3((x0 + x1) * 0.5, eave - 0.012, z + side * 0.019), Vector3(x1 - x0, 0.05, 0.004))
	# Frieze board between the rafters and the siding.
	wood.board(trim, Transform3D(Basis.IDENTITY, Vector3((wx0 + wx1) * 0.5, wall_top() - 0.06, side * (span * 0.5 + EXT_T * 0.5 + 0.021))), Vector3(wx1 - wx0, 0.13, 0.04), 0, 0.85)

func _ridge(x0: float, x1: float, y: float, angle: float, rng: RandomNumberGenerator) -> void:
	var at := x0 - 0.02
	var wing := 0.2
	while at < x1:
		var to := minf(at + 2.45, x1 + 0.02)
		var t := rng.randf_range(0.7, 1.0)
		var dy := rng.randf_range(0.0, 0.006)
		var head := Color(t, t, t)
		var hem := Color(t * 0.8, t * 0.7, t * 0.6)
		for side: float in [-1.0, 1.0]:
			var a := Vector3(0, y + 0.066 + dy, side * 0.02)
			var f := a + Vector3(0, -sin(angle), side * cos(angle)) * wing
			var up := Vector3(0, cos(angle), side * sin(angle))
			var g := f - up * 0.022
			var l := Vector3.RIGHT * at
			var r := Vector3.RIGHT * to
			metal.skin(IRON, [a + l, a + r, f + r, f + l], up, [head, head, hem, hem])
			metal.skin(IRON, [f + l, f + r, g + r, g + l], Vector3(0, 0, side), [Color(t * 0.6, t * 0.55, t * 0.5)])
		metal.sweep(IRON, [Vector3(at, y + 0.068 + dy, 0), Vector3(to, y + 0.068 + dy, 0)], 0.024, 8, true, t)
		at += 2.4

func _barge(end: float, length: float, rise: float, half: float, eave: float, angle: float, slope: float) -> void:
	for side: float in [-1.0, 1.0]:
		var turn := Basis(Vector3.RIGHT, side * angle)
		var mid := Vector3(end * (length * 0.5 - 0.02 - 0.003 * maxf(side, 0.0)), eave + rise * 0.5, side * half * 0.5)
		var up := turn * Vector3.UP
		wood.board(trim, Transform3D(turn, mid - up * 0.085), Vector3(0.034, 0.18, slope - 0.02), 2, 0.95)
		# Folded rake trim over the sheet ends.
		mk.push(Transform3D(turn, mid))
		mk.box(GALV, Vector3(end * 0.021, 0.018, 0), Vector3(0.004, 0.08, slope + 0.02))
		mk.box(GALV, Vector3(-end * 0.05, 0.06, 0), Vector3(0.146, 0.005, slope + 0.02))
		mk.pop()
		# Boards closing the small overhang from below.
		wood.board("pbr_planks_bare@silvered", Transform3D(turn, mid - Vector3(end * 0.1, 0, 0) - up * 0.012), Vector3(0.18, 0.012, slope - 0.04), 2, 0.6, 0.0)

## Siding on one gable, with a louvred vent near the top.
func _gable(at: float, end: float, axis: String, mid: float, span: float, rise: float, half: float, eave: float) -> void:
	var e := {"axis": axis, "at": at, "low": "x" if end > 0.0 else "", "high": "" if end > 0.0 else "x"}
	var edge := span * 0.5 + EXT_T * 0.5
	var limit := func(y: float) -> Array:
		var w := clampf(half * (1.0 - (y + 0.03 - eave) / rise), 0.0, edge)
		return [mid - w, mid + w]
	# The dark boarding behind it, inside and out.
	var bottom: float = float(spec.h) + 0.045
	var knee: float = b._under(edge, rise, half, eave)
	var peak: float = b._under(0.0, rise, half, eave)
	for face: Array in [[0.0, 1.0], [-EXT_T * 0.5 - 0.005, -1.0]]:
		mk.poly(core, [on(e, mid - edge, bottom, face[0]), on(e, mid + edge, bottom, face[0]), on(e, mid + edge, knee, face[0]), on(e, mid, peak, face[0]), on(e, mid - edge, knee, face[0])], normal(e) * float(face[1]))
	for face: float in [0.0, -EXT_T]:
		shade.poly(trim, [on(e, mid - edge, bottom, face), on(e, mid + edge, bottom, face), on(e, mid + edge, knee, face), on(e, mid, peak, face), on(e, mid - edge, knee, face)], normal(e) * (1.0 if face == 0.0 else -1.0))
	var vent := [mid - 0.36, mid + 0.36, eave + rise * 0.42, eave + rise * 0.42 + 0.62]
	if rise < 1.4:
		vent = [mid - 0.3, mid + 0.3, eave + rise * 0.34, eave + rise * 0.34 + 0.36]
	laps(e, mid - edge, mid + edge, wall_top(), eave + rise - 0.03, [vent], limit)
	louvre(e, vent[0], vent[1], vent[2], vent[3])

func louvre(e: Dictionary, u0: float, u1: float, y0: float, y1: float) -> void:
	for side: float in [-1.0, 1.0]:
		var u := u0 if side < 0.0 else u1
		plate(wood, e, minf(u - side * 0.02, u + side * 0.07), maxf(u - side * 0.02, u + side * 0.07), y0, y1, 0.0, 0.05, trim, true)
	plate(wood, e, u0 - 0.09, u1 + 0.09, y1, y1 + 0.08, 0.0, 0.055, trim)
	plate(wood, e, u0 - 0.09, u1 + 0.09, y0 - 0.05, y0, 0.0, 0.075, trim)
	var d := along(e) * (u1 - u0 - 0.04) * 0.5
	var y := y0 + 0.05
	while y < y1 - 0.02:
		var c := on(e, (u0 + u1) * 0.5, y, 0.02)
		wood.beam(trim, c - d, c + d, 0.07, 0.014, (Vector3.UP + normal(e) * 0.9).normalized(), 0.85, 0.0)
		y += 0.075

# ------------------------------------------------------------------ drainage

## A half-round gutter along a roof's eave, with strap brackets and a bent downpipe.
func gutters() -> void:
	for g: Array in x.get("gutters", []):
		var rr: Array = spec.roofs[g[0]]
		var side := 1.0 if g[1] == "S" else -1.0
		var mid := (float(rr[1]) + float(rr[3])) * 0.5
		var span := float(rr[3]) - float(rr[1])
		var z := mid + side * (span * 0.5 + 0.55 + 0.072)
		var y: float = float(spec.h) + 0.085
		var from: float = g[2]
		var to: float = g[3]
		metal.gutter(GALV, Vector3(from, y - (0.03 if g[4] else 0.0), z), Vector3(to, y - (0.03 if g[5] else 0.0), z))
		var n := int((to - from) / 0.9)
		for i in n + 1:
			var t := i / float(n)
			var dip := lerpf(0.03 if g[4] else 0.0, 0.03 if g[5] else 0.0, t)
			var u := lerpf(from + 0.06, to - 0.06, t)
			var strap := [Vector3(u, y + 0.03, z - side * 0.074)]
			for k in 7:
				var a := PI * k / 6.0
				strap.append(Vector3(u, y - dip - sin(a) * 0.072, z - side * cos(a) * 0.072))
			metal.sweep(IRON, strap, 0.006, 4)
		for end in 2:
			if not g[4 + end]:
				continue
			var u: float = float(g[2 + end]) - (end * 2.0 - 1.0) * 0.14
			var wall := mid + side * (span * 0.5 + EXT_T * 0.5 + 0.08)
			var path := Metalwork.bend([Vector3(u, y - 0.05, z), Vector3(u, y - 0.2, z), Vector3(u, y - 0.48, wall), Vector3(u, 0.3, wall), Vector3(u, 0.12, wall + side * 0.2)], 0.1)
			metal.sweep(GALV, path, 0.038, 12)
			for py: float in [0.6, 1.7, 2.7]:
				mk.cyl(IRON, Vector3(u, py, wall), 0.043, 0.03, 12)
				mk.box(IRON, Vector3(u, py, wall - side * 0.045), Vector3(0.13, 0.03, 0.02))
			mk.box("pbr_concrete@abandoned", Vector3(u, 0.02, wall + side * 0.36), Vector3(0.32, 0.08, 0.5), 0.015)

# ------------------------------------------------------------------ porches

## Deck, posts and awning. Collision is the plain porch's own.
func porches() -> void:
	for def: Array in spec.get("porches", []):
		_porch(def)

func _porch(def: Array) -> void:
	var along_x: bool = def[0] in ["N", "S"]
	var out := -1.0 if def[0] in ["N", "W"] else 1.0
	var wall: float = float(def[1]) + out * EXT_T * 0.5
	var u0: float = def[2]
	var u1: float = def[3]
	var depth: float = def[4]
	var frame := Transform3D(Basis.IDENTITY, Vector3(0, 0, wall)) if along_x else Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(wall, 0, 0))
	var turn := out if along_x else -out
	var rng := stream("porch%s%.1f" % [def[0], u0])
	var bolts: MeshKit = close_up("Porch%s%d" % [def[0], int(absf(u0))]).mk
	b.shell.push(frame)
	bolts.push(frame)
	b.shell.collide("floor_wood", Vector3((u0 + u1) * 0.5, -0.045, turn * depth * 0.5), Vector3(u1 - u0, 0.17, depth))
	# Deck boards run out from the wall over a rim joist.
	var n := int((u1 - u0) / 0.145)
	var w := (u1 - u0) / n
	for i in n:
		var roll := rng.randf()
		var run_ := depth + 0.02 - rng.randf_range(0.0, 0.025)
		var key := "pbr_planks_grey@silvered"
		if roll < 0.06:
			key = "pbr_planks_bare@silvered"
		elif roll < 0.12:
			key = "pbr_planks_dark@silvered"
		wood.board(key, Transform3D(Basis.IDENTITY, Vector3(u0 + (i + 0.5) * w, 0.021 + rng.randf_range(-0.002, 0.002), turn * run_ * 0.5)), Vector3(w - 0.009, 0.038, run_), 2, rng.randf_range(0.6, 0.84), 0.005, Vector3.DOWN)
	for u: float in [u0 + 0.02, u1 - 0.02]:
		wood.board(trim, Transform3D(Basis.IDENTITY, Vector3(u, -0.09, turn * (depth - 0.04) * 0.5)), Vector3(0.04, 0.18, depth - 0.04), 2, 0.7)
	wood.board(trim, Transform3D(Basis.IDENTITY, Vector3((u0 + u1) * 0.5, -0.09, turn * (depth - 0.02))), Vector3(u1 - u0 - 0.002, 0.18, 0.04), 0, 0.75)
	mk.box("pbr_wood_dark@abandoned", Vector3((u0 + u1) * 0.5, -0.06, turn * depth * 0.5), Vector3(u1 - u0 - 0.1, 0.08, depth - 0.1))
	var doors: Array = []
	for o: Dictionary in b.openings:
		var e: Dictionary = o.edge
		if o.kind != "window" and b._exterior(e) and e.axis == ("x" if along_x else "z") and absf(e.at - float(def[1])) < 0.01:
			doors.append((o.lo + o.hi) * 0.5)
	var posts := maxi(2, int((u1 - u0) / 3.4) + 1)
	var eave := minf(2.52, float(spec.h) - 0.28)
	var line := turn * (depth - 0.14)
	for i in posts:
		var u := u0 + 0.14 + i * (u1 - u0 - 0.28) / (posts - 1)
		if doors.any(func(d): return absf(d - u) < 1.35):
			continue
		b.shell.collide("plank", Vector3(u, eave * 0.5, line), Vector3(0.13, eave, 0.13))
		wood.board(upright(), Transform3D(Basis.IDENTITY, Vector3(u, eave * 0.5 + 0.01, line)), Vector3(0.13, eave - 0.06, 0.13), 1, 0.95, 0.014)
		# Stand-off base, bolted through, and braces up to the beam.
		mk.box(GALV, Vector3(u, 0.06, line), Vector3(0.145, 0.045, 0.145), 0.004)
		for s: float in [-1.0, 1.0]:
			mk.box(GALV, Vector3(u + s * 0.068, 0.15, line), Vector3(0.005, 0.18, 0.075))
			bolts.cyl(IRON, Vector3(u + s * 0.074, 0.19, line), 0.011, 0.012, 6, Vector3.RIGHT)
			var tip := u + s * 0.52
			if tip > u0 and tip < u1:
				wood.beam(trim, Vector3(u + s * 0.05, eave - 0.56, line), Vector3(tip, eave - 0.04, line), 0.06, 0.075, Vector3.UP, 0.9)
	# Two-ply beam, its joints staggered.
	for k in 2:
		var z := line + (k - 0.5) * 0.05
		var cut := u0 + (u1 - u0) * (0.5 if k == 0 else 0.34)
		wood.board(trim, Transform3D(Basis.IDENTITY, Vector3((u0 + 0.05 + cut) * 0.5, eave + 0.065, z)), Vector3(cut - u0 - 0.052, 0.19, 0.046), 0, 0.9)
		wood.board(trim, Transform3D(Basis.IDENTITY, Vector3((u1 - 0.05 + cut) * 0.5, eave + 0.065, z)), Vector3(u1 - cut - 0.052, 0.19, 0.046), 0, 0.9)
	var drop := 0.3
	var run := depth + 0.2
	var up := Vector3(0, run, turn * drop).normalized()
	var left := Vector3(-turn, 0, 0)
	var xf := Transform3D(Basis(left, up, left.cross(up)), Vector3(0, eave + 0.12, turn * run))
	var slope := Vector2(run, drop).length()
	var uc := (u0 + u1) * 0.5 * -turn
	b.shell.push(xf)
	# Rafters and battens under the tin.
	var count := int((u1 - u0) / 0.76)
	for i in count + 1:
		var u := (u0 + 0.06 + (u1 - u0 - 0.12) * i / count) * -turn
		wood.board(trim, Transform3D(Basis.IDENTITY, Vector3(u, -0.085, slope * 0.5 + 0.02)), Vector3(0.042, 0.09, slope - 0.1), 2, 0.78, 0.0)
	for z: float in [0.12, slope * 0.36, slope * 0.68, slope - 0.12]:
		wood.board("pbr_wood_oak@silvered", Transform3D(Basis.IDENTITY, Vector3(uc, -0.026, z)), Vector3(u1 - u0 + 0.14, 0.028, 0.07), 0, 0.7, 0.0)
	b.shell.pop()
	var sheets := maxi(1, int((u1 - u0 + 0.2) / 0.66))
	var sw := (u1 - u0 + 0.2) / sheets
	var ruin: bool = spec.get("ruin", false)
	for i in sheets:
		if ruin and rng.randf() < 0.4:
			continue
		var t := rng.randf_range(0.78, 1.0)
		var a := -(u1 - u0 + 0.2) * 0.5 + i * sw + uc
		var key: String = x.get("tin", GALV) if rng.randf() > 0.22 else "pbr_steel_galvanised@rusted"
		metal.sheet(key, xf, a, a + sw, -rng.randf_range(0.0, 0.035), slope - 0.02, Color(t * 0.9, t * 0.8, t * 0.7), Color(t, t, t * 0.97), true)
	# A fascia over the rafter ends, and flashing where the tin meets the siding.
	wood.board(trim, Transform3D(Basis.IDENTITY, Vector3((u0 + u1) * 0.5, eave + 0.05, turn * (run - 0.06))), Vector3(u1 - u0 + 0.16, 0.12, 0.028), 0, 0.9)
	var fy := eave + 0.12 + drop
	mk.box(GALV, Vector3((u0 + u1) * 0.5, fy + 0.065, turn * 0.037), Vector3(u1 - u0 + 0.18, 0.11, 0.005))
	mk.box(GALV, Vector3((u0 + u1) * 0.5, fy + 0.026, turn * 0.1), Vector3(u1 - u0 + 0.18, 0.005, 0.15), 0.0, Vector3(turn * rad_to_deg(atan2(drop, run)), 0, 0))
	bolts.pop()
	b.shell.pop()

# ------------------------------------------------------------------ signs and lamps

## A framed board on braced posts over the roof, with cut letters that have shifted.
func roof_sign() -> void:
	if not x.has("sign"):
		return
	var s: Dictionary = x.sign
	var at: Vector2 = s.at
	var width: float = s.width
	var y: float = s.y
	var tall: float = s.get("tall", 1.2)
	var ground: float = s.foot
	b.shell.push(Transform3D(Basis(Vector3.UP, deg_to_rad(s.get("yaw", 0.0))), Vector3(at.x, 0, at.y)))
	var rng := stream("roof sign")
	var rows := int(tall / 0.2)
	var h := tall / rows
	for i in rows:
		var cut := width * rng.randf_range(-0.2, 0.2)
		# The bottom board has rotted short at one end.
		var last := width * 0.5 - (0.9 if i == 0 else 0.0)
		for part: Array in [[-width * 0.5, cut], [cut, last]]:
			wood.board(s.board, Transform3D(Basis.IDENTITY, Vector3((part[0] + part[1]) * 0.5, y + (i + 0.5) * h, 0)), Vector3(part[1] - part[0] - 0.004, h - 0.0004, 0.026), 0, 0.82, 0.0015)
	shade.push(b.shell.mk.xform)
	shade.box(trim, Vector3(0, y + tall * 0.5, 0), Vector3(width, tall, 0.02))
	shade.pop()
	for side: float in [-1.0, 1.0]:
		wood.board(trim, Transform3D(Basis.IDENTITY, Vector3(side * (width * 0.5 + 0.038), y + tall * 0.5, 0.004)), Vector3(0.075, tall + 0.16, 0.075), 1)
		wood.board(trim, Transform3D(Basis.IDENTITY, Vector3(0, y + tall * 0.5 + side * (tall * 0.5 + 0.035), 0.004)), Vector3(width, 0.07, 0.07), 0)
	for i in 4:
		var u := lerpf(-width * 0.44, width * 0.44, i / 3.0)
		wood.board(trim, Transform3D(Basis.IDENTITY, Vector3(u, (ground + y + tall) * 0.5 - 0.05, -0.07)), Vector3(0.1, y + tall - ground + 0.1, 0.1), 1, 0.85)
		wood.beam(trim, Vector3(u, y + tall * 0.7, -0.1), Vector3(u, float(s.back), -1.5), 0.05, 0.09, Vector3.UP, 0.8)
		mk.box(IRON, Vector3(u, ground + 0.05, -0.07), Vector3(0.24, 0.012, 0.26), 0.0, Vector3(s.get("pitch", 19.0), 0, 0))
	var fish: bool = s.get("fish", false)
	var letter: float = s.get("letter", tall * 0.56)
	metal.letters(s.ink, Transform3D(Basis.IDENTITY, Vector3(-width * 0.1 if fish else 0.0, y + tall * 0.5, 0.016)), s.text, letter, 0.03, s.get("slip", {}), 0.05)
	if fish:
		mk.push(Transform3D(Basis(Vector3.BACK, deg_to_rad(8.0)), Vector3(width * 0.385, y + tall * 0.5, 0.035)))
		tarpon(s.ink, 1.9)
		mk.pop()
	# Gooseneck lamps over the top rail, long dead.
	for i in 3:
		gooseneck(Vector3(width * (i - 1) * 0.31, y + tall + 0.05, 0.0), Vector3.BACK)
	b.shell.pop()

## A leaping tarpon cut from sheet, `length` long, facing -X.
func tarpon(key: String, length: float) -> void:
	var outline := [[-0.5, 0.015], [-0.47, 0.045], [-0.40, 0.085], [-0.30, 0.125], [-0.16, 0.148], [-0.05, 0.15], [-0.015, 0.25], [0.035, 0.235], [0.05, 0.145], [0.1, 0.135],
		[0.2, 0.1], [0.3, 0.06], [0.35, 0.045], [0.41, 0.13], [0.48, 0.215], [0.5, 0.2], [0.46, 0.09], [0.435, 0.01], [0.47, -0.09], [0.5, -0.2], [0.47, -0.205], [0.4, -0.11], [0.345, -0.03],
		[0.26, -0.055], [0.2, -0.17], [0.15, -0.16], [0.13, -0.1], [0.0, -0.13], [-0.06, -0.215], [-0.12, -0.2], [-0.13, -0.14], [-0.26, -0.125], [-0.37, -0.085], [-0.44, -0.045], [-0.485, -0.03], [-0.47, 0.0]]
	var pts := PackedVector2Array()
	for p: Array in outline:
		pts.append(Vector2(p[0], p[1]) * length)
	mk.extrude(key, pts, 0.02)
	mk.cyl("pbr_rubber_black", Vector3(-0.42 * length, 0.042 * length, 0.012), 0.022 * length, 0.004, 16, Vector3.BACK)
	# Gill and lateral line are strips bent on afterwards.
	var strip := "pbr_metal_painted_blue@weathered"
	var lift := Vector3.BACK * 0.013
	metal.sweep(strip, Metalwork.bend([Vector3(-0.35, 0.095, 0) * length + lift, Vector3(-0.315, 0.0, 0) * length + lift, Vector3(-0.35, -0.085, 0) * length + lift], 0.15), 0.008, 6)
	metal.sweep(strip, Metalwork.bend([Vector3(-0.3, 0.03, 0) * length + lift, Vector3(0.0, 0.015, 0) * length + lift, Vector3(0.36, 0.01, 0) * length + lift], 0.2), 0.006, 6)

## A barn lamp on a bent arm reaching towards `out` from `at`.
func gooseneck(at: Vector3, out: Vector3) -> void:
	var up := Vector3.UP
	metal.sweep(IRON, Metalwork.bend([at, at + up * 0.34, at + up * 0.46 + out * 0.5, at + up * 0.2 + out * 0.62], 0.18, 6), 0.011, 8)
	var xf := Transform3D(Basis(up.cross(out).normalized(), deg_to_rad(-16.0)), at + up * 0.04 + out * 0.64)
	metal.lathe("pbr_metal_painted_green@rusted", xf, [[0.165, 0.0], [0.16, 0.012], [0.1, 0.07], [0.045, 0.11], [0.04, 0.17], [0.0, 0.18]], 18)
	metal.lathe("pbr_metal_painted_white@rusted", xf, [[0.0, 0.096], [0.045, 0.096], [0.1, 0.056], [0.158, -0.002]], 18, 0.8)

## Wall lanterns at the lamps the building already has, each fed by a conduit.
func wall_lamps() -> void:
	for def: Array in spec.get("lamps", []):
		var p := Vector3(def[0], def[1], def[2])
		var out := Vector3(def[3], 0, def[4]).normalized()
		var head := p + out * 0.34
		var up := Vector3.UP
		mk.box(IRON, p + out * 0.045 + up * 0.2, Vector3(0.11, 0.15, 0.11) - out.abs() * 0.07, 0.01)
		metal.sweep(IRON, Metalwork.bend([p + out * 0.06 + up * 0.2, p + out * 0.2 + up * 0.36, head + up * 0.34, head + up * 0.16], 0.1, 5), 0.01, 8)
		# Jelly jar and guard: cap, a lit globe, four wires and a ring.
		var xf := Transform3D(Basis.IDENTITY, head)
		metal.lathe(IRON, xf, [[0.0, 0.085], [0.068, 0.085], [0.07, 0.1], [0.055, 0.135], [0.028, 0.165], [0.0, 0.17]], 16)
		metal.lathe("light_warm", xf, [[0.0, -0.085], [0.028, -0.075], [0.042, -0.035], [0.04, 0.03], [0.026, 0.085]], 14)
		for k in 4:
			var a := TAU * (k + 0.5) / 4.0
			var d := Vector3(cos(a), 0, sin(a)) * 0.064
			metal.sweep(IRON, Metalwork.bend([head + d + up * 0.09, head + d * 1.05 - up * 0.08, head - up * 0.12], 0.05, 4), 0.0035, 5)
		metal.lathe(IRON, xf, [[0.063, -0.024], [0.069, -0.024], [0.069, -0.016], [0.063, -0.016], [0.063, -0.024]], 16)
		# Surface conduit up to the eave or the porch roof.
		var top: float = wall_top() - 0.1
		for def_: Array in spec.get("porches", []):
			if def_[0] == "S" and p.z > 0.0 and p.x > float(def_[2]) and p.x < float(def_[3]):
				top = 2.86
		metal.sweep(GALV, [p + out * 0.05 + up * 0.27, Vector3(p.x, top, p.z) + out * 0.05], 0.011, 8)

# ------------------------------------------------------------------ the pass over a building

## Everything that needs the openings settled, drawn after the walls.
func dress() -> void:
	walls()
	base()
	for e: Dictionary in outside():
		var holes := []
		for o: Dictionary in openings_of(e):
			holes.append([o.lo - 0.15, o.hi + 0.15, -1.0 if o.kind != "window" else b.SILL - 0.15, head_of(o) + 0.36])
		nails(e, holes)
	for h: Array in x.get("hoods", []):
		for e: Dictionary in outside():
			if side_of(e) == h[0] and e.lo < h[1] and e.hi > h[1]:
				hood(e, h[1], h[2])
				break
	gutters()
	roof_sign()
	wall_lamps()
	if x.has("yard"):
		var yard: RefCounted = (load("res://tools/maps/everglades/exterior_yard.gd") as GDScript).new(self)
		for item: Array in x.yard:
			yard.callv(item[0], item.slice(1))

## The close detail and the new solids, as a scene of their own.
func save(path: String, mesh_dir: String) -> void:
	var root := Node3D.new()
	root.name = "Exterior"
	var keys := near.keys()
	keys.sort()
	for key: String in keys:
		var part: Dictionary = near[key]
		var mesh: ArrayMesh = (part.mk as MeshKit).build()
		for i in mesh.get_surface_count():
			mesh.surface_set_material(i, null)
		(part.wood as Boards).add_to(mesh)
		if mesh.get_surface_count() == 0:
			continue
		Gen.save_res(mesh, mesh_dir + "%s_%s.res" % [b.name_, key.to_snake_case()])
		var mi := MeshInstance3D.new()
		mi.set_script(load(Gen.MAP + "map_mesh.gd"))
		mi.mesh = mesh
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 26.0 + mesh.get_aabb().size.length() * 0.5
		mi.visibility_range_end_margin = 5.0
		mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		Gen.node(root, mi, key)
	_shadow(root, mesh_dir + b.name_ + "_shadow.res")
	if not solids.mk.is_empty() or not solids.boxes.is_empty():
		solids.finish(root, mesh_dir + b.name_ + "_yard.res", "Yard")
	for n: Array in extra:
		Gen.node(root, n[0], n[1])
	Gen.save_scene(root, path)
	root.free()

func _shadow(root: Node, path: String) -> void:
	for preset: String in b.shell.boxes:
		for box: Array in b.shell.boxes[preset]:
			var size: Vector3 = box[1]
			# Slabs on the ground throw no shadow worth drawing, and roof sheets stay under
			# the pans of the crimped tin.
			if (box[0] as Transform3D).origin.y < 0.05:
				continue
			if preset == "sheet":
				size.y = 0.012
			shade.push(box[0])
			shade.box(trim, Vector3.ZERO, size)
			shade.pop()
	var mesh := shade.build()
	for i in mesh.get_surface_count():
		mesh.surface_set_material(i, null)
	Gen.save_res(mesh, path)
	var mi := MeshInstance3D.new()
	mi.set_script(load(Gen.MAP + "map_mesh.gd"))
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	Gen.node(root, mi, "Shadow")
