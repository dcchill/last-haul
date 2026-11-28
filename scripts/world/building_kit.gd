class_name BuildingKit
extends RefCounted
## Authored-architecture builder. A building is defined by explicit floor plans:
## axis-aligned walls with door/window openings, slabs, stairs and columns.
## Visible structure and collision come from the same definitions so navigation
## and cover always match what the player sees.
##
## Wall openings: {"at": start offset along the wall, "w": width, "h": height,
##   "sill": sill height (0 for doors), "kind": "door"|"window"|"gap"|"boarded",
##   "door": "wood"|"metal" (optional), "open": bool}

var root: Node3D
var mk := MeshKit.new()
## Interior kit: partitions, furniture and fixtures. Hidden beyond INTERIOR_RANGE.
var imk := MeshKit.new()
var _ext: MeshKit
var _occ: Array = []          # [center, size] quads for the occluder
var _furn_bodies: Dictionary = {}
var hard: StaticBody3D
var soft: StaticBody3D
var metal_body: StaticBody3D
var rng := RandomNumberGenerator.new()
var doors: Array = []
var frame_mat := "metal_grey"
var lights: Array = []
## Every wall opening built so far, so room furnishing can keep doors and windows clear:
## {axis, fixed, a, b, y, sill, kind}. a and b are absolute coordinates along the wall.
var openings_log: Array = []

const INTERIOR_RANGE := 95.0

func _init(parent: Node3D, bname: String, pos: Vector3, rot_y := 0.0) -> void:
	root = Node3D.new()
	root.name = bname
	root.set_meta("building", true)
	parent.add_child(root)
	root.position = pos
	root.rotation.y = deg_to_rad(rot_y)
	_ext = mk
	hard = _body("concrete", 9999.0, 0.3)
	soft = _body("concrete", 16.0, 0.14)
	metal_body = _body("metal", 22.0, 0.05)
	rng.seed = hash(bname)

func _body(surface: String, pen: float, thick: float) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.collision_layer = 1
	b.collision_mask = 0
	b.set_meta("surface", surface)
	b.set_meta("pen_resist", pen)
	b.set_meta("thickness", thick)
	root.add_child(b)
	return b

func col(body: StaticBody3D, center: Vector3, size: Vector3, rot_deg := Vector3.ZERO) -> void:
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	cs.position = center
	cs.rotation_degrees = rot_deg
	body.add_child(cs)

## Solid block: mesh + collision.
func block(mat: String, center: Vector3, size: Vector3, body: StaticBody3D = null, chamfer := 0.0) -> void:
	mk.box(mat, center, size, chamfer)
	col(body if body else hard, center, size)

## Routes subsequent geometry to the interior kit (true) or the exterior kit.
func interior(on: bool) -> void:
	mk = imk if on else _ext

## Static furniture merged into the interior mesh, with per-kind collision.
func furnish(kind: String, pos: Vector3, rot := 0.0, solid := true, scl := 1.0) -> void:
	var e := Props.entry(kind)
	var t := Transform3D(Basis.from_euler(Vector3(0, deg_to_rad(rot), 0)).scaled(Vector3.ONE * scl), pos)
	imk.add_mesh(e.mesh, t)
	if not solid or e.cols.is_empty():
		return
	if not _furn_bodies.has(kind):
		var b := StaticBody3D.new()
		b.name = "Furn_" + kind
		b.collision_layer = 1
		b.collision_mask = 0
		b.set_meta("surface", e.info.surface)
		b.set_meta("pen_resist", e.info.pen)
		b.set_meta("thickness", 0.1)
		root.add_child(b)
		_furn_bodies[kind] = b
	var body: StaticBody3D = _furn_bodies[kind]
	for c in e.cols:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = (c[1] as Vector3) * scl
		cs.shape = bs
		var lb := Basis.from_euler((c[2] as Vector3) * (PI / 180.0)) if c.size() > 2 else Basis.IDENTITY
		cs.transform = Transform3D(t.basis.orthonormalized() * lb, t * (c[0] as Vector3))
		body.add_child(cs)

# ------------------------------------------------------------------ walls

func wall_x(z: float, x0: float, x1: float, y0: float, h: float, t: float, mat_n: String, mat_s: String, openings: Array = [], soft_wall := false) -> void:
	_wall(0, z, x0, x1, y0, h, t, mat_n, mat_s, openings, soft_wall)

