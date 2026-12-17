extends MeshInstance3D
## One shared indexed surface per distance band. The shader sweeps each tube
## between the solved arm and the same collision-limited endpoint as the attack.
const MATERIAL := preload("res://shaders/helix_tendril.gdshader")
static var meshes := {}
var membrane := ShaderMaterial.new()

func _ready() -> void:
	name = "Tendril"
	membrane.shader = MATERIAL
	material_override = membrane
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	visibility_range_end = 48

static func tubes(near: bool) -> ArrayMesh:
	if meshes.has(near):
		return meshes[near]
	var positions := PackedVector3Array()
	var uv := PackedVector2Array()
	var ids := PackedVector2Array()
	var indices := PackedInt32Array()
	var sections := 52 if near else 22
	for strand in (18 if near else 11):
		var sides := 16 if strand==0 else (12 if strand<7 else 8)
		if not near:
			sides = 7 if strand<7 else 5
		for k in sections+1:
			var u := float(k)/sections
			for i in sides+1:
				var v := float(i)/sides
				var a := positions.size()
				positions.append(Vector3(cos(TAU*v),sin(TAU*v),u))
				uv.append(Vector2(v,u))
				ids.append(Vector2(strand,0))
				if i<sides and k<sections:
					var b := a+sides+1
					indices.append_array(PackedInt32Array([a,a+1,b,b,a+1,b+1]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = positions
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = ids
	arrays[Mesh.ARRAY_INDEX] = indices
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	meshes[near] = result
	return result

func extend(elbow: Vector3,wrist: Vector3,tip: Vector3,elapsed: float,growth: float,lash: bool,near: bool) -> void:
	if wrist.distance_squared_to(tip)<.0004:
		return
	mesh = tubes(near)
	custom_aabb = AABB(elbow,Vector3.ZERO).expand(wrist).expand(tip).grow(.85)
	membrane.set_shader_parameter("origin",elbow.lerp(wrist,.08))
	membrane.set_shader_parameter("wrist",wrist)
	membrane.set_shader_parameter("target",tip)
	membrane.set_shader_parameter("elapsed",elapsed)
	membrane.set_shader_parameter("growth",growth)
	membrane.set_shader_parameter("lash",lash)
	show()
