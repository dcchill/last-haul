@tool
class_name ArchSlab
extends RefCounted
## Floors and ceilings: a polygon slab at any elevation or height, optionally inset from its
## outline (so a raised floor or a suspended ceiling can sit inside walls without touching
## them), ramped along x, and given a surface pattern (tiles, plate, grating) or a ceiling
## style (suspended grid, industrial purlins). The sockets always lie on the outline: the
## inset only changes where material is.
##
## floor parameters: size | outline, thickness, elevation (top of the slab), rise (the top
## climbs this much along x: a ramp), inset, pattern (none | tiles | plate | grating),
## pitch, finish.
## ceiling parameters: size | outline, height (underside), height_end (a slope), thickness,
## inset, style (slab | suspended | industrial), finish.

static func geometry_outline(part: ArchPart) -> PackedVector2Array:
	var pts := ArchGeom.outline_of(part)
	var inset: float = float(part.params.get("inset", 0.0))
	if inset <= 0.0:
		return pts
	var res := Geometry2D.offset_polygon(pts, -inset, Geometry2D.JOIN_MITER)
	var best := PackedVector2Array()
	var best_area := 0.0
	for poly: PackedVector2Array in res:
		var a := absf(_area(poly))
		if a > best_area:
			best_area = a
			best = poly
	return best

static func _area(pts: PackedVector2Array) -> float:
	var area := 0.0
	for i in pts.size():
		var q := pts[(i + 1) % pts.size()]
		area += pts[i].x * q.y - q.x * pts[i].y
	return area * 0.5

static func resolve(part: ArchPart, ceiling: bool) -> void:
	var p := part.params
	var pts := ArchGeom.outline_of(part)
	var th: float = p.thickness
	if Geometry2D.triangulate_polygon(pts).is_empty():
		part.fail("outline cannot be triangulated (needs three or more points, simple, no repeats)")
		return
	var geo := geometry_outline(part)
	if geo.size() < 3 or Geometry2D.triangulate_polygon(geo).is_empty():
		part.fail("inset %.2f leaves no slab" % float(p.get("inset", 0.0)))
		return
	var area := _area(pts)
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for q in pts:
		lo = lo.min(q)
		hi = hi.max(q)
	var glo := Vector2(INF, INF)
	var ghi := Vector2(-INF, -INF)
	for q in geo:
		glo = glo.min(q)
		ghi = ghi.max(q)
	var base: float = float(p.get("height", 0.0)) if ceiling else float(p.get("elevation", 0.0))
	var end_h: float = ArchGeom.end_height(p, base) if ceiling else base + float(p.get("rise", 0.0))
	var ramp := absf(end_h - base) > 1e-4
	var slope := (end_h - base) / maxf(hi.x - lo.x, 0.01) if ramp else 0.0
	if ramp:
		# Stepped boxes: each slice takes its low side, so a ramp is never blocked by a
		# step that is higher than the surface drawn.
		var n := 4 if ceiling else 8
		for i in n:
			var xa := glo.x + (ghi.x - glo.x) * i / n
			var xb := glo.x + (ghi.x - glo.x) * (i + 1) / n
			var ya := base + slope * (xa - lo.x)
			var yb := base + slope * (xb - lo.x)
			var y := minf(ya, yb) if not ceiling else maxf(ya, yb)
			if ceiling:
				part.prisms.append(ArchPrism.from_box(Vector3((xa + xb) * 0.5, y + th * 0.5, (glo.y + ghi.y) * 0.5), Vector3(xb - xa, th, ghi.y - glo.y)))
			else:
				part.prisms.append(ArchPrism.from_box(Vector3((xa + xb) * 0.5, y - th * 0.5, (glo.y + ghi.y) * 0.5), Vector3(xb - xa, th, ghi.y - glo.y)))
	else:
		var idx := Geometry2D.triangulate_polygon(geo)
		for k in range(0, idx.size(), 3):
			var tri := PackedVector2Array([geo[idx[k]], geo[idx[k + 1]], geo[idx[k + 2]]])
			if absf((tri[1] - tri[0]).cross(tri[2] - tri[0])) < 1e-6:
				continue
			part.prisms.append(ArchPrism.from_poly(tri, base if ceiling else base - th, base + th if ceiling else base))
	part.size = Vector3(hi.x - lo.x, th, hi.y - lo.y)
	var hang: bool = ceiling and str(p.get("style", "slab")) == "suspended"
	var n := pts.size()
	for i in n:
		var a := pts[i]
		var b := pts[(i + 1) % n]
		var d := b - a
		if d.length() < 0.05:
			continue
		var o2 := Vector2(d.y, -d.x).normalized() * (1.0 if area > 0.0 else -1.0)
		var mid := (a + b) * 0.5
		var y := base + slope * (mid.x - lo.x)
		var sid := "edge_%d" % i
		var kind := ("ceiling_hang" if hang else "ceiling_edge") if ceiling else "floor_edge"
		part.sockets[sid] = ArchSocket.make(sid, kind, Vector3(mid.x, y, mid.y), Vector3(o2.x, 0, o2.y), d.length())
		if not ceiling:
			var rid := "rail_%d" % i
			part.sockets[rid] = ArchSocket.make(rid, "rail_seat", Vector3(mid.x, y, mid.y), Vector3(-o2.x, 0, -o2.y), d.length())

