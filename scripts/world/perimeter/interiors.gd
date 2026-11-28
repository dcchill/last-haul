class_name Interiors
extends RefCounted
## Room furnishing for the Outbreak Perimeter buildings. A room is a clear rect in
## the BuildingKit's local space. Recipes arrange furniture in functional groups: a
## sofa faces its TV, a chair sits at its desk, beds keep their heads on solid walls
## with their bedside furniture. Placement knows the room's doors and windows, and
## refuses anything that would cut a door off or leave a searchable prop out of reach.
## Static furniture merges into the building's interior mesh; loot furniture becomes
## searchable containers. Layout comes from a fixed seed per room, so the geography
## is identical every raid while container contents still roll.

## Walkability grid pitch, and the clearance a body needs around furniture and walls.
const CELL := 0.3
const BODY := 0.36
const WALL_MARGIN := 0.22
const OPP := {"n": "s", "s": "n", "e": "w", "w": "e"}
const ORDER := {"n": ["s", "e", "w", "n"], "s": ["n", "w", "e", "s"], "e": ["w", "n", "s", "e"], "w": ["e", "s", "n", "w"]}
## Height of the working surface, for things set down on furniture.
const SURFACE := {"desk": 0.77, "lab_bench": 0.96, "dining_table": 0.77, "conference_table": 0.78, "kitchen_counter": 0.93,
	"reception_desk": 1.15, "nurse_station": 1.15, "workbench": 0.93, "display_case": 1.1, "coffee_table": 0.43,
	"dresser": 0.9, "nightstand": 0.56, "checkout": 0.92, "medical_cart": 1.11}

## Share of searchable furniture kept per recipe; the rest is plain furniture.
const LOOT_KEEP := {"living": 0.6, "kitchen": 0.62, "kitchenette": 0.5, "bedroom": 0.62, "kids": 0.55, "bath": 0.55, "powder": 0.4,
	"laundry": 0.4, "closet": 0.35, "studio": 0.6, "office": 0.5, "office_cell": 0.34, "exec_cell": 0.6, "restroom": 0.3, "supply": 0.75, "storage": 0.8, "break": 0.7, "cubicles": 0.75}

var z: ZonePerimeter
var b: BuildingKit
var rect: Rect2
var y := 0.0
var door_wall := "s"
var door_at := 0.0
var door_w := 1.25
var rng := RandomNumberGenerator.new()
var recipe := ""
## Height of partitions added inside the room.
var wall_h := 2.8
## Footprints that nothing else may overlap (furniture and door clearances).
var placed: Array = []
## Everything placed: {kind, pos, rot, rect, loot, wall}.
var items: Array = []
## Openings by wall: doors {at, w}; windows Vector3(from, to, sill).
var doors: Array = []
var windows: Dictionary = {"n": [], "s": [], "e": [], "w": []}
var _free: Dictionary = {}
var _grid := PackedByteArray()
var _gw := 0
var _gh := 0

## rec: {rect: Rect2, door_wall, door_at} as produced by Arch.corridor_floor or by hand.
## With "auto": true the main door is taken from the walls already built around the rect.
static func make(zone: ZonePerimeter, kit: BuildingKit, rec: Dictionary, floor_y: float, seed_: int) -> Interiors:
	var f := Interiors.new()
	f.z = zone
	f.b = kit
	f.rect = rec.rect
	f.y = floor_y
	f.door_wall = String(rec.get("door_wall", "s"))
	f.door_at = float(rec.get("door_at", 1.0))
	f.door_w = float(rec.get("door_w", 1.25))
	f.rng.seed = seed_
	f.wall_h = float(rec.get("wall_h", 2.8))
	f._init_walls(bool(rec.get("auto", false)))
	if not rec.get("no_thermal", false):
		zone.add_thermal_room(kit, f.rect, floor_y, String(rec.get("kind", "")))
	for d in rec.get("extra_doors", []):
		f.add_door(String(d[0]), float(d[1]), float(d[2]))
	for k in rec.get("keep", []):
		f.reserve(k)
	zone.interior_rooms.append(f)
	return f

func _init_walls(auto: bool) -> void:
	for w in ["n", "s", "e", "w"]:
		_free[w] = [Vector2(0.05, _wall_len(w) - 0.05)]
	_gw = maxi(1, int(ceil(rect.size.x / CELL)))
	_gh = maxi(1, int(ceil(rect.size.y / CELL)))
	_grid.resize(_gw * _gh)
	_grid.fill(0)
	for j in _gh:
		for i in _gw:
			var c := _cell_center(i, j)
			if c.x - rect.position.x < WALL_MARGIN or rect.end.x - c.x < WALL_MARGIN or c.y - rect.position.y < WALL_MARGIN or rect.end.y - c.y < WALL_MARGIN:
				_grid[i + j * _gw] = 1
	if not auto:
		add_door(door_wall, door_at, door_w)
	_scan_openings()
	if auto and not doors.is_empty():
		var best: Dictionary = doors[0]
		for d in doors:
			if float(d.w) > float(best.w):
				best = d
		door_wall = best.wall
		door_at = best.at
		door_w = best.w

## Reads the doors and windows of the walls around this room from the kit.
func _scan_openings() -> void:
	for o in b.openings_log:
		if absf(float(o.y) - y) > 0.3:
			continue
		var w := ""
		var lo := 0.0
		if int(o.axis) == 0:
			lo = rect.position.x
			if absf(float(o.fixed) - rect.position.y) < 0.45:
				w = "n"
			elif absf(float(o.fixed) - rect.end.y) < 0.45:
				w = "s"
		else:
			lo = rect.position.y
			if absf(float(o.fixed) - rect.position.x) < 0.45:
				w = "w"
			elif absf(float(o.fixed) - rect.end.x) < 0.45:
				w = "e"
		if w == "":
			continue
		var a: float = float(o.a) - lo
		var c: float = float(o.b) - lo
		var l := _wall_len(w)
		if c <= 0.05 or a >= l - 0.05:
			continue
		if o.kind in ["window", "boarded"]:
			windows[w].append(Vector3(maxf(a, 0.0), minf(c, l), float(o.sill)))
		else:
			add_door(w, maxf(a, 0.0), minf(c, l) - maxf(a, 0.0))

## Takes an area out of the room: stairs, or a suite of smaller rooms.
func reserve(r: Rect2) -> void:
	placed.append(r)
	_mark(_grid, r.grow(-BODY + 0.02))

## Keeps an opening (door, gap, service window) and the floor in front of it clear.
func add_door(w: String, at: float, width: float) -> void:
	for d in doors:
		if d.wall == w and at < float(d.at) + float(d.w) - 0.1 and at + width > float(d.at) + 0.1:
			return
	doors.append({"wall": w, "at": at, "w": width})
	_cut(w, at - 0.3, at + width + 0.3)
	var perp := rect.size.y if w in ["n", "s"] else rect.size.x
	var depth := minf(0.85, perp * 0.42)
	var p := _wall_point(w, at + width * 0.5)
	var n := _normal(w)
	var c := p + n * depth * 0.5
	var along := Vector2(1, 0) if w in ["n", "s"] else Vector2(0, 1)
	var half := along * (width * 0.5 + 0.15) + Vector2(absf(along.y), absf(along.x)) * depth * 0.5
	placed.append(Rect2(c - half, half * 2.0))

func _wall_len(w: String) -> float:
	return rect.size.x if w in ["n", "s"] else rect.size.y

## The two walls meeting `w`.
func _adjacent(w: String) -> Array:
	return ["w", "e"] if w in ["n", "s"] else ["n", "s"]

func _cut(w: String, a: float, c: float) -> void:
	var out := []
	for s in _free[w]:
		if c <= s.x or a >= s.y:
			out.append(s)
			continue
		if a > s.x:
			out.append(Vector2(s.x, a))
		if c < s.y:
			out.append(Vector2(c, s.y))
	_free[w] = out

func _normal(w: String) -> Vector2:
	match w:
		"n": return Vector2(0, 1)
		"s": return Vector2(0, -1)
		"w": return Vector2(1, 0)
		_: return Vector2(-1, 0)

## Rotation that faces a prop's front (+z) away from wall `w`, into the room.
static func _rot(w: String) -> float:
	match w:
		"n": return 0.0
		"s": return 180.0
		"w": return 90.0
		_: return -90.0

## Point on wall `w` at offset `t` (x, z).
func _wall_point(w: String, t: float) -> Vector2:
	match w:
		"n": return Vector2(rect.position.x + t, rect.position.y)
		"s": return Vector2(rect.position.x + t, rect.end.y)
		"w": return Vector2(rect.position.x, rect.position.y + t)
		_: return Vector2(rect.end.x, rect.position.y + t)

func _fits(r: Rect2) -> bool:
	if not rect.grow(0.02).encloses(r):
		return false
	var t := r.grow(-0.01)
	for p in placed:
		if (p as Rect2).intersects(t):
			return false
	return true

static func _aabb(kind: String) -> AABB:
	return Props.entry(kind).mesh.get_aabb()

static func _turned(kind: String, rot: float) -> AABB:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(rot)), Vector3.ZERO) * _aabb(kind)

## Top-down footprint of a prop at a position and rotation.
static func footprint(kind: String, pos: Vector3, rot: float) -> Rect2:
	var a := _turned(kind, rot)
	return Rect2(pos.x + a.position.x, pos.z + a.position.z, a.size.x, a.size.z)

## True when a prop taller than a window's sill would stand in front of it.
func _covers_window(kind: String, r: Rect2) -> bool:
	var top := _aabb(kind).end.y
	for w in windows:
		for s in windows[w]:
			if top <= float(s.z) + 0.05:
				continue
			var near := false
			var lo := 0.0
			var hi := 0.0
			match w:
				"n":
					near = r.position.y - rect.position.y < 0.7
					lo = r.position.x - rect.position.x
					hi = r.end.x - rect.position.x
				"s":
					near = rect.end.y - r.end.y < 0.7
					lo = r.position.x - rect.position.x
					hi = r.end.x - rect.position.x
				"w":
					near = r.position.x - rect.position.x < 0.7
					lo = r.position.y - rect.position.y
					hi = r.end.y - rect.position.y
				_:
					near = rect.end.x - r.end.x < 0.7
					lo = r.position.y - rect.position.y
					hi = r.end.y - rect.position.y
			if near and hi > float(s.x) and lo < float(s.y):
				return true
	return false

