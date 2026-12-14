extends RefCounted
## Sawn timber with the grain running along each piece, whatever way it lies. Every board
## takes its own plank of the wood texture by UV, so grain never runs across a post and no
## plank joint cuts diagonally over a deck, as world projection does on a turned building.
##
## Pieces are placed in the space of a MeshKit, sharing its push() and pop(). The baked
## surfaces are named "<pbr key>#uv", which MapMesh reads as the UV projection.

const SUFFIX := "#uv"
## How fast the texture runs along a board. The picture has a butt joint on every plank once a
## repeat, so it is drawn out until a real board rarely meets one.
const LONG := 0.4

var mk: MeshKit
var rng := RandomNumberGenerator.new()
## key -> {"v", "n", "t", "u", "c", "i"}
var surfaces := {}

func _init(kit: MeshKit, stream: int) -> void:
	mk = kit
	rng.seed = stream

## Width in metres of one plank in the texture a key uses.
static func pitch(key: String) -> float:
	return 1.0 / (12.0 * (0.7 if key.begins_with("pbr_wood") else 0.55))

## A random plank of the texture: where along it, and the middle of its width.
func pick(key: String) -> Vector2:
	return Vector2(rng.randf() * 3.0, (rng.randi_range(0, 11) + 0.5) * pitch(key))

static func grey(v: float) -> Color:
	return Color(v, v, v)

## A flat convex piece facing `hint`. `mid` is the middle of the board and `width` its size
## across the grain, squeezed to stay on one plank. `lit` shades the piece as if it faced
## another way: a lip thinner than a pixel, left to its own normal, breaks into dashes.
func face(key: String, pts: Array, hint: Vector3, along: Vector3, mid: Vector3, uv: Vector2, width: float, cols: Array, lit := Vector3.ZERO) -> void:
	var n: Vector3 = (pts[1] - pts[0]).cross(pts[2] - pts[0]).normalized()
	var turned := n.dot(hint) < 0.0
	if turned:
		n = -n
	var across := n.cross(along).normalized()
	var squeeze := minf(1.0, pitch(key) * 0.92 / maxf(width, 0.001))
	if not surfaces.has(key):
		surfaces[key] = {"v": PackedVector3Array(), "n": PackedVector3Array(), "t": PackedFloat32Array(), "u": PackedVector2Array(), "c": PackedColorArray(), "i": PackedInt32Array()}
	var s: Dictionary = surfaces[key]
	var wn := (mk.xform.basis * (n if lit == Vector3.ZERO else lit)).normalized()
	var wt := (mk.xform.basis * along).normalized()
	var first: int = s.v.size()
	for k in pts.size():
		var p: Vector3 = pts[k]
		s.v.append(mk.xform * p)
		s.n.append(wn)
		s.t.append_array(PackedFloat32Array([wt.x, wt.y, wt.z, -1.0]))
		s.u.append(uv + Vector2((p - mid).dot(along) * LONG, (p - mid).dot(across) * squeeze))
		s.c.append(cols[k] if cols.size() > 1 else cols[0])
	for i in range(1, pts.size() - 1):
		for k: int in ([0, i, i + 1] if turned else [0, i + 1, i]):
			s.i.append(first + k)

## A sawn board, `size` in the frame `xf`, its grain along the longest side unless `grain`
## names an axis. `bevel` eases the long edges. The side facing `hidden` lies against
## something and is left out.
func board(key: String, xf: Transform3D, size: Vector3, grain := -1, tone := 1.0, bevel := 0.004, hidden := Vector3.ZERO) -> void:
	if grain < 0:
		grain = size.max_axis_index()
	var a := (grain + 1) % 3
	var b := (grain + 2) % 3
	var h := size * 0.5
	var c := minf(bevel, minf(h[a], h[b]) * 0.6)
	var ring: Array[Vector2] = []
	for q: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]:
		if c <= 0.0005:
			ring.append(Vector2(q.x * h[a], q.y * h[b]))
			continue
		var cut := [Vector2(q.x * h[a], q.y * (h[b] - c)), Vector2(q.x * (h[a] - c), q.y * h[b])]
		if q.x * q.y < 0.0:
			cut.reverse()
		ring.append_array(cut)
	var uv := pick(key)
	var shade := grey(clampf(tone * rng.randf_range(0.8, 1.0), 0.0, 1.0))
	var along := Vector3.ZERO
	along[grain] = 1.0
	mk.push(xf)
	var ends := [[], []]
	for i in ring.size():
		var p := ring[i]
		var q := ring[(i + 1) % ring.size()]
		var mid := (p + q) * 0.5
		var out := Vector2(q.y - p.y, p.x - q.x)
		if out.dot(mid) < 0.0:
			out = -out
		if _point(a, b, grain, out.normalized(), 0.0).dot(hidden) > 0.6:
			continue
		var pts := []
		for k: Array in [[p, -1.0], [q, -1.0], [q, 1.0], [p, 1.0]]:
			pts.append(_point(a, b, grain, k[0], k[1] * h[grain]))
		face(key, pts, _point(a, b, grain, out, 0.0), along, _point(a, b, grain, mid, 0.0), uv, (q - p).length(), [shade])
	for p: Vector2 in ring:
		for e in 2:
			ends[e].append(_point(a, b, grain, p, (e * 2.0 - 1.0) * h[grain]))
	var side := Vector3.ZERO
	side[a] = 1.0
	for e in 2:
		face(key, ends[e], along * (e * 2.0 - 1.0), side, along * (e * 2.0 - 1.0) * h[grain], uv, maxf(size[a], size[b]), [shade * 0.62])
	mk.pop()

static func _point(a: int, b: int, g: int, p: Vector2, along: float) -> Vector3:
	var v := Vector3.ZERO
	v[a] = p.x
	v[b] = p.y
	v[g] = along
	return v

## A timber from one point to another. `wide` lies across, `deep` towards `up`.
func beam(key: String, from: Vector3, to: Vector3, wide: float, deep: float, up := Vector3.UP, tone := 1.0, bevel := 0.004) -> void:
	var x := (to - from).normalized()
	var z := x.cross(up)
	if z.length() < 0.01:
		z = x.cross(Vector3.RIGHT)
	z = z.normalized()
	board(key, Transform3D(Basis(x, z.cross(x), z), (from + to) * 0.5), Vector3(from.distance_to(to), deep, wide), 0, tone, bevel)

## Adds the timber to a mesh as it is saved, surfaces named by key.
func add_to(mesh: ArrayMesh) -> void:
	for key: String in surfaces:
		var s: Dictionary = surfaces[key]
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = s.v
		arrays[Mesh.ARRAY_NORMAL] = s.n
		arrays[Mesh.ARRAY_TANGENT] = s.t
		arrays[Mesh.ARRAY_TEX_UV] = s.u
		arrays[Mesh.ARRAY_COLOR] = s.c
		arrays[Mesh.ARRAY_INDEX] = s.i
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_name(mesh.get_surface_count() - 1, key + SUFFIX)
