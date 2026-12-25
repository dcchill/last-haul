extends RefCounted
## One of these belongs to a built stack, shared by its camera and body.
## The immutable resources are shared across stacks. Edits use local copies.
const Pose := preload("res://scripts/player/hand_pose.gd")
const Weapons := preload("res://scripts/player/weapon_grips.gd")
const Parts := preload("res://scripts/player/attachment_grips.gd")
const Armory := preload("res://scripts/player/armory_hands.gd")
const M4 := preload("res://scripts/player/m4_finger_poses.gd")
const MARKERS := ["GripL", "GripR"]
const SIDES := ["left", "right"]
const FACTORY := {
	"part_ak105_railed": "part_ak_handguard_short",
	"part_slr_bcm": "part_vfg_bcm",
	"part_handguard_m4": "rifle_m4_carbine",
	"part_handguard_m16": "rifle_m16_service",
	"part_ak_handguard_wood": "rifle_ak47",
	"part_galil_handguard_classic": "rifle_galil",
}
const PRIORITY := {"stock": 5, "handguard": 10, "grip": 15, "under": 20}
# These parts keep the receiver's hand contact, including the cutaway SLR grip.
const RECEIVER_POSE := ["part_smg_handguard_factory", "part_vektor_handguard_factory",
	"part_ar_grip_factory", "part_ak_grip_factory", "part_galil_grip_factory", "part_slr_skeleton",
	"part_ak105_grip", "part_aks74u_grip", "part_ak105_handguard"]
# The procedural thumb release and the authored slide pull share finger
# chains but approach the controls from different palm frames. These were
# fitted with fit_contacts.py against the rigid assembly.
const PROCEDURAL_WRISTS := {
	"pistol_p9": [
		[Vector3(-0.0556723, 0.0021, 0.0728613), Quaternion(0.5174093, 0.5283705, -0.5475255, -0.3915712)],
		[Vector3(0.0477558, -0.0065922, 0.1052744), Quaternion(-0.4211157, -0.529612, 0.4801835, 0.5582083)],
	],
}
# Local offsets from the assembled glove contact checks in hand_matrix.
# The rail provider takes precedence over the receiver where it replaces
# the lip under the fingers. Never translate the actual weapon or rail.
const RAIL_CLEARANCE := {
	"part_grip_folding": {
		"smg_hornet": Vector3(0, -0.004, 0),
		"part_smg_handguard_short": Vector3(0.006, -0.004, 0),
		"part_smg_handguard_long": Vector3(0.006, -0.004, 0),
		"smg_vektor_m45": Vector3(0.008, -0.002, 0),
		"part_ak_handguard_short": Vector3(0.008, -0.002, 0),
		"part_ak_handguard_long": Vector3(0.006, -0.002, 0),
		"part_handguard_light": Vector3(0.006, -0.002, 0),
		"rifle_mcx": Vector3(0.006, -0.002, 0),
		"part_galil_handguard_modern": Vector3(0.008, -0.011, 0),
		"part_galil_handguard_long": Vector3(0.008, -0.008, 0),
		"lmg_m249_field": Vector3(0.004, -0.002, 0),
		"lmg_m249_para": Vector3(0.004, -0.002, 0),
	},
	"part_hand_stop": {
		"part_galil_handguard_modern": Vector3(0.004, -0.002, 0),
		"part_galil_handguard_long": Vector3(0.002, 0, 0),
		"lmg_m249_field": Vector3(0.004, -0.002, 0),
		"lmg_m249_para": Vector3(0.004, -0.002, 0),
	},
	"part_grip_vertical": {"part_ak_handguard_short": Vector3(0, -0.004, 0)},
	"part_vfg_minimal": {"part_ak_handguard_short": Vector3(0, -0.004, 0)},
	"part_vfg_freeman": {"part_ak_handguard_short": Vector3(0, -0.002, 0), "part_ak_handguard_long": Vector3(0, -0.002, 0)},
	"part_vfg_heretic": {"rifle_meridian": Vector3(0, -0.004, 0), "part_ak_handguard_short": Vector3(0, -0.004, 0), "part_ak_handguard_long": Vector3(0, -0.004, 0)},
	"part_vfg_ridged": {"rifle_meridian": Vector3(0, -0.004, 0), "part_ak_handguard_short": Vector3(0, -0.004, 0), "part_ak_handguard_long": Vector3(0, -0.004, 0)},
	"part_bipod": {
		"part_vektor_handguard_compact": Vector3(0.002, 0, 0),
		"part_vektor_handguard_long": Vector3(0.004, -0.014, 0),
		"part_handguard_ris": Vector3(0, 0, -0.008),
		"part_handguard_light": Vector3(0.004, -0.001, -0.012),
		"rifle_mcx": Vector3(0.006, -0.001, -0.012),
	},
	"part_ak_zenit_rk3a": {"part_ak_zenit_liderhg": Vector3(0.002, 0, 0)},
	"part_galil_grip_ergo": {"part_galil_handguard_modern": Vector3(-0.002, -0.006, 0)},
}
# The stock is the fore-end on this family. Relative corrections retain
# the existing fit behind the long tip of the hunting stock.
const FORE_END := {
	"part_bolt_stock_wood": Vector3.ZERO,
	"part_bolt_stock_polymer": Vector3(0, -0.006, 0.012),
	"part_bolt_chassis_precision": Vector3(0, -0.010, -0.018),
	"part_bolt_chassis_skeleton": Vector3(0, -0.016, 0),
}
static var _library := {}
var weapon_id: String
var anchors: Array[Transform3D] = []
var poses: Array[Pose] = []
var default_wrists: Array[Transform3D] = []
var sources := ["", ""]
var priorities := [0, 0]
var diagnostics := PackedStringArray()
var receiver := Vector3.ZERO
var forward_frame := Basis.IDENTITY
var long_gun := true
var moving := {}

