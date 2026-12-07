extends "res://tools/maps/everglades/shells.gd"
## Multi-storey buildings with flat roofs, built on the Everglades shell builder
## (which the Everglades and terminal maps also use, so it is extended, not edited).
##
## A building spec, in WORLD x/z metres (the building node sits at the origin):
##   {title, map_title, wall, inner, floor, roof, levels, stairs, ruin_windows,
##    tall (interior walls rise to the taller room), no_roof, story}
## level:  {y, h, rooms, doors, win: [width, sill, head, spacing, glass chance] or [],
##          holes: [Rect2]}
## room:   {id: [x0, z0, x1, z1, recipe, options]} as in everglades/specs.gd, plus
##   recipe "void": the upper part of a double-height room below; walls only.
##   options: open_top (no ceiling), mess ["papers", "collapse", "overgrown",
##            "flood", "mould", "cables", "blood"], light "core"/"service"/"dim",
##            w: [[x0, z0, x1, z1, kind]] built cover along X or Z, in WORLD metres:
##               "low" a concrete wall, "counter" a panelled counter, "screen" a
##               half-glazed office partition, "blast" a chest-high test barrier,
##            p: [Vector2] structural columns.
## furniture side "A": [kind, "A", Vector2 world position, yaw].
## doors:  as in everglades, but the fraction may be {"at": world coordinate along
##         the wall}; kind "merge" removes the whole shared wall, "wide" is a tall
##         framed opening (default head 4.2), "observe" a long glazed window.
## stairs: {level, x, z, dir: Vector2, rise}: a switchback from that level up, whose
##         near corner is (x, z) and which runs along dir; the second lane lies to
##         dir's right. Footprint 8.2 along dir by 4.2 across.

const Realism := preload("res://tools/maps/eidolon/realism.gd")

const OWN_LIGHTS := {
	"fluor": [Color(0.908, 0.938, 0.808), 0.6, "light_ceiling", 1.0],
	"warm": [Color(1.0, 0.85, 0.65), 0.5, "light_ceiling", 1.0],
	"red": [Color(1.0, 0.3, 0.18), 0.8, "light_emergency", 1.0],
	"off": [Color.BLACK, 0.0, "light_ceiling_off", 1.0],
	# the flickering east ring
	"service": [Color(0.868, 0.95, 0.868), 0.7, "light_ceiling", 0.7],
	# the live core: cold clinical light
	"core": [Color(0.6, 1.0, 0.8), 0.75, "light_ceiling", 0.8],
	"dim": [Color(0.75, 0.95, 0.85), 0.6, "light_ceiling", 0.4],
}

const STAIR_RUN := 4.6
const STAIR_LAND := 1.8
const LANE := 2.0
const SPINE := 0.2

var bspec: Dictionary
var level_i := 0
var level_y := 0.0
var holder: Node3D
var sections: Dictionary = {}
var mess := MeshKit.new()
## Extra baked geometry added by the caller before the mesh is saved: Callable(shell).
var fixtures: Array = []
## Kit rooms (realism.gd): light fittings [Vector2, live] and dropped ceiling cells per room.
var kit_fixtures: Dictionary = {}
## Per kit room: where its emergency lamps and caged wall lamps shine from (realism.gd).
var kit_emergency: Dictionary = {}
var kit_caged: Dictionary = {}
var kit_broken: Dictionary = {}

func build(key: String, s: Dictionary) -> void:
	name_ = key
	bspec = s
	rng.seed = hash(key)
	shell = Gen.Shell.new()
	root = (load(Gen.MAP + "map_building.gd") as GDScript).new()
	root.name = String(s.title).validate_node_name()
	root.map_title = s.get("map_title", s.title)
	var foot := Rect2()
	var first := true
	for level: Dictionary in s.levels:
		for r: Array in level.rooms.values():
			var rect := Rect2(r[0], r[1], r[2] - r[0], r[3] - r[1])
			foot = rect if first else foot.merge(rect)
			first = false
	root.footprint = foot
	for i in s.levels.size():
		_build_level(i)
	_roofs_flat()
	for st: Dictionary in s.get("stairs", []):
		_stair(st)
	for f: Callable in fixtures:
		f.call(self)
	shell.finish(root, out_root + "meshes/eidolon_%s_mesh.res" % name_)
	if not mess.is_empty():
		var clutter := Gen.Shell.new()
		clutter.mk = mess
		clutter.finish(root, out_root + "meshes/eidolon_%s_mess.res" % name_, "Mess", false)
		(root.get_node("Mess") as MeshInstance3D).visibility_range_end = 130.0
	_occluder()
	var lm := Gen.group(root, "Landmarks")
	var c := foot.get_center()
	Gen.piece(lm, "map_landmark", "Centre", Gen.at(Vector3(c.x, float(s.levels[0].y) + FLOOR, c.y)), {"id": "lm_" + name_})
	Gen.save_scene(root, out_root + "buildings/%s.tscn" % name_)
	root.free()

func _level_spec(i: int) -> Dictionary:
	var level: Dictionary = bspec.levels[i]
	return {"h": float(level.h), "wall": bspec.wall, "inner": bspec.get("inner", ""), "floor": bspec.floor, "doors": level.get("doors", []),
		"win": level.get("win", []), "pilasters": bspec.get("pilasters", 0.0), "ruin": false}

func _load_level(i: int) -> void:
	level_i = i
	var level: Dictionary = bspec.levels[i]
	level_y = level.y
	spec = _level_spec(i)
	rooms = {}
	edges = []
	openings = []
	for id: String in level.rooms:
		var r: Array = level.rooms[id]
		rooms[id] = {"rect": Rect2(r[0], r[1], r[2] - r[0], r[3] - r[1]), "recipe": r[4], "opts": r[5], "h": float(r[5].get("h", level.h))}
	Realism.assign(self)

func _build_level(i: int) -> void:
	_load_level(i)
	holder = Gen.group(root, "Level%d" % i)
	holder.position.y = level_y
	shell.push(Transform3D(Basis.IDENTITY, Vector3(0, level_y, 0)))
	_find_edges()
	_place_openings()
	_walls()
	Realism.linings(self)
	_floors_and_ceilings()
	_trim()
	_bands(i)
	shell.pop()
	_rooms()
	_doors_level()
	_decals_level()
	_mess_level()

