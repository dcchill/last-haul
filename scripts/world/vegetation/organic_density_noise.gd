@tool
extends "res://addons/proton_scatter/src/modifiers/base_modifier.gd"
## Removes candidates according to repeatable world-space habitat noise.

@export_range(0.001, 1.0, 0.001) var frequency := 0.055
@export_range(1, 8) var octaves := 3
@export_range(0.0, 1.0, 0.01) var minimum_density := 0.05
@export_range(0.0, 1.0, 0.01) var maximum_density := 1.0
@export var noise_seed := 1234

func _init() -> void:
	display_name = "Organic Density Noise"
	category = "Remove"
	can_restrict_height = false
	global_reference_frame_available = false

func _process_transforms(transforms, domain, seed) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = noise_seed
	noise.frequency = frequency
	noise.fractal_octaves = octaves
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var kept: Array[Transform3D] = []
	for t: Transform3D in transforms.list:
		var p: Vector3 = domain.get_global_transform() * t.origin
		var density := lerpf(minimum_density, maximum_density, clampf((noise.get_noise_2d(p.x, p.z) + 1.0) * 0.5, 0.0, 1.0))
		if rng.randf() < density:
			kept.append(t)
	transforms.list = kept
