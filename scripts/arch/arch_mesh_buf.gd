@tool
class_name ArchMeshBuf
extends RefCounted
## Procedural geometry before it becomes a mesh: one buffer per material slot ("surface",
## "floor", "glass", "trim"). Components write slots; ArchBuilder resolves each slot to a
## shared material and merges every part of an assembly into one ArrayMesh. Faces are flat
## shaded, wound for Godot (clockwise is the front), and carry UVs in metres and tangents.

var slots := {}   # slot -> {v, n, uv, t, i}

func _slot(name: String) -> Dictionary:
	if not slots.has(name):
		slots[name] = {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "t": PackedFloat32Array(), "i": PackedInt32Array()}
	return slots[name]

## A triangle facing `n`; vertex order is corrected to match.
func tri(slot: String, a: Vector3, b: Vector3, c: Vector3, n: Vector3) -> void:
	if (b - a).cross(c - a).dot(n) > 0.0:
		var tmp := b
		b = c
		c = tmp
	var s := _slot(slot)
	var base: int = s.v.size()
	var tan := _tangent(n)
	for p in [a, b, c]:
		s.v.append(p)
		s.n.append(n)
		s.uv.append(_uv(p, n))
		s.t.append_array([tan.x, tan.y, tan.z, 1.0])
	s.i.append_array([base, base + 1, base + 2])

## A planar quad given in perimeter order, facing `n`.
func quad(slot: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3) -> void:
	tri(slot, a, b, c, n)
	tri(slot, a, c, d, n)

## The outside of a box (centre, size), without a bottom face when `bottom` is false.
func box(slot: String, center: Vector3, size: Vector3, bottom := true) -> void:
	var h := size * 0.5
	var lo := center - h
	var hi := center + h
	quad(slot, Vector3(lo.x, hi.y, lo.z), Vector3(hi.x, hi.y, lo.z), Vector3(hi.x, hi.y, hi.z), Vector3(lo.x, hi.y, hi.z), Vector3.UP)
	if bottom:
		quad(slot, Vector3(lo.x, lo.y, lo.z), Vector3(hi.x, lo.y, lo.z), Vector3(hi.x, lo.y, hi.z), Vector3(lo.x, lo.y, hi.z), Vector3.DOWN)
	quad(slot, Vector3(lo.x, lo.y, hi.z), Vector3(hi.x, lo.y, hi.z), Vector3(hi.x, hi.y, hi.z), Vector3(lo.x, hi.y, hi.z), Vector3.BACK)
	quad(slot, Vector3(lo.x, lo.y, lo.z), Vector3(hi.x, lo.y, lo.z), Vector3(hi.x, hi.y, lo.z), Vector3(lo.x, hi.y, lo.z), Vector3.FORWARD)
	quad(slot, Vector3(hi.x, lo.y, lo.z), Vector3(hi.x, lo.y, hi.z), Vector3(hi.x, hi.y, hi.z), Vector3(hi.x, hi.y, lo.z), Vector3.RIGHT)
	quad(slot, Vector3(lo.x, lo.y, lo.z), Vector3(lo.x, lo.y, hi.z), Vector3(lo.x, hi.y, hi.z), Vector3(lo.x, hi.y, lo.z), Vector3.LEFT)

## A vertical prism on `poly` (x, z) between y0 and y1; the footprint may be concave. The
## roof and floor follow `slope` (rise per metre along x) and a face on the plane y1 is
## the top. `bottom` closes the underside.
func prism(slot_top: String, slot_side: String, poly: PackedVector2Array, y0: float, y1: float, bottom := true, slope := 0.0) -> void:
	var n := poly.size()
	var area := 0.0
	for i in n:
		var p := poly[i]
		var q := poly[(i + 1) % n]
		area += p.x * q.y - q.x * p.y
	for i in n:
		var p := poly[i]
		var q := poly[(i + 1) % n]
		var d := q - p
		if d.length_squared() < 1e-10:
			continue
		var out2 := Vector2(d.y, -d.x).normalized() * (1.0 if area > 0.0 else -1.0)
		var nrm := Vector3(out2.x, 0, out2.y)
		quad(slot_side, Vector3(p.x, y0 + slope * p.x, p.y), Vector3(q.x, y0 + slope * q.x, q.y), Vector3(q.x, y1 + slope * q.x, q.y), Vector3(p.x, y1 + slope * p.x, p.y), nrm)
	var idx := Geometry2D.triangulate_polygon(poly)
	var up := Vector3(-slope, 1.0, 0.0).normalized()
	for k in range(0, idx.size(), 3):
		var pts: Array = []
		for j in 3:
			var q := poly[idx[k + j]]
			pts.append(q)
		tri(slot_top, Vector3(pts[0].x, y1 + slope * pts[0].x, pts[0].y), Vector3(pts[1].x, y1 + slope * pts[1].x, pts[1].y), Vector3(pts[2].x, y1 + slope * pts[2].x, pts[2].y), up)
		if bottom:
			tri(slot_top, Vector3(pts[0].x, y0 + slope * pts[0].x, pts[0].y), Vector3(pts[1].x, y0 + slope * pts[1].x, pts[1].y), Vector3(pts[2].x, y0 + slope * pts[2].x, pts[2].y), -up)