# ------------------------------------------------------------------ walkability

func _cell_center(i: int, j: int) -> Vector2:
	return rect.position + Vector2((i + 0.5) * rect.size.x / _gw, (j + 0.5) * rect.size.y / _gh)

func _cell_of(p: Vector2) -> Vector2i:
	return Vector2i(clampi(int((p.x - rect.position.x) / rect.size.x * _gw), 0, _gw - 1), clampi(int((p.y - rect.position.y) / rect.size.y * _gh), 0, _gh - 1))

func _mark(g: PackedByteArray, r: Rect2) -> void:
	var gr := r.grow(BODY)
	var a := _cell_of(gr.position)
	var c := _cell_of(gr.end)
	for j in range(a.y, c.y + 1):
		for i in range(a.x, c.x + 1):
			if gr.has_point(_cell_center(i, j)):
				g[i + j * _gw] = 1

func _nearest_open(g: PackedByteArray, p: Vector2, reach := 4) -> int:
	var c := _cell_of(p)
	var best := -1
	var bd := INF
	for j in range(maxi(c.y - reach, 0), mini(c.y + reach + 1, _gh)):
		for i in range(maxi(c.x - reach, 0), mini(c.x + reach + 1, _gw)):
			if g[i + j * _gw] != 0:
				continue
			var d := _cell_center(i, j).distance_squared_to(p)
			if d < bd:
				bd = d
				best = i + j * _gw
	return best

## Flood from the first door: returns the grid with reached cells set to 2, or empty
## when a door is cut off from the others.
func _flood(g: PackedByteArray) -> PackedByteArray:
	var seeds: Array[int] = []
	for d in doors:
		var p := _wall_point(d.wall, float(d.at) + float(d.w) * 0.5) + _normal(d.wall) * 0.5
		var s := _nearest_open(g, p)
		if s < 0:
			return PackedByteArray()
		seeds.append(s)
	if seeds.is_empty():
		seeds.append(_nearest_open(g, rect.get_center(), maxi(_gw, _gh)))
		if seeds[0] < 0:
			return PackedByteArray()
	var out := g.duplicate()
	var stack := PackedInt32Array([seeds[0]])
	out[seeds[0]] = 2
	while not stack.is_empty():
		var k: int = stack[stack.size() - 1]
		stack.resize(stack.size() - 1)
		var i := k % _gw
		if i > 0 and out[k - 1] == 0:
			out[k - 1] = 2
			stack.append(k - 1)
		if i < _gw - 1 and out[k + 1] == 0:
			out[k + 1] = 2
			stack.append(k + 1)
		if k >= _gw and out[k - _gw] == 0:
			out[k - _gw] = 2
			stack.append(k - _gw)
		if k < _gw * (_gh - 1) and out[k + _gw] == 0:
			out[k + _gw] = 2
			stack.append(k + _gw)
	for s in seeds:
		if out[s] != 2:
			return PackedByteArray()
	return out

func _touches_reach(f: PackedByteArray, r: Rect2) -> bool:
	var gr := r.grow(BODY + CELL * 1.5)
	var a := _cell_of(gr.position)
	var c := _cell_of(gr.end)
	for j in range(a.y, c.y + 1):
		for i in range(a.x, c.x + 1):
			if f[i + j * _gw] == 2:
				return true
	return false

## True when this footprint keeps every door connected and all loot in reach.
func _walk_ok(r: Rect2, is_loot: bool) -> bool:
	var g := _grid.duplicate()
	_mark(g, r)
	var f := _flood(g)
	if f.is_empty():
		return false
	if is_loot and not _touches_reach(f, r):
		return false
	for it in items:
		if it.loot and not _touches_reach(f, it.rect):
			return false
	_grid = g
	return true

## Nearest floor point a person can actually stand on, reachable from the door.
func free_spot(near: Vector3) -> Vector3:
	var f := _flood(_grid)
	var src := f if not f.is_empty() else _grid
	var want := 2 if not f.is_empty() else 0
	var p := Vector2(near.x, near.z)
	var best := Vector2.INF
	var bd := INF
	for j in _gh:
		for i in _gw:
			if src[i + j * _gw] != want:
				continue
			var c := _cell_center(i, j)
			var d := c.distance_squared_to(p)
			if d < bd:
				bd = d
				best = c
	if best == Vector2.INF:
		return Vector3(near.x, y, near.z)
	return Vector3(best.x, y, best.y)

func is_walkable(p: Vector3) -> bool:
	if not rect.has_point(Vector2(p.x, p.z)):
		return false
	var c := _cell_of(Vector2(p.x, p.z))
	return _grid[c.x + c.y * _gw] == 0

# ------------------------------------------------------------------ placement

## Places and emits one prop. opts: label + table (searchable), solid, ghost (may
## overlap: chairs tucked under desks, curtains), any_window (ignore window spans).
func _commit(kind: String, pos: Vector3, rot: float, opts := {}) -> Dictionary:
	var r := footprint(kind, pos, rot)
	var ghost: bool = opts.get("ghost", false)
	if ghost:
		if not rect.grow(0.15).encloses(r):
			return {}
	elif not _fits(r):
		return {}
	if not ghost and not opts.get("any_window", false) and _covers_window(kind, r):
		return {}
	var is_loot: bool = opts.has("table")
	# Ordinary rooms keep only part of their furniture searchable, so the bigger
	# number of real rooms does not inflate the loot economy.
	if is_loot and rng.randf() > float(LOOT_KEEP.get(recipe, 1.0)):
		opts = opts.duplicate()
		opts.erase("table")
		is_loot = false
	var solid: bool = opts.get("solid", true) and not Props.entry(kind).cols.is_empty()
	if (solid or is_loot) and not _walk_ok(r, is_loot):
		return {}
	if not ghost:
		placed.append(r)
	var p := {"kind": kind, "pos": pos, "rot": rot, "rect": r, "loot": is_loot, "ghost": ghost, "solid": solid}
	items.append(p)
	if is_loot:
		z.container(b.root, kind, pos, rot, String(opts.label), String(opts.table))
	else:
		b.furnish(kind, pos, rot, opts.get("solid", true))
	return p

## Offsets along wall `w` where a span of `span` meters could go.
func _candidates(w: String, span: float, opts: Dictionary) -> Array:
	if opts.has("at"):
		return [float(opts.at)]
	var out := []
	for s in _free[w]:
		var t: float = s.x + span * 0.5
		while t <= s.y - span * 0.5 + 0.001:
			out.append(t)
			t += 0.2
	if opts.get("center", false):
		var mid := _wall_len(w) * 0.5
		out.sort_custom(func(p, q): return absf(p - mid) < absf(q - mid))
	elif opts.get("end", false):
		out.reverse()
	return out

## Puts `kind` flush against wall `w`. opts: at (center offset), center, end, turn
## (extra rotation: 90 lays it along the wall), gap (distance off the wall).
func on_wall(kind: String, w: String, opts := {}) -> Dictionary:
	var rot := _rot(w) + float(opts.get("turn", 0.0))
	var a := _turned(kind, rot)
	var span := a.size.x if w in ["n", "s"] else a.size.z
	var depth := a.size.z if w in ["n", "s"] else a.size.x
	var gap := float(opts.get("gap", 0.03))
	var n := _normal(w)
	for t in _candidates(w, span, opts):
		var c := _wall_point(w, t) + n * (gap + depth * 0.5)
		var pos := Vector3(c.x - a.get_center().x, y, c.y - a.get_center().z)
		var p := _commit(kind, pos, rot, opts)
		if not p.is_empty():
			p["wall"] = w
			p["along"] = t
			_cut(w, t - span * 0.5, t + span * 0.5)
			return p
	return {}

## Solid (window-free) stretches of a wall still open for tall furniture.
func _solid_spans(w: String) -> Array:
	var out: Array = (_free[w] as Array).duplicate()
	for s in windows[w]:
		var next := []
		for f in out:
			if s.y <= f.x or s.x >= f.y:
				next.append(f)
				continue
			if s.x > f.x:
				next.append(Vector2(f.x, s.x))
			if s.y < f.y:
				next.append(Vector2(s.y, f.y))
		out = next
	return out

func _longest(spans: Array) -> Vector2:
	var best := Vector2.ZERO
	for s in spans:
		if s.y - s.x > best.y - best.x:
			best = s
	return best

## The wall with the most usable length, tried in purpose order.
## rule: far (opposite the door), side, or solid (longest window-free stretch).
func best_wall(need: float, rule := "solid") -> String:
	var order: Array = ORDER[door_wall].duplicate()
	if rule == "side":
		var a: Array = _adjacent(door_wall)
		order = [a[0], a[1], OPP[door_wall], door_wall]
	if rule == "solid":
		order.sort_custom(func(p, q):
			var lp: Vector2 = _longest(_solid_spans(p))
			var lq: Vector2 = _longest(_solid_spans(q))
			return lp.y - lp.x > lq.y - lq.x)
	for w in order:
		var s := _longest(_solid_spans(w))
		if s.y - s.x >= need:
			return w
	return ""

