extends Node3D
## Export the local contact clouds before the weapon builder merges the meshes.
const Fingers := preload("res://tools/animation_review/fingers.gd")
const Contacts := preload("res://tools/animation_review/contacts.gd")

func _ready() -> void:
	var out := OS.get_cmdline_user_args()[0]
	var arms := PlayerWeapons.ViewHands.new()
	add_child(arms)
	_export_chains(out, arms)
	var gun := WeaponModels.build_stack(ItemStack.create("rifle_m4_carbine"))
	add_child(gun)
	gun.position = PlayerWeapons.HIP_POS
	var left: Vector3 = gun.get_node("GripL").position
	var right: Vector3 = gun.get_node("GripR").position
	arms.hold(gun.transform, left, right, true)
	var data := {"rig": Fingers.calibration(arms), "parts": {}}
	for i in 2:
		var palm := arms._frame(arms.RIGHT_PALM, arms.RIGHT_ACROSS)
		if i == 0:
			palm = arms._frame(Vector3(0.6,0.18,-0.8), Vector3(-0.8,0.1,-0.6))
		var snap := Fingers.snapshot(arms, gun, gun.find_children("*", "MeshInstance3D", true, false)[0], i)
		snap.erase("vertices")
		snap.palm = Fingers.quat(palm)
		snap.pivot_offset = Contacts.xyz(Vector3(snap.pivot[0],snap.pivot[1],snap.pivot[2]) - (left if i == 0 else right))
		data["L" if i == 0 else "R"] = snap
		print("palm to hand ", i, " ", Fingers.quat(palm.inverse() * Basis(Quaternion(snap.wrist[0], snap.wrist[1], snap.wrist[2], snap.wrist[3]))))
	for id in ItemDB.items:
		var p: Dictionary = ItemDB.items[id].get("part", {})
		if p.get("slot", "") not in ["under", "handguard", "grip"] or id == "part_bipod":
			continue
		var folder := String(p.get("set", p.platform))
		var meta := WeaponModels._module(folder, p.model)
		var part := WeaponModels.build_part(folder, p.model)
		var offset := WeaponModels._side_to_weapon(meta.origin)
		var marker := WeaponModels._side_to_weapon(meta.markers.get("GripL", [0,0,0]))
		var vertices := []
		for mesh: MeshInstance3D in part.get_children():
			for s in mesh.mesh.get_surface_count():
				for v in mesh.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
					vertices.append(Contacts.xyz(mesh.transform * v + offset - marker))
		data.parts[id] = {"slot":p.slot, "points":vertices}
		part.free()
	var file := FileAccess.open(out.path_join("contacts.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	print("Contact clouds ", data.parts.size())
	get_tree().quit()

## Express both chains in the same palm axes. The first row of each
## digit starts at the knuckle. Following rotations are parent-local.
func _export_chains(out: String, arms) -> void:
	var skin := SurvivorModel.create(null)
	var body := skin.skeleton
	var view: Skeleton3D = arms.rig
	var anim := PlayerAnimator.new()
	var file := FileAccess.open(out.path_join("grip_chains.gd"), FileAccess.WRITE)
	file.store_line("extends RefCounted\n## Rest chains measured by grip_contacts.tscn, in metres.\nconst SIDES := [")
	for side in 2:
		file.store_line("\t[")
		var label: String = skin._sides["l" if side == 0 else "r"] + "Hand"
		var suffix := ".L" if side == 0 else ".R"
		var knuckles := anim.knuckles(side)
		var palm := PlayerBody._frame(knuckles[0],knuckles[1])
		var v_hand := view.get_bone_global_rest(arms._chains[side][4])
		var v_space := Transform3D(arms._chains[side][5].inverse(),v_hand.origin).affine_inverse()
		var b_space := Transform3D(palm,skin._rest_pos(label)).affine_inverse() * skin._to_body
		for d in 5:
			var v_base: String = "DEF-" + preload("res://scripts/player/hand_pose.gd").DIGITS[d] + ".0"
			var b_base: String = label + SurvivorModel.FLEX.keys()[d]
			var v := view.find_bone(v_base + "1" + suffix)
			var b := body.find_bone(b_base + "1")
			var start := v_space * view.get_bone_global_rest(view.get_bone_parent(v))
			var first := b_space * body.get_bone_global_rest(b)
			file.store_line("\t\t[%s, %s, %s," % [var_to_str((v_space * view.get_bone_global_rest(v)).origin),
				var_to_str(start.basis.orthonormalized().get_rotation_quaternion()),var_to_str(first.origin)])
			for j in 3:
				var length: float = [0.019,0.017,0.018,0.017,0.014][d]
				var va := Vector3.UP * length
				var ba := Vector3.UP * length
				if j < 2:
					v = view.find_bone(v_base + str(j+2) + suffix)
					va = view.get_bone_rest(v).origin
				b = body.find_bone(b_base + str(j+1))
				var turn := first.basis if j == 0 else body.get_bone_rest(b).basis
				if j < 2:
					ba = body.get_bone_rest(body.find_bone(b_base + str(j+2))).origin
				file.store_line("\t\t\t%s, %s, %s," % [var_to_str(va),var_to_str(turn.orthonormalized().get_rotation_quaternion()),var_to_str(ba)])
			file.store_line("\t\t],")
		file.store_line("\t],")
	file.store_line("]")
	skin.free()
	anim.free()
