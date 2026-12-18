extends "res://tools/loot/review.gd"
## Graphical run, e.g. --resolution 1920x1080 --disable-vsync res://tools/loot/jcc_review.tscn
## Append -- assault light (etc.) to repeat individual outfits without replacing the timings.

const KITS := {
	"patrol": ["helmet_jcc_h7e", "armor_jcc_pc3", "bag_jcc_bp2"],
	"recon": ["helmet_jcc_h7", "rig_jcc_cr1", "bag_jcc_bp1"],
	"assault": ["helmet_jcc_h9", "armor_jcc_pc4", "rig_jcc_cr3", "bag_jcc_bp4"],
	"light": ["armor_jcc_pc2", "bag_jcc_bp3"],
	"hydration": ["jcc_g2", "jcc_h2"],
	"respirator": ["jcc_r4", "rig_jcc_cr2"],
}
const FIELD := {
	"patrol": ["helmet_ballistic","armor_plate","bag_hiker"],
	"recon": ["helmet_steel","rig_chest","bag_sling"],
	"assault": ["helmet_redline","armor_redline_heavy","rig_redline_heavy","bag_redline"],
	"recovery": ["armor_redline_field","rig_redline_field"],
	"scout": ["rig_redline_recon","bag_militia"],
	"road": ["armor_leather","rig_outlaw","bag_scavenger"],
	"trade": ["rig_trader","bag_trader"],
	"forest": ["rig_hunter","bag_survivalist"],
	"militia": ["helmet_haha","armor_soft","rig_militia","bag_frame"],
	"light": ["rig_survivalist"],
	"salvage": ["helmet_overseer","rig_scavenger","bag_collector"],
	"vest": ["armor_leather"],
	"soft": ["armor_soft"],
	"haul": ["bag_frame"],
	"sling": ["bag_sling"],
	"mixed": ["helmet_steel","armor_jcc_pc2","rig_hunter","bag_sling"],
	"support": ["armor_redline_field","rig_jcc_cr3","bag_jcc_bp1"],
}
var field := OS.get_cmdline_user_args().has("field")
var player: Player
var lamp := OmniLight3D.new()

func _ready() -> void:
	Profile.save_path = "user://jcc_review_%d.json" % OS.get_process_id()
	Profile.new_profile()
	for slot in ["primary", "secondary", "backpack", "rig"]:
		Profile.loadout.unequip(slot)
	folder = "res://Documentation/Loot/jcc/"
	if field:
		folder = "res://Documentation/Loot/field/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	var args := OS.get_cmdline_user_args()
	args.erase("field")
	var kits := FIELD if field else KITS
	rid = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	var hub := preload("res://scripts/world/bunker_hub.gd").new()
	add_child(hub)
	player = hub.player
	player.input_enabled = false
	hub.hint.get_parent().hide()
	for target in hub.targets.values():
		target.hide()
	await get_tree().create_timer(1.0).timeout
	player.view.set_third_person(true)
	# Add one cool fill for the fitted views only. Keep the existing warm bunker practicals.
	lamp.light_color = Color("dce9ff")
	lamp.light_energy = 1.9
	lamp.omni_range = 3.8
	lamp.shadow_enabled = true
	add_child(lamp)
	await _front()
	if args.is_empty():
		report["viewport"] = str(get_viewport().get_texture().get_size())
		report["adapter"] = RenderingServer.get_video_adapter_name()
		report["scale"] = get_viewport().scaling_3d_scale
		await _measure("unarmed")
	for kit in kits:
		if not args.is_empty() and not args.has(kit):
			continue
		for slot in ["helmet", "head", "armor", "rig", "backpack"]:
			player.loadout.unequip(slot)
		for id: String in kits[kit]:
			var stack := ItemStack.create(id)
			var slot: String = stack.def().category
			if not player.loadout.equip("head" if slot == "clothing" else slot, stack):
				printerr("JCC equip failed ", id)
				get_tree().quit(1)
				return
		await _front()
		await capture(kit + "_front")
		if kit in ["patrol", "assault"] and args.is_empty():
			await _measure(kit)
			write("timings", report)
		await _compose(Vector3(-.77,1.61,1.9), Vector3(0,1.36,.15), 34)
		await capture(kit + "_back")
		if player.loadout.slots.helmet != null or (not field and kit != "light"):
			await _compose(Vector3(.41,1.73,-.73), Vector3(0,1.64,-.08), 34)
			await capture(kit + "_head")
		if kit == "patrol" and args.is_empty():
			await _inventory(hub.inventory_ui)
		if kit == "assault" or (field and kit in ["mixed","support","sling"]):
			# Check that the mandible clears the collar and the lower pouches
			# clear the raised leg with the player in an actual crouch.
			player.intent_override = DPMIntent.new()
			player.intent_override.crouch = true
			await _compose(Vector3(1.46,1.18,-1.57), Vector3(0,.97,-.12), 40)
			if player.crouching:
				await capture(kit + "_crouch")
			else:
				push_error("Crouch never entered")
			player.intent_override = null
			await get_tree().create_timer(.5).timeout
			if args.has("motion"):
				# Run separately with -- assault motion to keep the benchmark
				# camera and all other outfits at the original spawn.
				await _compose(Vector3(-1.12,1.22,-2.44), Vector3(0,1.14,-.47), 42)
				player.intent_override = DPMIntent.new()
				player.intent_override.move = Vector2(0,-.62)
				await get_tree().create_timer(.24).timeout
				if player.body.anim.moving > .25:
					await capture(kit + "_step")
				else:
					push_error("Walk cycle never entered")
				player.intent_override = null
	if args.is_empty() or args.has("drops"):
		await _drops()
	print("JCC worn review complete ", folder)
	get_tree().quit()