## A continuous run of units along a wall (a kitchen line, sinks, lockers).
## Entries: a kind, or {kind, label, table, turn}. Units that do not fit are dropped.
func run(w: String, entries: Array, opts := {}) -> Array:
	var out := []
	if w == "":
		return out
	var s := _longest(_solid_spans(w))
	var cur: float = s.x
	for en in entries:
		var o: Dictionary = {"kind": en} if en is String else (en as Dictionary).duplicate()
		var kind: String = o.kind
		o.erase("kind")
		var a := _turned(kind, _rot(w) + float(o.get("turn", 0.0)))
		var span := a.size.x if w in ["n", "s"] else a.size.z
		var p := {}
		if cur + span <= s.y + 0.001:
			o["at"] = cur + span * 0.5
			p = on_wall(kind, w, o)
			o.erase("at")
		if p.is_empty():
			# No room left in this line: it turns the corner onto another wall.
			p = _first_wall(kind, "", o)
		else:
			cur += span + float(opts.get("gap", 0.02))
		if not p.is_empty():
			out.append(p)
	return out

## Places `kind` at an offset in `parent`'s local frame.
func rel(parent: Dictionary, kind: String, x: float, zz: float, turn := 0.0, opts := {}) -> Dictionary:
	if parent.is_empty():
		return {}
	var bs := Basis(Vector3.UP, deg_to_rad(float(parent.rot)))
	return _commit(kind, (parent.pos as Vector3) + bs * Vector3(x, 0, zz), float(parent.rot) + turn, opts)

## Next to a prop along its width, with the backs lined up. side: -1 or 1.
func beside(parent: Dictionary, kind: String, side := 1, gap := 0.06, opts := {}) -> Dictionary:
	if parent.is_empty():
		return {}
	var pa := _aabb(parent.kind)
	var ca := _aabb(kind)
	var x := pa.get_center().x + side * (pa.size.x + ca.size.x) * 0.5 + side * gap - ca.get_center().x
	return rel(parent, kind, x, pa.position.z - ca.position.z, 0.0, opts)

## In front of a prop, turned to face it, `dist` meters from its front.
func facing(parent: Dictionary, kind: String, dist: float, opts := {}) -> Dictionary:
	if parent.is_empty():
		return {}
	var pa := _aabb(parent.kind)
	var ca := _aabb(kind)
	return rel(parent, kind, pa.get_center().x - (-ca.get_center().x), pa.end.z + dist + ca.end.z, 180.0, opts)

## A chair pulled up to the front of a desk or bench.
func seat(parent: Dictionary, kind := "chair", x := 0.0) -> Dictionary:
	if parent.is_empty():
		return {}
	var pa := _aabb(parent.kind)
	var ca := _aabb(kind)
	var zz: float = pa.end.z - 0.12 + ca.end.z
	# A chair only tucks under its own desk: skip it if it would land on anything else.
	var bs := Basis(Vector3.UP, deg_to_rad(float(parent.rot)))
	var fp := footprint(kind, (parent.pos as Vector3) + bs * Vector3(x, 0, zz), float(parent.rot) + 180.0).grow(-0.04)
	for it in items:
		if it != parent and not it.ghost and (it.rect as Rect2).intersects(fp):
			return {}
	return rel(parent, kind, x, zz, 180.0, {"ghost": true})

## Sets a small object down on a surface (no collision of its own).
func on_top(parent: Dictionary, kind: String, x := 0.0, zz := 0.0, turn := 0.0) -> void:
	if parent.is_empty():
		return
	var bs := Basis(Vector3.UP, deg_to_rad(float(parent.rot)))
	var h: float = SURFACE.get(parent.kind, 0.8)
	b.furnish(kind, (parent.pos as Vector3) + bs * Vector3(x, h, zz), float(parent.rot) + turn, false)

## A free-standing piece in the most open part of the room.
func center_piece(kind: String, rot := 0.0, margin := 0.75, opts := {}) -> Dictionary:
	var a := _turned(kind, rot)
	var free := Vector2.ZERO
	var count := 0
	for j in _gh:
		for i in _gw:
			if _grid[i + j * _gw] == 0:
				free += _cell_center(i, j)
				count += 1
	if count == 0:
		return {}
	var mid := free / count
	var best := Vector2.INF
	var bd := INF
	var px := rect.position.x + a.size.x * 0.5 + margin
	while px <= rect.end.x - a.size.x * 0.5 - margin + 0.001:
		var pz := rect.position.y + a.size.z * 0.5 + margin
		while pz <= rect.end.y - a.size.z * 0.5 - margin + 0.001:
			var r := Rect2(px - a.size.x * 0.5, pz - a.size.z * 0.5, a.size.x, a.size.z)
			var d := Vector2(px, pz).distance_squared_to(mid)
			if d < bd and _fits(r.grow(margin * 0.8)):
				bd = d
				best = Vector2(px, pz)
			pz += 0.3
		px += 0.3
	if best == Vector2.INF:
		return {}
	return _commit(kind, Vector3(best.x - a.get_center().x, y, best.y - a.get_center().z), rot, opts)

## Places `kind` freely at (u, v) offsets relative to the room rect (0..1).
func at(kind: String, u: float, v: float, rot := 0.0, opts := {}) -> Dictionary:
	return _commit(kind, Vector3(rect.position.x + rect.size.x * u, y, rect.position.y + rect.size.y * v), rot, opts)

# ------------------------------------------------------------------ emitters

func deco(kind: String, prefer := "") -> Dictionary:
	return _first_wall(kind, prefer, {})

func deco_at(kind: String, u: float, v: float, rot := 0.0, solid := true) -> Dictionary:
	return at(kind, u, v, rot, {"solid": solid})

func loot(kind: String, label: String, table: String, prefer := "") -> Dictionary:
	return _first_wall(kind, prefer, _l(label, table))

func loot_at(kind: String, u: float, v: float, rot: float, label: String, table: String) -> Dictionary:
	return at(kind, u, v, rot, _l(label, table))

func _l(label: String, table: String) -> Dictionary:
	return {"label": label, "table": table}

func _first_wall(kind: String, prefer: String, opts: Dictionary) -> Dictionary:
	var order: Array = ORDER[door_wall].duplicate()
	if prefer != "":
		order.erase(prefer)
		order.push_front(prefer)
	for w in order:
		var p := on_wall(kind, w, opts)
		if not p.is_empty():
			return p
	return {}

## Loose item on top of a placed prop.
func loose_on(p: Dictionary, table: String, chance: float, h := -1.0) -> void:
	if p.is_empty():
		return
	var top: float = h if h >= 0.0 else float(SURFACE.get(p.kind, 0.0))
	z.loose(b.root, (p.pos as Vector3) + Vector3(0, top + 0.03, 0), table, chance)

func loose_floor(u: float, v: float, table: String, chance: float) -> void:
	var s := free_spot(Vector3(rect.position.x + rect.size.x * u, y, rect.position.y + rect.size.y * v))
	z.loose(b.root, s + Vector3(0, 0.03, 0), table, chance)

## A standable point near the middle of the room.
func center() -> Vector3:
	return free_spot(Vector3(rect.get_center().x, y, rect.get_center().y))

## A standable point near an offset from the middle of the room.
func spot(off: Vector3) -> Vector3:
	return free_spot(Vector3(rect.get_center().x + off.x, y, rect.get_center().y + off.z)) + Vector3(0, off.y, 0)

## The top of the first matching furniture, or the nearest clear floor.
func surface(kinds: Array, off := Vector3.ZERO) -> Vector3:
	for it in items:
		if it.kind in kinds:
			var bs := Basis(Vector3.UP, deg_to_rad(float(it.rot)))
			return (it.pos as Vector3) + bs * off + Vector3(0, float(SURFACE.get(it.kind, 0.8)) + 0.03, 0)
	return spot(off) + Vector3(0, 0.03, 0)

## Rotation of the first matching furniture, for things that should face the same way.
func surface_rot(kinds: Array) -> float:
	for it in items:
		if it.kind in kinds:
			return float(it.rot)
	return 0.0

## Offset of the middle of a clear stretch of wall, for notices and boards.
func wall_free(w: String, need: float) -> float:
	var s := _longest(_solid_spans(w))
	if s.y - s.x >= need:
		return (s.x + s.y) * 0.5
	return _wall_len(w) * 0.5

## World position (zone space) of a kit-local point.
func world(p: Vector3) -> Vector3:
	return b.root.transform * p

func ceiling_light(h: float, color := Color(0.9, 0.95, 1.0), energy := 0.9, lit := true) -> void:
	var p := Vector3(rect.get_center().x, y + h - 0.05, rect.get_center().y)
	if lit:
		b.light(p, color, energy, maxf(rect.size.x, rect.size.y) * 0.75, false, "light_ceiling")
	else:
		b.furnish("light_ceiling_off", p - Vector3(0, 0.28, 0), 0.0, false)

func mark(kind: String, u: float, v: float, size := 1.0) -> void:
	z.ground_mark(world(Vector3(rect.position.x + rect.size.x * u, y, rect.position.y + rect.size.y * v)), kind, size)

# ------------------------------------------------------------------ furniture groups

func _far() -> String:
	return OPP[door_wall]

func _sides() -> Array:
	return _adjacent(door_wall)

## The wall carrying the room's widest opening other than the corridor door.
func _street_wall() -> String:
	var best := ""
	var bw := 0.0
	for d in doors:
		if d.wall != door_wall and float(d.w) > bw:
			bw = float(d.w)
			best = d.wall
	return best if best != "" else door_wall

## Desk out from wall `w`, its user seated between it and the wall, facing the room.
func _desk_set(w: String, kind := "desk", label := "", table := "") -> Dictionary:
	var o := {"turn": 180.0, "gap": 1.05, "center": true}
	if table != "":
		o.merge(_l(label, table))
	var d := on_wall(kind, w, o)
	if d.is_empty():
		o.erase("turn")
		o["gap"] = 0.03
		d = on_wall(kind, w, o)
	seat(d)
	on_top(d, "terminal", -0.15, -0.2)
	return d

## Desk against a wall with its chair and a monitor.
func _work_desk(w: String, label := "", table := "") -> Dictionary:
	var o := {} if table == "" else _l(label, table)
	var d := on_wall("desk", w, o)
	seat(d)
	on_top(d, "terminal", -0.15, -0.2)
	return d