static func pose_id(id: String) -> String:
	return id if Weapons.POSES.has(id) else ItemDB.weapon(id).get("pose", id)

static func has_weapon(id: String) -> bool:
	return id == "rifle_m4_carbine" or Weapons.POSES.has(pose_id(id))

static func has_part(id: String) -> bool:
	return Parts.POSES.has(id) or Armory.POSES.has(id + "/left") or FACTORY.has(id) or FORE_END.has(id) or id == "part_bipod" or id in RECEIVER_POSE

## A shared action clock does not imply a shared magazine shape or socket.
static func load_pose(item: ItemStack, contact: String) -> Pose:
	var provider: String = item.parts.magazine.id if item.parts.has("magazine") else ""
	if not Armory.POSES.has(provider + "/mag"):
		provider = pose_id(item.id)
	var key := provider + "/" + contact
	if _library.has(key):
		return _library[key]
	var row: Array = Armory.POSES.get(key, Weapons.POSES.get(provider, {}).get(contact, []))
	return _cache_pose(key, provider, row, 0)

static func library_pose(id: String, side: int, from_clip := false) -> Pose:
	var key := "%s/%d" % [id, side]
	if from_clip and PROCEDURAL_WRISTS.has(id):
		key += "/clip"
	if _library.has(key):
		return _library[key]
	var row: Array
	var profile: String = FACTORY.get(id, pose_id(id))
	# Geometry-specific contact can differ even when the action animation
	# intentionally follows another weapon. Keep the original action alias.
	var fit := id + "/" + str(SIDES[side])
	if Armory.POSES.has(fit):
		profile = id
		row = Armory.POSES[fit]
	elif profile == "rifle_m4_carbine":
		row = Pose.m4_row(side, M4.POSES.support if side == 0 else M4.POSES.right)
	elif Weapons.POSES.has(profile):
		row = Weapons.POSES[profile].get(SIDES[side], [])
		if not from_clip and PROCEDURAL_WRISTS.has(profile) and row.size() == 17:
			row = PROCEDURAL_WRISTS[profile][side] + row.slice(2)
	elif Parts.POSES.has(profile):
		row = Parts.POSES[profile]
	return _cache_pose(key, profile, row, side)

static func _cache_pose(key: String, profile: String, row: Array, side: int) -> Pose:
	if row.size() != 17 or not row[0] is Vector3 or not row[0].is_finite():
		return null
	for i in range(1, 17):
		if not row[i] is Quaternion or not row[i].is_finite() or absf(row[i].length_squared() - 1.0) > 0.002:
			return null
	var pose := Pose.new()
	pose.resource_name = profile
	pose.configure(row, side)
	_library[key] = pose
	return pose

func _marker(model: Node3D, key: String, fallback: Vector3) -> Transform3D:
	# Legacy scene markers can be replaced while attaching furniture.
	# Preserve the original receiver frame as the lowest-priority choice.
	var sockets: Dictionary = model.get_meta("grip_defaults",{})
	if sockets.has(key):
		var original: Transform3D = sockets[key]
		if original.is_finite() and original.basis.determinant() > 0.0001:
			return original.orthonormalized()
	var node := model.get_node_or_null(key) as Node3D
	if node and node.transform.is_finite() and node.basis.determinant() > 0.0001:
		return node.transform.orthonormalized()
	if key in MARKERS:
		diagnostics.append(("Invalid " if node else "Missing ") + key)
	return Transform3D(Basis.IDENTITY, fallback)

func _custom(data: Dictionary, side: int, id: String) -> Dictionary:
	var profile = data.get("grip_profile", {})
	if profile is Dictionary and profile.get(SIDES[side], {}) is Dictionary:
		return profile.get(SIDES[side], {})
	diagnostics.append("Invalid profile " + id)
	return {}

static func _triple(values) -> bool:
	if not values is Array or values.size() != 3:
		return false
	for value in values:
		if not (value is float or value is int) or not is_finite(value):
			return false
	return true

