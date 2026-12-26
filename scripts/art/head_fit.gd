extends RefCounted
## Worn copies only. Work in millimetres with +Z forward, centred on the
## Buzzcut Head joint (0,1618,22). The player head mount removes its Z offset.
static var fitted := {}

static func mount(id: String, gear: Node3D) -> void:
	var part := gear.get_child(0) as MeshInstance3D
	if not fitted.has(id):
		var source := part.mesh as ArrayMesh
		var mesh := ArrayMesh.new()
		var box := source.get_aabb()
		var original: Array = source.get("_surfaces")
		for surface in source.get_surface_count():
			var arrays := source.surface_get_arrays(surface)
			if arrays.size() != Mesh.ARRAY_MAX:
				return
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for i in points.size():
				var p := points[i]
				var uvw := (p-box.position)/box.size
				match id:
					"cloth_beanie": p = _knit(uvw)
					"cloth_redline_cap": p = _cap(uvw)
					"cloth_sunhat": p = _boonie(uvw)
					_: p = _seal(p*1000.,id == "jcc_g2")
				points[i] = (p+Vector3(0,0,22))*.001
			arrays[Mesh.ARRAY_VERTEX] = points
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
			mesh.surface_set_material(surface,source.surface_get_material(surface))
		# Preserve the source's reduced index buffers and all surface assignments.
		var data: Array = mesh.get("_surfaces")
		for i in original.size():
			if original[i].has("lods"):
				data[i].lods = original[i].lods
		var result := ArrayMesh.new()
		result.set("_surfaces",data)
		fitted[id] = result
	part.position = Vector3.ZERO
	part.mesh = fitted[id]

static func _knit(u: Vector3) -> Vector3:
	var p := (u-Vector3(.5,0,.5))*Vector3(164,1,211)
	var front := clampf(p.z/99.,-1.,1.)
	var band := 1.-smoothstep(.16,.94,u.y)
	# Rolled rib clears the brow, falls across the ears and cups the nape.
	p.y = lerpf(64.,197.,u.y)+band*(25.*front+10.*front*front)
	p.x *= 1.+.065*band*(1.-front*front)
	# Allow for the broad rear quarter above the folded band.
	var crown := smoothstep(.25,.48,u.y)*(1.-smoothstep(.74,1.,u.y))
	p.x *= 1.+.09*crown
	p.z -= 3.+crown*7.*maxf(0.,-front)
	# Curl the lower edge back against the temples and nape.
	var turn := 1.-smoothstep(.01,.14,u.y)
	p.z *= 1.-turn*.065
	p.x *= 1.-turn*.037
	return p

static func _cap(u: Vector3) -> Vector3:
	var p := u*Vector3(166,126,277)-Vector3(83,0,99)
	# Level the rising rear edge of the original loose cap. The peak keeps
	# one pitch all the way from its stitched root to the tip.
	var front := smoothstep(-95.,81.,p.z)
	var seat := lerpf(35.,83.,front)
	p.y = lerpf(seat,200.,u.y)
	p.z += 9.*front-6.*(1.-front)
	p.x *= 1.+.048*(1.-front)
	p.x *= 1.+.035*smoothstep(.42,.78,u.y)
	p.y -= 12.*smoothstep(99.,175.,p.z)
	p.y += 5.*smoothstep(56.,74.,absf(p.x))*front*(1.-u.y)
	return p

static func _boonie(u: Vector3) -> Vector3:
	var p := (u-Vector3(.5,0,.5))*Vector3(302,104,358)
	var brim := smoothstep(87.,145.,Vector2(p.x,p.z*.84).length())
	p.y += 92.+.085*clampf(p.z,-100.,100.)-brim*(11.+4.*sin(p.x*.032))
	p.z -= 2.
	return p

static func _seal(p: Vector3, goggles: bool) -> Vector3:
	# Keep the respirator housing and filter canisters rigid. Fit the elastic
	# behind the buckles, taking up the slack under the occipital ridge.
	# Loot meshes are grounded on export. Restore their authoring origins.
	p.y += 19.513 if goggles else -63.
	if goggles:
		# Centre the seal around the eyes and draw the temple cups in.
		# Keep the strap seated above the ears. Scale the temple blocks
		# with the lens so the clasps do not project above the frame.
		var lens := smoothstep(11.,34.,p.z)
		var strap_y := 95.+(p.y-98.)*.71
		p.y = lerpf(strap_y,72.+(p.y-62.)*.64,lens)
		var buckle := smoothstep(82.,96.,absf(p.x))
		p.x *= lerpf(1.-.063*buckle,.79,smoothstep(10.,64.,p.z))
		# Shallow eye cups with extra clearance at the nose bridge.
		var bridge := 1.-smoothstep(0.,26.,absf(p.x))
		p.z -= (12.-7.5*bridge)*smoothstep(53.,121.,p.z)
	var rear := 1.-smoothstep(-25.,42.,p.z)
	var low := 1.-smoothstep(18.,77.,p.y)
	var top := smoothstep(130.,183.,p.y)
	p.x *= 1.-rear*lerpf(.056,.018,low)
	p.z *= 1.-rear*.009*(1.-low)
	p.y -= top*(1.+1.5*smoothstep(0.,76.,absf(p.x)))
	return p