## Beds with their heads on `walls`, evenly spaced, each dressed by `dress`.
func _bays(bed: String, walls: Array, pitch: float, dress: Callable) -> int:
	var n := 0
	for w in walls:
		var l := _wall_len(w)
		var count := int((l - 0.6) / pitch)
		for i in count:
			var p := on_wall(bed, w, {"at": (i + 0.5) * l / count})
			if p.is_empty():
				continue
			dress.call(p, n)
			n += 1
	return n

## A cloth screen along the side of a bed.
func _curtain(p: Dictionary, side: int) -> void:
	var pa := _aabb(p.kind)
	rel(p, "privacy_curtain", side * (pa.size.x * 0.5 + 0.42), pa.get_center().z + 0.1, 90.0, {"ghost": true, "solid": false})

## Rows of free-standing units across the room, with aisles between them.
func _rows(kind: String, long_x: bool, pitch: float, every: int, label: String, table: String, inset := 1.5) -> void:
	var a := _aabb(kind)
	var along := rect.size.x if long_x else rect.size.y
	var across := rect.size.y if long_x else rect.size.x
	var rows := maxi(1, int((across - 2.0 * inset + pitch - a.size.z) / pitch))
	var units := maxi(1, int((along - 2.4) / (a.size.x + 0.05)))
	var margin := (across - (rows - 1) * pitch) * 0.5
	var n := 0
	for j in rows:
		var c := margin + j * pitch
		for i in units:
			# A cross-aisle through the middle of long rows.
			var off := (i - (units - 1) * 0.5) * (a.size.x + 0.05)
			if units >= 4:
				off += 0.65 if i >= units / 2 else -0.65
			var mid := along * 0.5 + off
			var px: float = rect.position.x + (mid if long_x else c)
			var pz: float = rect.position.y + (c if long_x else mid)
			var rot := 0.0 if long_x else 90.0
			var ra := _turned(kind, rot)
			n += 1
			var o := {} if every <= 0 or n % every != 0 else _l(label, table)
			_commit(kind, Vector3(px - ra.get_center().x, y, pz - ra.get_center().z), rot, o)

## Shop floor: shelf runs perpendicular to the street front, so you see down the
## aisles from the entrance. The front stays open for the checkout.
func _aisles(kind: String, label: String, table: String, every: int) -> void:
	var sw := _street_wall()
	var front_on_z := sw in ["n", "s"]
	var a := _aabb(kind)
	var depth := rect.size.y if front_on_z else rect.size.x
	var width := rect.size.x if front_on_z else rect.size.y
	var front := 3.4
	var back := 1.5
	var usable := depth - front - back
	var per_run := maxi(1, int((usable + 1.3) / (a.size.x * 2.0 + 1.3)))
	var cols := maxi(1, int((width - 2.6) / 2.5))
	var n := 0
	for ci in cols:
		var cw := (ci + 0.5) * width / cols
		for r in per_run:
			var seg := usable / per_run
			var cd := front + (r + 0.5) * seg
			if sw in ["s", "e"]:
				cd = depth - cd
			for k in [-1, 1]:
				var d2: float = cd + k * (a.size.x * 0.5 + 0.01)
				var px: float = rect.position.x + (cw if front_on_z else d2)
				var pz: float = rect.position.y + (d2 if front_on_z else cw)
				var rot := 90.0 if front_on_z else 0.0
				var ra := _turned(kind, rot)
				n += 1
				var o := {} if n % every != 0 else _l(label, table)
				_commit(kind, Vector3(px - ra.get_center().x, y, pz - ra.get_center().z), rot, o)

## Checkout counter just inside the street entrance, facing the door.
func _checkout() -> Dictionary:
	var sw := _street_wall()
	var door_mid := _wall_len(sw) * 0.5
	var widest := 0.0
	for d in doors:
		if d.wall == sw and float(d.w) > widest:
			widest = float(d.w)
			door_mid = float(d.at) + float(d.w) * 0.5
	# Beside the entrance, so whoever runs the till watches the door.
	for off in [2.4, -2.4, 3.2, -3.2, 4.0, -4.0]:
		var p := on_wall("checkout", sw, {"gap": 1.1, "turn": 180.0, "at": door_mid + off, "any_window": true})
		if not p.is_empty():
			return p
	return {}

## Public restroom: a stall row with partitions on one wall, sinks opposite.
func _restroom() -> void:
	var w := best_wall(2.4, "side")
	if w == "":
		w = _far()
	var pitch := 1.15
	var usable := _longest(_solid_spans(w))
	var stalls := clampi(int((usable.y - usable.x) / pitch), 1, 6)
	var start: float = usable.x
	var depth := 1.55
	var n := _normal(w)
	var along := Vector2(1, 0) if w in ["n", "s"] else Vector2(0, 1)
	for i in stalls:
		var t := start + (i + 0.5) * pitch
		var p := on_wall("toilet", w, {"at": t})
		if p.is_empty():
			continue
		if i == stalls - 1:
			loose_on(p, "loose_med", 0.08, 0.45)
	b.interior(true)
	for i in stalls + 1:
		var c := _wall_point(w, start + i * pitch) + n * depth * 0.5
		var size := Vector3(0.05, 1.9, depth) if w in ["n", "s"] else Vector3(depth, 1.9, 0.05)
		b.block("metal_grey", Vector3(c.x, y + 1.05, c.y), size, b.metal_body)
	var fc := _wall_point(w, start + stalls * pitch * 0.5) + n * depth
	var fs := Vector3(stalls * pitch, 0.25, 0.05) if w in ["n", "s"] else Vector3(0.05, 0.25, stalls * pitch)
	b.mk.box("metal_grey", Vector3(fc.x, y + 1.95, fc.y), fs)
	# The partitions are real walls: keep the floor they stand on off the walk grid.
	var bl := _wall_point(w, start) if n.x + n.y > 0 else _wall_point(w, start) + n * depth
	var br := along * stalls * pitch + (Vector2(absf(n.x), absf(n.y)) * depth)
	var stall_rect := Rect2(bl, br)
	placed.append(stall_rect)
	_cut(w, start, start + stalls * pitch)
	var g := _grid.duplicate()
	_mark(g, stall_rect.grow(-BODY + 0.05))
	if not _flood(g).is_empty():
		_grid = g
	var sink_wall: String = OPP[w]
	var sinks := clampi(int(minf(_wall_len(sink_wall) - 1.6, stalls * pitch) / 0.85), 1, 5)
	var run_list := []
	for i in sinks:
		run_list.append("bathroom_sink")
	var got := run(sink_wall, run_list, {"gap": 0.25})
	if got.is_empty():
		run(best_wall(0.6, "far"), ["bathroom_sink"])
	loot("bathroom_cabinet", "Restroom Cabinet", "bathroom_cabinet")

# ------------------------------------------------------------------ recipes

