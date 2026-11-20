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
var hard: StaticBody3D
var soft: StaticBody3D
var metal_body: StaticBody3D
var rng := RandomNumberGenerator.new()
var doors: Array = []
var frame_mat := "metal_grey"

func _init(parent: Node3D, bname: String, pos: Vector3, rot_y := 0.0) -> void:
	root = Node3D.new()
	root.name = bname
	parent.add_child(root)
	root.position = pos
	root.rotation.y = deg_to_rad(rot_y)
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

# ------------------------------------------------------------------ walls

func wall_x(z: float, x0: float, x1: float, y0: float, h: float, t: float, mat_n: String, mat_s: String, openings: Array = [], soft_wall := false) -> void:
	_wall(0, z, x0, x1, y0, h, t, mat_n, mat_s, openings, soft_wall)

func wall_z(x: float, z0: float, z1: float, y0: float, h: float, t: float, mat_w: String, mat_e: String, openings: Array = [], soft_wall := false) -> void:
	_wall(1, x, z0, z1, y0, h, t, mat_w, mat_e, openings, soft_wall)

## axis 0: wall runs along X at fixed z. axis 1: wall runs along Z at fixed x.
func _wall(axis: int, fixed: float, a0: float, a1: float, y0: float, h: float, t: float, mat_neg: String, mat_pos: String, openings: Array, soft_wall: bool) -> void:
	var body := soft if soft_wall else hard
	var ops := openings.duplicate()
	ops.sort_custom(func(p, q): return p.at < q.at)
	var cursor := a0
	for o in ops:
		var oa: float = a0 + float(o.at)
		var ow: float = o.w
		var oh: float = o.get("h", 2.1)
		var sill: float = o.get("sill", 0.0)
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

func _wall_piece(axis: int, fixed: float, a0: float, a1: float, y0: float, y1: float, t: float, mat_neg: String, mat_pos: String, body: StaticBody3D) -> void:
	var len := a1 - a0
	var mid := (a0 + a1) * 0.5
	var hy := y1 - y0
	if len <= 0.001 or hy <= 0.001:
		return
	var cy := (y0 + y1) * 0.5
	if axis == 0:
		mk.box(mat_neg, Vector3(mid, cy, fixed - t * 0.25), Vector3(len, hy, t * 0.5))
		mk.box(mat_pos, Vector3(mid, cy, fixed + t * 0.25), Vector3(len, hy, t * 0.5))
		col(body, Vector3(mid, cy, fixed), Vector3(len, hy, t))
	else:
		mk.box(mat_neg, Vector3(fixed - t * 0.25, cy, mid), Vector3(t * 0.5, hy, len))
		mk.box(mat_pos, Vector3(fixed + t * 0.25, cy, mid), Vector3(t * 0.5, hy, len))
		col(body, Vector3(fixed, cy, mid), Vector3(t, hy, len))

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
		Props.place(root, fixture, pos + Vector3(0, 0.05, 0), 0.0, false)
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = rng_
	l.omni_attenuation = 1.2
	l.shadow_enabled = shadow
	l.position = pos - Vector3(0, 0.15, 0)
	root.add_child(l)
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
	root.add_child(l)
	if plate_size != Vector2.ZERO:
		var b := Basis.from_euler(Vector3(0, deg_to_rad(rot_y), 0))
		mk.push(Transform3D(b, pos - b.z * 0.02))
		mk.box(plate, Vector3.ZERO, Vector3(plate_size.x, plate_size.y, 0.03))
		mk.pop()
	return l

func finish() -> void:
	var mi := mk.build_instance()
	mi.name = "Mesh"
	root.add_child(mi)