## The slab edge between storeys, so a facade never shows a slot above the walls below.
func _bands(i: int) -> void:
	if i == 0:
		return
	var below: Dictionary = bspec.levels[i - 1]
	var drop: float = level_y - float(below.y) - float(below.h)
	for e: Dictionary in edges:
		if not _exterior(e):
			continue
		var top := -0.032 if e.axis == "x" else -0.022
		var b := _edge_box(e, e.lo + 0.001, e.hi - 0.001, -drop + 0.04, top, EXT_T + (0.07 if e.axis == "x" else 0.05))
		shell.box("concrete_dark", b[0], b[1])

# ------------------------------------------------------------------ openings

func _void(id: String) -> bool:
	return id != "" and rooms[id].recipe == "void"

func _place_openings() -> void:
	for d: Array in spec.doors:
		var a: String = d[0]
		var b: String = d[1]
		var kind: String = d[3]
		var width: float = d[4] if d.size() > 4 else (DOOR_W if kind in ["door", "open"] else 2.4)
		var along: float = float(d[2].at) if d[2] is Dictionary else NAN
		var pick: Dictionary = {}
		for e in edges:
			var fits := false
			if b in ["N", "S", "E", "W"]:
				fits = _exterior(e) and (e.low == a or e.high == a) and _side_of(e, a) == b
			else:
				fits = (e.low == a and e.high == b) or (e.low == b and e.high == a)
			if not fits:
				continue
			if not is_nan(along) and (along < e.lo or along > e.hi):
				continue
			if pick.is_empty() or e.hi - e.lo > pick.hi - pick.lo:
				pick = e
		if pick.is_empty():
			warnings.append("%s L%d: no wall for door %s/%s" % [name_, level_i, a, b])
			continue
		if kind == "merge":
			_add_opening(pick, pick.lo, pick.hi, kind, a, b)
			continue
		var margin := width * 0.5 + 0.2
		if pick.hi - pick.lo < margin * 2.0:
			width = maxf(0.9, pick.hi - pick.lo - 0.5)
			margin = width * 0.5 + 0.2
		var at: float = along if not is_nan(along) else lerpf(pick.lo, pick.hi, float(d[2]))
		var c := clampf(at, pick.lo + margin, pick.hi - margin)
		_add_opening(pick, c - width * 0.5, c + width * 0.5, kind, a, b, String(d[5]) if d.size() > 5 else "")
	var win: Array = spec.win
	for e in edges:
		var observe: bool = not _exterior(e) and (_void(e.low) != _void(e.high))
		if not observe and (not _exterior(e) or win.is_empty()):
			continue
		var room: String = e.low if e.low != "" else e.high
		var w: float = 3.0 if observe else win[0]
		var spacing: float = 3.8 if observe else win[3]
		var length: float = e.hi - e.lo
		var n := int((length - 0.8) / spacing)
		if length >= w + 1.0:
			n = maxi(n, 1)
		for i in n:
			var c: float = e.lo + length * (i + 0.5) / n
			var lo := c - w * 0.5
			var hi := c + w * 0.5
			if openings.any(func(o): return o.edge == e and o.lo < hi + 0.45 and o.hi > lo - 0.45):
				continue
			_add_opening(e, lo, hi, "observe" if observe else "window", room, "")

func _opening_trim(e: Dictionary, o: Dictionary, y0: float, y1: float, thick: float, mat: String, preset: String, ext: bool) -> void:
	var kind: String = o.kind
	# an opening between rooms of different heights keeps the wall above the lower ceiling
	if not ext and kind in ["merge", "gap"]:
		var low := minf(rooms[e.low].h, rooms[e.high].h)
		if low < y1 - 0.2:
			_segment(e, o.lo, o.hi, low + 0.012, y1, thick, mat, preset, ext)
			return
	if kind == "merge":
		return
	if kind == "wide":
		var top := minf(4.2, minf(spec.h if ext else minf(rooms[e.low].h, rooms[e.high].h), y1) - 0.3)
		_segment(e, o.lo, o.hi, top, y1, thick, mat, preset, ext)
		for part: Array in [[o.lo, o.lo + 0.09], [o.hi - 0.09, o.hi]]:
			var jamb := _edge_box(e, part[0], part[1], 0.07, top - 0.01, thick + 0.05)
			shell.box("metal_olive", jamb[0], jamb[1])
		var lintel := _edge_box(e, o.lo - 0.1, o.hi + 0.1, top - 0.02, top + 0.16, thick + 0.07)
		shell.box("metal_olive", lintel[0], lintel[1])
		return
	if kind != "window" and kind != "observe":
		super._opening_trim(e, o, y0, y1, thick, mat, preset, ext)
		return
	var win: Array = spec.win
	var sill: float = 0.9 if kind == "observe" else win[1]
	var head: float = minf(spec.h - 0.2, 2.7 if kind == "observe" else win[2])
	_segment(e, o.lo, o.hi, y0, sill, thick, mat, preset, ext)
	_segment(e, o.lo, o.hi, head, y1, thick, mat, preset, ext)
	var frame := "metal_black"
	var parts := [[o.lo, o.hi, sill, sill + 0.07], [o.lo, o.hi, head - 0.07, head], [o.lo, o.lo + 0.07, sill + 0.07, head - 0.07], [o.hi - 0.07, o.hi, sill + 0.07, head - 0.07]]
	var panes := maxi(1, roundi((o.hi - o.lo) / 1.15))
	for i in range(1, panes):
		var u := lerpf(o.lo, o.hi, float(i) / panes)
		parts.append([u - 0.025, u + 0.025, sill + 0.07, head - 0.07])
	for part: Array in parts:
		var f := _edge_box(e, part[0], part[1], part[2], part[3], thick + (0.04 if part[1] - part[0] > 0.1 else 0.02))
		shell.box(frame, f[0], f[1])
	var glazed: float = 1.0 if kind == "observe" else float(win[4])
	for i in panes:
		var lo := lerpf(o.lo, o.hi, float(i) / panes) + 0.05
		var hi := lerpf(o.lo, o.hi, float(i + 1) / panes) - 0.05
		var roll := rng.randf()
		if roll < glazed:
			var pane := _edge_box(e, lo, hi, sill + 0.08, head - 0.08, 0.014)
			shell.box("glass_dirty" if roll < glazed * 0.6 else "glass_blue", pane[0], pane[1])
		else:
			# a jagged remnant along the foot of a smashed pane
			var shard := _edge_box(e, lo, lerpf(lo, hi, rng.randf_range(0.3, 0.8)), sill + 0.08, sill + rng.randf_range(0.14, 0.4), 0.014)
			shell.box("glass_dirty", shard[0], shard[1])
	# One invisible-free barrier per window: the frame keeps bodies in even when smashed.
	var block := _edge_box(e, o.lo, o.hi, sill, head, 0.06)
	shell.collide("sheet", block[0], block[1])

