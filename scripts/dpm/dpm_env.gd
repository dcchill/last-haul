class_name DPMEnv
extends RefCounted
## World queries against real collision shapes. Nothing assumes a grid or full cubes,
## so partial geometry, debris and rebuilt collision are read the same way.

const WORLD := 1
const WORLD_AND_DOORS := 1 | (1 << 6)
const WALL_MAX_NORMAL_Y := 0.6
const TOP_MIN_NORMAL_Y := 0.7
const PROBE_HEIGHTS: Array[float] = [0.35, 0.65, 0.95, 1.25, 1.55, 1.85]
const DEPTHS: Array[float] = [0.05, 0.2, 0.35, 0.5, 0.65, 0.8]
const CLEARANCE_RADIUS := 0.3

enum Fail { NONE, NO_LEDGE, NO_ROOM }

var body: CharacterBody3D
var cfg: DPMConfig

## Result of the last find_ledge().
var ledge_top := 0.0
var ledge_land := Vector3.ZERO
var ledge_vault := false
var ledge_fail := Fail.NONE

var _ray := PhysicsRayQueryParameters3D.new()
var _shape := PhysicsShapeQueryParameters3D.new()
var _capsule := CapsuleShape3D.new()

func _init(b: CharacterBody3D, c: DPMConfig) -> void:
	body = b
	cfg = c
	_ray.exclude = [b.get_rid()]
	_shape.exclude = [b.get_rid()]
	_shape.collision_mask = WORLD_AND_DOORS
	_capsule.radius = CLEARANCE_RADIUS

func _cast(from: Vector3, to: Vector3) -> Dictionary:
	_ray.from = from
	_ray.to = to
	_ray.collision_mask = WORLD
	return body.get_world_3d().direct_space_state.intersect_ray(_ray)

func surface_id(feet: Vector3) -> String:
	var hit := _cast(feet + Vector3.UP * 0.2, feet + Vector3.DOWN * 0.4)
	if hit.is_empty() or hit.collider == null:
		return "concrete"
	return String(hit.collider.get_meta("surface", "concrete"))

## Whether the column from knee height to h is free, so a thin beam cannot be skipped.
## Starting above the knees keeps stairs and floor clutter from reading as a ceiling.
func clear_above(feet: Vector3, h: float) -> bool:
	var bottom := minf(h - CLEARANCE_RADIUS * 2.0, 0.55)
	_capsule.height = h - bottom
	_shape.shape = _capsule
	_shape.transform = Transform3D(Basis.IDENTITY, feet + Vector3.UP * ((bottom + h) * 0.5))
	return body.get_world_3d().direct_space_state.intersect_shape(_shape, 1).is_empty()

## Finds the feet position on a step just ahead along dir, or Vector3.INF when there is
## no walkable tread or the capsule has no room to rise and move onto it.
func step_up(from: Transform3D, dir: Vector3, reach: float) -> Vector3:
	var feet := from.origin
	var probe := feet + dir * (cfg.capsule_radius + 0.04)
	var hit := _cast(probe + Vector3.UP * cfg.step_height, probe + Vector3.UP * 0.02)
	if hit.is_empty() or hit.normal.y < TOP_MIN_NORMAL_Y:
		return Vector3.INF
	var tread_y: float = hit.position.y
	var lift := Vector3.UP * (tread_y - feet.y + 0.01)
	if body.test_move(from, lift):
		return Vector3.INF
	var raised := from.translated(lift)
	var forward := dir * reach
	if body.test_move(raised, forward):
		return Vector3.INF
	return raised.origin + forward

## Whether a whole capsule of height h fits with its feet here.
func fits(feet: Vector3, h: float) -> bool:
	_capsule.height = maxf(h, CLEARANCE_RADIUS * 2.0)
	_shape.shape = _capsule
	_shape.transform = Transform3D(Basis.IDENTITY, feet + Vector3.UP * (_capsule.height * 0.5 + 0.02))
	return body.get_world_3d().direct_space_state.intersect_shape(_shape, 1).is_empty()

## Looks for a climbable ledge along flat direction dir. On success the ledge_* fields
## describe a validated route. On failure ledge_fail says why.
func find_ledge(feet: Vector3, dir: Vector3, max_h: float) -> bool:
	ledge_fail = Fail.NO_LEDGE
	if max_h < cfg.ledge_min:
		return false
	var wall := _find_wall(feet, dir, max_h)
	if wall == Vector3.INF:
		return false
	wall.y = feet.y
	var top := INF
	var thickness := -1.0
	var ceiling := feet.y + max_h + 0.25
	for d in DEPTHS:
		var x := wall + dir * d
		var hit := _cast(Vector3(x.x, ceiling, x.z), Vector3(x.x, feet.y + 0.15, x.z))
		var found: bool = not hit.is_empty() and hit.normal.y >= TOP_MIN_NORMAL_Y
		if top == INF:
			if found:
				top = hit.position.y
		elif not found or hit.position.y < top - 0.25:
			thickness = d
			break
	if top == INF:
		return false
	var h := top - feet.y
	if h < cfg.ledge_min or h > max_h:
		return false
	ledge_fail = Fail.NO_ROOM
	var y := top + 0.04
	if not fits(Vector3(feet.x, y, feet.z), cfg.crouch_height):
		return false
	ledge_top = y
	if thickness > 0.0:
		var far := wall + dir * (thickness + cfg.capsule_radius + 0.08)
		far.y = y
		if fits(far, cfg.crouch_height):
			ledge_land = far
			ledge_vault = true
			ledge_fail = Fail.NONE
			return true
	var land := wall + dir * (cfg.capsule_radius + 0.1)
	land.y = y
	if not fits(land, cfg.crouch_height):
		return false
	ledge_land = land
	ledge_vault = false
	ledge_fail = Fail.NONE
	return true

func _find_wall(feet: Vector3, dir: Vector3, max_h: float) -> Vector3:
	for h in PROBE_HEIGHTS:
		if h > max_h:
			break
		var from := feet + Vector3.UP * h
		var hit := _cast(from, from + dir * (cfg.capsule_radius + cfg.ledge_reach))
		if not hit.is_empty() and absf(hit.normal.y) < WALL_MAX_NORMAL_Y and hit.normal.dot(-dir) > 0.45:
			return hit.position
	return Vector3.INF
