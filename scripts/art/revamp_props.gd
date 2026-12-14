@tool
extends RefCounted
## Binds the revamp surface shader to a baked model. `micro` names the tiling detail set.

const SHADER := preload("res://shaders/revamp.gdshader")
const SHARED := "res://assets/revamp/shared/micro_%s_%s.webp"
static var _made := {}
static var _index: Dictionary = {}

static func index() -> Dictionary:
	if _index.is_empty():
		_index = JSON.parse_string(FileAccess.get_file_as_string("res://data/revamp_props.json"))
	return _index

static func shows(kind: String, ops: PackedStringArray) -> bool:
	if not index().has(kind):
		return false
	for op in ops:
		if not TexturedModels.SCALES.has(op) and not (op == "open" and PropModels.opens(kind)):
			return false
	return ResourceLoader.exists("res://assets/revamp/props/%s.glb" % kind)

## Keep the imported LODs on single bodies. Articulated props need one mesh
## per pose for MultiMesh and loot swaps. Combine parts sharing a material.
static func mesh(kind: String, opened: bool) -> ArrayMesh:
	var spec: Dictionary = index()[kind]
	var scene := load("res://assets/revamp/props/%s.glb" % kind) as PackedScene
	var root := scene.instantiate()
	dress(root, spec.micro)
	var parts := root.find_children("*", "MeshInstance3D", true, false)
	var fit := Transform3D.IDENTITY
	if spec.has("scale"):
		fit = Transform3D(Basis.from_scale(PropModels._v3(spec.scale)), PropModels._v3(spec.offset))
	var moving: Dictionary = PropModels.index()[kind].moving
	var surfaces := {}
	var out := ArrayMesh.new()
	for part: MeshInstance3D in parts:
		var pose := part.transform
		if opened and moving.has(String(part.name)):
			pose *= PropModels.opening(moving[String(part.name)])
		var xf := fit * pose
		if parts.size() == 1 and xf == Transform3D.IDENTITY:
			out = part.mesh.duplicate()
			for i in out.get_surface_count():
				out.surface_set_material(i, part.get_active_material(i))
			break
		for i in part.mesh.get_surface_count():
			var mat := part.get_active_material(i)
			if not surfaces.has(mat):
				surfaces[mat] = SurfaceTool.new()
			surfaces[mat].append_from(part.mesh, i, xf)
	for mat in surfaces:
		var st: SurfaceTool = surfaces[mat]
		st.set_material(mat)
		st.commit(out)
	root.free()
	return out

static func dress(root: Node, micro := "hard", strength := 1.0) -> void:
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i) as BaseMaterial3D
			if src == null or src.albedo_texture == null:
				if src != null:
					src.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
				continue
			mi.set_surface_override_material(i, surface(src, micro, strength))

static func surface(src: BaseMaterial3D, micro: String, strength: float) -> ShaderMaterial:
	var key := "%s|%s" % [src.albedo_texture.resource_path, micro]
	if _made.has(key):
		return _made[key]
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.resource_name = src.resource_name
	m.set_shader_parameter("albedo_map", src.albedo_texture)
	m.set_shader_parameter("normal_map", src.normal_texture)
	m.set_shader_parameter("orm_map", src.roughness_texture)
	if src.emission_enabled and src.emission_texture != null:
		m.set_shader_parameter("emission_map", src.emission_texture)
		m.set_shader_parameter("emission_energy", 1.6)
	if micro != "":
		m.set_shader_parameter("micro_albedo", load(SHARED % [micro, "albedo"]))
		m.set_shader_parameter("micro_normal", load(SHARED % [micro, "normal"]))
		m.set_shader_parameter("micro_strength", strength)
	_made[key] = m
	return m
