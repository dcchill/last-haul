@tool
class_name Mats
extends RefCounted
## Shared material library (docs/design/01_ART_DIRECTION_BIBLE.md). Related assets
## share materials so the world reads as one place. The tint below carries the
## palette; a weathered CC0 photo texture (assets/textures, see TEX) and spatial
## grime carry the detail, through shaders/surface.gdshader. Engine response is
## kept simple: low specular, metallic only where it matters.

static var _cache: Dictionary = {}
const SURFACE_SHADER := preload("res://shaders/surface.gdshader")
const FOLIAGE_SHADER := preload("res://shaders/foliage.gdshader")
const FLAT_SHADER := preload("res://shaders/flat.gdshader")
const MODEL_SHADER := preload("res://shaders/model.gdshader")
const MODEL_TWO_SIDED_SHADER := preload("res://shaders/model_two_sided.gdshader")
const WATER_SHADER := preload("res://shaders/water.gdshader")
const GRIME_TEX := preload("res://assets/textures/grime.png")

## Desaturation applied to every tint except functional accents, so the world
## reads aged and stained while warnings and emergency colours stay startling.
const DESAT := 0.25
const ACCENTS := ["warning_yellow", "warning_stripe", "medical_red", "paint_red", "paint_orange", "road_line", "blood"]

## Photo detail per material: [texture, repeats per metre, detail mix]. Keys not
## listed fall back to `_default_tex`.
const TEX := {
	"palette": ["metal_worn", 0.8, 0.35],
	"concrete": ["concrete", 0.25, 1.0], "concrete_panel": ["concrete", 0.3, 1.0],
	"concrete_white": ["concrete", 0.3, 0.9], "sidewalk": ["concrete", 0.3, 1.0],
	"concrete_dark": ["concrete_stained", 0.25, 1.0], "char": ["concrete_stained", 0.4, 1.0],
	"plaster": ["plaster", 0.3, 1.0], "plaster_green": ["plaster", 0.3, 1.0],
	"siding_white": ["plaster", 0.35, 0.9], "siding_grey": ["plaster", 0.35, 0.9],
	"panel_mauve": ["plaster", 0.35, 0.9],
	"siding_blue": ["paint_peel", 0.35, 0.8], "siding_yellow": ["paint_peel", 0.35, 0.8],
	"siding_green": ["paint_peel", 0.35, 0.8],
	"tile": ["tile", 0.95, 1.0], "tile_white": ["tile", 0.95, 1.0], "lino": ["plaster", 0.5, 0.6],
	"brick": ["brick", 1.1, 1.0], "brick_pale": ["brick", 1.1, 1.0],
	"asphalt": ["asphalt", 0.2, 1.0], "roof_felt": ["asphalt", 0.3, 0.8],
	"dirt": ["dirt", 0.25, 1.0], "gravel": ["gravel", 0.4, 1.0],
	"sand": ["sand", 0.3, 1.0],
	"grass": ["ground", 0.15, 1.0], "grass_dry": ["ground", 0.15, 1.0],
	"shingle": ["roof", 0.7, 1.0], "shingle_red": ["roof", 0.7, 1.0], "shingle_brown": ["roof", 0.7, 1.0],
	"rust": ["rust", 0.5, 1.0],
	"metal_galv": ["metal_worn", 0.4, 0.8], "metal_olive": ["metal_worn", 0.8, 0.8],
	"metal_grey": ["metal_worn", 0.8, 0.8], "metal_blue": ["metal_worn", 0.8, 0.8],
	"metal_white": ["metal_worn", 0.8, 0.9], "metal_yellow": ["metal_worn", 0.8, 0.8],
	"metal_red": ["metal_worn", 0.8, 0.8], "metal_black": ["metal_worn", 0.8, 0.6],
	"police_blue": ["metal_worn", 0.8, 0.6], "warning_yellow": ["metal_worn", 0.8, 0.6],
	"warning_stripe": ["metal_worn", 0.8, 0.5], "medical_red": ["metal_worn", 0.8, 0.5],
	"steel_dark": ["metal_worn", 1.0, 0.4], "steel": ["metal_worn", 1.0, 0.4],
	"brass": ["metal_worn", 1.0, 0.3], "chrome": ["metal_worn", 1.0, 0.25],
	"wood": ["wood", 1.0, 1.0], "wood_dark": ["wood", 1.0, 1.0], "plywood": ["wood", 0.6, 0.7],
	"driftwood": ["wood", 1.1, 0.8], "bark_palm": ["wood", 1.6, 0.7],
	"bark_cypress": ["wood", 1.1, 0.7], "bark_mangrove": ["wood", 1.4, 0.7],
	"cardboard": ["wood", 1.5, 0.35], "bark": ["wood", 1.2, 0.8], "bark_conifer": ["wood", 0.8, 0.5],
	"wood_floor": ["wood_floor", 0.8, 1.0],
	"carpet": ["carpet", 1.0, 1.0], "carpet_red": ["carpet", 1.0, 1.0],
	"fabric_olive": ["fabric", 2.0, 0.8], "fabric_tan": ["fabric", 2.0, 0.8],
	"fabric_grey": ["fabric", 2.0, 0.8], "fabric_blue": ["fabric", 2.0, 0.8],
	"fabric_red": ["fabric", 2.0, 0.8], "fabric_green": ["fabric", 2.0, 0.8],
	"tarp": ["fabric", 1.0, 0.6], "tarp_olive": ["fabric", 1.0, 0.6], "canvas": ["fabric", 1.5, 0.8],
	"mattress": ["fabric", 1.5, 0.8], "sandbag": ["fabric", 1.5, 0.9], "leather": ["concrete_stained", 1.5, 0.5],
	"vegetation": ["ground", 0.8, 0.6], "vegetation_dark": ["ground", 0.8, 0.6],
}

