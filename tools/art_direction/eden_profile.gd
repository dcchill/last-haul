extends RefCounted
## Applied only by the development benchmark; no project settings or map defaults.

const TIERS := ["low", "high", "ultra"]

static func apply(root: Node3D, quality := "high") -> void:
	assert(quality in TIERS, "Unknown Eden quality tier")
	var high := quality != "low"
	for node in root.find_children("*", "WorldEnvironment", true, false):
		var e := (node as WorldEnvironment).environment.duplicate() as Environment
		node.environment = e
		e.tonemap_mode = Environment.TONE_MAPPER_AGX
		e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		e.ambient_light_color = Color("a8b8bb")
		e.ambient_light_energy = 0.48
		e.adjustment_saturation = 1.02
		e.adjustment_contrast = 1.04
		e.ssao_enabled = high
		e.ssao_intensity = 1.1
		e.glow_enabled = high
		e.glow_intensity = 0.18
		e.ssr_enabled = quality == "ultra"
		e.sdfgi_enabled = false
		e.fog_enabled = true
		e.fog_mode = Environment.FOG_MODE_DEPTH
		e.fog_light_color = Color("a3b6a0")
		e.fog_density = 1.0
		e.fog_depth_begin = 6.0
		e.fog_depth_end = 90.0
		e.fog_depth_curve = 2.0
		e.fog_sky_affect = 1.0
		e.volumetric_fog_enabled = high
		e.volumetric_fog_density = 0.0
		var sky := Sky.new()
		var atmosphere := ProceduralSkyMaterial.new()
		atmosphere.sky_top_color = Color("507f9a")
		atmosphere.sky_horizon_color = Color("c3c9ad")
		atmosphere.ground_horizon_color = Color("a7b49b")
		atmosphere.ground_bottom_color = Color("294b38")
		sky.sky_material = atmosphere
		e.sky = sky
	for sun: DirectionalLight3D in root.find_children("*", "DirectionalLight3D", true, false):
		sun.rotation_degrees = Vector3(-42, -32, 0)
		sun.light_color = Color("ffe4b4")
		sun.light_energy = 1.45
		sun.shadow_enabled = true
		sun.directional_shadow_max_distance = 100.0 if high else 60.0
	for lamp: OmniLight3D in root.find_children("*", "OmniLight3D", true, false):
		lamp.distance_fade_enabled = true
		lamp.distance_fade_begin = 30.0 if high else 18.0
		lamp.distance_fade_length = 10.0
		lamp.shadow_enabled = high and lamp.shadow_enabled
	for volume: FogVolume in root.find_children("*", "FogVolume", true, false):
		volume.visible = high
