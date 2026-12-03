extends Node
## Generates the Eidolon scenes from layout.gd + specs.gd:
##   godot --headless --path . res://tools/maps/eidolon/build.tscn
## It OVERWRITES scenes/maps/eidolon, so change the generator and rebuild rather
## than hand-editing those scenes. Greybox milestone (M3): placeholder materials,
## simple shells, layout fidelity first.

const L := preload("res://tools/maps/eidolon/layout.gd")
const Specs := preload("res://tools/maps/eidolon/specs.gd")
const Gen := preload("res://tools/maps/everglades/gen.gd")
const Shells := preload("res://tools/maps/everglades/shells.gd")
const ROOT := "res://scenes/maps/eidolon/"

## Surface buildings: spec key -> world centre (x, z).
const PLACEMENTS := {
	"eidolon_hq": Vector2(194.5, 155.0),
	"eidolon_garage": Vector2(410.0, 65.5),
	"eidolon_rd": Vector2(404.0, 239.5),
	"eidolon_security": Vector2(341.0, 419.0),
}

var failed := false

func _ready() -> void:
	for dir in ["districts", "meshes", "buildings"]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ROOT + dir))

	var ground := Node3D.new()
	ground.name = "Ground"
	_land(ground)
	_roads(ground)
	_water(ground)
	Gen.save_scene(ground, ROOT + "districts/ground.tscn")
	ground.free()

	var barriers := Node3D.new()
	barriers.name = "Barriers"
	_trees(barriers)
	_bounds_wall(barriers)
	Gen.save_scene(barriers, ROOT + "districts/barriers.tscn")
	barriers.free()

	var buildings := Node3D.new()
	buildings.name = "Buildings"
	_buildings(buildings)
	_sub_roof(buildings)
	_skybridge(buildings)
	_stair_towers(buildings)
	_depot_ramp(buildings)
	_garage_pit(buildings)
	Gen.save_scene(buildings, ROOT + "districts/buildings.tscn")
	buildings.free()

	var dressing := Node3D.new()
	dressing.name = "Dressing"
	(load("res://tools/maps/eidolon/dressing.gd") as GDScript).new().build(dressing)
	Gen.save_scene(dressing, ROOT + "districts/dressing.tscn")
	dressing.free()

	var encounters := Node3D.new()
	encounters.name = "Encounters"
	_encounters(encounters)
	Gen.save_scene(encounters, ROOT + "districts/encounters.tscn")
	encounters.free()

	var zone: Node3D = (load("res://scripts/world/zone_eidolon.gd") as GDScript).new()
	zone.name = "Eidolon"
	var first: Array = L.INSERTIONS[0]
	zone.dev_spawn = Gen.at(Vector3(first[1].x, 0.1, first[1].y), first[2])
	for district in ["ground", "barriers", "buildings", "dressing", "encounters"]:
		zone.add_child((load(ROOT + "districts/%s.tscn" % district) as PackedScene).instantiate())
	Gen.save_scene(zone, ROOT + "eidolon.tscn")
	zone.free()
	print("BUILD eidolon ", "FAILED" if failed else "done")
	get_tree().quit(1 if failed else 0)

func _problem(text: String) -> void:
	failed = true
	push_error("BUILD " + text)

# ------------------------------------------------------------------ shared mesh helpers

func _mesh(parent: Node3D, mk: MeshKit, node_name: String, casts := false) -> ArrayMesh:
	var mesh := mk.build()
	for i in mesh.get_surface_count():
		mesh.surface_set_material(i, null)
	var path := ROOT + "meshes/eidolon_%s.res" % node_name.to_snake_case()
	if ResourceSaver.save(mesh, path) != OK:
		_problem("cannot save " + path)
	mesh.take_over_path(path)
	var mi := MeshInstance3D.new()
	mi.set_script(load(Gen.MAP + "map_mesh.gd"))
	mi.mesh = mesh
	if not casts:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Gen.node(parent, mi, node_name)
	return mesh