## key: [albedo, roughness, metallic, mode] — mode: "world" (world triplanar), "obj" (object triplanar), "flat", "foliage", "glass", "water"
const DEFS := {
	# Architecture and ground
	"concrete": [Color(0.50, 0.50, 0.48), 0.92, 0.0, "world"],
	"concrete_dark": [Color(0.34, 0.35, 0.34), 0.94, 0.0, "world"],
	"concrete_panel": [Color(0.58, 0.57, 0.53), 0.9, 0.0, "world"],
	"plaster": [Color(0.64, 0.60, 0.50), 0.95, 0.0, "world"],
	"plaster_green": [Color(0.45, 0.52, 0.43), 0.95, 0.0, "world"],
	"tile": [Color(0.60, 0.60, 0.55), 0.55, 0.0, "world"],
	"lino": [Color(0.38, 0.42, 0.40), 0.6, 0.0, "world"],
	"brick": [Color(0.44, 0.28, 0.22), 0.95, 0.0, "world"],
	"asphalt": [Color(0.20, 0.21, 0.21), 0.95, 0.0, "world"],
	"road_line": [Color(0.70, 0.62, 0.32), 0.85, 0.0, "flat"],
	"dirt": [Color(0.33, 0.29, 0.22), 1.0, 0.0, "world"],
	"gravel": [Color(0.42, 0.41, 0.38), 1.0, 0.0, "world"],
	"sand": [Color(0.52, 0.45, 0.32), 1.0, 0.0, "world"],
	"grass": [Color(0.30, 0.33, 0.23), 1.0, 0.0, "world"],
	# Shared surface of the modular props' small parts, tinted per vertex (ModKit.fold)
	"palette": [Color(0.80, 0.80, 0.80), 0.68, 0.05, "obj"],
	"water": [Color(0.10, 0.14, 0.12, 0.86), 0.12, 0.0, "water"],
	"grass_dry": [Color(0.42, 0.40, 0.25), 1.0, 0.0, "world"],
	"roof_felt": [Color(0.22, 0.22, 0.22), 0.95, 0.0, "world"],
	# Metals
	"metal_galv": [Color(0.55, 0.57, 0.57), 0.55, 0.7, "world"],
	"metal_olive": [Color(0.34, 0.35, 0.27), 0.7, 0.25, "obj"],
	"metal_grey": [Color(0.42, 0.44, 0.44), 0.6, 0.35, "obj"],
	"metal_blue": [Color(0.26, 0.33, 0.40), 0.65, 0.3, "obj"],
	"metal_white": [Color(0.66, 0.65, 0.59), 0.6, 0.2, "obj"],
	"metal_yellow": [Color(0.72, 0.58, 0.16), 0.7, 0.2, "obj"],
	"metal_red": [Color(0.50, 0.14, 0.12), 0.7, 0.2, "obj"],
	"rust": [Color(0.45, 0.24, 0.13), 0.95, 0.15, "world"],
	"steel_dark": [Color(0.16, 0.17, 0.18), 0.42, 0.85, "obj"],
	"steel": [Color(0.50, 0.51, 0.52), 0.35, 0.9, "obj"],
	"brass": [Color(0.70, 0.55, 0.25), 0.35, 0.9, "obj"],
	"chrome": [Color(0.75, 0.76, 0.78), 0.2, 1.0, "obj"],
	# Other manufactured
	"wood": [Color(0.46, 0.33, 0.21), 0.8, 0.0, "obj"],
	"wood_dark": [Color(0.28, 0.20, 0.14), 0.8, 0.0, "obj"],
	"plywood": [Color(0.58, 0.47, 0.32), 0.9, 0.0, "world"],
	"polymer": [Color(0.12, 0.12, 0.12), 0.65, 0.0, "obj"],
	"polymer_tan": [Color(0.48, 0.42, 0.32), 0.7, 0.0, "obj"],
	"plastic_white": [Color(0.70, 0.69, 0.62), 0.5, 0.0, "obj"],
	"plastic_grey": [Color(0.46, 0.47, 0.47), 0.55, 0.0, "obj"],
	"plastic_blue": [Color(0.22, 0.36, 0.46), 0.55, 0.0, "obj"],
	"rubber": [Color(0.09, 0.09, 0.09), 0.92, 0.0, "obj"],
	"fabric_olive": [Color(0.30, 0.32, 0.22), 1.0, 0.0, "obj"],
	"fabric_tan": [Color(0.50, 0.44, 0.33), 1.0, 0.0, "obj"],
	"fabric_grey": [Color(0.36, 0.37, 0.38), 1.0, 0.0, "obj"],
	"fabric_blue": [Color(0.20, 0.27, 0.34), 1.0, 0.0, "obj"],
	"tarp": [Color(0.24, 0.34, 0.40), 0.85, 0.0, "obj"],
	"tarp_olive": [Color(0.32, 0.35, 0.24), 0.85, 0.0, "obj"],
	"canvas": [Color(0.54, 0.52, 0.42), 1.0, 0.0, "obj"],
	"paper": [Color(0.70, 0.66, 0.55), 1.0, 0.0, "flat"],
	"cardboard": [Color(0.52, 0.40, 0.26), 1.0, 0.0, "obj"],
	"mattress": [Color(0.60, 0.57, 0.48), 1.0, 0.0, "obj"],
	"warning_yellow": [Color(0.78, 0.62, 0.12), 0.75, 0.0, "obj"],
	"warning_stripe": [Color(0.12, 0.12, 0.12), 0.8, 0.0, "obj"],
	"medical_red": [Color(0.62, 0.12, 0.12), 0.6, 0.0, "obj"],
	"sandbag": [Color(0.46, 0.42, 0.30), 1.0, 0.0, "obj"],
	"glass": [Color(0.45, 0.55, 0.55, 0.32), 0.08, 0.2, "glass"],
	"chainlink": [Color(0.55, 0.57, 0.57, 0.42), 0.5, 0.6, "glass"],
	"glass_dirty": [Color(0.40, 0.44, 0.40, 0.55), 0.3, 0.1, "glass"],
	# Biological
	"skin_infected": [Color(0.50, 0.50, 0.44), 0.7, 0.0, "obj"],
	"skin_pale": [Color(0.62, 0.58, 0.52), 0.72, 0.0, "obj"],
	"skin_dark": [Color(0.32, 0.29, 0.27), 0.65, 0.0, "obj"],
	"flesh": [Color(0.42, 0.10, 0.10), 0.35, 0.0, "obj"],
	"sinew": [Color(0.56, 0.36, 0.32), 0.45, 0.0, "obj"],
	"growth": [Color(0.36, 0.38, 0.26), 0.3, 0.0, "obj"],
	"keratin": [Color(0.30, 0.28, 0.24), 0.5, 0.1, "obj"],
	"bone": [Color(0.74, 0.70, 0.60), 0.6, 0.0, "obj"],
	"blood": [Color(0.20, 0.04, 0.03), 0.2, 0.0, "flat"],
	"vegetation": [Color(0.24, 0.29, 0.19), 0.9, 0.0, "obj"],
	"vegetation_dark": [Color(0.16, 0.22, 0.13), 0.9, 0.0, "obj"],
	"bark": [Color(0.27, 0.22, 0.17), 1.0, 0.0, "obj"],
	# Conifers (TreeModels)
	"bark_conifer": [Color(0.44, 0.29, 0.22), 1.0, 0.0, "obj"],
	"needles_spruce": [Color(0.41, 0.46, 0.17), 1.0, 0.0, "foliage"],
	"needles_fir": [Color(0.34, 0.47, 0.20), 1.0, 0.0, "foliage"],
	"needles_orange": [Color(0.82, 0.40, 0.17), 1.0, 0.0, "foliage"],
	"needles_amber": [Color(0.68, 0.42, 0.14), 1.0, 0.0, "foliage"],
	# Palms and wetland plants (TreeModels, PropsSwamp)
	"bark_palm": [Color(0.36, 0.30, 0.22), 1.0, 0.0, "obj"],
	"needles_palm": [Color(0.31, 0.39, 0.17), 1.0, 0.0, "foliage"],
	"needles_palm_dry": [Color(0.46, 0.38, 0.20), 1.0, 0.0, "foliage"],
	"bark_cypress": [Color(0.40, 0.33, 0.27), 1.0, 0.0, "obj"],
	"needles_cypress": [Color(0.34, 0.40, 0.19), 1.0, 0.0, "foliage"],
	"needles_moss": [Color(0.52, 0.55, 0.43), 1.0, 0.0, "foliage"],
	"bark_mangrove": [Color(0.34, 0.23, 0.18), 1.0, 0.0, "obj"],
	"needles_mangrove": [Color(0.20, 0.35, 0.15), 1.0, 0.0, "foliage"],
	"sawgrass": [Color(0.33, 0.38, 0.17), 1.0, 0.0, "foliage"],
	"sawgrass_dry": [Color(0.46, 0.41, 0.23), 1.0, 0.0, "foliage"],
	"lilypad": [Color(0.24, 0.33, 0.16), 0.55, 0.0, "flat"],
	"lilypad_brown": [Color(0.33, 0.30, 0.15), 0.6, 0.0, "flat"],
	"lily_bloom": [Color(0.72, 0.68, 0.56), 0.8, 0.0, "flat"],
	"duckweed": [Color(0.31, 0.38, 0.14), 0.7, 0.0, "flat"],
	"driftwood": [Color(0.47, 0.43, 0.36), 1.0, 0.0, "obj"],
	# Outbreak Perimeter: residential, civic and street finishes
	"siding_white": [Color(0.64, 0.62, 0.55), 0.9, 0.0, "world"],
	"siding_blue": [Color(0.40, 0.48, 0.54), 0.9, 0.0, "world"],
	"siding_yellow": [Color(0.70, 0.62, 0.42), 0.9, 0.0, "world"],
	"siding_green": [Color(0.44, 0.51, 0.42), 0.9, 0.0, "world"],
	"siding_grey": [Color(0.50, 0.50, 0.48), 0.9, 0.0, "world"],
	"shingle": [Color(0.23, 0.22, 0.22), 0.95, 0.0, "world"],
	"shingle_red": [Color(0.36, 0.18, 0.14), 0.95, 0.0, "world"],
	"shingle_brown": [Color(0.32, 0.25, 0.18), 0.95, 0.0, "world"],
	"brick_pale": [Color(0.58, 0.48, 0.40), 0.95, 0.0, "world"],
	"concrete_white": [Color(0.62, 0.61, 0.56), 0.9, 0.0, "world"],
	"panel_mauve": [Color(0.50, 0.44, 0.50), 0.9, 0.0, "world"],
	"sidewalk": [Color(0.54, 0.53, 0.50), 0.95, 0.0, "world"],
	"carpet": [Color(0.30, 0.32, 0.35), 1.0, 0.0, "world"],
	"carpet_red": [Color(0.36, 0.20, 0.18), 1.0, 0.0, "world"],
	"wood_floor": [Color(0.44, 0.32, 0.21), 0.75, 0.0, "world"],
	"tile_white": [Color(0.70, 0.69, 0.62), 0.5, 0.0, "world"],
	"char": [Color(0.10, 0.09, 0.08), 1.0, 0.0, "world"],
	"fabric_red": [Color(0.44, 0.16, 0.14), 1.0, 0.0, "obj"],
	"fabric_green": [Color(0.26, 0.35, 0.28), 1.0, 0.0, "obj"],
	"leather": [Color(0.25, 0.17, 0.12), 0.7, 0.0, "obj"],
	"plastic_red": [Color(0.56, 0.15, 0.12), 0.55, 0.0, "obj"],
	"plastic_yellow": [Color(0.74, 0.60, 0.16), 0.55, 0.0, "obj"],
	"plastic_green": [Color(0.24, 0.44, 0.30), 0.55, 0.0, "obj"],
	"metal_black": [Color(0.10, 0.10, 0.11), 0.5, 0.4, "obj"],
	"police_blue": [Color(0.12, 0.16, 0.26), 0.55, 0.3, "obj"],
	"paint_white": [Color(0.80, 0.80, 0.76), 0.8, 0.0, "flat"],
	"paint_red": [Color(0.58, 0.10, 0.08), 0.8, 0.0, "flat"],
	"paint_orange": [Color(0.84, 0.40, 0.10), 0.8, 0.0, "flat"],
	"oil": [Color(0.05, 0.05, 0.06), 0.15, 0.2, "flat"],
	"scorch": [Color(0.05, 0.05, 0.05), 1.0, 0.0, "flat"],
	"puddle": [Color(0.11, 0.12, 0.13), 0.05, 0.3, "flat"],
	"stain": [Color(0.28, 0.24, 0.17), 1.0, 0.0, "flat"],
	"crack": [Color(0.08, 0.08, 0.08), 1.0, 0.0, "flat"],
	"glass_blue": [Color(0.26, 0.36, 0.42, 0.62), 0.12, 0.3, "glass"],
}

