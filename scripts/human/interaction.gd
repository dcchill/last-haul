extends RefCounted
## A visual reservation follows a real support. Navigation, access, timing,
## consumption and loot ownership remain on the actor/director.
const CLAIM := &"_human_contact"
var support: Node3D
var actor: Node3D
var local := Transform3D.IDENTITY
var kind := ""
var weight := 0.0
var remaining := 0.0
var target := Vector3.ZERO
var _check := 0.0

func reserve(who: Node3D, node: Node3D, frame: Transform3D, action: String, duration: float, clearance := .18) -> bool:
	if not is_instance_valid(who) or not is_instance_valid(node) or not who.is_inside_tree() or not node.is_inside_tree():
		return false
	if not node.is_visible_in_tree() or duration<=0 or not frame.is_finite() or not frame.basis.is_conformal():
		return false
	var held: WeakRef = node.get_meta(CLAIM,null)
	if held and held.get_ref() and held.get_ref()!=self:
		return false
	var point := node.global_transform*frame
	var approach := who.to_local(point.origin)
	if approach.z>-.05 or absf(approach.x)>.82 or approach.length()>2 or approach.y<0 or approach.y>1.65:
		return false
	if not clear(who,node,point.origin,clearance):
		return false
	cancel()
	actor = who
	support = node
	local = frame
	kind = action
	remaining = duration
	support.set_meta(CLAIM,weakref(self))
	_check = .08
	return true

static func clear(who: Node3D, node: Node3D, point: Vector3, radius: float) -> bool:
	var space := who.get_world_3d().direct_space_state
	var start := who.global_position+Vector3.UP*1.02
	var line := PhysicsRayQueryParameters3D.create(start,point,DPMEnv.WORLD_AND_DOORS)
	var hit := space.intersect_ray(line)
	if not hit.is_empty() and hit.collider!=node and not node.is_ancestor_of(hit.collider) and hit.position.distance_to(point)>.04:
		return false
	var shape := SphereShape3D.new()
	shape.radius = radius
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY,start.lerp(point,.52))
	query.collision_mask = DPMEnv.WORLD_AND_DOORS|2|4
	if who.get_parent() is CollisionObject3D:
		query.exclude = [who.get_parent().get_rid()]
	for obstacle in space.intersect_shape(query,4):
		if obstacle.collider!=node and not node.is_ancestor_of(obstacle.collider):
			return false
	return true

func cancel() -> void:
	if is_instance_valid(support):
		var claim: WeakRef = support.get_meta(CLAIM,null)
		if claim and claim.get_ref()==self:
			support.remove_meta(CLAIM)
	support = null
	remaining = 0
	kind = ""

func tick(dt: float, interrupted: bool) -> void:
	remaining -= dt
	_check -= dt
	if remaining<=0 or interrupted or not is_instance_valid(support) or not support.is_inside_tree() or not support.is_visible_in_tree():
		cancel()
	else:
		var point := support.global_transform*local
		var desired := actor.to_local(point.origin)
		if desired.z>0 or desired.length()>2 or (_check<=0 and not clear(actor,support,point.origin,.12)):
			cancel()
		else:
			if _check<=0:
				_check = .12
			target = desired if weight==0 else target.lerp(desired,1-exp(-dt*22))
	weight = move_toward(weight,1.0 if remaining>.13 else 0.0,dt*6.5)
