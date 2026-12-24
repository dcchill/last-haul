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
var _clearance := .105

# The panel's Z plane accepts either side. Containers accept approach from any edge.
static func reachable(who: Node3D, frame: Transform3D, action: String) -> bool:
	if action not in ["open","search"] or not who.has_method("contact_reachable"):
		return false
	var toward := frame.origin-who.global_position
	if action=="open" and absf(who.global_basis.z.normalized().dot(frame.basis.z.normalized()))<.34:
		return false
	return toward.dot(who.global_basis.z)<-.05 and who.call("contact_reachable",who.to_local(frame.origin))


func reserve(who: Node3D, node: Node3D, frame: Transform3D, action: String, duration: float, clearance := .105) -> bool:
	if not is_instance_valid(who) or not is_instance_valid(node) or not who.is_inside_tree() or not node.is_inside_tree():
		return false
	if not node.is_visible_in_tree() or clearance<.05 or clearance>.4 or not is_finite(duration) or duration<=0 or not frame.is_finite() or not frame.basis.is_conformal():
		return false
	var held: WeakRef = node.get_meta(CLAIM) if node.has_meta(CLAIM) else null
	if held and held.get_ref() and held.get_ref()!=self:
		return false
	var point := node.global_transform*frame
	if not reachable(who,point,action):
		return false
	if not clear(who,node,point.origin,clearance):
		return false
	cancel()
	actor = who
	support = node
	local = frame
	kind = action
	remaining = duration
	_clearance = clearance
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
		var claim: WeakRef = support.get_meta(CLAIM) if support.has_meta(CLAIM) else null
		if claim and claim.get_ref()==self:
			support.remove_meta(CLAIM)
	support = null
	remaining = 0
	kind = ""

func tick(dt: float, interrupted: bool) -> void:
	if remaining<=0 and weight<=0:
		return
	remaining -= dt
	_check -= dt
	if remaining<=0 or interrupted or not is_instance_valid(actor) or not actor.is_inside_tree() or not is_instance_valid(support) or not support.is_inside_tree() or not support.is_visible_in_tree():
		cancel()
	else:
		var point := support.global_transform*local
		var desired := actor.to_local(point.origin)
		if not reachable(actor,point,kind) or (_check<=0 and not clear(actor,support,point.origin,_clearance)):
			cancel()
		else:
			if _check<=0:
				_check = .12
			target = desired if weight==0 else target.lerp(desired,1-exp(-dt*22))
	weight = move_toward(weight,1.0 if remaining>.13 else 0.0,dt*6.5)
