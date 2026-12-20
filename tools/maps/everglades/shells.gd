extends RefCounted
## Builds each building in specs.gd into its own scene: shell mesh and collision,
## rooms, furniture and loot placed against walls, doors, lights, decals and spawns.

const Gen := preload("res://tools/maps/everglades/gen.gd")
const Specs := preload("res://tools/maps/everglades/specs.gd")
const Timber := preload("res://tools/maps/everglades/timber.gd")
const Exteriors := preload("res://tools/maps/everglades/exterior_specs.gd")

const EXT_T := 0.3
const INT_T := 0.12
const FLOOR := 0.06
## Wider than the 1.15 m used elsewhere: these buildings stand at angles to the
## navmesh grid, which pinches a narrower doorway shut.
const DOOR_W := 1.55
const DOOR_H := 2.12
const DOCK_H := 3.3
const SILL := 0.95
const HEAD := 2.35
const WIN_W := 1.2
const SIDE_YAW := {"N": 0.0, "S": 180.0, "W": 90.0, "E": -90.0}
const LIGHTS := {
	"fluor": [Color(0.908, 0.938, 0.808), 0.58, "light_ceiling"],
	"warm": [Color(1.0, 0.85, 0.65), 0.5, "light_ceiling"],
	"red": [Color(1.0, 0.3, 0.18), 0.75, "light_emergency"],
	"off": [Color.BLACK, 0.0, "light_ceiling_off"],
}
## Furniture that tucks under or hangs over other things, so it skips the overlap test.
const LOOSE_FIT := ["chair", "dining_chair", "privacy_curtain"]

## Where scenes and meshes are written. Other maps set this before build().
var out_root := Gen.ROOT
var name_: String
var spec: Dictionary
var rooms: Dictionary = {}   # id -> {rect, recipe, opts, h}
var edges: Array = []        # {axis, at, lo, hi, a, b}
var openings: Array = []     # {edge, lo, hi, kind, a, b}
var shell: Gen.Shell
var root: Node3D
var rng := RandomNumberGenerator.new()
var occ_verts := PackedVector3Array()
var occ_index := PackedInt32Array()
var warnings: Array = []
## Floor taken by the spec's free-standing walls.
var cover: Array = []
## Draws the outside when the spec has an "exterior" (exterior.gd); null otherwise.
var kit: RefCounted

## Returns problems found while placing things. `only` limits which are rebuilt.
static func build_all(only := PackedStringArray()) -> Array:
	var out: Array = []
	for key: String in Specs.BUILDINGS:
		if not only.is_empty() and not key in only:
			continue
		var b: RefCounted = (load("res://tools/maps/everglades/shells.gd") as GDScript).new()
		var s: Dictionary = Specs.BUILDINGS[key]
		if Exteriors.EXTERIORS.has(key):
			s = s.duplicate(true)
			s["exterior"] = Exteriors.EXTERIORS[key]
		b.build(key, s)
		out.append_array(b.warnings)
	return out

func build(key: String, s: Dictionary) -> void:
	outline(key, s)
	shell.finish(root, out_root + "meshes/%s_mesh.res" % name_, "Mesh", true, rename())
	_occluder()
	_rooms()
	preload("res://tools/maps/everglades/fixtures.gd").fit(root,key)
	_doors()
	_decals()
	_sign()
	var foot: Rect2 = root.footprint
	var lm := Gen.group(root, "Landmarks")
	Gen.piece(lm, "map_landmark", "Centre", Gen.at(Vector3(foot.get_center().x, FLOOR, foot.get_center().y)), {"id": "lm_" + name_})
	if kit != null:
		var path := out_root + "exteriors/%s.tscn" % name_
		DirAccess.make_dir_recursive_absolute(out_root + "exteriors/meshes")
		kit.save(path, out_root + "exteriors/meshes/")
		Gen.node(root, (load(path) as PackedScene).instantiate(), "Exterior")
	Gen.save_scene(root, out_root + "buildings/%s.tscn" % name_)
	root.free()

func rename() -> Dictionary:
	return Timber.rename(spec) if Timber.look(spec) != "" else {}

## Works out the plan and draws the shell with its collision. Nothing is saved.
func outline(key: String, s: Dictionary) -> void:
	name_ = key
	spec = s
	rng.seed = hash(key)
	for id: String in spec.rooms:
		var r: Array = spec.rooms[id]
		rooms[id] = {"rect": Rect2(r[0], r[1], r[2] - r[0], r[3] - r[1]), "recipe": r[4], "opts": r[5], "h": float(r[5].get("h", spec.h))}
	shell = Gen.Shell.new()
	root = (load(Gen.MAP + "map_building.gd") as GDScript).new()
	root.name = spec.title.validate_node_name()
	root.map_title = spec.title
	root.ruin = spec.get("ruin", false)
	var foot: Rect2 = rooms.values()[0].rect
	for r in rooms.values():
		foot = foot.merge(r.rect)
	root.footprint = foot
	if spec.has("exterior"):
		kit = (load("res://tools/maps/everglades/exterior.gd") as GDScript).new(self)
	_find_edges()
	_place_openings()
	_walls()
	_floors_and_ceilings()
	_roofs()
	_trim()
	_porches()
	cover = _free_walls()
	if kit != null:
		Timber._joists(self)
		kit.dress()
	elif Timber.look(spec) != "":
		Timber.details(self)

# ------------------------------------------------------------------ walls

