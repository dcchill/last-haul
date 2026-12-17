extends Node
## Run through tests/screenshot.tscn -- scene:res://tests/helix_review.gd .tmp/hx.png
const OUT := "res://Documentation/HELIX/"

func frames(count: int) -> void:
	for i in count:
		await RenderingServer.frame_post_draw

func shot(label: String) -> void:
	if OS.get_environment("LH_HELIX_CLEANUP")=="1":
		return
	var out := OS.get_environment("LH_HELIX_MENU_OUT")
	if OS.get_environment("LH_TENDRIL_OUT")!="":
		out = OS.get_environment("LH_TENDRIL_OUT")
	elif out!="" and label not in ["pathways","inspection","laboratory","loadout"]:
		return
	var img := get_viewport().get_texture().get_image()
	print("HELIX capture ",label," ",img.save_jpg((out if out!="" else OUT).path_join(label+".jpg"),.93))

func sample(label: String) -> void:
	await frames(25)
	var start := Time.get_ticks_usec()
	await frames(90)
	print("HELIX sample ",label," ms ",(Time.get_ticks_usec()-start)/90000.0," memory ",OS.get_static_memory_usage()," nodes ",get_tree().get_node_count())

func screenshot_setup() -> void:
	Profile.save_path = "user://helix_review_%d.json"%OS.get_process_id()
	Profile.new_profile()
	Profile.adaptations = ["tendril_lash","bulwark","bone_spikes","overdrive"]
	Profile.genome.levels = {"tendril_lash":4,"bulwark":1,"bone_spikes":1,"overdrive":1}
	Profile.genome.evolutions.tendril_lash = "Wide Sweep"
	for i in 3:
		Profile.helix_loadout[i].family = Profile.adaptations[i]
	Profile.infection.severity = 55
	var main: Node = load("res://scripts/core/main.gd").new()
	add_child(main)
	var conditions := Raid.roll_conditions(31,[],"everglades")
	conditions.time = "day"
	conditions.weather = "clear"
	conditions.climate.start_hour = 11.0
	main.show_screen("raid",{"conditions":conditions})
	var r: Raid = main.current
	while not r.started:
		await get_tree().process_frame
	var p := r.player
	p.condition.god_mode = true
	p.view.set_third_person(false)
	await frames(80)
	await sample("idle")
	if OS.get_environment("LH_TENDRIL_OUT")!="":
		await review_lash(p)
		Profile.delete_save()
		return
	shot("approach")
	var hx := p.helix
	for i in [2,1,0]:
		print("HELIX request ",i," ",hx.request(i))
		hx.set_process(false)
		var slot: Dictionary = hx.slots[i]
		slot.active_t = slot.duration-(.47 if i==0 else .34)
		await frames(28)
		shot(slot.family+"-first")
		if i==2:
			await sample("spikes")
		if i==0: slot.active_t = slot.duration-.345
		p.view.set_third_person(true)
		await frames(40)
		shot(slot.family+"-third")
		p.view.set_third_person(false)
		hx.end_all()
		hx.set_process(true)
		await frames(30)
	await sample("retracted")
	shot("ready")
	Profile.adaptations.append_array(["predator_form","reinforcement"])
	Profile.genome.levels.reinforcement = 4
	Profile.genome.evolutions.reinforcement = "Carapace"
	Profile.infection.severity = 65
	Profile.genome.knowledge = ["Offensive","Eidolon"]
	Profile.genome.lab = true
	p.stamina = 100
	hx.setup([{"family":"predator_form"},{"family":"reinforcement"}])
	for i in 2:
		print("HELIX request additional ",i," ",hx.request(i))
		await frames(30)
		shot(hx.slots[i].family+"-first")
		p.view.set_third_person(true)
		await frames(35)
		shot(hx.slots[i].family+"-third")
		var camera := Camera3D.new()
		r.add_child(camera)
		camera.cull_mask = p.view.chase.cull_mask
		camera.fov = 48
		camera.global_position = p.global_position+Vector3(1.05,1.62,-1.35)
		camera.look_at(p.global_position+Vector3(0,1.28,-.2))
		camera.make_current()
		await frames(12)
		shot(hx.slots[i].family+"-detail")
		p.view.chase.make_current()
		camera.queue_free()
		p.view.set_third_person(false)
		hx.end_all()
		await frames(20)
	hx.setup(Profile.helix_loadout)
	if r.inventory_ui.open("HELIX"):
		await frames(100)
		shot("field-os")
		if r.inventory_ui.shell.page and r.inventory_ui.shell.page.live.has("assay"):
			r.inventory_ui.shell.page.live.assay.pick("tendril_lash")
			await frames(20)
			shot("pathways")
			for page in ["Inspection","Laboratory","Loadout","Overview"]:
				r.inventory_ui.shell.page.live.assay.open(page)
				await frames(12)
				if OS.get_environment("LH_HELIX_MENU_OUT")!="" and page=="Loadout":
					await sample("loadout")
				shot("field-os" if page=="Overview" else page.to_lower())
	r.inventory_ui.abort()
	hx.end_all()
	await frames(10)
	if OS.get_environment("LH_HELIX_CLEANUP")=="1":
		main.queue_free()
		await frames(24)
		print("HELIX released nodes ",get_tree().get_node_count()," memory ",OS.get_static_memory_usage())
	Profile.delete_save()


func review_lash(p: Player) -> void:
	var hx := p.helix
	print("HELIX request lash ",hx.request(0))
	hx.set_process(false)
	var slot: Dictionary = hx.slots[0]
	for third in [false,true]:
		p.view.set_third_person(third)
		await frames(22)
		for ms in [155,345,420,470,615,770]:
			slot.active_t = slot.duration-ms*.001
			await frames(6)
			shot(("rear-" if third else "first-")+str(ms))
		if not third:
			slot.active_t = slot.duration-.45
			await sample("lash")
	var side := Camera3D.new()
	p.get_parent().add_child(side)
	side.cull_mask = p.view.chase.cull_mask
	side.fov = 46
	side.global_position = p.global_position+Vector3(-3.5,1.74,-2.6)
	side.look_at(p.global_position+Vector3(.0,1.36,-1.85))
	side.make_current()
	slot.active_t = slot.duration-.42
	await frames(14)
	shot("side")
	var shade := MeshInstance3D.new()
	var roof := BoxMesh.new()
	roof.size = Vector3(18,.1,18)
	shade.mesh = roof
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	p.get_parent().add_child(shade)
	shade.global_position = p.global_position+Vector3(0,3.3,-1.85)
	await frames(10)
	shot("shade")
	shade.queue_free()
	side.queue_free()
	p.view.set_third_person(false)
	hx.end_all()
	hx.set_process(true)
	await frames(30)
	shot("released")