func wall_z(x: float, z0: float, z1: float, y0: float, h: float, t: float, mat_w: String, mat_e: String, openings: Array = [], soft_wall := false) -> void:
	_wall(1, x, z0, z1, y0, h, t, mat_w, mat_e, openings, soft_wall)

## axis 0: wall runs along X at fixed z. axis 1: wall runs along Z at fixed x.
func _wall(axis: int, fixed: float, a0: float, a1: float, y0: float, h: float, t: float, mat_neg: String, mat_pos: String, openings: Array, soft_wall: bool) -> void:
	var body := soft if soft_wall else hard
	var prev_mk := mk
	if soft_wall:
		mk = imk
	var ops := openings.duplicate()
	ops.sort_custom(func(p, q): return p.at < q.at)
	var cursor := a0
	for o in ops:
		var oa: float = a0 + float(o.at)
		var ow: float = o.w
		var oh: float = o.get("h", 2.1)
		var sill: float = o.get("sill", 0.0)
		openings_log.append({"axis": axis, "fixed": fixed, "a": oa, "b": oa + ow, "y": y0, "sill": sill, "kind": String(o.get("kind", "door"))})
		if oa > cursor + 0.001:
			_wall_piece(axis, fixed, cursor, oa, y0, y0 + h, t, mat_neg, mat_pos, body)
		if sill > 0.0:
			_wall_piece(axis, fixed, oa, oa + ow, y0, y0 + sill, t, mat_neg, mat_pos, body)
		if sill + oh < h:
			_wall_piece(axis, fixed, oa, oa + ow, y0 + sill + oh, y0 + h, t, mat_neg, mat_pos, body)
		_opening_dressing(axis, fixed, oa, ow, y0 + sill, oh, t, o)
		cursor = oa + ow
	if cursor < a1 - 0.001:
		_wall_piece(axis, fixed, cursor, a1, y0, y0 + h, t, mat_neg, mat_pos, body)
	mk = prev_mk

func _wall_piece(axis: int, fixed: float, a0: float, a1: float, y0: float, y1: float, t: float, mat_neg: String, mat_pos: String, body: StaticBody3D) -> void:
	var len := a1 - a0
	var mid := (a0 + a1) * 0.5
	var hy := y1 - y0
	if len <= 0.001 or hy <= 0.001:
		return
	var cy := (y0 + y1) * 0.5
	var col_cy := cy
	var col_hy := hy
	# Partition tops stop just inside the slab above, so they cannot flicker through its floor.
	if body == soft and hy > 0.05:
		hy -= 0.012
		cy -= 0.006
	if mk == _ext and len >= 3.0 and hy >= 2.0:
		_occ.append([Vector3(mid, cy, fixed) if axis == 0 else Vector3(fixed, cy, mid), Vector3(len - 0.2, hy - 0.2, 0.0) if axis == 0 else Vector3(0.0, hy - 0.2, len - 0.2)])
	if axis == 0:
		mk.box(mat_neg, Vector3(mid, cy, fixed - t * 0.25), Vector3(len, hy, t * 0.5))
		mk.box(mat_pos, Vector3(mid, cy, fixed + t * 0.25), Vector3(len, hy, t * 0.5))
		col(body, Vector3(mid, col_cy, fixed), Vector3(len, col_hy, t))
	else:
		mk.box(mat_neg, Vector3(fixed - t * 0.25, cy, mid), Vector3(t * 0.5, hy, len))
		mk.box(mat_pos, Vector3(fixed + t * 0.25, cy, mid), Vector3(t * 0.5, hy, len))
		col(body, Vector3(fixed, col_cy, mid), Vector3(t, col_hy, len))

func _axis_pos(axis: int, fixed: float, along: float, y: float, off := 0.0) -> Vector3:
	return Vector3(along, y, fixed + off) if axis == 0 else Vector3(fixed + off, y, along)

func _axis_size(axis: int, along_len: float, h: float, depth: float) -> Vector3:
	return Vector3(along_len, h, depth) if axis == 0 else Vector3(depth, h, along_len)