## Furnishes the room by recipe name. Returns self for chaining.
func fill(kind: String) -> Interiors:
	recipe = kind
	match kind:
		# --- hospital
		"ward":
			var walls := _sides()
			var dress := func(p: Dictionary, i: int) -> void:
				_curtain(p, 1)
				beside(p, "patient_monitor" if i % 3 == 0 else "iv_stand", -1, 0.05, {"ghost": true})
			_bays("hospital_bed", walls, 3.0, dress)
			var f := _far()
			loot("med_cabinet", "Medical Cabinet", "medical_cabinet", door_wall)
			on_wall("medical_cart", door_wall, {"end": true})
			on_wall("chair", f, {"center": true})
			loose_floor(0.5, 0.5, "loose_med", 0.25)
		"icu":
			var dress := func(p: Dictionary, _i: int) -> void:
				_curtain(p, 1)
				beside(p, "patient_monitor", -1, 0.05, {"ghost": true})
				var iv := rel(p, "iv_stand", 0.85, 0.2, 0.0, {"ghost": true, "solid": false})
				if iv.is_empty():
					pass
			_bays("hospital_bed", [_far()], 3.6, dress)
			var s := _sides()
			run(s[0], [_e("med_cabinet", "ICU Supply Cabinet", "medical_cabinet"), "oxygen_rack", _e("med_cabinet", "Medical Cabinet", "medical_cabinet")])
			var d := _work_desk(s[1])
			if d.is_empty():
				deco("medical_cart")
			beside(d, "medical_cart")
			mark("blood", 0.4, 0.55, 0.9)
		"nurse":
			var st := on_wall("nurse_station", _far(), {"gap": 1.3, "center": true, "turn": 180.0})
			if st.is_empty():
				st = center_piece("nurse_station", _rot(door_wall))
			var f := _far()
			run(f, [_e("filing_cabinet", "Charts Cabinet", "office_desk"), _e("med_cabinet", "Medication Cart", "medical_cabinet"), "pharma_fridge", "shelf_metal"])
			on_top(st, "terminal", 0.4, -0.55)
			rel(st, "chair", 0.3, -1.0, 0.0, {"ghost": true})
			on_wall("medical_cart", _sides()[0], {"center": true})
		"er":
			var dress := func(p: Dictionary, _i: int) -> void:
				_curtain(p, 1)
				beside(p, "iv_stand", -1, 0.05, {"ghost": true})
			_bays("gurney", [_far()], 2.7, dress)
			var s := _sides()
			run(s[0], [_e("med_cabinet", "Trauma Cabinet", "medical_cabinet"), "oxygen_rack", _e("med_cabinet", "Medical Cabinet", "medical_cabinet")])
			on_wall("medical_cart", s[1], {"center": true})
			on_wall("biohazard_bin", s[1], {"end": true})
			center_piece("gurney_tipped", 30.0, 0.5, {"solid": false})
			mark("blood", 0.45, 0.6, 1.2)
			mark("drag", 0.3, 0.4, 1.0)
		"radiology":
			center_piece("xray_unit", 90.0 if rect.size.x > rect.size.y else 0.0, 1.0)
			var s := _sides()
			var d := _work_desk(s[0])
			beside(d, "filing_cabinet")
			loot("med_cabinet", "Imaging Supplies", "medical_cabinet", s[1])
			on_wall("shelf_metal", s[1], {"end": true})
		"lab":
			var w := best_wall(2.5, "side")
			var line := run(w, [_e("lab_bench", "Lab Bench", "lab_bench"), "lab_bench", "pharma_fridge"])
			for p in line:
				if p.kind == "lab_bench":
					seat(p, "chair", 0.3)
			if not line.is_empty():
				loose_on(line[0], "loose_tech", 0.35)
			var w2: String = OPP[w] if w != "" else _far()
			run(w2, ["shelf_metal", _e("med_cabinet", "Reagent Cabinet", "medical_cabinet"), "biohazard_bin"])
			if minf(rect.size.x, rect.size.y) >= 7.0:
				var island := center_piece("lab_bench", _rot(w) + 0.0, 1.0)
				seat(island, "chair", -0.4)
		"biolab":
			var w := best_wall(5.0, "side")
			var line := run(w, [_e("lab_bench", "BIO-DIV Bench", "lab_bench"), _e("lab_bench", "BIO-DIV Bench", "lab_bench"), "lab_bench"])
			for p in line:
				seat(p, "chair", 0.3)
			var w2: String = OPP[w] if w != "" else _far()
			run(w2, ["server_rack", "shelf_metal", "pharma_fridge", "pharma_fridge"])
			# Decontamination stands right inside the door, on the way in and out.
			on_wall("decon_shower", door_wall, {"end": true})
			on_wall("biohazard_bin", _far(), {"center": true})
			mark("stain", 0.5, 0.5, 1.2)
		"cold":
			run(_far(), [_e("shelf_metal", "Cold Storage Rack", "lab_bench"), "shelf_metal", "pharma_fridge"])
			var s := _sides()
			run(s[0], [_e("shelf_metal", "Sample Rack", "lab_bench"), "shelf_metal"])
			run(s[1], ["shelf_metal", "crate"])
			mark("puddle", 0.5, 0.5, 1.4)
		"isolation":
			var bed := on_wall("hospital_bed", _far(), {"center": true})
			beside(bed, "patient_monitor", -1, 0.05, {"ghost": true})
			beside(bed, "iv_stand", 1, 0.05, {"ghost": true})
			on_wall("biohazard_bin", door_wall, {"end": true})
			on_wall("medical_cart", _sides()[0], {"center": true})
			var bag := free_spot(Vector3(rect.get_center().x, y, rect.get_center().y))
			b.furnish("body_bag", bag, 80.0, false)
			mark("blood", 0.5, 0.65, 1.0)
		"server":
			# Racks in facing rows make a cold aisle down the room.
			var along_x := rect.size.x >= rect.size.y
			_rack_rows(along_x)
			var d := _work_desk(door_wall)
			if d.is_empty():
				_work_desk(_sides()[0])
		"storage":
			var f := _far()
			run(f, ["shelf_metal", _e("locker", "Maintenance Locker", "tool_cabinet"), "shelf_metal", "shelf_metal"])
			var s := _sides()
			run(s[0], ["shelf_metal", "shelf_metal", "boxes"])
			run(s[1], [_e("crate", "Supply Crate", "crate"), "boxes", "shelf_metal"])
			if rect.size.x * rect.size.y > 45.0:
				_rows("shelf_metal", rect.size.x >= rect.size.y, 3.0, 0, "", "", 2.4)
		"pharmacy":
			var f := _far()
			run(f, [_e("shelf_metal", "Pharmacy Shelf", "pharmacy_shelf"), _e("shelf_metal", "Pharmacy Shelf", "pharmacy_shelf"), "pharma_fridge", _e("shelf_metal", "Pharmacy Shelf", "pharmacy_shelf")])
			var s := _sides()
			run(s[0], ["shelf_metal", _e("med_cabinet", "Dispensary Cabinet", "medical_cabinet")])
			var d := on_wall("desk", s[1], {"center": true})
			seat(d)
			on_top(d, "terminal", -0.15, -0.2)
		"vault":
			run(_far(), [_e("shelf_metal", "Controlled Drugs", "pharmacy_shelf"), _e("med_cabinet", "Narcotics Safe", "medical_cabinet")])
			on_wall("shelf_metal", _sides()[0], _l("Controlled Drugs", "pharmacy_shelf"))
		"cafeteria":
			_cafeteria()
		"security":
			var f := _far()
			var d := _desk_set(f)
			loose_on(d, "loose_ammo", 0.5)
			var s := _sides()
			run(s[0], [_e("locker", "Armory Locker", "weapon_crate"), _e("locker", "Security Locker", "locker"), "locker"])
			run(s[1], [_e("filing_cabinet", "Incident Files", "office_desk"), "filing_cabinet", "shelf_metal"])
		"records":
			_rows("shelf_metal", rect.size.x >= rect.size.y, 2.2, 0, "", "")
			var s := _sides()
			run(s[0], [_e("filing_cabinet", "Patient Records", "office_desk"), _e("filing_cabinet", "Patient Records", "office_desk"), "filing_cabinet"])
		"lobby":
			var rd := on_wall("reception_desk", _far(), {"gap": 1.5, "center": true, "turn": 180.0})
			rel(rd, "chair", -0.8, -0.75, 0.0, {"ghost": true})
			rel(rd, "chair", 0.8, -0.75, 0.0, {"ghost": true})
			var s := _sides()
			for side in s:
				_waiting(side, 4)
			on_wall("vending", s[0], {"end": true})
			on_wall("plant_pot", _far(), {})
			on_wall("plant_pot", _far(), {"end": true})
			loose_floor(0.6, 0.6, "loose_valuable", 0.3)
		"dock":
			var f := _far()
			run(f, ["rack_pallet", "rack_pallet", "rack_pallet"])
			var s := _sides()
			run(s[0], [_e("crate", "Delivery Crate", "crate"), "pallet_stack", "boxes"])
			run(s[1], [_e("locker", "Maintenance Cabinet", "tool_cabinet"), "workbench"])
			center_piece("forklift", 90.0, 1.2)
		# --- offices
		"office":
			if _suite("office_cell", 4.4):
				_bullpen()
			else:
				_office_cell()
		"office_cell":
			_office_cell()
		"exec":
			if _suite("exec_cell", 6.8):
				_anteroom()
			else:
				_exec_cell()
		"exec_cell":
			_exec_cell()
		"cubicles":
			_cubicles()
		"meeting":
			var rot := 90.0 if rect.size.y > rect.size.x else 0.0
			center_piece("conference_table", rot, 0.45)
			var ends: Array = ["n", "s"] if rect.size.y > rect.size.x else ["w", "e"]
			var bw: String = ends[0] if ends[0] != door_wall else ends[1]
			on_wall("whiteboard", bw, {"center": true, "solid": false})
			on_wall("plant_pot", door_wall, {"end": true})
			on_wall("water_cooler", door_wall, {})
			loose_floor(0.5, 0.5, "loose_tech", 0.2)
		"break":
			var w := best_wall(4.0, "far")
			run(w, ["fridge", _e("kitchen_counter", "Break Room Cupboards", "house_kitchen"), "stove"])
			center_piece("dining_table", 0.0, 0.5)
			var s := _sides()
			on_wall("vending", s[0], {"end": true})
			on_wall("water_cooler", s[0], {})
		"supply":
			var f := _far()
			run(f, ["shelf_metal", _e("locker", "Supply Cabinet", "tool_cabinet"), "shelf_metal"])
			var s := _sides()
			on_wall("copier", s[0], {"center": true})
			run(s[1], [_e("crate", "Supply Boxes", "crate"), "boxes"])
		"office_lobby":
			var rd := on_wall("reception_desk", _far(), {"gap": 1.5, "center": true, "turn": 180.0})
			rel(rd, "chair", -0.8, -0.75, 0.0, {"ghost": true})
			var s := _sides()
			var so := on_wall("sofa", s[0], {"center": true})
			if not so.is_empty():
				rel(so, "coffee_table", 0.0, 1.05)
				beside(so, "plant_pot")
			var ar := on_wall("armchair", s[1], {"center": true})
			beside(ar, "armchair", 1, 0.25)
			on_wall("plant_pot", _far(), {})
			on_wall("water_cooler", _far(), {"end": true})
		"apt_lobby":
			var w := best_wall(2.6, "side")
			run(w, [_e("locker", "Mail Lockers", "loose_valuable"), "locker"])
			on_wall("bench", OPP[w] if w != "" else _far(), {"center": true})
			on_wall("plant_pot", _far(), {})
			on_wall("trash_bags", _far(), {"end": true, "solid": false})
			loose_floor(0.5, 0.5, "loose_med", 0.25)
		"restroom":
			_restroom()
		# --- retail and civic
		"pharmacy_store":
			_aisles("store_shelf", "Pharmacy Shelf", "pharmacy_shelf", 2)
			_checkout()
			var w: String = OPP[_street_wall()]
			run(w, [_e("med_cabinet", "Back Counter", "pharmacy_shelf"), "pharma_fridge", "display_case", "med_cabinet"])
		"convenience":
			_aisles("store_shelf", "Store Shelf", "house_kitchen", 3)
			_checkout()
			var w: String = OPP[_street_wall()]
			run(w, ["fridge", "fridge", "fridge", "fridge", "vending"])
		"diner":
			_diner()
		"laundromat":
			var w := best_wall(4.0, "far")
			var machines := []
			for i in int(minf(_wall_len(w) - 1.0, 14.0) / 0.62) if w != "" else 0:
				machines.append("washer")
			run(w, machines)
			var w2: String = OPP[w] if w != "" else door_wall
			var machines2 := []
			for i in int(minf(_wall_len(w2) - 2.0, 9.6) / 0.62):
				machines2.append("washer")
			run(w2, machines2)
			_machine_island()
			center_piece("bench", _rot(w), 1.0)
			on_wall("vending", _sides()[0], {"end": true})
			loose_floor(0.5, 0.5, "loose_valuable", 0.25)
		"pawn":
			var sw := _street_wall()
			var c1 := on_wall("display_case", sw, {"gap": 2.6, "turn": 180.0, "label": "Jewelry Case", "table": "loose_valuable"})
			beside(c1, "display_case")
			var w: String = OPP[sw]
			run(w, [_e("gun_safe", "Pawn Safe", "gun_safe"), _e("store_shelf", "Pawned Goods", "crate"), "store_shelf"])
			on_wall("weapon_rack", _sides()[0], {"center": true})
		"police_front":
			var rd := on_wall("reception_desk", door_wall, {"gap": 1.6, "center": true})
			rel(rd, "chair", -0.8, -0.75, 0.0, {"ghost": true})
			var st := _street_wall()
			for side in _adjacent(st):
				_waiting(side, 3)
			on_wall("desk", door_wall, {"label": "Duty Desk", "table": "office_desk", "end": true})
			on_wall("filing_cabinet", door_wall, {})
		"armory":
			var f := _far()
			run(f, [_e("locker", "Armory Locker", "weapon_crate"), _e("locker", "Armory Locker", "weapon_crate"), _e("gun_safe", "Weapons Safe", "gun_safe")])
			var s := _sides()
			on_wall("weapon_rack", s[0], {"center": true})
			on_wall("shelf_metal", s[1], {"center": true})
		"lockers":
			var w := best_wall(3.0, "far")
			run(w, [_e("locker", "Officer Locker", "locker"), _e("locker", "Officer Locker", "locker"), _e("locker", "Officer Locker", "locker"), "locker"])
			center_piece("bench", _rot(w), 0.9)
		"cells":
			_cells()
		# --- homes
		"living":
			_living()
		"kitchen":
			_kitchen(true)
		"kitchenette":
			_kitchen(false)
		"bedroom":
			_bedroom("bed_double", _l("Wardrobe", "house_bedroom"), false)
		"kids":
			_bedroom("bed_single", _l("Dresser", "house_bedroom"), true)
		"bath":
			_bath(true)
		"powder":
			_bath(false)
		"laundry":
			var w := best_wall(1.3, "far")
			run(w, ["washer", "washer"])
			var w2: String = OPP[w] if w != "" else door_wall
			run(w2, ["shelf_metal"])
			on_wall("locker", _sides()[0], _l("Coat Closet", "house_bedroom"))
		"closet":
			var w := best_wall(1.0, "far")
			run(w, [_e("wardrobe", "Linen Closet", "house_bedroom")])
			on_wall("boxes", _sides()[0], {})
		"garage":
			var w := best_wall(3.0, "far")
			run(w, [_e("workbench", "Workbench", "tool_cabinet"), _e("locker", "Tool Cabinet", "tool_cabinet")])
			var s := _sides()
			var sw: String = s[0] if s[0] != door_wall else s[1]
			run(sw, ["shelf_metal", "boxes"])
		"den":
			var d := _desk_set(_far())
			var s := _sides()
			run(s[0], ["bookshelf", "bookshelf", _e("gun_safe", "Gun Safe", "gun_safe")])
			var ar := on_wall("armchair", s[1], {"center": true})
			if not ar.is_empty():
				beside(ar, "plant_pot")
			loose_on(d, "loose_valuable", 0.1)
		"apartment", "studio":
			_studio()
		"hall", "empty", "":
			pass
		_:
			push_warning("Interiors: unknown recipe " + kind)
	return self

