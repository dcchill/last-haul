class_name DistanceFade
extends RefCounted
## Materials and meshes whose instances come and go by their own distance from the player,
## so batches of them never pop (shaders/distance_fade.gdshaderinc). Props and most
## vegetation dissolve; ground plants (Mats.ground_plant) grow out of the ground.
##
## `near` and `far` are ranges in metres, Vector2.ZERO for none: an instance appears
## across `near` and is gone past far.y. The node drawing the instances must stay visible
## until all of them have gone: set its range with reach().

const STANDARD := preload("res://shaders/fade_standard.gdshader")
## The part of a prop's draw range it is fully shown for.
const SOLID_PART := 0.85

static var _shaders: Dictionary = {}    # "path|defines" -> Shader
static var _materials: Dictionary = {}  # [source, near, far] -> Material
static var _meshes: Dictionary = {}     # [source, near, far] -> ArrayMesh

## The stretch over which something with this draw range goes.
static func band(draw_range: float) -> Vector2:
	return Vector2(draw_range * SOLID_PART, draw_range)

## A copy of a shared mesh that fades. The original, its materials and its surface names
## are left as they are. Cached for the session: only for meshes that live as long.
static func mesh(src: ArrayMesh, near: Vector2, far: Vector2) -> ArrayMesh:
	var key := [src, near, far]
	if not _meshes.has(key):
		var out := src.duplicate() as ArrayMesh
		for i in out.get_surface_count():
			out.surface_set_material(i, material(src.surface_get_material(i), near, far))
		_meshes[key] = out
	return _meshes[key]

## The cached fading copy of a shared material.
static func material(src: Material, near: Vector2, far: Vector2) -> Material:
	var key := [src, near, far]
	if not _materials.has(key):
		_materials[key] = build(src, near, far)
	return _materials[key]

## A new fading copy of a material. One whose shader has no fade is returned as it is.
static func build(src: Material, near: Vector2, far: Vector2) -> Material:
	if src is ShaderMaterial:
		var shader := _variant((src as ShaderMaterial).shader, ["LH_DISTANCE_FADE"])
		if shader == null:
			return src
		var m := src.duplicate() as ShaderMaterial
		m.shader = shader
		var height = (src as ShaderMaterial).get_shader_parameter("plant_height")
		_set_ranges(m, near, far, height != null and float(height) > 0.0)
		return m
	var std := src as BaseMaterial3D
	if std == null:
		return src
	if std.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
		# Glass and wire are blended already, so the engine's alpha fade suits them.
		if far.y <= 0.0:
			return src
		var clear := std.duplicate() as BaseMaterial3D
		clear.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
		clear.distance_fade_min_distance = far.y
		clear.distance_fade_max_distance = far.x
		return clear
	var defines := []
	if std.cull_mode == BaseMaterial3D.CULL_DISABLED:
		defines.append("LH_FADE_TWO_SIDED")
	if std.texture_filter in [BaseMaterial3D.TEXTURE_FILTER_NEAREST, BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS,
			BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS_ANISOTROPIC]:
		defines.append("LH_FADE_NEAREST")
	var out := ShaderMaterial.new()
	out.resource_name = std.resource_name
	out.shader = _variant(STANDARD, defines)
	out.set_shader_parameter("albedo", std.albedo_color)
	if std.albedo_texture != null:
		out.set_shader_parameter("albedo_tex", std.albedo_texture)
	if std.normal_enabled and std.normal_texture != null:
		out.set_shader_parameter("normal_tex", std.normal_texture)
		out.set_shader_parameter("normal_depth", std.normal_scale)
	out.set_shader_parameter("use_vertex_color", std.vertex_color_use_as_albedo)
	out.set_shader_parameter("roughness_v", std.roughness)
	out.set_shader_parameter("metallic_v", std.metallic)
	out.set_shader_parameter("specular_v", std.metallic_specular)
	_set_ranges(out, near, far, false)
	return out

static func _set_ranges(m: ShaderMaterial, near: Vector2, far: Vector2, grow: bool) -> void:
	m.set_shader_parameter("fade_near", near)
	m.set_shader_parameter("fade_far", far)
	m.set_shader_parameter("fade_grow", 1.0 if grow else 0.0)

## The shader with `defines` set, or null if it has no code for the fade.
static func _variant(src: Shader, defines: Array) -> Shader:
	if not "distance_fade.gdshaderinc" in src.code:
		return null
	if defines.is_empty():
		return src
	var key := src.resource_path + "|" + ",".join(defines)
	if not _shaders.has(key):
		var lines := ""
		for d: String in defines:
			lines += "#define %s\n" % d
		var shader := Shader.new()
		shader.code = src.code.replace("shader_type spatial;", "shader_type spatial;\n" + lines)
		_shaders[key] = shader
	return _shaders[key]

## How far the farthest of these instances stands from the middle of the batch, which is
## the point the engine measures a node's visibility range to.
static func spread(box: AABB, xforms: Array) -> float:
	if xforms.is_empty():
		return 0.0
	var all: AABB = xforms[0] * box
	for xf: Transform3D in xforms:
		all = all.merge(xf * box)
	var middle := all.get_center()
	var most := 0.0
	for xf: Transform3D in xforms:
		most = maxf(most, xf.origin.distance_to(middle))
	return most

## Draw ranges for a batch, so that the engine only drops it once nothing in it shows.
static func reach(node: GeometryInstance3D, box: AABB, xforms: Array, near: Vector2, far: Vector2) -> void:
	var r := spread(box, xforms) + 1.0
	node.visibility_range_begin = maxf(0.0, near.x - r)
	node.visibility_range_end = far.y + r if far.y > 0.0 else 0.0

## For a single object or a merged building: the engine's own fade, over `margin` metres.
static func settle(node: GeometryInstance3D, draw_range: float, margin: float) -> void:
	node.visibility_range_end = draw_range
	node.visibility_range_end_margin = margin
	node.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
