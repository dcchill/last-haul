@tool
class_name VegetationProfile
extends Resource
## Suggested placement parameters; item weights map to Proton ScatterItem proportions.
@export_range(0.0, 10.0, 0.01) var candidates_per_square_metre := 0.8
@export_range(0.001, 1.0, 0.001) var noise_frequency := 0.055
@export_range(1, 8) var noise_octaves := 3
@export_range(0.0, 1.0, 0.01) var minimum_density := 0.05
@export_range(0.0, 1.0, 0.01) var maximum_density := 1.0
@export_range(0.1, 100.0, 0.1) var boundary_distance := 5.0
@export var item_kinds := PackedStringArray(["grass_tuft"])
@export var item_weights := PackedFloat32Array([1.0])
@export_range(1.0, 1000.0, 1.0) var render_distance := 60.0

## Apply to existing Proton modifier resources and ScatterItem nodes.
## The caller chooses the Create modifier and supplies its candidate count or spacing.
func apply_to(noise: Resource, boundary: Resource, items: Array) -> void:
	noise.frequency = noise_frequency
	noise.octaves = noise_octaves
	noise.minimum_density = minimum_density
	noise.maximum_density = maximum_density
	boundary.falloff_distance = boundary_distance
	for i in mini(items.size(), item_weights.size()):
		items[i].proportion = maxi(0, roundi(item_weights[i] * 100.0))
		items[i].visibility_range_end = render_distance
		items[i].override_cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
