extends Node
## Builds the Project Eden campus into scenes/maps/everglades/eden:
##   godot --headless --path . res://tools/maps/eden/build.tscn [-- --patch]
## Props, search boxes, records and signs moved or deleted by hand stay that way (keep.gd).
## --patch also clears planting under the campus and moves the one spawn and the one
## insertion it covers, in the existing Everglades district scenes. Safe to repeat.

const Gen := preload("res://tools/maps/everglades/gen.gd")
const Shells := preload("res://tools/maps/everglades/shells.gd")
const Plan := preload("res://tools/maps/eden/plan.gd")
const Parts := preload("res://tools/maps/eden/parts.gd")
const Finish := preload("res://tools/maps/eden/finish.gd")
const Dress := preload("res://tools/maps/eden/dress.gd")
const Story := preload("res://tools/maps/eden/story.gd")
const Stakes := preload("res://tools/maps/eden/stakes.gd")
const Keep := preload("res://tools/maps/eden/keep.gd")

const ROOT := "res://scenes/maps/everglades/eden/"
const EXT_T := 0.4
const INT_T := 0.16
const G := Plan.GROUND
const U := Plan.UPPER
const R := Plan.ROOF

var warnings: Array = []
## Occluder quads of the building being built: its walls and floor plates.
var _occ_verts := PackedVector3Array()
var _occ_index := PackedInt32Array()
## Floor each doorway needs clear, as [rect, label], per storey being built.
var _clear: Dictionary = {}

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ROOT + "meshes/props")
	_headquarters()
	_visitor_center()
	_greenhouse()
	_grounds()
	_campus()
	if "--patch" in OS.get_cmdline_user_args():
		_patch()
	for w in warnings:
		print("EDEN warning: ", w)
	print("EDEN done, %d warnings" % warnings.size())
	get_tree().quit()

# ------------------------------------------------------------------ helpers

func _building(title: String, footprint: Rect2) -> Node3D:
	var b: Node3D = (load(Gen.MAP + "map_building.gd") as GDScript).new()
	b.name = title.validate_node_name()
	b.map_title = title
	b.footprint = footprint
	return b

func _save(root: Node3D, file: String) -> void:
	_occluder(root, file)
	Keep.apply(root, ROOT + file + ".tscn")
	Gen.save_scene(root, ROOT + file + ".tscn")
	root.free()

func _finish(shell: Gen.Shell, parent: Node3D, file: String, label: String, rename := Finish.RENAME) -> void:
	shell.finish(parent, ROOT + "meshes/%s.res" % file, label, true, rename)

## `r` with `hole` cut out of it, as up to four rectangles.
static func _minus(r: Rect2, hole: Rect2) -> Array:
	var cut := r.intersection(hole)
	if cut.size.x <= 0.0 or cut.size.y <= 0.0:
		return [r]
	var out := []
	for piece: Rect2 in [
			Rect2(r.position.x, r.position.y, r.size.x, cut.position.y - r.position.y),
			Rect2(r.position.x, cut.end.y, r.size.x, r.end.y - cut.end.y),
			Rect2(r.position.x, cut.position.y, cut.position.x - r.position.x, cut.size.y),
			Rect2(cut.end.x, cut.position.y, r.end.x - cut.end.x, cut.size.y)]:
		if piece.size.x > 0.01 and piece.size.y > 0.01:
			out.append(piece)
	return out

## An occluder quad, a little inside the solid it stands for so nothing peeking past an
## edge is culled.
func _occlude(c: Vector3, u: Vector3, v: Vector3) -> void:
	const INSET := 0.04
	if u.length() <= INSET * 2.0 or v.length() <= INSET * 2.0:
		return
	u -= u.normalized() * INSET
	v -= v.normalized() * INSET
	var base := _occ_verts.size()
	_occ_verts.append_array(PackedVector3Array([c - u - v, c + u - v, c + u + v, c - u + v]))
	_occ_index.append_array(PackedInt32Array([base, base + 1, base + 2, base, base + 2, base + 3]))

## Writes what has been collected as the building's "Occluder". Only the two buildings with
## opaque walls get one.
func _occluder(root: Node3D, file: String) -> void:
	if file in ["headquarters", "visitor_center"] and not _occ_index.is_empty():
		var occ := ArrayOccluder3D.new()
		occ.set_arrays(_occ_verts, _occ_index)
		Gen.save_res(occ, ROOT + "meshes/%s_occluder.res" % file)
		var oi := OccluderInstance3D.new()
		oi.occluder = occ
		Gen.node(root, oi, "Occluder")
	_occ_verts = PackedVector3Array()
	_occ_index = PackedInt32Array()

## A floor or roof plate over `r` with its top at `top`, holes cut out.
func _slab(shell: Gen.Shell, mat: String, r: Rect2, top: float, thick: float, holes: Array = []) -> void:
	var parts := [r]
	for hole: Rect2 in holes:
		var next := []
		for p: Rect2 in parts:
			next.append_array(_minus(p, hole))
		parts = next
	for p: Rect2 in parts:
		var c := p.get_center()
		shell.solid(mat, Vector3(c.x, top - thick * 0.5, c.y), Vector3(p.size.x, thick, p.size.y), "floor")
		_occlude(Vector3(c.x, top - thick * 0.5, c.y), Vector3(p.size.x * 0.5, 0, 0), Vector3(0, 0, p.size.y * 0.5))

## A box standing on `base`, given by its footprint centre and size.
func _block(shell: Gen.Shell, mat: String, x: float, z: float, sx: float, sz: float, h: float, base: float, preset := "masonry") -> void:
	shell.solid(mat, Vector3(x, base + h * 0.5, z), Vector3(sx, h, sz), preset)

## A straight flight along z from (z0, y0) to (z1, y1), `width` wide about x: a ramp to
## walk on, drawn as steps. `rails` lists the sides (-1 west, 1 east) that need one.
func _stair(shell: Gen.Shell, x: float, width: float, z0: float, y0: float, z1: float, y1: float, rails: Array = []) -> void:
	var south := Vector2(z0, y0) if z0 > z1 else Vector2(z1, y1)
	var north := Vector2(z1, y1) if z0 > z1 else Vector2(z0, y0)
	var d := Vector3(0, north.y - south.y, north.x - south.x)
	var angle := atan2(d.y, -d.z)
	var basis := Basis(Vector3.RIGHT, angle)
	var mid := Vector3(x, (south.y + north.y) * 0.5, (south.x + north.x) * 0.5)
	var length := d.length()
	var rot := Vector3(rad_to_deg(angle), 0, 0)
	shell.collide("floor", mid - basis * Vector3.UP * 0.1, Vector3(width, 0.2, length), rot)
	var steps := maxi(2, roundi(absf(y1 - y0) / 0.175))
	for i in steps:
		var t := (i + 0.5) / steps
		var top := lerpf(y0, y1, t)
		var z := lerpf(z0, z1, t)
		shell.box("concrete_panel", Vector3(x, top - 0.12, z), Vector3(width - 0.02, 0.24, absf(z1 - z0) / steps))
	Parts.stair_trim(shell, x, width, z0, y0, z1, y1)
	for side: float in rails:
		var offset := Vector3(side * (width * 0.5 + 0.06), 0, 0)
		shell.solid("concrete", mid + offset + basis * Vector3.UP * 0.45, Vector3(0.12, 0.9, length), "masonry", rot)

## A waist-high guard from a to b (both on one axis).
func _rail(shell: Gen.Shell, a: Vector2, b: Vector2, base: float, mat := "metal_black") -> void:
	var c := (a + b) * 0.5
	var size := Vector2(maxf(absf(b.x - a.x), 0.1), maxf(absf(b.y - a.y), 0.1))
	shell.solid(mat, Vector3(c.x, base + 1.05, c.y), Vector3(size.x, 0.1, size.y), "metal")
	shell.collide("sheet", Vector3(c.x, base + 0.52, c.y), Vector3(size.x, 1.04, size.y))
	var n := maxi(1, int(a.distance_to(b) / 1.6))
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		shell.box(mat, Vector3(p.x, base + 0.5, p.y), Vector3(0.07, 1.0, 0.07))

func _mark(parent: Node3D, id: String, pos: Vector3) -> void:
	Gen.piece(Gen.group(parent, "Landmarks"), "map_landmark", id.to_pascal_case(), Gen.at(pos), {"id": id})

func _sign(parent: Node3D, text: String, xf: Transform3D, plate := Vector2.ZERO, px := 0.006, range_end := 60.0) -> void:
	var s: Label3D = (load(Gen.MAP + "map_sign.gd") as GDScript).new()
	s.text = text
	s.pixel_size = px
	s.font_size = 64
	s.outline_size = 0
	s.modulate = Color(0.1, 0.16, 0.13) if plate != Vector2.ZERO else Color(0.86, 0.9, 0.84)
	s.set("plate_size", plate)
	s.visibility_range_end = range_end
	s.set("plate", "pbr_plastic_white@dirty")
	Gen.node(Gen.group(parent, "Signs"), s, "Sign")
	s.transform = xf

func _prop(parent: Node3D, kind: String, pos: Vector3, yaw := 0.0, solid := true) -> void:
	Gen.piece(Gen.group(parent, "Props"), "map_prop", kind.to_pascal_case(), Gen.at(pos, yaw), {"kind": kind, "solid": solid})

# ------------------------------------------------------------------ rooms and walls

## Wall segments between the rooms of one storey, from the shared Everglades edge finder.
func _edges(rooms: Dictionary) -> RefCounted:
	var finder: RefCounted = Shells.new()
	for id: String in rooms:
		var r: Array = rooms[id]
		finder.rooms[id] = {"rect": Rect2(r[0], r[1], r[2] - r[0], r[3] - r[1])}
	finder._find_edges()
	return finder

## Openings for each edge index: [from, to, kind].
func _openings(finder: RefCounted, doors: Array, rooms: Dictionary, bay: float) -> Dictionary:
	var out := {}
	for i in finder.edges.size():
		out[i] = []
	for d: Array in doors:
		var a: String = d[0]
		var b: String = d[1]
		var best := -1
		for i in finder.edges.size():
			var e: Dictionary = finder.edges[i]
			var fits := false
			if b in ["N", "S", "E", "W"]:
				fits = (e.low == "" or e.high == "") and (e.low == a or e.high == a) and finder._side_of(e, a) == b
			else:
				fits = (e.low == a and e.high == b) or (e.low == b and e.high == a)
			if fits and (best < 0 or e.hi - e.lo > finder.edges[best].hi - finder.edges[best].lo):
				best = i
		if best < 0:
			warnings.append("no wall for door %s/%s" % [a, b])
			continue
		var e: Dictionary = finder.edges[best]
		var width: float = d[4]
		var margin := width * 0.5 + 0.15
		if e.hi - e.lo < margin * 2.0:
			warnings.append("wall too short for door %s/%s: %.2f m" % [a, b, e.hi - e.lo])
			continue
		var c := clampf(lerpf(e.lo, e.hi, d[2]), e.lo + margin, e.hi - margin)
		out[best].append([c - width * 0.5, c + width * 0.5, d[3]])
	for i in finder.edges.size():
		var e: Dictionary = finder.edges[i]
		if e.low != "" and e.high != "":
			continue
		var room: String = e.low if e.low != "" else e.high
		if rooms[room][5].get("blind", false) or bay <= 0.0:
			continue
		var length: float = e.hi - e.lo
		var n := int(length / bay)
		if length >= 2.8:
			n = maxi(n, 1)
		for k in n:
			var c: float = e.lo + length * (k + 0.5) / n
			var width := minf(2.4, length / n - 1.1)
			if width < 0.9 or out[i].any(func(o): return o[0] < c + width * 0.5 + 0.5 and o[1] > c - width * 0.5 - 0.5):
				continue
			out[i].append([c - width * 0.5, c + width * 0.5, "window"])
	return out

func _edge_box(e: Dictionary, u0: float, u1: float, y0: float, y1: float, thick: float, off := 0.0) -> Array:
	var u := (u0 + u1) * 0.5
	var y := (y0 + y1) * 0.5
	if e.axis == "x":
		return [Vector3(u, y, e.at + off), Vector3(u1 - u0, y1 - y0, thick)]
	return [Vector3(e.at + off, y, u), Vector3(thick, y1 - y0, u1 - u0)]