static func build_mesh(part: ArchPart, buf: ArchMeshBuf, ceiling: bool) -> void:
	var p := part.params
	var geo := geometry_outline(part)
	var pts := ArchGeom.outline_of(part)
	var th: float = p.thickness
	var lo_x := INF
	var hi_x := -INF
	for q in pts:
		lo_x = minf(lo_x, q.x)
		hi_x = maxf(hi_x, q.x)
	var base: float = float(p.get("height", 3.0)) if ceiling else float(p.get("elevation", 0.0))
	var end_h: float = ArchGeom.end_height(p, base) if ceiling else base + float(p.get("rise", 0.0))
	var slope := (end_h - base) / maxf(hi_x - lo_x, 0.01)
	var y0 := base - slope * lo_x
	if not ceiling:
		buf.prism("floor", "floor", geo, y0 - th, y0, false, slope)
		_floor_pattern(part, buf, geo, y0, slope)
		ArchSlab.floor_overlays(part, buf, geo, y0, slope)
		return
	buf.prism("surface", "surface", geo, y0, y0 + th, true, slope)
	match str(p.get("style", "slab")):
		"suspended":
			_lines(buf, geo, "detail", 0.6, 0.02, 0.0, y0 - 0.003, slope, true, false)
			_lines(buf, geo, "detail", 0.6, 0.02, 0.3, y0 - 0.003, slope, false, false)
		"industrial":
			var span := hi_x - lo_x
			var n := maxi(1, floori(span / 1.5))
			var gl := Vector2(INF, INF)
			var gh := Vector2(-INF, -INF)
			for q in geo:
				gl = gl.min(q)
				gh = gh.max(q)
			for i in n + 1:
				var x := lerpf(gl.x + 0.15, gh.x - 0.15, i / float(n))
				var yy := y0 + slope * x
				buf.box("trim", Vector3(x, yy - 0.15, (gl.y + gh.y) * 0.5), Vector3(0.12, 0.3, gh.y - gl.y - 0.2), false)
			_lines(buf, geo, "detail", 0.2, 0.05, 0.0, y0 - 0.003, slope, false, false)

static func _floor_pattern(part: ArchPart, buf: ArchMeshBuf, geo: PackedVector2Array, y0: float, slope: float) -> void:
	var pitch: float = float(part.params.get("pitch", 0.0))
	match str(part.params.get("pattern", "none")):
		"tiles":
			var s := pitch if pitch > 0.0 else 0.6
			_lines(buf, geo, "detail", s, 0.012, 0.0, y0 + 0.002, slope, true)
			_lines(buf, geo, "detail", s, 0.012, 0.0, y0 + 0.002, slope, false)
		"plate":
			_lines(buf, geo, "detail", pitch if pitch > 0.0 else 0.1, 0.03, 0.0, y0 + 0.002, slope, false)
		"grating":
			var s := pitch if pitch > 0.0 else 0.12
			_lines(buf, geo, "detail", s, 0.025, 0.0, y0 + 0.002, slope, true)
			_lines(buf, geo, "detail", s * 3.0, 0.03, 0.0, y0 + 0.002, slope, false)