func _opening_dressing(axis: int, fixed: float, oa: float, ow: float, y: float, oh: float, t: float, o: Dictionary) -> void:
	var kind: String = o.get("kind", "door")
	var fw := 0.06
	var depth := t + 0.04
	# Jambs and head frame (structure reads as a framed opening, not a hole)
	mk.box(frame_mat, _axis_pos(axis, fixed, oa + fw * 0.5, y + oh * 0.5), _axis_size(axis, fw, oh, depth))
	mk.box(frame_mat, _axis_pos(axis, fixed, oa + ow - fw * 0.5, y + oh * 0.5), _axis_size(axis, fw, oh, depth))
	mk.box(frame_mat, _axis_pos(axis, fixed, oa + ow * 0.5, y + oh - fw * 0.5), _axis_size(axis, ow, fw, depth))
	match kind:
		"window":
			mk.box("concrete_panel", _axis_pos(axis, fixed, oa + ow * 0.5, y - 0.03), _axis_size(axis, ow + 0.1, 0.06, t + 0.12))
			mk.box(frame_mat, _axis_pos(axis, fixed, oa + ow * 0.5, y + oh * 0.5), _axis_size(axis, 0.04, oh, 0.05))
			if o.get("glass", false):
				mk.box("glass_dirty", _axis_pos(axis, fixed, oa + ow * 0.5, y + oh * 0.5), _axis_size(axis, ow - 0.1, oh - 0.1, 0.01))
				var gb := _body("glass", 1.0, 0.02)
				col(gb, _axis_pos(axis, fixed, oa + ow * 0.5, y + oh * 0.5), _axis_size(axis, ow, oh, 0.05))
			else:
				# Broken pane shards at the frame edges
				mk.box("glass_dirty", _axis_pos(axis, fixed, oa + 0.15, y + 0.15), _axis_size(axis, 0.18, 0.25, 0.01))
		"boarded":
			for i in 3:
				var by := y + oh * (0.2 + i * 0.3)
				mk.box("plywood", _axis_pos(axis, fixed, oa + ow * 0.5, by, t * 0.6), _axis_size(axis, ow + 0.2, 0.22, 0.03))
			var bb := _body("wood", 12.0, 0.05)
			col(bb, _axis_pos(axis, fixed, oa + ow * 0.5, y + oh * 0.5, t * 0.6), _axis_size(axis, ow, oh, 0.05))
		"door":
			var d := Door.new()
			root.add_child(d)
			var dm: String = o.get("door", "wood")
			d.setup(ow - 0.1, oh - 0.06, dm, o.get("open", false))
			if axis == 0:
				d.position = Vector3(oa + 0.05, y, fixed)
			else:
				d.position = Vector3(fixed, y, oa + 0.05)
				d.rotation.y = deg_to_rad(-90)
			doors.append(d)

# ------------------------------------------------------------------ floors, stairs, structure

func slab(x0: float, z0: float, x1: float, z1: float, top_y: float, thick: float, top_mat: String, bottom_mat := "concrete") -> void:
	var c := Vector3((x0 + x1) * 0.5, top_y - thick * 0.5, (z0 + z1) * 0.5)
	var s := Vector3(absf(x1 - x0), thick, absf(z1 - z0))
	mk.box(top_mat, c + Vector3(0, thick * 0.25, 0), Vector3(s.x, thick * 0.5, s.z))
	mk.box(bottom_mat, c - Vector3(0, thick * 0.25, 0), Vector3(s.x, thick * 0.5, s.z))
	col(hard, c, s)
	if top_y > 0.5 and s.x * s.z >= 12.0:
		_occ.append([c, Vector3(s.x - 0.2, 0.0, s.z - 0.2)])

## Pitched roof over a rectangle, ridge along X (or Z). Gable ends use `end_mat`.
## Pitch above the navmesh slope limit keeps agents off roofs.
func gable_roof(x0: float, z0: float, x1: float, z1: float, y: float, mat: String, end_mat: String, ridge_x := true, pitch_deg := 43.0, overhang := 0.4) -> void:
	var cx := (x0 + x1) * 0.5
	var cz := (z0 + z1) * 0.5
	var span := (z1 - z0) if ridge_x else (x1 - x0)
	var length := (x1 - x0) if ridge_x else (z1 - z0)
	var half := span * 0.5
	var rise := half * tan(deg_to_rad(pitch_deg))
	var ho := half + overhang
	var drop := overhang * tan(deg_to_rad(pitch_deg))
	mk.push_at(Vector3(cx, y, cz), Vector3(0, 90 if ridge_x else 0, 0))
	# Gable-end walls (exact footprint) and the two roof slabs with overhang.
	mk.extrude(end_mat, PackedVector2Array([Vector2(-half, 0), Vector2(half, 0), Vector2(0, rise)]), length)
	for sgn in [-1.0, 1.0]:
		var a := Vector2(sgn * ho, -drop)
		var b := Vector2(0, rise + 0.02)
		var mid := (a + b) * 0.5
		var ln := a.distance_to(b)
		var ang := rad_to_deg(atan2(b.y - a.y, b.x - a.x))
		mk.push_at(Vector3(mid.x, mid.y + 0.06, 0), Vector3(0, 0, ang))
		mk.box(mat, Vector3.ZERO, Vector3(ln, 0.1, length + overhang * 2.0))
		mk.pop()
	mk.pop()
	# Collision: two sloped boxes matching the slabs.
	for sgn in [-1.0, 1.0]:
		var off: float = sgn * half * 0.5
		var ln := Vector2(half, rise).length()
		var ang := rad_to_deg(atan2(rise, half))
		if ridge_x:
			col(hard, Vector3(cx, y + rise * 0.5, cz + off), Vector3(length, 0.2, ln), Vector3(ang * sgn, 0, 0))
		else:
			col(hard, Vector3(cx + off, y + rise * 0.5, cz), Vector3(ln, 0.2, length), Vector3(0, 0, -ang * sgn))
	_occ.append([Vector3(cx, y + 0.05, cz), Vector3(x1 - x0 - 0.2, 0.0, z1 - z0 - 0.2)])