## Every stretch of wall, split where the rooms on either side change.
func _find_edges() -> void:
	var lines: Dictionary = {}
	for id: String in rooms:
		var r: Rect2 = rooms[id].rect
		# [axis, coordinate, from, to, room, side the room is on]
		for e in [["x", r.position.y, r.position.x, r.end.x, 1], ["x", r.end.y, r.position.x, r.end.x, -1],
				["z", r.position.x, r.position.y, r.end.y, 1], ["z", r.end.x, r.position.y, r.end.y, -1]]:
			var k := "%s|%.3f" % [e[0], e[1]]
			if not lines.has(k):
				lines[k] = {"axis": e[0], "at": float(e[1]), "spans": []}
			lines[k].spans.append([float(e[2]), float(e[3]), id, e[4]])
	for k: String in lines:
		var line: Dictionary = lines[k]
		var cuts: Array = []
		for s in line.spans:
			for v in [s[0], s[1]]:
				if not cuts.any(func(c): return absf(c - v) < 0.001):
					cuts.append(v)
		cuts.sort()
		for i in cuts.size() - 1:
			var lo: float = cuts[i]
			var hi: float = cuts[i + 1]
			var low := ""    # room on the smaller-coordinate side
			var high := ""   # room on the larger-coordinate side
			for s in line.spans:
				if s[0] <= lo + 0.001 and s[1] >= hi - 0.001:
					if s[3] > 0:
						high = s[2]
					else:
						low = s[2]
			if low == "" and high == "":
				continue
			var prev: Dictionary = edges.back() if not edges.is_empty() else {}
			if not prev.is_empty() and prev.axis == line.axis and absf(prev.at - line.at) < 0.001 and absf(prev.hi - lo) < 0.001 and prev.low == low and prev.high == high:
				prev.hi = hi
				continue
			edges.append({"axis": line.axis, "at": line.at, "lo": lo, "hi": hi, "low": low, "high": high})

func _exterior(e: Dictionary) -> bool:
	return e.low == "" or e.high == ""

## Which side of `room` this edge is on.
func _side_of(e: Dictionary, room: String) -> String:
	if e.axis == "x":
		return "N" if e.high == room else "S"
	return "W" if e.high == room else "E"

func _place_openings() -> void:
	for d: Array in spec.doors:
		var a: String = d[0]
		var b: String = d[1]
		var kind: String = d[3]
		var width: float = d[4] if d.size() > 4 else (DOOR_W if kind in ["door", "open"] else 2.4)
		var pick: Dictionary = {}
		for e in edges:
			var fits := false
			if b in ["N", "S", "E", "W"]:
				fits = _exterior(e) and (e.low == a or e.high == a) and _side_of(e, a) == b
			else:
				fits = (e.low == a and e.high == b) or (e.low == b and e.high == a)
			if fits and (pick.is_empty() or e.hi - e.lo > pick.hi - pick.lo):
				pick = e
		if pick.is_empty():
			warnings.append("%s: no wall for door %s/%s" % [name_, a, b])
			continue
		var margin := width * 0.5 + 0.2
		if pick.hi - pick.lo < margin * 2.0:
			width = maxf(0.9, pick.hi - pick.lo - 0.5)
			margin = width * 0.5 + 0.2
		var c := clampf(lerpf(pick.lo, pick.hi, float(d[2])), pick.lo + margin, pick.hi - margin)
		_add_opening(pick, c - width * 0.5, c + width * 0.5, kind, a, b, String(d[5]) if d.size() > 5 else "")
	var spacing: float = spec.get("windows", 3.6)
	if spacing <= 0.0:
		return
	for e in edges:
		if not _exterior(e):
			continue
		var room: String = e.low if e.low != "" else e.high
		var length: float = e.hi - e.lo
		var n := int((length - 0.6) / spacing)
		if length >= 2.6:
			n = maxi(n, 1)
		for i in n:
			var c: float = e.lo + length * (i + 0.5) / n
			var lo := c - WIN_W * 0.5
			var hi := c + WIN_W * 0.5
			if openings.any(func(o): return o.edge == e and o.lo < hi + 0.45 and o.hi > lo - 0.45):
				continue
			_add_opening(e, lo, hi, "window", room, "")

func _add_opening(e: Dictionary, lo: float, hi: float, kind: String, a: String, b: String, key := "") -> void:
	if openings.any(func(o): return o.edge == e and o.lo < hi + 0.1 and o.hi > lo - 0.1):
		warnings.append("%s: opening %s/%s %s collides on its wall" % [name_, a, b, kind])
		return
	openings.append({"edge": e, "lo": lo, "hi": hi, "kind": kind, "a": a, "b": b, "key": key})

## A partition goes up to the higher of its two ceilings, so a tall room never looks
## over it into the empty space above a low one.
func _wall_height(e: Dictionary) -> float:
	if _exterior(e):
		return spec.h
	return maxf(rooms[e.low].h, rooms[e.high].h)

## Whether the same wall line carries on past the point, at least as thick. It then
## butts against the next stretch instead of being cut back or run on for a corner,
## which would leave a slot in it.
func _continues(e: Dictionary, u: float) -> bool:
	for o in edges:
		if o != e and o.axis == e.axis and absf(o.at - e.at) < 0.001 and (absf(o.lo - u) < 0.001 or absf(o.hi - u) < 0.001):
			if _exterior(o) or not _exterior(e):
				return true
	return false

## A box along edge `e`, spanning [u0, u1] along it and [y0, y1] up, `off` metres across.
func _edge_box(e: Dictionary, u0: float, u1: float, y0: float, y1: float, thick: float, off := 0.0) -> Array:
	var u := (u0 + u1) * 0.5
	var y := (y0 + y1) * 0.5
	if e.axis == "x":
		return [Vector3(u, y, e.at + off), Vector3(u1 - u0, y1 - y0, thick)]
	return [Vector3(e.at + off, y, u), Vector3(thick, y1 - y0, u1 - u0)]

## Whether a wall running the other way ends on or passes the point, so this one must
## stop short of it (north-south walls) or run into it (east-west walls).
func _crossed(e: Dictionary, u: float) -> bool:
	for o in edges:
		if o.axis != e.axis and absf(o.at - u) < 0.001 and o.lo - 0.001 <= e.at and o.hi + 0.001 >= e.at:
			return true
	return false

