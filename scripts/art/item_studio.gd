extends RefCounted
## One light rig and view convention for the interactive preview and offline bake.
static func light(vp: SubViewport) -> void:
	vp.msaa_3d = Viewport.MSAA_4X
	vp.mesh_lod_threshold = 0.25
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("dce2e8")
	env.ambient_light_energy = 0.50
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.sky = Sky.new()
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color("cad7df")
	sky.sky_horizon_color = Color("efede7")
	sky.ground_horizon_color = Color("70787e")
	sky.ground_bottom_color = Color("32353a")
	env.sky.sky_material = sky
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	for setup in [[Vector3(-40,-39,0),1.08,"fff1db"],[Vector3(5,51,0),.43,"d5e4ff"],[Vector3(-28,145,0),1.34,"e5edff"]]:
		var lamp := DirectionalLight3D.new()
		lamp.rotation_degrees = setup[0]
		lamp.light_energy = setup[1]
		lamp.light_color = Color(setup[2])
		vp.add_child(lamp)

static func pose(stack: ItemStack, bounds: Vector3) -> Vector3:
	if stack.id.begins_with("helmet_jcc_"):
		return Vector3(.14, .91, 0)
	if ItemModels.is_issue_gear(stack.id):
		return Vector3(.095, -.23, 0)
	if stack.id in ["jcc_tablet","jcc_r7","med_jcc_tq1","jcc_a3","jcc_s2"]:
		return Vector3(.10, -.17, 0)
	if stack.id == "jcc_gpn14":
		return Vector3(.32, -.65, 0)
	if stack.id == "jcc_g2":
		return Vector3(.18, -.28, 0)
	if stack.id == "salvage_industrial_motherboard":
		return Vector3(-.94, PI - .23, 0)
	if stack.id == "salvage_optical_drive":
		return Vector3(.54, -.38, 0)
	if stack.id in ["salvage_enterprise_nvme_drive", "salvage_hacksaw"]:
		return Vector3(1.4, -.16, .18)
	# Keep the key light off the glass, polished lids and stamped tool faces.
	if stack.id in ["salvage_miniature_display", "salvage_server_processor", "salvage_wi_fi_module",
			"salvage_fpga_accelerator_card", "salvage_high_density_ai_accelerator",
			"salvage_utility_knife", "salvage_adjustable_wrench", "salvage_ratchet_wrench"]:
		return Vector3(1.47, -.39, 0)
	if stack.id == "cloth_redline_gloves":
		return Vector3(-.56, -.29, 0)
	if stack.id == "rig_redline_heavy":
		return Vector3(.48, -.68, 0)
	if stack.def().has("weapon") or stack.def().has("part"):
		return Vector3(.13,-.09,0)
	if stack.id in ["ind_fuse","maint_battery","treat_catalyst","treat_suppressant"]:
		return Vector3(.14,-.16,.12)
	if stack.id == "helmet_haha":
		return Vector3(.21, .65, 0)
	if stack.id == "case_weapon":
		return Vector3(.23,-.25,0)
	if stack.id in ItemModels.WORN_GEAR and stack.def().category!="backpack":
		return Vector3(1.14,-.26,0)
	if bounds.y < .39*maxf(bounds.x,bounds.z):
		return Vector3(1.19,-.19,0)
	return Vector3(.31,-.34,0)
