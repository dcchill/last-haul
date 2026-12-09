class_name KitDresser
extends RefCounted
## Dresses an existing shell room with kit props from its room data: a world-space rectangle,
## a kind ("lab", "office", "hall", "utility"), the world position of each doorway and any
## rectangles already taken by hand-placed furniture. Deterministic: the same room and seed
## give the same layout. Gameplay is protected by rules, not by luck:
##   - every footprint lies inside the room, clear of doorways (DOOR_CLEAR) and of the
##     rectangles in `occupied`;
##   - floor props keep AISLE between each other, so a path always remains;
##   - nothing deeper than DEPTH_SHARE of the room's short side goes against a wall;
##   - a room too small for a rule's prop simply gets fewer of them.
## The result is {items: [[name, Transform3D, options]], rects: [[name, Rect2]]}; items go to
## KitLib.merge() or KitLib.instance(). It adds no collision of its own beyond the kit's.

const DOOR_CLEAR := 1.3
const AISLE := 0.6
const WALL_GAP := 0.02
const DEPTH_SHARE := 0.4
const TRIES := 40

## kind -> [[prop, min, max, placement], ...]. Placement: "wall" stands against a wall,
## "centre" stands free (rotated to a quarter turn), "hung" hangs on a wall at the given
## height (the fourth field), "on:<prop>" stands on top of a prop already placed, "loose"
## stands free at any angle: pushed aside or knocked about.
## A prop missing from the kit is skipped, so a rule may name one not built yet.
const RULES := {
	"lab": [["industrial_workbench", 1, 2, "wall"], ["lab_fume_hood", 1, 2, "wall"], ["medical_cabinet", 1, 2, "wall"], ["medical_cart", 1, 1, "centre"],
		["microscope", 1, 1, "on:industrial_workbench"], ["electrical_panel", 1, 1, "hung", 1.2], ["storage_container", 1, 2, "wall"]],
	"office": [["office_desk", 0, 1, "centre"], ["filing_cabinet", 1, 2, "wall"], ["steel_locker", 0, 1, "wall"], ["metal_shelving", 0, 1, "wall"],
		["industrial_wall_lamp", 0, 1, "hung", 2.0]],
	"hall": [["electrical_panel", 1, 1, "hung", 1.2], ["industrial_wall_lamp", 1, 2, "hung", 2.0], ["steel_locker", 0, 2, "wall"],
		["medical_cart", 0, 1, "wall"], ["filing_cabinet", 0, 1, "wall"]],
	"utility": [["metal_shelving", 1, 2, "wall"], ["industrial_workbench", 1, 1, "wall"], ["steel_locker", 0, 1, "wall"], ["storage_container", 2, 3, "wall"],
		["electrical_panel", 1, 2, "hung", 1.2], ["industrial_wall_lamp", 1, 2, "hung", 2.0]],
}

## Extra rules for an abandoned area (options.wear == "abandoned"): what an evacuation
## leaves behind. Placed after RULES, so they only take space that is left.
const STORY := {
	"lab": [["medical_cart", 0, 1, "loose"], ["storage_container", 1, 2, "loose"], ["discarded_disposable_glove", 0, 1, "wall"]],
	"office": [["storage_container", 0, 2, "loose"], ["papers_caught_against_obstacles", 0, 1, "wall"]],
	"hall": [["storage_container", 0, 1, "loose"], ["medical_cart", 0, 1, "loose"], ["fallen_ceiling_panels", 0, 1, "wall"]],
	"utility": [["storage_container", 1, 2, "loose"], ["coiled_extension_cord", 0, 1, "loose"],
		["broken_drywall_chunks", 0, 1, "wall"]],
}
## In an abandoned area, the share of props that have a damaged variant which take it.
const DAMAGED_SHARE := 0.45