const EMISSIVE := {
	"light_panel": [Color(0.95, 0.96, 0.92), 2.2],
	"light_warm": [Color(1.0, 0.82, 0.55), 2.0],
	# fittings by lighting identity (tools/maps/eidolon/realism.gd): clinical green-white, office 4,000 K
	"light_cool": [Color(0.86, 0.97, 0.92), 2.2],
	"light_office": [Color(1.0, 0.93, 0.82), 2.2],
	"light_red": [Color(1.0, 0.12, 0.08), 2.6],
	"light_green": [Color(0.3, 1.0, 0.45), 2.0],
	"light_amber": [Color(1.0, 0.62, 0.15), 2.4],
	"light_sodium": [Color(1.0, 0.58, 0.22), 3.0],
	"screen": [Color(0.35, 0.75, 0.65), 1.4],
	"screen_off": [Color(0.05, 0.07, 0.07), 0.0],
	"fire": [Color(1.0, 0.5, 0.15), 3.0],
	"bio_glow": [Color(0.62, 0.78, 0.30), 0.9],
	"muzzle": [Color(1.0, 0.75, 0.35), 6.0],
}

static var _textures: Dictionary = {}

static func texture(tex_name: String) -> Texture2D:
	if not _textures.has(tex_name):
		_textures[tex_name] = load("res://assets/textures/%s.png" % tex_name)
	return _textures[tex_name]