func _wall_height(e: Dictionary) -> float:
	if _exterior(e):
		return spec.h
	if bspec.get("tall", false):
		return maxf(rooms[e.low].h, rooms[e.high].h)
	return spec.h

## Exterior walls of a tall underground room rise with it.
func _segment(e: Dictionary, u0: float, u1: float, y0: float, y1: float, thick: float, mat: String, preset: String, ext: bool) -> void:
	if ext and bspec.get("tall", false) and absf(y1 - (spec.h + (0.06 if e.axis == "x" else 0.05))) < 0.001:
		var room: String = e.low if e.low != "" else e.high
		y1 += rooms[room].h - spec.h
	super._segment(e, u0, u1, y0, y1, thick, mat, preset, ext)

func _occlude(c: Vector3, size: Vector3) -> void:
	super._occlude(shell.mk.xform * c, size)

# ------------------------------------------------------------------ floors and roofs

## `r` minus every rect in `cuts`.
static func minus(r: Rect2, cuts: Array) -> Array:
	var out: Array = [r]
	for c: Rect2 in cuts:
		var next: Array = []
		for p: Rect2 in out:
			var i := p.intersection(c)
			if i.size.x < 0.01 or i.size.y < 0.01:
				next.append(p)
				continue
			for q: Rect2 in [Rect2(p.position.x, p.position.y, p.size.x, i.position.y - p.position.y),
					Rect2(p.position.x, i.end.y, p.size.x, p.end.y - i.end.y),
					Rect2(p.position.x, i.position.y, i.position.x - p.position.x, i.size.y),
					Rect2(i.end.x, i.position.y, p.end.x - i.end.x, i.size.y)]:
				if q.size.x > 0.01 and q.size.y > 0.01:
					next.append(q)
		out = next
	return out

static func stair_hole(st: Dictionary) -> Rect2:
	var d: Vector2 = st.dir
	var right := Vector2(-d.y, d.x)
	var a := Vector2(st.x, st.z) + d * STAIR_LAND
	var b := Vector2(st.x, st.z) + d * (STAIR_LAND * 2.0 + STAIR_RUN) + right * (LANE * 2.0 + SPINE)
	return Rect2(a, Vector2.ZERO).expand(b)

static func stair_rect(st: Dictionary) -> Rect2:
	var d: Vector2 = st.dir
	var right := Vector2(-d.y, d.x)
	var a := Vector2(st.x, st.z)
	return Rect2(a, Vector2.ZERO).expand(a + d * (STAIR_LAND * 2.0 + STAIR_RUN) + right * (LANE * 2.0 + SPINE))

func _holes(i: int) -> Array:
	if i >= bspec.levels.size():
		return []
	var out: Array = (bspec.levels[i].get("holes", []) as Array).duplicate()
	for st: Dictionary in bspec.get("stairs", []):
		if int(st.level) == i - 1:
			out.append(stair_hole(st))
	return out

func _floors_and_ceilings() -> void:
	for id: String in rooms:
		var room: Dictionary = rooms[id]
		if room.recipe == "void":
			continue
		var floor_mat: String = room.opts.get("floor", spec.floor)
		var wood := floor_mat in ["wood_floor", "plywood", "wood", "carpet", "carpet_red"]
		floor_mat = Realism.floor_key(self, id, floor_mat)
		for p: Rect2 in minus(room.rect, _holes(level_i)):
			var c := p.get_center()
			shell.solid(floor_mat, Vector3(c.x, -0.07, c.y), Vector3(p.size.x, 0.26, p.size.y), "floor_wood" if wood else "floor")
		if room.opts.get("open_top", false):
			continue
		var h: float = room.h
		var cuts := _holes(level_i + 1)
		for p: Rect2 in minus(room.rect, cuts):
			var c := p.get_center()
			shell.solid(Realism.slab_key(self, id, bspec.get("ceiling", "plaster")), Vector3(c.x, h + 0.055, c.y), Vector3(p.size.x, 0.1, p.size.y), "floor_wood")

## Flat roofs wherever nothing stands on a room, with a parapet along open edges and a
## few pieces of rooftop plant.
func _roofs_flat() -> void:
	if bspec.get("no_roof", false):
		return
	var plant := Gen.group(root, "RoofPlant")
	var count := 0
	var taken: Array = []   # rooftop plant keeps clear of other plant
	for i in bspec.levels.size():
		_load_level(i)
		_find_edges()
		var above: Array = []
		if i + 1 < bspec.levels.size():
			for r: Array in bspec.levels[i + 1].rooms.values():
				above.append(Rect2(r[0], r[1], r[2] - r[0], r[3] - r[1]))
		for id: String in rooms:
			var room: Dictionary = rooms[id]
			if room.opts.get("open_top", false):
				continue
			var top: float = level_y + float(room.h)
			for p: Rect2 in minus(room.rect, above):
				var c := p.get_center()
				shell.solid(bspec.get("roof", "roof_felt"), Vector3(c.x, top + 0.2, c.y), Vector3(p.size.x, 0.18, p.size.y), "floor")
				if p.size.x > 9.0 and p.size.y > 9.0 and not bspec.get("bare_roof", false):
					for k in 1 + int(p.get_area() / 420.0):
						var at := Vector2(rng.randf_range(p.position.x + 2.5, p.end.x - 2.5), rng.randf_range(p.position.y + 2.5, p.end.y - 2.5))
						if taken.any(func(q: Vector3): return Vector2(q.x - at.x, q.z - at.y).length() < 3.4 and absf(q.y - top) < 0.5):
							continue
						taken.append(Vector3(at.x, top, at.y))
						count += 1
						var kind: String = ["hvac", "hvac", "exterior_air_conditioner", "ventilation_duct", "satellite_dish"][rng.randi() % 5]
						Gen.piece(plant, "map_prop", "Plant%d" % count, Gen.at(Vector3(at.x, top + 0.29, at.y), 90.0 * (rng.randi() % 4) + rng.randf_range(-4, 4)), {"kind": kind, "solid": true})
		if bspec.get("bare_roof", false):
			continue
		for e: Dictionary in edges:
			if not _exterior(e):
				continue
			var room: String = e.low if e.low != "" else e.high
			var inward := -1.0 if e.low != "" else 1.0
			var probe: float = e.at + inward * 0.4
			var spans: Array = [[e.lo, e.hi]]
			for r: Rect2 in above:
				var across_lo := r.position.y if e.axis == "x" else r.position.x
				var across_hi := r.end.y if e.axis == "x" else r.end.x
				if probe < across_lo or probe > across_hi:
					continue
				var lo := r.position.x if e.axis == "x" else r.position.y
				var hi := r.end.x if e.axis == "x" else r.end.y
				var next: Array = []
				for s: Array in spans:
					if hi <= s[0] or lo >= s[1]:
						next.append(s)
						continue
					if lo > s[0] + 0.05:
						next.append([s[0], lo])
					if hi < s[1] - 0.05:
						next.append([hi, s[1]])
				spans = next
			var base: float = level_y + float(rooms[room].h) + 0.07
			var tall := 0.9 + (0.012 if e.axis == "x" else 0.0)
			for s: Array in spans:
				if s[1] - s[0] < 0.4:
					continue
				var b := _edge_box(e, s[0], s[1], base, base + tall, 0.34 if e.axis == "x" else 0.32)
				shell.solid(spec.wall, b[0], b[1], "masonry")
				var cap := _edge_box(e, s[0] + 0.02, s[1] - 0.02, base + tall, base + tall + 0.07, 0.44)
				shell.box("concrete_dark", cap[0], cap[1])

