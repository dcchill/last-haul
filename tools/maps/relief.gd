extends RefCounted
## Where a map's ground must stay flat, and whether its terrain respects that. Relief
## only goes in open ground: buildings, paving, fences, doors, big props and the places
## the raid and the tests rely on stay at y = 0.
## Used by relief_check.gd and tests/test_map_scene.gd. Works on a map scene that has
## not been built into a raid.

## Ground this close to something fixed must be flat. It covers one terrain cell's diagonal.
const MARGIN := 1.8
## Props longer than this can't follow a slope, so the ground under them stays flat.
const LARGE_PROP := 1.5
## Corners lower than this off zero count as flat.
const FLAT := 0.02
const BUCKET := 8.0
## Ground meshes that follow the terrain, so they don't keep it flat.
const DRAPED_MESHES := ["ground_patches"]
## Trees, rocks, scrub and thin poles follow a slope however big they are.
const SLOPE_PROPS := ["tree_", "streetlight", "rock", "bush", "log", "stump", "driftwood", "palmetto"]

## Each area: {label, kind, poly: PackedVector2Array (world x, z)}.
var areas: Array = []
var _grid: Dictionary = {}

static func xform_in(root: Node, n: Node) -> Transform3D:
	var t := Transform3D.IDENTITY
	while n != null and n != root:
		if n is Node3D:
			t = (n as Node3D).transform * t
		n = n.get_parent()
	return t

static func follows_slopes(kind: String) -> bool:
	return SLOPE_PROPS.any(func(p): return kind.begins_with(p))

func collect(root: Node) -> void:
	for n: Node in root.find_children("*", "", true, false):
		if _in_terrain(n):
			continue
		if n is MapPiece:
			_piece(root, n as MapPiece)
		elif n is CollisionShape3D:
			_collider(root, n as CollisionShape3D)
		elif n is MeshInstance3D:
			_ground_mesh(root, n as MeshInstance3D)

func _in_terrain(n: Node) -> bool:
	while n != null:
		if n is MapRiverTerrain:
			return true
		n = n.get_parent()
	return false

func _collider(root: Node, cs: CollisionShape3D) -> void:
	var box := cs.shape as BoxShape3D
	if box == null:
		return
	var xf := xform_in(root, cs)
	var half := box.size * 0.5
	var bounds := xf * AABB(-half, box.size)
	# A ground slab is the ground itself; anything high up doesn't touch it.
	if bounds.size.x > 600.0 and bounds.size.z > 400.0 or bounds.position.y > 2.5:
		return
	var path := String(root.get_path_to(cs))
	_rect(xf, Rect2(-half.x, -half.z, box.size.x, box.size.z), MARGIN, "collider", path)

## Low triangles of baked paving, roads and ground dressing.
func _ground_mesh(root: Node, mi: MeshInstance3D) -> void:
	if mi.mesh == null or not mi.mesh is ArrayMesh:
		return
	var file := mi.mesh.resource_path.get_file()
	if file == "ground.res" or DRAPED_MESHES.any(func(d): return file.contains(d)):
		return
	if not (file.contains("paving") or file.contains("street") or file.contains("ground")):
		return
	var xf := xform_in(root, mi)
	for s in mi.mesh.get_surface_count():
		var arrays := mi.mesh.surface_get_arrays(s)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		var count := index.size() if not index.is_empty() else verts.size()
		for k in range(0, count - 2, 3):
			var tri := PackedVector2Array()
			var high := false
			for m in 3:
				var v := xf * verts[index[k + m] if not index.is_empty() else k + m]
				high = high or v.y > 1.0
				tri.append(Vector2(v.x, v.z))
			if high or absf((tri[1] - tri[0]).cross(tri[2] - tri[0])) < 0.01:
				continue
			var grown := Geometry2D.offset_polygon(tri, MARGIN, Geometry2D.JOIN_SQUARE)
			if not grown.is_empty():
				_add("paving", file, grown[0])

