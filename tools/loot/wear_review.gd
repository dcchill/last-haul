extends "res://tools/loot/review.gd"
## Same FIELD OS preview and LooseItem nodes before and after a material pass.
const GROUPS := {
	"gear":["armor_plate","armor_soft","rig_chest","armor_leather","rig_militia","helmet_ballistic","helmet_steel","helmet_overseer"],
	"clothes":["cloth_issue_jacket","cloth_parka","cloth_gloves","cloth_beanie","cloth_hazmat","cloth_rainshell","cloth_issue_shirt","cloth_fleece"],
	"goods":["bag_hiker","med_kit","food_canned","drink_water","elec_radio","veh_engine","ind_wire","wo_security"]
}

func _ready() -> void:
	Profile.save_path = "user://loot_wear_%d.json" % OS.get_process_id()
	var tag := OS.get_cmdline_user_args()[0]
	folder = "res://Documentation/Loot/wear/"+tag+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	rid = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid,true)
	for group in GROUPS:
		canvas = Control.new()
		add_child(canvas)
		canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var bg := ColorRect.new()
		bg.color = Color("222b2d")
		canvas.add_child(bg)
		bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		for i in 8:
			var panel := Control.new()
			canvas.add_child(panel)
			var cell := canvas.size / Vector2(4,2)
			panel.position = Vector2(i%4,i/4)*cell+Vector2(4,7)
			panel.size = cell-Vector2(8,14)
			var preview := Preview.new()
			panel.add_child(preview)
			preview.inspect(ItemStack.create(GROUPS[group][i]))
		await capture(group)
		canvas.free()
	var world := Node3D.new()
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-53,-35,0)
	sun.shadow_enabled = true
	sun.light_color = Color("ffeaca")
	sun.light_energy = 1.45
	world.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 66
	cam.environment = Environment.new()
	cam.environment.background_mode = Environment.BG_COLOR
	cam.environment.background_color = Color("4b535a")
	cam.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	cam.environment.ambient_light_color = Color("d9e7ff")
	cam.environment.ambient_light_energy = .48
	world.add_child(cam)
	var ground := MeshInstance3D.new()
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(20,20)
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color("69655e")
	floor_mat.roughness = .9
	floor_mesh.material = floor_mat
	ground.mesh = floor_mesh
	world.add_child(ground)
	var start := Time.get_ticks_usec()
	for row in 4:
		for col in 8:
			var drop := LooseItem.new()
			drop.setup(ItemStack.create(GROUPS[["gear","clothes","goods","gear"][row]][col]))
			drop.position = Vector3((col-3.5)*.61,0,-.74*row)
			world.add_child(drop)
	report["build_32_warm_ms"] = (Time.get_ticks_usec()-start)*.001
	for far_view in [true,false]:
		var label := "approach" if far_view else "near"
		cam.position = Vector3(0,1.61,3.1) if far_view else Vector3(-.64,1.14,.79)
		cam.look_at(Vector3(0,.15,-1.0) if far_view else Vector3(-.64,.11,-.21))
		cam.reset_physics_interpolation()
		await capture(label)
		await bench(label)
	write("performance",report)
	print("DONE wear ",tag)
	get_tree().quit()