# ------------------------------------------------------------------ stairs

## A switchback stair: smooth ramps carry the body and the navmesh, treads are drawn.
func _stair(st: Dictionary) -> void:
	var level: Dictionary = bspec.levels[int(st.level)]
	var y0: float = float(level.y) + FLOOR
	var rise: float = st.rise
	var d: Vector2 = st.dir
	var u := Vector3(d.x, 0, d.y)
	var v := Vector3(-d.y, 0, d.x)
	shell.push(Transform3D(Basis(u, Vector3.UP, v), Vector3(st.x, y0, st.z)))
	var half := rise * 0.5
	var width := LANE * 2.0 + SPINE
	var angle := rad_to_deg(atan2(half, STAIR_RUN))
	var length := Vector2(STAIR_RUN, half).length()
	for lane in 2:
		var cz := LANE * 0.5 if lane == 0 else LANE * 1.5 + SPINE
		var up := lane == 0
		var base := 0.0 if up else half
		var mid := Vector3(STAIR_LAND + STAIR_RUN * 0.5, base + half * 0.5, cz)
		var tilt := angle if up else -angle
		var normal := Basis.from_euler(Vector3(0, 0, deg_to_rad(tilt))).y
		shell.collide("floor", mid - normal * 0.1, Vector3(length + 0.04, 0.2, LANE), Vector3(0, 0, tilt))
		shell.box("concrete_dark", mid - normal * 0.2, Vector3(length, 0.14, LANE - 0.06), Vector3(0, 0, tilt))
		var steps := int(ceil(half / 0.18))
		for i in steps:
			var run := STAIR_RUN / steps
			var along := STAIR_LAND + (i + 0.5) * run if up else STAIR_LAND + STAIR_RUN - (i + 0.5) * run
			var h := base + (i + 0.5) * half / steps
			shell.box("concrete", Vector3(along, h - 0.045, cz), Vector3(run + 0.02, 0.09, LANE - 0.1))
		# handrail on the open side of each flight
		var side := 0.04 if lane == 0 else width - 0.04
		shell.box("metal_black", mid + Vector3(0, 0.98, side - cz), Vector3(length, 0.05, 0.05), Vector3(0, 0, tilt))
	# the half landing
	shell.solid("concrete", Vector3(STAIR_LAND * 1.5 + STAIR_RUN, half - 0.1, width * 0.5), Vector3(STAIR_LAND, 0.2, width), "floor")
	# the spine wall between the flights
	shell.solid("concrete_panel", Vector3(STAIR_LAND + STAIR_RUN * 0.5, (rise + 1.0) * 0.5 - 0.01, LANE + SPINE * 0.5), Vector3(STAIR_RUN, rise + 1.0, SPINE - 0.01), "partition")
	# guard rails round the opening on the floor above
	var top := rise
	var rails := [
		[Vector3(STAIR_LAND - 0.04, top + 0.55, LANE * 0.5), Vector3(0.08, 1.1, LANE)],
		[Vector3(STAIR_LAND + (STAIR_RUN + STAIR_LAND) * 0.5, top + 0.55, -0.04), Vector3(STAIR_RUN + STAIR_LAND, 1.1, 0.08)],
		[Vector3(STAIR_LAND + (STAIR_RUN + STAIR_LAND) * 0.5, top + 0.55, width + 0.04), Vector3(STAIR_RUN + STAIR_LAND, 1.1, 0.08)],
		[Vector3(STAIR_LAND * 2.0 + STAIR_RUN + 0.04, top + 0.55, width * 0.5), Vector3(0.08, 1.1, width + 0.16)],
	]
	# a flight starting from this stair's top covers the first lane's opening
	var stacked: bool = bspec.stairs.any(func(o): return int(o.level) == int(st.level) + 1 and o.x == st.x and o.z == st.z)
	if stacked:
		rails.remove_at(0)
	for r: Array in rails:
		shell.collide("metal", r[0], r[1])
		var size: Vector3 = r[1]
		shell.box("metal_black", r[0] + Vector3(0, 0.5, 0), Vector3(size.x, 0.07, size.z))
		shell.box("metal_galv", r[0], Vector3(size.x if size.x < size.z else size.x, 0.05, size.z))
		var along_x := size.x > size.z
		var n := int((size.x if along_x else size.z) / 1.0) + 1
		for i in n + 1:
			var off := -0.5 + float(i) / n
			shell.box("metal_black", r[0] + (Vector3(off * (size.x - 0.07), 0, 0) if along_x else Vector3(0, 0, off * (size.z - 0.07))), Vector3(0.05, 1.1, 0.05))
	shell.pop()

# ------------------------------------------------------------------ rooms

func _keep_clear(tall: bool) -> Array:
	var out := super._keep_clear(tall)
	for st: Dictionary in bspec.get("stairs", []):
		if int(st.level) == level_i or int(st.level) == level_i - 1:
			out.append(stair_rect(st).grow(0.2))
	for r: Rect2 in bspec.levels[level_i].get("holes", []):
		out.append(r.grow(0.2))
	return out

func _place(id: String, item: Array, box: AABB, placed: Array, loose_fit: bool) -> Array:
	if item[1] == "A":
		var rect: Rect2 = rooms[id].rect
		var copy := item.duplicate()
		copy[1] = "C"
		copy[2] = (item[2] as Vector2) - rect.get_center()
		return super._place(id, copy, box, placed, loose_fit)
	return super._place(id, item, box, placed, loose_fit)

