@tool
class_name ArchPrism
extends RefCounted
## A convex collision volume: a convex polygon in the horizontal plane (x, z) extruded
## between y0 and y1. A box is the common case. Every collision shape the architectural
## system produces is one of these, so one separating-axis test serves intersection
## validation and one conversion serves collision generation.

var poly := PackedVector2Array()   # convex, x and z
var y0 := 0.0
var y1 := 0.0

static func from_box(center: Vector3, size: Vector3, yaw_deg := 0.0) -> ArchPrism:
	var p := ArchPrism.new()
	var h := Vector2(size.x, size.z) * 0.5
	var r := deg_to_rad(yaw_deg)
	for c in [Vector2(-h.x, -h.y), Vector2(h.x, -h.y), Vector2(h.x, h.y), Vector2(-h.x, h.y)]:
		p.poly.append(Vector2(center.x, center.z) + (c as Vector2).rotated(-r))
	p.y0 = center.y - size.y * 0.5
	p.y1 = center.y + size.y * 0.5
	return p

static func from_poly(points: PackedVector2Array, p_y0: float, p_y1: float) -> ArchPrism:
	var p := ArchPrism.new()
	p.poly = points
	p.y0 = p_y0
	p.y1 = p_y1
	return p

## This prism moved by `xf`, a rotation about Y plus a translation.
func placed(xf: Transform3D) -> ArchPrism:
	var out := ArchPrism.new()
	for q in poly:
		var w := xf * Vector3(q.x, 0, q.y)
		out.poly.append(Vector2(w.x, w.z))
	out.y0 = y0 + xf.origin.y
	out.y1 = y1 + xf.origin.y
	return out

func bounds() -> AABB:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for q in poly:
		lo = lo.min(q)
		hi = hi.max(q)
	return AABB(Vector3(lo.x, y0, lo.y), Vector3(hi.x - lo.x, y1 - y0, hi.y - lo.y))

## How deeply the two prisms interpenetrate: the smallest overlap over every separating
## axis. 0 when they are apart or only touch.
func penetration(other: ArchPrism) -> float:
	var best := minf(y1, other.y1) - maxf(y0, other.y0)
	if best <= 0.0:
		return 0.0
	for pr in [self, other]:
		var n: int = pr.poly.size()
		for i in n:
			var e: Vector2 = pr.poly[(i + 1) % n] - pr.poly[i]
			if e.length_squared() < 1e-12:
				continue
			var axis := Vector2(e.y, -e.x).normalized()
			var a := _project(poly, axis)
			var b := _project(other.poly, axis)
			var o := minf(a.y, b.y) - maxf(a.x, b.x)
			if o <= 0.0:
				return 0.0
			best = minf(best, o)
	return best

static func _project(pts: PackedVector2Array, axis: Vector2) -> Vector2:
	var lo := INF
	var hi := -INF
	for q in pts:
		var d := q.dot(axis)
		lo = minf(lo, d)
		hi = maxf(hi, d)
	return Vector2(lo, hi)

## [centre, size, yaw_deg] when this is a rectangle, else an empty array.
func as_box() -> Array:
	if poly.size() != 4:
		return []
	var e0 := poly[1] - poly[0]
	var e1 := poly[3] - poly[0]
	if absf(e0.dot(e1)) > 1e-4:
		return []
	var c := (poly[0] + poly[2]) * 0.5
	var yaw := rad_to_deg(-e0.angle())
	return [Vector3(c.x, (y0 + y1) * 0.5, c.y), Vector3(e0.length(), y1 - y0, e1.length()), yaw]
