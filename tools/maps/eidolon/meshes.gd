extends RefCounted
## Baked meshes and plain collision shared by the Eidolon generator.

const Gen := preload("res://tools/maps/everglades/gen.gd")
const DIR := "res://scenes/maps/eidolon/meshes/"

## Saves `mk` (material keys as surface names, no materials) and adds it under `parent`.
static func save(parent: Node3D, mk: MeshKit, id: String, casts := true) -> ArrayMesh:
	var mesh := mk.build()
	for i in mesh.get_surface_count():
		mesh.surface_set_material(i, null)
	var path := DIR + "eidolon_%s.res" % id
	var err := ResourceSaver.save(mesh, path)
	assert(err == OK, "save %s: %d" % [path, err])
	mesh.take_over_path(path)
	var mi := MeshInstance3D.new()
	mi.set_script(load(Gen.MAP + "map_mesh.gd"))
	mi.mesh = mesh
	if not casts:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Gen.node(parent, mi, id.to_pascal_case())
	return mesh

static func body(parent: Node3D, node_name: String, surface: String, pen := 9999.0) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.collision_mask = 0
	b.set_meta("surface", surface)
	b.set_meta("pen_resist", pen)
	b.set_meta("thickness", 0.2)
	Gen.node(parent, b, node_name)
	return b

## A body that collides with `mesh` itself and counts as ground.
static func surface_body(parent: Node3D, node_name: String, surface: String, mesh: ArrayMesh) -> void:
	var b := body(parent, node_name, surface)
	b.add_to_group(MapRiverTerrain.GROUND_GROUP, true)
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(mesh.get_faces())
	var cs := CollisionShape3D.new()
	cs.shape = shape
	Gen.node(b, cs, "Faces")

static func collision_box(b: StaticBody3D, node_name: String, xf: Transform3D, size: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	cs.transform = xf
	Gen.node(b, cs, node_name)

static func rect_plan(r: Rect2) -> PackedVector2Array:
	return PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])

## A flat polygon in the (x, z) plane at height y.
static func flat(mk: MeshKit, mat: String, plan: PackedVector2Array, y: float) -> void:
	var tris := Geometry2D.triangulate_polygon(plan)
	if tris.is_empty():
		push_error("BUILD cannot triangulate a %s polygon" % mat)
		return
	for i in range(0, tris.size(), 3):
		var pts := []
		for k in 3:
			pts.append(Vector3(plan[tris[i + k]].x, y, plan[tris[i + k]].y))
		mk.poly(mat, pts, Vector3.UP)
