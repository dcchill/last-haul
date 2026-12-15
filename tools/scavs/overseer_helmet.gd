extends SceneTree
## Bake the standalone loot mesh from the supplied bind pose. Retain the
## imported shared PBR textures without loading a 46k-vertex skin per item.
func _initialize() -> void:
	var source := load("res://assets/scavs/overseer.glb").instantiate() as Node3D
	var body := source.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
	var a := body.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var out := SurfaceTool.new()
	out.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mat := body.mesh.surface_get_material(0).duplicate() as StandardMaterial3D
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	out.set_material(mat)
	var triangles := 0
	for i in range(0,indices.size(),3):
		var centre := (points[indices[i]]+points[indices[i+1]]+points[indices[i+2]])/3
		if centre.y<1.626 or absf(centre.x)>.143:
			continue
		triangles += 1
		for j in 3:
			var idx := indices[i+j]
			out.set_normal(a[Mesh.ARRAY_NORMAL][idx])
			out.set_uv(a[Mesh.ARRAY_TEX_UV][idx])
			out.add_vertex(points[idx]-Vector3(0,1.626,0))
	out.index()
	out.generate_tangents()
	var mesh := out.commit()
	print("Shell ",triangles," of ",indices.size()/3," triangles ",mesh.get_aabb())
	source.free()
	quit(ResourceSaver.save(mesh,"res://assets/props/helmet_overseer.res",ResourceSaver.FLAG_COMPRESS))
