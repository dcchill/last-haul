extends RefCounted
## Fragments from a single split bed. The chipped end follows the fracture,
## the shallow rake follows the bedding. Mesh coordinates are in metres.
const PLATE := [Vector2(-.96,-.26),Vector2(-.65,-.61),Vector2(-.14,-.69),
	Vector2(.46,-.54),Vector2(.97,-.13),Vector2(.91,.26),Vector2(.36,.58),
	Vector2(-.57,.51),Vector2(-.85,.29)]
const FLAKE := [Vector2(-.71,-.33),Vector2(-.24,-.52),Vector2(.73,-.42),
	Vector2(1.,.04),Vector2(.48,.32),Vector2(-.92,.22)]
const SHALE := "res://assets/terrain/cove/woodlot/recovery/rock_face_03"
var tool := SurfaceTool.new()
var rng := RandomNumberGenerator.new()

func build() -> ArrayMesh:
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	rng.seed=17501
	_fragment(PLATE,Vector2.ZERO,.318,-.27,.49,Color(.95,.87,.84))
	_fragment(FLAKE,Vector2(.358,-.122),.158,-.18,.71,Color(.71,.69,.64))
	_fragment(FLAKE,Vector2(-.144,.253),.174,-.48,.31,Color(.97,.93,.93))
	for i in 8:
		var at := Vector2.from_angle(i*2.4)*rng.randf_range(.38,.66)
		_fragment(FLAKE,at,rng.randf_range(.031,.088),rng.randf_range(-.9,.73),
				rng.randf_range(.28,.63),Color(.94,.87,.79)*rng.randf_range(.59,1.32))
	tool.generate_normals()
	tool.index()
	var mesh := tool.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture=load(SHALE+"_diffuse.jpg")
	mat.normal_enabled=true
	mat.normal_texture=load(SHALE+"_nor_gl.jpg")
	mat.roughness_texture=load(SHALE+"_arm.jpg")
	mat.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	mat.ao_enabled=true
	mat.ao_texture=mat.roughness_texture
	mat.uv1_triplanar=true
	mat.uv1_world_triplanar=true
	mat.uv1_scale=Vector3.ONE/1.57
	mat.vertex_color_use_as_albedo=true
	mesh.surface_set_material(0,mat)
	return mesh

func _fragment(outline: Array,at: Vector2,r: float,yaw: float,rise: float,tint: Color) -> void:
	var toe := PackedVector3Array()
	var lip := PackedVector3Array()
	var cap := PackedVector3Array()
	var dip := rng.randf_range(-.19,.19)
	for point: Vector2 in outline:
		var d := point.rotated(yaw)*r
		var h := r*(rise+point.x*dip+point.y*.08)
		var bevel := rng.randf_range(.053,.19)
		var origin := Vector3(at.x,0,at.y)
		toe.append(origin+Vector3(d.x,-r*.63,d.y))
		lip.append(origin+Vector3(d.x,h-r*bevel,d.y)*.98)
		cap.append(origin+Vector3(d.x*(1.-bevel),h,d.y*(1.-bevel)))
	for i in outline.size():
		var j := i-1
		tool.set_smooth_group(i+1)
		tool.set_color(tint*.69)
		for v: Vector3 in [toe[i],lip[i],toe[j],toe[j],lip[i],lip[j]]:
			tool.add_vertex(v)
		tool.set_color(tint*.93)
		for v: Vector3 in [cap[i],cap[j],lip[i],lip[i],cap[j],lip[j]]:
			tool.add_vertex(v)
		if i>1:
			tool.set_smooth_group(0)
			tool.set_color(tint)
			for v: Vector3 in [cap[0],cap[j],cap[i]]:
				tool.add_vertex(v)
