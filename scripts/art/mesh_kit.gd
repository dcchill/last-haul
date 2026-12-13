@tool
class_name MeshKit
extends RefCounted
## Builder for flat-shaded, detailed low-poly meshes. Assets are composed from
## deliberate forms — chamfered boxes, tapered tubes, faceted spheres and extruded
## 2D profiles — grouped into one surface per shared material.

# mat_key -> {"v": PackedVector3Array, "n": PackedVector3Array, "c": PackedColorArray}.
# "c" is empty while the whole surface is white, otherwise as long as "v".
var _surfaces: Dictionary = {}
var _stack: Array[Transform3D] = []
var xform := Transform3D.IDENTITY
# Opt in only for drawn world props. Other builders keep their authored edges.
var prop_detail := false

func push(t: Transform3D) -> void:
	_stack.append(xform)
	xform = xform * t

func pop() -> void:
	xform = _stack.pop_back()

func push_at(pos: Vector3, rot_deg := Vector3.ZERO, scl := Vector3.ONE) -> void:
	var b := Basis.from_euler(rot_deg * (PI / 180.0)).scaled(scl)
	push(Transform3D(b, pos))

func is_empty() -> bool:
	return _surfaces.is_empty()

# ------------------------------------------------------------------ core

func _surf(mat: String) -> Dictionary:
	if not _surfaces.has(mat):
		_surfaces[mat] = {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray()}
	return _surfaces[mat]

## Emits a triangle with outward normal facing `hint` (in local space).
func _tri(s: Dictionary, a: Vector3, b: Vector3, c: Vector3, hint: Vector3) -> void:
	var n := (b - a).cross(c - a)
	if n.dot(hint) < 0.0:
		var tmp := b
		b = c
		c = tmp
		n = -n
	a = xform * a
	b = xform * b
	c = xform * c
	var wn := (b - a).cross(c - a).normalized()
	# Godot treats clockwise triangles as front faces.
	s.v.append(a); s.v.append(c); s.v.append(b)
	s.n.append(wn); s.n.append(wn); s.n.append(wn)
	if not s.c.is_empty():
		s.c.append(Color.WHITE); s.c.append(Color.WHITE); s.c.append(Color.WHITE)

## Appends triangles to a surface. An empty `c` means white.
static func append(s: Dictionary, v: PackedVector3Array, n: PackedVector3Array, c := PackedColorArray()) -> void:
	if not c.is_empty() or not s.c.is_empty():
		var sc: PackedColorArray = s.c
		_fill_white(sc, s.v.size())
		sc.append_array(c)
		_fill_white(sc, s.v.size() + v.size())
		s.c = sc
	s.v.append_array(v)
	s.n.append_array(n)

static func _fill_white(c: PackedColorArray, size: int) -> void:
	var from := c.size()
	c.resize(size)
	for i in range(from, size):
		c[i] = Color.WHITE

## Convex polygon (fan-triangulated).
func poly(mat: String, pts: Array, hint: Vector3) -> void:
	var s := _surf(mat)
	for i in range(1, pts.size() - 1):
		_tri(s, pts[0], pts[i], pts[i + 1], hint)

func quad(mat: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, hint: Vector3) -> void:
	poly(mat, [a, b, c, d], hint)

# ------------------------------------------------------------------ primitives

## Box with optional chamfered edges. `size` is full extents.
func box(mat: String, center: Vector3, size: Vector3, chamfer := 0.0, rot_deg := Vector3.ZERO) -> void:
	var rotated := rot_deg != Vector3.ZERO
	if rotated:
		push_at(center, rot_deg)
		center = Vector3.ZERO
	if prop_detail and chamfer == 0.0 and size[size.min_axis_index()] >= 0.012 and size[size.max_axis_index()] >= 0.085:
		chamfer = minf(0.0025, size[size.min_axis_index()] * 0.09)
	var h := size * 0.5
	var c := minf(chamfer, minf(h.x, minf(h.y, h.z)) * 0.95)
	if c <= 0.0001:
		_plain_box(mat, center, h)
	else:
		_chamfer_box(mat, center, h, c)
	if rotated:
		pop()

func _plain_box(mat: String, o: Vector3, h: Vector3) -> void:
	for axis in 3:
		for sgn in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[axis] = sgn
			var u := Vector3.ZERO
			var v := Vector3.ZERO
			u[(axis + 1) % 3] = h[(axis + 1) % 3]
			v[(axis + 2) % 3] = h[(axis + 2) % 3]
			var f := o + n * h[axis]
			quad(mat, f - u - v, f + u - v, f + u + v, f - u + v, n)