## Pieces are grouped into sections, each its own MapBuilding, so each merged
## interior mesh stays small enough for its draw distance.
func _section(rect: Rect2) -> Node3D:
	var c := rect.get_center()
	var key := "S%d_%d_%d" % [level_i, floori(c.x / 55.0), floori(c.y / 55.0)]
	if not sections.has(key):
		var sec: Node3D = (load(Gen.MAP + "map_building.gd") as GDScript).new()
		sec.map_title = ""
		Gen.node(holder, sec, key)
		sections[key] = sec
	return sections[key]

func _rooms() -> void:
	var placed: Array = []
	var light_i := level_i * 100
	var level_holder := holder
	for id: String in rooms:
		var room: Dictionary = rooms[id]
		if room.recipe == "void":
			continue
		var r: Rect2 = room.rect
		var sec := _section(r)
		var rooms_group := Gen.group(sec, "Rooms")
		var lights := Gen.group(sec, "Lights")
		var spawns := Gen.group(sec, "Spawns")
		var c := r.get_center()
		var centre := Vector3(c.x, FLOOR, c.y)
		# built cover goes in first, so furniture is placed round it
		for p: Vector2 in room.opts.get("p", []):
			_column(id, p, placed)
		for w: Array in room.opts.get("w", []):
			_cover_wall(id, w, placed)
		var n := Gen.piece(rooms_group, "map_room", "L%d%s" % [level_i, id.to_pascal_case()], Gen.at(centre), {"size": r.size, "recipe": room.recipe, "mood": Realism.mood(self, id), "thermal_kind": "storage" if room.recipe in ["storage", "supply", "warehouse"] else ""})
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
				if searchable or not item.size() > 4:
					warnings.append("%s L%d/%s: no room for %s" % [name_, level_i, id, kind])
				continue
			var p: Vector2 = spot[0]
			var y := 0.0
			if not loose and box.position.y <= 0.3 and box.position.z > -0.03 and item[1] != "C" and item[1] != "A":
				y = 1.15  # hangs on the wall
			var local := Vector3(p.x - c.x, y, p.y - c.y)
			var node_name := "%s%d" % [kind.get_slice("#", 0).to_pascal_case(), count]
			count += 1
			if loose:
				Gen.piece(n, "map_loose", node_name, Gen.at(local + Vector3(0, 0.05, 0), spot[1]), {"item": kind, "chance": float(item[item.size() - 1])})
				continue
			var has_cols: bool = not (Props.entry(kind).cols as Array).is_empty()
			if not free and has_cols:
				placed.append(_footprint(box, spot[1], p))
			var remat := Realism.room_wear(self, id) if Realism.is_kit(self, id) else ""
			if searchable:
				var meta: Array = item[item.size() - 1]
				Gen.piece(n, "map_container", node_name, Gen.at(local, spot[1]), {"kind": kind, "label": meta[0], "table": meta[1], "remat": remat})
			else:
				Gen.piece(n, "map_furniture", node_name, Gen.at(local, spot[1]), {"kind": kind, "solid": kind != "privacy_curtain", "remat": remat})
		var light: String = room.opts.get("light", "")
		if light != "":
			light_i += 1
			_light(n, lights, id, light, light_i)
		if Realism.is_kit(self, id):
			Realism.dress(self, id, placed, n)
			Realism.practicals(self, id, lights)
		for s: Array in room.opts.get("spawns", []):
			_spawn_at(spawns, id, s, placed)
	holder = level_holder

# ------------------------------------------------------------------ built cover

## Whether built cover with this footprint may stand in the room: inside it, clear of
## doorways and stairs.
func _may_build(id: String, fp: Rect2, what: String) -> bool:
	if not (rooms[id].rect as Rect2).grow(-0.05).encloses(fp):
		warnings.append("%s L%d/%s: %s leaves the room %s" % [name_, level_i, id, what, fp])
		return false
	if _keep_clear(false).any(func(r): return (r as Rect2).intersects(fp)):
		warnings.append("%s L%d/%s: %s blocks a doorway or stair %s" % [name_, level_i, id, what, fp])
		return false
	return true

func _column(id: String, p: Vector2, placed: Array) -> void:
	var fp := Rect2(p - Vector2(0.4, 0.4), Vector2(0.8, 0.8))
	if not _may_build(id, fp, "column"):
		return
	var h: float = rooms[id].h
	shell.solid(Realism.mat(self, id, "concrete_panel"), Vector3(p.x, level_y + h * 0.5 + 0.02, p.y), Vector3(0.6, h, 0.6), "masonry")
	# a scuffed shoe round the foot, proud of the shaft
	shell.box(Realism.mat(self, id, "concrete_dark"), Vector3(p.x, level_y + 0.2, p.y), Vector3(0.72, 0.36, 0.72))
	placed.append(fp)

func _cover_wall(id: String, w: Array, placed: Array) -> void:
	var a := Vector2(w[0], w[1])
	var b := Vector2(w[2], w[3])
	var kind: String = w[4]
	var along_x := absf(b.x - a.x) > absf(b.y - a.y)
	var thick: float = {"low": 0.3, "counter": 0.6, "screen": 0.12, "blast": 0.4}[kind]
	var tall: float = {"low": 1.2, "counter": 1.08, "screen": 1.12, "blast": 1.45}[kind]
	var lo := minf(a.x, b.x) if along_x else minf(a.y, b.y)
	var hi := maxf(a.x, b.x) if along_x else maxf(a.y, b.y)
	var across := a.y if along_x else a.x
	var length := hi - lo
	var mid := (lo + hi) * 0.5
	var fp := Rect2(lo, across - thick * 0.5, length, thick) if along_x else Rect2(across - thick * 0.5, lo, thick, length)
	if not _may_build(id, fp, kind + " wall"):
		return
	var at := func(u: float, y: float) -> Vector3: return Vector3(u, level_y + y, across) if along_x else Vector3(across, level_y + y, u)
	var size := func(l: float, h: float, t: float) -> Vector3: return Vector3(l, h, t) if along_x else Vector3(t, h, l)
	# walls along Z stop a hair lower, so crossing tops never share a plane
	var top := FLOOR + tall - (0.0 if along_x else 0.008)
	match kind:
		"low":
			shell.solid(Realism.mat(self, id, "concrete_panel"), at.call(mid, top * 0.5), size.call(length, top, thick), "masonry")
			shell.box(Realism.mat(self, id, "concrete_dark"), at.call(mid, top + 0.03), size.call(length + 0.04, 0.06, thick + 0.06))
		"counter":
			shell.solid(Realism.mat(self, id, "wood_dark"), at.call(mid, top * 0.5), size.call(length, top, thick), "plank")
			shell.box(Realism.mat(self, id, "metal_galv"), at.call(mid, top + 0.025), size.call(length + 0.06, 0.05, thick + 0.12))
		"blast":
			shell.solid(Realism.mat(self, id, "concrete"), at.call(mid, top * 0.5), size.call(length, top, thick), "masonry")
			shell.box(Realism.mat(self, id, "warning_stripe"), at.call(mid, top - 0.14), size.call(length - 0.1, 0.16, thick + 0.016))
		"screen":
			shell.solid(Realism.mat(self, id, "metal_grey"), at.call(mid, top * 0.5), size.call(length, top, thick), "partition")
			var panes := maxi(1, roundi(length / 1.3))
			for i in panes + 1:
				var u := clampf(lo + length * i / panes, lo + 0.03, hi - 0.03)
				shell.box(Realism.mat(self, id, "metal_black"), at.call(u, top + 0.5), size.call(0.06, 1.0, thick - 0.03))
			shell.box(Realism.mat(self, id, "metal_black"), at.call(mid, top + 1.03), size.call(length, 0.06, thick - 0.02))
			for i in panes:
				if rng.randf() < 0.38:
					continue   # smashed out
				var u := lo + length * (i + 0.5) / panes
				shell.solid(Realism.mat(self, id, "glass_dirty"), at.call(u, top + 0.5), size.call(length / panes - 0.08, 0.99, 0.02), "sheet")
	placed.append(fp)

