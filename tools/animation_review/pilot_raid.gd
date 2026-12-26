extends "res://tools/weapons/raid_review.gd"
## Opt-in visual comparison. Let the raid process input, sound, ammo and body.
const ViewTake := preload("res://tools/animation_review/view_take.gd")
var sample: ViewTake
var controller: PlayerWeapons
var view_cost := PackedInt32Array()
var last_controller_pose: Transform3D
var last_phase := -1.0

func _process(_dt: float) -> void:
	if not sample or not is_instance_valid(controller.model) or controller.model != sample.parts[0]:
		return
	if controller.state == "reloading":
		var start := Time.get_ticks_usec()
		last_controller_pose = controller.model.transform
		last_phase = controller.state_t/controller.reload_total()
		sample.sample(last_phase)
		view_cost.append(Time.get_ticks_usec()-start)
	elif controller.state == "holstering" and last_phase>=0:
		# Follow the controller's lowering delta with the occupied hands.
		# The cancelled reload must never reach its next contact.
		var delta := controller.model.transform*last_controller_pose.affine_inverse()
		sample.sample(last_phase)
		controller.model.transform = delta*controller.model.transform
		var arms := controller.arms
		var local := arms.transform.affine_inverse()*delta*arms.transform
		for chain in arms._chains:
			var b: int = chain[0]
			arms.rig.set_bone_global_pose(b,local*arms.rig.get_bone_global_pose(b))

func motion_review(raid: Raid, folder: String, _simulation: bool) -> void:
	get_window().size = Vector2i(1440,810)
	await settle(30)
	var actor := raid.player
	actor.intent_override = DPMIntent.new()
	actor._yaw += .33
	actor._pitch = -.024
	actor.velocity = Vector3.ZERO
	controller = actor.weapons
	if OS.get_environment("LH_REVIEW_GLOVES") == "1":
		actor.loadout.equip("gloves",ItemStack.create("cloth_gloves"))
	actor.loadout.unequip("primary")
	actor.loadout.unequip("secondary")
	var id := OS.get_cmdline_user_args()[1]
	var item := ItemStack.create(id)
	var gun := ItemDB.weapon(id)
	item.ammo_type = ItemDB.ammo_ids_for_caliber(gun.caliber)[0]
	item.rounds = 0
	actor.loadout.equip(gun.slot,item)
	for round_index in int(gun.mag):
		actor.loadout.add_auto(ItemStack.create(item.ammo_type, 1))
	controller.equip_initial()
	await settle(32)
	controller.equip_initial()
	await get_tree().process_frame
	await settle(ceili(60*controller.draw_time())+15)
	if controller.stack != item:
		get_tree().quit(1)
		return
	var path := OS.get_environment("LH_REVIEW_EMPTY")
	if path:
		sample = ViewTake.new()
		if not sample.bind(controller,path):
			get_tree().quit(1)
			return
		process_priority = controller.process_priority + 10
	print("Installed reload ",controller._reload_motion != null)
	var cancel := OS.get_environment("LH_REVIEW_CANCEL").to_float()
	var rounds_at_switch := -1
	var count := 0
	for phase in 2:
		if phase:
			controller.start_reload()
		var duration := 0.0 if gun.reload_style=="shell" else controller.reload_total()
		if gun.reload_style=="shell":
			duration = (gun.reload_start+(gun.mag-1)*gun.reload)*controller._reload_scale+.3+gun.cycle+.2
		for i in (ceili(duration*60)+24 if phase else 12):
			if phase and cancel>0 and rounds_at_switch<0 and controller.state_t>=cancel*duration:
				rounds_at_switch = item.rounds
				print("Switch frame ", count, " rounds ",rounds_at_switch)
				controller.request_slot("")
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg(folder+"/%04d.jpg"%count,.96)
			count += 1
	if sample:
		set_process(false)
	print("RAID frames ",count," rounds ",item.rounds," state ",controller.state," sample_us ",view_cost)
	var ok: bool = item.rounds==gun.mag and controller.state=="idle"
	if cancel>0:
		ok = rounds_at_switch>=0 and controller.stack==null and item.rounds==rounds_at_switch and controller._reload_events.is_empty()
	get_tree().quit(0 if ok and (not sample or not view_cost.is_empty()) else 1)