## The palette tint for a key: DEFS colour, desaturated unless it is an accent.
static func tint(key: String) -> Color:
	var c: Color = DEFS[key][0]
	if key in ACCENTS:
		return c
	var l := c.get_luminance()
	var g := Color(l, l, l, c.a).lerp(c, 1.0 - DESAT)
	return g

static func get_mat(key: String) -> Material:
	if _cache.has(key):
		return _cache[key]
	var m: Material
	if PbrLib.is_key(key):
		m = PbrLib.get_mat(key)
	elif key == "grass_rock":
		var terrain := _surface("grass", DEFS.grass)
		terrain.set_shader_parameter("slope_blend", true)
		terrain.set_shader_parameter("rock_detail", texture("rock_face"))
		m = terrain
	elif EMISSIVE.has(key):
		var e: Array = EMISSIVE[key]
		var em := ShaderMaterial.new()
		em.shader = FLAT_SHADER
		em.set_shader_parameter("albedo", e[0])
		em.set_shader_parameter("emission", e[0])
		em.set_shader_parameter("emission_energy", e[1])
		em.set_shader_parameter("roughness_v", 0.4)
		em.set_shader_parameter("specular_v", 0.5)
		m = em
	elif DEFS.has(key):
		var d: Array = DEFS[key]
		if d[3] in ["world", "obj"]:
			m = _surface(key, d)
		elif d[3] == "foliage":
			var fm := ShaderMaterial.new()
			fm.shader = FOLIAGE_SHADER
			fm.set_shader_parameter("tint", tint(key))
			m = fm
		elif d[3] == "water":
			var wm := ShaderMaterial.new()
			wm.shader = WATER_SHADER
			wm.set_shader_parameter("tint", tint(key))
			wm.set_shader_parameter("ripple_tex", GRIME_TEX)
			m = wm
		elif d[3] == "glass":
			var sm := StandardMaterial3D.new()
			sm.albedo_color = tint(key)
			sm.roughness = d[1]
			sm.metallic = d[2]
			sm.metallic_specular = 0.3
			sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			sm.cull_mode = BaseMaterial3D.CULL_DISABLED
			m = sm
		else:
			var pm := ShaderMaterial.new()
			pm.shader = FLAT_SHADER
			pm.set_shader_parameter("albedo", tint(key))
			pm.set_shader_parameter("roughness_v", d[1])
			pm.set_shader_parameter("metallic_v", d[2])
			pm.set_shader_parameter("specular_v", 0.3)
			m = pm
	else:
		push_warning("Mats: unknown material %s" % key)
		var sm := StandardMaterial3D.new()
		sm.albedo_color = Color.MAGENTA
		m = sm
	_cache[key] = m
	return m

