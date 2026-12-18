@tool
extends RefCounted
## Blender returns canonical metre cubes with several cut planes at +X,+Y,+Z.
## Remap only their outside planes to keep the chips in physical units. Source
## MeshKit quads are unindexed with flat normals and a single finish per face.
const LIBRARY = preload("library/corners.json")

static func replace(slot: Dictionary, geo, salt: int, strength: float) -> int:
	var a: Array = slot.arrays
	if slot.mat not in [0,1,4] or strength<=0. or a[Mesh.ARRAY_INDEX]!=null:
		return 0
	for ch in [Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2]:
		if a[ch]!=null:
			return 0
	var xf: Transform3D = slot.xf
	if not xf.basis.get_scale().is_equal_approx(Vector3.ONE):
		return 0
	var src: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var count := 0
	var copied := 0
	var start := 0
	while start+36<=src.size() and count<8:
		var at := start
		start += 6
		var bounds := AABB(src[at],Vector3.ZERO)
		for j in range(at+1,at+36):
			bounds = bounds.expand(src[j])
		if bounds.size[bounds.size.min_axis_index()]<.145:
			continue
		var code := hash([salt,bounds,slot.key])
		if (code%1000)*.001>strength*.74:
			continue
		var valid := true
		var sides := {}
		for j in range(at,at+36):
			var n: Vector3 = a[Mesh.ARRAY_NORMAL][j]
			var axis := n.abs().max_axis_index()
			var v := src[j]-bounds.get_center()
			if absf(n[axis])<.9999 or not (v.abs()*2.).is_equal_approx(bounds.size) or n.dot(v)<0:
				valid = false
				break
			sides[n.round()] = sides.get(n.round(),0)+1
			if a[Mesh.ARRAY_COLOR]!=null and a[Mesh.ARRAY_COLOR][j]!=a[Mesh.ARRAY_COLOR][at]:
				valid = false
				break
		if not valid or sides.size()!=6 or not sides.values().all(func(size): return size==6):
			continue
		var flip := Vector3(1 if code&1024 else -1,1 if code&2048 else -1,1 if code&4096 else -1)
		var corner := bounds.get_center()+flip*bounds.size*.5
		var local := xf*corner
		if geo.weight(local)<=0 or geo.protected.any(func(b): return b.grow(.14).has_point(local)):
			continue
		points.append_array(src.slice(copied,at))
		normals.append_array(a[Mesh.ARRAY_NORMAL].slice(copied,at))
		if a[Mesh.ARRAY_COLOR]!=null:
			colors.append_array(a[Mesh.ARRAY_COLOR].slice(copied,at))
		var shape: Dictionary = LIBRARY.data[(code>>14)%LIBRARY.data.size()]
		var mapped := PackedVector3Array()
		for xyz in shape.positions:
			var v := Vector3(xyz[0],xyz[1],xyz[2])
			for k in 3:
				v[k] = -bounds.size[k] if v[k]<-.49 else v[k]-.5
			mapped.append(corner+flip*v)
		for face in shape.triangles:
			var p := mapped[int(face[0])]
			var q := mapped[int(face[1])]
			var r := mapped[int(face[2])]
			if flip.x*flip.y*flip.z<0:
				var tmp := r
				r = q
				q = tmp
			var n := (r-p).cross(q-p).normalized()
			points.append_array(PackedVector3Array([p,q,r]))
			for i in 3:
				normals.append(n)
				if a[Mesh.ARRAY_COLOR]!=null:
					colors.append(a[Mesh.ARRAY_COLOR][at])
		count += 1
		copied = at+36
		start = copied
	if count:
		points.append_array(src.slice(copied))
		normals.append_array(a[Mesh.ARRAY_NORMAL].slice(copied))
		a[Mesh.ARRAY_VERTEX] = points
		a[Mesh.ARRAY_NORMAL] = normals
		# Godot supplies synthetic tangents on normal-only MeshKit surfaces.
		# Regenerate those for the extra vertices of this UV-free visual copy.
		a[Mesh.ARRAY_TANGENT] = null
		if a[Mesh.ARRAY_COLOR]!=null:
			colors.append_array(a[Mesh.ARRAY_COLOR].slice(copied))
			a[Mesh.ARRAY_COLOR] = colors
	return count