func _span(shell: Gen.Shell, e: Dictionary, u0: float, u1: float, y0: float, y1: float, thick: float, mat: String, preset: String) -> void:
	if u1 - u0 < 0.02 or y1 - y0 < 0.02:
		return
	var b := _edge_box(e, u0, u1, y0, y1, thick)
	shell.solid(mat, b[0], b[1], preset)
	var size: Vector3 = b[1]
	_occlude(b[0], Vector3(size.x * 0.5, 0, 0) if e.axis == "x" else Vector3(0, 0, size.z * 0.5), Vector3(0, size.y * 0.5, 0))

## Walls of one storey. `base` is where they start, `floor_y` the walking surface and
## `top_of` gives the height each room's walls reach.
func _walls(shell: Gen.Shell, root: Node3D, finder: RefCounted, openings: Dictionary, base: float, floor_y: float, top_of: Callable, doors_name: String) -> void:
	for i in finder.edges.size():
		var e: Dictionary = finder.edges[i]
		var ext: bool = e.low == "" or e.high == ""
		var thick := EXT_T if ext else INT_T
		var mat := "concrete" if ext else "concrete_panel"
		var preset := "masonry" if ext else "partition"
		var top := 0.0
		for room: String in [e.low, e.high]:
			if room != "":
				top = maxf(top, top_of.call(room))
		# North-south walls end a hair lower, so crossing tops never share a plane.
		if e.axis == "z":
			top -= 0.006
		var u0: float = e.lo
		var u1: float = e.hi
		for end in 2:
			var u: float = e.lo if end == 0 else e.hi
			if not finder._crossed(e, u) or finder._continues(e, u):
				continue
			var grow := thick * 0.5 if e.axis == "x" else -thick * 0.5
			if end == 0:
				u0 -= grow
			else:
				u1 += grow
		var cuts: Array = openings[i]
		for o: Array in cuts:
			if o[2] == "window":
				continue
			var way := Rect2(o[0], e.at - 1.0, o[1] - o[0], 2.0) if e.axis == "x" else Rect2(e.at - 1.0, o[0], 2.0, o[1] - o[0])
			var level := "%s:%d" % [root.name, int(floor_y)]
			if not _clear.has(level):
				_clear[level] = []
			_clear[level].append([way.grow(-0.05), "%s/%s" % [e.low, e.high]])
		cuts.sort_custom(func(a, b): return a[0] < b[0])
		var from := u0
		for o: Array in cuts:
			_span(shell, e, from, o[0], base, top, thick, mat, preset)
			_opening(shell, root, e, o, base, floor_y, top, thick, mat, preset, doors_name)
			from = o[1]
		_span(shell, e, from, u1, base, top, thick, mat, preset)

func _opening(shell: Gen.Shell, root: Node3D, e: Dictionary, o: Array, base: float, floor_y: float, top: float, thick: float, mat: String, preset: String, doors_name: String) -> void:
	var lo: float = o[0]
	var hi: float = o[1]
	var kind: String = o[2]
	var head: float = floor_y + {"door": 2.14, "shut": 2.14, "arch": 2.8, "entry": 3.2, "dock": 3.1, "window": 3.1}[kind]
	if kind == "window":
		_span(shell, e, lo, hi, base, floor_y + 0.9, thick, mat, preset)
		# Deep reveal: the glass sits at the inner face, the frame fills the recess.
		var inward := 1.0 if e.low == "" else -1.0
		var pane := _edge_box(e, lo + 0.07, hi - 0.07, floor_y + 0.97, head - 0.07, 0.03, inward * (thick * 0.5 - 0.09))
		shell.box("glass_dirty", pane[0], pane[1])
		shell.collide("sheet", pane[0], pane[1])
		for part in [[lo, hi, 0.9, 0.97], [lo, hi, head - floor_y - 0.07, head - floor_y], [lo, lo + 0.07, 0.97, head - floor_y - 0.07], [hi - 0.07, hi, 0.97, head - floor_y - 0.07], [(lo + hi) * 0.5 - 0.035, (lo + hi) * 0.5 + 0.035, 0.97, head - floor_y - 0.07]]:
			var f := _edge_box(e, part[0], part[1], floor_y + part[2], floor_y + part[3], 0.09, inward * (thick * 0.5 - 0.09))
			shell.box("metal_black", f[0], f[1])
	_span(shell, e, lo, hi, head, top, thick, mat, preset)
	if kind == "door" or kind == "shut":
		var at := Vector3(lo, floor_y, e.at) if e.axis == "x" else Vector3(e.at, floor_y, lo)
		Gen.piece(Gen.group(root, doors_name), "map_door", "Door", Gen.at(at, 0.0 if e.axis == "x" else -90.0),
				{"width": hi - lo, "height": 2.12, "material": "metal" if (e.low == "" or e.high == "") else "wood", "open": kind == "door", "kit_leaf": Finish.door_leaf(e.low, e.high)})

## Structural blocks and, through `dress`, the furniture of one storey.
func _fill(shell: Gen.Shell, root: Node3D, furniture: Array, level: int, base: float, dress: RefCounted) -> void:
	for f: Array in furniture:
		if int(f[0]) != level:
			continue
		var foot := Rect2(f[1] - f[3] * 0.5, f[2] - f[4] * 0.5, f[3], f[4])
		for way: Array in _clear.get("%s:%d" % [root.name, int(base)], []):
			if foot.intersects(way[0]):
				warnings.append("%s: block at (%.1f, %.1f) stands in the doorway %s" % [root.name, f[1], f[2], way[1]])
		if String(f[6]).begins_with("@"):
			dress.place(f, base)
			continue
		var preset := "metal" if String(f[6]).begins_with("metal") else ("masonry" if String(f[6]).begins_with("concrete") else "plank")
		if f[6] == "concrete" and f[5] >= 4.0:
			Parts.column(shell, f[1], f[2], f[3], f[5], base)
		else:
			_block(shell, f[6], f[1], f[2], f[3], f[4], f[5], base, preset)

## One storey's rooms: air spaces, landmarks, wall finishes, fittings, lamps and grime.
## `ceiling_of` gives the soffit height of a room.
func _rooms(shell: Gen.Shell, root: Node3D, finder: RefCounted, openings: Dictionary, rooms: Dictionary, prefix: String, floor_y: float, ceiling_of: Callable) -> void:
	var holder := Gen.group(root, "Rooms")
	var items: Array = []
	var line_top := func(id: String) -> float:
		# Open to the storey above: the lining runs on to where that one starts.
		if id == "eaststair" or (prefix == "hq" and id == "atrium"):
			return U - 0.005
		return float(ceiling_of.call(id)) - 0.015
	Finish.linings(shell, finder, openings, rooms, prefix, floor_y, line_top)
	for id: String in rooms:
		var r: Array = rooms[id]
		var rect := Rect2(r[0], r[1], r[2] - r[0], r[3] - r[1])
		var c := rect.get_center()
		var node_name := "%s%s" % [prefix.to_pascal_case(), id.to_pascal_case()]
		var mark: Array = r[5].get("mark", [c.x, c.y])
		_mark(root, "eden_%s_%s" % [prefix, id], Vector3(mark[0], floor_y, mark[1]))
		if r[5].get("void", false):
			continue
		Gen.piece(holder, "map_room", node_name, Gen.at(Vector3(c.x, floor_y, c.y)), {"size": rect.size, "recipe": "hall", "mood": Finish.of(prefix, id).mood})
		var lit := rect
		var points: Array = []
		if id == "eaststair":
			# Only the strip under the upper landing has a soffit to hang from.
			lit = Rect2(33, 3.4, 6, 2.6)
		elif id.begins_with("corridor"):
			# Between the corridor's beams.
			for k in 6:
				points.append(Vector2(-28.9 + k * 6.4, 0.0))
		Finish.light_room(shell, root, items, prefix, id, lit, floor_y, ceiling_of.call(id), points)
		Finish.floor_grime(root, "%s/%s" % [prefix, id], rect.grow(-0.5), floor_y)
	Finish.exits(root, items, finder, openings, floor_y)
	Finish.kit_piece(root, "Fittings%s" % prefix.to_pascal_case(), items, floor_y)

# ------------------------------------------------------------------ loot and danger

func _search(parent: Node3D, xf: Transform3D, size: Vector3, label: String, table: String, locked: bool) -> void:
	Gen.piece(Gen.group(parent, "Search"), "map_search", label.validate_node_name().replace(" ", ""), xf, {"size": size, "label": label, "table": table, "locked": locked})

func _spawns(root: Node3D, key: String, floor_y: float) -> void:
	for s: Array in Stakes.SPAWNS.get(key, []):
		var at := Vector3(s[0], floor_y, s[1])
		var patrol := PackedVector3Array()
		for p: Array in s[6]:
			patrol.append(Vector3(p[0], floor_y, p[1]) - at)
		Gen.piece(Gen.group(root, "Spawns"), "map_spawn", "Spawn", Gen.at(at),
				{"kinds": PackedStringArray(s[2]), "chance": s[3], "rest": s[4], "territory": s[5], "patrol": patrol, "area": "eden"})

## One storey's search points, infected, contaminated air and the seepage that marks it.
func _stakes(root: Node3D, dress: RefCounted, key: String, floor_y: float) -> void:
	for s: Array in Stakes.SEARCH.get(key, []):
		_search(root, Gen.at(Vector3(s[0], floor_y + s[4], s[1])), Vector3(s[2] + 0.12, s[5] + 0.05, s[3] + 0.12), s[6], s[7], s.size() > 8 and s[8])
	_spawns(root, key, floor_y)
	for c: Array in Stakes.CONTAMINATION.get(key, []):
		Gen.piece(Gen.group(root, "Contamination"), "map_contamination", "Contamination", Gen.at(Vector3(c[0], floor_y, c[1])), {"size": Vector3(c[2], c[4], c[3]), "rate": c[5]})
	for d: Array in Stakes.STAINS.get(key, []):
		var normal := Basis(Vector3.UP, deg_to_rad(d[4])) * Vector3.BACK
		Finish.decal(root, d[0], Transform3D(Basis(normal.cross(Vector3.DOWN), normal, Vector3.DOWN), Vector3(d[1], floor_y + d[2], d[3])), Vector2(d[5], d[6]), 0.85)
	for v: Array in Stakes.GROWTH.get(key, []):
		dress.vine(v[0], v[1])

# ------------------------------------------------------------------ signs and story

## A point on the inside face of `id`'s wall on `side`, `t` along the room, and the yaw
## facing into the room. Warns if something `width` wide there would cover an opening.
func _wall_spot(finder: RefCounted, openings: Dictionary, rooms: Dictionary, id: String, side: String, t: float, width: float) -> Dictionary:
	var r: Array = rooms[id]
	var along_x := side in ["N", "S"]
	var u := lerpf(r[0], r[2], t) if along_x else lerpf(r[1], r[3], t)
	for i in finder.edges.size():
		var e: Dictionary = finder.edges[i]
		if (e.low != id and e.high != id) or finder._side_of(e, id) != side or u < e.lo or u > e.hi:
			continue
		for o: Array in openings[i]:
			if o[0] < u + width * 0.5 and o[1] > u - width * 0.5:
				warnings.append("%s: something on the %s wall at %.1f covers a %s" % [id, side, u, o[2]])
		var inward := 1.0 if e.high == id else -1.0
		var face: float = e.at + inward * ((EXT_T if (e.low == "" or e.high == "") else INT_T) * 0.5 + 0.015)
		var yaw := (0.0 if inward > 0.0 else 180.0) if along_x else inward * 90.0
		return {"pos": Vector3(u, 0, face) if along_x else Vector3(face, 0, u), "yaw": yaw}
	warnings.append("no wall on the %s side of %s at %.1f" % [side, id, u])
	return {}

func _wall_items(root: Node3D, dress: RefCounted, finder: RefCounted, openings: Dictionary, rooms: Dictionary, list: Array, floor_y: float) -> void:
	for w: Array in list:
		if not rooms.has(w[0]):
			continue
		var item: String = w[4]
		# Lettering above the door heads may run over an opening.
		var spot := _wall_spot(finder, openings, rooms, w[0], w[1], w[2], 0.0 if item == "text" and w[3] > 2.5 else w[5])
		if spot.is_empty():
			continue
		var basis := Basis(Vector3.UP, deg_to_rad(spot.yaw))
		var at: Vector3 = spot.pos + Vector3(0, floor_y + w[3], 0)
		var text: String = w[6]
		match item:
			"text":
				_sign(root, text, Transform3D(basis, at + basis * Vector3(0, 0, 0.006)), Vector2.ZERO, w[7])
				var lettering := root.get_node("Signs").get_child(-1) as Label3D
				lettering.modulate = Color(0.1, 0.17, 0.13)
			"sign":
				var lines := text.split("\n").size()
				_sign(root, text, Transform3D(basis, at + basis * Vector3(0, 0, 0.037)), Vector2(w[5], lines * 64.0 * w[7] * 1.15 + 0.08), w[7], 35.0)
			_:
				dress.wall(item, at, spot.yaw, w[5])
				if text != "":
					# Written on a whiteboard, or titled above or below the picture.
					var drop: float = {"whiteboard": 0.0, "poster": -0.34, "chart": -w[5] * 0.28 - 0.13}[item]
					var out: float = {"whiteboard": 0.037, "poster": 0.038, "chart": 0.012}[item]
					_sign(root, text, Transform3D(basis, at + Vector3(0, drop, 0) + basis * Vector3(0, 0, out)), Vector2.ZERO, w[7], 25.0)
					var ink := root.get_node("Signs").get_child(-1) as Label3D
					ink.modulate = Color(0.1, 0.16, 0.2) if item != "chart" else Color(0.8, 0.84, 0.76)

