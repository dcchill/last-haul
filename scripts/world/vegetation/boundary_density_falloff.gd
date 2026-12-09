@tool
extends "res://addons/proton_scatter/src/modifiers/base_modifier.gd"
## Fade the union of positive shapes and respect negative shapes.

@export_range(0.01, 100.0, 0.1) var falloff_distance := 5.0
@export_range(0.0, 1.0, 0.01) var falloff_strength := 1.0
@export_range(0.1, 5.0, 0.1) var falloff_curve := 1.0
@export_range(0.0, 1.0, 0.01) var boundary_irregularity := 0.3
@export_range(0.001, 1.0, 0.001) var boundary_noise_scale := 0.12
@export var noise_seed := 1234

func _init() -> void:
	display_name = "Boundary Density Falloff"
	category = "Remove"
	can_restrict_height = false
	global_reference_frame_available = false

func _process_transforms(transforms, domain, seed) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = noise_seed
	noise.frequency = boundary_noise_scale
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var kept: Array[Transform3D] = []
	var gt: Transform3D = domain.get_global_transform()
	var inv := gt.affine_inverse()
	for t: Transform3D in transforms.list:
		if not domain.is_point_inside(t.origin):
			continue
		var p: Vector3 = gt * t.origin
		var nearest := falloff_distance
		# Sample the actual shape union, including holes. World-space rays also work for rotated shapes.
		for direction in 16:
			var a := TAU * direction / 16.0
			var ray := Vector3(cos(a), 0, sin(a))
			for step in range(1, 9):
				var d := falloff_distance * step / 8.0
				if not domain.is_point_inside(inv * (p + ray * d)):
					nearest = minf(nearest, d - falloff_distance / 8.0)
					break
		var n := noise.get_noise_2d(p.x, p.z)
		var f := clampf(nearest / maxf(falloff_distance, 0.01) + n * boundary_irregularity, 0.0, 1.0)
		var probability := lerpf(1.0, pow(f, falloff_curve), falloff_strength)
		if rng.randf() < probability:
			kept.append(t)
	transforms.list = kept
