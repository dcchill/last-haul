@tool
class_name PbrLib
extends RefCounted
## The PBR material library (data/pbr_materials.json, shaders/pbr.gdshader). A key names a
## family, an optional colour and an optional variant: `pbr_metal_painted_olive@rusted`,
## `pbr_concrete`, `pbr_glass_smoked@dirty`. Mats.get_mat serves these keys too, so props
## and maps use them like any other material. One material per key and projection.

enum Mapping { WORLD, OBJECT, UV }

const PREFIX := "pbr_"
const DATA := "res://data/pbr_materials.json"
const SHADER := preload("res://shaders/pbr.gdshader")
const GLASS_SHADER := preload("res://shaders/pbr_glass.gdshader")
const MAPS := "res://assets/materials/%s/%s_%s.jpg"
const WEAR := "res://assets/materials/shared/wear_mask.jpg"
const WEAR_PARAMS := ["desaturate", "value_mul", "roughness_add", "dust", "grime", "foot", "streaks", "fade", "chips", "rust", "rust_stain", "contam"]

static var _data: Dictionary = {}
static var _cache: Dictionary = {}

static func data() -> Dictionary:
	if _data.is_empty():
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(DATA))
		if parsed is Dictionary:
			_data = parsed
		else:
			push_error("PbrLib: cannot read " + DATA)
	return _data

static func families() -> Array:
	return data().families.keys()

static func variants() -> Array:
	return data().variants.keys()

static func is_key(key: String) -> bool:
	return key.begins_with(PREFIX)

## {family, colour, variant}, or {} when the key names nothing in the library.
static func parse(key: String) -> Dictionary:
	if not is_key(key):
		return {}
	var halves := key.substr(PREFIX.length()).split("@")
	var variant := halves[1] if halves.size() == 2 else "clean"
	if halves.size() > 2 or not data().variants.has(variant):
		return {}
	var body := halves[0]
	for family: String in data().families:
		var def: Dictionary = data().families[family]
		if body == family:
			return {"family": family, "colour": def.colour, "variant": variant}
		if body.begins_with(family + "_"):
			var colour := body.substr(family.length() + 1)
			if def.colours.has(colour):
				return {"family": family, "colour": colour, "variant": variant}
	return {}

static func key_of(family: String, colour := "", variant := "clean") -> String:
	var key := PREFIX + family
	if colour != "":
		key += "_" + colour
	if variant != "clean":
		key += "@" + variant
	return key

static func get_mat(key: String, projection := Mapping.WORLD) -> Material:
	var cache_key := "%s|%d" % [key, projection]
	if _cache.has(cache_key):
		return _cache[cache_key]
	var spec := parse(key)
	var m: Material
	if spec.is_empty():
		push_warning("PbrLib: unknown material %s" % key)
		var missing := StandardMaterial3D.new()
		missing.albedo_color = Color.MAGENTA
		m = missing
	else:
		m = _build(spec, projection)
		m.resource_name = key
	_cache[cache_key] = m
	return m

static func _build(spec: Dictionary, projection: Mapping) -> ShaderMaterial:
	var def: Dictionary = data().families[spec.family]
	var colour := Color(String(def.colours[spec.colour]))
	var m := ShaderMaterial.new()
	var glass: bool = def.get("shader", "") == "glass"
	m.shader = GLASS_SHADER if glass else SHADER
	m.set_shader_parameter("wear_tex", load(WEAR))
	if glass:
		colour.a = float(def.alpha[spec.colour])
		m.set_shader_parameter("roughness_v", float(def.get("colour_roughness", {}).get(spec.colour, def.roughness)))
	else:
		for map in ["albedo", "normal", "orm"]:
			m.set_shader_parameter(map + "_tex", load(MAPS % [def.maps, def.maps, map]))
		m.set_shader_parameter("projection", int(projection))
		m.set_shader_parameter("repeats", float(def.repeats))
		m.set_shader_parameter("normal_depth", float(def.normal_depth))
		m.set_shader_parameter("metallic_v", float(def.metallic))
		m.set_shader_parameter("specular_v", float(def.specular))
		var sub: Dictionary = def.substrate
		m.set_shader_parameter("substrate", Color(String(sub.colour)))
		m.set_shader_parameter("substrate_roughness", float(sub.roughness))
		m.set_shader_parameter("substrate_metallic", float(sub.metallic))
		var extra: Dictionary = def.get("params", {})
		for p: String in extra:
			m.set_shader_parameter(p, float(extra[p]))
	m.set_shader_parameter("tint", colour)
	var wear := wear_of(spec.family, spec.variant)
	for p: String in wear:
		m.set_shader_parameter(p, wear[p])
	if not glass and float(wear.get("rust", 0.0)) > 0.0:
		for map in ["albedo", "normal", "orm"]:
			m.set_shader_parameter("rust_" + map, load(MAPS % ["rust", "rust", map]))
	return m

## The shader parameters of a variant as this family takes it.
static func wear_of(family: String, variant: String) -> Dictionary:
	var response: Dictionary = data().families[family].get("response", {})
	var out := {}
	var v: Dictionary = data().variants[variant]
	for p: String in v:
		out[p] = float(v[p]) * float(response.get(p, 1.0))
	return out