func capture(label: String) -> void:
	if not field:
		await super.capture(label)
		return
	await wait_frames(8)
	var shot := get_viewport().get_texture().get_image()
	# Some multi-monitor desktops override the requested window size.
	if shot.get_width() > 1920:
		shot.resize(1920,roundi(1920.0*shot.get_height()/shot.get_width()),Image.INTERPOLATE_LANCZOS)
	shot.save_jpg(folder+label+".jpg",.94)

func _measure(key: String) -> void:
	await bench(key)
	report[key]["textures_MiB"] = Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)/1048576.0

func _front() -> void:
	await _compose(Vector3(.57,1.54,-1.69), Vector3(0,1.37,-.07), 35)

func _compose(eye: Vector3, aim: Vector3, fov: float) -> void:
	lamp.global_position = player.to_global(Vector3(-1.06,2.33,signf(eye.z)*1.08))
	var pose := Transform3D(Basis.IDENTITY, player.to_global(eye))
	player.view.compose(pose.looking_at(player.to_global(aim)), fov)
	await get_tree().create_timer(.4).timeout

func _inventory(tablet) -> void:
	player.view.set_third_person(false)
	player.input_enabled = true
	lamp.hide()
	if tablet.open("Inventory"):
		await get_tree().create_timer(1.1).timeout
		tablet.panel.set_hover(player.loadout.slots.armor)
		await capture("field")
		tablet.device.screen.get_texture().get_image().save_jpg(folder+"display.jpg",.96)
		tablet._set_open(false)
		await get_tree().create_timer(.7).timeout
	else:
		push_error("Could not open FIELD OS")
	player.input_enabled = false
	player.view.set_third_person(true)
	lamp.show()

func _drops() -> void:
	lamp.hide()
	player.view.set_third_person(false)
	var drops := Node3D.new()
	add_child(drops)
	drops.global_transform = player.global_transform
	var items := ["helmet_redline","rig_outlaw","bag_hiker"] if field else ["helmet_jcc_h7e", "rig_jcc_cr2", "bag_jcc_bp2"]
	for i in items.size():
		var drop := LooseItem.new()
		drop.setup(ItemStack.create(items[i]))
		drop.position = Vector3((i-1)*.48, .015, -1.36)
		drop.rotation.y = [.55, -.14, -.34][i]
		drops.add_child(drop)
	for distance in [3.6, 1.36]:
		player._pitch = -atan2(1.42, distance)
		await get_tree().physics_frame
		for item: Node3D in drops.get_children():
			item.position.z = -distance
			var pt := item.global_position
			var ray := PhysicsRayQueryParameters3D.create(pt+Vector3.UP,pt+Vector3.DOWN,1)
			var hit := player.get_world_3d().direct_space_state.intersect_ray(ray)
			if not hit.is_empty():
				item.global_position = hit.position
			item.reset_physics_interpolation()
		await wait_frames(40)
		await capture("approach" if distance > 2 else "near")
	player.flashlight.visible = true
	await capture("flashlight")
	player.flashlight.visible = false
	player.view.set_third_person(true)
	await _compose(Vector3(0,.65,-.13), Vector3(0,.21,-1.36), 40)
	await capture("floor")
