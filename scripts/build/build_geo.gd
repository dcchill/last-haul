class_name BuildGeo
extends RefCounted
## Footprint geometry for bunker construction. A footprint is an oriented rectangle on
## the XZ plane, {"c": Vector2 centre, "s": Vector2 size, "a": yaw}, plus a vertical
## interval handled by the caller. Pure functions, no scene access.

## Rotates a 2D offset (x, z) by a Godot yaw about +Y.
static func rot(v: Vector2, yaw: float) -> Vector2:
	var c := cos(yaw)
	var s := sin(yaw)
	return Vector2(v.x * c + v.y * s, -v.x * s + v.y * c)

static func obb(centre: Vector2, size: Vector2, yaw: float) -> Dictionary:
	return {"c": centre, "s": size, "a": yaw}

## The footprint of an object whose origin is at `pos` facing `yaw`.
static func object_obb(pos: Vector3, yaw: float, size: Vector2, centre_offset := Vector2.ZERO) -> Dictionary:
	return obb(Vector2(pos.x, pos.z) + rot(centre_offset, yaw), size, yaw)

static func rect_obb(r: Rect2) -> Dictionary:
	return obb(r.get_center(), r.size, 0.0)

static func corners(o: Dictionary) -> PackedVector2Array:
	var h: Vector2 = o.s * 0.5
	var out := PackedVector2Array()
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			out.append(o.c + rot(Vector2(h.x * sx, h.y * sz), o.a))
	return out

static func _axes(o: Dictionary) -> Array:
	return [rot(Vector2(1, 0), o.a), rot(Vector2(0, 1), o.a)]

static func _project(pts: PackedVector2Array, axis: Vector2) -> Vector2:
	var lo := INF
	var hi := -INF
	for p in pts:
		var d := p.dot(axis)
		lo = minf(lo, d)
		hi = maxf(hi, d)
	return Vector2(lo, hi)

## Penetration depth of two footprints: the smallest overlap along any separating axis.
## Returns 0.0 when they only touch or are apart.
static func penetration(a: Dictionary, b: Dictionary) -> float:
	var ca := corners(a)
	var cb := corners(b)
	var depth := INF
	for axis in _axes(a) + _axes(b):
		var pa := _project(ca, axis)
		var pb := _project(cb, axis)
		var overlap := minf(pa.y, pb.y) - maxf(pa.x, pb.x)
		if overlap <= 0.0:
			return 0.0
		depth = minf(depth, overlap)
	return depth

## Whether every corner of `o` lies inside `r` grown by `slack`.
static func inside(o: Dictionary, r: Rect2, slack := 0.0) -> bool:
	var g := r.grow(slack + 0.0005)
	for p in corners(o):
		if not g.has_point(p):
			return false
	return true

## Whether the vertical intervals [a0,a1] and [b0,b1] overlap by more than `eps`.
static func y_overlap(a0: float, a1: float, b0: float, b1: float, eps := 0.01) -> bool:
	return minf(a1, b1) - maxf(a0, b0) > eps

## Snaps a value to a grid of `step` metres anchored at `origin`.
static func snap(v: float, step: float, origin := 0.0) -> float:
	if step <= 0.0:
		return v
	return origin + roundf((v - origin) / step) * step

static func snap_angle(a: float, step_deg: float) -> float:
	if step_deg <= 0.0:
		return a
	var s := deg_to_rad(step_deg)
	return roundf(a / s) * s

static func rect_from(a: Array) -> Rect2:
	return Rect2(float(a[0]), float(a[1]), float(a[2]) - float(a[0]), float(a[3]) - float(a[1]))