## Tree crowns opt in because potted foliage shares the same palette.
static func tree_foliage(key: String) -> Material:
	var cache_key := "__tree_foliage_" + key
	if not _cache.has(cache_key):
		var animated := get_mat(key).duplicate() as ShaderMaterial
		animated.set_shader_parameter("tree_wind", true)
		_cache[cache_key] = animated
	return _cache[cache_key]

## Opt in per plant mesh, since ground and bark can share these materials.
static func ground_plant(material: ShaderMaterial, height: float) -> ShaderMaterial:
	var animated := material.duplicate() as ShaderMaterial
	animated.set_shader_parameter("plant_height", height)
	return animated

## The variant of a key for architecture: no PSX vertex wobble. Snapping moves vertices
## by centimetres, which cracks walls and makes thin layers (frames, paving) fight.
static func still(key: String) -> Material:
	var cache_key := "__still_" + key
	if not _cache.has(cache_key):
		var m := get_mat(key)
		# The PBR library never wobbles, so it needs no second copy.
		if m is ShaderMaterial and not PbrLib.is_key(key):
			m = m.duplicate()
			(m as ShaderMaterial).set_shader_parameter("snap", false)
		_cache[cache_key] = m
	return _cache[cache_key]

## Gives every surface of a mesh (named by material key) its still material.
static func make_still(mesh: ArrayMesh) -> void:
	for i in mesh.get_surface_count():
		var key := mesh.surface_get_name(i)
		if key != "":
			mesh.surface_set_material(i, still(key))

