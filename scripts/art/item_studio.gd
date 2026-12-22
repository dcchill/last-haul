extends RefCounted
## One light rig and view convention for interactive previews and offline bakes.
const DEFAULT_LIGHTS := [
	[Vector3(-40,-39,0),1.08,"fff1db"], [Vector3(5,51,0),.43,"d5e4ff"], [Vector3(-28,145,0),1.34,"e5edff"]
]
# A large key, low fill and cool edge light. Keep the upper sky bright for
# satin surfaces, with a dark floor for reflections on downward-facing edges.
const EQUIPMENT_LIGHTS := [
	[Vector3(-46,-26,0),1.72,"fff6e9"], [Vector3(9,62,0),.63,"dceaff"], [Vector3(-23,139,0),1.85,"e3efff"]
]

static func light(vp: SubViewport, equipment := false) -> WorldEnvironment:
	vp.msaa_3d = Viewport.MSAA_4X
	vp.mesh_lod_threshold = 0.25
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("dce2e8")
	env.ambient_light_energy = .43 if equipment else .50
	if equipment:
		env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.sky = Sky.new()
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color("f4f7ff" if equipment else "cad7df")
	sky.sky_horizon_color = Color("4e5156" if equipment else "efede7")
	sky.ground_horizon_color = Color("3e4043" if equipment else "70787e")
	sky.ground_bottom_color = Color("1a1e24" if equipment else "32353a")
	if equipment:
		# A bright horizon reflects directly into broad side panels.
		sky.sky_curve = .45
	env.sky.sky_material = sky
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	for setup in EQUIPMENT_LIGHTS if equipment else DEFAULT_LIGHTS:
		var lamp := DirectionalLight3D.new()
		lamp.rotation_degrees = setup[0]
		lamp.light_energy = setup[1]
		lamp.light_color = Color(setup[2])
		if equipment:
			lamp.light_angular_distance = 12.0
			lamp.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
		we.add_child(lamp)
	return we

## Draw behind the viewport. Its alpha remains available to the icon cropper.
static func backdrop(holder: Control) -> TextureRect:
	var gradient := GradientTexture2D.new()
	gradient.width = 128
	gradient.height = 128
	gradient.gradient = Gradient.new()
	gradient.gradient.colors = PackedColorArray([Color("899090"), Color("535b60")])
	gradient.fill = GradientTexture2D.FILL_RADIAL
	gradient.fill_from = Vector2(.42,.42)
	gradient.fill_to = Vector2(.96,1)
	var sheet := TextureRect.new()
	sheet.texture = gradient
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sheet.show_behind_parent = true
	holder.add_child(sheet)
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return sheet

static func fit(width: float, height: float, pane: Vector2) -> float:
	return maxf(.005, maxf(height, width * pane.y / maxf(1.0, pane.x)) * 1.09)

static func pose(stack: ItemStack, bounds: Vector3) -> Vector3:
	if stack.id.begins_with("helmet_"):
		return Vector3(.14, .91, 0)
	if ItemModels.has_worn_gear(stack.id):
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
	# Show the end collar and split between the two ribbed halves.
	if stack.id == "part_handguard_m4":
		return Vector3(.34,-.58,.05)
	if stack.id == "part_bipod":
		return Vector3(.26,-.76,0)
	if stack.id == "part_slr_peq_edc":
		return Vector3(.78,-1.14,0)
	if stack.id in ["part_ak_zenit_npn2","part_rail_covers"]:
		return Vector3(.58,-.42,0)
	# Some support legs and boxes are authored depth-first. Show their broad side.
	if stack.def().has("part") and bounds.z > bounds.x * 1.35:
		return Vector3(.17, -1.14, 0)
	if stack.def().has("weapon") or stack.def().has("part"):
		return Vector3(.13,-.09,0)
	if stack.id in ["ind_fuse","maint_battery","treat_catalyst","treat_suppressant"]:
		return Vector3(.14,-.16,.12)
	if stack.id == "rocket_hr70":
		return Vector3(.12,-.09,0)
	if stack.id == "case_weapon":
		return Vector3(.23,-.25,0)
	if bounds.y < .39*maxf(bounds.x,bounds.z):
		return Vector3(1.19,-.19,0)
	return Vector3(.31,-.34,0)