## Straight stair flight. Starts at (x, y0, z) and climbs `rise` along `dir` over `run`.
func stairs(x: float, z: float, y0: float, dir: Vector3, width: float, rise: float, run: float, mat := "concrete_panel", rail := true) -> void:
	var steps := int(round(rise / 0.18))
	var sr := rise / steps
	var sd := run / steps
	var side := Vector3(dir.z, 0, -dir.x).abs()
	for i in steps:
		var c := Vector3(x, y0, z) + dir * (sd * (i + 0.5)) + Vector3(0, sr * (i + 0.5) * 0.5 + sr * 0.25, 0)
		var sz := side * width + dir.abs() * sd + Vector3(0, sr * (i + 1), 0)
		c.y = y0 + sr * (i + 1) * 0.5
		mk.box(mat, c, sz)
	# Smooth ramp collision under the treads for reliable movement and navigation.
	var length := sqrt(rise * rise + run * run)
	var angle := rad_to_deg(atan2(rise, run))
	var mid := Vector3(x, y0 + rise * 0.5, z) + dir * run * 0.5
	var rot := Vector3.ZERO
	if absf(dir.x) > 0.5:
		rot = Vector3(0, 0, angle * signf(dir.x))
	else:
		rot = Vector3(-angle * signf(dir.z), 0, 0)
	var size := side * width + dir.abs() * length + Vector3(0, 0.1, 0)
	var cs_mid := mid - Vector3(0, 0.05, 0)
	col(hard, cs_mid, size, rot)
	if rail:
		var r0 := Vector3(x, y0 + 0.95, z) + side * width * 0.5
		var r1 := r0 + dir * run + Vector3(0, rise, 0)
		mk.tube("steel", r0, r1, 0.025, 0.025, 6)
		for k in 4:
			var p := r0.lerp(r1, k / 3.0)
			mk.tube("steel", p - Vector3(0, 0.95, 0), p, 0.018, 0.018, 5)

func column(x: float, z: float, y0: float, h: float, size := 0.4, mat := "concrete") -> void:
	block(mat, Vector3(x, y0 + h * 0.5, z), Vector3(size, h, size), null, 0.02)

## Horizontal facade band (plinth, floor line, cornice).
func band(x0: float, z0: float, x1: float, z1: float, y: float, h: float, out: float, mat := "concrete_dark") -> void:
	var w := absf(x1 - x0)
	var d := absf(z1 - z0)
	var cx := (x0 + x1) * 0.5
	var cz := (z0 + z1) * 0.5
	mk.box(mat, Vector3(cx, y, z0 - out * 0.5), Vector3(w + out * 2.0, h, out))
	mk.box(mat, Vector3(cx, y, z1 + out * 0.5), Vector3(w + out * 2.0, h, out))
	mk.box(mat, Vector3(x0 - out * 0.5, y, cz), Vector3(out, h, d))
	mk.box(mat, Vector3(x1 + out * 0.5, y, cz), Vector3(out, h, d))

