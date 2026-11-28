class_name Arch
extends RefCounted
## Architecture helpers shared by the Outbreak Perimeter buildings: slabs with
## openings, U-shaped stair cores and double-loaded corridor floors. All
## coordinates are in the BuildingKit's local space.

## Stair core footprint including its 0.2 m walls.
const CORE_W := 4.4
const CORE_D := 7.4
const DOOR_W := 1.3

## Lays a slab over `r` (x, z rect) that leaves `holes` open.
static func slab_holes(b: BuildingKit, r: Rect2, holes: Array, top_y: float, thick: float, top_mat: String, bottom_mat := "concrete") -> void:
	var xs := [r.position.x, r.end.x]
	var zs := [r.position.y, r.end.y]
	var hs: Array = []
	for h in holes:
		var hr: Rect2 = (h as Rect2).intersection(r)
		if hr.size.x <= 0.001 or hr.size.y <= 0.001:
			continue
		hs.append(hr)
		xs.append(hr.position.x)
		xs.append(hr.end.x)
		zs.append(hr.position.y)
		zs.append(hr.end.y)
	xs = _uniq(xs)
	zs = _uniq(zs)
	for j in zs.size() - 1:
		var start := -1
		for i in xs.size() - 1:
			var c := Vector2((xs[i] + xs[i + 1]) * 0.5, (zs[j] + zs[j + 1]) * 0.5)
			var solid := true
			for h in hs:
				if h.has_point(c):
					solid = false
					break
			if solid and start < 0:
				start = i
			var last := i == xs.size() - 2
			if start >= 0 and (not solid or last):
				var end_i := i + 1 if solid else i
				b.slab(xs[start], zs[j], xs[end_i], zs[j + 1], top_y, thick, top_mat, bottom_mat)
				start = -1

static func _uniq(a: Array) -> Array:
	a.sort()
	var out := []
	for v in a:
		if out.is_empty() or absf(v - out[out.size() - 1]) > 0.001:
			out.append(v)
	return out

## Rect of a stair core placed at (x0, z0).
static func core_rect(x0: float, z0: float) -> Rect2:
	return Rect2(x0, z0, CORE_W, CORE_D)