func _piece(root: Node, p: MapPiece) -> void:
	var xf := xform_in(root, p)
	var at := Vector2(xf.origin.x, xf.origin.z)
	var label := String(root.get_path_to(p))
	if p is MapBuilding:
		var b := p as MapBuilding
		if b.footprint.has_area():
			_rect(xf, b.footprint, MARGIN, "building", label)
	elif p.building() != null:
		return
	elif p is MapFence:
		_rect(xf, Rect2(0, -0.2, (p as MapFence).length, 0.4), MARGIN, "fence", label)
	elif p is MapDoor:
		_rect(xf, Rect2(0, -0.2, (p as MapDoor).width, 0.4), MARGIN, "door", label)
	elif p is MapInsertion:
		_circle(at, 5.0, "insertion", label)
	elif p is MapExtraction:
		var e := p as MapExtraction
		_circle(at, 3.0, "extract", label)
		var zone := xf * e.zone_offset
		_circle(Vector2(zone.x, zone.z), e.radius + 1.5, "extract", label)
	elif p is MapMark:
		var m := p as MapMark
		_circle(at, m.size * (3.0 if m.kind in ["drag", "crack"] else 1.4) + 0.8, "mark", label)
	elif p is MapLandmark:
		if p.id == "ai_field":
			_circle(at, 25.0, "landmark", label)
		elif p.id == "ai_door":
			_circle(at, 6.0, "landmark", label)
	elif p is MapWater:
		var w := (p as MapWater).size
		_rect(xf, Rect2(-w * 0.5, w), MARGIN, "water", label)
	elif p is MapSwitchgear or p is MapMachineSite:
		_circle(at, 3.0, "fixture", label)
	elif p is MapProp or p is MapContainer or p is MapCatalogContainer:
		var kind := String(p.get("kind") if p.get("kind") != null else "")
		# The wetland generator places these three natural groups at height(p)
		# after sculpting WildRise. Fixed props elsewhere still need level ground.
		if label.begins_with("Wilds/") and p is MapProp and kind in ["sawgrass_clump", "cypress_knees", "fallen_trunk"]:
			return
		if kind == "" or follows_slopes(kind):
			return
		var box: AABB = Props.entry(kind).mesh.get_aabb()
		if maxf(box.size.x, box.size.z) * xf.basis.get_scale().x > LARGE_PROP:
			_rect(xf, Rect2(box.position.x, box.position.z, box.size.x, box.size.z), MARGIN, "prop", label)

func _rect(xf: Transform3D, r: Rect2, margin: float, kind: String, label: String) -> void:
	var grown := r.grow(margin)
	var pts := PackedVector2Array()
	for c: Vector2 in [grown.position, Vector2(grown.end.x, grown.position.y), grown.end, Vector2(grown.position.x, grown.end.y)]:
		var w := xf * Vector3(c.x, 0, c.y)
		pts.append(Vector2(w.x, w.z))
	_add(kind, label, pts)

func _circle(at: Vector2, radius: float, kind: String, label: String) -> void:
	var pts := PackedVector2Array()
	for i in 16:
		pts.append(at + Vector2.from_angle(TAU * i / 16.0) * radius)
	_add(kind, label, pts)

func _add(kind: String, label: String, poly: PackedVector2Array) -> void:
	var box := Rect2(poly[0], Vector2.ZERO)
	for p in poly:
		box = box.expand(p)
	var i := areas.size()
	areas.append({"kind": kind, "label": label, "poly": poly})
	for x in range(floori(box.position.x / BUCKET), floori(box.end.x / BUCKET) + 1):
		for z in range(floori(box.position.y / BUCKET), floori(box.end.y / BUCKET) + 1):
			var key := Vector2i(x, z)
			if not _grid.has(key):
				_grid[key] = PackedInt32Array()
			var list: PackedInt32Array = _grid[key]
			list.append(i)
			_grid[key] = list

## The first fixed thing whose flat area covers `p`, or -1.
func blocked(p: Vector2) -> int:
	for i: int in _grid.get(Vector2i(floori(p.x / BUCKET), floori(p.y / BUCKET)), PackedInt32Array()):
		if Geometry2D.is_point_in_polygon(p, areas[i].poly):
			return i
	return -1

static func terrains(root: Node) -> Array:
	return root.find_children("*", "Node3D", true, false).filter(func(n): return n is MapRiverTerrain)