func parapet(x0: float, z0: float, x1: float, z1: float, y: float, h := 1.0, t := 0.25, mat := "concrete_panel") -> void:
	block(mat, Vector3((x0 + x1) * 0.5, y + h * 0.5, z0 + t * 0.5), Vector3(absf(x1 - x0), h, t))
	block(mat, Vector3((x0 + x1) * 0.5, y + h * 0.5, z1 - t * 0.5), Vector3(absf(x1 - x0), h, t))
	block(mat, Vector3(x0 + t * 0.5, y + h * 0.5, (z0 + z1) * 0.5), Vector3(t, h, absf(z1 - z0) - t * 2.0))
	block(mat, Vector3(x1 - t * 0.5, y + h * 0.5, (z0 + z1) * 0.5), Vector3(t, h, absf(z1 - z0) - t * 2.0))
	mk.box("metal_grey", Vector3((x0 + x1) * 0.5, y + h + 0.02, z0 + t * 0.5), Vector3(absf(x1 - x0), 0.04, t + 0.06))
	mk.box("metal_grey", Vector3((x0 + x1) * 0.5, y + h + 0.02, z1 - t * 0.5), Vector3(absf(x1 - x0), 0.04, t + 0.06))

func light(pos: Vector3, color := Color(0.9, 0.95, 1.0), energy := 1.2, rng_ := 7.0, shadow := false, fixture := "light_ceiling") -> OmniLight3D:
	if fixture != "":
		# Callers give the storey height; the fixture hangs under the slab, not through it.
		furnish(fixture, pos - Vector3(0, 0.28, 0), 0.0, false)
	var l := OmniLight3D.new()
	# Dirty tubes and diffusers: near-white light goes stale green-yellow, and everything
	# runs a little dim on failing power.
	l.light_color = color.lerp(Color(0.88, 0.95, 0.78), 0.6) if color.s < 0.15 else color
	l.light_energy = energy * 0.85
	l.omni_range = rng_
	l.omni_attenuation = 1.2
	l.shadow_enabled = shadow
	l.position = pos - Vector3(0, 0.15, 0)
	l.distance_fade_enabled = true
	l.distance_fade_begin = 55.0
	l.distance_fade_length = 15.0
	l.distance_fade_shadow = 25.0
	root.add_child(l)
	lights.append(l)
	# About one fixture in three is failing. Chosen by position, so the same ones stutter every raid.
	if fixture in ["light_ceiling", "light_emergency"] and absi(hash(Vector3i(pos.round()))) % 3 == 0:
		l.add_child(Flicker.new())
	return l

func sign(text: String, pos: Vector3, rot_y: float, size := 0.4, color := Color(0.9, 0.88, 0.8), plate := "metal_white", plate_size := Vector2.ZERO) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = 64
	l.pixel_size = size / 64.0
	l.modulate = color
	l.outline_size = 0
	l.position = pos
	l.rotation.y = deg_to_rad(rot_y)
	l.shaded = true
	l.double_sided = false
	l.visibility_range_end = 70.0 if size < 0.5 else 160.0
	root.add_child(l)
	if plate_size != Vector2.ZERO:
		var b := Basis.from_euler(Vector3(0, deg_to_rad(rot_y), 0))
		mk.push(Transform3D(b, pos - b.z * 0.02))
		mk.box(plate, Vector3.ZERO, Vector3(plate_size.x, plate_size.y, 0.03))
		mk.pop()
	return l

func finish() -> void:
	mk = _ext
	var mi := _ext.build_instance()
	mi.name = "Mesh"
	root.add_child(mi)
	if not imk.is_empty():
		var ii := imk.build_instance()
		ii.name = "Interior"
		ii.visibility_range_end = INTERIOR_RANGE
		ii.visibility_range_end_margin = 10.0
		ii.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		# Rooms sit inside the shell, which already shadows them from the sun.
		ii.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(ii)
	if not _occ.is_empty():
		var verts := PackedVector3Array()
		var idx := PackedInt32Array()
		for q in _occ:
			var c: Vector3 = q[0]
			var sz: Vector3 = q[1]
			var u: Vector3
			var v: Vector3
			if sz.x == 0.0:
				u = Vector3(0, sz.y * 0.5, 0)
				v = Vector3(0, 0, sz.z * 0.5)
			elif sz.y == 0.0:
				u = Vector3(sz.x * 0.5, 0, 0)
				v = Vector3(0, 0, sz.z * 0.5)
			else:
				u = Vector3(sz.x * 0.5, 0, 0)
				v = Vector3(0, sz.y * 0.5, 0)
			var b := verts.size()
			verts.append_array([c - u - v, c + u - v, c + u + v, c - u + v])
			idx.append_array([b, b + 1, b + 2, b, b + 2, b + 3])
		var ao := ArrayOccluder3D.new()
		ao.set_arrays(verts, idx)
		var oi := OccluderInstance3D.new()
		oi.name = "Occluder"
		oi.occluder = ao
		root.add_child(oi)
		_occ.clear()
