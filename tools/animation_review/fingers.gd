extends RefCounted
## Shared observability for the first-person hand rig. Positions in object space.
static func record(hands, object: Node3D) -> Dictionary:
	var rig: Skeleton3D = hands.rig
	var frame := object.global_transform.affine_inverse() * rig.global_transform
	var result := {}
	for key in hands._finger_keys:
		var i: int = key[0]
		var pose := frame * rig.get_bone_global_pose(i)
		var q := rig.get_bone_pose_rotation(i)
		var p := pose.origin
		var axis := pose.basis.y.normalized()
		result[rig.get_bone_name(i)] = [p.x,p.y,p.z,axis.x,axis.y,axis.z,q.x,q.y,q.z,q.w]
	return result

static func calibration(hands) -> Dictionary:
	var result := {}
	for key in hands._finger_keys:
		var a: Quaternion = key[1]
		var b: Quaternion = key[2]
		result[hands.rig.get_bone_name(key[0])] = [[a.x,a.y,a.z,a.w],[b.x,b.y,b.z,b.w]]
	return result

static func quat(basis: Basis) -> Array:
	var q := basis.orthonormalized().get_rotation_quaternion()
	return [q.x,q.y,q.z,q.w]

static func snapshot(hands, target: Node3D, mesh: MeshInstance3D, side: int) -> Dictionary:
	var rig: Skeleton3D = hands.rig
	var frame := target.global_transform.affine_inverse() * rig.global_transform
	var wrist: Transform3D = frame * rig.get_bone_global_pose(hands._chains[side][4])
	var axes := {}
	for key in hands._finger_keys:
		var i: int = key[0]
		axes[rig.get_bone_name(i)] = quat((frame * rig.get_bone_global_pose(i)).basis)
	var vertices := []
	var tr := target.global_transform.affine_inverse() * mesh.global_transform
	for surface in mesh.mesh.get_surface_count():
		for v in mesh.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
			var point: Vector3 = tr*v
			vertices.append([point.x,point.y,point.z])
	return {"vertices":vertices,"side":"L" if side==0 else "R","joints":record(hands,target),
		"axes":axes,"wrist":quat(wrist.basis),"pivot":[wrist.origin.x,wrist.origin.y,wrist.origin.z]}
