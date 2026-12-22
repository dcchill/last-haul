extends "res://tools/weapons/raid_review.gd"
## Use the motion entry point so the real player, world, climate and HUD are identical.
## -- ABSOLUTE_OUTPUT rifle_parallax motion [low] [rain]
func motion_review(raid: Raid, folder: String, simulation: bool) -> void:
	if simulation:
		push_error("Requires a rendering device")
		get_tree().quit(1)
		return
	var player := raid.player
	player.intent_override = DPMIntent.new()
	var start := player.global_transform
	var ids := ItemDB.items.keys()
	ids.sort()
	for id in ids:
		if not ItemDB.items[id].has("weapon"):
			continue
		var payload := JSON.stringify(ItemStack.create(id).to_dict())
		var stack := ItemStack.from_dict(JSON.parse_string(payload))
		if not stack or JSON.stringify(stack.to_dict()) != payload:
			push_error("Round trip failed for " + id)
			get_tree().quit(1)
			return
		player.view.set_third_person(false)
		for slot in ["primary", "secondary"]:
			player.loadout.unequip(slot)
		player.loadout.equip(ItemDB.weapon(id).slot, stack)
		player.weapons.equip_initial()
		player.global_transform = start
		player.velocity = Vector3.ZERO
		await get_tree().create_timer(1.25).timeout
		if player.weapons.stack != stack or not player.weapons.model.is_visible_in_tree() or player.dead:
			push_error("Missing first person model for " + id)
			get_tree().quit(1)
			return
		await settle(8)
		save(folder, id + "_day")
		player.view.set_third_person(true)
		await settle(35)
		if get_viewport().get_camera_3d() != player.view.chase or player.weapons.viewmodel.is_visible_in_tree():
			push_error("Failed to switch camera for " + id)
			get_tree().quit(1)
			return
		save(folder, id + "_third")
		var side := Camera3D.new()
		add_child(side)
		side.cull_mask = player.view.chase.cull_mask
		var center := player.global_position + Vector3.UP * 1.3
		side.global_position = center + player.camera.global_basis * Vector3(-1.45, 0.26, -0.9)
		side.look_at(center - player.camera.global_basis.z * 0.34)
		side.fov = 42
		side.make_current()
		await settle(10)
		save(folder, id + "_profile")
		side.free()
	get_tree().quit()
