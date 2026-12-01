extends Node
## Sets outdoor map pieces onto a map's terrain: props, trees, scatter, spawns and their
## patrols, containers, loose items, landmarks and floor decals, plus the flat ground
## patches, which are cut along the terrain so they lie flush. Only heights change.
## Each node remembers what was added (metadata "terrain_y"), so rerun it after any
## change to the relief. Close the map in the editor first.
##   godot --headless --path . res://tools/maps/drape.tscn -- [everglades] [--write]
## Without --write it only reports.

const PATCHES := "res://scenes/maps/outbreak_perimeter/meshes/natural_ground_patches.res"
const PATCHES_DRAPED := "res://scenes/maps/outbreak_perimeter/meshes/natural_ground_patches_draped.res"
## Props wider than a point sit on the lowest ground under their base, so none floats.
const BASE := 0.3

var Relief: GDScript
## [terrain, its origin on the ground plane]
var grounds: Array = []
var moved := 0

func _ready() -> void:
	Relief = load("res://tools/maps/relief.gd")
	var args := OS.get_cmdline_user_args()
	var glades := "everglades" in args
	var write := "--write" in args
	var folder := "res://scenes/maps/everglades/" if glades else "res://scenes/maps/outbreak_perimeter/"
	var map: Node = (load(folder + ("everglades.tscn" if glades else "outbreak_perimeter.tscn")) as PackedScene).instantiate()
	for terrain: MapRiverTerrain in Relief.terrains(map):
		terrain.compute_heights()
		var origin: Vector3 = Relief.xform_in(map, terrain).origin
		grounds.append([terrain, Vector2(origin.x, origin.z)])
	for district: Node in map.get_children():
		var path := district.scene_file_path
		if path.begins_with(folder + "districts/"):
			_drape_scene(path, Relief.xform_in(map, district), write)
	if write and not glades:
		_drape_patches()
	print("DRAPE %d heights %s" % [moved, "written" if write else "would change"])
	map.free()
	get_tree().quit()

func height(p: Vector3) -> float:
	for g: Array in grounds:
		var terrain: MapRiverTerrain = g[0]
		var local := Vector2(p.x, p.z) - (g[1] as Vector2)
		if Rect2(-terrain.size * 0.5, terrain.size).has_point(local):
			return terrain.height_at(local)
	return 0.0

## The lowest ground within `reach` of `p`.
func _footing(p: Vector3, reach: float) -> float:
	var low := height(p)
	for off: Vector3 in [Vector3(reach, 0, 0), Vector3(-reach, 0, 0), Vector3(0, 0, reach), Vector3(0, 0, -reach)]:
		low = minf(low, height(p + off))
	return low

func _drape_scene(path: String, place: Transform3D, write: bool) -> void:
	var root: Node = (load(path) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_MAIN)
	var before := moved
	for n: Node in root.find_children("*", "Node3D", true, false):
		# Only this scene's own nodes: instanced buildings stand on flat ground.
		if n.owner != root or n is MapRiverTerrain or n.get_parent() is MapRiverTerrain:
			continue
		var node := n as Node3D
		var xf: Transform3D = place * Relief.xform_in(root, node)
		if node is MapScatter:
			_scatter(node as MapScatter, xf)
		elif node is MapSpawn:
			_spawn(node as MapSpawn, place, root)
		elif node is MapProp or node is MapContainer or node is MapCatalogContainer or node is MapLoose:
			if (node as MapPiece).building() == null:
				_lift(node, _footing(xf.origin, BASE) if node is MapProp else height(xf.origin))
		elif node is MapLandmark:
			_lift(node, height(xf.origin))
		elif node is Decal and absf(xf.basis.y.normalized().y) > 0.9 and xf.origin.y - float(node.get_meta("terrain_y", 0.0)) < 0.6:
			_lift(node, height(xf.origin))
	if moved != before:
		print("DRAPE %s: %d" % [path.get_file(), moved - before])
		if write:
			var packed := PackedScene.new()
			assert(packed.pack(root) == OK)
			assert(ResourceSaver.save(packed, path) == OK)
	root.free()

## Moves a node so it is `h` above where it was authored.
func _lift(node: Node3D, h: float) -> void:
	var was := float(node.get_meta("terrain_y", 0.0))
	h = snappedf(h, 0.001)
	if is_equal_approx(was, h):
		return
	node.position.y += h - was
	if h == 0.0:
		node.remove_meta("terrain_y")
	else:
		node.set_meta("terrain_y", h)
	moved += 1

