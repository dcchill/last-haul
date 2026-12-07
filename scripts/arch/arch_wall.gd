@tool
class_name ArchWall
extends RefCounted
## The wall generator: one family of geometry behind a dozen catalog components (concrete,
## reinforced, industrial metal, laboratory panel, glass partition, security, damaged, with
## doors, windows and niches). Local frame: the wall runs along +x from 0, its centreline on
## z = 0, standing on y = 0.
##
## Geometry parameters: length, height, height_end, top_profile ([[x, h], ...], a repeated x
## is a step), damage (0..1, a seeded broken top edge), thickness, openings, joint_spacing,
## style. Material parameters (finish, colour, variant) never change the structure.
## Openings: {kind: door | window | recess, x: "c" or metres, width, height, sill, frame_style:
## light | heavy | none, mullions, leaf: kit module, leaf_style: swing | double | sliding |
## security | containment | roller, ajar, depth and side for recesses}.

const GROOVE_HALF := 0.012
const GROOVE_DEPTH := 0.012
const MIN_STRIP := 0.1

static func end_height(p: Dictionary, start: float) -> float:
	var e: float = p.get("height_end", 0.0)
	return e if e > 0.0 else start

# ---------------------------------------------------------------- profile

## The top edge as [[x, h], ...] from x = 0 to x = length, or [] for a flat wall.
static func profile_of(part: ArchPart) -> Array:
	var p := part.params
	var L: float = p.length
	var H0: float = p.height
	var H1 := end_height(p, H0)
	var prof: Array = []
	var given: Array = p.get("top_profile", [])
	if given.size() >= 2:
		for q in given:
			prof.append([clampf(float(q[0]), 0.0, L), float(q[1])])
		prof.sort_custom(func(a, b): return a[0] < b[0])
	elif absf(H1 - H0) > 1e-4:
		prof = [[0.0, H0], [L, H1]]
	elif float(p.get("damage", 0.0)) > 0.0:
		prof = jagged(L, H0, float(p.damage), int(p.get("variation_seed", 0)))
	if prof.is_empty():
		return prof
	if prof[0][0] > 1e-4:
		prof.push_front([0.0, prof[0][1]])
	if prof[-1][0] < L - 1e-4:
		prof.append([L, prof[-1][1]])
	return prof

## A broken top edge: heights fall away from the full height in uneven steps and slopes. The
## ends stay at full height so the wall still meets its neighbours.
static func jagged(L: float, H: float, damage: float, seed: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed, "jagged", int(L * 10)])
	var low := maxf(1.0, H * (1.0 - clampf(damage, 0.0, 1.0) * 0.75))
	var out: Array = [[0.0, H]]
	var x := 0.0
	var h := H
	while true:
		x += rng.randf_range(0.25, 0.65)
		if x > L - 0.3:
			break
		var nh := lerpf(H, low, pow(rng.randf(), 0.8))
		if x < 0.6 or x > L - 0.6:
			nh = lerpf(nh, H, 0.5)
		if rng.randf() < 0.35:
			out.append([x, h])
		h = nh
		out.append([x, h])
	out.append([L, H])
	return out

static func h_at(prof: Array, x: float) -> float:
	for i in range(1, prof.size()):
		if x <= prof[i][0] + 1e-9:
			var xa: float = prof[i - 1][0]
			var xb: float = prof[i][0]
			if xb - xa < 1e-9:
				return prof[i][1]
			return lerpf(prof[i - 1][1], prof[i][1], (x - xa) / (xb - xa))
	return prof[-1][1]

static func max_height(part: ArchPart) -> float:
	var prof := profile_of(part)
	var m: float = part.params.height
	for q in prof:
		m = maxf(m, q[1])
	return m

# ---------------------------------------------------------------- openings