## spawn: [kinds, chance, rest, Vector2 world position, squad id]
func _spawn_at(group_: Node3D, id: String, s: Array, placed: Array) -> void:
	var clear := _clear_rect(id).grow(-0.5)
	var centre: Vector2 = s[3]
	var keep := _keep_clear(true)
	for ring in 30:
		for k in maxi(1, ring * 6):
			var p := centre + Vector2.from_angle(TAU * k / maxi(1, ring * 6) + 0.6) * ring * 0.35
			var fp := Rect2(p - Vector2(0.6, 0.6), Vector2(1.2, 1.2))
			if clear.encloses(fp) and not placed.any(func(r): return (r as Rect2).intersects(fp)) and not keep.any(func(r): return (r as Rect2).intersects(fp)):
				var node_name := "L%d%sSpawn%d" % [level_i, id.to_pascal_case(), group_.get_child_count()]
				Gen.piece(group_, "map_spawn", node_name, Gen.at(Vector3(p.x, FLOOR, p.y)), {"kinds": PackedStringArray(s[0]), "chance": float(s[1]), "rest": bool(s[2]), "area": name_, "squad_id": String(s[4]) if s.size() > 4 else ""})
				return
	warnings.append("%s/%s: no room for a spawn" % [name_, id])

## Lights on a grid. In dim and failing circuits most fittings hang dead.
func _light(room_node: Node3D, lights: Node3D, id: String, kind: String, i: int) -> void:
	var room: Dictionary = rooms[id]
	var r: Rect2 = room.rect
	var c := r.get_center()
	var def: Array = OWN_LIGHTS[kind]
	var h: float = room.h
	var grid: float = room.opts.get("grid", 12.0)
	var cols := maxi(1, roundi(r.size.x / grid))
	var rows := maxi(1, roundi(r.size.y / grid))
	var count := cols * rows
	var clear := _clear_rect(id)
	for k in count:
		var off := Vector2((k % cols + 0.5) / cols - 0.5, (k / cols + 0.5) / rows - 0.5) * r.size
		var at := c + off
		if _holes(level_i + 1).any(func(q): return (q as Rect2).grow(0.8).has_point(at)):
			continue
		var fixture_box: AABB = Props.entry(def[2]).mesh.get_aabb()
		var fy := h - FLOOR - fixture_box.end.y - 0.001
		var live: bool = kind != "off" and float(posmod(i * 13 + k * 29, 101)) / 101.0 < float(def[3]) * float(room.opts.get("lit", 1.0))
		# every lit room keeps at least one working fitting
		if kind != "off" and k == count / 2:
			live = true
		var kit := Realism.is_kit(self, id)
		if kit:
			# a kit fitting (realism.gd), and the lamp hangs under the kit ceiling
			if not kit_fixtures.has(id):
				kit_fixtures[id] = []
			kit_fixtures[id].append([at, live])
		else:
			Gen.piece(room_node, "map_furniture", "Fixture%d" % k, Gen.at(Vector3(off.x, fy, off.y)), {"kind": def[2] if live else "light_ceiling_off", "solid": false})
		if not live:
			continue
		var l := OmniLight3D.new()
		l.light_color = def[0]
		l.light_energy = def[1] * float(room.opts.get("gain", 1.0))
		l.omni_range = clampf(grid * 0.95, 6.0, 13.0)
		l.omni_attenuation = 1.2
		if kit:
			# the finish's lighting identity: colour, strength, pool shape
			var lp := Realism.lamp(self, id, String(room.opts.get("light", "")), def[0], l.light_energy, grid, k)
			l.light_color = lp[0]
			l.light_energy = lp[1]
			l.omni_range = lp[2]
			l.omni_attenuation = lp[3]
		l.light_indirect_energy = 8.0
		l.distance_fade_enabled = true
		l.distance_fade_begin = 55.0
		l.distance_fade_length = 15.0
		l.distance_fade_shadow = 25.0
		l.shadow_enabled = false
		l.position = Vector3(at.x, Realism.light_y(self, id) if kit else h - 0.45, at.y)
		Gen.node(lights, l, "L%d%sLight%d" % [level_i, id.to_pascal_case(), k])
		if kind == "service" or (i + k) % 3 == 0:
			var f := Node.new()
			f.set_script(load("res://scripts/world/flicker.gd"))
			Gen.node(l, f, "Flicker")

func _doors_level() -> void:
	var group_ := Gen.group(holder, "Doors")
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
		var metal: bool = _exterior(e) or bspec.get("metal_doors", false)
		var props := {"width": o.hi - o.lo, "material": "metal" if metal else "wood", "open": rng.randf() < 0.4}
		if String(o.get("key", "")) != "":
			props["key_id"] = o.key
			props["open"] = false
			props["material"] = "metal"
		for side: String in [e.low, e.high]:
			if Realism.is_kit(self, side):
				props["kit_leaf"] = "security" if String(o.get("key", "")) != "" else rooms[side].opts.kit.get("leaf", Realism.finish(self, side).leaf)
				props["wear"] = Realism.room_wear(self, side)
				break
		Gen.piece(group_, "map_door", "Door%d" % i, xf, props)
		i += 1

# ------------------------------------------------------------------ decals and mess