## Rises, and cuts that can't hold water, over ground that must stay flat. Rivers and
## wet cuts are left to the map's own design: bridges and piers stand over them.
## Returns {feature, area, kind, count, at: Vector2}, one per feature and fixed thing.
func violations(root: Node) -> Array:
	var out: Dictionary = {}
	for terrain: MapRiverTerrain in terrains(root):
		var origin := xform_in(root, terrain).origin
		var offset := Vector2(origin.x, origin.z)
		var all := terrain.get_children().filter(func(c): return c is RiverChannel and (c.dry or c.raised))
		# Each feature alone, so a violation can name it.
		for c: RiverChannel in all:
			var probe := MapRiverTerrain.new()
			probe.size = terrain.size
			probe.cell = terrain.cell
			var copy := c.duplicate() as RiverChannel
			probe.add_child(copy)
			probe.compute_heights()
			for corner: Vector3 in probe.shaped_corners(FLAT):
				var p := Vector2(corner.x, corner.z) + offset
				var i := blocked(p)
				if i < 0:
					continue
				var key := "%s|%d" % [c.name, i]
				if not out.has(key):
					out[key] = {"feature": String(c.name), "area": areas[i].label, "kind": areas[i].kind, "count": 0, "at": p}
				out[key].count += 1
			probe.free()
	return out.values()

## A top-down picture: flat areas, relief and a grid line every 50 m (brighter every 100 m).
func picture(root: Node, bounds: Rect2, scale := 2.0) -> Image:
	var img := Image.create(int(bounds.size.x * scale), int(bounds.size.y * scale), false, Image.FORMAT_RGB8)
	img.fill(Color(0.16, 0.2, 0.14))
	var colors := {"paving": Color(0.42, 0.42, 0.42), "building": Color(0.62, 0.3, 0.25), "collider": Color(0.45, 0.25, 0.24),
		"fence": Color(0.85, 0.75, 0.25), "prop": Color(0.5, 0.35, 0.5), "extract": Color(0.2, 0.85, 0.35), "insertion": Color(0.25, 0.55, 1.0),
		"mark": Color(0.55, 0.15, 0.1), "landmark": Color(0.3, 0.55, 0.55)}
	var terrain_list := terrains(root)
	for terrain: MapRiverTerrain in terrain_list:
		terrain.compute_heights()
	for y in img.get_height():
		for x in img.get_width():
			var p := bounds.position + Vector2(x, y) / scale
			var i := blocked(p)
			var color: Color = img.get_pixel(x, y) if i < 0 else colors.get(areas[i].kind, Color(0.4, 0.3, 0.3))
			for terrain: MapRiverTerrain in terrain_list:
				var origin := xform_in(root, terrain).origin
				var h := terrain.height_at(p - Vector2(origin.x, origin.z))
				if h > FLAT:
					color = color.lerp(Color(1.0, 0.8, 0.35), clampf(0.25 + h / 3.0, 0.0, 0.9))
				elif h < -FLAT:
					color = color.lerp(Color(0.25, 0.65, 1.0), clampf(0.25 + -h / 2.0, 0.0, 0.9))
			var gx := fposmod(p.x, 50.0)
			var gz := fposmod(p.y, 50.0)
			if gx < 1.0 / scale or gz < 1.0 / scale:
				var major: bool = (gx < 1.0 / scale and int(round(p.x - gx)) % 100 == 0) or (gz < 1.0 / scale and int(round(p.y - gz)) % 100 == 0)
				color = color.lerp(Color.WHITE, 0.55 if major else 0.22)
			img.set_pixel(x, y, color)
	# Props that follow slopes, and infected spawns, as dots.
	for n: Node in root.find_children("*", "Node3D", true, false):
		var dot := Color.TRANSPARENT
		if n is MapSpawn:
			dot = Color(1, 0.95, 0.2)
		elif n is MapProp and String(n.kind).begins_with("tree"):
			dot = Color(0.45, 0.75, 0.35)
		if dot.a == 0.0:
			continue
		var at := xform_in(root, n).origin
		var px := Vector2i((Vector2(at.x, at.z) - bounds.position) * scale)
		var r := 3 if n is MapSpawn else 1
		img.fill_rect(Rect2i(px - Vector2i(r, r), Vector2i(r, r) * 2 + Vector2i.ONE).intersection(Rect2i(Vector2i.ZERO, img.get_size())), dot)
	return img