## room: {rect: Rect2 (world x, z), y: floor height, kind, doors: [Vector2], occupied: [Rect2],
## seed: int|String, options: {} passed to every module}
static func dress(room: Dictionary) -> Dictionary:
	var rect: Rect2 = room.rect
	var kind: String = room.get("kind", "office")
	var out := {"items": [], "rects": []}
	if not RULES.has(kind):
		push_error("KitDresser: unknown room kind " + kind)
		return out
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(str(room.get("seed", 0)) + "|" + kind + "|" + str(rect))
	var doors: Array = room.get("doors", [])
	var taken: Array = []                       # Rect2 of floor furniture, with its name
	for r: Rect2 in room.get("occupied", []):
		taken.append([r, "occupied"])
	var y: float = room.get("y", 0.0)
	var options: Dictionary = room.get("options", {})
	var placed: Dictionary = {}                 # name -> [transform] for "on:" rules
	var abandoned: bool = options.get("wear", "") in ["abandoned", "contaminated"]
	var open_edges: Array = room.get("open_edges", [])
	var rules: Array = RULES[kind] + (STORY.get(kind, []) if abandoned else [])
	for rule in rules:
		var base: String = rule[0]
		if not KitLib.has(base):
			continue
		var want := rng.randi_range(int(rule[1]), int(rule[2]))
		var mode: String = rule[3]
		for n in want:
			var name := base
			if abandoned and KitLib.has(base + "_damaged") and rng.randf() < DAMAGED_SHARE:
				name = base + "_damaged"
			var item: Array = []
			if mode == "wall" or mode == "centre" or mode == "loose":
				item = _floor_prop(name, mode == "wall", rect, doors, taken, rng, mode == "loose", open_edges)
			elif mode == "hung":
				item = _hung_prop(name, float(rule[4]), rect, doors, out.rects, rng, open_edges)
			elif mode.begins_with("on:"):
				var base_name := mode.get_slice(":", 1)
				item = _on_top(base_name, placed.get(base_name, []), rng)
			if item.is_empty():
				continue
			var xf: Transform3D = item[0]
			xf.origin.y += y
			out.items.append([name, xf, options])
			if item.size() > 1:
				out.rects.append([name, item[1]])
				if mode != "hung":
					taken.append([item[1], name])
			placed[base] = placed.get(base, []) + [xf]
	return out

## Footprint of a module under a transform: the world AABB of its local x/z box.
static func footprint(name: String, xf: Transform3D) -> Rect2:
	var e := KitLib.entry(name)
	var lo := KitLib._v3(e.min)
	var hi := KitLib._v3(e.max)
	var pts: Array[Vector2] = []
	for x in [lo.x, hi.x]:
		for z in [lo.z, hi.z]:
			var p := xf * Vector3(x, 0, z)
			pts.append(Vector2(p.x, p.z))
	var r := Rect2(pts[0], Vector2.ZERO)
	for p in pts:
		r = r.expand(p)
	return r

static func _floor_prop(name: String, at_wall: bool, rect: Rect2, doors: Array, taken: Array, rng: RandomNumberGenerator, free_yaw := false, open_edges: Array = []) -> Array:
	var e := KitLib.entry(name)
	var lo := KitLib._v3(e.min)
	var hi := KitLib._v3(e.max)
	var cx := (lo.x + hi.x) / 2.0
	var short := minf(rect.size.x, rect.size.y)
	if at_wall and (hi.z - lo.z) > short * DEPTH_SHARE:
		return []
	var closed_edges: Array = [0, 1, 2, 3].filter(func(i): return not (i in open_edges))
	if at_wall and closed_edges.is_empty():
		return []
	for _i in TRIES:
		var yaw: float
		var origin: Vector3
		if at_wall:
			var edge: int = closed_edges[rng.randi() % closed_edges.size()]
			# yaw turns the prop's front (+z) to face into the room
			yaw = [0.0, 90.0, 180.0, -90.0][edge]
			var basis := Basis.from_euler(Vector3(0, deg_to_rad(yaw), 0))
			var front := basis * Vector3(0, 0, 1)
			var right := basis * Vector3(1, 0, 0)
			var length := rect.size.x if edge % 2 == 0 else rect.size.y
			var t := rng.randf_range(0.3, maxf(0.3, length - 0.3))
			var wall_pt: Vector3
			match edge:
				0: wall_pt = Vector3(rect.position.x + t, 0, rect.position.y)
				1: wall_pt = Vector3(rect.position.x, 0, rect.position.y + t)
				2: wall_pt = Vector3(rect.position.x + t, 0, rect.end.y)
				_: wall_pt = Vector3(rect.end.x, 0, rect.position.y + t)
			origin = wall_pt + front * (WALL_GAP - lo.z) - right * cx
		else:
			yaw = rng.randf_range(0.0, 360.0) if free_yaw else float(rng.randi() % 4) * 90.0
			var basis2 := Basis.from_euler(Vector3(0, deg_to_rad(yaw), 0))
			var margin := 1.0
			if rect.size.x < 2.0 * margin + 1.0 or rect.size.y < 2.0 * margin + 1.0:
				return []
			origin = Vector3(rng.randf_range(rect.position.x + margin, rect.end.x - margin), 0,
				rng.randf_range(rect.position.y + margin, rect.end.y - margin))
			origin -= basis2 * Vector3(cx, 0, (lo.z + hi.z) / 2.0)
		var xf := Transform3D(Basis.from_euler(Vector3(0, deg_to_rad(yaw), 0)), origin)
		var fp := footprint(name, xf)
		if not rect.grow(0.01).encloses(fp):
			continue
		if not _clear(fp, doors, taken):
			continue
		return [xf, fp]
	return []