func _chamfer_box(mat: String, o: Vector3, h: Vector3, c: float) -> void:
	var i := h - Vector3(c, c, c)
	# Main faces
	for axis in 3:
		for sgn in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[axis] = sgn
			var a1 := (axis + 1) % 3
			var a2 := (axis + 2) % 3
			var pts := []
			for k in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
				var p := Vector3.ZERO
				p[axis] = sgn * h[axis]
				p[a1] = k[0] * i[a1]
				p[a2] = k[1] * i[a2]
				pts.append(o + p)
			poly(mat, pts, n)
	# Edge faces
	for axis in 3:
		var a1 := (axis + 1) % 3
		var a2 := (axis + 2) % 3
		for s1 in [-1.0, 1.0]:
			for s2 in [-1.0, 1.0]:
				var pts := []
				for along in [-1.0, 1.0]:
					var p := Vector3.ZERO
					p[axis] = along * i[axis]
					p[a1] = s1 * h[a1]
					p[a2] = s2 * i[a2]
					pts.append(o + p)
				for along in [1.0, -1.0]:
					var p := Vector3.ZERO
					p[axis] = along * i[axis]
					p[a1] = s1 * i[a1]
					p[a2] = s2 * h[a2]
					pts.append(o + p)
				var n := Vector3.ZERO
				n[a1] = s1
				n[a2] = s2
				poly(mat, pts, n)
	# Corner triangles
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				var a := o + Vector3(sx * h.x, sy * i.y, sz * i.z)
				var b := o + Vector3(sx * i.x, sy * h.y, sz * i.z)
				var d := o + Vector3(sx * i.x, sy * i.y, sz * h.z)
				poly(mat, [a, b, d], Vector3(sx, sy, sz))

## Tapered faceted tube from a to b.
func tube(mat: String, a: Vector3, b: Vector3, r0: float, r1 := -1.0, sides := 8, caps := true, twist := 0.0) -> void:
	if r1 < 0.0:
		r1 = r0
	if prop_detail and sides >= 8 and minf(r0, r1) >= 0.006:
		sides = maxi(sides, 12 if maxf(r0, r1) < 0.045 else 20)
	var axis := b - a
	var length := axis.length()
	if length < 0.0001:
		return
	var dir := axis / length
	var up := Vector3.UP if absf(dir.dot(Vector3.UP)) < 0.95 else Vector3.RIGHT
	var u := dir.cross(up).normalized()
	var v := dir.cross(u).normalized()
	var ring_a: Array[Vector3] = []
	var ring_b: Array[Vector3] = []
	for k in sides:
		var ang := TAU * (float(k) + 0.5) / sides + twist
		var off := u * cos(ang) + v * sin(ang)
		ring_a.append(a + off * r0)
		ring_b.append(b + off * r1)
	var s := _surf(mat)
	for k in sides:
		var k2 := (k + 1) % sides
		var mid := ((ring_a[k] + ring_a[k2] + ring_b[k] + ring_b[k2]) * 0.25) - (a + b) * 0.5
		_tri(s, ring_a[k], ring_a[k2], ring_b[k2], mid)
		_tri(s, ring_a[k], ring_b[k2], ring_b[k], mid)
	if caps:
		if r0 > 0.0:
			poly(mat, ring_a, -dir)
		if r1 > 0.0:
			poly(mat, ring_b, dir)

## Upright cylinder centered at `center`.
func cyl(mat: String, center: Vector3, radius: float, height: float, sides := 10, axis := Vector3.UP) -> void:
	var half := axis.normalized() * height * 0.5
	tube(mat, center - half, center + half, radius, radius, sides)

## Faceted ellipsoid (icosphere, 1 subdivision).
func sphere(mat: String, center: Vector3, radii: Vector3, subdiv := 1) -> void:
	var t := (1.0 + sqrt(5.0)) / 2.0
	var verts := [
		Vector3(-1, t, 0), Vector3(1, t, 0), Vector3(-1, -t, 0), Vector3(1, -t, 0),
		Vector3(0, -1, t), Vector3(0, 1, t), Vector3(0, -1, -t), Vector3(0, 1, -t),
		Vector3(t, 0, -1), Vector3(t, 0, 1), Vector3(-t, 0, -1), Vector3(-t, 0, 1)]
	var faces := [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2],
		[10, 7, 6], [7, 1, 8], [3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9], [4, 9, 5], [2, 4, 11],
		[6, 2, 10], [8, 6, 7], [9, 8, 1]]
	var tris := []
	for f in faces:
		tris.append([verts[f[0]].normalized(), verts[f[1]].normalized(), verts[f[2]].normalized()])
	for i in subdiv:
		var nt := []
		for tr in tris:
			var ab: Vector3 = ((tr[0] + tr[1]) * 0.5).normalized()
			var bc: Vector3 = ((tr[1] + tr[2]) * 0.5).normalized()
			var ca: Vector3 = ((tr[2] + tr[0]) * 0.5).normalized()
			nt.append([tr[0], ab, ca]); nt.append([tr[1], bc, ab]); nt.append([tr[2], ca, bc]); nt.append([ab, bc, ca])
		tris = nt
	var s := _surf(mat)
	for tr in tris:
		var a: Vector3 = center + tr[0] * radii
		var b: Vector3 = center + tr[1] * radii
		var c: Vector3 = center + tr[2] * radii
		_tri(s, a, b, c, (tr[0] + tr[1] + tr[2]))