## Strips of width `w` every `pitch` metres across the polygon, clipped to it. `along_z`
## runs the strips along z (a series of x positions), otherwise along x.
static func _lines(buf: ArchMeshBuf, poly: PackedVector2Array, slot: String, pitch: float, w: float, offset: float, y: float, slope: float, along_z: bool, up := true) -> void:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for q in poly:
		lo = lo.min(q)
		hi = hi.max(q)
	var a0 := lo.x if along_z else lo.y
	var a1 := hi.x if along_z else hi.y
	var count := 0
	var c := a0 + (pitch * 0.5 if offset == 0.0 else offset)
	while c < a1 and count < 500:
		count += 1
		var hits: Array = []
		for i in poly.size():
			var p := poly[i]
			var q := poly[(i + 1) % poly.size()]
			var pa := p.x if along_z else p.y
			var qa := q.x if along_z else q.y
			if (pa <= c and qa > c) or (qa <= c and pa > c):
				var t := (c - pa) / (qa - pa)
				hits.append((p.y if along_z else p.x) + ((q.y - p.y) if along_z else (q.x - p.x)) * t)
		hits.sort()
		for k in range(0, hits.size() - 1, 2):
			var s0: float = hits[k]
			var s1: float = hits[k + 1]
			if s1 - s0 < 0.05:
				continue
			if along_z:
				var yy := y + slope * c
				buf.quad(slot, Vector3(c - w * 0.5, yy, s0), Vector3(c + w * 0.5, yy, s0), Vector3(c + w * 0.5, yy, s1), Vector3(c - w * 0.5, yy, s1), Vector3.UP if up else Vector3.DOWN)
			else:
				buf.quad(slot, Vector3(s0, y + slope * s0, c - w * 0.5), Vector3(s1, y + slope * s1, c - w * 0.5), Vector3(s1, y + slope * s1, c + w * 0.5), Vector3(s0, y + slope * s0, c + w * 0.5), Vector3.UP if up else Vector3.DOWN)
		c += pitch

## Overlays on a floor top: stains, cracks and patches as flat blobs inside the polygon.
static func floor_overlays(part: ArchPart, buf: ArchMeshBuf, geo: PackedVector2Array, y0: float, slope: float) -> void:
	var row := part.finish_row()
	var kinds: Array = row.get("overlays", [])
	if kinds.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([part.seed, "overlay", part.def.id])
	var area := absf(_area(geo))
	for ov: Dictionary in kinds:
		var n := roundi(float(ov.get("count", 1)) * area / 12.0)
		for i in n:
			var lo := Vector2(INF, INF)
			var hi := Vector2(-INF, -INF)
			for q in geo:
				lo = lo.min(q)
				hi = hi.max(q)
			var c := Vector2(rng.randf_range(lo.x, hi.x), rng.randf_range(lo.y, hi.y))
			if not Geometry2D.is_point_in_polygon(c, geo):
				continue
			var slot := "overlay_" + String(ov.kind)
			var yy := y0 + slope * c.x + 0.003 + 0.0006 * (i % 4)
			var r := rng.randf_range(0.25, 0.7)
			match String(ov.kind):
				"crack":
					var prev := c
					var heading := rng.randf() * TAU
					for k in 6:
						heading += rng.randf_range(-0.7, 0.7)
						var nx := prev + Vector2(cos(heading), sin(heading)) * rng.randf_range(0.15, 0.35)
						if not Geometry2D.is_point_in_polygon(nx, geo):
							break
						var wd := 0.012
						var dir := (nx - prev).normalized()
						var perp := Vector2(-dir.y, dir.x) * wd
						buf.quad(slot, Vector3(prev.x - perp.x, yy, prev.y - perp.y), Vector3(prev.x + perp.x, yy, prev.y + perp.y), Vector3(nx.x + perp.x, yy, nx.y + perp.y), Vector3(nx.x - perp.x, yy, nx.y - perp.y), Vector3.UP)
						prev = nx
				_:
					var pts: Array = []
					var ok := true
					for k in 8:
						var a := TAU * k / 8.0
						var q := c + Vector2(cos(a), sin(a)) * r * rng.randf_range(0.7, 1.15)
						if not Geometry2D.is_point_in_polygon(q, geo):
							ok = false
							break
						pts.append(Vector3(q.x, yy, q.y))
					if ok:
						buf.fan(slot, Vector3(c.x, yy, c.y), pts, Vector3.UP)
