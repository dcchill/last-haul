class_name RealismAdapt
extends RefCounted
## Prototype rematerial of existing models (transition plan, Phase 2, item 4). A mesh is
## copied as one surface with a new texture atlas on its UVs; positions, normals, weights and
## triangle count are unchanged, and the source files and materials are not touched. The
## atlas and its maps are made by tools/realism/export_remat.gd and blender/remat.py.

## Where the finished UVs and maps of a sample asset live.
const DIR := "res://assets/rematerial/%s/"

## The UVs of one asset: mesh name -> PackedVector2Array in corner order. Empty if missing.
static func read_uvs(kind: String) -> Dictionary:
	var f := FileAccess.open((DIR % kind) + "uv.bin", FileAccess.READ)
	if f == null:
		push_error("RealismAdapt: no UVs for " + kind)
		return {}
	var out := {}
	for i in f.get_32():
		var name := f.get_pascal_string()
		var count := f.get_32()
		out[name] = f.get_buffer(count * 8).to_vector2_array()
	return out

## One material for a whole asset, from its authored maps.
static func material(kind: String) -> ORMMaterial3D:
	var m := ORMMaterial3D.new()
	m.resource_name = "remat_" + kind
	var dir := DIR % kind
	m.albedo_texture = load(dir + "albedo.jpg")
	m.orm_texture = load(dir + "orm.jpg")
	m.normal_enabled = true
	m.normal_texture = load(dir + "normal.jpg")
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.ao_enabled = true
	m.ao_light_affect = 0.35
	return m

## Every corner of `mesh`, surface after surface, as one set of arrays.
static func corners(mesh: Mesh) -> Array:
	var out: Array = []
	for s in mesh.get_surface_count():
		var a := _unindexed(mesh.surface_get_arrays(s))
		a[Mesh.ARRAY_COLOR] = null
		a[Mesh.ARRAY_TEX_UV2] = null
		if out.is_empty():
			out = _empty_like(a)
		_copy(a, out, range((a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()))
	return out

## A copy of `mesh` mapped onto an atlas.
static func atlas(mesh: Mesh, uvs: PackedVector2Array, m: Material) -> ArrayMesh:
	var a := corners(mesh)
	var count := (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	if uvs.size() != count:
		push_error("RealismAdapt: atlas is for %d corners, mesh has %d" % [uvs.size(), count])
		return null
	a[Mesh.ARRAY_TEX_UV] = uvs
	var out := ArrayMesh.new()
	_commit(out, a, m)
	return out

static func triangles(mesh: Mesh) -> int:
	var n := 0
	for s in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(s)
		var index = a[Mesh.ARRAY_INDEX]
		n += ((index as PackedInt32Array).size() if index != null and not index.is_empty() else (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
	return n

const _SLOTS := [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS]

static func _empty_like(a: Array) -> Array:
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	for slot in _SLOTS:
		if a[slot] != null:
			var empty = a[slot].duplicate()
			empty.resize(0)
			out[slot] = empty
	return out

## Appends the vertices `from` of `src` to `dst`, with all their attributes.
static func _copy(src: Array, dst: Array, from: Array) -> void:
	var count := (src[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	for slot in _SLOTS:
		if src[slot] == null or dst[slot] == null:
			continue
		var stride: int = src[slot].size() / count
		var list = dst[slot]
		for i: int in from:
			for k in stride:
				list.append(src[slot][i * stride + k])
		dst[slot] = list

static func _unindexed(a: Array) -> Array:
	var index = a[Mesh.ARRAY_INDEX]
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	if index == null or index.is_empty():
		for slot in _SLOTS:
			out[slot] = a[slot]
		return out
	out = _empty_like(a)
	_copy(a, out, Array(index))
	return out

static func _commit(out: ArrayMesh, a: Array, m: Material) -> void:
	var count := (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var flags := 0
	if a[Mesh.ARRAY_BONES] != null and a[Mesh.ARRAY_BONES].size() / count == 8:
		flags = Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
	var plain := ArrayMesh.new()
	plain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, flags)
	var st := SurfaceTool.new()
	st.create_from(plain, 0)
	st.generate_tangents()
	st.commit(out, flags)
	out.surface_set_material(out.get_surface_count() - 1, m)
