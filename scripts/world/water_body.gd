class_name WaterBody
extends Node3D
## A body of water that can be waded, swum and drowned in. The node sits on the water
## surface at the centre of the rectangle, and the water reaches `depth` below it.
## Rotate it only around Y. It has no collision: the bed and banks come from the map.

const GROUP := "water"
## Water deeper than this over the ground is somewhere the infected won't go.
const WADE_LIMIT := 0.35
## How far under the bed a point still counts, so feet resting on it never slip out.
const BED_SLACK := 0.4

var size := Vector2(10, 10)
var depth := 3.0

func _init(size_ := Vector2(10, 10), depth_ := 3.0) -> void:
	size = size_
	depth = depth_

func _ready() -> void:
	add_to_group(GROUP)
	add_child(surface_mesh(size))

static func surface_mesh(s: Vector2) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := PlaneMesh.new()
	m.size = s
	m.material = Mats.get_mat("water")
	mi.mesh = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

## Surface height over `p`, or NAN when `p` is beside or below this water. Points above
## the surface count, so callers compare heights themselves.
func level_at(p: Vector3) -> float:
	var local := global_transform.affine_inverse() * p
	if absf(local.x) > size.x * 0.5 or absf(local.z) > size.y * 0.5 or local.y < -depth - BED_SLACK:
		return NAN
	return global_position.y

## How far `p` is under water. Zero means dry.
static func submersion(tree: SceneTree, p: Vector3) -> float:
	var best := 0.0
	for w: WaterBody in tree.get_nodes_in_group(GROUP):
		var level := w.level_at(p)
		if not is_nan(level):
			best = maxf(best, level - p.y)
	return best

## Whether the ground at or below `p` is too deep under water to walk on. Casts down
## from just above `p`, so a bridge deck over water is dry ground.
static func too_deep(world: World3D, tree: SceneTree, p: Vector3) -> bool:
	for body: WaterBody in tree.get_nodes_in_group(GROUP):
		var level := body.level_at(p)
		if is_nan(level):
			continue
		var from := p + Vector3.UP * 0.6
		var bottom := Vector3(p.x, minf(level - body.depth - BED_SLACK, p.y - 0.5), p.z)
		var hit := world.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, bottom, 1))
		var ground: float = hit.position.y if not hit.is_empty() else bottom.y
		if level - ground > WADE_LIMIT:
			return true
	return false

## Cuts deep water out of a navmesh bake, so no path leads through it.
static func carve(src: NavigationMeshSourceGeometryData3D, bodies: Array) -> void:
	for body: WaterBody in bodies:
		var h := body.size * 0.5
		var corners := PackedVector3Array()
		for c: Vector2 in [Vector2(-h.x, -h.y), Vector2(h.x, -h.y), Vector2(h.x, h.y), Vector2(-h.x, h.y)]:
			var at := body.global_transform * Vector3(c.x, 0.0, c.y)
			corners.append(Vector3(at.x, 0.0, at.z))
		var low := body.global_position.y - body.depth - BED_SLACK
		var tall := body.global_position.y - WADE_LIMIT - low
		if tall > 0.0:
			src.add_projected_obstruction(corners, low, tall, true)

## Distinguishes navmesh caches for different water.
static func signature(bodies: Array) -> int:
	var parts := []
	for body: WaterBody in bodies:
		parts.append([body.global_transform, body.size, body.depth])
	return hash(parts)