## A name plate beside every door that leads off a room people pass through.
func _door_plates(root: Node3D, finder: RefCounted, openings: Dictionary, rooms: Dictionary, floor_y: float) -> void:
	for i in finder.edges.size():
		var e: Dictionary = finder.edges[i]
		if e.low == "" or e.high == "":
			continue
		var low_public: bool = e.low in Story.CIRCULATION
		if low_public == (e.high in Story.CIRCULATION):
			continue
		var public_id: String = e.low if low_public else e.high
		var text := String(rooms[e.high if low_public else e.low][4]).to_upper()
		var width := text.length() * 0.034 + 0.1
		var cuts: Array = openings[i]
		for o: Array in cuts:
			if o[2] == "window":
				continue
			for u: float in [o[1] + 0.16 + width * 0.5, o[0] - 0.16 - width * 0.5]:
				if u - width * 0.5 < e.lo + 0.1 or u + width * 0.5 > e.hi - 0.1 or cuts.any(func(c): return c[0] < u + width * 0.5 and c[1] > u - width * 0.5):
					continue
				var inward := 1.0 if e.high == public_id else -1.0
				var face: float = e.at + inward * (INT_T * 0.5 + 0.052)
				var pos := Vector3(u, floor_y + 1.6, face) if e.axis == "x" else Vector3(face, floor_y + 1.6, u)
				var yaw := (0.0 if inward > 0.0 else PI) if e.axis == "x" else inward * PI * 0.5
				_sign(root, text, Transform3D(Basis(Vector3.UP, yaw), pos), Vector2(width, 0.12), 0.0009, 25.0)
				break

## Signs, records, belongings, planting and growth of one storey or ground.
func _story(root: Node3D, dress: RefCounted, key: String, floor_y: float) -> void:
	for s: Array in Story.SIGNS.get(key, []):
		_sign(root, s[0], Transform3D(Basis(Vector3.UP, deg_to_rad(s[4])), Vector3(s[1], floor_y + s[2], s[3])), Vector2(s[6], s[7]), s[5], 40.0)
	for r: Array in Story.RECORDS.get(key, []):
		Gen.piece(Gen.group(root, "Records"), "map_record", String(r[0]).to_pascal_case(), Gen.at(Vector3(r[1], floor_y + r[2], r[3]), r[4]), {"record_id": r[0], "model": r[5]})
	dress.scatter(Story.SCATTER.get(key, []), floor_y)
	for v: Array in Story.VINES.get(key, []):
		dress.vine(v[0], v[1])
	for p: Array in Story.PLANTS.get(key, []):
		_plant(root, p[0], Vector3(p[1], p[2], p[3]), p[4])

## A plant without collision, turned by where it stands.
func _plant(root: Node3D, kind: String, pos: Vector3, scale := 1.0) -> void:
	var yaw := fposmod(pos.x * 71.0 + pos.z * 37.0, 360.0)
	var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)).scaled_local(Vector3.ONE * scale), pos)
	Gen.piece(Gen.group(root, "Planting"), "map_prop", kind.to_pascal_case(), xf, {"kind": kind, "solid": false})

# ------------------------------------------------------------------ headquarters

func _headquarters() -> void:
	var root := _building("Eden Headquarters", Rect2(-32, -15, 71, 32.75))
	var ground := Gen.Shell.new()
	var upper := Gen.Shell.new()
	var roof := Gen.Shell.new()
	var g := _edges(Plan.HQ_GROUND)
	var u := _edges(Plan.HQ_UPPER)
	var gop := _openings(g, Plan.HQ_DOORS_GROUND, Plan.HQ_GROUND, 4.0)
	var uop := _openings(u, Plan.HQ_DOORS_UPPER, Plan.HQ_UPPER, 3.6)
	_walls(ground, root, g, gop, -0.03, G, func(_room): return U - 0.005, "DoorsGround")
	_walls(upper, root, u, uop, U - 0.005, U, func(room): return Plan.ATRIUM_ROOF if room == "atrium" else R - 0.005, "DoorsUpper")

	# Ground floor plates.
	for id: String in Plan.HQ_GROUND:
		var r: Array = Plan.HQ_GROUND[id]
		_slab(ground, Finish.of("hq", id).floor, Rect2(r[0], r[1], r[2] - r[0], r[3] - r[1]), G, 0.12)
	# Upper floor, open over the atrium and the east stair.
	var stair_well := Rect2(33.0, -2.9, 6.0, 6.3)
	for id: String in Plan.HQ_UPPER:
		var r: Array = Plan.HQ_UPPER[id]
		if r[5].get("void", false):
			continue
		_slab(upper, Finish.of("hq2", id).floor, Rect2(r[0], r[1], r[2] - r[0], r[3] - r[1]), U, 0.3, [stair_well])
		_slab(roof, "roof_felt", Rect2(r[0], r[1], r[2] - r[0], r[3] - r[1]), R + 0.3, 0.3)
	# Atrium gallery: west, north and east balconies around the double-height void.
	_slab(upper, "panel_in", Rect2(6, -5, 2.8, 20), U, 0.3)
	_slab(upper, "panel_in", Rect2(8.8, -5, 13.2, 3.0), U, 0.3)
	_slab(upper, "panel_in", Rect2(19.2, -2, 2.8, 6.0), U, 0.3)
	_rail(upper, Vector2(8.8, -2), Vector2(8.8, 14.9), U)
	_rail(upper, Vector2(8.8, -2), Vector2(19.2, -2), U)
	_rail(upper, Vector2(19.2, -2), Vector2(19.2, 4.0), U)
	# Atrium stair, climbing north from beside the entrance to the east balcony.
	_stair(ground, 20.5, 2.4, 11.8, G, 4.0, U, [-1.0])
	# Atrium roof, raised above the rest for a clerestory.
	_slab(roof, "roof_felt", Rect2(6, -5, 16, 20), Plan.ATRIUM_ROOF + 0.35, 0.35)
	for x: float in [10.0, 14.0, 18.0]:
		roof.box("concrete_in", Vector3(x, Plan.ATRIUM_ROOF - 0.35, 5.0), Vector3(0.45, 0.7, 19.6))

	# East stair: two flights about a spine wall.
	var half := (G + U) * 0.5
	_stair(ground, 37.6, 2.4, 3.4, G, -0.4, half)
	_slab(ground, "concrete_panel", Rect2(33.2, -2.9, 5.6, 2.5), half, 0.2)
	_stair(ground, 34.4, 2.4, -0.4, half, 3.4, U)
	_block(ground, "concrete", 36.0, 1.5, 0.4, 3.8, U + 1.0, 0.0)
	_rail(upper, Vector2(35.8, 3.45), Vector2(38.8, 3.45), U)

	# West external stair and landing to the upper corridor.
	_stair(ground, -33.5, 2.4, 11.5, 0.0, 3.6, U, [-1.0])
	_slab(ground, "concrete_panel", Rect2(-34.76, -2.2, 2.56, 5.8), U, 0.3)
	_rail(upper, Vector2(-34.7, -2.15), Vector2(-34.7, 3.6), U)
	_rail(upper, Vector2(-34.7, -2.15), Vector2(-32.2, -2.15), U)
	for z: float in [-1.9, 3.2]:
		_block(ground, "concrete", -34.5, z, 0.45, 0.45, U - 0.3, 0.0)
	# Loading dock canopy.
	_slab(ground, "concrete", Rect2(-37.0, 11.8, 4.8, 3.2), 3.7, 0.25)

	# Brise-soleil fins and deep slab edges: the campus rhythm.
	for pair: Array in [[g, gop, 0.0, U - 0.2], [u, uop, U + 0.2, R + 0.2]]:
		var finder: RefCounted = pair[0]
		var shell: Gen.Shell = ground if pair[2] == 0.0 else upper
		for i in finder.edges.size():
			var e: Dictionary = finder.edges[i]
			if not (e.low == "" or e.high == ""):
				continue
			var room: String = e.low if e.low != "" else e.high
			var out := -1.0 if e.low == "" else 1.0
			# Bands: the floor plate expressed outside.
			var band_y: float = U - 0.35 if pair[2] == 0.0 else R - 0.05
			var b := _edge_box(e, e.lo - 0.2, e.hi + 0.2, band_y, band_y + 0.45, 0.45, out * 0.4)
			shell.box("concrete_panel", b[0], b[1])
			if pair[2] > 0.0:
				var p := _edge_box(e, e.lo - 0.15, e.hi + 0.15, R + 0.4, R + 1.35, 0.3, out * 0.05)
				roof.solid("concrete", p[0], p[1], "masonry")
			# The west face carries the external stair, so it stays flat.
			if room == "corridor" or room == "corridor2" or (e.axis == "z" and e.at < -31.9):
				continue
			var length: float = e.hi - e.lo
			var n := maxi(1, roundi(length / 3.6))
			for k in n + 1:
				var at: float = e.lo + length * k / n
				var blocked := false
				for o: Array in pair[1][i]:
					blocked = blocked or (at > o[0] - 0.35 and at < o[1] + 0.35)
				if blocked:
					continue
				var f := _edge_box(e, at - 0.17, at + 0.17, pair[2] - 0.03, pair[3], 0.7, out * 0.52)
				shell.solid("concrete", f[0], f[1], "masonry")

	# Entrance: deep canopy on columns, and the director's office cantilevered beside it.
	_slab(ground, "concrete", Rect2(6.2, 15.2, 15.6, 2.55), U, 0.45)
	for x: float in [6.8, 10.6, 17.4, 21.2]:
		_block(ground, "concrete", x, 17.3, 0.6, 0.6, U - 0.45, 0.0)
	for x: float in [25.0, 30.5, 36.0]:
		upper.box("concrete", Vector3(x, U - 0.55, 16.2), Vector3(0.5, 0.55, 3.0))
	# Courtyard to the north: paving, planters and a reflecting pool toward the river.
	_slab(ground, "concrete_panel", Rect2(6.2, -15, 15.6, 9.8), 0.05, 0.1)
	for def: Array in [[8.2, -14.0, 2.6, 1.6], [19.5, -7.5, 3.0, 2.0], [18.5, -13.5, 4.0, 1.6]]:
		_block(ground, "concrete", def[0], def[1], def[2], def[3], 0.75, 0.0)
		_block(ground, "dirt", def[0], def[1], def[2] - 0.3, def[3] - 0.3, 0.08, 0.75)
		_prop(root, "palmetto", Vector3(def[0], 0.82, def[1]), def[0] * 37.0, false)
	for def: Array in [[13.5, -12.6, 6.0, 0.3], [13.5, -8.8, 6.0, 0.3], [10.6, -10.7, 0.3, 3.5], [16.4, -10.7, 0.3, 3.5]]:
		_block(ground, "concrete", def[0], def[1], def[2], def[3], 0.45, 0.0)
	ground.box("water", Vector3(13.5, 0.26, -10.7), Vector3(5.5, 0.02, 3.5))

	var troughs: Array = []
	_headquarters_detail(ground, upper, roof, g, gop, u, uop, troughs)
	for p: Array in troughs:
		_plant(root, "palmetto" if p[1] else "grass_tuft", p[0], 0.4 if p[1] else 1.0)

	var low := Dress.new(root)
	var high := Dress.new(root)
	_fill(ground, root, Plan.HQ_FURNITURE, 0, G, low)
	_fill(upper, root, Plan.HQ_FURNITURE, 1, U, high)
	_wall_items(root, low, g, gop, Plan.HQ_GROUND, Story.WALLS.hq, G)
	_wall_items(root, high, u, uop, Plan.HQ_UPPER, Story.WALLS.hq2, U)
	_door_plates(root, g, gop, Plan.HQ_GROUND, G)
	_door_plates(root, u, uop, Plan.HQ_UPPER, U)
	_story(root, low, "hq", G)
	_story(root, high, "hq2", U)
	_stakes(root, low, "hq", G)
	_stakes(root, high, "hq2", U)
	# Something was carried from the ward door to the far bed.
	for def: Array in [["blood_smear", 31.6, -10.4, 70.0, 1.8], ["blood_smear", 29.8, -8.8, 55.0, 1.4], ["blood_pool", 33.9, -11.6, 0.0, 1.1]]:
		Finish.decal(root, def[0], Transform3D(Basis(Vector3.UP, deg_to_rad(def[3])), Vector3(def[1], G, def[2])), Vector2(def[4], def[4]), 0.88)
	# The entrance upstand is still planted.
	for k in 11:
		_plant(root, "palmetto" if k % 3 == 0 else "grass_tuft", Vector3(7.0 + k * 1.4, U + 0.2, 17.3), 0.4 if k % 3 == 0 else 0.9)
	_rooms(ground, root, g, gop, Plan.HQ_GROUND, "hq", G, func(id): return Plan.ATRIUM_ROOF if id == "atrium" else U - 0.3)
	_rooms(upper, root, u, uop, Plan.HQ_UPPER, "hq2", U, func(id): return Plan.ATRIUM_ROOF if id == "atrium" else R)
	Finish.streaks(root, g, gop, func(_room): return U - 0.35)
	Finish.streaks(root, u, uop, func(_room): return R + 1.34)
	# Under the entrance canopy: one fitting of three still burns.
	var canopy: Array = []
	for x: float in [10.4, 14.0, 17.6]:
		var live := x == 14.0
		canopy.append(["kit_ind_light_batten_120", Gen.at(Vector3(x, U - 0.45, 16.4)), {"lights": false, "solid": false, "swap": {"light_panel": "light_warm" if live else "pbr_plastic_white@dirty"}}])
		if live:
			Finish.lamp(root, Vector3(x, U - 0.9, 16.4), Color(1.0, 0.80, 0.55), 1.4, 8.0, true, 45.0)
	Finish.kit_piece(root, "FittingsCanopy", canopy, 0.0)
	_mark(root, "eden_hq_entry", Vector3(14, 0.05, 19))
	_mark(root, "eden_hq_court", Vector3(13.5, 0.05, -6.8))
	_mark(root, "eden_hq_loading", Vector3(-35.5, 0.05, 0.0))
	_mark(root, "eden_hq_stair_top", Vector3(-33.5, U, 1.0))

	_sign(root, "PROJECT EDEN", Transform3D(Basis.IDENTITY, Vector3(14, 4.42, 17.79)), Vector2.ZERO, 0.012)
	_sign(root, "GIVING NATURE A SECOND CHANCE", Transform3D(Basis.IDENTITY, Vector3(14, 3.94, 17.79)), Vector2.ZERO, 0.0055)
	_sign(root, "MONITORING AND OPERATIONS", Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(6.1, U + 2.55, -3.3)), Vector2.ZERO, 0.0035)

	_finish(ground, root, "hq_ground", "Ground")
	_finish(upper, root, "hq_upper", "Upper")
	_finish(roof, root, "hq_roof", "Roof")
	_save(root, "headquarters")