func _walls() -> void:
	var inner: String = spec.get("inner", "")
	for e: Dictionary in edges:
		var ext := _exterior(e)
		var thick := EXT_T if ext else INT_T
		var mat: String = spec.wall if ext else (inner if inner != "" else spec.wall)
		var wooden: bool = Timber.is_timber(spec) or spec.wall.begins_with("siding") or spec.wall in ["plywood", "wood_dark"]
		var preset := ("plank" if wooden else ("sheet" if spec.wall == "metal_galv" else "masonry")) if ext else ("plank" if wooden else "partition")
		# North-south walls sit 1 cm lower, so crossing tops never share a plane.
		var top: float = _wall_height(e) + (0.06 if e.axis == "x" else 0.05)
		var bottom := -0.03 if e.axis == "x" else -0.02
		var u0: float = e.lo
		var u1: float = e.hi
		for end in 2:
			var u: float = e.lo if end == 0 else e.hi
			var sign_ := -1.0 if end == 0 else 1.0
			if not _crossed(e, u) or _continues(e, u):
				continue
			var half := EXT_T * 0.5 if ext else INT_T * 0.5
			var grow := half if e.axis == "x" else -half
			if end == 0:
				u0 += sign_ * grow
			else:
				u1 += sign_ * grow
		var cuts: Array = openings.filter(func(o): return o.edge == e)
		cuts.sort_custom(func(a, b): return a.lo < b.lo)
		var from := u0
		for o: Dictionary in cuts:
			_segment(e, from, o.lo, bottom, top, thick, mat, preset, ext)
			_opening_trim(e, o, bottom, top, thick, mat, preset, ext)
			from = o.hi
		_segment(e, from, u1, bottom, top, thick, mat, preset, ext)

func _segment(e: Dictionary, u0: float, u1: float, y0: float, y1: float, thick: float, mat: String, preset: String, ext: bool) -> void:
	if u1 - u0 < 0.02 or y1 - y0 < 0.02:
		return
	var b := _edge_box(e, u0, u1, y0, y1, thick)
	shell.solid(kit.core if kit != null and ext else mat, b[0], b[1], preset)
	if ext and y1 - y0 > 2.0 and u1 - u0 > 1.5:
		_occlude(b[0], b[1])
	if ext and kit == null and Timber.look(spec) != "":
		Timber.wall_detail(self, e, u0, u1, y0, y1, thick)
	_lining(e, u0, u1, y0, y1, thick, ext)

## A thin inner skin on exterior walls, so rooms don't show the outside cladding.
func _lining(e: Dictionary, u0: float, u1: float, y0: float, y1: float, thick: float, ext: bool) -> void:
	var inner: String = spec.get("inner", "")
	if not ext or inner == "" or inner == spec.wall:
		return
	var inward := 1.0 if e.low == "" else -1.0
	var lo := u0 if _continues(e, e.lo) else maxf(u0, e.lo + 0.17)
	var hi := u1 if _continues(e, e.hi) else minf(u1, e.hi - 0.17)
	if hi - lo < 0.05:
		return
	var b := _edge_box(e, lo, hi, maxf(y0, 0.0) + 0.012, minf(y1, spec.h) - 0.012, 0.012, inward * (thick * 0.5 + 0.0061))
	shell.box(inner, b[0], b[1])

func _opening_trim(e: Dictionary, o: Dictionary, y0: float, y1: float, thick: float, mat: String, preset: String, ext: bool) -> void:
	var kind: String = o.kind
	var head := DOOR_H
	if kind == "window":
		head = HEAD
	elif kind == "dock":
		head = minf(DOCK_H, y1 - 0.35)
	elif kind == "arch":
		head = minf(2.5, y1 - 0.2)
	if kind == "gap":
		# Smashed through only as high as the lower ceiling.
		if not ext:
			var low := minf(rooms[e.low].h, rooms[e.high].h)
			if y1 - low > 0.1:
				_segment(e, o.lo, o.hi, low, y1, thick, mat, preset, ext)
				y1 = low
		# Splintered stubs along the bottom and a ragged piece hanging from the top.
		for i in 3:
			var u := lerpf(o.lo + 0.1, o.hi - 0.1, rng.randf())
			var h := rng.randf_range(0.2, 0.75)
			var side: float = o.lo + 0.07 if i == 0 else (o.hi - 0.07 if i == 1 else u)
			if i == 2:
				var hang := _edge_box(e, side - 0.14, side + 0.14, y1 - h, y1, thick - 0.02)
				shell.box(mat, hang[0], hang[1])
			else:
				var stub := _edge_box(e, side - 0.06, side + 0.06, 0.07, 0.07 + h, thick - 0.02)
				shell.box("wood_dark", stub[0], stub[1])
		return
	if kind == "window":
		_segment(e, o.lo, o.hi, y0, SILL, thick, mat, preset, ext)
		_segment(e, o.lo, o.hi, head, y1, thick, mat, preset, ext)
		if kit != null and ext:
			_kit_window(e, o)
			return
		var frame := "wood_dark"
		for part in [[o.lo, o.hi, SILL, SILL + 0.06], [o.lo, o.hi, head - 0.06, head], [o.lo, o.lo + 0.06, SILL + 0.06, head - 0.06], [o.hi - 0.06, o.hi, SILL + 0.06, head - 0.06]]:
			var f := _edge_box(e, part[0], part[1], part[2], part[3], thick + 0.04)
			shell.box(frame, f[0], f[1])
		if ext and Timber.look(spec) != "":
			Timber.window(self, e, o.lo, o.hi, thick, SILL, head)
		var roll := rng.randf()
		if roll < (0.55 if spec.get("ruin", false) else 0.28):
			for i in 3:
				var outward := -1.0 if e.low == "" else 1.0
				var plank := _edge_box(e, o.lo - 0.1, o.hi + 0.1, 1.12 + i * 0.4, 1.34 + i * 0.4, 0.03, outward * (thick * 0.5 + 0.035))
				var tilt := rng.randf_range(-5.0, 5.0)
				shell.box("plywood", plank[0], plank[1], Vector3(0, 0, tilt) if e.axis == "x" else Vector3(tilt, 0, 0))
		elif roll < 0.8:
			var pane := _edge_box(e, o.lo + 0.06, o.hi - 0.06, SILL + 0.06, head - 0.06, 0.012)
			shell.box("glass_dirty", pane[0], pane[1])
		return
	if y1 - head > 0.05:
		_segment(e, o.lo, o.hi, head, y1, thick, mat, preset, ext)
	if kit != null and ext:
		kit.door(e, o)
		return
	var trim := "metal_olive" if kind == "dock" else "wood_dark"
	for part in [[o.lo, o.lo + 0.05], [o.hi - 0.05, o.hi]]:
		if kind != "door":
			var jamb := _edge_box(e, part[0], part[1], 0.07, head - 0.01, thick + 0.03)
			shell.box(trim, jamb[0], jamb[1])
	if kind == "dock":
		var roll_box := _edge_box(e, o.lo - 0.1, o.hi + 0.1, head - 0.02, head + 0.3, thick + 0.16)
		shell.box("metal_olive", roll_box[0], roll_box[1])

