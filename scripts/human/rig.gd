extends RefCounted
## Canonical channels use survivor names. Missing toes, digits and eyes are optional.
const CORE := ["Hips","Spine","Spine2","Neck","Head"]
const ARM := ["Shoulder","Arm","ForeArm","Hand"]
const LEG := ["UpLeg","Leg","Foot"]
const FIELD := {"Spine2":"Chest","Arm":"UpperArm","ForeArm":"LowerArm","UpLeg":"UpperLeg","Leg":"LowerLeg","ToeBase":"Toe"}
const SOCKETS := {"helmet":"Head","pack":"Spine2","carrier":"Spine2","belt":"Hips","GripR":"RightHand","GripL":"LeftHand"}
var bones := {}
var rest := {}
var index := {}
var chains := {}
var lengths := {}
var profile := ""

func bind(s: Skeleton3D, frame: Transform3D) -> bool:
	bones = {}
	rest = {}
	index = {}
	chains = {}
	lengths = {}
	profile = ""
	if not is_instance_valid(s) or not frame.is_finite() or frame.basis.determinant() <= 0:
		return false
	var scale := frame.basis.get_scale()
	if not scale.is_equal_approx(Vector3.ONE*scale.x):
		return false
	profile = "field" if s.find_bone("Foot.L") >= 0 else "survivor"
	for i in s.get_bone_count():
		var key := String(s.get_bone_name(i))
		index[key] = i
		rest[key] = frame*s.get_bone_global_rest(i)
		if not rest[key].is_finite():
			return false
	for key in CORE:
		bones[key] = FIELD.get(key,key) if profile=="field" else key
	chains.spine = CORE
	for side: String in ["Left","Right"]:
		var suffix := "."+side.left(1)
		for joint: String in ARM+LEG+["ToeBase","Eye"]:
			var key := side+joint
			var mapped: String = FIELD.get(joint,joint)+suffix if profile=="field" else key
			if index.has(mapped):
				bones[key] = mapped
		chains[side+"Arm"] = ["Spine2",side+"Shoulder",side+"Arm",side+"ForeArm",side+"Hand"]
		chains[side+"Leg"] = ["Hips",side+"UpLeg",side+"Leg",side+"Foot"]
	for chain: Array in chains.values():
		var parent := -1
		for key: String in chain:
			if not bones.has(key) or not index.has(bones[key]):
				return false
			var child: int = index[bones[key]]
			var ancestor := s.get_bone_parent(child)
			while ancestor>=0 and ancestor!=parent:
				ancestor = s.get_bone_parent(ancestor)
			if ancestor!=parent:
				return false
			parent = child
	for side: String in ["Left","Right"]:
		for limb: Array in [["Arm","ForeArm","Hand"],LEG]:
			var a := point(side+limb[0])
			var b := point(side+limb[1])
			var c := point(side+limb[2])
			var pair := Vector2(a.distance_to(b),b.distance_to(c))
			if minf(pair.x,pair.y)<.12 or maxf(pair.x,pair.y)>.75:
				return false
			lengths[side+limb[0]] = pair
	return point("Head").y > 1.15 and point("Head").y < 2.3 and point("LeftFoot").x < point("RightFoot").x

func point(channel: String) -> Vector3:
	return rest[bones[channel]].origin