## Whether a pipe at `at` on the wall line of `e` would run across any storey's opening.
func _crosses_opening(e: Dictionary, at: float, storeys: Array) -> bool:
	for pair: Array in storeys:
		for i in pair[0].edges.size():
			var other: Dictionary = pair[0].edges[i]
			if other.axis != e.axis or absf(other.at - e.at) > 0.1:
				continue
			for o: Array in pair[1][i]:
				if at > o[0] - 0.4 and at < o[1] + 0.4:
					return true
	return false

## Finished architecture over the headquarters massing.
func _headquarters_detail(ground: Gen.Shell, upper: Gen.Shell, roof: Gen.Shell, g: RefCounted, gop: Dictionary, u: RefCounted, uop: Dictionary, planted: Array) -> void:
	Parts.openings(ground, g, gop, G, 0.6, true)
	Parts.openings(upper, u, uop, U, 0.85, false)
	for e: Dictionary in g.edges:
		if not Parts.is_exterior(e):
			continue
		# The blind south face of the plant rooms becomes a lattice screen.
		if e.axis == "x" and e.at > 14.9 and (e.low if e.low != "" else e.high) in ["electrical", "mechanical", "equipment"]:
			Parts.lattice(ground, e, e.lo + 0.45, e.hi - 0.45, 0.9, 3.4)
	for e: Dictionary in u.edges:
		if not Parts.is_exterior(e):
			continue
		var room: String = e.low if e.low != "" else e.high
		Parts.coping(roof, e, R + 1.35)
		# Planting troughs under the staff floor's south windows and over the court.
		var south_wing: bool = e.axis == "x" and e.at > 14.9 and e.at < 16.0 and e.hi <= 6.1
		if south_wing or room in ["ops", "conference"] and (e.axis == "z" and absf(e.at - 6.0) < 0.1 or e.axis == "z" and absf(e.at - 22.0) < 0.1):
			Parts.trough(upper, e, e.lo + 0.5, e.hi - 0.5, U + 0.12)
			var at_u: float = e.lo + 1.0
			var n_plants := 0
			while at_u < e.hi - 0.9:
				planted.append([Parts._point(e, at_u, U + 0.56, Parts.HALF + 0.32), n_plants % 3 == 0])
				at_u += 1.1
				n_plants += 1
		var length: float = e.hi - e.lo
		if length > 8.0:
			var n := maxi(1, roundi(length / 3.6))
			for k in range(2, n, 4):
				var at: float = e.lo + length * k / n + 0.35
				if not _crosses_opening(e, at, [[g, gop], [u, uop]]):
					Parts.downpipe(roof, e, at, R - 0.1)
	# Soffits and exposed beams.
	for id: String in Plan.HQ_GROUND:
		var r: Array = Plan.HQ_GROUND[id]
		if id not in ["atrium", "eaststair"]:
			Parts.ceiling(ground, Rect2(r[0], r[1], r[2] - r[0], r[3] - r[1]), U - 0.3, id != "corridor", Finish.of("hq", id).ceiling)
	for id: String in Plan.HQ_UPPER:
		var r: Array = Plan.HQ_UPPER[id]
		if id != "atrium":
			Parts.ceiling(upper, Rect2(r[0], r[1], r[2] - r[0], r[3] - r[1]), R, id != "corridor2", Finish.of("hq2", id).ceiling)
	# Corridor: beams every bay, with a service tray running its length.
	for storey: Array in [[ground, U - 0.3], [upper, R]]:
		var shell: Gen.Shell = storey[0]
		var y: float = storey[1]
		for k in 12:
			shell.box("concrete_in", Vector3(-30.5 + k * 3.2, y - 0.16, 0), Vector3(0.24, 0.3, 3.0))
		shell.box("metal_grey", Vector3(-13, y - 0.36, -0.8), Vector3(37.6, 0.06, 0.45))
		shell.mk.tube("rust", Vector3(-31.8, y - 0.42, 0.9), Vector3(5.8, y - 0.42, 0.9), 0.07, 0.07, 6)
	# Atrium: coffered roof, deep balcony fascias and a ledge under the clerestory.
	Parts.ceiling(upper, Rect2(6, -5, 16, 20), Plan.ATRIUM_ROOF, false)
	for z: float in [-1.0, 3.0, 7.0, 11.0]:
		upper.box("panel_in", Vector3(14, Plan.ATRIUM_ROOF - 0.22, z), Vector3(15.8, 0.42, 0.3))
	for def: Array in [[8.8, 6.45, 0.14, 16.9], [14.0, -2.0, 10.53, 0.144], [19.2, 1.0, 0.14, 5.9]]:
		upper.box("concrete_in", Vector3(def[0], U - 0.22, def[1]), Vector3(def[2], 0.58, def[3]))
	for x: float in [6.26, 21.74]:
		upper.box("concrete_in", Vector3(x, R + 0.1, 5.0), Vector3(0.36, 0.3, 19.6))

	# Entrance canopy: ribs below, a planted upstand along its lip.
	for x: float in [8.6, 12.2, 15.8, 19.4]:
		ground.box("concrete_panel", Vector3(x, U - 0.6, 16.5), Vector3(0.3, 0.32, 2.5))
	ground.box("concrete", Vector3(14, U + 0.25, 17.66), Vector3(15.6, 0.5, 0.18))
	ground.box("dirt", Vector3(14, U + 0.1, 17.3), Vector3(15.2, 0.2, 0.5))
	# The director's office reads as one concrete box thrown out over the parking.
	for x: float in [21.95, 39.05]:
		upper.box("concrete", Vector3(x, (U - 0.7 + R + 1.5) * 0.5, 17.0), Vector3(0.5, R + 2.2 - U, 3.4))
	upper.box("concrete_panel", Vector3(30.5, U - 0.5, 18.45), Vector3(16.6, 0.42, 0.55))
	roof.box("concrete_panel", Vector3(30.5, R + 1.28, 18.45), Vector3(16.6, 0.44, 0.55))
	for x: float in [25.0, 30.5, 36.0]:
		upper.mk.wedge("concrete", Vector3(x, U - 1.15, 15.55), Vector3(0.49, 0.65, 0.7))

	# The atrium's crown: a deep roof slab on blades, and a pylon marking the front door.
	var crown := Plan.ATRIUM_ROOF
	roof.box("concrete", Vector3(14.1, crown + 0.3, 16.1), Vector3(16.6, 0.62, 2.8))
	for x: float in [8.0, 10.4, 12.8, 15.2, 17.6, 20.0]:
		roof.box("concrete_panel", Vector3(x, (R + 1.4 + crown) * 0.5, 16.0), Vector3(0.28, crown - R - 1.4 + 0.02, 2.0))
	roof.box("concrete_panel", Vector3(14.1, R + 1.28, 16.0), Vector3(16.4, 0.26, 2.2))
	ground.solid("concrete", Vector3(5.85, 6.3, 16.7), Vector3(0.7, 12.6, 2.9), "masonry")
	for y: float in [11.3, 11.75, 12.2]:
		roof.box("concrete_dark", Vector3(5.85, y, 18.16), Vector3(0.72, 0.12, 0.03))

	# Rooftop plant, the stair head and the radio mast.
	var deck := R + 0.3
	Parts.plant_unit(roof, -13.0, 8.0, 3.4, 5.0, 1.6, deck)
	Parts.plant_unit(roof, -18.5, 11.0, 2.2, 2.6, 1.2, deck)
	Parts.plant_unit(roof, -7.5, 11.5, 2.0, 2.0, 1.0, deck)
	Parts.duct(roof, Vector3(-13.0, deck + 0.7, 5.4), Vector3(-13.0, deck + 0.7, -3.0), 0.7)
	Parts.duct(roof, Vector3(-27.0, deck + 0.7, -3.0), Vector3(-12.7, deck + 0.7, -3.0), 0.6)
	for x: float in [-27.0, -21.0]:
		roof.mk.cyl("metal_grey", Vector3(x, deck + 0.6, -9.0), 0.35, 1.2, 10)
	Parts.mast(roof, -18.0, -10.0, deck, 7.5)
	roof.box("concrete", Vector3(36.0, deck + 1.1, 1.5), Vector3(5.2, 2.2, 5.0))
	roof.box("concrete_panel", Vector3(36.0, deck + 2.3, 1.5), Vector3(5.6, 0.2, 5.4))
	for x: float in [-17.0, -11.0, -5.0]:
		roof.box("concrete_panel", Vector3(x, deck + 0.16, 4.5), Vector3(2.4, 0.32, 1.4))
		roof.box("glass_dirty", Vector3(x, deck + 0.36, 4.5), Vector3(2.1, 0.06, 1.1))

# ------------------------------------------------------------------ visitor center