func _e(kind: String, label: String, table: String) -> Dictionary:
	return {"kind": kind, "label": label, "table": table}

# ------------------------------------------------------------------ room layouts

## TV on a solid wall, the sofa across from it at viewing distance, table between.
func _living() -> void:
	var tw := best_wall(1.6, "far")
	if tw == "":
		tw = _sides()[0]
	var tv := on_wall("tv_stand", tw, {"center": true})
	var sofa_kind := "sofa" if rng.randf() < 0.6 else "sofa_red"
	var so := _facing_fit(tv, sofa_kind)
	if so.is_empty():
		so = on_wall(sofa_kind, OPP[tw], {"center": true})
	if so.is_empty():
		so = _first_wall(sofa_kind, "", {})
	if not tv.is_empty() and not so.is_empty():
		var ta := _aabb("tv_stand")
		var gap := (float(so.rect.get_center().distance_to(tv.rect.get_center())))
		rel(tv, "coffee_table", 0.0, gap * 0.55 + ta.position.z * 0.0)
		# An armchair angled into the group, at the sofa's side.
		rel(tv, "armchair", 1.75, gap * 0.55, -90.0)
	var side: String = _adjacent(tw)[0]
	var side2: String = _adjacent(tw)[1]
	var shelf := on_wall("bookshelf", side, {"center": true})
	if shelf.is_empty():
		on_wall("bookshelf", side2, {"center": true})
	on_wall("plant_pot", tw, {"end": true})

## Fridge, cooker and sink in one working line; a table in the open part of the room.
## Fridge, counter and stove as one unbroken line from a corner, the tall fridge on
## solid wall. Returns true when the whole line went in.
func _kitchen_line() -> bool:
	for w in ORDER[door_wall]:
		var rot := _rot(w)
		var widths := []
		for kind in ["fridge", "kitchen_counter", "stove"]:
			var a := _turned(kind, rot)
			widths.append(a.size.x if w in ["n", "s"] else a.size.z)
		var total: float = widths[0] + widths[1] + widths[2] + 0.04
		for s in (_free[w] as Array).duplicate():
			if s.y - s.x < total:
				continue
			for flip in [false, true]:
				var dir := -1.0 if flip else 1.0
				var start: float = s.y if flip else s.x
				var f0: float = start if not flip else start - widths[0]
				var clear := true
				for win in windows[w]:
					if win.y > f0 and win.x < f0 + widths[0]:
						clear = false
				if not clear:
					continue
				var fr := on_wall("fridge", w, _l("Fridge", "house_kitchen").merged({"at": start + dir * widths[0] * 0.5}))
				if fr.is_empty():
					continue
				var c_at: float = start + dir * (widths[0] + 0.02 + widths[1] * 0.5)
				var counter := on_wall("kitchen_counter", w, {"at": c_at, "label": "Kitchen Cupboards", "table": "house_kitchen", "any_window": true})
				var st_at: float = start + dir * (widths[0] + widths[1] + 0.04 + widths[2] * 0.5)
				var st := on_wall("stove", w, {"at": st_at, "any_window": true})
				if counter.is_empty():
					_first_wall("kitchen_counter", "", {"label": "Kitchen Cupboards", "table": "house_kitchen", "any_window": true})
				if st.is_empty():
					if not counter.is_empty():
						st = beside(counter, "stove", -1 if flip else 1, 0.01)
					if st.is_empty():
						_first_wall("stove", "", {})
				return true
	return _kitchen_ell()

## For a room too narrow for one straight line: counter and stove along one wall from a
## corner, the fridge on the wall that meets it there.
func _kitchen_ell() -> bool:
	for w in ORDER[door_wall]:
		var ca := _turned("kitchen_counter", _rot(w))
		var sa := _turned("stove", _rot(w))
		var cw: float = ca.size.x if w in ["n", "s"] else ca.size.z
		var cd: float = ca.size.z if w in ["n", "s"] else ca.size.x
		var sw: float = sa.size.x if w in ["n", "s"] else sa.size.z
		for s in (_free[w] as Array).duplicate():
			if s.y - s.x < cw + sw + 0.02:
				continue
			for flip in [false, true]:
				var dir := -1.0 if flip else 1.0
				var e: float = s.y if flip else s.x
				if minf(e, _wall_len(w) - e) > 0.2:
					continue
				var corner := _wall_point(w, e)
				var spot := _ell_fridge_spot(w, corner, cd)
				if spot.is_empty():
					continue
				var counter := on_wall("kitchen_counter", w, {"at": e + dir * cw * 0.5, "label": "Kitchen Cupboards", "table": "house_kitchen", "any_window": true})
				if counter.is_empty():
					continue
				if on_wall("stove", w, {"at": e + dir * (cw + 0.02 + sw * 0.5), "any_window": true}).is_empty():
					_first_wall("stove", "", {})
				if on_wall("fridge", spot.wall, _l("Fridge", "house_kitchen").merged({"at": spot.at})).is_empty():
					_first_wall("fridge", "", _l("Fridge", "house_kitchen"))
				return true
	return false

## A clear, window-free place for the fridge on a wall meeting `corner`, just past the
## counter's depth.
func _ell_fridge_spot(w: String, corner: Vector2, depth: float) -> Dictionary:
	for adj in _adjacent(w):
		var fa := _turned("fridge", _rot(adj))
		var fw: float = fa.size.x if adj in ["n", "s"] else fa.size.z
		var l := _wall_len(adj)
		for t in [depth + 0.03 + fw * 0.5, l - depth - 0.03 - fw * 0.5]:
			if _wall_point(adj, t).distance_to(corner) > depth + fw + 0.3:
				continue
			var t0: float = t - fw * 0.5
			var t1: float = t + fw * 0.5
			var inside := false
			for sp in _free[adj]:
				if sp.x <= t0 and sp.y >= t1:
					inside = true
			var blocked := false
			for win in windows[adj]:
				if win.y > t0 and win.x < t1:
					blocked = true
			if inside and not blocked:
				return {"wall": adj, "at": t}
	return {}