## U-shaped stair core serving floors f0..f1 (floor height H). The entry wall faces
## -z (flip = false) or +z (flip = true). Every served floor gets a doorway onto a
## 1.6 m landing; each floor-to-floor run is two flights of H/2 around a mid
## landing. With `roof_exit`, floor f1 is the roof: a bulkhead with a metal door.
## Callers must leave the core rect out of their own slabs above floor f0, and
## cover it with their roof when there is no roof exit.
static func u_core(b: BuildingKit, x0: float, z0: float, H: float, f0: int, f1: int, flip := false, roof_exit := false, wall_mat := "concrete_panel") -> void:
	var dirv := -1.0 if flip else 1.0
	var zb := z0 + CORE_D if flip else z0   # entry wall line
	var at := func(u: float, v: float, y: float) -> Vector3:
		return Vector3(x0 + u, y, zb + v * dirv)
	var run := 3.4
	var land := 1.8           # landing strip depth from the entry wall line
	var mid0 := land + run    # 5.2
	var inner := CORE_D - 0.2 # 7.2
	for f in range(f0, f1 + 1):
		var y := f * H
		var top := f == f1
		var h := 3.0 if (top and roof_exit) else H
		# Walls: entry (with door), back and sides.
		var ze: float = zb
		var zk: float = zb + CORE_D * dirv
		var door := {"at": (CORE_W - DOOR_W) * 0.5, "w": DOOR_W, "h": 2.1, "kind": "door", "door": "metal" if (top and roof_exit) else "wood", "open": not (top and roof_exit)}
		b.wall_x(ze, x0, x0 + CORE_W, y, h, 0.2, wall_mat, wall_mat, [door])
		b.wall_x(zk, x0, x0 + CORE_W, y, h, 0.2, wall_mat, wall_mat)
		b.wall_z(x0, minf(ze, zk), maxf(ze, zk), y, h, 0.2, wall_mat, wall_mat)
		b.wall_z(x0 + CORE_W, minf(ze, zk), maxf(ze, zk), y, h, 0.2, wall_mat, wall_mat)
		# Landing strip on every floor above the first.
		if f > f0:
			var a: Vector3 = at.call(0.1, 0.1, 0)
			var c: Vector3 = at.call(CORE_W - 0.1, land, 0)
			b.slab(minf(a.x, c.x), minf(a.z, c.z), maxf(a.x, c.x), maxf(a.z, c.z), y, 0.2, "concrete_panel", "plaster")
		if top:
			if roof_exit:
				b.slab(x0 - 0.1, minf(ze, zk) - 0.1, x0 + CORE_W + 0.1, maxf(ze, zk) + 0.1, y + 3.2, 0.2, "roof_felt", "concrete")
			if f1 > f0:
				# Guard rails at the top of the shaft.
				var r0: Vector3 = at.call(0.1, land, y + 0.5)
				var r1: Vector3 = at.call(2.2, land, y + 0.5)
				b.block("steel", (r0 + r1) * 0.5, Vector3(absf(r1.x - r0.x), 1.0, 0.06))
				var r2: Vector3 = at.call(2.2, land, y + 0.5)
				var r3: Vector3 = at.call(2.2, mid0, y + 0.5)
				b.block("steel", (r2 + r3) * 0.5, Vector3(0.06, 1.0, absf(r3.z - r2.z)))
			continue
		# Flight A (west half) up to the mid landing, flight B (east half) on to the next floor.
		var fa: Vector3 = at.call(1.05, land, y)
		b.stairs(fa.x, fa.z, y, Vector3(0, 0, dirv), 1.7, H * 0.5, run, "concrete_panel", false)
		var m0: Vector3 = at.call(0.1, mid0, 0)
		var m1: Vector3 = at.call(CORE_W - 0.1, inner + 0.1, 0)
		b.slab(minf(m0.x, m1.x), minf(m0.z, m1.z), maxf(m0.x, m1.x), maxf(m0.z, m1.z), y + H * 0.5, 0.2, "concrete_panel", "plaster")
		var fb: Vector3 = at.call(3.35, mid0, y + H * 0.5)
		b.stairs(fb.x, fb.z, y + H * 0.5, Vector3(0, 0, -dirv), 1.7, H * 0.5, run, "concrete_panel", false)
		# Divider between the flights.
		var d0: Vector3 = at.call(2.2, land, y)
		var d1: Vector3 = at.call(2.2, mid0, y)
		b.block("concrete_panel", Vector3(d0.x, y + H * 0.5, (d0.z + d1.z) * 0.5), Vector3(0.5, H, absf(d1.z - d0.z)))
		# Recast can leave T-junctions where a ramp meets a flat landing, and those
		# edges do not connect. Explicit links keep every flight walkable for the AI.
		var rise := H * 0.5
		var off := 0.9 / run * rise
		_nav_link(b, at.call(1.05, land - 1.0, y + 0.05), at.call(1.05, land + 0.9, y + off))
		_nav_link(b, at.call(1.05, mid0 - 0.9, y + rise - off), at.call(1.05, mid0 + 0.9, y + rise))
		_nav_link(b, at.call(3.35, mid0 + 0.9, y + rise), at.call(3.35, mid0 - 0.9, y + rise + off))
		_nav_link(b, at.call(3.35, land + 0.9, y + H - off), at.call(3.35, land - 1.0, y + H))
		if f == f0:
			# Fill the low space under the mid landing and the upper flight.
			var u0: Vector3 = at.call(0.1, mid0, 0)
			var u1: Vector3 = at.call(CORE_W - 0.1, inner, 0)
			b.block("concrete_panel", Vector3((u0.x + u1.x) * 0.5, y + (H * 0.5 - 0.2) * 0.5, (u0.z + u1.z) * 0.5), Vector3(absf(u1.x - u0.x), H * 0.5 - 0.2, absf(u1.z - u0.z)))
			var e0: Vector3 = at.call(2.45, 3.4, 0)
			var e1: Vector3 = at.call(CORE_W - 0.1, mid0, 0)
			b.block("concrete_panel", Vector3((e0.x + e1.x) * 0.5, y + 0.9, (e0.z + e1.z) * 0.5), Vector3(absf(e1.x - e0.x), 1.8, absf(e1.z - e0.z)))