static func _hung_prop(name: String, height: float, rect: Rect2, doors: Array, rects: Array, rng: RandomNumberGenerator, open_edges: Array = []) -> Array:
	var e := KitLib.entry(name)
	var cx := (float(e.min[0]) + float(e.max[0])) / 2.0
	var closed_edges: Array = [0, 1, 2, 3].filter(func(i): return not (i in open_edges))
	if closed_edges.is_empty():
		return []
	for _i in TRIES:
		var edge: int = closed_edges[rng.randi() % closed_edges.size()]
		var yaw: float = [0.0, 90.0, 180.0, -90.0][edge]
		var basis := Basis.from_euler(Vector3(0, deg_to_rad(yaw), 0))
		var right := basis * Vector3(1, 0, 0)
		var length := rect.size.x if edge % 2 == 0 else rect.size.y
		var t := rng.randf_range(0.6, maxf(0.6, length - 0.6))
		var wall_pt: Vector3
		match edge:
			0: wall_pt = Vector3(rect.position.x + t, height, rect.position.y)
			1: wall_pt = Vector3(rect.position.x, height, rect.position.y + t)
			2: wall_pt = Vector3(rect.position.x + t, height, rect.end.y)
			_: wall_pt = Vector3(rect.end.x, height, rect.position.y + t)
		var xf := Transform3D(basis, wall_pt - right * cx)
		var fp := footprint(name, xf)
		if not rect.grow(0.01).encloses(fp):
			continue
		var near_door := false
		for d: Vector2 in doors:
			if fp.grow(0.8).has_point(d):
				near_door = true
		if near_door:
			continue
		var crowded := false
		for r in rects:
			if (r[1] as Rect2).grow(0.1).intersects(fp) and (r[0] == name or e.anchor == "wall" and KitLib.entry(r[0]).anchor == "wall"):
				crowded = true
		if crowded:
			continue
		return [xf, fp]
	return []

## Stands a small prop on the work surface of a prop placed earlier.
static func _on_top(base_name: String, bases: Array, rng: RandomNumberGenerator) -> Array:
	if bases.is_empty():
		return []
	var base: Transform3D = bases[rng.randi() % bases.size()]
	var top := _top_of(base_name)
	var half := (float(KitLib.entry(base_name).max[0]) - float(KitLib.entry(base_name).min[0])) / 2.0 - 0.35
	return [Transform3D(base.basis, base.origin + base.basis * Vector3(rng.randf_range(-half, half), top, 0.0))]

## Height of a prop's work surface: the highest broad collision box top below 1.2 m.
static func _top_of(name: String) -> float:
	var top := 0.0
	for b in KitLib.entry(name).boxes:
		var t: float = float(b[0][1]) + float(b[1][1]) / 2.0
		if float(b[1][0]) > 0.5 and float(b[1][2]) > 0.3 and t < 1.2:
			top = maxf(top, t)
	return top

static func _clear(fp: Rect2, doors: Array, taken: Array) -> bool:
	for d: Vector2 in doors:
		if fp.grow(DOOR_CLEAR).has_point(d):
			return false
	for t in taken:
		if (t[0] as Rect2).grow(AISLE * 0.5).intersects(fp.grow(AISLE * 0.5)):
			return false
	return true
