class_name Mats
extends RefCounted
## Shared physical material library for the detailed low-poly direction.
## Related assets share materials so the world reads as one place. Color, roughness
## and metallic response describe the physical material; a subtle noise grain breaks
## uniformity without becoming decorative texture.

static var _cache: Dictionary = {}
static var _grain: NoiseTexture2D = null
static var _grain_coarse: NoiseTexture2D = null

## key: [albedo, roughness, metallic, mode] — mode: "world" (world triplanar), "obj" (object triplanar), "flat"
const DEFS := {
	# Architecture and ground
	"concrete": [Color(0.50, 0.50, 0.48), 0.92, 0.0, "world"],
	"concrete_dark": [Color(0.34, 0.35, 0.34), 0.94, 0.0, "world"],
	"concrete_panel": [Color(0.58, 0.57, 0.53), 0.9, 0.0, "world"],
	"plaster": [Color(0.70, 0.69, 0.64), 0.95, 0.0, "world"],
	"plaster_green": [Color(0.50, 0.57, 0.50), 0.95, 0.0, "world"],
	"tile": [Color(0.62, 0.63, 0.60), 0.55, 0.0, "world"],
	"lino": [Color(0.38, 0.42, 0.40), 0.6, 0.0, "world"],
	"brick": [Color(0.44, 0.28, 0.22), 0.95, 0.0, "world"],
	"asphalt": [Color(0.20, 0.21, 0.21), 0.95, 0.0, "world"],
	"road_line": [Color(0.70, 0.62, 0.32), 0.85, 0.0, "flat"],
	"dirt": [Color(0.33, 0.29, 0.22), 1.0, 0.0, "world"],
	"gravel": [Color(0.42, 0.41, 0.38), 1.0, 0.0, "world"],
	"grass": [Color(0.30, 0.36, 0.22), 1.0, 0.0, "world"],
	"grass_dry": [Color(0.42, 0.40, 0.25), 1.0, 0.0, "world"],
	"roof_felt": [Color(0.22, 0.22, 0.22), 0.95, 0.0, "world"],
	# Metals
	"metal_galv": [Color(0.55, 0.57, 0.57), 0.55, 0.7, "world"],
	"metal_olive": [Color(0.33, 0.36, 0.26), 0.7, 0.25, "obj"],
	"metal_grey": [Color(0.42, 0.44, 0.44), 0.6, 0.35, "obj"],
	"metal_blue": [Color(0.26, 0.33, 0.40), 0.65, 0.3, "obj"],
	"metal_white": [Color(0.74, 0.74, 0.70), 0.6, 0.2, "obj"],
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
	"plastic_white": [Color(0.80, 0.80, 0.76), 0.5, 0.0, "obj"],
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
	"paper": [Color(0.78, 0.76, 0.68), 1.0, 0.0, "flat"],
	"cardboard": [Color(0.52, 0.40, 0.26), 1.0, 0.0, "obj"],
	"mattress": [Color(0.62, 0.62, 0.58), 1.0, 0.0, "obj"],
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
	"blood": [Color(0.24, 0.03, 0.03), 0.2, 0.0, "flat"],
	"vegetation": [Color(0.24, 0.32, 0.18), 0.9, 0.0, "obj"],
	"vegetation_dark": [Color(0.16, 0.22, 0.13), 0.9, 0.0, "obj"],
	"bark": [Color(0.27, 0.22, 0.17), 1.0, 0.0, "obj"],
}

const EMISSIVE := {
	"light_panel": [Color(0.95, 0.96, 0.92), 2.2],
	"light_warm": [Color(1.0, 0.82, 0.55), 2.0],
	"light_red": [Color(1.0, 0.12, 0.08), 2.6],
	"light_green": [Color(0.3, 1.0, 0.45), 2.0],
	"light_amber": [Color(1.0, 0.62, 0.15), 2.4],
	"screen": [Color(0.35, 0.75, 0.65), 1.4],
	"screen_off": [Color(0.05, 0.07, 0.07), 0.0],
	"fire": [Color(1.0, 0.5, 0.15), 3.0],
	"bio_glow": [Color(0.62, 0.78, 0.30), 0.9],
	"muzzle": [Color(1.0, 0.75, 0.35), 6.0],
}

static func grain() -> NoiseTexture2D:
	if _grain == null:
		_grain = _make_noise(0.06, 3, Color(0.88, 0.88, 0.88), Color(1.0, 1.0, 1.0), 256)
	return _grain

static func grain_coarse() -> NoiseTexture2D:
	if _grain_coarse == null:
		_grain_coarse = _make_noise(0.012, 4, Color(0.8, 0.8, 0.8), Color(1.0, 1.0, 1.0), 256)
	return _grain_coarse

static func _make_noise(freq: float, octaves: int, lo: Color, hi: Color, size: int) -> NoiseTexture2D:
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = freq
	n.fractal_octaves = octaves
	var ramp := Gradient.new()
	ramp.set_color(0, lo)
	ramp.set_color(1, hi)
	var t := NoiseTexture2D.new()
	t.width = size
	t.height = size
	t.seamless = true
	t.noise = n
	t.color_ramp = ramp
	return t

static func get_mat(key: String) -> Material:
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	if EMISSIVE.has(key):
		var e: Array = EMISSIVE[key]
		m.albedo_color = e[0]
		m.emission_enabled = e[1] > 0.0
		m.emission = e[0]
		m.emission_energy_multiplier = e[1]
		m.roughness = 0.4
	elif DEFS.has(key):
		var d: Array = DEFS[key]
		m.albedo_color = d[0]
		m.roughness = d[1]
		m.metallic = d[2]
		m.metallic_specular = 0.4
		match d[3]:
			"world":
				m.albedo_texture = grain_coarse() if key in ["grass", "grass_dry", "dirt", "asphalt", "gravel"] else grain()
				m.uv1_triplanar = true
				m.uv1_world_triplanar = true
				m.uv1_scale = Vector3(0.35, 0.35, 0.35)
				m.uv1_triplanar_sharpness = 2.0
			"obj":
				m.albedo_texture = grain()
				m.uv1_triplanar = true
				m.uv1_scale = Vector3(1.5, 1.5, 1.5)
			"glass":
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				m.cull_mode = BaseMaterial3D.CULL_DISABLED
	else:
		push_warning("Mats: unknown material %s" % key)
		m.albedo_color = Color.MAGENTA
	_cache[key] = m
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
