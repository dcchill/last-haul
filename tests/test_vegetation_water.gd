extends Node
const Filter = preload("res://scripts/world/vegetation/terrain_material_filter.gd")
const List = preload("res://addons/proton_scatter/src/common/transform_list.gd")

class Helper:
	var hits: Array[Dictionary] = []
	func execute(_queries: Array) -> Array[Dictionary]:
		return hits
class ScatterRoot extends Node3D:
	var helper = Helper.new()
	func get_physics_helper():
		return helper
class Domain:
	var root: ScatterRoot
	func get_root():
		return root
	func get_global_transform() -> Transform3D:
		return Transform3D.IDENTITY

func _ready() -> void:
	var scatter := ScatterRoot.new()
	add_child(scatter)
	var body := WaterBody.new(Vector2(10, 10), 3.0)
	body.position = Vector3(20, 2, 0)
	body.set_cells(PackedByteArray([1, 0, 0, 0]), Vector2i(2, 2))
	add_child(body)
	body.remove_from_group("water") # Editor previews do not run WaterBody._ready().
	var ground := StaticBody3D.new()
	ground.set_meta("surface", "grass")
	ground.add_to_group("terrain_ground")
	add_child(ground)
	var water_pos := Vector3(18, 1.8, -2)
	var dry_pos := Vector3(22, 1.8, -2)
	var above_pos := Vector3(18, 2.2, -2)
	for p in [water_pos, dry_pos, above_pos]:
		scatter.helper.hits.append({"position": p, "collider": ground})
	var candidates = List.new()
	for p in [water_pos, dry_pos, above_pos]:
		candidates.list.append(Transform3D(Basis.IDENTITY, p))
	var domain = Domain.new()
	domain.root = scatter
	var filter = Filter.new()
	await filter._process_transforms(candidates, domain, 123)
	assert(candidates.size() == 2)
	assert(candidates.list[0].origin == dry_pos)
	assert(candidates.list[1].origin == above_pos)
	var thread := Thread.new()
	thread.start(func(): return filter._water_snapshot(scatter))
	while thread.is_alive():
		await get_tree().process_frame
	var snapshot: Array = thread.wait_to_finish()
	assert(Filter.is_under_water(water_pos, snapshot))
	assert(not Filter.is_under_water(dry_pos, snapshot))
	print("water filter integration passed")
	get_tree().quit()
