@tool
class_name TexturedModels
extends RefCounted
## Props with their own texture, adapted from generated models by tools/meshy/adapt.py, which
## also writes data/textured_models.json. A kind listed there replaces the drawn or Blender
## mesh; collision and surface info still come from Props. MeshKit keeps no UVs, so these
## meshes are never merged into another one: buildings draw them as instances.

const INDEX := "res://data/textured_models.json"
## Variant ops that only resize, so the UVs survive them (PropVariants does the same sizes).
const SCALES := {"large": Vector3(1.24, 1.16, 1.24), "small": Vector3(0.76, 0.76, 0.76), "alt": Vector3(1.13, 0.94, 1.06)}

static var _index: Dictionary = {}
static var _loaded := false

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

## Whether the textured model can stand in for a variant. Damage ops need MeshKit geometry,
## so those variants keep the untextured model.
static func shows(kind: String, ops: PackedStringArray) -> bool:
	return has(kind) and Array(ops).all(func(op): return SCALES.has(op))

static func scale_of(ops: PackedStringArray) -> Vector3:
	var s := Vector3.ONE
	for op in ops:
		if op != "open":
			s *= SCALES[op] as Vector3
	return s

## A resized copy with the same UVs and material.
static func scaled(src: ArrayMesh, s: Vector3) -> ArrayMesh:
	var out := ArrayMesh.new()
	for i in src.get_surface_count():
		var st := SurfaceTool.new()
		st.append_from(src, i, Transform3D(Basis.from_scale(s), Vector3.ZERO))
		st.set_material(src.surface_get_material(i))
		st.commit(out)
	return out

## The imported mesh itself, so it keeps its UVs and the importer's LODs.
static func mesh(kind: String) -> ArrayMesh:
	var spec: Dictionary = index()[kind]
	var scene := load(spec.path) as PackedScene
	if scene == null:
		push_error("TexturedModels: no model for %s" % kind)
		return ArrayMesh.new()
	var root := scene.instantiate()
	var found := root.find_children("*", "MeshInstance3D", true, false)
	var out: ArrayMesh = (found[0] as MeshInstance3D).mesh as ArrayMesh
	root.free()
	for i in out.get_surface_count():
		var material := out.surface_get_material(i) as BaseMaterial3D
		if material != null:
			dress_prop(material, float(spec.roughness))
	return out

## Retain authored normal, metal and roughness maps. Older colour-only
## exports use the catalog roughness.
static func dress_prop(m: BaseMaterial3D, roughness: float) -> void:
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if m is StandardMaterial3D and m.roughness_texture == null:
		m.roughness = roughness

## Visible texels, and a flat roughness: the textures carry colour only.
static func dress(m: StandardMaterial3D, roughness: float) -> void:
	if m == null:
		return
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.roughness_texture = null
	m.roughness = roughness
	m.metallic_texture = null
	m.metallic = 0.0
