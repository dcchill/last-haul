class_name ARSensor
extends RefCounted
## One sensor on the current first-person view. Discover materialized actors
## at 10 Hz. Reproject and re-test the shortlist every frame, so an old
## sighting never persists when the sight moves or a door closes.

const GROUPS := [&"player", &"scavenger", &"infected", &"autonomous_machine"]
const MAX_CONTACTS := 3
const MAX_CANDIDATES := 10
const MAX_SHAPES := 128
const RANGE_M := 90.0
const SCAN_M := 32.0
const SCAN_PERIOD := 0.82
const SCAN_ON := 0.64
const WORLD_MASK := 1 | (1 << 6) # Same world and hinged doors as AI sight.
const HITBOX_MASK := 1 << 3

## Deliberately contains no target identity, world transform or AI state.
class Contact:
	var center: Vector2
	var size: Vector2
	var depth: float
	var label: String
	var uncertain: bool

var _pool: Array[Contact] = []
var _contacts: Array[Contact] = []
var _candidates: Array[Node3D] = []
var _distances := PackedFloat32Array()
var _world_ray := PhysicsRayQueryParameters3D.new()
var _behind_ray := PhysicsRayQueryParameters3D.new()
var _actor_ray := PhysicsRayQueryParameters3D.new()
var _shared_body: StaticBody3D
var _owners := PackedInt32Array()
var _frames: Array[Transform3D] = []
var _bounds: Array[AABB] = []
var _camera: Camera3D
var _observer: Node3D
var _due := 0.0
var _scan_time := 0.0

func _init() -> void:
	for i in MAX_CONTACTS:
		_pool.append(Contact.new())
	_world_ray.collision_mask = WORLD_MASK
	_world_ray.hit_from_inside = true
	_behind_ray.collision_mask = WORLD_MASK
	_behind_ray.hit_from_inside = true
	_actor_ray.collision_mask = HITBOX_MASK
	_actor_ray.collide_with_areas = true
	_actor_ray.collide_with_bodies = false
	_actor_ray.hit_from_inside = true

func clear() -> void:
	_camera = null
	_observer = null
	_shared_body = null
	_candidates.clear()
	_contacts.clear()
	_due = 0.0
	_scan_time = 0.0

## The returned view and its contacts are borrowed until the next sample.
func sample(camera: Camera3D, observer: Node3D, window: Rect2, optic: ItemStack,
		scan: bool, delta: float) -> Array[Contact]:
	_contacts.clear()
	_shared_body = null
	var mode := AROptic.mode(optic)
	if not is_instance_valid(camera) or not camera.is_inside_tree() or not camera.current \
			or not is_instance_valid(observer) or not observer.is_inside_tree() \
			or not window.has_area() or mode == AROptic.BASIC:
		clear()
		return _contacts
	if observer is Player:
		var weapon: PlayerWeapons = observer.weapons
		if observer.remote or observer.dead or observer.down or observer.ui_open \
				or not observer.camera.current or (observer.view.third_person and observer.view.sights < 0.999) \
				or not weapon or not weapon.aim_held or weapon.ads_t < 0.98 or AROptic.fitted(weapon.stack) != optic \
				or camera != (weapon._scope_camera if weapon._scoped() else observer.camera):
			clear()
			return _contacts
	if camera != _camera or observer != _observer:
		clear()
		_camera = camera
		_observer = observer
		var skip: Array[RID] = []
		if observer is Player:
			for box in observer._ballistic_hitboxes:
				skip.append(box.get_rid())
		_actor_ray.exclude = skip
	_due -= delta
	if _due <= 0.000001:
		_due = 0.1
		_acquire(window.grow(window.size.length() * 0.1))
	scan = scan and mode == AROptic.SCAN
	_scan_time = _scan_time + delta if scan else 0.0
	var pulse := scan and fmod(_scan_time, SCAN_PERIOD) < SCAN_ON
	var world := camera.get_world_3d()
	var reach := _visible_range(camera.environment if camera.environment else world.environment)
	var space := world.direct_space_state
	for actor in _candidates:
		if not is_instance_valid(actor) or not actor.is_visible_in_tree() or actor.is_queued_for_deletion():
			continue
		_resolve(actor, window, space, reach, pulse)
		if _contacts.size() == MAX_CONTACTS:
			break
	return _contacts

func _visible_range(env: Environment) -> float:
	# The outdoor grades already account for local rain, snow, dust and fog.
	var reach := minf(RANGE_M, _camera.far)
	if env and env.fog_enabled:
		reach = minf(reach, 1.05 / maxf(0.001, env.fog_density))
	if Game.raid and Game.raid.zone is ZoneOutdoor and Game.raid.zone.grade:
		var night: float = Game.raid.zone.grade.night
		reach = minf(reach, lerpf(RANGE_M, 20.0, night))
	if _observer is Player and _observer.low_light():
		reach = minf(reach, 18.0)
	return reach

