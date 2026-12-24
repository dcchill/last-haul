extends Node
## A short world-only simulation for nearby human deaths. Never owns loot,
## hitboxes or the result of damage. Bake the last pose before freeing physics.
const MAX_ACTIVE := 6
static var active := 0
var actor: Node3D
var sk: Skeleton3D
var sim: PhysicalBoneSimulator3D
var elapsed := 0.0
var quiet := 0.0
var _poses := {}
var _mounts := []
var _fallback := Transform3D.IDENTITY
var _start := Vector3.ZERO
var _running := false
var _momentum := Vector3.ZERO
var _push := Vector3.ZERO

static func permitted(model: Node3D) -> bool:
	if active>=MAX_ACTIVE or not model.is_inside_tree() or not model.is_visible_in_tree():
		return false
	var camera := model.get_viewport().get_camera_3d()
	return camera and camera.global_position.distance_squared_to(model.global_position)<28*28 and camera.is_position_in_frustum(model.global_position+Vector3.UP)

func begin(model, fallback: Transform3D, momentum: Vector3, push: Vector3) -> void:
	actor = model
	sk = model.skeleton
	_fallback = fallback
	_start = actor.global_position
	_momentum = momentum.limit_length(1.35)
	_push = push.limit_length(2.0)
	model.interaction.cancel()
	model.release_interpolation()
	model._weapon = null
	for entry in model._worn:
		var index := sk.find_bone("Head" if entry[2] else "Chest")
		var mount: Node3D = entry[0]
		var pose := sk.global_transform*sk.get_bone_global_pose(index)
		_mounts.append([index,mount,pose.affine_inverse()*mount.global_transform])
	_running = true
	active += 1
	actor.add_child(self)
	# Damage can arrive while the physics server is flushing queries.
	call_deferred("_start_fall")

func _start_fall() -> void:
	if not is_inside_tree():
		return
	var profile := []
	_segment(profile,"Hips","Spine",.125,12,"none",0,0)
	_segment(profile,"Spine","Chest",.115,8,"cone",19,12)
	_segment(profile,"Chest","Neck",.16,17,"cone",23,14)
	_segment(profile,"Head","",.116,5,"cone",39,33)
	for side in [".L",".R"]:
		_segment(profile,"UpperArm"+side,"LowerArm"+side,.061,2.6,"cone",70,30)
		_segment(profile,"LowerArm"+side,"Hand"+side,.052,1.7,"hinge",125,0)
		_segment(profile,"UpperLeg"+side,"LowerLeg"+side,.087,8,"cone",56,19)
		_segment(profile,"LowerLeg"+side,"Foot"+side,.068,4,"hinge",0,-128)
	sim = InfectedRagdoll.assemble(sk,profile,actor.global_basis.x)
	sim.influence = 0.0
	for bone: PhysicalBone3D in sim.get_children():
		bone.linear_damp = .65
		bone.angular_damp = 4.5
		bone.collision_mask = DPMEnv.WORLD_AND_DOORS
	sim.physical_bones_start_simulation()
	for bone: PhysicalBone3D in sim.get_children():
		var upper: bool = String(bone.get("bone_name")) in ["Head","Chest","Spine"]
		bone.linear_velocity = _momentum+_push*(1.0 if upper else .18)

func _segment(profile: Array, key: String, end: String, radius: float, mass: float, joint: String, a: float, b: float) -> void:
	var rest := sk.get_bone_global_rest(sk.find_bone(key))
	var axis := Vector3.UP*.12
	if end!="":
		axis = sk.get_bone_global_rest(sk.find_bone(end)).origin-rest.origin
	var shape := CapsuleShape3D.new()
	shape.radius = radius
	shape.height = maxf(2*radius+.002,axis.length()+.018)
	var frame := Transform3D(Basis(Quaternion(Vector3.UP,axis.normalized())),rest.origin+axis*.5)
	profile.append({"bone":key,"offset":rest.affine_inverse()*frame,"shape":shape,"mass":mass,"joint":joint,"a":a,"b":b})

func _physics_process(dt: float) -> void:
	if not sim:
		return
	elapsed += dt
	sim.influence = smoothstep(0,.12,elapsed)
	var still := true
	var inv := sk.global_transform.affine_inverse()
	for pb: PhysicalBone3D in sim.get_children():
		var t := inv*pb.global_transform*pb.body_offset.affine_inverse()
		if not t.is_finite() or pb.global_position.distance_to(_start)>3.2:
			_fail()
			return
		_poses[sk.find_bone(pb.get("bone_name"))] = t
		still = still and pb.linear_velocity.length_squared()<.012 and pb.angular_velocity.length_squared()<.09
	quiet = quiet+dt if still else 0.0
	for entry in _mounts:
		if is_instance_valid(entry[1]):
			var t: Transform3D = sk.global_transform*_poses[entry[0]]*entry[2]
			entry[1].global_transform = entry[1].global_transform.interpolate_with(t,sim.influence)
	if quiet>.32 or elapsed>4:
		if not still and InfectedRagdoll.body(sim,"Hips").linear_velocity.length()>1:
			_fail()
			return
		sim.physical_bones_stop_simulation()
		sim.active = false
		for i in sk.get_bone_count():
			if _poses.has(i):
				sk.set_bone_global_pose(i,_poses[i])
		sim.queue_free()
		queue_free()

func _fail() -> void:
	sim.physical_bones_stop_simulation()
	sim.active = false
	sim.queue_free()
	actor.transform = _fallback
	actor.call("relax")
	queue_free()

func _exit_tree() -> void:
	if _running:
		active -= 1
		_running = false
