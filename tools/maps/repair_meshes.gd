extends SceneTree
## Separates coplanar faces and fills outer wall corners in the baked map meshes.
## Close the map in the editor first. Without --write it only reports.
##   godot --path . --script res://tools/maps/repair_meshes.gd -- [--write]

const Audit := preload("res://tools/maps/mesh_audit.gd")
## How far a fighting face is moved.
const STEP := 0.006
const PASSES := 8
## Thickness of one half of an exterior wall.
const HALF_WALL := 0.15

func _initialize() -> void:
	var write := "--write" in OS.get_cmdline_user_args()
	for g in Audit.groups():
		_repair(g, write)
	quit()

func _repair(paths: Array, write: bool) -> void:
	var m := Audit.new()
	m.load_group(paths)
	var dirty := {}
	var corners := _fill_corners(m, dirty)
	var first := m.pairs()
	var found := first
	var largest := 0.0
	for i in PASSES:
		if found.is_empty():
			break
		var moved := {}
		for p in found:
			# Each box moves at most once a pass; the next pass sees the result.
			if moved.has(p.a) or moved.has(p.b):
				continue
			var r := _separate(m, p, dirty)
			moved[r[0]] = true
			largest = maxf(largest, r[1])
		found = m.pairs()
	var area := func(l: Array) -> float: return l.reduce(func(s, p): return s + p.area, 0.0)
	print("%s: %d boxes, %d corners, %d pairs (%.2f m2) -> %d (%.2f m2), largest move %.3f%s" % [String(paths[0]).get_file(), m.boxes.size(), corners, first.size(), area.call(first), found.size(), area.call(found), largest, " *" if not dirty.is_empty() else ""])
	for p in found.slice(0, 3):
		print("    left: %s / %s axis %d side %d area %.4f at %.2v" % [p.a.mat, p.b.mat, p.axis, p.side, p.area, p.at])
	if write:
		for d: int in dirty:
			_save(m.parts[d])

## Moves one face of the pair out of the shared plane. Returns [box, distance].
func _separate(m: Audit, p: Dictionary, dirty: Dictionary) -> Array:
	var axis: int = p.axis
	var sgn := 1.0 if p.side else -1.0
	var a: Audit.Box = p.a
	var b: Audit.Box = p.b
	# A window sill stands proud of the wall it caps.
	if axis == 1 and p.side == 1:
		for s: Audit.Box in [a, b]:
			if s.mat == "concrete_panel" and absf(s.hi.y - s.lo.y - 0.06) < 0.002:
				_move(m, s, 1, 0, STEP, dirty)
				_move(m, s, 1, 1, STEP, dirty)
				return [s, STEP]
	var u := (axis + 1) % 3
	var w := (axis + 2) % 3
	var sa := a.hi - a.lo
	var sb := b.hi - b.lo
	var small := a if sa[u] * sa[w] <= sb[u] * sb[w] else b
	var other := b if small == a else a
	# Too thin to pull in (paint, trim): push the face out instead.
	if small.hi[axis] - small.lo[axis] < STEP * 4.0:
		_move(m, small, axis, p.side, sgn * 0.002, dirty)
		return [small, 0.002]
	# Pulling a door frame or rail in would expose the wall behind, so move the wall.
	if small.hi[axis] - small.lo[axis] < 0.07 and other.hi[axis] - other.lo[axis] > 0.1:
		small = other
	_move(m, small, axis, p.side, -sgn * STEP, dirty)
	return [small, STEP]

func _move(m: Audit, b: Audit.Box, axis: int, side: int, by: float, dirty: Dictionary) -> void:
	var off: float = m.parts[b.part].offset[axis]
	var arrays: Array = m.parts[b.part].surfaces[b.surface].arrays
	var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var old: float = (b.hi if side else b.lo)[axis]
	for k in range(b.start, b.start + 36):
		if absf(v[k][axis] + off - old) < 2e-4:
			v[k][axis] = old + by - off
	arrays[Mesh.ARRAY_VERTEX] = v
	if side:
		b.hi[axis] += by
	else:
		b.lo[axis] += by
	dirty[b.part] = true

## Exterior walls are centred on the footprint line and end on it, which leaves a square
## notch at convex corners. Fills it in the material of the wall that runs along x.
func _fill_corners(m: Audit, dirty: Dictionary) -> int:
	var along_x := []
	var along_z := []
	for b: Audit.Box in m.boxes:
		var s := b.hi - b.lo
		if b.part != 0 or s.y < 1.0:
			continue
		if absf(s.z - HALF_WALL) < 0.001 and s.x > 0.3:
			along_x.append(b)
		elif absf(s.x - HALF_WALL) < 0.001 and s.z > 0.3:
			along_z.append(b)
	var n := 0
	for a: Audit.Box in along_x:
		for c: Audit.Box in along_z:
			var y0 := maxf(a.lo.y, c.lo.y)
			var y1 := minf(a.hi.y, c.hi.y)
			if y1 - y0 < 0.5:
				continue
			# Their ends meet at one vertical edge and nowhere else.
			var east := absf(a.hi.x - c.lo.x) < 0.001
			var west := absf(a.lo.x - c.hi.x) < 0.001
			var south := absf(c.hi.z - a.lo.z) < 0.001
			var north := absf(c.lo.z - a.hi.z) < 0.001
			if not (east or west) or not (south or north):
				continue
			var lo := Vector3(c.lo.x, y0, a.lo.z)
			var hi := Vector3(c.hi.x, y1, a.hi.z)
			if m.covered((lo + hi) * 0.5, null, null):
				continue
			_add_box(m, a, lo, hi)
			dirty[a.part] = true
			n += 1
	return n

## Adds a box to the surface `like` belongs to.
func _add_box(m: Audit, like: Audit.Box, lo: Vector3, hi: Vector3) -> void:
	var arrays: Array = m.parts[like.part].surfaces[like.surface].arrays
	var kit := MeshKit.new()
	kit.box("x", (lo + hi) * 0.5 - m.parts[like.part].offset, hi - lo)
	var s: Dictionary = kit._surfaces["x"]
	var b := Audit.Box.new()
	b.part = like.part
	b.surface = like.surface
	b.mat = like.mat
	b.lo = lo
	b.hi = hi
	var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	b.start = v.size()
	v.append_array(s.v)
	arrays[Mesh.ARRAY_VERTEX] = v
	var nrm: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	nrm.append_array(s.n)
	arrays[Mesh.ARRAY_NORMAL] = nrm
	if arrays[Mesh.ARRAY_COLOR] != null:
		var col: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		for i in s.v.size():
			col.append(Color.WHITE)
		arrays[Mesh.ARRAY_COLOR] = col
	m._register(b)

func _save(part: Dictionary) -> void:
	var old: ArrayMesh = load(part.path)
	var mesh := ArrayMesh.new()
	mesh.resource_name = old.resource_name
	mesh.lightmap_size_hint = old.lightmap_size_hint
	for s in part.surfaces:
		# Only the arrays MeshKit writes; tangents are not used.
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		for k in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR]:
			arrays[k] = s.arrays[k]
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_name(mesh.get_surface_count() - 1, s.name)
	var err := ResourceSaver.save(mesh, part.path, ResourceSaver.FLAG_COMPRESS)
	if err != OK:
		printerr("could not save ", part.path, ": ", error_string(err))