## Openings normalised and sorted. Reports every defect on the part.
static func openings_of(part: ArchPart) -> Array:
	var p := part.params
	var L: float = p.length
	var H: float = p.height
	var t: float = p.thickness
	var out: Array = []
	for o: Dictionary in p.get("openings", []):
		var kind: String = o.get("kind", "door")
		var w: float = float(o.get("width", 1.2))
		var h: float = float(o.get("height", 2.2 if kind == "door" else 1.2))
		var sill: float = float(o.get("sill", 0.0 if kind == "door" else 0.95))
		var cx: float = L * 0.5 if str(o.get("x", "c")) == "c" else float(o.x)
		var leaf := String(o.get("leaf", ""))
		var frame_style := String(o.get("frame_style", "light" if bool(o.get("frame", true)) else "none"))
		out.append({"kind": kind, "x0": cx - w * 0.5, "x1": cx + w * 0.5, "sill": sill, "head": sill + h, "frame": frame_style != "none" and leaf == "", "frame_style": frame_style, "leaf": leaf,
			"leaf_style": String(o.get("leaf_style", "")), "ajar": float(o.get("ajar", 70.0)), "open": float(o.get("open", 0.5)), "mullions": int(o.get("mullions", 0)),
			"depth": float(o.get("depth", 0.12)), "side": 1.0 if float(o.get("side", 1.0)) >= 0.0 else -1.0})
	out.sort_custom(func(a, b): return a.x0 < b.x0)
	var prev := 0.0
	for i in out.size():
		var o: Dictionary = out[i]
		if o.x1 - o.x0 < 0.3:
			part.fail("opening %d is narrower than 0.3 m" % i)
		if o.x0 < MIN_STRIP - 1e-6:
			part.fail("opening %d leaves less than %.1f m at the wall start" % [i, MIN_STRIP])
		if i > 0 and o.x0 < prev + MIN_STRIP - 1e-6:
			part.fail("opening %d overlaps or crowds the one before" % i)
		if o.x1 > L - MIN_STRIP + 1e-6:
			part.fail("opening %d leaves less than %.1f m at the wall end" % [i, MIN_STRIP])
		if o.head > H - 0.15 + 1e-6:
			part.fail("opening %d (head %.2f) is too tall for a %.2f m wall" % [i, o.head, H])
		if o.sill < 0.0 or (o.kind != "door" and o.sill < 0.1):
			part.fail("opening %d has an invalid sill %.2f" % [i, o.sill])
		if o.kind == "recess" and (o.depth < 0.02 or o.depth > t - 0.04):
			part.fail("recess %d depth %.2f must leave at least 4 cm of wall (thickness %.2f)" % [i, o.depth, t])
		prev = o.x1
	return out

## Solid rectangles [x0, x1, y0, y1] of a flat wall profile around its openings (a recess is
## cut here too: its back is added separately).
static func regions(L: float, H: float, ops: Array) -> Array:
	var out: Array = []
	var cur := 0.0
	for o in ops:
		if o.x0 > cur + 1e-4:
			out.append([cur, o.x0, 0.0, H])
		if o.sill > 1e-4:
			out.append([o.x0, o.x1, 0.0, o.sill])
		out.append([o.x0, o.x1, o.head, H])
		cur = o.x1
	if cur < L - 1e-4:
		out.append([cur, L, 0.0, H])
	return out

# ---------------------------------------------------------------- thickness transition

## The thickness at the far end: `thickness_end`, where 0 means the same as `thickness`.
static func end_thickness(p: Dictionary) -> float:
	var e: float = float(p.get("thickness_end", 0.0))
	return e if e > 0.0 else float(p.thickness)

static func transition_outline(L: float, t0: float, t1: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(0, -t0 * 0.5), Vector2(L, -t1 * 0.5), Vector2(L, t1 * 0.5), Vector2(0, t0 * 0.5)])