func _body(parent: Node3D, node_name: String, surface: String, pen := 9999.0) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_mask = 0
	body.set_meta("surface", surface)
	body.set_meta("pen_resist", pen)
	body.set_meta("thickness", 0.2)
	Gen.node(parent, body, node_name)
	return body

func _collision_box(body: StaticBody3D, node_name: String, xf: Transform3D, size: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	cs.transform = xf
	Gen.node(body, cs, node_name)

static func _poly(points: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p: Vector2 in points:
		out.append(p)
	return out

static func _rect_plan(r: Array) -> PackedVector2Array:
	return _poly([Vector2(r[0], r[1]), Vector2(r[2], r[1]), Vector2(r[2], r[3]), Vector2(r[0], r[3])])

func _flat(mk: MeshKit, mat: String, corners: Array, y: float) -> void:
	var plan := _poly(corners)
	var tris := Geometry2D.triangulate_polygon(plan)
	if tris.is_empty():
		_problem("cannot triangulate a %s polygon" % mat)
		return
	for i in range(0, tris.size(), 3):
		mk.poly(mat, [Vector3(corners[tris[i]].x, y, corners[tris[i]].y), Vector3(corners[tris[i + 1]].x, y, corners[tris[i + 1]].y), Vector3(corners[tris[i + 2]].x, y, corners[tris[i + 2]].y)], Vector3.UP)

## An upright prism over the plan quad `plan` (world x, z) from y0 to y1: collision on
## `body`, drawn in `mat` unless mk is null.
func _prism(mk: MeshKit, body: StaticBody3D, node_name: String, mat: String, plan: PackedVector2Array, y0: float, y1: float) -> void:
	var points := PackedVector3Array()
	for p in plan:
		points.append(Vector3(p.x, y0, p.y))
		points.append(Vector3(p.x, y1, p.y))
	var shape := ConvexPolygonShape3D.new()
	shape.points = points
	var cs := CollisionShape3D.new()
	cs.shape = shape
	Gen.node(body, cs, node_name)
	if mk != null:
		_extrude(mk, mat, plan, y0, y1)

## Draws the sides and top of any simple plan polygon (world x, z).
func _extrude(mk: MeshKit, mat: String, plan: PackedVector2Array, y0: float, y1: float) -> void:
	var tris := Geometry2D.triangulate_polygon(plan)
	if tris.is_empty():
		_problem("cannot triangulate a %s slab" % mat)
		return
	for i in range(0, tris.size(), 3):
		var top := []
		for k in 3:
			top.append(Vector3(plan[tris[i + k]].x, y1, plan[tris[i + k]].y))
		mk.poly(mat, top, Vector3.UP)
	var turn := 0.0
	for i in plan.size():
		turn += plan[i].cross(plan[(i + 1) % plan.size()])
	for i in plan.size():
		var a := plan[i]
		var b := plan[(i + 1) % plan.size()]
		var d := (b - a).normalized()
		var n := Vector2(d.y, -d.x) * signf(turn)
		mk.quad(mat, Vector3(a.x, y0, a.y), Vector3(b.x, y0, b.y), Vector3(b.x, y1, b.y), Vector3(a.x, y1, a.y), Vector3(n.x, 0, n.y))

# ------------------------------------------------------------------ ground, roads, water

func _land(parent: Node3D) -> void:
	var west: float = L.BOUNDS[0] - L.APRON
	var east: float = L.BOUNDS[2] + L.APRON
	var north: float = L.BOUNDS[1] - L.APRON
	var south: float = L.BOUNDS[3] + L.APRON
	# Openings in the surface slab: the garage stair pit and the depot ramp trench.
	# The substructure roof slab (below) covers the rest of the underground.
	var holes: Array = [
		Rect2(L.GARAGE_PIT.position.x - 1.0, L.GARAGE_PIT.position.y - 1.0, L.GARAGE_PIT.size.x + 2.0, L.GARAGE_PIT.size.y + 2.0),
		Rect2(minf(L.RAMP_TOP.x, L.RAMP_FOOT.x) - 4.0, minf(L.RAMP_TOP.y, L.RAMP_FOOT.y) - 1.0, absf(L.RAMP_TOP.x - L.RAMP_FOOT.x) + 8.0, absf(L.RAMP_TOP.y - L.RAMP_FOOT.y) + 2.0),
	]
	var mk := MeshKit.new()
	# The ground is built as strips between the holes so the pits open through.
	var strips: Array = [north, south]
	var xs := [west, east]
	for h: Rect2 in holes:
		xs.append(h.position.x)
		xs.append(h.end.x)
		strips.append(h.position.y)
		strips.append(h.end.y)
	xs.sort()
	strips.sort()
	for i in strips.size():
		var z0: float = strips[i]
		var z1: float = strips[i + 1] if i + 1 < strips.size() else z0
		if z1 <= z0:
			continue
		# Walk the x range, skipping spans covered by a hole at this z band.
		var spans: Array = [[west, east]]
		for h: Rect2 in holes:
			if z0 >= h.position.y - 0.01 and z1 <= h.end.y + 0.01:
				var next: Array = []
				for s: Array in spans:
					if s[1] <= h.position.x or s[0] >= h.end.x:
						next.append(s)
						continue
					if s[0] < h.position.x:
						next.append([s[0], h.position.x])
					if s[1] > h.end.x:
						next.append([h.end.x, s[1]])
				spans = next
		for s: Array in spans:
			if s[1] - s[0] < 0.1:
				continue
			_flat(mk, "grass", [Vector2(s[0], z0), Vector2(s[1], z0), Vector2(s[1], z1), Vector2(s[0], z1)], 0.0)
	_surface_body(parent, "GroundBody", "grass", _mesh(parent, mk, "Ground"))
	# Pond basins: rim walls from ground level down to the bed, then a bed floor.
	var rim := MeshKit.new()
	var rim_body := _body(parent, "PondRimBody", "dirt")
	for p: Array in L.PONDS:
		_prism(null, rim_body, "Rim", "", _rect_plan([p[0] - 2.0, p[1] - 2.0, p[2] + 2.0, p[3] + 2.0]), L.POND_BED - 0.4, -0.05)
		var bed := _poly([Vector2(p[0], p[1]), Vector2(p[2], p[1]), Vector2(p[2], p[3]), Vector2(p[0], p[3])])
		var tris := Geometry2D.triangulate_polygon(bed)
		for k in range(0, tris.size(), 3):
			rim.poly("dirt", [Vector3(bed[tris[k]].x, L.POND_BED, bed[tris[k]].y), Vector3(bed[tris[k + 1]].x, L.POND_BED, bed[tris[k + 1]].y), Vector3(bed[tris[k + 2]].x, L.POND_BED, bed[tris[k + 2]].y)], Vector3.UP)
	_mesh(parent, rim, "PondRim")

func _surface_body(parent: Node3D, node_name: String, surface: String, mesh: ArrayMesh) -> void:
	var body := _body(parent, node_name, surface)
	body.add_to_group(MapRiverTerrain.GROUND_GROUP, true)
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(mesh.get_faces())
	var cs := CollisionShape3D.new()
	cs.shape = shape
	Gen.node(body, cs, "Faces")

func _roads(parent: Node3D) -> void:
	var mk := MeshKit.new()
	for line: Array in L.ROADS:
		for i in line.size() - 1:
			var a: Vector2 = line[i]
			var b: Vector2 = line[i + 1]
			var dir := (b - a).normalized()
			var side := dir.orthogonal() * (L.ROAD_WIDTH * 0.5)
			_quad_flat(mk, "asphalt", a + side, b + side, b - side, a - side, L.ROAD_M)
	_surface_body(parent, "RoadBody", "concrete", _mesh(parent, mk, "Roads"))

func _quad_flat(mk: MeshKit, mat: String, a: Vector2, b: Vector2, c: Vector2, d: Vector2, y: float) -> void:
	mk.poly(mat, [Vector3(a.x, y, a.y), Vector3(b.x, y, b.y), Vector3(c.x, y, c.y)], Vector3.UP)
	mk.poly(mat, [Vector3(a.x, y, a.y), Vector3(c.x, y, c.y), Vector3(d.x, y, d.y)], Vector3.UP)

func _water(parent: Node3D) -> void:
	for n in L.PONDS.size():
		var p: Array = L.PONDS[n]
		var r := Rect2(p[0], p[1], p[2] - p[0], p[3] - p[1])
		var c := r.get_center()
		Gen.piece(parent, "map_water", "Pond%d" % (n + 1), Transform3D(Basis.IDENTITY, Vector3(c.x, L.POND_SURFACE, c.y)),
			{"size": r.size, "depth": L.POND_SURFACE - L.POND_BED})

# ------------------------------------------------------------------ barriers

## The dense tree ring around the bounds, plus a scatter of trees for silhouette.
func _trees(parent: Node3D) -> void:
	var mk := MeshKit.new()
	var body := _body(parent, "TreeBody", "wood")
	var b := L.BOUNDS
	var t: float = L.TREE_BAND
	var sides := [
		[Vector2(b[0], b[1]), Vector2(b[2], b[1])],
		[Vector2(b[2], b[1]), Vector2(b[2], b[3])],
		[Vector2(b[2], b[3]), Vector2(b[0], b[3])],
		[Vector2(b[0], b[3]), Vector2(b[0], b[1])],
	]
	var i := 0
	for s: Array in sides:
		i += 1
		var a: Vector2 = s[0]
		var e: Vector2 = s[1]
		var dir := (e - a).normalized()
		var side := dir.orthogonal() * L.TREE_THICK
		_prism(mk, body, "TreeBand%d" % i, "concrete_dark", _poly([a, e, e + side, a + side]), -0.05, L.TREE_HEIGHT)
	var holder := Gen.group(parent, "TreeScatter")
	var rng := RandomNumberGenerator.new()
	rng.seed = 6066
	var count := 0
	for k in 340:
		var pick := rng.randi() % 4
		var p := Vector2.ZERO
		match pick:
			0: p = Vector2(rng.randf_range(b[0], b[2]), rng.randf_range(b[1], b[1] + t + 6.0))
			1: p = Vector2(rng.randf_range(b[2] - t - 6.0, b[2]), rng.randf_range(b[1], b[3]))
			2: p = Vector2(rng.randf_range(b[0], b[2]), rng.randf_range(b[3] - t - 6.0, b[3]))
			3: p = Vector2(rng.randf_range(b[0], b[0] + t + 6.0), rng.randf_range(b[1], b[3]))
		if _near_road(p, 10.0):
			continue
		count += 1
		Gen.piece(holder, "map_prop", "Tree%d" % count, Gen.at(Vector3(p.x, 0.0, p.y), rng.randf_range(0.0, 360.0)),
			{"kind": "tree_fir" if rng.randf() < 0.7 else "tree_spruce"})
	_mesh(parent, mk, "TreeBorder", true)

func _near_road(p: Vector2, r: float) -> bool:
	for line: Array in L.ROADS:
		for i in line.size() - 1:
			if Geometry2D.get_closest_point_to_segment(p, line[i], line[i + 1]).distance_to(p) < r:
				return true
	return false

func _bounds_wall(parent: Node3D) -> void:
	var body := _body(parent, "Bounds", "concrete")
	var b := L.BOUNDS
	var t := 1.0
	var bottom := -9.0
	var tall := 20.0 - bottom
	var sides := {
		"North": Rect2(b[0] - t, b[1] - t, b[2] - b[0] + t * 2.0, t),
		"South": Rect2(b[0] - t, b[3], b[2] - b[0] + t * 2.0, t),
		"West": Rect2(b[0] - t, b[1], t, b[3] - b[1]),
		"East": Rect2(b[2], b[1], t, b[3] - b[1]),
	}
	for key: String in sides:
		var r: Rect2 = sides[key]
		var c := r.get_center()
		_collision_box(body, key, Transform3D(Basis.IDENTITY, Vector3(c.x, bottom + tall * 0.5, c.y)), Vector3(r.size.x, tall, r.size.y))

# ------------------------------------------------------------------ buildings

func _buildings(parent: Node3D) -> void:
	for key: String in PLACEMENTS:
		var spec: Dictionary = Specs.BUILDINGS[key].duplicate(true)
		var b: RefCounted = Shells.new()
		b.out_root = ROOT
		b.build(key, spec)
		for w: String in b.warnings:
			print("  building: ", w)
		var inst: Node3D = (load(ROOT + "buildings/%s.tscn" % key) as PackedScene).instantiate()
		inst.name = key.to_pascal_case()
		inst.transform = Gen.at(Vector3(PLACEMENTS[key].x, 0.0, PLACEMENTS[key].y))
		parent.add_child(inst)
	# The substructure: one shell at negative Y, room coords already in world x/z.
	var sub: Dictionary = Specs.BUILDINGS["eidolon_sub"].duplicate(true)
	var sb: RefCounted = Shells.new()
	sb.out_root = ROOT
	sb.build("eidolon_sub", sub)
	for w: String in sb.warnings:
		print("  building: ", w)
	var sub_inst: Node3D = (load(ROOT + "buildings/eidolon_sub.tscn") as PackedScene).instantiate()
	sub_inst.name = "EidolonSub"
	sub_inst.transform = Gen.at(Vector3(0.0, L.SUB_FLOOR, 0.0))
	parent.add_child(sub_inst)

# ------------------------------------------------------------------ skybridge, roof, pits

## The substructure roof: a slab just under the surface (top at -0.6) covering the
## underground footprint, so the surface doesn't fall into the rooms. The garage pit
## and ramp trench open through it.
func _sub_roof(parent: Node3D) -> void:
	var mk := MeshKit.new()
	var body := _body(parent, "SubRoofBody", "concrete")
	var r: Array = Specs.BUILDINGS["eidolon_sub"].roofs[0]
	var x0: float = r[0] - 2.0
	var z0: float = r[1] - 2.0
	var x1: float = r[2] + 2.0
	var z1: float = r[3] + 2.0
	var slab_y := -0.6
	var thick := 0.5
	var pit := Rect2(L.GARAGE_PIT).grow(1.0)
	var trench := Rect2(minf(L.RAMP_TOP.x, L.RAMP_FOOT.x) - 4.0, minf(L.RAMP_TOP.y, L.RAMP_FOOT.y) - 1.0, absf(L.RAMP_TOP.x - L.RAMP_FOOT.x) + 8.0, absf(L.RAMP_TOP.y - L.RAMP_FOOT.y) + 2.0)
	var znorth := minf(pit.position.y, trench.position.y)
	var zsouth := maxf(pit.end.y, trench.end.y)
	var westmost := minf(pit.position.x, trench.position.x)
	var eastmost := maxf(pit.end.x, trench.end.x)
	var pieces: Array = [
		[x0, z0, x1, znorth],
		[x0, zsouth, x1, z1],
		[x0, znorth, westmost, zsouth],
		[eastmost, znorth, x1, zsouth],
	]
	var i := 0
	for p: Array in pieces:
		i += 1
		if p[2] - p[0] < 0.2 or p[3] - p[1] < 0.2:
			continue
		_prism(mk, body, "Slab%d" % i, "concrete", _rect_plan(p), slab_y - thick, slab_y)
	_mesh(parent, mk, "SubRoof", true)

## The garage stair pit: an open cut from the surface down to the shaft tunnel level,
## with a stair flight on its west side and walls around the other three sides.
func _garage_pit(parent: Node3D) -> void:
	var mk := MeshKit.new()
	var body := _body(parent, "GaragePitBody", "concrete")
	var pit := Rect2(L.GARAGE_PIT)
	var floor_y := L.SUB_FLOOR
	_prism(mk, body, "Floor", "concrete", _rect_plan([pit.position.x, pit.position.y, pit.end.x, pit.end.y]), floor_y - 0.4, floor_y)
	var t := 0.4
	_prism(mk, body, "WallN", "concrete", _rect_plan([pit.position.x, pit.position.y, pit.end.x, pit.position.y + t]), floor_y, 0.0)
	_prism(mk, body, "WallE", "concrete", _rect_plan([pit.end.x - t, pit.position.y, pit.end.x, pit.end.y]), floor_y, 0.0)
	_prism(mk, body, "WallS", "concrete", _rect_plan([pit.position.x, pit.end.y - t, pit.end.x, pit.end.y]), floor_y, 0.0)
	# Stair flight down the west side, climbing from the pit floor at the north end up
	# to the surface at the south end (nav walks it downhill the other way).
	var steps := int(-floor_y / 0.18)
	var run := pit.size.y - 3.0
	for s in steps:
		var depth := (s + 1) * (-floor_y / steps)
		var z := pit.position.y + 1.5 + s * (run / steps)
		_collision_box(body, "Tread%d" % s, Transform3D(Basis.IDENTITY, Vector3(pit.position.x + 1.8, floor_y + depth - 0.09, z)), Vector3(3.0, 0.18, run / steps + 0.05))
		mk.box("concrete", Vector3(pit.position.x + 1.8, floor_y + depth - 0.09, z), Vector3(3.0, 0.18, run / steps + 0.05))
	_mesh(parent, mk, "GaragePit", true)

## The traversable skybridge between HQ and R&D, over the road.
func _skybridge(parent: Node3D) -> void:
	var mk := MeshKit.new()
	var body := _body(parent, "SkybridgeBody", "concrete")
	var r: Array = L.BRIDGE
	var plan := _rect_plan(r)
	_prism(mk, body, "Slab", "concrete", plan, L.BRIDGE_Y - 0.25, L.BRIDGE_Y)
	_prism(mk, body, "WallN", "concrete", _poly([Vector2(r[0], r[1]), Vector2(r[2], r[1]), Vector2(r[2], r[1] + 0.3), Vector2(r[0], r[1] + 0.3)]), L.BRIDGE_Y, L.BRIDGE_Y + 1.1)
	_prism(mk, body, "WallS", "concrete", _poly([Vector2(r[0], r[3] - 0.3), Vector2(r[2], r[3] - 0.3), Vector2(r[2], r[3]), Vector2(r[0], r[3])]), L.BRIDGE_Y, L.BRIDGE_Y + 1.1)
	_prism(mk, body, "Roof", "metal_galv", plan, L.BRIDGE_Y + 3.0, L.BRIDGE_Y + 3.15)
	_mesh(parent, mk, "Skybridge", true)

## Roof access stair towers so the skybridge route is walkable end to end.
func _stair_towers(parent: Node3D) -> void:
	for t: Array in L.TOWERS:
		var key: String = t[0]
		var at: Vector2 = t[1]
		var top: float = L.BRIDGE_Y + 0.25
		var mk := MeshKit.new()
		var body := _body(parent, key.to_pascal_case() + "Body", "concrete")
		# Shaft: four corner posts + landing, open south side for entry.
		var w := 2.4
		for corner: Array in [[-1.0, -1.0], [1.0, -1.0], [-1.0, 1.0], [1.0, 1.0]]:
			var cx: float = at.x + corner[0] * (w - 0.2)
			var cz: float = at.y + corner[1] * (w - 0.2)
			_prism(mk, body, "Post", "concrete", _rect_plan([cx - 0.2, cz - 0.2, cx + 0.2, cz + 0.2]), -0.05, top + 0.4)
		_prism(mk, body, "Landing", "concrete", _rect_plan([at.x - w, at.y + w * 0.2, at.x + w, at.y + w]), top, top + 0.25)
		var steps := int((top + 0.25) / 0.18)
		for s in steps:
			var y := (s + 1) * ((top + 0.25) / steps)
			var z := at.y + w - 0.3 - s * ((w * 0.8) / steps)
			_collision_box(body, "Tread%d" % s, Transform3D(Basis.IDENTITY, Vector3(at.x, y - 0.09, z)), Vector3(w * 2.0 - 0.4, 0.18, 0.3))
			mk.box("concrete", Vector3(at.x, y - 0.09, z), Vector3(w * 2.0 - 0.4, 0.18, 0.3))
		_mesh(parent, mk, key.to_pascal_case(), true)

## The depot vehicle ramp: descends from the west service track into the depot's
## south door, through a cut in the ground slab. Collision: two ramp wedges.
func _depot_ramp(parent: Node3D) -> void:
	var mk := MeshKit.new()
	var body := _body(parent, "DepotRampBody", "concrete")
	var top := Vector2(L.RAMP_TOP.x, L.RAMP_TOP.y)
	var foot := Vector2(L.RAMP_FOOT.x, L.RAMP_FOOT.y)
	var w: float = L.RAMP_WIDTH * 0.5
	var dir := (foot - top).normalized()
	var side := dir.orthogonal() * w
	var y0 := -0.05
	var y1 := L.SUB_FLOOR
	var pts := PackedVector3Array()
	for v in [top + side, top - side, foot - side, foot + side]:
		pts.append(Vector3(v.x, y0, v.y))
		pts.append(Vector3(v.x, y1 - 0.4, v.y))
	var shape := ConvexPolygonShape3D.new()
	shape.points = pts
	var cs := CollisionShape3D.new()
	cs.shape = shape
	Gen.node(body, cs, "Wedge")
	var corners := [top + side, top - side, foot - side, foot + side]
	for k in 4:
		var a: Vector2 = corners[k]
		var b: Vector2 = corners[(k + 1) % 4]
		mk.quad("concrete_dark", Vector3(a.x, y0, a.y), Vector3(b.x, y0, b.y), Vector3(b.x, y1 - 0.4, b.y), Vector3(a.x, y1 - 0.4, a.y), Vector3(side.x, 0, side.y).normalized() if k % 2 == 0 else -Vector3(side.x, 0, side.y).normalized())
	var tris := Geometry2D.triangulate_polygon(_poly(corners))
	for k in range(0, tris.size(), 3):
		var q := []
		for j in 3:
			var v: Vector2 = corners[tris[k + j]]
			var t := inverse_lerp(y0, y1, y1 - 0.4)
			q.append(Vector3(v.x, lerpf(y0, y1 - 0.4, float(tris[k + j]) * 0.0), v.y))
		# The sloped surface: interpolate y along the ramp direction.
		mk.poly("asphalt", _ramp_tri(corners, tris, k, y0, y1 - 0.4), Vector3.UP)
	_mesh(parent, mk, "DepotRamp", true)

func _ramp_tri(corners: Array, tris: PackedInt32Array, k: int, y0: float, y1: float) -> Array:
	var top := Vector2(L.RAMP_TOP.x, L.RAMP_TOP.y)
	var foot := Vector2(L.RAMP_FOOT.x, L.RAMP_FOOT.y)
	var span := top.distance_to(foot)
	var out := []
	for j in 3:
		var v: Vector2 = corners[tris[k + j]]
		var t := clampf(inverse_lerp(0.0, span, Geometry2D.get_closest_point_to_segment(v, top, foot).distance_to(top)), 0.0, 1.0)
		out.append(Vector3(v.x, lerpf(y0, y1, t), v.y))
	return out

# ------------------------------------------------------------------ encounters

func _encounters(parent: Node3D) -> void:
	var ins := Gen.group(parent, "Insertions")
	for def: Array in L.INSERTIONS:
		Gen.piece(ins, "map_insertion", String(def[0]).to_pascal_case(), Gen.at(Vector3(def[1].x, 0.1, def[1].y), def[2]), {"id": def[0]})
	var ex := Gen.group(parent, "Extracts")
	for def: Array in L.EXTRACTS:
		Gen.piece(ex, "map_extraction", String(def[0]).to_pascal_case(), Gen.at(def[2]),
			{"id": def[0], "title": def[1], "radius": def[3], "countdown": def[4], "noise_radius": def[5], "needs_power": def[6]})
	Gen.piece(ex, "map_switchgear", "SubSwitchgear", Gen.at(L.SUB_SWITCHGEAR), {})