## The same rolls as the plain window, so each opening stays as blocked as it was.
func _kit_window(e: Dictionary, o: Dictionary) -> void:
	var roll := rng.randf()
	var state := "open"
	if roll < (0.55 if spec.get("ruin", false) else 0.28):
		state = "boarded"
		for i in 3:
			rng.randf()
	elif roll < 0.8:
		state = "glazed"
	kit.window(e, o, state)

# ------------------------------------------------------------------ floors and roofs

func _floors_and_ceilings() -> void:
	for id: String in rooms:
		var room: Dictionary = rooms[id]
		var r: Rect2 = room.rect
		var floor_mat: String = room.opts.get("floor", spec.floor)
		var c := r.get_center()
		var wood := floor_mat in ["wood_floor", "plywood", "wood", "carpet", "carpet_red"]
		shell.solid(floor_mat, Vector3(c.x, -0.07, c.y), Vector3(r.size.x, 0.26, r.size.y), "floor_wood" if wood else "floor")
		if spec.get("ruin", false):
			continue
		var h: float = room.h
		shell.solid("wood" if spec.get("inner", "") == "plywood" else "plaster", Vector3(c.x, h + 0.055, c.y), Vector3(r.size.x, 0.1, r.size.y), "floor_wood")

## Gable roofs over each roof rectangle, ridge along its longer side. Ruins lose panels.
func _roofs() -> void:
	if kit != null:
		kit.roofs()
		return
	if Timber.look(spec) != "":
		Timber.roofs(self)
		return
	var ruin: bool = spec.get("ruin", false)
	for rr: Array in spec.roofs:
		var r := Rect2(rr[0], rr[1], rr[2] - rr[0], rr[3] - rr[1])
		var along_x := r.size.x >= r.size.y
		var length := (r.size.x if along_x else r.size.y) + 0.7
		var span := r.size.y if along_x else r.size.x
		var rise := clampf(span * 0.16, 0.6, 2.4)
		var eave: float = spec.h + 0.13
		var c := r.get_center()
		var frame := Transform3D(Basis.IDENTITY if along_x else Basis(Vector3.UP, PI * 0.5), Vector3(c.x, 0, c.y))
		shell.push(frame)
		var half := span * 0.5 + 0.45
		var slope := Vector2(half, rise).length()
		var angle := rad_to_deg(atan2(rise, half))
		var panels := maxi(2, int(length / 2.4))
		for side: float in [-1.0, 1.0]:
			for i in panels:
				if ruin and rng.randf() < 0.45:
					continue
				var w := length / panels
				var x := -length * 0.5 + w * (i + 0.5)
				var mid := Vector3(x, eave + rise * 0.5, side * half * 0.5)
				# Neighbouring sheets sit a few millimetres apart, as real ones overlap.
				mid.y += 0.006 * (i % 2)
				var mat: String = spec.roof
				if rng.randf() < 0.12:
					mat = "rust"
				shell.solid(mat, mid, Vector3(w + 0.02, 0.06, slope), "sheet", Vector3(side * angle, 0, 0))
		shell.box("rust" if spec.roof != "rust" else "metal_galv", Vector3(0, eave + rise + 0.03, 0), Vector3(length, 0.07, 0.28))
		_eave_walls(length, span, rise, half, eave)
		for end: float in [-1.0, 1.0]:
			if not ruin or rng.randf() < 0.5:
				_gable(end, length, span, rise, half, eave)
		if ruin:
			for i in int(length / 1.6):
				var x := -length * 0.5 + 0.8 + i * 1.6
				for side: float in [-1.0, 1.0]:
					shell.box("wood_dark", Vector3(x, eave + rise * 0.5 - 0.07, side * half * 0.5), Vector3(0.1, 0.1, slope - 0.1), Vector3(side * angle, 0, 0))
		shell.pop()

## Height of a gable roof's underside `z` metres from its ridge, just inside the sheet.
static func _under(z: float, rise: float, half: float, eave: float) -> float:
	return eave + rise * (1.0 - absf(z) / half) - 0.012

## Wall from the head of the long walls up into the roof, in the roof's own frame.
func _eave_walls(length: float, span: float, rise: float, half: float, eave: float) -> void:
	var top := _under(span * 0.5 + EXT_T * 0.5, rise, half, eave)
	var bottom: float = spec.h + 0.045
	for side: float in [-1.0, 1.0]:
		shell.box(spec.wall, Vector3(0, (bottom + top) * 0.5, side * span * 0.5), Vector3(length - 0.7 + EXT_T - 0.004, top - bottom, EXT_T))

## The gable over one end wall, flush with its outside face and meeting the roof.
func _gable(end: float, length: float, span: float, rise: float, half: float, eave: float) -> void:
	var z := span * 0.5 + EXT_T * 0.5
	var bottom: float = spec.h + 0.045
	var knee := _under(z, rise, half, eave)
	for face: Array in [[EXT_T * 0.5, end], [-0.005, -end]]:
		var x: float = end * (length * 0.5 - 0.35 + float(face[0]))
		shell.mk.poly(spec.wall, [Vector3(x, bottom, -z), Vector3(x, bottom, z), Vector3(x, knee, z), Vector3(x, _under(0.0, rise, half, eave), 0), Vector3(x, knee, -z)], Vector3(face[1], 0, 0))

# ------------------------------------------------------------------ outside detail