## A wall that changes thickness along its length (a trapezoid in plan, centreline straight):
## the join between a thin partition and a thick structural wall.
static func _resolve_transition(part: ArchPart, L: float, H: float, t0: float, t1: float, ops: Array, prof: Array) -> void:
	if not ops.is_empty() or not prof.is_empty():
		part.fail("a wall that changes thickness cannot carry openings or a profile")
	part.size = Vector3(L, H, maxf(t0, t1))
	part.prisms.append(ArchPrism.from_poly(transition_outline(L, t0, t1), 0.0, H))
	var S := ArchSocket
	part.sockets["start"] = S.make("start", "wall_end", Vector3.ZERO, Vector3.LEFT, t0, H)
	part.sockets["end"] = S.make("end", "wall_end", Vector3(L, 0, 0), Vector3.RIGHT, t1, H)
	for side in [["a", 1.0], ["b", -1.0]]:
		var nrm := Vector3(0, 0, side[1])
		part.sockets["base_" + side[0]] = S.make("base_" + side[0], "wall_base", Vector3(L * 0.5, 0, 0), nrm, L)
		part.sockets["top_" + side[0]] = S.make("top_" + side[0], "wall_top", Vector3(L * 0.5, H, 0), nrm, L)

# ---------------------------------------------------------------- resolve

static func resolve(part: ArchPart) -> void:
	var p := part.params
	var L: float = p.length
	var H0: float = p.height
	var t: float = p.thickness
	if L < 0.3:
		part.fail("length %.2f below 0.3 m" % L)
	var prof := profile_of(part)
	var ops := openings_of(part)
	var t1 := end_thickness(p)
	if absf(t1 - t) > 1e-4:
		_resolve_transition(part, L, H0, t, t1, ops, prof)
		return
	if not prof.is_empty() and not ops.is_empty():
		part.fail("a wall with a sloped, stepped or damaged top cannot carry openings")
	var H1: float = end_height(p, H0)
	if not prof.is_empty():
		H0 = prof[0][1]
		H1 = prof[-1][1]
	part.size = Vector3(L, max_height(part), t)
	if not prof.is_empty():
		var cuts := {}
		for q in prof:
			cuts[snappedf(q[0], 0.001)] = true
		var k := 1.0
		while k < L:
			cuts[snappedf(k, 0.001)] = true
			k += 1.0
		cuts[0.0] = true
		cuts[snappedf(L, 0.001)] = true
		var xs := cuts.keys()
		xs.sort()
		for i in range(xs.size() - 1):
			var xa: float = xs[i]
			var xb: float = xs[i + 1]
			if xb - xa < 0.02:
				continue
			var h := minf(h_at(prof, xa + 0.001), h_at(prof, xb - 0.001))
			if h > 0.05:
				part.prisms.append(ArchPrism.from_box(Vector3((xa + xb) * 0.5, h * 0.5, 0), Vector3(xb - xa, h, t)))
	else:
		for r in regions(L, H0, ops):
			part.prisms.append(ArchPrism.from_box(Vector3((r[0] + r[1]) * 0.5, (r[2] + r[3]) * 0.5, 0), Vector3(r[1] - r[0], r[3] - r[2], t)))
		for o in ops:
			if o.kind == "recess":
				part.prisms.append(ArchPrism.from_box(Vector3((o.x0 + o.x1) * 0.5, (o.sill + o.head) * 0.5, -o.side * o.depth * 0.5), Vector3(o.x1 - o.x0, o.head - o.sill, t - o.depth)))
	var S := ArchSocket
	part.sockets["start"] = S.make("start", "wall_end", Vector3.ZERO, Vector3.LEFT, t, H0)
	part.sockets["end"] = S.make("end", "wall_end", Vector3(L, 0, 0), Vector3.RIGHT, t, H1)
	var hm := (H0 + H1) * 0.5
	var flat := prof.is_empty()
	var door_low := false
	for o in ops:
		door_low = door_low or (o.sill < 0.05 and o.kind != "recess")
	for side in [["a", 1.0], ["b", -1.0]]:
		var nrm := Vector3(0, 0, side[1])
		part.sockets["base_" + side[0]] = S.make("base_" + side[0], "wall_base", Vector3(L * 0.5, 0, 0), nrm, L)
		part.sockets["top_" + side[0]] = S.make("top_" + side[0], "wall_top", Vector3(L * 0.5, hm, 0), nrm, L)
		if not door_low:
			part.sockets["face_base_" + side[0]] = S.make("face_base_" + side[0], "face_base", Vector3(L * 0.5, 0, side[1] * t * 0.5), nrm, L)
		if flat:
			part.sockets["face_top_" + side[0]] = S.make("face_top_" + side[0], "face_top", Vector3(L * 0.5, H0, side[1] * t * 0.5), nrm, L)
			part.sockets["face_mid_" + side[0]] = S.make("face_mid_" + side[0], "face_mid", Vector3(L * 0.5, 0, side[1] * t * 0.5), nrm, L, H0)
	for o in ops:
		if o.leaf != "":
			part.inserts.append([o.leaf, Transform3D(Basis.IDENTITY, Vector3(o.x0, 0, 0))])