## A polygon given as (z, y) points, extruded along x from x0 to x1 (ducts, beams, rails).
func extrude_x(slot: String, poly: PackedVector2Array, x0: float, x1: float, caps := true) -> void:
	var sgn := _orient(poly)
	var n := poly.size()
	for i in n:
		var p := poly[i]
		var q := poly[(i + 1) % n]
		var d := q - p
		if d.length_squared() < 1e-10:
			continue
		var o := Vector2(d.y, -d.x).normalized() * sgn
		quad(slot, Vector3(x0, p.y, p.x), Vector3(x1, p.y, p.x), Vector3(x1, q.y, q.x), Vector3(x0, q.y, q.x), Vector3(0, o.y, o.x))
	if caps:
		var idx := Geometry2D.triangulate_polygon(poly)
		for k in range(0, idx.size(), 3):
			var a := poly[idx[k]]
			var b := poly[idx[k + 1]]
			var c := poly[idx[k + 2]]
			tri(slot, Vector3(x1, a.y, a.x), Vector3(x1, b.y, b.x), Vector3(x1, c.y, c.x), Vector3.RIGHT)
			tri(slot, Vector3(x0, a.y, a.x), Vector3(x0, b.y, b.x), Vector3(x0, c.y, c.x), Vector3.LEFT)

## A polygon given as (x, y) points, extruded along z from z0 to z1 (stair sides, profiles).
func extrude_z(slot: String, poly: PackedVector2Array, z0: float, z1: float) -> void:
	var sgn := _orient(poly)
	var n := poly.size()
	for i in n:
		var p := poly[i]
		var q := poly[(i + 1) % n]
		var d := q - p
		if d.length_squared() < 1e-10:
			continue
		var o := Vector2(d.y, -d.x).normalized() * sgn
		quad(slot, Vector3(p.x, p.y, z0), Vector3(q.x, q.y, z0), Vector3(q.x, q.y, z1), Vector3(p.x, p.y, z1), Vector3(o.x, o.y, 0))
	var idx := Geometry2D.triangulate_polygon(poly)
	for k in range(0, idx.size(), 3):
		var a := poly[idx[k]]
		var b := poly[idx[k + 1]]
		var c := poly[idx[k + 2]]
		tri(slot, Vector3(a.x, a.y, z1), Vector3(b.x, b.y, z1), Vector3(c.x, c.y, z1), Vector3.BACK)
		tri(slot, Vector3(a.x, a.y, z0), Vector3(b.x, b.y, z0), Vector3(c.x, c.y, z0), Vector3.FORWARD)

## A flat blob or patch: a convex fan of `pts` (world space, coplanar) facing `n`.
func fan(slot: String, centre: Vector3, pts: Array, n: Vector3) -> void:
	for i in pts.size():
		tri(slot, centre, pts[i], pts[(i + 1) % pts.size()], n)

## A box rotated about Y by `yaw_deg` around its own centre.
func box_yaw(slot: String, center: Vector3, size: Vector3, yaw_deg: float, bottom := true) -> void:
	var poly := PackedVector2Array()
	var r := deg_to_rad(yaw_deg)
	for c in [Vector2(-size.x, -size.z), Vector2(size.x, -size.z), Vector2(size.x, size.z), Vector2(-size.x, size.z)]:
		poly.append(Vector2(center.x, center.z) + (c * 0.5).rotated(-r))
	prism(slot, slot, poly, center.y - size.y * 0.5, center.y + size.y * 0.5, bottom)

## Regular polygon in a plane, `sides` corners, radius to the corners.
static func ngon(centre: Vector2, radius: float, sides: int, rot_deg := 0.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in sides:
		var a := deg_to_rad(rot_deg) + TAU * i / sides
		out.append(centre + Vector2(cos(a), sin(a)) * radius)
	return out

static func _orient(poly: PackedVector2Array) -> float:
	var area := 0.0
	for i in poly.size():
		var p := poly[i]
		var q := poly[(i + 1) % poly.size()]
		area += p.x * q.y - q.x * p.y
	return 1.0 if area > 0.0 else -1.0

func triangle_count() -> int:
	var n := 0
	for s: String in slots:
		n += slots[s].i.size() / 3
	return n

## UVs in metres, projected along the face's dominant axis.
static func _uv(p: Vector3, n: Vector3) -> Vector2:
	var a := n.abs()
	if a.y >= a.x and a.y >= a.z:
		return Vector2(p.x, p.z)
	if a.x >= a.z:
		return Vector2(p.z, p.y)
	return Vector2(p.x, p.y)

static func _tangent(n: Vector3) -> Vector3:
	var a := n.abs()
	if a.y >= a.x and a.y >= a.z:
		return Vector3.RIGHT
	if a.x >= a.z:
		return Vector3.BACK
	return Vector3.RIGHT