func _decals_level() -> void:
	var group_ := Gen.group(holder, "Decals")
	Realism.grime(self, group_)
	for id: String in rooms:
		var room: Dictionary = rooms[id]
		if room.recipe == "void" or Realism.is_kit(self, id):
			continue
		var clear := _clear_rect(id)
		var marks: Array = room.opts.get("mess", [])
		var holes := _holes(level_i)
		for i in 1 + int(clear.get_area() / 130.0):
			var w := minf(rng.randf_range(1.2, 2.6), minf(clear.size.x, clear.size.y) - 0.1)
			var p := _random_in(clear.grow(-w * 0.5))
			if holes.any(func(q): return (q as Rect2).grow(1.0).has_point(p)):
				continue
			_decal(group_, "grime_patch", Gen.at(Vector3(p.x, FLOOR + 0.04, p.y), rng.randf_range(0, 360)), Vector3(w, 0.4, w), 0.75)
		if "blood" in marks:
			for i in 1 + int(clear.get_area() / 500.0):
				var p := _random_in(clear.grow(-1.6))
				_decal(group_, "blood_pool", Gen.at(Vector3(p.x, FLOOR + 0.04, p.y), rng.randf_range(0, 360)), Vector3(1.4, 0.4, 1.4), 0.87)
				_decal(group_, "blood_smear", Gen.at(Vector3(p.x - 1.2, FLOOR + 0.04, p.y + 0.3), rng.randf_range(60, 120)), Vector3(1.5, 0.4, 1.5), 0.85)
		# leaks, rot and mould down solid stretches of wall, seen from inside
		var walls: Array = []
		for e: Dictionary in edges:
			if e.low != id and e.high != id:
				continue
			var cuts: Array = openings.filter(func(o): return o.edge == e)
			cuts.sort_custom(func(a, b): return a.lo < b.lo)
			var from: float = e.lo + 0.3
			for o: Dictionary in cuts:
				if o.lo - from > 1.6:
					walls.append([e, from, o.lo - 0.2])
				from = o.hi + 0.2
			if e.hi - 0.3 - from > 1.6:
				walls.append([e, from, e.hi - 0.3])
		var wanted := int(clear.get_area() / (45.0 if "mould" in marks else 190.0)) + 1
		for i in mini(wanted, walls.size() * 3):
			var pick: Array = walls[rng.randi() % walls.size()]
			var e: Dictionary = pick[0]
			var side := -1.0 if e.low == id else 1.0
			var normal := Vector3(0, 0, side) if e.axis == "x" else Vector3(side, 0, 0)
			var thick := EXT_T if _exterior(e) else INT_T
			var w := minf(rng.randf_range(1.0, 2.5), pick[2] - pick[1])
			var u := rng.randf_range(pick[1] + w * 0.5, pick[2] - w * 0.5)
			var tall := minf(rng.randf_range(1.4, 2.6), room.h - 0.3)
			var pos := Vector3(u, room.h - tall * 0.5, e.at) if e.axis == "x" else Vector3(e.at, room.h - tall * 0.5, u)
			pos += normal * (thick * 0.5)
			var tex: String = ["leak_stain", "grime_patch"][i % 2] if "mould" in marks else ["streaks", "drips", "drips_b", "leak_stain"][i % 4]
			_decal(group_, tex, Transform3D(Basis(normal.cross(Vector3.DOWN), normal, Vector3.DOWN), pos), Vector3(w, 0.2, tall), 0.84)
	if level_i == 0 and bspec.get("facade_leaks", true):
		_facade(group_)

## Water and rot down the outside walls.
func _facade(group_: Node3D) -> void:
	var walls: Array = []
	for e: Dictionary in edges:
		if not _exterior(e):
			continue
		var cuts: Array = openings.filter(func(o): return o.edge == e)
		cuts.sort_custom(func(a, b): return a.lo < b.lo)
		var from: float = e.lo + 0.2
		for o: Dictionary in cuts:
			if o.lo - from > 1.0:
				walls.append([e, from, o.lo])
			from = o.hi
		if e.hi - 0.2 - from > 1.0:
			walls.append([e, from, e.hi - 0.2])
	var wanted := mini(walls.size(), 6 + int(root.footprint.size.x / 9.0))
	for i in wanted:
		var pick: Array = walls.pop_at(rng.randi() % walls.size())
		var e: Dictionary = pick[0]
		var side := -1.0 if e.low == "" else 1.0
		var normal := Vector3(0, 0, side) if e.axis == "x" else Vector3(side, 0, 0)
		var w := minf(rng.randf_range(1.0, 2.4), pick[2] - pick[1])
		var u := rng.randf_range(pick[1] + w * 0.5, pick[2] - w * 0.5)
		var tall := rng.randf_range(2.2, 4.0)
		var pos := Vector3(u, spec.h - tall * 0.5, e.at) if e.axis == "x" else Vector3(e.at, spec.h - tall * 0.5, u)
		pos += normal * (EXT_T * 0.5)
		_decal(group_, ["streaks", "drips", "drips_b", "leak_stain"][i % 4], Transform3D(Basis(normal.cross(Vector3.DOWN), normal, Vector3.DOWN), pos), Vector3(w, 0.2, tall), 0.82)

func _random_in(r: Rect2) -> Vector2:
	return Vector2(rng.randf_range(r.position.x, maxf(r.position.x, r.end.x)), rng.randf_range(r.position.y, maxf(r.position.y, r.end.y)))