func _acquire(area: Rect2) -> void:
	_candidates.clear()
	_distances.clear()
	for group in GROUPS:
		for actor: Node3D in _camera.get_tree().get_nodes_in_group(group):
			if actor != _observer:
				_consider(actor, area)
	# Guests get presentation nodes only. Never query abstract population
	# records, remembered enemies, squad intelligence or event affiliations.
	if Coop.phase == "active" and Coop.world and not Coop.authority():
		for replica in Coop.world.relevance.replicas.values():
			_consider(replica.node, area)

func _consider(actor: Node3D, area: Rect2) -> void:
	if not is_instance_valid(actor) or not actor.is_inside_tree():
		return
	var center := actor.global_position
	if not actor.is_in_group(&"autonomous_machine"):
		center.y += 1.0
	var d2 := _camera.global_position.distance_squared_to(center)
	if d2 > RANGE_M * RANGE_M or (_distances.size() == MAX_CANDIDATES and d2 >= _distances[-1]):
		return
	if _camera.is_position_behind(center) or not actor.is_visible_in_tree() \
			or actor.get_world_3d() != _camera.get_world_3d():
		return
	if not area.has_point(_camera.unproject_position(center)):
		return
	var i := _distances.bsearch(d2)
	_distances.insert(i, d2)
	_candidates.insert(i, actor)
	if _candidates.size() > MAX_CANDIDATES:
		_candidates.pop_back()
		_distances.resize(MAX_CANDIDATES)

## Use a point on the animated torso. This follows a crouch, a stagger and
## the cheaper distant rigs. A single hand around a corner is insufficient.
func _torso(boxes: Array) -> Vector3:
	for box: Hitbox in boxes:
		if box.zone == "torso" and box.is_visible_in_tree() and box.get_child_count():
			return box.get_child(0).global_position
	return Vector3.INF

func _resolve(actor: Node3D, window: Rect2, space: PhysicsDirectSpaceState3D, reach: float, pulse: bool) -> void:
	var point: Vector3
	var label := "HUMAN"
	var dimensions := Vector2(0.57, 1.68)
	if actor.is_in_group(&"autonomous_machine"):
		point = actor.global_position
		label = "MACHINE"
		dimensions = Vector2(0.84, 0.56)
	elif actor is Player:
		if actor.dead or actor.seated() or (actor.body and not actor.body.is_visible_in_tree()):
			return
		point = _torso(actor._ballistic_hitboxes)
	elif actor is Scavenger:
		if actor.state == Scavenger.S.DEAD:
			return
		point = _torso(actor._hitboxes)
		dimensions.y = actor.eye_pos().y - actor.global_position.y + 0.14
	elif actor is Infected and actor.is_in_group(&"infected"):
		if actor.state == Infected.S.DEAD or not (_camera.cull_mask & Zone.CHARACTER_LAYER):
			return
		point = _torso(actor.hitboxes)
		dimensions.y = actor.height
		label = "INFECTED"
	elif Coop.phase == "active" and not Coop.authority() and (actor is Infected or not actor is CollisionObject3D):
		point = actor.global_position + Vector3.UP
		label = "HUMAN" if actor is ScavModel else "INFECTED"
	else:
		return
	if not point.is_finite() or not _camera.is_position_in_frustum(point):
		return
	if not actor is Infected and not (_camera.cull_mask & 1):
		return
	var center := _camera.unproject_position(point)
	if not window.has_point(center):
		return
	var eye := _camera.global_position
	var d2 := eye.distance_squared_to(point)
	if d2 > reach * reach:
		return
	_world_ray.from = eye
	_world_ray.to = point
	var hit := space.intersect_ray(_world_ray)
	var uncertain: bool = not hit.is_empty() and hit.collider != actor
	if uncertain:
		if not pulse or d2 > SCAN_M * SCAN_M or not _thin_sheet(hit, eye, point):
			return
		# Recast the *whole* path. Starting beyond the panel would skip
		# another barrier, especially if their collision volumes overlap.
		_behind_ray.from = eye
		_behind_ray.to = point
		_behind_ray.exclude = [hit.rid]
		var behind := space.intersect_ray(_behind_ray)
		if not behind.is_empty() and behind.collider != actor:
			return
	_actor_ray.from = eye
	_actor_ray.to = point
	var front := space.intersect_ray(_actor_ray)
	if not front.is_empty() and (not front.collider is Hitbox or front.collider.actor != actor):
		return
	var px := center.distance_to(_camera.unproject_position(point + _camera.global_basis.y))
	var out := _pool[_contacts.size()]
	out.uncertain = uncertain
	if uncertain:
		# One coarse, intermittent return shape regardless of entity type.
		# The exposed depth is that of the barrier, never a range to the actor.
		var radius := maxf(1.0, minf(px * 0.2, window.size.y * 0.12))
		var jitter := sin(floorf(_scan_time * 5.0) * 3.7) * radius * 0.4
		var origin := window.get_center()
		out.center = origin + (center - origin).snappedf(radius) + Vector2(jitter, -jitter * 0.5)
		if not window.has_point(out.center):
			return
		out.size = Vector2(0.75, 1.5) * snappedf(px, maxf(1.0, window.size.y * 0.04))
		out.depth = (eye - hit.position).dot(_camera.global_basis.z)
		out.label = "UNVERIFIED"
		_contacts.append(out)
		return
	out.center = center
	out.size = dimensions * px
	out.depth = (eye - point).dot(_camera.global_basis.z)
	# Confidence depends on apparent detail, independent of render resolution.
	var fraction := out.size.y / _camera.get_viewport().get_visible_rect().size.y
	if fraction < 0.009:
		return
	out.label = label if fraction >= 0.022 else "UNKNOWN"
	_contacts.append(out)