# ---------------------------------------------------------------- mesh

static func build_mesh(part: ArchPart, buf: ArchMeshBuf) -> void:
	var p := part.params
	var L: float = p.length
	var H0: float = p.height
	var t: float = p.thickness
	var h := t * 0.5
	var prof := profile_of(part)
	var rects: Array = []
	var t1 := end_thickness(p)
	if absf(t1 - t) > 1e-4:
		buf.prism("surface", "surface", transition_outline(L, t, t1), 0.0, H0, false)
		return
	if not prof.is_empty():
		_profile_mesh(buf, prof, L, h)
		var low := INF
		for q in prof:
			low = minf(low, q[1])
		rects.append([0.0, L, 0.0, low])
		ArchWallDetail.overlays(part, buf, rects, h)
		return
	var g: float = float(p.get("joint_spacing", 0.0))
	var ops := openings_of(part)
	var regs := regions(L, H0, ops)
	for r in regs:
		for sgn in [1.0, -1.0]:
			_face(buf, r[0], r[1], r[2], r[3], h * sgn, sgn, g)
	buf.quad("surface", Vector3(0, H0, -h), Vector3(L, H0, -h), Vector3(L, H0, h), Vector3(0, H0, h), Vector3.UP)
	buf.quad("surface", Vector3(0, 0, -h), Vector3(0, 0, h), Vector3(0, H0, h), Vector3(0, H0, -h), Vector3.LEFT)
	buf.quad("surface", Vector3(L, 0, -h), Vector3(L, 0, h), Vector3(L, H0, h), Vector3(L, H0, -h), Vector3.RIGHT)
	for o in ops:
		_opening_mesh(part, buf, o, h)
	ArchWallDetail.styled(part, buf, regs, ops, h)
	ArchWallDetail.overlays(part, buf, regs, h)

static func _profile_mesh(buf: ArchMeshBuf, prof: Array, L: float, h: float) -> void:
	for i in range(prof.size() - 1):
		var xa: float = prof[i][0]
		var xb: float = prof[i + 1][0]
		var ha: float = prof[i][1]
		var hb: float = prof[i + 1][1]
		if xb - xa < 1e-5:
			if absf(ha - hb) > 1e-4:
				var lo := minf(ha, hb)
				var hi := maxf(ha, hb)
				buf.quad("surface", Vector3(xa, lo, -h), Vector3(xa, lo, h), Vector3(xa, hi, h), Vector3(xa, hi, -h), Vector3.RIGHT if hb < ha else Vector3.LEFT)
			continue
		for sgn in [1.0, -1.0]:
			buf.quad("surface", Vector3(xa, 0, h * sgn), Vector3(xb, 0, h * sgn), Vector3(xb, hb, h * sgn), Vector3(xa, ha, h * sgn), Vector3(0, 0, sgn))
		var up := Vector3(-(hb - ha), xb - xa, 0).normalized()
		buf.quad("surface", Vector3(xa, ha, -h), Vector3(xb, hb, -h), Vector3(xb, hb, h), Vector3(xa, ha, h), up)
	buf.quad("surface", Vector3(0, 0, -h), Vector3(0, 0, h), Vector3(0, prof[0][1], h), Vector3(0, prof[0][1], -h), Vector3.LEFT)
	buf.quad("surface", Vector3(L, 0, -h), Vector3(L, 0, h), Vector3(L, prof[-1][1], h), Vector3(L, prof[-1][1], -h), Vector3.RIGHT)