func _visitor_center() -> void:
	var root := _building("Eden Visitor Center", Rect2(-13.6, -13, 27.2, 31))
	var ground := Gen.Shell.new()
	var roof := Gen.Shell.new()
	var g := _edges(Plan.VC_ROOMS)
	var gop := _openings(g, Plan.VC_DOORS, Plan.VC_ROOMS, 3.4)
	var top_of := func(room): return Plan.VC_ROOMS[room][5].get("top", U) - 0.005
	_walls(ground, root, g, gop, -0.03, G, top_of, "Doors")
	for id: String in Plan.VC_ROOMS:
		var r: Array = Plan.VC_ROOMS[id]
		var rect := Rect2(r[0], r[1], r[2] - r[0], r[3] - r[1])
		_slab(ground, Finish.of("vc", id).floor, rect, G, 0.12)
		var top: float = r[5].get("top", U)
		_slab(roof, "roof_felt", rect, top + 0.3, 0.3)
	# Parapets and eyebrows over the outside walls.
	for e: Dictionary in g.edges:
		if not (e.low == "" or e.high == ""):
			continue
		var room: String = e.low if e.low != "" else e.high
		var out := -1.0 if e.low == "" else 1.0
		var top: float = Plan.VC_ROOMS[room][5].get("top", U)
		var b := _edge_box(e, e.lo - 0.2, e.hi + 0.2, top - 0.05, top + 0.4, 0.5, out * 0.42)
		roof.box("concrete_panel", b[0], b[1])
		var p := _edge_box(e, e.lo - 0.15, e.hi + 0.15, top + 0.4, top + 1.1, 0.3, out * 0.05)
		roof.solid("concrete", p[0], p[1], "masonry")
	# Clerestory band lighting the exhibition hall above the low wings.
	for z: float in [-10.0, -6.0, -2.0, 2.0, 6.0]:
		for x: float in [-13.83, 6.12]:
			roof.box("glass_dirty", Vector3(x, 5.25, z), Vector3(0.03, 1.1, 2.6))
	# Covered viewing deck toward the river.
	_slab(ground, "wood", Rect2(-13.6, -21.3, 27.2, 8.1), G, 0.12)
	_slab(roof, "concrete", Rect2(-14.4, -20.6, 28.8, 7.4), U, 0.35)
	for x: float in [-12.8, -6.4, 0.0, 6.4, 12.8]:
		_block(ground, "concrete", x, -20.0, 0.5, 0.5, U - 0.35, 0.0)
	_rail(ground, Vector2(-13.5, -21.25), Vector2(13.5, -21.25), G)
	_rail(ground, Vector2(-13.5, -21.25), Vector2(-13.5, -17.0), G)
	_rail(ground, Vector2(13.5, -21.25), Vector2(13.5, -17.0), G)
	# Welcoming entrance: wide canopy on a pair of tapered piers and a timber soffit.
	_slab(ground, "concrete_panel", Rect2(-8, 18.2, 16, 3.3), 0.05, 0.1)
	_slab(roof, "concrete", Rect2(-9, 18.2, 18, 3.4), U, 0.4)
	roof.box("wood", Vector3(0, U - 0.43, 19.9), Vector3(17.6, 0.05, 3.2))
	for x: float in [-8.2, 8.2]:
		_block(ground, "concrete", x, 21.0, 0.9, 0.7, U - 0.4, 0.0)
	# Planter walls framing the approach.
	for x: float in [-11.2, 11.2]:
		_block(ground, "concrete", x, 19.8, 4.0, 1.4, 0.7, 0.0)
		_block(ground, "dirt", x, 19.8, 3.7, 1.1, 0.08, 0.7)
		_prop(root, "palmetto", Vector3(x, 0.77, 19.8), x * 11.0, false)

	_visitor_detail(ground, roof, g, gop)

	var dress := Dress.new(root)
	_fill(ground, root, Plan.VC_FURNITURE, 0, G, dress)
	_wall_items(root, dress, g, gop, Plan.VC_ROOMS, Story.WALLS.vc, G)
	_door_plates(root, g, gop, Plan.VC_ROOMS, G)
	_story(root, dress, "vc", G)
	_stakes(root, dress, "vc", G)
	_rooms(ground, root, g, gop, Plan.VC_ROOMS, "vc", G, func(id): return Plan.VC_ROOMS[id][5].get("top", U))
	Finish.streaks(root, g, gop, func(room): return Plan.VC_ROOMS[room][5].get("top", U) + 1.09, 6.0)
	var canopy: Array = []
	for x: float in [-4.0, 4.0]:
		var live := x < 0.0
		canopy.append(["kit_ind_light_batten_120", Gen.at(Vector3(x, U - 0.455, 19.9)), {"lights": false, "solid": false, "swap": {"light_panel": "light_warm" if live else "pbr_plastic_white@dirty"}}])
		if live:
			Finish.lamp(root, Vector3(x, U - 0.9, 19.9), Color(1.0, 0.80, 0.55), 1.4, 8.0, false, 45.0)
	Finish.kit_piece(root, "FittingsCanopy", canopy, 0.0)
	_mark(root, "eden_vc_entry", Vector3(0, 0.05, 20.5))
	_mark(root, "eden_vc_deck", Vector3(-2, G, -16))
	_sign(root, "EDEN VISITOR CENTER", Transform3D(Basis.IDENTITY, Vector3(0, 3.9, 21.65)), Vector2.ZERO, 0.01)

	_finish(ground, root, "vc_ground", "Ground")
	_finish(roof, root, "vc_roof", "Roof")
	_save(root, "visitor_center")

## Finished architecture over the visitor center: the same precast kit, warmed with timber.
func _visitor_detail(ground: Gen.Shell, roof: Gen.Shell, g: RefCounted, gop: Dictionary) -> void:
	Parts.openings(ground, g, gop, G, 0.5, true)
	for i in g.edges.size():
		var e: Dictionary = g.edges[i]
		if not Parts.is_exterior(e):
			continue
		var room: String = e.low if e.low != "" else e.high
		var top: float = Plan.VC_ROOMS[room][5].get("top", U)
		Parts.coping(roof, e, top + 1.1)
		# Timber sun louvres over the shop and children's windows beside the entrance.
		if e.axis == "x" and e.at > 17.9 and room in ["gift", "kids"]:
			for o: Array in gop[i]:
				if o[2] != "window":
					continue
				var u: float = o[0] + 0.1
				while u < o[1] - 0.05:
					Parts.face(ground, e, "wood", u, u + 0.07, G + 0.92, G + 3.08, Parts.HALF + 0.36, Parts.HALF + 0.54)
					u += 0.34
				Parts.face(ground, e, "wood", o[0], o[1], G + 0.92, G + 3.08, Parts.HALF + 0.43, Parts.HALF + 0.45, "plank")
	for id: String in Plan.VC_ROOMS:
		var r: Array = Plan.VC_ROOMS[id]
		Parts.ceiling(ground, Rect2(r[0], r[1], r[2] - r[0], r[3] - r[1]), r[5].get("top", U), true, Finish.of("vc", id).ceiling)
	# The hall's roof beams run out past its walls over the low wings.
	for z: float in [-12.0, -8.0, -4.0, 0.0, 4.0, 8.0]:
		roof.box("concrete", Vector3(-3.8, 6.56, z), Vector3(21.4, 0.36, 0.34))
	for z: float in [-10.0, -6.0, -2.0, 2.0, 6.0]:
		for x: float in [-13.87, 6.16]:
			for dz: float in [-1.3, 0.0, 1.3]:
				roof.box("metal_black", Vector3(x, 5.25, z + dz), Vector3(0.06, 1.18, 0.07))
			for y: float in [4.68, 5.82]:
				roof.box("metal_black", Vector3(x, y, z), Vector3(0.07, 0.07, 2.66))
	# Deck and entrance canopies: exposed ribs, drop heads on the piers.
	for x: float in [-12.8, -6.4, 0.0, 6.4, 12.8]:
		roof.box("concrete_panel", Vector3(x, U - 0.55, -16.9), Vector3(0.28, 0.42, 7.4))
		ground.box("concrete_panel", Vector3(x, U - 0.88, -20.0), Vector3(0.8, 0.22, 0.8))
	for x: float in [-8.2, 8.2]:
		ground.box("concrete_panel", Vector3(x, U - 0.52, 21.0), Vector3(1.3, 0.22, 1.0))
	roof.box("concrete_panel", Vector3(0, U + 0.1, 21.62), Vector3(18.1, 0.52, 0.14))
	Parts.plant_unit(roof, 10.0, -3.0, 2.4, 3.0, 1.1, U + 0.3)

# ------------------------------------------------------------------ conservatory

## A glazed wall from a to b: brick plinth, steel posts and rails, panes where `glazed`
## says so, and a doorway `gap` metres wide at `gap_t` along it.
func _glass_wall(shell: Gen.Shell, a: Vector2, b: Vector2, height: float, gap := 0.0, gap_t := 0.5, broken := 5) -> void:
	var length := a.distance_to(b)
	var dir := (b - a) / length
	var yaw := Vector3(0, rad_to_deg(-dir.angle()), 0)
	var from := length * gap_t - gap * 0.5
	var to := from + gap
	var spans := [[0.0, length]] if gap <= 0.0 else [[0.0, from], [to, length]]
	for s: Array in spans:
		if s[1] - s[0] < 0.1:
			continue
		var mid: Vector2 = a + dir * (s[0] + s[1]) * 0.5
		var run: float = s[1] - s[0]
		shell.solid("brick", Vector3(mid.x, 0.45, mid.y), Vector3(run, 0.9, 0.36), "masonry", yaw)
		shell.box("concrete_panel", Vector3(mid.x, 0.93, mid.y), Vector3(run + 0.02, 0.07, 0.44), yaw)
		var bays := maxi(1, roundi(run / 1.5))
		for k in bays + 1:
			var p: Vector2 = a + dir * (s[0] + run * k / bays)
			shell.solid("rust", Vector3(p.x, height * 0.5 + 0.45, p.y), Vector3(0.09, height - 0.9, 0.09), "metal", yaw)
		for end: float in [s[0], s[1]]:
			var p: Vector2 = a + dir * end
			Parts.pier(shell, p.x, p.y)
		for k in bays:
			var from_p: Vector2 = a + dir * (s[0] + run * k / bays)
			var to_p: Vector2 = a + dir * (s[0] + run * (k + 1) / bays)
			# Round-headed lights under the eave, as the old conservatory builders cut them.
			Parts.arch(shell, "rust", Vector3(from_p.x, height - 0.55, from_p.y), Vector3(to_p.x, height - 0.55, to_p.y), 0.42)
			var half: Vector2 = (from_p + to_p) * 0.5
			shell.box("rust", Vector3(half.x, 0.97 + (height - 1.65) * 0.5, half.y), Vector3(0.035, height - 1.65, 0.035), yaw)
		var m: Vector2 = a + dir * (s[0] + s[1]) * 0.5
		for y: float in [1.75, height - 0.57]:
			shell.box("rust", Vector3(m.x, y, m.y), Vector3(run, 0.045, 0.045), yaw)
		for k in bays:
			var p: Vector2 = a + dir * (s[0] + run * (k + 0.5) / bays)
			# Missing panes are open: shots and sight pass through.
			if (k * 7 + int(a.x * 3.0 + a.y)) % broken == 0:
				continue
			var size := Vector3(run / bays - 0.12, height - 1.1, 0.02)
			shell.box("glass_dirty", Vector3(p.x, 1.0 + (height - 1.1) * 0.5, p.y), size, yaw)
			shell.collide("sheet", Vector3(p.x, 1.0 + (height - 1.1) * 0.5, p.y), size, yaw)
	var c := (a + b) * 0.5
	shell.box("rust", Vector3(c.x, height, c.y), Vector3(length, 0.14, 0.14), yaw)
	if gap > 0.0:
		var g := a + dir * length * gap_t
		shell.box("rust", Vector3(g.x, 2.5, g.y), Vector3(gap, 0.1, 0.1), yaw)
		var left := a + dir * from
		var right := a + dir * to
		for rise: float in [0.55, 0.75]:
			Parts.arch(shell, "rust", Vector3(left.x, 2.5, left.y), Vector3(right.x, 2.5, right.y), minf(rise, height - 2.45), 0.035, 10)

func _rafter(shell: Gen.Shell, a: Vector3, b: Vector3, radius := 0.05) -> void:
	shell.mk.tube("rust", a, b, radius, radius, 5)

## A raised bed with a brick edge, soil and planting.
func _bed(shell: Gen.Shell, root: Node3D, x: float, z: float, sx: float, sz: float, plant: String, spacing := 1.3) -> void:
	_block(shell, "brick", x, z, sx, sz, 0.55, 0.0)
	_block(shell, "dirt", x, z, sx - 0.3, sz - 0.3, 0.06, 0.55)
	var nx := maxi(1, int((sx - 0.4) / spacing))
	var nz := maxi(1, int((sz - 0.4) / spacing))
	for i in nx:
		for j in nz:
			var p := Vector3(x - sx * 0.5 + sx * (i + 0.5) / nx, 0.6, z - sz * 0.5 + sz * (j + 0.5) / nz)
			_prop(root, plant, p + Vector3(sin(i * 7.0 + j) * 0.2, 0, cos(j * 5.0 + i) * 0.2), i * 71.0 + j * 33.0, false)