## Loose flat litter, fallen ceilings, cables, moss and standing water. Visual only.
func _mess_level() -> void:
	for id: String in rooms:
		var room: Dictionary = rooms[id]
		var marks: Array = room.opts.get("mess", [])
		if Realism.is_kit(self, id):
			Realism.debris(self, id)
		if marks.is_empty():
			continue
		var clear := _clear_rect(id).grow(-0.4)
		var holes := _holes(level_i)
		var y := level_y + FLOOR
		var open := func(p: Vector2) -> bool: return not holes.any(func(q): return (q as Rect2).grow(0.6).has_point(p))
		if "papers" in marks:
			var spot := _random_in(clear)
			for i in int(clear.get_area() * 0.28):
				if i % 26 == 0:
					spot = _random_in(clear)
				var p := (spot + Vector2(rng.randfn(0.0, 1.1), rng.randfn(0.0, 1.1))).clamp(clear.position, clear.end)
				if not open.call(p):
					continue
				mess.box("paper", Vector3(p.x, y + 0.006 + rng.randf() * 0.012, p.y), Vector3(0.21, 0.003, 0.29), 0.0, Vector3(rng.randf_range(-2, 2), rng.randf_range(0, 360), rng.randf_range(-2, 2)))
		if "collapse" in marks:
			for k in 1 + int(clear.get_area() / 260.0):
				var at := _random_in(clear.grow(-2.0))
				if not open.call(at):
					continue
				var top: float = level_y + float(room.h)
				for i in 26:
					var p := at + Vector2(rng.randfn(0.0, 1.0), rng.randfn(0.0, 1.0))
					p = p.clamp(clear.position, clear.end)
					var hang := rng.randf_range(0.02, 0.7) if i % 3 == 0 else 0.03
					mess.box(Realism.mat(self, id, "plaster") if i % 4 else "cardboard", Vector3(p.x, top - hang, p.y), Vector3(0.58, 0.03, 0.58), 0.0, Vector3(rng.randf_range(-55, 55) if hang > 0.1 else 0.0, rng.randf_range(0, 360), rng.randf_range(-35, 35) if hang > 0.1 else 0.0))
				for i in 5:
					var p := (at + Vector2(rng.randfn(0.0, 0.8), rng.randfn(0.0, 0.8))).clamp(clear.position, clear.end)
					mess.tube(Realism.mat(self, id, "metal_galv"), Vector3(p.x, top, p.y), Vector3(p.x + rng.randf_range(-0.8, 0.8), top - rng.randf_range(0.5, 1.4), p.y + rng.randf_range(-0.8, 0.8)), 0.015, 0.015, 4)
				for i in 40:
					var p := (at + Vector2(rng.randfn(0.0, 1.2), rng.randfn(0.0, 1.2))).clamp(clear.position, clear.end)
					mess.box(Realism.mat(self, id, "plaster" if i % 3 else "concrete"), Vector3(p.x, y + 0.03 + rng.randf() * 0.03, p.y), Vector3(rng.randf_range(0.08, 0.5), rng.randf_range(0.03, 0.09), rng.randf_range(0.08, 0.5)), 0.0, Vector3(rng.randf_range(-12, 12), rng.randf_range(0, 360), rng.randf_range(-12, 12)))
		if "cables" in marks:
			var cable_mat := Realism.mat(self, id, "rubber")
			for k in int(clear.get_area() / 22.0):
				var p := _random_in(clear)
				if not open.call(p):
					continue
				var dir := rng.randf_range(0.0, TAU)
				var at := Vector3(p.x, y + 0.025 + rng.randf() * 0.02, p.y)
				for i in 6:
					dir += rng.randf_range(-0.9, 0.9)
					var q := Vector3(clampf(at.x + cos(dir) * 0.6, clear.position.x, clear.end.x), y + 0.025 + rng.randf() * 0.02, clampf(at.z + sin(dir) * 0.6, clear.position.y, clear.end.y))
					mess.tube(cable_mat, at, q, 0.025, 0.025, 4, false)
					at = q
		if "overgrown" in marks:
			for k in int(clear.get_area() / 14.0):
				var p := _random_in(clear)
				if not open.call(p):
					continue
				_moss(p, y, rng.randf_range(0.25, 1.1))
			for k in int(clear.get_area() / 55.0):
				var p := _random_in(clear)
				if not open.call(p):
					continue
				for i in 14:
					var q := p + Vector2(rng.randfn(0.0, 0.25), rng.randfn(0.0, 0.25))
					var tip := Vector3(q.x + rng.randf_range(-0.14, 0.14), y + rng.randf_range(0.14, 0.42), q.y + rng.randf_range(-0.14, 0.14))
					mess.poly("vegetation" if i % 3 else "vegetation_dark", [Vector3(q.x - 0.05, y, q.y), Vector3(q.x + 0.05, y, q.y), tip], Vector3(0, 0.2, 1))
					mess.poly("vegetation" if i % 3 else "vegetation_dark", [Vector3(q.x, y, q.y - 0.05), Vector3(q.x, y, q.y + 0.05), tip], Vector3(1, 0.2, 0))
			# roots and vines coming through the ceiling
			for k in int(clear.get_area() / 90.0):
				var p := _random_in(clear.grow(-0.5))
				var top: float = level_y + float(room.h)
				var at := Vector3(p.x, top, p.y)
				for i in 3 + rng.randi() % 4:
					var q := at + Vector3(rng.randf_range(-0.3, 0.3), -rng.randf_range(0.25, 0.55), rng.randf_range(-0.3, 0.3))
					q.y = maxf(q.y, y + 2.2)
					mess.tube("bark", at, q, 0.035 - i * 0.004, 0.03 - i * 0.004, 4, false)
					for j in 3:
						var leaf := q + Vector3(rng.randf_range(-0.25, 0.25), rng.randf_range(-0.15, 0.1), rng.randf_range(-0.25, 0.25))
						mess.poly("vegetation_dark", [leaf, leaf + Vector3(0.16, -0.04, 0.05), leaf + Vector3(0.05, -0.17, 0.12)], Vector3(0, 0.4, 1))
						mess.poly("vegetation_dark", [leaf, leaf + Vector3(0.16, -0.04, 0.05), leaf + Vector3(0.05, -0.17, 0.12)], Vector3(0, -0.4, -1))
					at = q
		if "flood" in marks:
			# ankle-deep standing water: seen, waded through, not swum in
			for p: Rect2 in minus(_clear_rect(id), holes):
				var a := p.position
				var b := p.end
				mess.quad("puddle", Vector3(a.x, y + 0.075, a.y), Vector3(b.x, y + 0.075, a.y), Vector3(b.x, y + 0.075, b.y), Vector3(a.x, y + 0.075, b.y), Vector3.UP)
			for i in int(clear.get_area() / 12.0):
				var p := _random_in(clear)
				var debris_mat: String = Realism.mat(self, id, ["cardboard", "plastic_white", "wood_dark", "rust"][rng.randi() % 4])
				mess.box(debris_mat, Vector3(p.x, y + 0.085, p.y), Vector3(rng.randf_range(0.08, 0.45), 0.025, rng.randf_range(0.08, 0.3)), 0.0, Vector3(0, rng.randf_range(0, 360), 0))

func _moss(p: Vector2, y: float, radius: float) -> void:
	var pts := []
	var sides := 7
	var lift := y + 0.008 + rng.randf() * 0.012
	for i in sides:
		var a := TAU * i / sides
		var rr := radius * rng.randf_range(0.5, 1.0)
		pts.append(Vector3(p.x + cos(a) * rr, lift, p.y + sin(a) * rr))
	mess.poly("vegetation_dark" if rng.randf() < 0.65 else "dirt", pts, Vector3.UP)