## A dark skirting along the foot of the walls, corner boards on timber buildings and
## piers down the walls of big ones. Proud of the wall, so nothing shares a plane.
func _trim() -> void:
	if kit != null:
		return
	var timber: bool = Timber.is_timber(spec) or spec.wall.begins_with("siding") or spec.wall == "plywood"
	var piers: float = spec.get("pilasters", 0.0)
	for e: Dictionary in edges:
		if not _exterior(e):
			continue
		var out_sign := -1.0 if e.low == "" else 1.0
		var solids: Array = openings.filter(func(o): return o.edge == e and o.kind != "window")
		solids.sort_custom(func(a, b): return a.lo < b.lo)
		var from: float = e.lo
		var runs := []
		for o: Dictionary in solids:
			runs.append([from, o.lo - 0.06])
			from = o.hi + 0.06
		runs.append([from, e.hi])
		for run: Array in runs:
			if run[1] - run[0] < 0.1:
				continue
			var b := _edge_box(e, run[0], run[1], -0.04, 0.3, 0.05, out_sign * (EXT_T * 0.5 + 0.03))
			shell.box("wood_dark" if timber else "concrete_dark", b[0], b[1])
			if Timber.is_timber(spec):
				Timber.piles(self, e, run[0], run[1], EXT_T)
		if piers > 0.0:
			var n := int((e.hi - e.lo) / piers)
			for i in n + 1:
				var u: float = clampf(e.lo + (e.hi - e.lo) * i / maxf(1.0, n), e.lo + 0.25, e.hi - 0.25)
				if openings.any(func(o): return o.edge == e and o.lo < u + 0.4 and o.hi > u - 0.4):
					continue
				var pier := _edge_box(e, u - 0.22, u + 0.22, -0.05, spec.h + 0.09, 0.2, out_sign * (EXT_T * 0.5 + 0.102))
				shell.box("concrete_dark", pier[0], pier[1])
		elif timber:
			for end in 2:
				var corner: float = e.lo if end == 0 else e.hi
				if not _crossed(e, corner) or _continues(e, corner):
					continue
				var u: float = e.lo + 0.02 if end == 0 else e.hi - 0.02
				var board := _edge_box(e, u - 0.09, u + 0.09, 0.31, spec.h + 0.075, 0.035, out_sign * (EXT_T * 0.5 + 0.02))
				shell.box("wood_dark" if Timber.is_timber(spec) or spec.wall == "siding_grey" else "siding_grey", board[0], board[1])

## Plank porches under tin awnings, with posts kept clear of the doors.
func _porches() -> void:
	if kit != null:
		kit.porches()
		return
	for def: Array in spec.get("porches", []):
		var along_x: bool = def[0] in ["N", "S"]
		var out := -1.0 if def[0] in ["N", "W"] else 1.0
		var wall: float = float(def[1]) + out * EXT_T * 0.5
		var u0: float = def[2]
		var u1: float = def[3]
		var depth: float = def[4]
		# In the porch's frame u runs along X and the porch reaches towards `turn` Z.
		var frame := Transform3D(Basis.IDENTITY, Vector3(0, 0, wall)) if along_x else Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(wall, 0, 0))
		var turn := out if along_x else -out
		shell.push(frame)
		shell.collide("floor_wood", Vector3((u0 + u1) * 0.5, -0.045, turn * depth * 0.5), Vector3(u1 - u0, 0.17, depth))
		var n := int((u1 - u0) / 0.28)
		for i in n:
			var u := u0 + (i + 0.5) * (u1 - u0) / n
			shell.box("wood" if rng.randf() < 0.8 else "wood_dark", Vector3(u, 0.012 + rng.randf() * 0.008, turn * (depth * 0.5 + rng.randf_range(-0.03, 0.01))), Vector3((u1 - u0) / n - 0.02, 0.05, depth - 0.04))
		var doors: Array = []
		for o: Dictionary in openings:
			var e: Dictionary = o.edge
			if o.kind != "window" and _exterior(e) and e.axis == ("x" if along_x else "z") and absf(e.at - float(def[1])) < 0.01:
				doors.append((o.lo + o.hi) * 0.5)
		var posts := maxi(2, int((u1 - u0) / 3.4) + 1)
		var eave := minf(2.52, spec.h - 0.28)
		for i in posts:
			var u := u0 + 0.14 + i * (u1 - u0 - 0.28) / (posts - 1)
			if doors.any(func(d): return absf(d - u) < 1.35):
				continue
			shell.solid("wood_dark", Vector3(u, eave * 0.5, turn * (depth - 0.14)), Vector3(0.13, eave, 0.13), "plank", Vector3.ZERO, 0.02)
		shell.box("wood_dark", Vector3((u0 + u1) * 0.5, eave + 0.03, turn * (depth - 0.14)), Vector3(u1 - u0 - 0.1, 0.12, 0.12))
		var drop := 0.3
		var slope := Vector2(depth + 0.2, drop).length()
		var panels := maxi(1, int((u1 - u0) / 1.9))
		for i in panels:
			if spec.get("ruin", false) and rng.randf() < 0.4:
				continue
			var w := (u1 - u0 + 0.2) / panels
			var u := u0 - 0.1 + (i + 0.5) * w
			shell.box("rust" if rng.randf() < 0.3 else "metal_galv", Vector3(u, eave + 0.12 + drop * 0.5 + 0.006 * (i % 2), turn * (depth + 0.2) * 0.5), Vector3(w + 0.015, 0.04, slope), Vector3(turn * rad_to_deg(atan2(drop, depth + 0.2)), 0, 0))
		shell.pop()

func _occlude(c: Vector3, size: Vector3) -> void:
	var h := size * 0.5
	var thin := 0 if size.x < size.z else 2
	var u := Vector3(0, 0, h.z) if thin == 0 else Vector3(h.x, 0, 0)
	var v := Vector3(0, h.y, 0)
	var base := occ_verts.size()
	occ_verts.append_array(PackedVector3Array([c - u - v, c + u - v, c + u + v, c - u + v]))
	occ_index.append_array(PackedInt32Array([base, base + 1, base + 2, base, base + 2, base + 3]))

func _occluder() -> void:
	if occ_index.is_empty():
		return
	var occ := ArrayOccluder3D.new()
	occ.set_arrays(occ_verts, occ_index)
	Gen.save_res(occ, out_root + "meshes/%s_occluder.res" % name_)
	var oi := OccluderInstance3D.new()
	oi.occluder = occ
	Gen.node(root, oi, "Occluder")

# ------------------------------------------------------------------ cover walls