## Extrudes a 2D profile (XY plane, any simple polygon) along local Z, centered on z=0.
func extrude(mat: String, profile: PackedVector2Array, depth: float, cap_mat := "") -> void:
	if cap_mat == "":
		cap_mat = mat
	var hz := depth * 0.5
	var idx := Geometry2D.triangulate_polygon(profile)
	var cs := _surf(cap_mat)
	for k in range(0, idx.size(), 3):
		var p0 := profile[idx[k]]
		var p1 := profile[idx[k + 1]]
		var p2 := profile[idx[k + 2]]
		_tri(cs, Vector3(p0.x, p0.y, hz), Vector3(p1.x, p1.y, hz), Vector3(p2.x, p2.y, hz), Vector3.BACK)
		_tri(cs, Vector3(p0.x, p0.y, -hz), Vector3(p1.x, p1.y, -hz), Vector3(p2.x, p2.y, -hz), Vector3.FORWARD)
	# Side walls: outward is perpendicular to each edge, away from the polygon's interior.
	var clockwise := Geometry2D.is_polygon_clockwise(profile)
	var s := _surf(mat)
	for k in profile.size():
		var p0 := profile[k]
		var p1 := profile[(k + 1) % profile.size()]
		var e := p1 - p0
		var n2 := Vector2(e.y, -e.x) if not clockwise else Vector2(-e.y, e.x)
		var hint := Vector3(n2.x, n2.y, 0.0)
		_tri(s, Vector3(p0.x, p0.y, -hz), Vector3(p1.x, p1.y, -hz), Vector3(p1.x, p1.y, hz), hint)
		_tri(s, Vector3(p0.x, p0.y, -hz), Vector3(p1.x, p1.y, hz), Vector3(p0.x, p0.y, hz), hint)

## Right-triangle prism (ramps, gussets). Rises along +Z from y=0 at z=-d/2 to y=h at z=+d/2.
func wedge(mat: String, center: Vector3, size: Vector3) -> void:
	var h := size * 0.5
	var p := [
		center + Vector3(-h.x, -h.y, -h.z), center + Vector3(h.x, -h.y, -h.z),
		center + Vector3(h.x, -h.y, h.z), center + Vector3(-h.x, -h.y, h.z),
		center + Vector3(h.x, h.y, h.z), center + Vector3(-h.x, h.y, h.z)]
	quad(mat, p[0], p[1], p[2], p[3], Vector3.DOWN)
	quad(mat, p[3], p[2], p[4], p[5], Vector3.BACK)
	quad(mat, p[0], p[1], p[4], p[5], Vector3(0, size.z, -size.y))
	poly(mat, [p[1], p[2], p[4]], Vector3.RIGHT)
	poly(mat, [p[0], p[3], p[5]], Vector3.LEFT)

## Appends a built mesh (surfaces named by material key) under `t` and the current transform.
## `rename` maps a surface's material key to another (PbrRemat.table()).
func add_mesh(mesh: ArrayMesh, t: Transform3D, rename: Dictionary = {}) -> void:
	var full := xform * t
	var nb := full.basis.inverse().transposed()
	for i in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(i)
		var sv: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var sn: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var v := PackedVector3Array()
		var n := PackedVector3Array()
		v.resize(sv.size())
		n.resize(sv.size())
		for k in sv.size():
			v[k] = full * sv[k]
			n[k] = (nb * sn[k]).normalized()
		var colors = arrays[Mesh.ARRAY_COLOR]
		var key := mesh.surface_get_name(i)
		append(_surf(rename.get(key, key)), v, n, colors if colors is PackedColorArray else PackedColorArray())

## Appends a built, unindexed mesh unchanged (surfaces named by material key).
func add_surfaces(mesh: ArrayMesh) -> void:
	for i in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(i)
		var colors = arrays[Mesh.ARRAY_COLOR]
		append(_surf(mesh.surface_get_name(i)), arrays[Mesh.ARRAY_VERTEX], arrays[Mesh.ARRAY_NORMAL], colors if colors is PackedColorArray else PackedColorArray())

## Number of vertices across all surfaces.
func vertex_count() -> int:
	var n := 0
	for key in _surfaces:
		n += _surfaces[key].v.size()
	return n

# ------------------------------------------------------------------ output

func build() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for key in _surfaces:
		var s: Dictionary = _surfaces[key]
		if s.v.is_empty():
			continue
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = s.v
		arrays[Mesh.ARRAY_NORMAL] = s.n
		if not s.c.is_empty():
			arrays[Mesh.ARRAY_COLOR] = s.c
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(mesh.get_surface_count() - 1, Mats.get_mat(key))
		mesh.surface_set_name(mesh.get_surface_count() - 1, key)
	return mesh

func build_instance(shadows := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = build()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
