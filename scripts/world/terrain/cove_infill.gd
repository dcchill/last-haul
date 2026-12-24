extends Node3D
## Solid layout studies only. No registered lots, access, search or discovery.
## Group the massing by tile, keeping each footprint independently replaceable.
func install(terrain: DemTerrain, pins: Dictionary) -> void:
	name = "Infill"
	var cells := {}
	var grey := StandardMaterial3D.new()
	grey.albedo_color = Color("888d8e")
	grey.roughness = .94
	for key: String in pins:
		var p: Array = pins[key]
		var at := Vector3(p[0],terrain.height_at(p[0],p[1]),p[1])
		var axes := Basis(Vector3.UP,deg_to_rad(p[4]))
		var cell := Vector2i(floori(at.x/96.),floori(at.z/96.))
		if not cells.has(cell):
			cells[cell] = SurfaceTool.new()
			cells[cell].begin(Mesh.PRIMITIVE_TRIANGLES)
			cells[cell].set_smooth_group(-1)
		var tool: SurfaceTool = cells[cell]
		var w: float = p[2]*.5
		var d: float = p[3]*.5
		var height: float = (3.05 if p[6] else 3.9)*p[5]
		var base := at.y
		var top := at.y
		var corners := PackedVector3Array()
		for xz: Vector2 in [Vector2(-w,-d),Vector2(w,-d),Vector2(w,d),Vector2(-w,d)]:
			var v := at+axes*Vector3(xz.x,0,xz.y)
			var h := terrain.height_at(v.x,v.z)
			base = minf(base,h)
			top = maxf(top,h)
			corners.append(v)
		base -= .55
		top += height
		var verts := PackedVector3Array()
		for y in [base,top]:
			for v in corners:
				verts.append(Vector3(v.x,y,v.z))
		# Side walls, eaves and either a gable or the flat commercial roof.
		for i in 4:
			var j := (i+1)%4
			for k in [i,j,j+4,i,j+4,i+4]:
				tool.add_vertex(verts[k])
		if p[6]:
			for i in [4,6]:
				var ridge := (verts[i]+verts[i+1])*.5+Vector3.UP*w*.46
				verts.append(ridge)
			for k in [4,5,8,6,7,9,4,8,9,4,9,7,8,5,6,8,6,9]:
				tool.add_vertex(verts[k])
		else:
			for k in [4,5,6,4,6,7]:
				tool.add_vertex(verts[k])
		var body := StaticBody3D.new()
		body.name = key
		body.set_meta("surface","concrete")
		add_child(body)
		body.transform = Transform3D(axes,Vector3(at.x,(top+base)*.5,at.z))
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(w*2,top-base,d*2)
		shape.shape = box
		body.add_child(shape)
	for tool: SurfaceTool in cells.values():
		tool.generate_normals()
		tool.index()
		var part := MeshInstance3D.new()
		part.mesh = tool.commit()
		part.material_override = grey
		add_child(part)