## A saved pose is relative to the selected socket. An explicit frame is
## relative to the weapon root or part pivot, even on flattened assemblies.
func _apply(side: int, id: String, anchor: Transform3D, pose: Pose, custom: Dictionary,
		frame: Transform3D, rank: int) -> void:
	if custom.has("pose"):
		var path := str(custom.pose)
		pose = load(path) as Pose if path.begins_with("res://") and ResourceLoader.exists(path) else null
		if not pose or not pose.valid():
			diagnostics.append("Invalid pose " + path)
			return
	if custom.has("position") or custom.has("degrees"):
		var offset = custom.get("position", [0,0,0])
		var angles = custom.get("degrees", [0,0,0])
		if not _triple(offset) or not _triple(angles):
			diagnostics.append("Invalid frame " + id)
			return
		anchor = frame * Transform3D(Basis.from_euler(Vector3(angles[0],angles[1],angles[2]) * PI/180.0),
			Vector3(offset[0],offset[1],offset[2]))
	if not anchor.is_finite() or anchor.basis.determinant() < 0.0001:
		diagnostics.append("Invalid mount " + id)
		return
	anchors[side] = anchor.orthonormalized()
	if pose:
		poses[side] = pose
	sources[side] = id
	priorities[side] = rank

func _init(item: ItemStack, model: Node3D, from_clip := false) -> void:
	weapon_id = item.id
	var right := _marker(model, "GripR", Vector3(0,-0.07,0.04))
	receiver = right.origin
	var muzzle := _marker(model, "Muzzle", receiver + Vector3.FORWARD).origin
	var ahead := muzzle - receiver
	if ahead.length_squared() < 0.0001:
		ahead = Vector3.FORWARD
	var axis := Vector3.ZERO
	axis[ahead.abs().max_axis_index()] = signf(ahead[ahead.abs().max_axis_index()])
	forward_frame = Basis.looking_at(axis, Vector3.UP if absf(axis.y) < 0.9 else Vector3.BACK).inverse()
	var left := _marker(model, "GripL", receiver + axis * minf(0.29, ahead.length() * 0.55))
	long_gun = left.origin.distance_to(receiver) > 0.12
	anchors.assign([left, right])
	for side in 2:
		var pose := library_pose(weapon_id, side, from_clip)
		var custom := _custom(item.def().get("weapon", {}), side, weapon_id)
		if not pose and not custom.has("pose"):
			diagnostics.append("Missing pose %s %s" % [weapon_id, SIDES[side]])
		poses.append(pose if pose else library_pose("rifle_mcx" if long_gun else "pistol_p9", side))
		default_wrists.append(wrist(side))
		sources[side] = weapon_id
		if not custom.is_empty():
			_apply(side,weapon_id,anchors[side],pose,custom,Transform3D.IDENTITY,0)
	var mounts: Dictionary = model.get_meta("grip_mounts", {})
	for slot in WeaponParts.ORDER:
		if not item.parts.has(slot) or not mounts.has(slot):
			continue
		var part: ItemStack = item.parts[slot]
		var mount: Dictionary = mounts[slot]
		for side in 2:
			var custom := _custom(WeaponParts.part_of(part), side, part.id)
			var marker: String = MARKERS[side]
			var builtin: bool = slot == ("grip" if side == 1 else "handguard") or (side == 0 and (slot == "under" or FORE_END.has(part.id)))
			if not builtin and not mount.has(marker) and custom.is_empty():
				continue
			var priority = custom.get("priority", PRIORITY.get(slot, 1))
			if not (priority is int or priority is float) or not is_finite(priority):
				diagnostics.append("Invalid priority " + part.id)
				continue
			var rank := int(priority)
			# Ties keep the first slot in WeaponParts.ORDER, independent of save order.
			if rank <= priorities[side]:
				continue
			var frame: Transform3D = mount.frame
			var anchor: Transform3D = mount.get(marker, anchors[side])
			var override := library_pose(part.id, side) if builtin else null
			# The 105 seats the RK3A at its factory grip, forward of the AK-47 pose.
			if builtin and (part.id in RECEIVER_POSE or (weapon_id == "rifle_ak105" and part.id == "part_ak_zenit_rk3a")):
				override = poses[side]
			elif FORE_END.has(part.id) and side == 0:
				anchor.origin += FORE_END[part.id]
			elif part.id == "part_bipod" and side == 0:
				# Bear on the rail behind the folded mount, never on its legs.
				anchor.origin.z = maxf(anchor.origin.z, frame.origin.z + 0.093 - maxf(0, poses[side].wrist.origin.z - 0.06))
			elif part.id == "part_ak_zenit_rl1" and side == 0:
				anchor = frame
			elif not override and not mount.has(marker) and custom.is_empty():
				diagnostics.append("Using host grip for " + part.id)
				continue
			if builtin and RAIL_CLEARANCE.has(part.id):
				var offsets: Dictionary = RAIL_CLEARANCE[part.id]
				var provider: String = item.parts.handguard.id if item.parts.has("handguard") else ""
				if provider == "part_ak105_railed":
					provider = FACTORY[provider]
				anchor = anchor.translated_local(offsets.get(provider,offsets.get(weapon_id,Vector3.ZERO)))
			_apply(side,part.id,anchor,override,custom,frame,rank)
	for key in ["Mag", "Action", "Trigger", "ReloadSpare"]:
		var node := model.get_node_or_null(key) as Node3D
		if node:
			moving[key] = node

func wrist(side: int) -> Transform3D:
	return anchors[side] * poses[side].wrist