## One wall face rectangle, cut by horizontal control joints every `g` metres.
static func _face(buf: ArchMeshBuf, x0: float, x1: float, y0: float, y1: float, z: float, sgn: float, g: float) -> void:
	var n := Vector3(0, 0, sgn)
	var cuts: Array = []
	if g > 0.0:
		var k := 1
		while k * g < y1 - GROOVE_HALF - 0.01:
			if k * g > y0 + GROOVE_HALF + 0.01:
				cuts.append(k * g)
			k += 1
	var cur := y0
	var zr := z - sgn * GROOVE_DEPTH
	for c: float in cuts:
		buf.quad("surface", Vector3(x0, cur, z), Vector3(x1, cur, z), Vector3(x1, c - GROOVE_HALF, z), Vector3(x0, c - GROOVE_HALF, z), n)
		buf.quad("surface", Vector3(x0, c - GROOVE_HALF, zr), Vector3(x1, c - GROOVE_HALF, zr), Vector3(x1, c + GROOVE_HALF, zr), Vector3(x0, c + GROOVE_HALF, zr), n)
		buf.quad("surface", Vector3(x0, c - GROOVE_HALF, zr), Vector3(x1, c - GROOVE_HALF, zr), Vector3(x1, c - GROOVE_HALF, z), Vector3(x0, c - GROOVE_HALF, z), Vector3.UP)
		buf.quad("surface", Vector3(x0, c + GROOVE_HALF, zr), Vector3(x1, c + GROOVE_HALF, zr), Vector3(x1, c + GROOVE_HALF, z), Vector3(x0, c + GROOVE_HALF, z), Vector3.DOWN)
		cur = c + GROOVE_HALF
	buf.quad("surface", Vector3(x0, cur, z), Vector3(x1, cur, z), Vector3(x1, y1, z), Vector3(x0, y1, z), n)

static func _opening_mesh(part: ArchPart, buf: ArchMeshBuf, o: Dictionary, h: float) -> void:
	var y0: float = o.sill
	var y1: float = o.head
	# The depth of the reveals: through the wall, or only into a niche.
	var za := -h
	var zb := h
	if o.kind == "recess":
		var s: float = o.side
		za = (h - o.depth) * s if s > 0.0 else -h
		zb = h if s > 0.0 else -h + o.depth
		var zback: float = (h - o.depth) * s
		buf.quad("surface", Vector3(o.x0, y0, zback), Vector3(o.x1, y0, zback), Vector3(o.x1, y1, zback), Vector3(o.x0, y1, zback), Vector3(0, 0, s))
		buf.quad("surface", Vector3(o.x0, y0, -s * h), Vector3(o.x1, y0, -s * h), Vector3(o.x1, y1, -s * h), Vector3(o.x0, y1, -s * h), Vector3(0, 0, -s))
	buf.quad("surface", Vector3(o.x0, y0, za), Vector3(o.x0, y0, zb), Vector3(o.x0, y1, zb), Vector3(o.x0, y1, za), Vector3.RIGHT)
	buf.quad("surface", Vector3(o.x1, y0, za), Vector3(o.x1, y0, zb), Vector3(o.x1, y1, zb), Vector3(o.x1, y1, za), Vector3.LEFT)
	buf.quad("surface", Vector3(o.x0, y1, za), Vector3(o.x1, y1, za), Vector3(o.x1, y1, zb), Vector3(o.x0, y1, zb), Vector3.DOWN)
	if y0 > 1e-4:
		buf.quad("surface", Vector3(o.x0, y0, za), Vector3(o.x1, y0, za), Vector3(o.x1, y0, zb), Vector3(o.x0, y0, zb), Vector3.UP)
	if o.kind == "recess":
		return
	if o.kind == "window":
		for sgn in [1.0, -1.0]:
			buf.quad("glass", Vector3(o.x0, y0, 0), Vector3(o.x1, y0, 0), Vector3(o.x1, y1, 0), Vector3(o.x0, y1, 0), Vector3(0, 0, sgn))
		if o.mullions > 0:
			ArchWallDetail.mullions(buf, o)
	if o.frame:
		ArchWallDetail.frame(buf, o, h)
	if o.leaf == "" and o.leaf_style != "":
		ArchWallDetail.leaf(part, buf, o, h)
