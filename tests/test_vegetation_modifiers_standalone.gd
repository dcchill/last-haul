extends SceneTree
const Organic = preload("res://scripts/world/vegetation/organic_density_noise.gd")
const Boundary = preload("res://scripts/world/vegetation/boundary_density_falloff.gd")
const Surface = preload("res://scripts/world/vegetation/terrain_material_filter.gd")
const Profile = preload("res://scripts/world/vegetation/vegetation_profile.gd")
const TransformList = preload("res://addons/proton_scatter/src/common/transform_list.gd")

class Domain:
	func get_global_transform() -> Transform3D:
		return Transform3D.IDENTITY
	func is_point_inside(p: Vector3) -> bool:
		return absf(p.x) < 10.0 and absf(p.z) < 10.0

func _initialize() -> void:
	var surface = Surface.new()
	assert(surface.compatibility("grass") == 1.0)
	assert(is_equal_approx(surface.compatibility("mud"), 0.15))
	assert(surface.compatibility("sand") == 0.0)
	assert(surface.compatibility("unknown") == 0.0)
	surface.excluded_surfaces = "grass"
	assert(surface.compatibility("grass") == 0.0)
	var water := [{"inverse": Transform3D.IDENTITY, "size": Vector2(10, 10), "depth": 3.0,
		"cells": PackedByteArray([1, 0, 0, 0]), "grid": Vector2i(2, 2)}]
	assert(Surface.is_under_water(Vector3(-2, -0.2, -2), water))
	assert(not Surface.is_under_water(Vector3(2, -0.2, -2), water))
	assert(not Surface.is_under_water(Vector3(-2, 0.1, -2), water))
	assert(not Surface.is_under_water(Vector3(20, -0.2, -2), water))
	assert(not Surface.is_under_water(Vector3(-2, -4.0, -2), water))
	water[0].inverse = Transform3D(Basis.IDENTITY, Vector3(-20, -2, 0))
	assert(Surface.is_under_water(Vector3(18, 1.8, -2), water))
	var profile = Profile.new()
	var profile_noise = Organic.new()
	var profile_boundary = Boundary.new()
	profile.noise_frequency = 0.2
	profile.boundary_distance = 3.0
	profile.apply_to(profile_noise, profile_boundary, [])
	assert(is_equal_approx(profile_noise.frequency, 0.2))
	assert(is_equal_approx(profile_boundary.falloff_distance, 3.0))
	for preset in ["natural_grass", "maintained_grass", "abandoned_grass", "coastal_grass", "wetlands", "forest_undergrowth", "overgrown_infrastructure", "dirt_transition"]:
		assert(load("res://scripts/world/vegetation/profiles/%s.tres" % preset) != null)
	var domain = Domain.new()
	var a = TransformList.new()
	var b = TransformList.new()
	for x in range(-10, 11):
		for z in range(-10, 11):
			var t := Transform3D(Basis.IDENTITY, Vector3(x, 0, z))
			a.list.append(t)
			b.list.append(t)
	var boundary = Boundary.new()
	boundary._process_transforms(a, domain, 42)
	boundary._process_transforms(b, domain, 42)
	assert(a.list == b.list)
	assert(a.size() < 400 and a.size() > 0)
	var organic = Organic.new()
	organic._process_transforms(a, domain, 17)
	organic._process_transforms(b, domain, 17)
	assert(a.list == b.list)
	assert(a.size() > 0)
	print("vegetation modifier checks passed: ", a.size())
	quit()
