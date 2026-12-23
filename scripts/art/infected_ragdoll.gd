class_name InfectedRagdoll
extends RefCounted
## Physics ragdoll for the skinned infected models (PhysicalBoneSimulator3D + PhysicalBone3D).
##
## Twelve bodies cover the pelvis, abdomen, chest, head, upper/lower arms and upper/lower legs.
## Bones without a body (neck, hands, feet, fingers) ride on their parents. Each body's shape is
## fitted to the vertices skinned to it in the model's rest pose. The fit is cached per kind. Mass
## comes from the shape volume at roughly water density, so the brute is far heavier than the
## stalker. Corpses collide only with the world (layer 8, "ragdoll"), so they never block the
## player, live infected or bullets.

const LAYER := 1 << 7
const DENSITY := 950.0

## [bone, end bone, axis, joint, limit A, limit B, skinned bones]
##   "*" -> Left/Right. axis: "bone" = toward the end bone, "lateral" = across the body,
##   "up" = skeleton up. joint "cone": A = swing span, B = twist span (deg); "hinge": A = upper,
##   B = lower limit (deg). A "^" prefix on a skinned bone matches every bone starting with it.
const BODIES := [
	["Hips", "", "lateral", "none", 0.0, 0.0, ["Hips"]],
	["Spine", "Spine2", "bone", "cone", 20.0, 12.0, ["Spine", "Spine1"]],
	["Spine2", "", "lateral", "cone", 22.0, 15.0, ["Spine2", "*Shoulder"]],
	["Head", "", "up", "cone", 40.0, 35.0, ["Head", "Neck"]],
	["*Arm", "*ForeArm", "bone", "cone", 75.0, 30.0, ["*Arm"]],
	["*ForeArm", "*Hand", "bone", "hinge", 140.0, 0.0, ["*ForeArm", "^*Hand"]],
	["*UpLeg", "*Leg", "bone", "cone", 55.0, 15.0, ["*UpLeg"]],
	["*Leg", "*Foot", "bone", "hinge", 0.0, -140.0, ["*Leg", "*Foot", "*ToeBase"]],
]

static var _profiles := {}

## Builds the (not yet simulating) ragdoll under `skel`. `lateral` is the creature's right-left
## axis in world space (the knee/elbow hinge axis). Returns null if the skeleton doesn't fit.
static func build(skel: Skeleton3D, kind: String, lateral: Vector3) -> PhysicalBoneSimulator3D:
	return assemble(skel,_profile(skel,kind),lateral)

static func assemble(skel: Skeleton3D, prof: Array, lateral: Vector3) -> PhysicalBoneSimulator3D:
	if prof.is_empty():
		return null
	var sim := PhysicalBoneSimulator3D.new()
	sim.name = "Ragdoll"
	skel.add_child(sim)
	var lat_skel := (skel.global_basis.inverse() * lateral).normalized()
	for b: Dictionary in prof:
		var pb := PhysicalBone3D.new()
		pb.name = "RB_" + String(b.bone)
		pb.set("bone_name", b.bone)
		var off: Transform3D = b.offset
		pb.body_offset = off
		pb.collision_layer = LAYER
		pb.collision_mask = 1
		pb.mass = b.mass
		pb.friction = 0.9
		pb.bounce = 0.0
		pb.linear_damp = 0.25
		pb.angular_damp = 2.5
		var cs := CollisionShape3D.new()
		cs.shape = b.shape
		pb.add_child(cs)
		# Joint at the bone origin. Cone joints twist about their X axis, which runs along the
		# body (the body's Y); hinges turn about their Z axis, which is the lateral axis.
		var jpos := off.affine_inverse() * Vector3.ZERO
		match String(b.joint):
			"cone":
				pb.joint_type = PhysicalBone3D.JOINT_TYPE_CONE
				pb.joint_offset = Transform3D(Basis(Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(1, 0, 0)), jpos)
				pb.set("joint_constraints/swing_span", b.a)
				pb.set("joint_constraints/twist_span", b.b)
			"hinge":
				pb.joint_type = PhysicalBone3D.JOINT_TYPE_HINGE
				var body_basis: Basis = skel.get_bone_global_pose(skel.find_bone(b.bone)).basis.orthonormalized() * off.basis
				var z := (body_basis.inverse() * lat_skel).normalized()
				var x := (Vector3.UP - z * z.dot(Vector3.UP)).normalized()
				pb.joint_offset = Transform3D(Basis(x, z.cross(x), z), jpos)
				pb.set("joint_constraints/angular_limit_enabled", true)
				pb.set("joint_constraints/angular_limit_upper", b.a)
				pb.set("joint_constraints/angular_limit_lower", b.b)
			_:
				pb.joint_type = PhysicalBone3D.JOINT_TYPE_NONE
		sim.add_child(pb)
	return sim

## Starts simulating from the current pose: every body inherits `velocity` (momentum), the upper
## body is knocked along the shot (`push`, m/s) so it topples that way while the feet stay put, and
## the body of `hit_bone` takes `impulse` at the world point `point`.
static func start(sim: PhysicalBoneSimulator3D, velocity: Vector3, push: Vector3, hit_bone: String, impulse: Vector3, point: Vector3) -> void:
	sim.physical_bones_start_simulation()
	for pb: PhysicalBone3D in sim.get_children():
		var bone := String(pb.get("bone_name"))
		var upper := bone.begins_with("Spine") or bone == "Head" or bone.ends_with("Arm")
		pb.linear_velocity = velocity + (push if upper else push * 0.15)
		if bone == hit_bone:
			var at := point - pb.global_position
			pb.apply_impulse(impulse, at if at.length() < 1.0 else Vector3.ZERO)

