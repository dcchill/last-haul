extends Node3D
## Fit UV-mapped quarry scans into the authored stream and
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
	var collection := ["talus0","talus1","talus2","talus3","talus4","talus5","talus6"]
	for key in collection:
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
	_ledges(center,radius)

# Exposed beds break across the fall line. Fit a train of fractured blocks
# into each surveyed envelope. Keep scan proportions, bedding and true UVs.
func _ledges(center: Vector3, radius: Vector3) -> void:
	var solid := radius.y>.21
	var count := maxi(1,ceili(radius.x*1.92)) if solid else 1
	var bearing := Basis(Vector3.UP,rng.randf_range(-.59,.32))
	for i in count:
		var source := rocks[rng.randi_range(0,rocks.size()-1)] if solid else ground.local_plant("scree")
		var bounds := source.get_aabb()
		var size := minf(1.18,radius.x*1.08) * rng.randf_range(.71,1.14)
		if not solid:
			size *= .59
		var q := center + bearing*Vector3(rng.randf_range(-.32,.32)*radius.x,0.,
			(float(i)-.5*(count-1))*.69*size)
		q.y = ground.height_at(q.x+position.x,q.z+position.z)-position.y
		var axis := bearing*Basis(Vector3.UP,rng.randf_range(-.43,.43)+PI*(i%2))
		axis *= Basis(Vector3.RIGHT,rng.randf_range(.04,.31))
		axis = axis.scaled_local(Vector3(1.,rng.randf_range(.84,1.07),1.)*size)
		q.y += bounds.size.y*size*(.08 if solid else -.24)
		var batch := bodies if solid else cobbles
		batch.append_from(source,0,Transform3D(axis,q-axis*bounds.get_center()))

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