func _greenhouse() -> void:
	var root := _building("Eden Conservatory", Rect2(-15, -15, 30, 30))
	root.ruin = true
	var s := Gen.Shell.new()
	var roof := Gen.Shell.new()
	# Paving, slightly uneven in tone between the public and working rooms.
	for r: Rect2 in [Rect2(-3.3, -15, 6.6, 7), Rect2(-8, -8, 16, 16), Rect2(8, -8, 7, 16), Rect2(-15, -8, 7, 16)]:
		_slab(s, "brick_pale", r, 0.05, 0.1)
	_slab(s, "concrete_dark", Rect2(-5, 8, 10, 7), 0.05, 0.1)
	_slab(s, "concrete_dark", Rect2(5, 8, 10, 7), 0.05, 0.1)
	# Palm house: an octagon, open to the four wings, one diagonal pane wall breached.
	var c := 8.0 * tan(PI / 8.0)
	var points := [Vector2(-c, -8), Vector2(c, -8), Vector2(8, -c), Vector2(8, c), Vector2(c, 8), Vector2(-c, 8), Vector2(-8, c), Vector2(-8, -c)]
	for i in 8:
		var a: Vector2 = points[i]
		var b: Vector2 = points[(i + 1) % 8]
		if i % 2 == 0:
			# Cardinal faces: a doorway into the neighbouring house, glazed above.
			_glass_wall(s, a, b, 5.5, 3.2)
			var mid := (a + b) * 0.5
			var side := (b - a).normalized()
			for k: float in [-1.6, 1.6]:
				var p := mid + side * k
				_block(s, "rust", p.x, p.y, 0.22, 0.22, 5.5, 0.0, "metal")
		else:
			_glass_wall(s, a, b, 5.5, 2.6 if i == 7 else 0.0, 0.5, 4)
		# Ring beam and dome ribs up to the lantern.
		_rafter(roof, Vector3(a.x, 5.5, a.y), Vector3(b.x, 5.5, b.y), 0.09)
		_rafter(roof, Vector3(a.x, 5.5, a.y), Vector3(a.x * 0.62, 8.0, a.y * 0.62), 0.08)
		_rafter(roof, Vector3(a.x * 0.62, 8.0, a.y * 0.62), Vector3(a.x * 0.2, 9.4, a.y * 0.2), 0.07)
		_rafter(roof, Vector3(a.x * 0.62, 8.0, a.y * 0.62), Vector3(b.x * 0.62, 8.0, b.y * 0.62))
		_rafter(roof, Vector3(a.x * 0.2, 9.4, a.y * 0.2), Vector3(b.x * 0.2, 9.4, b.y * 0.2))
		_rafter(roof, Vector3(a.x * 0.2, 9.4, a.y * 0.2), Vector3(0, 10.2, 0))
		# Surviving dome panes; the south side has fallen in.
		if i in [0, 1, 2, 7]:
			roof.mk.quad("glass_dirty", Vector3(a.x, 5.52, a.y), Vector3(b.x, 5.52, b.y), Vector3(b.x * 0.62, 8.02, b.y * 0.62), Vector3(a.x * 0.62, 8.02, a.y * 0.62), Vector3(a.x + b.x, 3, a.y + b.y).normalized())
	# Entry house, gabled.
	_glass_wall(s, Vector2(-3.3, -15), Vector2(3.3, -15), 3.2, 2.4)
	_glass_wall(s, Vector2(-3.3, -15), Vector2(-3.3, -8), 3.2)
	_glass_wall(s, Vector2(3.3, -15), Vector2(3.3, -8), 3.2)
	for z: float in [-15.0, -12.7, -10.3, -8.0]:
		_rafter(roof, Vector3(-3.3, 3.2, z), Vector3(0, 4.6, z))
		_rafter(roof, Vector3(3.3, 3.2, z), Vector3(0, 4.6, z))
	_rafter(roof, Vector3(0, 4.6, -15), Vector3(0, 4.6, -8), 0.07)
	# Fern house (east) and water house (west).
	for sx: float in [1.0, -1.0]:
		_glass_wall(s, Vector2(8 * sx, -8), Vector2(15 * sx, -8), 3.2)
		_glass_wall(s, Vector2(15 * sx, -8), Vector2(15 * sx, 8), 3.2, 0.0 if sx > 0 else 2.2, 0.72, 4)
		_glass_wall(s, Vector2(8 * sx, 8), Vector2(15 * sx, 8), 3.2, 1.8 if sx > 0 else 2.6, 0.5)
		_glass_wall(s, Vector2(8 * sx, -8), Vector2(8 * sx, -c), 3.2)
		_glass_wall(s, Vector2(8 * sx, c), Vector2(8 * sx, 8), 3.2)
		for k in 9:
			var z := -8.0 + k * 2.0
			# The west roof has partly collapsed.
			if sx < 0.0 and k in [5, 6]:
				_rafter(roof, Vector3(-15, 3.2, z), Vector3(-11.8, 0.9, z + 0.6))
				continue
			_rafter(roof, Vector3(8 * sx, 3.2, z), Vector3(11.5 * sx, 4.8, z))
			_rafter(roof, Vector3(15 * sx, 3.2, z), Vector3(11.5 * sx, 4.8, z))
		_rafter(roof, Vector3(11.5 * sx, 4.8, -8), Vector3(11.5 * sx, 4.8, 8), 0.07)
	# Propagation house and the gardener's brick store.
	_glass_wall(s, Vector2(-5, 8), Vector2(-5, 15), 3.0)
	_glass_wall(s, Vector2(-5, 15), Vector2(5, 15), 3.0)
	_glass_wall(s, Vector2(-5, 8), Vector2(-c, 8), 3.0)
	_glass_wall(s, Vector2(c, 8), Vector2(5, 8), 3.0)
	for z: float in [8.0, 10.3, 12.6, 15.0]:
		_rafter(roof, Vector3(-5, 3.0, z), Vector3(5, 3.6, z))
	# Brick walls of the store: [from, to] runs leaving doorways.
	for w: Array in [
			[Vector2(5, 8), Vector2(5, 10.2)], [Vector2(5, 11.75), Vector2(5, 15)],   # to propagation
			[Vector2(5, 15), Vector2(15, 15)], [Vector2(5, 8), Vector2(8, 8)],
			[Vector2(15, 8), Vector2(15, 10.6)], [Vector2(15, 12.15), Vector2(15, 15)]]:  # maintenance exit
		var mid: Vector2 = (w[0] + w[1]) * 0.5
		var size: Vector2 = (w[1] - w[0]).abs()
		_block(s, "brick", mid.x, mid.y, maxf(size.x, 0.36), maxf(size.y, 0.36), 3.0, 0.0)
	for def: Array in [[5.0, 10.975], [15.0, 11.375]]:
		_block(s, "brick", def[0], def[1], 0.36, 1.55, 0.85, 2.15)
	_slab(roof, "roof_felt", Rect2(4.8, 7.9, 10.4, 7.3), 3.25, 0.25)
	for def: Array in [[Vector3(5, 0.05, 11.75), 90.0], [Vector3(15, 0.05, 10.6), -90.0]]:
		Gen.piece(Gen.group(root, "Doors"), "map_door", "Door", Gen.at(def[0], def[1]), {"width": 1.55, "height": 2.1, "material": "metal", "open": true})

	# The visitor route: round the great palm bed, then out through each house.
	var ring := 3.2
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		var b := TAU * (i + 1.5) / 8.0
		var pa := Vector2(cos(a), sin(a)) * ring
		var pb := Vector2(cos(b), sin(b)) * ring
		var mid := (pa + pb) * 0.5
		s.solid("brick", Vector3(mid.x, 0.3, mid.y), Vector3(pa.distance_to(pb) + 0.2, 0.6 + i * 0.002, 0.35), "masonry", Vector3(0, rad_to_deg(-(pb - pa).angle()), 0))
	_block(s, "dirt", 0, 0, 4.4, 4.4, 0.45, 0.0, "dirt")
	_prop(root, "tree_palm", Vector3(0.3, 0.4, -0.4), 20, false)
	for k in 7:
		_prop(root, "palmetto", Vector3(cos(k * 0.9) * 1.9, 0.45, sin(k * 0.9) * 1.9), k * 51.0, false)
	# Outer beds in the palm house corners.
	for def: Array in [[5.4, -5.4], [5.4, 5.4], [-5.4, 5.4]]:
		_bed(s, root, def[0], def[1], 2.0, 2.0, "sawgrass_clump", 0.8)
	# Fern and orchid house: stepped benches along the glass and two island beds.
	_bed(s, root, 11.4, -3.6, 2.4, 4.4, "palmetto", 1.2)
	_bed(s, root, 11.4, 3.2, 2.4, 4.0, "sawgrass_clump", 0.8)
	# Water house: the pool, its rim, cattails and the fallen footbridge deck.
	for def: Array in [[-11.5, -4.6, 4.2, 0.3], [-11.5, 1.8, 4.2, 0.3], [-13.45, -1.4, 0.3, 6.1], [-9.55, -1.4, 0.3, 6.1]]:
		_block(s, "concrete", def[0], def[1], def[2], def[3], 0.45, 0.0)
	s.box("water", Vector3(-11.5, 0.24, -1.4), Vector3(3.6, 0.02, 6.1))
	for k in 5:
		_prop(root, "cattail_reeds", Vector3(-12.6 + (k % 2) * 1.9, 0.1, -3.6 + k * 1.1), k * 47.0, false)
		_prop(root, "lilypad_patch", Vector3(-11.2 + sin(k * 2.0), 0.27, -3.4 + k * 1.0), k * 77.0, false)
	_bed(s, root, -11.5, 5.6, 4.0, 2.0, "palmetto", 1.3)
	# Viewing deck over the pool, a flight at each end: the garden's high ground.
	_slab(s, "wood", Rect2(-14.85, -7.8, 6.7, 1.9), 0.9, 0.18)
	for x: float in [-13.4, -9.6]:
		for z: float in [-7.4, -6.1]:
			_block(s, "rust", x, z, 0.12, 0.12, 0.72, 0.0, "metal")
	for x: float in [-14.3, -8.75]:
		_stair(s, x, 1.1, -4.3, 0.05, -5.9, 0.9)
	_rail(s, Vector2(-13.7, -5.95), Vector2(-9.35, -5.95), 0.9, "rust")
	# Collapsed roof section lying across the west aisle.
	s.solid("rust", Vector3(-13.6, 0.7, 4.0), Vector3(2.6, 0.16, 0.16), "metal", Vector3(0, 20, 24))
	s.solid("wood_dark", Vector3(-13.7, 0.5, 6.9), Vector3(2.0, 0.5, 0.5), "plank", Vector3(0, -35, 0))
	# Staging, benches, shelving, the entry display and plaques.
	var dress := Dress.new(root)
	_fill(s, root, Plan.GH_FURNITURE, 0, 0.05, dress)
	dress.pots(Story.POTS, 0.05)
	_story(root, dress, "gh", 0.05)
	_stakes(root, dress, "gh", 0.05)
	for p: Array in Story.PLAQUES:
		var facing := Basis(Vector3.UP, deg_to_rad(p[3]))
		var tilt := facing * Basis(Vector3.RIGHT, deg_to_rad(-62.0))
		_sign(root, p[0], Transform3D(tilt, Vector3(p[1], 0.93, p[2]) + tilt * Vector3(0, 0, 0.02)), Vector2.ZERO, 0.00075, 20.0)
		(root.get_node("Signs").get_child(-1) as Label3D).modulate = Color(0.08, 0.07, 0.04)
	for def: Array in [[4.6, 0.0, -90.0], [-4.6, -1.5, 90.0], [-3.0, -5.3, 0.0], [13.7, 6.9, 180.0]]:
		_prop(root, "bench", Vector3(def[0], 0.05, def[1]), def[2])
	# Growth outside the beds, kept off the walking line.
	for def: Array in [["palmetto", -6.2, -6.0], ["palmetto", 6.6, 6.8], ["grass_tuft", -2.0, 6.8], ["grass_tuft", 9.0, 7.0],
			["grass_tuft", -14.0, -7.0], ["palmetto", -12.5, 11.5], ["sawgrass_clump", -9.0, 12.8], ["grass_tuft", -7.0, 10.4], ["grass_tuft", 13.8, -7.2]]:
		_prop(root, def[0], Vector3(def[1], 0.0, def[2]), def[1] * 23.0, false)

	_conservatory_detail(s, roof, points)

	var holder := Gen.group(root, "Rooms")
	for def: Array in [["entry", 0.0, -11.5, 6.6, 7.0], ["palms", 0.0, 0.0, 16.0, 16.0], ["ferns", 11.5, 0.0, 7.0, 16.0],
			["waters", -11.5, 0.0, 7.0, 16.0], ["propagation", 0.0, 11.5, 10.0, 7.0], ["store", 10.0, 11.5, 10.0, 7.0]]:
		Gen.piece(holder, "map_room", String(def[0]).to_pascal_case(), Gen.at(Vector3(def[1], 0.05, def[2])), {"size": Vector2(def[3], def[4]), "recipe": "hall", "thermal": def[0] == "store", "mood": "" if def[0] == "store" else "swamp"})
	for def: Array in [["entry", 0.0, -11.5], ["palms", 0.0, -5.6], ["palms_south", 0.0, 5.6], ["ferns", 9.3, 0.0],
			["waters", -8.8, -1.0], ["propagation", 2.5, 12.0], ["store", 12.0, 12.0], ["breach_yard", -9.0, 10.0], ["deck", -11.5, -6.9]]:
		_mark(root, "eden_gh_" + def[0], Vector3(def[1], 0.9 if def[0] == "deck" else 0.05, def[2]))
	Finish.kit_piece(root, "Fittings", [["kit_ind_light_batten_120", Gen.at(Vector3(10, 2.99, 11.5)), {"lights": false, "solid": false, "swap": {"light_panel": "light_warm"}}]], 0.05)
	Finish.lamp(root, Vector3(10, 2.6, 11.5), Color(1.0, 0.80, 0.55), 0.8, 6.5, true)
	_sign(root, "BOTANICAL GARDENS", Transform3D(Basis(Vector3.UP, PI), Vector3(0, 3.48, -15.52)), Vector2(2.9, 0.46), 0.0031)

	var glasshouse := Finish.RENAME.merged(Finish.GLASSHOUSE, true)
	_finish(s, root, "gh_ground", "Ground", glasshouse)
	_finish(roof, root, "gh_roof", "Roof", glasshouse)
	_save(root, "conservatory")

