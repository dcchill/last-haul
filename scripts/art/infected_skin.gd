class_name InfectedSkin
extends Node
## Drives an imported skinned infected model from the part-rig proxy joints the AI animates.
##
## Models come from the cmodel pipeline (reference sheet -> T-pose concept -> Trellis2 mesh ->
## Blender retopo/bake/auto-rig) with Mixamo-style bone names and a T-pose rest. On death the
## driver is stopped and InfectedRagdoll takes over the skeleton. `bind` creates the
## usual joint Node3Ds (hips, spine, chest, neck, head, shoulder_*, elbow_*, wrist_*, hip_*, knee_*,
## ankle_*) at the bone positions, with the arms folded down to the part-rig's arms-at-sides rest.
## Every frame each driven bone takes its proxy's accumulated rotation on top of that rest, so
## animation code, hitboxes and posed previews work exactly as with the procedural rigs.
## Undriven bones (clavicles, fingers, toes) keep their rest pose and follow their parents.

## Proxy joints: [name, parent proxy, bone that positions it]. "%s" -> l/r, "*" -> Left/Right.
const JOINTS := [
	["hips", "", "Hips"],
	["spine", "hips", "Spine"],
	["chest", "spine", "Spine1"],
	["neck", "chest", "Neck"],
	["head", "neck", "Head"],
	["shoulder_%s", "chest", "*Arm"],
	["elbow_%s", "shoulder_%s", "*ForeArm"],
	["wrist_%s", "elbow_%s", "*Hand"],
	["hip_%s", "hips", "*UpLeg"],
	["knee_%s", "hip_%s", "*Leg"],
	["ankle_%s", "knee_%s", "*Foot"],
]

## Bone drive: [bone, proxy, share of that proxy's local rotation]. The part rig bends the whole
## torso at one spine joint; spreading it over the three spine bones keeps the pelvis (weighted
## partly to Spine, below its pivot) from swinging backwards and gives a natural back curve.
const DRIVE := [
	["Hips", "hips", 1.0],
	["Spine", "spine", 0.34],
	["Spine1", "spine", 0.67],
	["Spine2", "chest", 1.0],
	["Neck", "neck", 1.0],
	["Head", "head", 1.0],
	["*Arm", "shoulder_%s", 1.0],
	["*ForeArm", "elbow_%s", 1.0],
	["*Hand", "wrist_%s", 1.0],
	["*UpLeg", "hip_%s", 1.0],
	["*Leg", "knee_%s", 1.0],
	["*Foot", "ankle_%s", 1.0],
]

const REQUIRED := ["Hips", "Spine", "Spine1", "Spine2", "Neck", "Head", "LeftArm", "LeftForeArm",
	"LeftHand", "LeftUpLeg", "LeftLeg", "LeftFoot", "RightArm", "RightForeArm", "RightHand",
	"RightUpLeg", "RightLeg", "RightFoot"]

var skeleton: Skeleton3D
var _joints: Dictionary = {}         # proxy name -> Node3D
var _order: Array[String] = []       # proxies, parents first
var _parent: Dictionary = {}         # proxy name -> parent proxy name ("" = rig root)
var _drive: Dictionary = {}          # bone index -> [proxy name, share]
var _rest_fix: Dictionary = {}       # bone index -> Basis (skeleton space): arm fold * global rest
var _rest_local: Array[Basis] = []
var _needed: PackedInt32Array = []   # bones whose global basis we track, parents first
var _skel_basis := Basis()           # rig space <- skeleton space (rotation only)
var _skel_inv := Transform3D()       # skeleton space <- rig space
var _hips_bone := -1
var _hips_base := Vector3.ZERO
var _proxy_rot: Dictionary = {}
## Degrees the arms hang out from vertical at rest (hitboxes follow this line).
var arm_splay := 0.0
var _sides := {}                     # "l"/"r" -> "Left"/"Right"

