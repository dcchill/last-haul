@tool
extends "res://addons/proton_scatter/src/modifiers/base_modifier.gd"
## Surface metadata comes from the first collider hit; unknown surfaces are rejected.

## Comma-separated surface IDs. Leave allowed empty to allow all configured IDs.
@export var allowed_surfaces := "grass,grass_dry,forest_floor,dirt,mud"
@export var excluded_surfaces := "sand,asphalt,concrete,water"
@export_range(0.0, 1.0, 0.01) var grass := 1.0
@export_range(0.0, 1.0, 0.01) var forest_floor := 0.7
@export_range(0.0, 1.0, 0.01) var dirt := 0.2
@export_range(0.0, 1.0, 0.01) var mud := 0.15
@export_range(0.0, 1.0, 0.01) var minimum_compatibility := 0.01
@export_flags_3d_physics var collision_mask := 1
@export var ray_offset := 10.0
@export var ray_length := 30.0
## Reject non-terrain colliders such as roads even if they report dirt.
@export var require_terrain_ground := true
## Enable where a known flat water plane covers the sampled terrain.
@export var reject_below_water := false
@export var water_level := -0.3
## Reject submerged ground under the map's WaterBody nodes, including masked water.
@export var respect_water_bodies := true

func _init() -> void:
	display_name = "Terrain Material Filter"
	category = "Remove"
	can_restrict_height = false
	global_reference_frame_available = false

func _process_transforms(transforms, domain, seed) -> void:
	if transforms.is_empty():
		return
	var gt: Transform3D = domain.get_global_transform()
	var queries: Array[PhysicsRayQueryParameters3D] = []
	for t: Transform3D in transforms.list:
		var p: Vector3 = gt * t.origin
		var query := PhysicsRayQueryParameters3D.create(p + Vector3.UP * ray_offset, p + Vector3.UP * (ray_offset - ray_length), collision_mask)
		queries.append(query)
	var hits: Array = await domain.get_root().get_physics_helper().execute(queries)
	if hits.size() != transforms.size():
		warning += "Terrain sampling failed; candidates were removed.\n"
		transforms.clear()
		return
	var water := _water_snapshot(domain.get_root()) if respect_water_bodies else []
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var kept: Array[Transform3D] = []
	for i in hits.size():
		var hit: Dictionary = hits[i]
		if hit.is_empty():
			continue
		var collider: Object = hit.get("collider")
		if not is_instance_valid(collider):
			continue
		if require_terrain_ground and (not collider is Node or not collider.is_in_group("terrain_ground")):
			continue
		if reject_below_water and (hit.position as Vector3).y <= water_level:
			continue
		if is_under_water(hit.position, water):
			continue
		var surface := str(collider.get_meta("surface", ""))
		var weight := compatibility(surface)
		if weight >= minimum_compatibility and rng.randf() < weight:
			kept.append(transforms.list[i])
	transforms.list = kept

func _water_snapshot(root: Node3D) -> Array:
	var result: Array = []
	if OS.get_thread_caller_id() == OS.get_main_thread_id():
		_collect_water(root, result, null)
	else:
		var done := Semaphore.new()
		_collect_water.call_deferred(root, result, done)
		done.wait()
	return result

func _collect_water(root: Node3D, result: Array, done: Semaphore) -> void:
	if is_instance_valid(root) and root.is_inside_tree():
		# Editor previews contain internal WaterBody nodes whose non-tool _ready()
		# has not added them to the runtime water group yet.
		var pending: Array[Node] = [root.get_tree().root]
		while not pending.is_empty():
			var body: Node = pending.pop_back()
			pending.append_array(body.get_children(true))
			if body is Node3D and body.has_method("level_at") and (body.is_in_group("water") or (body.get_script() != null and body.get_script().resource_path == "res://scripts/world/water_body.gd")) and body.get_world_3d() == root.get_world_3d():
				result.append({"inverse": body.global_transform.affine_inverse(), "size": body.size,
					"depth": body.depth, "cells": body.cells, "grid": body.grid})
	if done != null:
		done.post()

## WaterBody.level_at semantics, using a snapshot so worker threads never access nodes.
static func is_under_water(point: Vector3, bodies: Array) -> bool:
	for body: Dictionary in bodies:
		var local: Vector3 = body.inverse * point
		var size: Vector2 = body.size
		if size.x <= 0.0 or size.y <= 0.0 or absf(local.x) > size.x * 0.5 or absf(local.z) > size.y * 0.5:
			continue
		if local.y > 0.0 or local.y < -float(body.depth) - 0.4:
			continue
		var cells: PackedByteArray = body.cells
		if not cells.is_empty():
			var grid: Vector2i = body.grid
			if grid.x <= 0 or grid.y <= 0 or cells.size() < grid.x * grid.y:
				continue
			var at := Vector2i(((Vector2(local.x, local.z) + size * 0.5) / size * Vector2(grid)).floor()).clamp(Vector2i.ZERO, grid - Vector2i.ONE)
			if cells[at.y * grid.x + at.x] == 0:
				continue
		return true
	return false

func compatibility(surface: String) -> float:
	var allowed := allowed_surfaces.split(",", false)
	for entry in excluded_surfaces.split(",", false):
		if entry.strip_edges() == surface:
			return 0.0
	if not allowed.is_empty():
		var found := false
		for entry in allowed:
			found = found or entry.strip_edges() == surface
		if not found:
			return 0.0
	match surface:
		"grass", "grass_dry": return clampf(grass, 0.0, 1.0)
		"forest_floor": return clampf(forest_floor, 0.0, 1.0)
		"dirt": return clampf(dirt, 0.0, 1.0)
		"mud": return clampf(mud, 0.0, 1.0)
		_: return 0.0