## The old ironwork: dome purlins and lantern, ridge cresting, gables, columns, portal.
func _conservatory_detail(s: Gen.Shell, roof: Gen.Shell, points: Array) -> void:
	for i in 8:
		var a: Vector2 = points[i]
		var b: Vector2 = points[(i + 1) % 8]
		var m := (a + b) * 0.5
		# A lighter rib on each face's centre line, and purlins between the rings.
		_rafter(roof, Vector3(m.x, 5.5, m.y), Vector3(m.x * 0.62, 8.0, m.y * 0.62), 0.035)
		_rafter(roof, Vector3(m.x * 0.62, 8.0, m.y * 0.62), Vector3(m.x * 0.2, 9.4, m.y * 0.2), 0.035)
		for def: Array in [[0.87, 6.35], [0.745, 7.17], [0.41, 8.7]]:
			var k: float = def[0]
			_rafter(roof, Vector3(a.x * k, def[1], a.y * k), Vector3(b.x * k, def[1], b.y * k), 0.028)
		# Lantern: a drum of small lights under its own cap.
		var la := Vector3(a.x * 0.16, 9.7, a.y * 0.16)
		var lb := Vector3(b.x * 0.16, 9.7, b.y * 0.16)
		var up := Vector3.UP * 0.9
		_rafter(roof, la, la + up, 0.04)
		_rafter(roof, la, lb, 0.04)
		_rafter(roof, la + up, lb + up, 0.05)
		Parts.arch(roof, "rust", la + up * 0.62, lb + up * 0.62, 0.2, 0.018, 5)
		roof.mk.poly("rust", [la + up, lb + up, Vector3(0, 11.45, 0)], Vector3(a.x + b.x, 4, a.y + b.y).normalized())
		Parts.finial(roof, la + up, 0.45)
		# Gutter at the eave.
		_rafter(roof, Vector3(a.x * 1.03, 5.42, a.y * 1.03), Vector3(b.x * 1.03, 5.42, b.y * 1.03), 0.07)
	Parts.finial(roof, Vector3(0, 11.4, 0), 1.1)
	# Entry gable: glazing bars, cresting and the cast-iron portal.
	for z: float in [-15.0, -8.0]:
		for x: float in [-2.2, -1.1, 0.0, 1.1, 2.2]:
			_rafter(roof, Vector3(x, 3.2, z), Vector3(x, 4.6 - absf(x) * 1.4 / 3.3, z), 0.025)
	Parts.cresting(roof, Vector3(0, 4.66, -15), Vector3(0, 4.66, -8.2))
	for x: float in [-1.55, 1.55]:
		Parts.iron_column(s, x, -15.45, 3.15, Vector3.RIGHT)
		Parts.finial(roof, Vector3(x, 3.15, -15.45), 0.55)
	Parts.arch(roof, "rust", Vector3(-1.55, 3.25, -15.45), Vector3(1.55, 3.25, -15.45), 0.85, 0.05, 12)
	# Corroded entry gates, thrown back against the glass.
	for x: float in [-1.5, 1.5]:
		for k in 6:
			s.box("rust", Vector3(x + signf(x) * k * 0.2, 1.2, -15.24), Vector3(0.035, 2.3, 0.035))
		for y: float in [0.12, 1.2, 2.34]:
			s.box("rust", Vector3(x + signf(x) * 0.5, y, -15.24), Vector3(1.06, 0.07, 0.05))
	# Side houses: cresting, iron columns under the ridge, tie rods, gables.
	for sx: float in [1.0, -1.0]:
		var ridge := 11.5 * sx
		Parts.cresting(roof, Vector3(ridge, 4.86, -8), Vector3(ridge, 4.86, 8 if sx > 0 else 1.6))
		for x: float in [8 * sx, 15 * sx]:
			_rafter(roof, Vector3(x + signf(x - ridge) * 0.14, 3.14, -8), Vector3(x + signf(x - ridge) * 0.14, 3.14, 8), 0.07)
		# Purlins on both slopes.
		for t: float in [0.34, 0.67]:
			for x: float in [8 * sx, 15 * sx]:
				var px := lerpf(x, ridge, t)
				_rafter(roof, Vector3(px, 3.2 + 1.6 * t, -8), Vector3(px, 3.2 + 1.6 * t, 8 if sx > 0 else 1.6), 0.025)
		for z: float in [-4.0, 0.0, 4.0]:
			_rafter(roof, Vector3(8 * sx, 3.2, z), Vector3(15 * sx, 3.2, z), 0.022)
		for z: float in [-8.0, 8.0]:
			for k in range(1, 6):
				var x := lerpf(8 * sx, 15 * sx, k / 6.0)
				_rafter(roof, Vector3(x, 3.2, z), Vector3(x, 3.2 + 1.6 * (1.0 - absf(x - ridge) / 3.5), z), 0.025)
	# Columns stand in the planting, clear of the aisles.
	for z: float in [-3.6, 3.2]:
		Parts.iron_column(s, 11.5, z, 4.8, Vector3.BACK)
	Parts.iron_column(s, -11.5, 5.6, 4.8, Vector3.BACK)
	# Propagation roof glazing bars.
	for k in range(1, 10):
		var x := -5.0 + k
		_rafter(roof, Vector3(x, 3.0 + 0.06 * k, 8), Vector3(x, 3.0 + 0.06 * k, 15), 0.022)
	# Gardener's store: brick buttresses, stone lintels and a coped parapet.
	for x: float in [8.0, 11.5]:
		s.solid("brick", Vector3(x, 1.25, 15.3), Vector3(0.45, 2.5, 0.28), "masonry")
		s.box("concrete_panel", Vector3(x, 2.55, 15.3), Vector3(0.55, 0.1, 0.36))
	for def: Array in [[5.0, 10.975], [15.0, 11.375]]:
		s.box("concrete_panel", Vector3(def[0], 2.22, def[1]), Vector3(0.4, 0.2, 1.9))
	for def: Array in [[10.0, 15.0, 10.5, 0.46], [15.0, 11.5, 0.46, 7.2]]:
		roof.box("concrete_panel", Vector3(def[0], 3.55, def[1]), Vector3(def[2], 0.1, def[3]))
		roof.box("brick", Vector3(def[0], 3.35, def[1]), Vector3(def[2] - 0.1, 0.32, def[3] - 0.1))

# ------------------------------------------------------------------ grounds

## A flat painted or paved quad, `y` above the terrain.
func _flat(shell: Gen.Shell, mat: String, r: Rect2, y: float) -> void:
	shell.mk.quad(mat, Vector3(r.position.x, y, r.position.y), Vector3(r.end.x, y, r.position.y), Vector3(r.end.x, y, r.end.y), Vector3(r.position.x, y, r.end.y), Vector3.UP)

func _strip(shell: Gen.Shell, mat: String, a: Vector2, b: Vector2, width: float, y: float) -> void:
	var side := (b - a).normalized().orthogonal() * width * 0.5
	var p := func(v: Vector2) -> Vector3: return Vector3(v.x, y, v.y)
	shell.mk.quad(mat, p.call(a - side), p.call(b - side), p.call(b + side), p.call(a + side), Vector3.UP)

## A landscaped island: curb, soil, and planting; `wall` raises it to cover height.
func _island(shell: Gen.Shell, root: Node3D, r: Rect2, wall: bool) -> void:
	var c := r.get_center()
	var h := 0.75 if wall else 0.14
	_block(shell, "concrete", c.x, c.y, r.size.x, r.size.y, h, 0.0)
	_block(shell, "dirt", c.x, c.y, r.size.x - 0.3, r.size.y - 0.3, 0.04, h)
	var n := int(r.size.x / 3.0)
	for i in n:
		var x := r.position.x + r.size.x * (i + 0.5) / n
		_prop(root, "tree_palm" if i == n / 2 else "palmetto", Vector3(x, h, c.y), x * 31.0, i == n / 2)