## Grime multiply pass for imported palette models: "infected", "survivor" or "weapon".
static func grime_pass(kind: String) -> ShaderMaterial:
	var key := "__grime_" + kind
	if _cache.has(key):
		return _cache[key]
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/grime_pass.gdshader")
	m.set_shader_parameter("grime_tex", GRIME_TEX)
	match kind:
		"infected":
			m.set_shader_parameter("scale", 1.2)
			m.set_shader_parameter("amount", 0.75)
			m.set_shader_parameter("mottle", Vector3(0.76, 0.85, 0.58))
			m.set_shader_parameter("mottle_amt", 0.9)
			m.set_shader_parameter("crust", 0.6)
			m.set_shader_parameter("stain_amt", 0.35)
			m.set_shader_parameter("darken", 0.75)
		"weapon":
			m.set_shader_parameter("scale", 6.0)
			m.set_shader_parameter("amount", 0.5)
		_:
			m.set_shader_parameter("scale", 1.6)
			m.set_shader_parameter("amount", 0.55)
			m.set_shader_parameter("crust", 0.4)
			m.set_shader_parameter("darken", 0.9)
	m.render_priority = 1
	_cache[key] = m
	return m

## The PSX version of a tuned imported material (shaders/model.gdshader). Opaque
## materials only; anything see-through keeps its StandardMaterial3D.
static func psx_model(src: BaseMaterial3D) -> Material:
	if src.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
		return src
	var m := ShaderMaterial.new()
	m.shader = MODEL_SHADER if src.cull_mode == BaseMaterial3D.CULL_BACK else MODEL_TWO_SIDED_SHADER
	m.resource_name = src.resource_name
	m.set_shader_parameter("albedo", src.albedo_color)
	if src.albedo_texture != null:
		m.set_shader_parameter("albedo_tex", src.albedo_texture)
	m.set_shader_parameter("use_vertex_color", src.vertex_color_use_as_albedo)
	m.set_shader_parameter("roughness_v", src.roughness)
	m.set_shader_parameter("metallic_v", src.metallic)
	m.set_shader_parameter("specular_v", src.metallic_specular)
	m.next_pass = src.next_pass
	return m

