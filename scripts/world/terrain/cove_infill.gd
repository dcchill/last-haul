extends Node3D
## Solid, sealed layout studies. No registrations, searches or discovery.
## Keep exactly one body under each pin's original stable key. Compile
## the existing regional frontage parts separately from the collision.

func solid(key: String, pin: Array, site: Dictionary, level: float, terrain: DemTerrain) -> void:
	var body := StaticBody3D.new()
	body.name = key
	body.set_meta("surface","concrete")
	add_child(body)
	body.owner = self
	var w: float = site.width*.5
	var d: float = site.depth*.5
	var axes := Basis(Vector3.UP,deg_to_rad(site.face))
	body.transform = Transform3D(axes,Vector3(pin[0],level,pin[1]))
	var base := -.55
	for x in [-w,w]:
		for z in [-d,d]:
			var p := body.transform*Vector3(x,0,z)
			base = minf(base,terrain.height_at(p.x,p.z)-level-.55)
	var h: float = (3.05 if pin[6] else 3.9)*pin[5]
	_box(body,Vector3(0,(h+base)*.5,0),Vector3(w*2,h-base,d*2))
	# The sealed cores have opaque glazing. Inset occlusion on all sides,
	# leaving the veranda, gable, air above the roof and side yards clear.
	var core := BoxOccluder3D.new()
	core.size = Vector3(w*2-.68,h-.45,d*2-.68)
	var screen := OccluderInstance3D.new()
	screen.occluder = core
	screen.position.y = h*.5
	body.add_child(screen)
	screen.owner = self
	if pin[6]:
		_box(body,Vector3(0,-.161,d+.78),Vector3(2*w-.82,.312,1.56))
		for s in [-1.,1.]:
			_box(body,Vector3(s*(w+.62)*.5,.54,d+1.44),Vector3(w-1.04,1.09,.16))
			for x in [1.21,w-.59]:
				_box(body,Vector3(s*x,1.23,d+1.44),Vector3(.16,2.46,.16))


func _box(body: StaticBody3D, centre: Vector3, size: Vector3) -> void:
	var hit := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	hit.position = centre
	hit.shape = shape
	body.add_child(hit)
	hit.owner = self


# Keep fleet, cabinet, insulator and post-shoe geometry in the shared
# Woodlands libraries. The packet stores only per-cell poses and reach.
func equip() -> void:
	var sets := {}
	var models: Dictionary = get_meta("models")
	for anchor: Vector3 in models:
		for id: String in models[anchor]:
			var keys := id.split("/")
			if not sets.has(keys[0]):
				sets[keys[0]] = preload("cove_fittings.gd").acquire(keys[0])
			var record: Array = models[anchor][id]
			var transforms: Array = record[1]
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = sets[keys[0]].meshes[keys[1]]
			mm.instance_count = transforms.size()
			for i in transforms.size():
				mm.set_instance_transform(i,transforms[i].translated(-anchor))
			var fittings := MultiMeshInstance3D.new()
			fittings.position = anchor
			fittings.multimesh = mm
			fittings.visibility_range_end = record[0]
			fittings.visibility_range_end_margin = 7.
			add_child(fittings)
