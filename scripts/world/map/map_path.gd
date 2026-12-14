@tool
class_name MapPath
extends MapPiece
## A curved road or trail drawn on the raid map. Draw-only: the surface itself is a mesh.

## Points in the node's local x and z.
@export var points: PackedVector2Array:
	set(v):
		points = v
		refresh()
## Width in metres.
@export var width := 3.0
@export var color := Color(0.25, 0.23, 0.2, 0.75)

func _preview() -> Node3D:
	if points.size() < 2:
		return null
	var verts := PackedVector3Array()
	for i in points.size() - 1:
		verts.append_array([Vector3(points[i].x, 0.3, points[i].y), Vector3(points[i + 1].x, 0.3, points[i + 1].y)])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, arrays)
	var mi := MeshInstance3D.new()
	mi.mesh = m
	return mi

func emit(zone: Zone) -> void:
	var xf := zone._rel_xform(self)
	var out := PackedVector2Array()
	for p in points:
		var q := xf * Vector3(p.x, 0, p.y)
		out.append(Vector2(q.x, q.z))
	zone.map_data.shapes.append({"points": out, "width": width, "color": color, "filled": false, "road": true})
