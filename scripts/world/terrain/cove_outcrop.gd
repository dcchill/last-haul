extends Node3D
## Fit three UV-mapped mossy stone scans into the authored stream and
## outcrop envelopes. Batch the identical triangles for render and collision.
var ground: DemTerrain
var rng := RandomNumberGenerator.new()
var bodies := SurfaceTool.new()
var cobbles := SurfaceTool.new()
var rocks: Array[Mesh] = []

func start(terrain: DemTerrain,title: String,center: Vector2) -> void:
	name = title
	ground = terrain
	position = Vector3(center.x,terrain.height_at(center.x,center.y),center.y)
	rng.seed = title.hash()
	for key in ["stone0","stone1","stone2"]:
		rocks.append(terrain.local_plant(key))
	var stone := rocks[0].surface_get_material(0).duplicate() as ShaderMaterial
	stone.set_shader_parameter("fade_far",Vector2.ZERO)
	stone.set_shader_parameter("rain",terrain.rain)
	terrain.wet_materials.append(stone)
	for batch: SurfaceTool in [bodies,cobbles]:
		batch.begin(Mesh.PRIMITIVE_TRIANGLES)
		batch.set_material(stone)

func boulder(p: Vector2,radius: Vector3) -> void:
	var x := position.x+p.x
	var z := position.z+p.y
	var center := Vector3(p.x,ground.height_at(x,z)-position.y,p.y)
	var mesh := rocks[rng.randi_range(0,rocks.size()-1)]
	var bounds := mesh.get_aabb()
	var size := radius*Vector3(1.93,1.64,1.91)
	var axes := Basis(Vector3.UP,rng.randf_range(-.87,.87))*Basis.from_scale(size/bounds.size)
	center.y += radius.y*.14
	var batch := bodies if radius.y>.21 else cobbles
	batch.append_from(mesh,0,Transform3D(axes,center-axes*bounds.get_center()))

func flush() -> void:
	for batch: SurfaceTool in [bodies,cobbles]:
		var mesh := batch.commit()
		if not mesh or mesh.get_surface_count()==0:
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		DistanceFade.settle(mi,245 if batch==bodies else 86,14)
		add_child(mi)
		if batch==bodies:
			var body := StaticBody3D.new()
			body.set_meta("surface","concrete")
			var col := CollisionShape3D.new()
			col.shape = mesh.create_trimesh_shape()
			body.add_child(col)
			add_child(body)
		else:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