func _kitchen(with_table: bool) -> void:
	if _kitchen_line():
		if with_table and minf(rect.size.x, rect.size.y) >= 2.9:
			center_piece("dining_table", 0.0 if rect.size.x >= rect.size.y else 90.0, 0.42)
		return
	var w := best_wall(3.6, "far")
	if w == "":
		w = best_wall(2.5, "far")
	if w == "":
		w = _far()
	# The sink counter may run under a window; the tall units may not.
	var counter := on_wall("kitchen_counter", w, {"label": "Kitchen Cupboards", "table": "house_kitchen", "any_window": true})
	if counter.is_empty():
		for alt in ORDER[door_wall]:
			counter = on_wall("kitchen_counter", alt, {"label": "Kitchen Cupboards", "table": "house_kitchen", "any_window": true})
			if not counter.is_empty():
				w = alt
				break
	var st := beside(counter, "stove", 1, 0.01)
	if st.is_empty():
		st = beside(counter, "stove", -1, 0.01)
	if st.is_empty():
		_first_wall("stove", "", {})
	var fr := beside(counter, "fridge", -1, 0.02)
	if fr.is_empty():
		fr = beside(counter, "fridge", 1, 0.02)
	if fr.is_empty():
		_first_wall("fridge", "", _l("Fridge", "house_kitchen"))
	if _wall_len(w) > 5.2:
		_first_wall("pantry_cabinet", w, {})
	if with_table and minf(rect.size.x, rect.size.y) >= 2.9:
		center_piece("dining_table", 0.0 if rect.size.x >= rect.size.y else 90.0, 0.42)

## Headboard on a solid wall, bedside tables, clothes storage on another wall.
func _bedroom(bed_kind: String, store: Dictionary, kid: bool) -> void:
	var a := _aabb(bed_kind)
	var w := best_wall(a.size.x + 0.5, "far")
	if w == "":
		w = _sides()[0]
	var bed := on_wall(bed_kind, w, {"center": not kid, "any_window": true} if best_wall(a.size.x + 0.5, "far") == "" else {"center": not kid})
	if bed.is_empty():
		# Small rooms: a low headboard can sit under the window, as it does in real homes.
		for alt in ORDER[door_wall]:
			bed = on_wall(bed_kind, alt, {"center": true, "any_window": true})
			if not bed.is_empty():
				w = alt
				break
	if not bed.is_empty():
		var left := beside(bed, "nightstand", -1)
		if not kid or left.is_empty():
			beside(bed, "nightstand", 1)
	var sides := _adjacent(w)
	var cl: String = sides[0] if not _has_door(sides[0]) else sides[1]
	var other: String = sides[1] if cl == sides[0] else sides[0]
	var o := store.duplicate()
	o["center"] = true
	var main_kind := "dresser" if kid else "wardrobe"
	var wr := on_wall(main_kind, cl, o)
	if wr.is_empty():
		_first_wall(main_kind, "", store)
	if kid:
		var d := on_wall("desk", other, {"center": true})
		seat(d)
		if d.is_empty():
			on_wall("bookshelf", other, {"center": true})
		else:
			on_wall("bookshelf", cl, {"end": true})
	else:
		on_wall("dresser", OPP[w], {"center": true})
		loose_floor(0.6, 0.6, "loose_valuable", 0.15)

func _has_door(w: String) -> bool:
	for d in doors:
		if d.wall == w:
			return true
	return false

## Everything on the plumbing wall. The tub lies along the wall at the far end.
func _bath(tub: bool) -> void:
	var longw: Array = ["n", "s"] if rect.size.x >= rect.size.y else ["e", "w"]
	var w: String = longw[0] if not _has_door(longw[0]) else longw[1]
	var line: Array = []
	if tub:
		line.append({"kind": "bathtub", "turn": 90.0})
	line.append("toilet")
	line.append(_e("bathroom_cabinet", "Bathroom Cabinet", "bathroom_cabinet"))
	var got := run(w, line, {"gap": 0.12})
	if got.size() < line.size():
		var w2: String = OPP[w]
		for en in line:
			var k: String = en if en is String else en.kind
			var has := false
			for p in got:
				has = has or p.kind == k
			if has:
				continue
			var o: Dictionary = {} if en is String else (en as Dictionary).duplicate()
			o.erase("kind")
			var p := on_wall(k, w2, o)
			if p.is_empty():
				_first_wall(k, "", o)

## One-room living: the bed in the back corner, a sitting area toward the windows.
func _studio() -> void:
	var w := best_wall(2.3, "side")
	if w == "":
		w = _far()
	var bed := on_wall("bed_double", w, {"end": true})
	if not bed.is_empty():
		beside(bed, "nightstand", -1)
	var tv_w: String = OPP[w]
	var tv := on_wall("tv_stand", tv_w, {"center": true})
	var so := _facing_fit(tv, "sofa")
	if so.is_empty():
		so = _first_wall("sofa", "", {})
	on_wall("wardrobe", w, _l("Wardrobe", "house_bedroom"))
	on_wall("bookshelf", door_wall, {"end": true})

## Turns a deep room into private rooms along the windows with a shared space by the
## corridor. Returns false when the room is too shallow to need it.
func _suite(cell: String, cell_w: float) -> bool:
	var f := _far()
	var on_x := f in ["n", "s"]
	var depth := rect.size.y if on_x else rect.size.x
	var span := rect.size.x if on_x else rect.size.y
	if depth < 7.5:
		return false
	var d := 4.7
	# A door already opening into the window strip (a closet, say) rules the suite out.
	for o in doors:
		if o.wall == f:
			return false
		if o.wall in _adjacent(f):
			var from_far: float = float(o.at) if f in ["n", "w"] else _wall_len(o.wall) - float(o.at) - float(o.w)
			if from_far < d + 0.2:
				return false
	var n := maxi(1, int(round(span / cell_w)))
	var cuts := [0.0]
	for i in range(1, n):
		cuts.append(_off_window(f, i * span / n))
	cuts.append(span)
	var ops := []
	for i in n:
		var w_door := minf(1.1, cuts[i + 1] - cuts[i] - 0.5)
		ops.append(Zone.door(cuts[i] + 0.35, w_door, "wood", i % 2 == 0))
	var line := _wall_point(f, 0.0) + _normal(f) * d
	if on_x:
		b.wall_x(line.y, rect.position.x, rect.end.x, y, wall_h, 0.12, "plaster", "plaster", ops, true)
	else:
		b.wall_z(line.x, rect.position.y, rect.end.y, y, wall_h, 0.12, "plaster", "plaster", ops, true)
	var strip: Rect2
	match f:
		"n": strip = Rect2(rect.position, Vector2(rect.size.x, d))
		"s": strip = Rect2(rect.position.x, rect.end.y - d, rect.size.x, d)
		"w": strip = Rect2(rect.position, Vector2(d, rect.size.y))
		_: strip = Rect2(rect.end.x - d, rect.position.y, d, rect.size.y)
	for i in range(1, n):
		var p := _wall_point(f, cuts[i])
		if on_x:
			b.wall_z(p.x, strip.position.y, strip.end.y, y, wall_h, 0.12, "plaster", "plaster", [], true)
		else:
			b.wall_x(p.y, strip.position.x, strip.end.x, y, wall_h, 0.12, "plaster", "plaster", [], true)
	for i in n:
		var a: float = cuts[i] + 0.08
		var c: float = cuts[i + 1] - 0.08
		var r := Rect2(strip.position.x + a, strip.position.y + 0.02, c - a, strip.size.y - 0.1) if on_x else Rect2(strip.position.x + 0.02, strip.position.y + a, strip.size.x - 0.1, c - a)
		if f == "s":
			r.position.y = strip.position.y + 0.08
		elif f == "e":
			r.position.x = strip.position.x + 0.08
		Interiors.make(z, b, {"rect": r, "auto": true, "no_thermal": true}, y, int(rng.seed) + 31 + i).fill(cell)
	reserve(strip)
	_cut(f, -1.0, span + 1.0)
	# Keep the floor in front of each new door open.
	for i in n:
		var door_mid: float = cuts[i] + 0.35 + 0.55
		var q := _wall_point(f, door_mid) + _normal(f) * (d + 0.42)
		var half := Vector2(0.7, 0.42) if on_x else Vector2(0.42, 0.7)
		placed.append(Rect2(q - half, half * 2.0))
	return true

## Moves a partition off any window it would run into.
func _off_window(w: String, t: float) -> float:
	for s in windows[w]:
		if t > float(s.x) - 0.2 and t < float(s.y) + 0.2:
			return float(s.x) - 0.2 if t - float(s.x) < float(s.y) - t else float(s.y) + 0.2
	return t

func _office_cell() -> void:
	var d := _desk_set(_far(), "desk", "Desk", "office_desk")
	var s := _sides()
	on_wall("filing_cabinet", s[0], {"label": "Filing Cabinet", "table": "office_desk", "end": true})
	on_wall("bookshelf", s[1], {"center": true})
	if rect.size.x * rect.size.y > 16.0:
		on_wall("chair", door_wall, {"end": true})
		on_wall("plant_pot", s[0], {})
	loose_on(d, "loose_tech", 0.25)

func _exec_cell() -> void:
	var d := _desk_set(_far(), "desk", "Executive Desk", "office_desk")
	var s := _sides()
	run(s[0], ["bookshelf", "bookshelf", _e("filing_cabinet", "Private Files", "office_desk")])
	var so := on_wall("sofa", s[1], {"center": true})
	if not so.is_empty():
		rel(so, "coffee_table", 0.0, 1.05)
	on_wall("plant_pot", door_wall, {"end": true})
	loose_on(d, "loose_valuable", 0.2)

## The shared space outside a row of private offices: desks along the side walls.
func _bullpen() -> void:
	var s := _sides()
	_work_desk(s[0])
	_work_desk(s[1])
	_desk_island()
	_first_wall("copier", door_wall, {})
	_first_wall("filing_cabinet", door_wall, {})
	on_wall("plant_pot", door_wall, {"end": true})