## Free-standing stretches from the spec's "walls": counters, half partitions, broken
## masonry, fallen beams. [x0, z0, x1, z1, from, to, material], heights above the floor,
## with an optional rotation in degrees. Returns the floor they take, which furniture and
## spawns keep off.
func _free_walls() -> Array:
	var taken: Array = []
	for w: Array in spec.get("walls", []):
		var rect := Rect2(w[0], w[1], w[2] - w[0], w[3] - w[1])
		var y0: float = float(w[4]) + FLOOR - (0.01 if is_zero_approx(w[4]) else 0.0)
		var y1: float = float(w[5]) + FLOOR
		var mat: String = w[6]
		var c := rect.get_center()
		var rot: Vector3 = w[7] if w.size() > 7 else Vector3.ZERO
		var preset := "plank" if mat.contains("wood") or mat.contains("ply") or mat.begins_with("siding") else ("sheet" if mat.contains("metal") or mat.contains("steel") or mat == "rust" else "masonry")
		shell.solid(mat, Vector3(c.x, (y0 + y1) * 0.5, c.y), Vector3(rect.size.x, y1 - y0, rect.size.y), preset, rot)
		if float(w[4]) < 1.5:
			taken.append(rect)
			if _keep_clear(false).any(func(r): return (r as Rect2).intersects(rect.grow(-0.02))):
				warnings.append("%s: wall at %s stands in a doorway" % [name_, rect.position])
	return taken

# ------------------------------------------------------------------ rooms and furniture

## The room's clear floor, inside the wall faces, in building space.
func _clear_rect(id: String) -> Rect2:
	var r: Rect2 = rooms[id].rect
	var inset := {"N": INT_T * 0.5, "S": INT_T * 0.5, "W": INT_T * 0.5, "E": INT_T * 0.5}
	for e in edges:
		if (e.low == id or e.high == id) and _exterior(e):
			inset[_side_of(e, id)] = EXT_T * 0.5 + (0.013 if spec.get("inner", "") != "" else 0.0)
	return Rect2(r.position + Vector2(inset.W, inset.N), r.size - Vector2(inset.W + inset.E, inset.N + inset.S))

## Floor areas that must stay clear: in front of doors, and in front of windows for
## anything tall.
func _keep_clear(tall: bool) -> Array:
	var out := []
	for o: Dictionary in openings:
		var window: bool = o.kind == "window"
		if window and not tall:
			continue
		var depth := 0.55 if window else 1.1
		var pad := 0.0 if window else 0.08
		var e: Dictionary = o.edge
		if e.axis == "x":
			out.append(Rect2(o.lo - pad, e.at - depth, o.hi - o.lo + pad * 2.0, depth * 2.0))
		else:
			out.append(Rect2(e.at - depth, o.lo - pad, depth * 2.0, o.hi - o.lo + pad * 2.0))
	return out

static func _footprint(box: AABB, yaw: float, origin: Vector2) -> Rect2:
	var t := Transform3D(Basis.from_euler(Vector3(0, deg_to_rad(yaw), 0)), Vector3(origin.x, 0, origin.y))
	var a: AABB = t * box
	return Rect2(a.position.x, a.position.z, a.size.x, a.size.z)

func _fits(fp: Rect2, clear: Rect2, blocked: Array, keep: Array) -> bool:
	if not clear.grow(0.004).encloses(fp):
		return false
	for r: Rect2 in blocked:
		if r.grow(0.04).intersects(fp):
			return false
	for r: Rect2 in keep:
		if r.intersects(fp):
			return false
	return true

## Where a piece of furniture goes: [origin, yaw] or [] when there's no room.
func _place(id: String, item: Array, box: AABB, placed: Array, loose_fit: bool) -> Array:
	var clear := _clear_rect(id)
	var blocked := [] if loose_fit else placed
	var keep := _keep_clear(box.end.y > 1.0)
	var side: String = item[1]
	if side == "C":
		var base: Vector2 = rooms[id].rect.get_center() + (item[2] as Vector2)
		var yaw: float = item[3]
		for ring in 14:
			for k in maxi(1, ring * 6):
				var off := Vector2.from_angle(TAU * k / maxi(1, ring * 6)) * ring * 0.25
				var p := base + off
				if _fits(_footprint(box, yaw, p), clear, blocked, keep):
					return [p, yaw]
		return []
	var order := [side]
	for other in ["N", "E", "S", "W"]:
		if other != side:
			order.append(other)
	for s: String in order:
		var yaw: float = SIDE_YAW[s]
		var at_zero := _footprint(box, yaw, Vector2.ZERO)
		var along_x := s in ["N", "S"]
		var lo := (clear.position.x - at_zero.position.x) if along_x else (clear.position.y - at_zero.position.y)
		var hi := (clear.end.x - at_zero.end.x) if along_x else (clear.end.y - at_zero.end.y)
		if hi < lo:
			continue
		var across := 0.0
		match s:
			"N": across = clear.position.y - at_zero.position.y + 0.02
			"S": across = clear.end.y - at_zero.end.y - 0.02
			"W": across = clear.position.x - at_zero.position.x + 0.02
			"E": across = clear.end.x - at_zero.end.x - 0.02
		var want := lerpf(lo, hi, float(item[2]))
		for step in 40:
			for dir in [1.0, -1.0]:
				var u: float = clampf(want + dir * step * 0.2, lo, hi)
				var p := Vector2(u, across) if along_x else Vector2(across, u)
				var fp := _footprint(box, yaw, p)
				if _fits(fp, clear, blocked, keep):
					return [p, yaw]
	return []