## Builds proxy joints under `rig_root` and registers them in `joints`. Returns false (leaving
## nothing behind but the proxies it made) when the skeleton lacks the expected humanoid bones.
## `arm_splay_deg` < 0 keeps the modelled arm angle (arms-down models); otherwise the arms are
## folded to hang at that angle (T-pose models).
func bind(rig_root: Node3D, model: Node3D, skel: Skeleton3D, joints: Dictionary, arm_splay_deg := -1.0) -> bool:
	skeleton = skel
	for req in REQUIRED:
		if skel.find_bone(req) < 0:
			push_warning("InfectedSkin: %s has no bone %s" % [model.name, req])
			return false
	var to_rig := _relative(skel, rig_root)
	_skel_basis = to_rig.basis.orthonormalized()
	_skel_inv = to_rig.affine_inverse()
	var rest_g: Array[Transform3D] = []
	for b in skel.get_bone_count():
		rest_g.append(skel.get_bone_global_rest(b))
		_rest_local.append(skel.get_bone_rest(b).basis.orthonormalized())
	var rig_pos := func(bone: String) -> Vector3:
		return to_rig * rest_g[skel.find_bone(bone)].origin
	# The part rig's "l" side is -X in rig space.
	var left_is_neg: bool = rig_pos.call("LeftArm").x < 0.0
	var sides := {"l": "Left" if left_is_neg else "Right", "r": "Right" if left_is_neg else "Left"}
	_sides = sides
	# Arm fold: rotates each arm to hang down in the X/Y plane at the rest splay.
	var fold := {}
	for s in sides:
		var pre: String = sides[s]
		var d: Vector3 = (rig_pos.call(pre + "ForeArm") - rig_pos.call(pre + "Arm")).normalized()
		var sp := deg_to_rad(arm_splay_deg) if arm_splay_deg >= 0.0 else atan2(absf(d.x), maxf(-d.y, 0.01))
		arm_splay = rad_to_deg(sp)
		fold[s] = Basis(Quaternion(d, Vector3(signf(d.x) * sin(sp), -cos(sp), 0.0)))
	var rig_points := {}
	for spec in JOINTS:
		var multi: bool = String(spec[0]).contains("%s")
		for s in (["l", "r"] if multi else [""]):
			var jname: String = spec[0] % s if multi else spec[0]
			var pname: String = spec[1] % s if String(spec[1]).contains("%s") else spec[1]
			var bname: String = String(spec[2]).replace("*", sides[s]) if multi else spec[2]
			var p: Vector3 = rig_pos.call(bname)
			if jname.begins_with("elbow") or jname.begins_with("wrist"):
				# Keep the segment length, rotated into the arms-down rest.
				var prev: String = bname.replace("ForeArm", "Arm") if jname.begins_with("elbow") else bname.replace("Hand", "ForeArm")
				p = rig_points[pname] + fold[s] * (p - rig_pos.call(prev))
			rig_points[jname] = p
			var j := Node3D.new()
			j.name = jname
			j.position = p - (rig_points[pname] if pname != "" else Vector3.ZERO)
			(rig_root if pname == "" else _joints[pname]).add_child(j)
			joints[jname] = j
			_joints[jname] = j
			_parent[jname] = pname
			_order.append(jname)
	for spec in DRIVE:
		var multi: bool = String(spec[0]).contains("*")
		for s in (["l", "r"] if multi else [""]):
			var bone := skel.find_bone(String(spec[0]).replace("*", sides[s]) if multi else spec[0])
			var proxy: String = spec[1] % s if multi else spec[1]
			_drive[bone] = [proxy, float(spec[2])]
			var fix := Basis()
			if multi and (proxy.begins_with("shoulder") or proxy.begins_with("elbow") or proxy.begins_with("wrist")):
				fix = _skel_basis.inverse() * fold[s] * _skel_basis
			_rest_fix[bone] = fix * rest_g[bone].basis.orthonormalized()
	_hips_bone = skel.find_bone("Hips")
	_hips_base = _joints.hips.position
	# Bones to evaluate: every driven bone and its ancestors, parents first.
	var need := {}
	for b in _drive:
		var c: int = b
		while c >= 0 and not need.has(c):
			need[c] = true
			c = skel.get_bone_parent(c)
	var depth := func(b: int) -> int:
		var d := 0
		while skel.get_bone_parent(b) >= 0:
			b = skel.get_bone_parent(b)
			d += 1
		return d
	var keys := need.keys()
	keys.sort_custom(func(a, b): return depth.call(a) < depth.call(b))
	_needed = PackedInt32Array(keys)
	update_pose()
	return true

## The ragdoll body bone nearest a proxy joint (where a hitbox hangs), e.g. "shoulder_l" ->
## "LeftArm". Bones without a ragdoll body map to their parent body.
func ragdoll_bone(proxy: String) -> String:
	var side: String = _sides.get(proxy.right(1), "")
	var base := proxy.left(-2) if proxy.ends_with("_l") or proxy.ends_with("_r") else proxy
	match base:
		"head", "neck": return "Head"
		"chest": return "Spine2"
		"spine": return "Spine"
		"shoulder": return side + "Arm"
		"elbow", "wrist": return side + "ForeArm"
		"hip": return side + "UpLeg"
		"knee", "ankle": return side + "Leg"
	return "Hips"

func _process(_dt: float) -> void:
	update_pose()

func update_pose() -> void:
	if not is_instance_valid(skeleton):
		return
	for jn in _order:
		var j: Node3D = _joints[jn]
		var pn: String = _parent[jn]
		_proxy_rot[jn] = j.basis if pn == "" else (_proxy_rot[pn] as Basis) * j.basis
	var glob := {}
	var to_skel := _skel_basis.inverse()
	for b in _needed:
		var parent := skeleton.get_bone_parent(b)
		var pg: Basis = glob[parent] if parent >= 0 else Basis()
		var g: Basis
		if _drive.has(b):
			var proxy: String = _drive[b][0]
			var share: float = _drive[b][1]
			var r: Basis = _proxy_rot[proxy]
			if share < 1.0:
				var pp: String = _parent[proxy]
				var base: Basis = _proxy_rot[pp] if pp != "" else Basis()
				var q := Quaternion.IDENTITY.slerp((_joints[proxy] as Node3D).basis.get_rotation_quaternion(), share)
				r = base * Basis(q)
			g = to_skel * r * _skel_basis * (_rest_fix[b] as Basis)
			skeleton.set_bone_pose_rotation(b, (pg.inverse() * g).get_rotation_quaternion())
		else:
			g = pg * _rest_local[b]
		glob[b] = g
	if _hips_bone >= 0:
		var delta: Vector3 = _skel_inv.basis * (_joints.hips.position - _hips_base)
		var parent := skeleton.get_bone_parent(_hips_bone)
		if parent >= 0:
			delta = (glob[parent] as Basis).inverse() * delta
		skeleton.set_bone_pose_position(_hips_bone, skeleton.get_bone_rest(_hips_bone).origin + delta)

static func _relative(node: Node3D, ancestor: Node) -> Transform3D:
	var t := Transform3D()
	var n: Node = node
	while n != null and n != ancestor:
		if n is Node3D:
			t = (n as Node3D).transform * t
		n = n.get_parent()
	return t
