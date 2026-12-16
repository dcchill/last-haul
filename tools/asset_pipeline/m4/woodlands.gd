extends "res://tools/maps/woodlands/review.gd"
const Finish = preload("res://tools/asset_pipeline/m4/finish.gd")

func review() -> void:
	var folder := OS.get_cmdline_user_args()[0].replace("\\","/")+"/"
	var maps := {}
	for key in ["basecolor","normal","orm"]:
		maps[key] = Finish.texture(folder,key)
	Profile.save_path = "user://m4_review_%d.json" % OS.get_process_id()
	Profile.new_profile()
	var item := ItemStack.create("rifle_m4_carbine")
	Profile.loadout.unequip("primary")
	Profile.loadout.equip("primary",item)
	Game.settings.merge(Graphics.PRESETS.Low,true)
	Game.settings.merge({"psx":false,"blocky_upscale":false,"upscaler":0,"grain":0.0},true)
	Graphics.apply(get_tree())
	ScreenFx.apply()
	var raid := Raid.new()
	var conditions := Raid.roll_conditions(1,[],"woodlands")
	var climate := Climate.roll(1,"day")
	climate.start_hour = 9.5
	climate.precip = ""
	conditions.merge({"insertion":"woodlands_northwest","time":"day","weather":"clear","climate":climate},true)
	raid.setup(conditions)
	add_child(raid)
	while not raid.started:
		await get_tree().process_frame
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	raid.zone.get_node("DayCycle").set_process(false)
	raid.zone.light_for_hour(9.5)
	await get_tree().create_timer(1.6).timeout
	await settle(5)
	raid.process_mode = Node.PROCESS_MODE_DISABLED
	if raid.player.weapons.stack == null or raid.player.weapons.stack.id != item.id:
		push_error("Preview model unavailable")
		get_tree().quit(1)
		return
	for state in ["before","after"]:
		if state=="after":
			print("Visible overrides ",Finish.apply(raid.player.weapons.model,maps))
		await settle(5)
		if get_viewport().get_texture().get_image().save_png(folder+state+"_woodlands.png")!=OK:
			push_error("Failed to save Woodlands view")
	print("WOODLANDS_OK scale ",get_viewport().scaling_3d_scale)
	get_tree().quit()