func _rooms() -> void:
	var holder := Gen.group(root, "Rooms")
	var lights := Gen.group(root, "Lights")
	var spawns := Gen.group(root, "Spawns")
	var placed: Array = cover.duplicate()
	var light_i := 0
	for id: String in rooms:
		var room: Dictionary = rooms[id]
		var r: Rect2 = room.rect
		var c := r.get_center()
		var centre := Vector3(c.x, FLOOR, c.y)
		var n := Gen.piece(holder, "map_room", id.to_pascal_case(), Gen.at(centre), {"size": r.size, "recipe": room.recipe, "thermal_kind": "storage" if room.recipe in ["storage", "supply", "warehouse"] else ""})
		var count := 0
		for item: Array in room.opts.get("f", []):
			var kind: String = item[0]
			var searchable := kind.begins_with("#")
			var loose := kind.begins_with("$")
			kind = kind.trim_prefix("#").trim_prefix("$")
			var box: AABB = AABB(Vector3(-0.2, 0, -0.2), Vector3(0.4, 0.2, 0.4)) if loose else Props.entry(kind).mesh.get_aabb()
			if not loose and Props.unknown.has(kind):
				warnings.append("%s/%s: unknown prop %s" % [name_, id, kind])
				continue
			var free := loose or kind in LOOSE_FIT
			var spot := _place(id, item, box, placed, free)
			if spot.is_empty():
				warnings.append("%s/%s: no room for %s" % [name_, id, kind])
				continue
			var p: Vector2 = spot[0]
			var y := 0.0
			if not loose and box.position.y > 0.3:
				y = 0.0
			elif not loose and box.position.z > -0.03 and item[1] != "C":
				y = 1.15  # hangs on the wall
			var local := Vector3(p.x - c.x, y, p.y - c.y)
			var node_name := "%s%d" % [kind.get_slice("#", 0).to_pascal_case(), count]
			count += 1
			if loose:
				Gen.piece(n, "map_loose", node_name, Gen.at(local + Vector3(0, 0.05, 0), spot[1]), {"item": kind, "chance": float(item[3])})
				continue
			var has_cols: bool = not (Props.entry(kind).cols as Array).is_empty()
			if not free and has_cols:
				placed.append(_footprint(box, spot[1], p))
			if searchable:
				var meta: Array = item[item.size() - 1]
				Gen.piece(n, "map_container", node_name, Gen.at(local, spot[1]), {"kind": kind, "label": meta[0], "table": meta[1], "remat": _wear()})
			else:
				Gen.piece(n, "map_furniture", node_name, Gen.at(local, spot[1]), {"kind": kind, "solid": kind != "privacy_curtain", "remat": _wear()})
		var light: String = room.opts.get("light", "")
		if light != "":
			light_i += 1
			_light(n, lights, id, light, light_i)
		if room.opts.has("spawn"):
			_spawn(spawns, id, room, placed)

## Where a room's ceiling lamps hang, from its centre.
func _light_offsets(room: Dictionary) -> Array:
	var r: Rect2 = room.rect
	var count := 1 if r.size.x * r.size.y < 260.0 else (2 if r.size.x * r.size.y < 700.0 else 4)
	# A hall too big for four lamps can ask for a grid of them, about this far apart.
	var grid: float = room.opts.get("light_grid", 0.0)
	var cols := 0
	var rows := 0
	if grid > 0.0:
		cols = maxi(1, roundi(r.size.x / grid))
		rows = maxi(1, roundi(r.size.y / grid))
		count = cols * rows
	var out := []
	for k in count:
		var off := Vector2.ZERO
		if grid > 0.0:
			off = Vector2((k % cols + 0.5) / cols - 0.5, (k / cols + 0.5) / rows - 0.5) * r.size
		elif count == 2:
			off = Vector2(0, (k - 0.5) * r.size.y * 0.5) if r.size.y > r.size.x else Vector2((k - 0.5) * r.size.x * 0.5, 0)
		elif count == 4:
			off = Vector2((k % 2 - 0.5) * r.size.x * 0.5, (k / 2 - 0.5) * r.size.y * 0.5)
		out.append(off)
	return out

func _light(room_node: Node3D, lights: Node3D, id: String, kind: String, i: int) -> void:
	var room: Dictionary = rooms[id]
	var r: Rect2 = room.rect
	var c := r.get_center()
	var def: Array = LIGHTS[kind]
	var h: float = room.h
	var grid: float = room.opts.get("light_grid", 0.0)
	var offsets := _light_offsets(room)
	var count := offsets.size()
	for k in count:
		var off: Vector2 = offsets[k]
		var fixture_box: AABB = Props.entry(def[2]).mesh.get_aabb()
		var fy := h - FLOOR - fixture_box.end.y - 0.001
		Gen.piece(room_node, "map_furniture", "Fixture%d" % k, Gen.at(Vector3(off.x, fy, off.y)), {"kind": def[2], "solid": false})
		# In a grid about one fitting in five has failed.
		if kind == "off" or (grid > 0.0 and (i * 3 + k * 7) % 5 == 0):
			continue
		var l := OmniLight3D.new()
		l.light_color = def[0]
		l.light_energy = def[1] * float(room.opts.get("light_gain", 1.0))
		l.omni_range = clampf(maxf(r.size.x, r.size.y) * 0.75 / sqrt(count) + 2.5, 5.0, 13.0) if grid <= 0.0 else grid
		l.omni_attenuation = 1.2
		l.light_indirect_energy = 8.0
		l.distance_fade_enabled = true
		l.distance_fade_begin = 55.0
		l.distance_fade_length = 15.0
		l.distance_fade_shadow = 25.0
		l.shadow_enabled = false
		l.position = Vector3(c.x + off.x, h - 0.4, c.y + off.y)
		Gen.node(lights, l, "%sLight%d" % [id.to_pascal_case(), k])
		if (i + k) % 3 == 0:
			var f := Node.new()
			f.set_script(load("res://scripts/world/flicker.gd"))
			Gen.node(l, f, "Flicker")

## The PBR wear level of this building's furniture and doors; empty keeps the old look.
func _wear() -> String:
	return "abandoned" if Timber.look(spec) != "" else ""

## An infected spawn on clear floor in the room.
func _spawn(holder: Node3D, id: String, room: Dictionary, placed: Array) -> void:
	var s: Array = room.opts.spawn
	var clear := _clear_rect(id).grow(-0.5)
	var centre: Vector2 = rooms[id].rect.get_center()
	for ring in 24:
		for k in maxi(1, ring * 6):
			var p := centre + Vector2.from_angle(TAU * k / maxi(1, ring * 6) + 0.6) * ring * 0.3
			var fp := Rect2(p - Vector2(0.45, 0.45), Vector2(0.9, 0.9))
			if clear.encloses(fp) and not placed.any(func(r): return (r as Rect2).intersects(fp)):
				Gen.piece(holder, "map_spawn", id.to_pascal_case() + "Spawn", Gen.at(Vector3(p.x, FLOOR, p.y)), {"kinds": PackedStringArray(s[0]), "chance": float(s[1]), "rest": bool(s[2]), "area": name_, "squad_id": String(s[3]) if s.size() > 3 else ""})
				return
	warnings.append("%s/%s: no room for a spawn" % [name_, id])

