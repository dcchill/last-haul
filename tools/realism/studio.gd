class_name RealismStudio
extends RefCounted
## Lighting rig for reviewing Enhanced Stylized Realism assets (LIGHTING_STANDARDS.md):
## full resolution, no era screen treatment, AgX, SSAO and a sky for reflections.
## Used by tools/realism/review.tscn and the kit test rooms. Changes settings in memory
## only; nothing is saved.

const CONDITIONS := ["sun", "overcast", "interior", "flashlight"]

static func clean_screen() -> void:
	Game.settings.post_fx = false
	Game.settings.render_scale = 1.0
	ScreenFx.apply()

static func environment(condition: String) -> WorldEnvironment:
	var e := Environment.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.33, 0.42, 0.55)
	sky_mat.sky_horizon_color = Color(0.66, 0.68, 0.68)
	sky_mat.ground_horizon_color = Color(0.4, 0.38, 0.35)
	sky_mat.ground_bottom_color = Color(0.2, 0.18, 0.16)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.tonemap_exposure = 1.05
	e.ssao_enabled = true
	e.ssao_radius = 0.9
	e.ssao_intensity = 1.8
	e.glow_enabled = true
	e.glow_intensity = 0.3
	e.glow_hdr_threshold = 1.0
	match condition:
		"sun":
			e.ambient_light_energy = 0.8
		"overcast":
			sky_mat.sky_top_color = Color(0.6, 0.63, 0.66)
			sky_mat.sky_horizon_color = Color(0.72, 0.73, 0.73)
			e.ambient_light_energy = 1.25
		"interior":
			e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			e.ambient_light_color = Color(0.5, 0.52, 0.55)
			e.ambient_light_energy = 0.35
		"flashlight":
			e.background_mode = Environment.BG_COLOR
			e.background_color = Color.BLACK
			e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
			e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			e.ambient_light_color = Color(0.5, 0.55, 0.6)
			e.ambient_light_energy = 0.04
	var we := WorldEnvironment.new()
	we.environment = e
	return we

## Adds environment and outdoor-style lights for a condition under `root`.
static func light(root: Node3D, condition: String, camera: Camera3D) -> void:
	root.add_child(environment(condition))
	match condition:
		"sun", "overcast":
			var sun := DirectionalLight3D.new()
			sun.rotation_degrees = Vector3(-42, -32, 0)
			sun.light_color = Color(1.0, 0.95, 0.87)
			sun.light_energy = 1.6 if condition == "sun" else 0.35
			sun.shadow_enabled = true
			sun.directional_shadow_max_distance = 40.0
			root.add_child(sun)
		"interior":
			for x in [-2.5, 2.5]:
				var lamp := OmniLight3D.new()
				lamp.position = Vector3(x, 4.5, 3.0)
				lamp.omni_range = 11.0
				lamp.light_color = Color(0.93, 0.97, 1.0)
				lamp.light_energy = 3.0
				lamp.shadow_enabled = true
				root.add_child(lamp)
		"flashlight":
			camera.add_child(flashlight())

## The player's own flashlight (scripts/player/player.gd), so exposure is judged against what
## the game will actually shine.
static func flashlight() -> SpotLight3D:
	var s := SpotLight3D.new()
	s.position = Vector3(0.12, -0.08, 0.0)
	s.spot_range = 26.0
	s.spot_angle = 30.0
	s.spot_angle_attenuation = 1.6
	s.spot_attenuation = Player.FLASHLIGHT_FALLOFF
	s.light_energy = Player.FLASHLIGHT_ENERGY
	s.light_volumetric_fog_energy = 1.5
	s.light_color = Color(1.0, 0.9, 0.72)
	s.shadow_enabled = true
	return s

## A wall of samples: one row per family, one column per variant.
static func material_board() -> Node3D:
	var root := Node3D.new()
	var families := PbrLib.families()
	var variants := PbrLib.variants()
	var step := 1.15
	for r in families.size():
		var y := (families.size() - 1 - r) * step + 0.6
		root.add_child(_label(families[r], Vector3(-step * 0.95, y, 0.1)))
		for c in variants.size():
			var mat := PbrLib.get_mat(PbrLib.key_of(families[r], "", variants[c]))
			var at := Vector3(c * step, y, 0.0)
			var panel := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(1.05, 1.05, 0.08)
			panel.mesh = box
			panel.material_override = mat
			panel.position = at
			panel.set_instance_shader_parameter("floor_y", y - 0.525)
			root.add_child(panel)
			var ball := MeshInstance3D.new()
			var sphere := SphereMesh.new()
			sphere.radius = 0.24
			sphere.height = 0.48
			ball.mesh = sphere
			ball.material_override = mat
			ball.position = at + Vector3(0.12, -0.12, 0.3)
			ball.set_instance_shader_parameter("floor_y", y - 0.525)
			root.add_child(ball)
			if r == 0:
				root.add_child(_label(variants[c], at + Vector3(0, 0.7, 0.1)))
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(16, 6)
	ground.mesh = plane
	ground.material_override = PbrLib.get_mat("pbr_concrete_dark@aged")
	ground.position = Vector3(step * 2.5, 0.0, 1.5)
	root.add_child(ground)
	return root

## Every colour of every family, clean.
static func colour_board() -> Node3D:
	var root := Node3D.new()
	var families := PbrLib.families()
	for r in families.size():
		var y := (families.size() - 1 - r) * 0.65 + 0.4
		root.add_child(_label(families[r], Vector3(-0.8, y, 0.1)))
		var colours: Array = PbrLib.data().families[families[r]].colours.keys()
		for c in colours.size():
			var panel := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(0.6, 0.6, 0.06)
			panel.mesh = box
			panel.material_override = PbrLib.get_mat(PbrLib.key_of(families[r], colours[c]))
			panel.position = Vector3(c * 0.65, y, 0)
			root.add_child(panel)
			root.add_child(_label(colours[c], Vector3(c * 0.65, y - 0.24, 0.05), 20))
	return root

static func _label(text: String, at: Vector3, size := 34) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = 0.0032
	l.position = at
	l.outline_size = 8
	l.no_depth_test = true
	return l