## Two-way navigation link between two walkable points in the kit's local space.
static func _nav_link(b: BuildingKit, from: Vector3, to: Vector3) -> void:
	var l := NavigationLink3D.new()
	l.bidirectional = true
	l.start_position = from
	l.end_position = to
	b.root.add_child(l)

## Builds one storey of a double-loaded corridor running along X.
## north/south rooms: [{x0, x1, kind, door (offset from x0), door_mat, open}]
## Kinds "core" and "open" leave the corridor wall to the core or open the span.
## Returns room records {rect: Rect2 (clear interior), kind, door_wall, door_at}.
static func corridor_floor(b: BuildingKit, y: float, H: float, x0: float, x1: float, zn: float, zc0: float, zc1: float, zs: float, north: Array, south: Array, mat_room := "plaster", mat_corr := "plaster_green") -> Array:
	var out: Array = []
	for side in [["n", north, zc0, zn], ["s", south, zc1, zs]]:
		var tag: String = side[0]
		var rooms: Array = side[1]
		var zw: float = side[2]
		var zfar: float = side[3]
		var ops := []
		for r in rooms:
			var rx0: float = r.x0
			var rx1: float = r.x1
			match String(r.kind):
				"core", "open":
					ops.append({"at": rx0 - x0 + 0.05, "w": rx1 - rx0 - 0.1, "h": H - 0.05, "kind": "gap"})
				"void":
					pass
				_:
					var dat: float = r.get("door", 0.8)
					ops.append({"at": rx0 - x0 + dat, "w": float(r.get("door_w", 1.25)), "h": 2.1, "kind": "door", "door": r.get("door_mat", "wood"), "open": r.get("open", false)})
		var mn := mat_room if tag == "n" else mat_corr
		var ms := mat_corr if tag == "n" else mat_room
		b.wall_x(zw, x0, x1, y, H, 0.15, mn, ms, ops, true)
		# Dividers between neighbouring rooms (cores bring their own walls).
		for i in rooms.size():
			var r: Dictionary = rooms[i]
			if i > 0:
				var prev: Dictionary = rooms[i - 1]
				if String(r.kind) != "core" and String(prev.kind) != "core" and not (String(r.kind) == "open" and String(prev.kind) == "open"):
					b.wall_z(float(r.x0), minf(zw, zfar), maxf(zw, zfar), y, H, 0.15, mat_room, mat_room, [], true)
			if String(r.kind) in ["core", "void"]:
				continue
			var rect := _clear(r.x0, r.x1, zw, zfar)
			# Door wall is the corridor side; offset is measured from the room's x0.
			var ex := []
			for d in r.get("extra_doors", []):
				ex.append([d[0], float(d[1]) - (rect.position.x - float(r.x0)), d[2]])
			if String(r.kind) == "open":
				out.append({"rect": rect, "kind": "open", "door_wall": tag, "door_at": 0.0, "extra_doors": ex, "tag": r.get("tag", ""), "room": r})
				continue
			out.append({"rect": rect, "kind": r.kind, "door_wall": "s" if tag == "n" else "n", "door_at": float(r.get("door", 0.8)) - (rect.position.x - float(r.x0)), "door_w": float(r.get("door_w", 1.25)), "extra_doors": ex, "tag": r.get("tag", ""), "room": r})
	return out