## A weak material tag alone cannot authorize a whole building. Insist on
## a thin vertical box and one isolated crossing along the actual sight ray.
func _thin_sheet(hit: Dictionary, eye: Vector3, point: Vector3) -> bool:
	var body := hit.collider as StaticBody3D
	if not body or hit.normal.is_zero_approx() or absf(hit.normal.y) > 0.3:
		return false
	var owner := body.shape_find_owner(hit.shape)
	var shape := body.shape_owner_get_owner(owner) as CollisionShape3D
	if not shape or not shape.shape is BoxShape3D or body.shape_owner_get_shape_count(owner) != 1:
		return false
	var node: Node = shape
	while node:
		if node.is_in_group(&"terrain_ground") or node.get_meta(&"ar_scan_protected", false) \
				or node.get_meta(&"reinforced", false) or node.get_meta(&"protected", false):
			return false
		if node is Door and (node.locked or not node.key_id.is_empty() or node.material != "wood"):
			return false
		node = node.get_parent()
	var tagged: bool = shape.has_meta(&"ar_scan_material") or body.get_meta(&"ar_scan_panel", false)
	var box := shape.shape as BoxShape3D
	var frame := shape.global_transform
	var size := box.size * frame.basis.get_scale().abs()
	var width := size[size.min_axis_index()]
	var thickness := float(body.get_meta(&"thickness", width if tagged else INF))
	var resist := float(body.get_meta(&"pen_resist", 0.0 if tagged else INF))
	if not is_finite(thickness) or thickness <= 0.0 or not is_finite(resist) or resist < 0.0:
		return false
	match shape.get_meta(&"ar_scan_material", body.get_meta(&"surface", "")):
		"wood":
			if thickness > (0.141 if tagged else 0.11) or width > 0.141 or resist > 16.0:
				return false
		"glass":
			if thickness > 0.05 or width > 0.051 or resist > 6.0:
				return false
		"metal":
			if thickness > 0.04 or width > 0.061 or resist > 15.0:
				return false
		_:
			return false
	var ray := (frame.basis.inverse() * eye.direction_to(point)).abs()
	var travel := box.size / ray.max(Vector3.ONE * 0.00001)
	if travel[travel.min_axis_index()] > 0.17:
		return false
	# A shared RID must be clear of all its other volumes. Several actors
	# can be behind a single window. Reuse its shape transforms within this
	# sample only, so a moving or newly fitted barrier takes effect at once.
	if body != _shared_body:
		var owners := body.get_shape_owners()
		if owners.size() == 1:
			return true
		if not tagged or owners.size() > MAX_SHAPES:
			return false
		_shared_body = null
		_owners = owners
		_bounds.resize(owners.size())
		_frames.resize(owners.size())
		for i in owners.size():
			var sibling := body.shape_owner_get_owner(owners[i]) as CollisionShape3D
			if not sibling or not sibling.shape is BoxShape3D or body.shape_owner_get_shape_count(owners[i]) != 1:
				return false
			var span: Vector3 = sibling.shape.size
			_bounds[i] = AABB(-0.5 * span, span)
			_frames[i] = sibling.global_transform.affine_inverse()
		_shared_body = body
	if not tagged:
		return false
	for i in _owners.size():
		if _owners[i] == owner:
			continue
		var inv := _frames[i]
		if _bounds[i].intersects_segment(inv * eye, inv * point) != null:
			return false
	return true