## A back-to-back bank of machines down the middle of a large laundromat.
func _machine_island() -> void:
	if minf(rect.size.x, rect.size.y) < 7.0:
		return
	var a := _aabb("washer")
	var along_x := rect.size.x >= rect.size.y
	var length := rect.size.x if along_x else rect.size.y
	var pitch := a.size.x + 0.02
	var count := mini(14, int((length - 5.0) / pitch))
	var mid := rect.get_center()
	var base := 0.0 if along_x else 90.0
	for i in count:
		var off := (i - (count - 1) * 0.5) * pitch
		var c := Vector3(mid.x + off, y, mid.y) if along_x else Vector3(mid.x, y, mid.y + off)
		for turn in [base, base + 180.0]:
			var bs := Basis(Vector3.UP, deg_to_rad(turn))
			_commit("washer", c - bs * Vector3(a.get_center().x, 0, a.position.z - 0.01), turn, {})

## Back-to-back desks down the middle of an open office, with aisles on both sides.
func _desk_island() -> void:
	if minf(rect.size.x, rect.size.y) < 6.0:
		return
	var a := _aabb("desk")
	var along_x := rect.size.x >= rect.size.y
	var length := rect.size.x if along_x else rect.size.y
	var pitch := a.size.x + 0.45
	var count := int((length - 3.0) / pitch)
	var mid := rect.get_center()
	for i in count:
		var off := (i - (count - 1) * 0.5) * pitch
		var c := Vector3(mid.x + off, y, mid.y) if along_x else Vector3(mid.x, y, mid.y + off)
		var base := 0.0 if along_x else 90.0
		for turn in [base, base + 180.0]:
			var bs := Basis(Vector3.UP, deg_to_rad(turn))
			var d := _commit("desk", c - bs * Vector3(a.get_center().x, 0, a.position.z), turn, {})
			seat(d)

## A secretary's desk and visitor chairs in front of an executive office.
func _anteroom() -> void:
	var s := _sides()
	var d := _work_desk(s[0])
	loose_on(d, "loose_tech", 0.15)
	_waiting(s[1], 3)
	_first_wall("filing_cabinet", door_wall, {})

## Faces `kind` toward `parent`, sliding it sideways or closer to clear doorways.
func _facing_fit(parent: Dictionary, kind: String) -> Dictionary:
	if parent.is_empty():
		return {}
	var pa := _aabb(parent.kind)
	var ca := _aabb(kind)
	for dist in [2.3, 2.0, 1.7, 1.4]:
		for off in [0.0, -0.5, 0.5, -1.0, 1.0, -1.5, 1.5]:
			var p := rel(parent, kind, pa.get_center().x + ca.get_center().x + off, pa.end.z + dist + ca.end.z, 180.0)
			if not p.is_empty():
				return p
	return {}

## Seating along a wall, pairs of chairs with a plant between groups.
func _waiting(w: String, n: int) -> void:
	var list := []
	for i in n:
		list.append("chair")
	var got := run(w, list, {"gap": 0.12})
	if got.size() >= 2:
		beside(got[got.size() - 1], "plant_pot", 1, 0.15)

## Cubicles in pods of four, their panels meeting in the middle of each pod.
func _cubicles() -> void:
	var a := _aabb("cubicle")
	var cw := a.size.x
	var aisle := 1.3
	var pod := cw * 2.0 + aisle
	var nx := maxi(1, int((rect.size.x - aisle) / pod))
	var nz := maxi(1, int((rect.size.y - aisle) / pod))
	var k := 0
	var cells := [[1, 1, 0.0], [-1, 1, -90.0], [-1, -1, 180.0], [1, -1, 90.0]]
	# Pods sit toward the windows when a row of desks will line the corridor wall.
	var shift := Vector2.ZERO
	if minf(rect.size.x, rect.size.y) >= 9.5:
		shift = _normal(_far()) * -1.0 * 1.45
	for i in nx:
		for j in nz:
			var c := rect.position + Vector2((i + 0.5) * rect.size.x / nx, (j + 0.5) * rect.size.y / nz) + shift
			for e in cells:
				var pos := Vector3(c.x + e[0] * cw * 0.5, y, c.y + e[1] * cw * 0.5)
				var p := _commit("cubicle", pos, e[2])
				if p.is_empty():
					continue
				k += 1
				var bs := Basis(Vector3.UP, deg_to_rad(float(e[2])))
				if k % 4 == 1:
					var cab := pos + bs * Vector3(0.92, 0, 0.72)
					z.container(b.root, "filing_cabinet", cab, float(e[2]), "Desk Drawers", "office_desk")
				elif k % 3 == 0:
					z.loose(b.root, pos + bs * Vector3(0.2, 0.78, -0.8), "loose_tech", 0.3)
	# A single row along the corridor wall, backs to it, leaving an aisle to the pods.
	if minf(rect.size.x, rect.size.y) >= 9.5:
		var l := _wall_len(door_wall)
		var count := int(l / 2.55)
		for i in count:
			var c := on_wall("cubicle", door_wall, {"at": (i + 0.5) * l / count})
			if not c.is_empty() and i % 3 == 1:
				var bs := Basis(Vector3.UP, deg_to_rad(float(c.rot)))
				z.loose(b.root, (c.pos as Vector3) + bs * Vector3(0.2, 0.78, -0.8), "loose_tech", 0.2)
	_first_wall("copier", "", {})
	_first_wall("water_cooler", "", {})
	on_wall("plant_pot", _far(), {})

## Kitchen line on the back wall, a serving counter in front of it, tables out front.
func _cafeteria() -> void:
	var f := _far()
	var line := run(f, ["fridge", "fridge", _e("fridge", "Kitchen Fridge", "house_kitchen"), "stove", "stove", "kitchen_counter", "kitchen_counter", "kitchen_counter"])
	var n := _normal(f)
	var along_x := f in ["n", "s"]
	var span := rect.size.x if along_x else rect.size.y
	var depth := rect.size.y if along_x else rect.size.x
	var serve_d := 2.6
	# Serving counters with a gap at one end for staff.
	var c := 1.6
	while c < span - 3.0:
		var wp := _wall_point(f, c + 0.8) + n * serve_d
		_commit("display_case", Vector3(wp.x, y, wp.y), _rot(f) + 180.0, {})
		c += 1.62
	var d0 := serve_d + 2.0
	var rows := maxi(1, int((depth - d0 - 1.4) / 2.9))
	var cols := maxi(1, int((span - 1.4) / 2.9))
	for j in rows:
		for i in cols:
			var t := (i + 0.5) * span / cols
			var dd := d0 + (j + 0.5) * (depth - d0 - 1.2) / rows
			var wp := _wall_point(f, t) + n * dd
			_commit("dining_table", Vector3(wp.x, y, wp.y), 0.0, {})
	var s := _sides()
	on_wall("vending", s[0], {"end": true})
	on_wall("vending", s[0], {})
	on_wall("water_cooler", s[1], {"end": true})
	if line.is_empty():
		loot("fridge", "Kitchen Fridge", "house_kitchen")
	mark("stain", 0.4, 0.6, 1.4)

## Booths along the street windows, the counter and kitchen at the back.
func _diner() -> void:
	var sw := _street_wall()
	var l := _wall_len(sw)
	var t := 1.2
	while t < l - 1.2:
		on_wall("diner_booth", sw, {"at": t, "turn": 90.0, "any_window": true})
		t += 2.3
	var back: String = OPP[sw]
	run(back, ["stove", "stove", _e("fridge", "Diner Fridge", "house_kitchen"), "kitchen_counter", "kitchen_counter", "fridge"])
	var n := _normal(back)
	var bl := _wall_len(back)
	var c := 1.4
	while c < bl - 2.6:
		var wp := _wall_point(back, c + 0.8) + n * 2.4
		_commit("display_case", Vector3(wp.x, y, wp.y), _rot(back) + 180.0, {})
		c += 1.62
	# Loose tables fill the floor between the booths and the counter.
	var depth := rect.size.y if sw in ["n", "s"] else rect.size.x
	var mid_d := (2.3 + depth - 3.2) * 0.5
	var cols := maxi(1, int((l - 2.0) / 3.4))
	for i in cols:
		var wp := _wall_point(sw, (i + 0.5) * l / cols) + _normal(sw) * mid_d
		_commit("dining_table", Vector3(wp.x, y, wp.y), 0.0, {})
	mark("stain", 0.5, 0.5, 1.2)

## Racks in two facing rows along the room, cold aisle between them.
func _rack_rows(along_x: bool) -> void:
	var walls: Array = ["n", "s"] if along_x else ["w", "e"]
	var k := 0
	for w in walls:
		if w == door_wall:
			continue
		var l := _wall_len(w)
		var count := int((l - 2.4) / 0.64)
		for i in count:
			var o := {"at": 1.2 + (i + 0.5) * 0.64}
			k += 1
			if k % 4 == 1:
				o.merge(_l("Server Rack", "server_rack"))
			on_wall("server_rack", w, o)
	if door_wall in walls:
		var mid_w: String = OPP[door_wall]
		var d := _normal(mid_w)
		var l := _wall_len(mid_w)
		var count := int((l - 2.4) / 0.64)
		for i in count:
			var wp := _wall_point(mid_w, 1.2 + (i + 0.5) * 0.64) + d * 2.9
			_commit("server_rack", Vector3(wp.x, y, wp.y), _rot(mid_w) + 180.0, {})

## Holding cells behind bars, with a cot and toilet in each, and a walkway at the door.
func _cells() -> void:
	var f := _far()
	var along := f in ["n", "s"]
	var span := rect.size.x if along else rect.size.y
	var depth := rect.size.y if along else rect.size.x
	var bar_d := depth - maxf(2.8, depth * 0.45)
	var n := _normal(f)
	var count := maxi(1, int(span / 3.05))
	var pitch := span / count
	# The last section stands open: someone broke out.
	for i in count:
		if i == count - 1:
			continue
		var wp := _wall_point(f, (i + 0.5) * pitch) + n * bar_d
		_commit("cell_bars", Vector3(wp.x, y, wp.y), _rot(f), {})
	for i in count:
		var t := (i + 0.5) * pitch
		on_wall("cot", f, {"at": t - 0.6})
		on_wall("toilet", f, {"at": t + 0.6})
	mark("stain", 0.5, 0.5, 1.0)