func _scatter(node: MapScatter, xf: Transform3D) -> void:
	var points := node.points.duplicate()
	var was: PackedFloat32Array = node.get_meta("terrain_ys", PackedFloat32Array())
	was.resize(points.size())
	var now := PackedFloat32Array()
	now.resize(points.size())
	var changed := 0
	var any := false
	for i in points.size():
		var p := points[i]
		p.y -= was[i]
		# Floating plants ride the water, which stays level.
		var floats := node.kind.begins_with("lilypad") or node.kind in ["duckweed_mat", "grass_raft"]
		now[i] = 0.0 if floats else snappedf(_footing(xf * p, 0.15), 0.001)
		any = any or now[i] != 0.0
		if absf(now[i] - was[i]) > 0.0005:
			changed += 1
		p.y += now[i]
		points[i] = p
	if changed == 0:
		return
	node.points = points
	if any:
		node.set_meta("terrain_ys", now)
	else:
		node.remove_meta("terrain_ys")
	moved += changed

## A spawn stands on the ground, and so does each patrol point relative to it.
func _spawn(node: MapSpawn, place: Transform3D, root: Node) -> void:
	if node.building() != null:
		return
	var old_own := float(node.get_meta("terrain_y", 0.0))
	var was: PackedFloat32Array = node.get_meta("terrain_ys", PackedFloat32Array())
	was.resize(node.patrol.size())
	var xf: Transform3D = place * Relief.xform_in(root, node)
	var own := snappedf(height(xf.origin), 0.001)
	var patrol := node.patrol.duplicate()
	var now := PackedFloat32Array()
	now.resize(patrol.size())
	var any := false
	for i in patrol.size():
		var p := patrol[i]
		p.y -= was[i]
		now[i] = snappedf(height(xf * Vector3(p.x, 0, p.z)) - own, 0.001)
		any = any or now[i] != 0.0
		p.y += now[i]
		patrol[i] = p
	if is_equal_approx(old_own, own) and patrol == node.patrol:
		return
	_lift(node, own)
	node.patrol = patrol
	if any:
		node.set_meta("terrain_ys", now)
	elif node.has_meta("terrain_ys"):
		node.remove_meta("terrain_ys")

# ------------------------------------------------------------------ ground patches

## Cuts the flat patches along the terrain's triangles. Always starts from the flat mesh.
func _drape_patches() -> void:
	var flat: ArrayMesh = load(PATCHES)
	var out := ArrayMesh.new()
	var cut := 0
	for s in flat.get_surface_count():
		var arrays := flat.surface_get_arrays(s)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var index := PackedInt32Array()
		if arrays[Mesh.ARRAY_INDEX] != null:
			index = arrays[Mesh.ARRAY_INDEX]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var count := index.size() if not index.is_empty() else verts.size()
		for k in range(0, count, 3):
			var tri := PackedVector3Array()
			for m in 3:
				tri.append(verts[index[k + m] if not index.is_empty() else k + m])
			var pieces := _cut_triangle(tri)
			if pieces.is_empty():
				_add_triangle(st, tri[0], tri[1], tri[2])
				continue
			cut += 1
			for i in range(0, pieces.size(), 3):
				_add_triangle(st, pieces[i], pieces[i + 1], pieces[i + 2])
		st.generate_normals()
		st.commit(out)
		out.surface_set_name(s, flat.surface_get_name(s))
	assert(ResourceSaver.save(out, PATCHES_DRAPED) == OK)
	print("DRAPE %d patch triangles cut along the terrain" % cut)

## Clockwise from above, so the front faces up.
func _add_triangle(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	if (b - a).cross(c - a).y > 0.0:
		var swap := b
		b = c
		c = swap
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)

## The parts of a flat triangle over shaped ground, draped. Empty when it can stay as is.
func _cut_triangle(tri: PackedVector3Array) -> PackedVector3Array:
	var poly := PackedVector2Array([Vector2(tri[0].x, tri[0].z), Vector2(tri[1].x, tri[1].z), Vector2(tri[2].x, tri[2].z)])
	var box := Rect2(poly[0], Vector2.ZERO).expand(poly[1]).expand(poly[2])
	var lift := (tri[0].y + tri[1].y + tri[2].y) / 3.0
	var out := PackedVector3Array()
	for g: Array in grounds:
		var terrain: MapRiverTerrain = g[0]
		var origin: Vector2 = g[1]
		var cells := terrain.cells_in(Rect2(box.position - origin, box.size))
		var shaped := false
		for cell: Rect2 in cells:
			for c: Vector2 in [cell.position, Vector2(cell.end.x, cell.position.y), cell.end, Vector2(cell.position.x, cell.end.y)]:
				shaped = shaped or absf(terrain.height_at(c)) > 0.001
			if shaped:
				break
		if not shaped:
			continue
		for cell: Rect2 in cells:
			var a := cell.position + origin
			var c := cell.end + origin
			# The same diagonal as the terrain mesh.
			for half: PackedVector2Array in [PackedVector2Array([a, Vector2(c.x, a.y), c]), PackedVector2Array([a, c, Vector2(a.x, c.y)])]:
				for part: PackedVector2Array in Geometry2D.intersect_polygons(poly, half):
					var indices := Geometry2D.triangulate_polygon(part)
					for i in indices:
						var p := part[i]
						out.append(Vector3(p.x, height(Vector3(p.x, 0, p.y)) + lift, p.y))
	return out