func _doors() -> void:
	var holder := Gen.group(root, "Doors")
	var i := 0
	for o: Dictionary in openings:
		if o.kind != "door" or o.hi - o.lo < DOOR_W - 0.01:
			continue
		var e: Dictionary = o.edge
		var xf: Transform3D
		if e.axis == "x":
			xf = Gen.at(Vector3(o.lo, FLOOR, e.at), 0.0)
		else:
			xf = Gen.at(Vector3(e.at, FLOOR, o.lo), -90.0)
		var metal: bool = _exterior(e) and spec.wall in ["metal_galv", "concrete_panel", "brick_pale"]
		var open := rng.randf() < (0.55 if spec.get("ruin", false) else 0.3)
		var props := {"width": o.hi - o.lo, "material": "metal" if metal else "wood", "open": open}
		if String(o.get("key", "")) != "":
			props["key_id"] = o.key
			props["open"] = false
		props["remat"] = _wear()
		Gen.piece(holder, "map_door", "Door%d" % i, xf, props)
		i += 1

# ------------------------------------------------------------------ story decals

func _decal(holder: Node3D, tex: String, xf: Transform3D, size: Vector3, alpha: float) -> void:
	var d := Decal.new()
	d.texture_albedo = load("res://assets/textures/decals/%s.png" % tex)
	d.transform = xf
	d.size = size
	d.modulate = Color(1, 1, 1, alpha)
	d.normal_fade = 0.35
	d.upper_fade = 0.15
	d.lower_fade = 0.15
	d.distance_fade_enabled = true
	d.distance_fade_begin = 32.0
	d.cull_mask = 1044479
	Gen.node(holder, d, tex.to_pascal_case())

func _decals() -> void:
	var holder := Gen.group(root, "Decals")
	for id: String in rooms:
		var room: Dictionary = rooms[id]
		var clear := _clear_rect(id)
		var area := clear.size.x * clear.size.y
		for i in 2 + int(area / 32.0):
			var w := minf(rng.randf_range(0.9, 2.5), minf(clear.size.x, clear.size.y) - 0.2)
			var p := clear.position + Vector2(rng.randf_range(w * 0.5, clear.size.x - w * 0.5), rng.randf_range(w * 0.5, clear.size.y - w * 0.5))
			_decal(holder, "grime_patch", Gen.at(Vector3(p.x, FLOOR + 0.04, p.y), rng.randf_range(0, 360)), Vector3(w, 0.5, w), 0.75)
		if room.recipe in ["er", "ward"]:
			var p := clear.get_center() + Vector2(rng.randf_range(-1.5, 1.5), rng.randf_range(-1.0, 1.0))
			_decal(holder, "blood_pool", Gen.at(Vector3(p.x, FLOOR + 0.04, p.y), rng.randf_range(0, 360)), Vector3(1.4, 0.5, 1.4), 0.88)
			_decal(holder, "blood_smear", Gen.at(Vector3(p.x - 1.3, FLOOR + 0.04, p.y + 0.4), 100), Vector3(1.5, 0.5, 1.5), 0.86)
	# Water and rot down the solid stretches of the outside walls.
	var walls: Array = []
	for e: Dictionary in edges:
		if not _exterior(e):
			continue
		var cuts: Array = openings.filter(func(o): return o.edge == e)
		cuts.sort_custom(func(a, b): return a.lo < b.lo)
		var from: float = e.lo + 0.2
		for o: Dictionary in cuts:
			if o.lo - from > 1.1:
				walls.append([e, from, o.lo])
			from = o.hi
		if e.hi - 0.2 - from > 1.1:
			walls.append([e, from, e.hi - 0.2])
	var wanted := mini(walls.size(), 4 + int(root.footprint.size.x / 8.0))
	for i in wanted:
		var pick: Array = walls.pop_at(rng.randi() % walls.size())
		var e: Dictionary = pick[0]
		var out_sign := -1.0 if e.low == "" else 1.0
		var n := Vector3(0, 0, out_sign) if e.axis == "x" else Vector3(out_sign, 0, 0)
		var w := minf(rng.randf_range(0.9, 2.4), pick[2] - pick[1])
		var u := rng.randf_range(pick[1] + w * 0.5, pick[2] - w * 0.5)
		var tall := minf(rng.randf_range(1.6, 2.6), spec.h - 0.2)
		var pos := Vector3(u, spec.h - tall * 0.5, e.at) if e.axis == "x" else Vector3(e.at, spec.h - tall * 0.5, u)
		pos += n * (EXT_T * 0.5)
		var down := Vector3.DOWN
		var basis := Basis(n.cross(down), n, down)
		_decal(holder, ["streaks", "drips", "drips_b", "leak_stain"][i % 4], Transform3D(basis, pos), Vector3(w, 0.2, tall), 0.82)

## The building's name painted over the first outside door of its front room.
func _sign() -> void:
	if not spec.has("sign"):
		return
	for o: Dictionary in openings:
		var e: Dictionary = o.edge
		if o.a != spec.sign_room or not _exterior(e) or o.kind == "window":
			continue
		var out_sign := -1.0 if e.low == "" else 1.0
		var n := Vector3(0, 0, out_sign) if e.axis == "x" else Vector3(out_sign, 0, 0)
		var u: float = (o.lo + o.hi) * 0.5
		var y := minf(spec.h - 0.28, 2.75 if o.kind != "dock" else 4.4)
		var pos := Vector3(u, y, e.at) if e.axis == "x" else Vector3(e.at, y, u)
		var s: Label3D = (load(Gen.MAP + "map_sign.gd") as GDScript).new()
		s.text = spec.sign
		s.pixel_size = 0.004
		s.font_size = 64
		s.modulate = Color(0.16, 0.13, 0.1)
		s.outline_size = 0
		s.plate = "siding_yellow"
		if Timber.is_timber(spec):
			s.modulate = Color(0.74, 0.68, 0.52)
			s.plate = "pbr_planks_dark@weathered"
		var width := clampf(spec.sign.length() * 0.14, 2.0, 6.0)
		s.plate_size = Vector2(width, 0.42)
		s.pixel_size = minf(0.0045, width / (spec.sign.length() * 36.0))
		s.visibility_range_end = 60.0
		s.transform = Transform3D(Basis(Vector3.UP.cross(n), Vector3.UP, n), pos + n * (EXT_T * 0.5 + 0.06))
		Gen.node(root, s, "NameSign")
		return
