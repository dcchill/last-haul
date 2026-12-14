@tool
class_name PropModels
extends RefCounted
## Hard props modelled in Blender by tools/props/blender. assets/props/<kind>.glb holds the
## named parts; data/prop_models.json lists the moving ones and how they open. Parts are
## baked into one mesh, so a static prop costs no more nodes than a MeshKit one. Kinds
## without a model keep their hand-drawn version.

const DIR := "res://assets/props/%s.glb"
const INDEX := "res://data/prop_models.json"

static var _index: Dictionary = {}
static var _loaded := false
static var _cache: Dictionary = {}

static func index() -> Dictionary:
	if not _loaded:
		_loaded = true
		if FileAccess.file_exists(INDEX):
			var data = JSON.parse_string(FileAccess.get_file_as_string(INDEX))
			if data is Dictionary:
				_index = data
	return _index

static func has(kind: String) -> bool:
	return index().has(kind)

## True when the prop has doors, lids or drawers to open.
static func opens(kind: String) -> bool:
	return has(kind) and not (index()[kind].moving as Dictionary).is_empty()

## Adds the model to `mk`, with its moving parts open or closed.
static func draw(kind: String, open: bool, mk: MeshKit) -> void:
	var key := kind + ("#open" if open else "")
	if not _cache.has(key):
		_cache[key] = _bake(kind, open)
	for part in _cache[key]:
		mk.add_mesh(part[0], part[1])

## [mesh, transform] for every part of the model.
static func _bake(kind: String, open: bool) -> Array:
	var out: Array = []
	var scene := load(DIR % kind) as PackedScene
	if scene == null:
		push_error("PropModels: no model for %s" % kind)
		return out
	var moving: Dictionary = index()[kind].moving
	var root: Node = scene.instantiate()
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var t := Transform3D.IDENTITY
		var n: Node = mi
		while n != root and n is Node3D:
			t = (n as Node3D).transform * t
			n = n.get_parent()
		if open and moving.has(String(mi.name)):
			t = t * opening(moving[String(mi.name)])
		out.append([_convert(mi.mesh), t])
	root.free()
	return out

static func opening(m: Dictionary) -> Transform3D:
	return Transform3D(Basis(_v3(m.axis), deg_to_rad(float(m.deg))), _v3(m.slide))

static func _v3(a: Array) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))

## Unindexed copy with surfaces named by Mats key, as MeshKit.add_mesh expects.
static func _convert(src: Mesh) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for i in src.get_surface_count():
		var st := SurfaceTool.new()
		st.create_from(src, i)
		st.deindex()
		var a := st.commit_to_arrays()
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		for slot in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR]:
			arrays[slot] = a[slot]
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_name(mesh.get_surface_count() - 1, src.surface_get_material(i).resource_name)
	return mesh