static func body(sim: PhysicalBoneSimulator3D, bone: String) -> PhysicalBone3D:
	return sim.get_node_or_null("RB_" + bone) as PhysicalBone3D

## Fits every body to the skinned vertices (rest pose, skeleton space), once per kind.
static func _profile(skel: Skeleton3D, kind: String) -> Array:
	if _profiles.has(kind):
		return _profiles[kind]
	var verts := PackedVector3Array()
	var owner := PackedStringArray()
	# glTF imports put the skinned meshes under the skeleton, in its rest space.
	for mi: MeshInstance3D in skel.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or mi.skin == null:
			continue
		var to_skel := InfectedSkin._relative(mi, skel)
		for s in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(s)
			var pv: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var bones = arr[Mesh.ARRAY_BONES]
			var weights = arr[Mesh.ARRAY_WEIGHTS]
			if bones == null or weights == null or pv.is_empty():
				continue
			var per := int(bones.size() / pv.size())
			for i in pv.size():
				var best := 0
				for k in range(1, per):
					if weights[i * per + k] > weights[i * per + best]:
						best = k
				if weights[i * per + best] < 0.5:
					continue
				verts.append(to_skel * pv[i])
				owner.append(mi.skin.get_bind_name(bones[i * per + best]))
	var out := []
	for spec in BODIES:
		for side in (["Left", "Right"] if String(spec[0]).contains("*") else [""]):
			var b := _fit(skel, spec, side, verts, owner)
			if b.is_empty():
				return []
			out.append(b)
	_profiles[kind] = out
	return out

static func _fit(skel: Skeleton3D, spec: Array, side: String, verts: PackedVector3Array, owner: PackedStringArray) -> Dictionary:
	var bone := String(spec[0]).replace("*", side)
	var bi := skel.find_bone(bone)
	if bi < 0:
		return {}
	var rest := skel.get_bone_global_rest(bi)
	rest.basis = rest.basis.orthonormalized()
	var a := rest.origin
	var group := []
	for g in spec[6]:
		# The chest is one body that takes both shoulders.
		if side == "" and String(g).begins_with("*"):
			group.append_array([String(g).replace("*", "Left"), String(g).replace("*", "Right")])
		else:
			group.append(String(g).replace("*", side))
	var pts := PackedVector3Array()
	for i in verts.size():
		var o := owner[i]
		for g: String in group:
			if o == g or (g.begins_with("^") and o.begins_with(g.substr(1))):
				pts.append(verts[i])
				break
	if pts.size() < 8:
		return {}
	var axis: String = spec[2]
	var d := Vector3.UP
	var length := 0.0
	if axis == "bone":
		var ei := skel.find_bone(String(spec[1]).replace("*", side))
		if ei < 0:
			return {}
		var e := skel.get_bone_global_rest(ei).origin
		length = a.distance_to(e)
		d = (e - a) / maxf(length, 0.001)
	elif axis == "lateral":
		d = Vector3.RIGHT
		var c := Vector3.ZERO
		for p in pts:
			c += p
		a = c / pts.size()
	var ts := PackedFloat32Array()
	for p in pts:
		ts.append((p - a).dot(d))
	ts.sort()
	var t_lo := ts[int(ts.size() * 0.05)]
	var t_hi := ts[int(ts.size() * 0.95)]
	if axis == "bone":
		# Start at the joint; run at least to the next one (further for a hand or foot).
		t_lo = 0.0
		t_hi = clampf(t_hi, length, length * 1.45)
	elif axis == "up":
		t_lo = maxf(t_lo, -0.02)
	var rs := PackedFloat32Array()
	for p in pts:
		var t := (p - a).dot(d)
		if t >= t_lo and t <= t_hi:
			rs.append(((p - a) - d * t).length())
	if rs.size() < 4:
		return {}
	rs.sort()
	var r := rs[int(rs.size() * 0.55)]
	var h := maxf(t_hi - t_lo, r * 2.0 + 0.01)
	var center := a + d * (t_lo + t_hi) * 0.5
	var shape: Shape3D
	var volume: float
	if axis == "up":
		var sph := SphereShape3D.new()
		sph.radius = maxf(r, h * 0.42)
		shape = sph
		volume = 4.18879 * pow(sph.radius, 3)
	else:
		# Thin shapes tunnel through the floor; keep a sensible minimum radius.
		r = maxf(r * 0.9, 0.035)
		var cap := CapsuleShape3D.new()
		cap.radius = r
		cap.height = maxf(h, r * 2.0 + 0.01)
		shape = cap
		volume = PI * r * r * (cap.height - 2.0 * r) + 4.18879 * pow(r, 3)
	# Body frame (relative to the bone): Y along the fitted axis.
	var inv := rest.affine_inverse()
	var y := (inv.basis * d).normalized()
	var ref := Vector3.FORWARD if absf(y.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT
	var x := ref.cross(y).normalized()
	var off := Transform3D(Basis(x, y, x.cross(y)), inv * center)
	return {"bone": bone, "offset": off, "shape": shape, "joint": spec[3], "a": spec[4], "b": spec[5],
		"mass": clampf(volume * DENSITY, 1.0, 120.0)}