## The palette texture of an imported model, aged: desaturated toward the bible's
## restrained palette. Cached per source texture.
static func weathered_palette(src: Texture2D, desat: float) -> Texture2D:
	var key := "__pal_%d_%.2f" % [src.get_instance_id(), desat]
	if _cache.has(key):
		return _cache[key]
	var img := src.get_image()
	if img == null:
		return src
	img = img.duplicate()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			var l := c.get_luminance()
			img.set_pixel(x, y, Color(l, l, l, c.a).lerp(c, 1.0 - desat))
	var t := ImageTexture.create_from_image(img)
	_cache[key] = t
	return t

## Textured, grimed surface (see shaders/surface.gdshader).
static func _surface(key: String, d: Array) -> ShaderMaterial:
	var world: bool = d[3] == "world"
	var t: Array = TEX.get(key, ["concrete", 1.2 if not world else 0.3, 0.3])
	var m := ShaderMaterial.new()
	m.shader = SURFACE_SHADER
	m.set_shader_parameter("tint", tint(key))
	m.set_shader_parameter("detail", texture(t[0]))
	m.set_shader_parameter("detail_scale", t[1])
	m.set_shader_parameter("detail_mix", t[2])
	m.set_shader_parameter("world_space", world)
	m.set_shader_parameter("grime_tex", GRIME_TEX)
	m.set_shader_parameter("grime", 0.6 if world else 0.35)
	m.set_shader_parameter("streaks", 0.7 if world else 0.25)
	m.set_shader_parameter("foot", 0.7 if world else 0.3)
	var metal: float = d[2]
	m.set_shader_parameter("roughness_v", d[1])
	m.set_shader_parameter("metallic_v", metal)
	# Non-PBR feel: only metal and wet-looking surfaces keep a real highlight.
	m.set_shader_parameter("specular_v", 0.35 if metal > 0.3 or d[1] < 0.5 else 0.2)
	return m

## Unshaded overlay used by the sensory adaptation to show infected through walls.
static func echo_overlay() -> ShaderMaterial:
	if _cache.has("__echo"):
		return _cache["__echo"]
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, depth_test_disabled, cull_back, blend_add;
instance uniform float strength : hint_range(0.0, 1.0) = 0.0;
uniform vec4 tint : source_color = vec4(0.75, 0.82, 0.55, 1.0);
void fragment() {
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	ALBEDO = tint.rgb;
	ALPHA = (0.08 + fres * 0.6) * strength;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	_cache["__echo"] = m
	return m
