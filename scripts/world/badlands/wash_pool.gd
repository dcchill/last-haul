extends WaterBody
## A shallow depression in the deployed 8 m grid. Project the rain left by
## a previous storm onto the same triangles used by the terrain collider.
## Unlike the river, even the wettest of these hollows remains walkable.
const SIDE := 7
const RADIUS := 24.0
var bed := PackedFloat32Array()

func _ready() -> void:
	add_to_group(GROUP)

func fill(info: Dictionary, amount: float, material: Material) -> void:
	name = info.name
	bed = PackedFloat32Array(info.bed)
	depth = amount
	size = Vector2.ONE * 2.0 * RADIUS
	position = Vector3(info.at[0], bed[24] + amount, info.at[1])
	var points := PackedVector3Array()
	var codes := PackedVector2Array()
	var indices := PackedInt32Array()
	for j in SIDE:
		for i in SIDE:
			var k := j*SIDE+i
			points.append(Vector3(i*8-RADIUS,0,j*8-RADIUS))
			codes.append(Vector2(position.y-bed[k],0))
			if i+1<SIDE and j+1<SIDE:
				indices.append_array([k,k+1,k+SIDE,k+SIDE,k+1,k+SIDE+1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = codes
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var surface := MeshInstance3D.new()
	surface.mesh = mesh
	surface.material_override = material
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	surface.visibility_range_end = 385.
	add_child(surface)

func level_at(p: Vector3) -> float:
	var q := (p-position+Vector3.ONE*RADIUS)/8.0
	if q.x<0 or q.z<0 or q.x>=SIDE-1 or q.z>=SIDE-1:
		return NAN
	var index := floori(q.z)*SIDE+floori(q.x)
	var u := q.x-floorf(q.x)
	var v := q.z-floorf(q.z)
	var step := 1
	if u+v>1.:
		u = 1.-u
		v = 1.-v
		step = -1
		index += SIDE+1
	var floor_y := bed[index]*(1.-u-v)+bed[index+step]*u+bed[index+step*SIDE]*v
	if floor_y>=position.y or p.y<floor_y-BED_SLACK:
		return NAN
	return position.y

func rects() -> Array[Rect2]:
	# The navigation mask contains only depths above WADE_LIMIT.
	return []