func _grounds() -> void:
	var root := Node3D.new()
	root.name = "Grounds"
	var paving := Gen.Shell.new()
	var built := Gen.Shell.new()
	# Parking and the access road to the highway.
	_flat(paving, "asphalt", Rect2(-171.6, 130, 77.6, 21), 0.022)
	_flat(paving, "asphalt", Rect2(-171.6, 151, 126.6, 13), 0.022)
	_strip(paving, "asphalt", Plan.ROAD_FROM + Vector2(-4.6, 0.0), Plan.ROAD_FROM + Vector2(1.2, -1.2), 13.0, 0.025)
	_strip(paving, "asphalt", Plan.ROAD_FROM, Plan.ROAD_TO, Plan.ROAD_WIDTH, 0.028)
	_strip(paving, "road_line", Vector2(-160, 157.5), Plan.ROAD_FROM, 0.14, 0.034)
	_strip(paving, "road_line", Plan.ROAD_FROM, Plan.ROAD_TO, 0.14, 0.035)
	# Stalls: two ranks, the accessible ones by the entrance.
	for rank: Array in [[130.4, 135.4], [145.6, 150.6]]:
		var x := -169.0
		while x <= -97.0:
			_flat(paving, "paint_white", Rect2(x, rank[0], 0.12, rank[1] - rank[0]), 0.031)
			x += 3.0
	for x: float in [-133.0, -130.0, -127.0]:
		_flat(paving, "metal_blue", Rect2(x + 0.25, 130.5, 2.5, 4.8), 0.027)
	# Crossings to the headquarters doors and to the visitor center walk.
	for def: Array in [[-131.0, 135.6], [-99.5, 140.0]]:
		for k in 8:
			_flat(paving, "paint_white", Rect2(def[0], def[1] + k * 1.25, 4.0, 0.55), 0.033)
	# Forecourt paving between the entrance canopy and the cars.
	_flat(paving, "sidewalk", Rect2(-137, 126.2, 17, 3.8), 0.03)
	for k in range(1, 9):
		_flat(paving, "concrete_dark", Rect2(-137.0 + k * 1.9, 126.2, 0.03, 3.8), 0.0325)
	for k in range(1, 26):
		_flat(paving, "concrete_dark", Rect2(-100, 80.7 + k * 1.9, 4, 0.03), 0.0345)
	# Campus walk from the river to the parking, between the two buildings.
	_flat(paving, "sidewalk", Rect2(-100, 80.7, 4, 49.3), 0.032)
	_strip(paving, "sidewalk", Vector2(-98, 80.9), Vector2(-104.4, 76.6), 4.0, 0.036)
	# Link from the walk to the visitor center's west doors and to the observation ward.
	_flat(paving, "sidewalk", Rect2(-96, 122.6, 3.3, 4.0), 0.034)
	_flat(paving, "sidewalk", Rect2(-103.5, 100.0, 3.5, 4.0), 0.034)
	# Path to the conservatory.
	_flat(paving, "brick_pale", Rect2(-190.5, 140, 3, 13), 0.03)
	_flat(paving, "brick_pale", Rect2(-187.5, 140, 15.9, 3), 0.03)
	# Service yard behind the headquarters.
	_flat(paving, "concrete_dark", Rect2(-183, 97, 8.2, 29), 0.026)
	# Drainage channel along the head of the parking.
	for r: Rect2 in [Rect2(-171.6, 129.3, 34.6, 0.5), Rect2(-120, 129.3, 20, 0.5)]:
		_flat(paving, "metal_black", r, 0.029)
	paving.finish(root, ROOT + "meshes/grounds_paving.res", "Paving", false, Finish.RENAME)

	# Covered walk: a concrete roof on paired columns.
	_slab(built, "concrete", Rect2(-100.6, 96, 5.2, 32), 3.45, 0.28)
	for k in 7:
		var z := 97.0 + k * 5.0
		for x: float in [-100.3, -95.7]:
			_block(built, "concrete", x, z, 0.35, 0.35, 3.17, 0.0)
	for k in 7:
		var z := 97.0 + k * 5.0
		built.box("concrete_panel", Vector3(-98, 3.0, z), Vector3(4.9, 0.34, 0.3))
		for x: float in [-100.3, -95.7]:
			built.box("concrete_panel", Vector3(x, 2.78, z), Vector3(0.62, 0.14, 0.62))
	for x: float in [-100.55, -95.45]:
		built.box("concrete", Vector3(x, 3.55, 112), Vector3(0.14, 0.22, 32))
	# River boardwalk: a viewing dock over the bank.
	built.solid("wood", Vector3(-105.0, -0.05, 68.5), Vector3(5.0, 0.18, 7.0), "floor_wood")
	built.solid("wood", Vector3(-104.5, -0.054, 74.85), Vector3(3.8, 0.18, 5.9), "floor_wood")
	_rail(built, Vector2(-107.4, 65.1), Vector2(-102.6, 65.1), 0.04, "wood_dark")
	_rail(built, Vector2(-107.4, 65.1), Vector2(-107.4, 71.9), 0.04, "wood_dark")
	_rail(built, Vector2(-102.6, 65.1), Vector2(-102.6, 71.9), 0.04, "wood_dark")
	for x: float in [-107.2, -102.8]:
		for z: float in [65.4, 68.5, 71.4]:
			built.box("wood_dark", Vector3(x, -1.2, z), Vector3(0.24, 2.2, 0.24))
	# Curbs on the parking's open edges and landscaped islands inside it.
	for r: Rect2 in [Rect2(-171.9, 130, 0.3, 10), Rect2(-171.9, 143, 0.3, 21), Rect2(-171.6, 164, 126.6, 0.3), Rect2(-94, 130, 0.3, 9), Rect2(-94, 149, 0.3, 2)]:
		_block(built, "concrete", r.get_center().x, r.get_center().y, r.size.x, r.size.y, 0.14, 0.0)
	_island(built, root, Rect2(-166, 139.4, 12, 2.2), false)
	_island(built, root, Rect2(-146, 139.4, 9, 2.2), true)
	_island(built, root, Rect2(-122, 139.4, 12, 2.2), true)
	_island(built, root, Rect2(-108, 143.0, 6, 2.2), false)
	# Entrance monument: a leaning concrete slab on a plinth, read from the road.
	var face := Basis(Vector3.UP, deg_to_rad(45.0))
	var at := Vector3(-29.0, 0, 133.5)
	built.solid("concrete_dark", at + Vector3(0, 0.2, 0), Vector3(7.0, 0.4, 1.4), "masonry", Vector3(0, 45, 0))
	built.solid("concrete", at + Vector3(0, 1.45, 0), Vector3(6.0, 2.1, 0.55), "masonry", Vector3(0, 45, 0))
	built.solid("concrete", at + face * Vector3(-3.3, 1.8, 0), Vector3(0.45, 3.6, 0.9), "masonry", Vector3(0, 45, 0))
	for side: float in [1.0, -1.0]:
		var basis := face if side > 0 else face * Basis(Vector3.UP, PI)
		_sign(root, "PROJECT EDEN", Transform3D(basis, at + basis * Vector3(0, 1.75, 0.29)), Vector2.ZERO, 0.011)
		_sign(root, "HEADQUARTERS AND VISITOR CENTER", Transform3D(basis, at + basis * Vector3(0, 1.05, 0.29)), Vector2.ZERO, 0.0042)
	# Directory board where drivers get out.
	_block(built, "metal_black", -102.6, 131.4, 0.12, 0.12, 2.2, 0.0, "metal")
	_block(built, "metal_black", -101.0, 131.4, 0.12, 0.12, 2.2, 0.0, "metal")
	_sign(root, "HEADQUARTERS   <\nVISITOR CENTER   >\nCONSERVATORY   <<", Transform3D(Basis.IDENTITY, Vector3(-101.8, 1.65, 131.52)), Vector2(2.0, 1.0), 0.0032)
	for def: Array in [[-134.2, 129.0, true], [-123.8, 129.0, false], [-116.0, 129.0, true], [-100.4, 84.0, true], [-100.4, 90.0, false], [-95.6, 87.0, true]]:
		Finish.bollard(built, root, Vector2(def[0], def[1]), def[2])
	_finish(built, root, "grounds_built", "Built")

	# Vehicles: staff parking half emptied, then the evacuation staged over it.
	for def: Array in [["car_white", -164.5, 133.0, 0], ["car_green", -155.5, 133.2, 4], ["hatchback", -149.5, 132.8, -3], ["car_rust", -116.5, 133.0, 2],
			["pickup_truck", -107.5, 133.1, 178], ["car_red", -161.5, 148.2, 183], ["car_white", -143.0, 147.9, 176], ["hatchback", -113.0, 148.0, 6],
			["delivery_van", -153.0, 144.5, 24], ["pickup_truck", -127.0, 154.5, 96], ["car_green", -99.0, 155.0, 61], ["car_burnt", -66.0, 160.0, 108],
			["ambulance", -100.5, 135.6, 8], ["bus", -80.0, 156.0, 90], ["car_rust", -178.5, 100.0, 12]]:
		_prop(root, def[0], Vector3(def[1], 0.03, def[2]), def[3])
	# The road barrier staged when authorities closed the site.
	for def: Array in [["jersey", -52.0, 154.2, 80], ["jersey", -52.6, 160.8, 100], ["jersey", -47.0, 157.6, 40], ["sandbags", -55.0, 162.5, 90],
			["tent_mil", -104.0, 160.8, 90], ["jersey", -119.2, 128.9, 8], ["sandbags", -132.4, 128.8, -6]]:
		_prop(root, def[0], Vector3(def[1], 0.02, def[2]), def[3])
	# Benches, lighting, service equipment.
	for def: Array in [[-99.2, 108.0, 90], [-96.8, 119.0, -90], [-105.9, 75.0, 90]]:
		_prop(root, "bench", Vector3(def[0], 0.04, def[1]), def[2])
	for p: Array in Story.PLANTS.grounds:
		_plant(root, p[0], Vector3(p[1], p[2], p[3]), p[4])
	for def: Array in [[-168.0, 150.9, 180], [-140.0, 150.9, 180], [-112.0, 150.9, 180], [-84.0, 150.2, 180], [-56.0, 150.2, 180]]:
		_prop(root, "streetlight", Vector3(def[0], 0.0, def[1]), def[2])
	for def: Array in [["generator", -181.0, 101.0, 90], ["fuel_tank", -181.2, 106.0, 0], ["water_tank", -181.4, 127.0, 0], ["dumpster", -181.2, 119.5, 90],
			["utility_trailer", -180.4, 111.0, 6], ["pallet_stack", -181.5, 114.0, 20], ["barrel", -176.2, 98.4, 0], ["barrel", -176.9, 99.1, 0],
			["flag_pole", -138.8, 128.2, 0], ["notice_board", -95.4, 143.0, -90]]:
		_prop(root, def[0], Vector3(def[1], 0.0, def[2]), def[3])
	for v: Array in Stakes.VEHICLES:
		var box: AABB = Props.entry(v[0]).mesh.get_aabb()
		var xf := Gen.at(Vector3(v[1], 0.03, v[2]), v[3])
		var c := box.get_center()
		_search(root, xf * Transform3D(Basis.IDENTITY, Vector3(c.x, box.position.y, c.z)), box.size + Vector3(0.12, 0.05, 0.12), v[4], v[5], false)
	_spawns(root, "grounds", 0.0)
	Gen.piece(root, "map_poi", "EdenPoi", Gen.at(Vector3(-125, 0, 145)), {"title": "Project Eden"})
	Gen.piece(root, "map_path", "EdenRoad", Transform3D.IDENTITY, {"points": PackedVector2Array([Vector2(-165, 157.5), Plan.ROAD_FROM, Plan.ROAD_TO]), "width": Plan.ROAD_WIDTH, "color": Color(0.32, 0.31, 0.29, 0.95)})
	Gen.piece(root, "map_path", "EdenWalk", Transform3D.IDENTITY, {"points": PackedVector2Array([Vector2(-105, 69), Vector2(-104.4, 76.6), Vector2(-98, 80.9), Vector2(-98, 130)]), "width": 4.0, "color": Color(0.5, 0.38, 0.2, 1.0)})
	Gen.piece(root, "map_region", "EdenParking", Gen.at(Vector3(-132.8, 0, 147)), {"type": "road", "title": "", "size": Vector2(77.6, 34)})
	for def: Array in [["walk_river", -105.0, 67.0], ["walk_mid", -98.0, 110.0], ["parking", -132.0, 143.0], ["road_junction", -14.0, 127.0], ["forecourt_gh", -189.0, 145.0], ["yard", -178.0, 110.0]]:
		_mark(root, "eden_" + def[0], Vector3(def[1], 0.05, def[2]))
	_save(root, "grounds")

# ------------------------------------------------------------------ assembly

func _campus() -> void:
	var root := Node3D.new()
	root.name = "Eden"
	for def: Array in [["grounds", Vector2.ZERO], ["headquarters", Plan.HQ_AT], ["visitor_center", Plan.VC_AT], ["conservatory", Plan.GH_AT]]:
		var inst: Node3D = (ResourceLoader.load(ROOT + "%s.tscn" % def[0], "", ResourceLoader.CACHE_MODE_REPLACE) as PackedScene).instantiate()
		inst.position = Vector3(def[1].x, 0, def[1].y)
		root.add_child(inst)
	_save(root, "campus")

# ------------------------------------------------------------------ existing districts

func _patch() -> void:
	_patch_scene("res://scenes/maps/everglades/districts/vegetation.tscn", func(root: Node) -> void:
		var removed := 0
		for n: Node in root.find_children("*", "Node3D", true, false):
			if n.get("points") == null or n.get("kind") == null:
				continue
			var points := PackedVector3Array()
			var yaws := PackedFloat32Array()
			var scales := PackedFloat32Array()
			for i in n.points.size():
				var p: Vector3 = n.points[i]
				if Plan.keeps_clear(Vector2(p.x, p.z), n.kind):
					removed += 1
					continue
				points.append(p)
				yaws.append(n.yaws[i])
				scales.append(n.scales[i])
			n.points = points
			n.yaws = yaws
			n.scales = scales
		print("EDEN cleared %d plants" % removed))
	_patch_scene("res://scenes/maps/everglades/districts/dressing.tscn", func(root: Node) -> void:
		var spawn := root.find_child("SouthWoodsSpawn", true, false)
		spawn.position = Vector3(-150, 0.05, 176)
		spawn.patrol = PackedVector3Array([Vector3.ZERO, Vector3(30, 0, -1)]))
	_patch_scene("res://scenes/maps/everglades/districts/markers.tscn", func(root: Node) -> void:
		var ins := root.find_child("SwGrove", true, false)
		ins.position = Vector3(-205, 0, 141)
		ins.rotation = Vector3(0, deg_to_rad(-65.0), 0)
		for n: String in ["SouthPalms", "SouthPalmsArea"]:
			var place := root.find_child(n, true, false)
			place.position = Vector3(-60, 0, 176))

func _patch_scene(path: String, edit: Callable) -> void:
	var root: Node = (load(path) as PackedScene).instantiate()
	edit.call(root)
	var packed := PackedScene.new()
	assert(packed.pack(root) == OK)
	assert(ResourceSaver.save(packed, path) == OK)
	root.free()
