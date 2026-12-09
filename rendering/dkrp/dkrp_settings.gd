extends Resource
## The same artistic controls are used across presets. Radius caps are filter pixels.

const OFF := 0
const PRESETS := ["Off", "Low", "Medium", "High", "Ultra"]

@export var enabled := true
@export_enum("Off", "Low", "Medium", "High", "Ultra") var quality := 3
@export_range(0, 1) var kuwahara_blend := 1.0
@export_range(0, 1) var anisotropy_strength := 0.75
@export_range(0, 1) var variance_weighting := 0.85
@export_range(0, 1) var edge_preservation := 0.90
@export_range(0, 1) var low_light_protection := 0.95
@export_range(0, 1) var distance_protection := 0.90
@export_range(0, 1) var depth_rejection := 0.95
@export_range(0, 1) var normal_rejection := 0.85
@export_range(0, 1) var weapon_protection := 0.95
@export_range(0, 1) var optic_protection := 1.0
@export_range(0, 1) var reconstruction_strength := 1.0
@export_range(0.5, 2.0) var radius_scale := 1.0
@export_range(0, 4) var minimum_feature_size := 1.0
@export_range(0, 1) var dithering_intensity := 0.12
@export_range(0, 1) var tonal_quantization := 0.18
@export_enum("Bayer 4×4", "Bayer 8×8", "Blue noise", "Hybrid") var dithering_mode := 3
@export_range(1, 4, 1) var pattern_scale := 1
@export_range(0.0, 0.35) var shadow_falloff := 0.16
@export_range(0.55, 1.0) var highlight_falloff := 0.88

func active() -> bool:
	return enabled and quality != OFF

func preset() -> Vector3i:
	return [Vector3i.ZERO, Vector3i(2, 4, 2), Vector3i(2, 4, 3),
		Vector3i(2, 8, 4), Vector3i(1, 8, 5)][clampi(quality, 0, 4)]