static func _clear(rx0: float, rx1: float, za: float, zb: float) -> Rect2:
	var z0 := minf(za, zb)
	var z1 := maxf(za, zb)
	return Rect2(rx0 + 0.15, z0 + 0.15, rx1 - rx0 - 0.3, z1 - z0 - 0.3)

## Breaks an oversized slot into rooms of a believable size: a restroom plus a
## supply closet. (Deep offices divide themselves into suites in Interiors.)
## Returns [[width, kind, opts], ...]; the first part keeps the slot's options.
static func split_room(wd: float, kind: String, opts: Dictionary) -> Array:
	if opts.has("street") or wd <= 0.0:
		return [[wd, kind, opts]]
	var out := []
	match kind:
		"restroom":
			if wd > 7.0:
				out.append([6.0, "restroom", opts])
				out.append([wd - 6.0, "supply", {}])
	return out if not out.is_empty() else [[wd, kind, opts]]

## Splits a run [a, b] into consecutive rooms of the given widths (last takes the rest).
static func rooms_along(a: float, widths: Array, kinds: Array, extra := {}) -> Array:
	var out := []
	var x := a
	for i in widths.size():
		var r := {"x0": x, "x1": x + float(widths[i]), "kind": kinds[i]}
		for k in extra.get(i, {}):
			r[k] = extra[i][k]
		out.append(r)
		x += float(widths[i])
	return out

## Exterior wall with regular windows, plus explicit extra openings.
## `avoid`: world coordinates along the wall (partition lines) that windows must clear.
## An `extra` opening of kind "skip" reserves a span without cutting the wall.
static func facade_x(b: BuildingKit, z: float, xa: float, xb: float, y: float, H: float, mat_out: String, mat_in: String, outside_north: bool, extra: Array = [], avoid: Array = [], spacing := 3.6, boarded_every := 0, win_w := 1.6) -> void:
	var ops := extra.duplicate()
	_windows(ops, xb - xa, spacing, boarded_every, win_w, avoid.map(func(v): return float(v) - xa))
	ops = ops.filter(func(o): return o.kind != "skip")
	if outside_north:
		b.wall_x(z, xa, xb, y, H, 0.3, mat_out, mat_in, ops)
	else:
		b.wall_x(z, xa, xb, y, H, 0.3, mat_in, mat_out, ops)

static func facade_z(b: BuildingKit, x: float, za: float, zb: float, y: float, H: float, mat_out: String, mat_in: String, outside_west: bool, extra: Array = [], avoid: Array = [], spacing := 3.6, boarded_every := 0, win_w := 1.6) -> void:
	var ops := extra.duplicate()
	_windows(ops, zb - za, spacing, boarded_every, win_w, avoid.map(func(v): return float(v) - za))
	ops = ops.filter(func(o): return o.kind != "skip")
	if outside_west:
		b.wall_z(x, za, zb, y, H, 0.3, mat_out, mat_in, ops)
	else:
		b.wall_z(x, za, zb, y, H, 0.3, mat_in, mat_out, ops)

## Fills `ops` with windows every `spacing` meters, skipping explicit openings.
static func _windows(ops: Array, length: float, spacing: float, boarded_every: int, win_w: float, avoid: Array = []) -> void:
	var n := int(length / spacing)
	var start := (length - n * spacing) * 0.5
	for i in n:
		var at := start + i * spacing + (spacing - win_w) * 0.5
		var clash := false
		for o in ops:
			if at < float(o.at) + float(o.w) + 0.4 and at + win_w > float(o.at) - 0.4:
				clash = true
				break
		for v in avoid:
			if at < float(v) + 0.35 and at + win_w > float(v) - 0.35:
				clash = true
				break
		if clash or at < 0.4 or at + win_w > length - 0.4:
			continue
		var kind := "boarded" if boarded_every > 0 and i % boarded_every == boarded_every - 1 else "window"
		ops.append({"at": at, "w": win_w, "h": 1.4, "sill": 0.95, "kind": kind})
