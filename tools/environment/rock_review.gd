extends Node
## Inspect the generated ArrayMesh LOD index buffer in Godot 4.7.
## This is a development probe. The mesh storage format is version-specific.
func _ready() -> void:
	var alpine := preload("res://scripts/world/whiteout/alpine.gd").new()
	var fail := false
	for j in 4:
		var mesh := alpine._outcrop(StandardMaterial3D.new(),j)
		var props: Array = mesh.get("_surfaces")
		var lod: PackedByteArray = props[0].lods[1]
		var points: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var edges := {}
		var bad := 0
		for i in range(0,lod.size(),6):
			var a := points[lod.decode_u16(i)].snapped(Vector3.ONE*.00001)
			var b := points[lod.decode_u16(i+2)].snapped(Vector3.ONE*.00001)
			var c := points[lod.decode_u16(i+4)].snapped(Vector3.ONE*.00001)
			if (b-a).cross(c-a).length_squared()<1e-13:
				bad += 1
			for edge in [[a,b],[b,c],[c,a]]:
				edges[edge] = int(edges.get(edge,0))+1
		var open := 0
		for pair in edges:
			if edges[pair]!=1 or not edges.has([pair[1],pair[0]]):
				open += 1
		print("Outcrop ",j,". ",props[0].index_count/3," close triangles, ",lod.size()/6," distant. ",bad," zero area, ",open," unmatched oriented edges at 10 micrometre weld.")
		fail = fail or open>0 or bad>0 or lod.size()!=208*6
	alpine.free()
	get_tree().quit(1 if fail else 0)
