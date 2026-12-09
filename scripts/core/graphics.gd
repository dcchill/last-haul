class_name Graphics
extends RefCounted
## Applies the rendering part of Game.settings: global illumination, ambient occlusion,
## shadows, anti-aliasing and the like. World environments and suns sign up with
## register(); Game.apply_settings() re-applies everything on a change. The screen
## treatment (grain, dither, render scale, PSX effects) belongs to ScreenFx.

const ENV_GROUP := &"graphics_env"
const SUN_GROUP := &"graphics_sun"

## The defaults match the game's authored look ("High").
const DEFAULTS := {
	"vsync": true, "fps_limit": 0, "aa": 0,
	"sdfgi": 0, "ssao": 2, "ssil": 0, "ssr": 0, "shadows": 2, "bloom": true,
	"dkrp_kuwahara": true, "dkrp_kuwahara_strength": 1.0,
	"dkrp_dither": true, "dkrp_dither_strength": 1.0,
}
## "haze" and "render_scale" are in here too, but their defaults live with the other
## Game.settings. Lower presets render below native scale and upscale with FSR.
const PRESETS := {
	"Low": {"aa": 0, "sdfgi": 0, "ssao": 0, "ssil": 0, "ssr": 0, "shadows": 0, "bloom": true, "haze": false, "render_scale": 0.67},
	"Medium": {"aa": 0, "sdfgi": 0, "ssao": 1, "ssil": 0, "ssr": 0, "shadows": 1, "bloom": true, "haze": true, "render_scale": 0.77},
	"High": {"aa": 0, "sdfgi": 0, "ssao": 2, "ssil": 0, "ssr": 0, "shadows": 2, "bloom": true, "haze": true, "render_scale": 1.0},
	"Ultra": {"aa": 3, "sdfgi": 2, "ssao": 3, "ssil": 2, "ssr": 2, "shadows": 3, "bloom": true, "haze": true, "render_scale": 1.0},
}

## Per shadow level: sun atlas, lamp atlas, sun range in metres, filter.
const SHADOWS := [
	[2048, 1024, 60.0, RenderingServer.SHADOW_QUALITY_HARD],
	[2048, 2048, 100.0, RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW],
	[4096, 4096, 140.0, RenderingServer.SHADOW_QUALITY_SOFT_LOW],
	[8192, 4096, 200.0, RenderingServer.SHADOW_QUALITY_SOFT_HIGH],
]
## Bounce light strength.
const SDFGI_ENERGY := 1.0
## Extra bounce from lamps and the flashlight: the surfaces they light are so dark that
## at 1.0 nothing visible comes back. Only SDFGI uses it; direct light is unchanged.
const LAMP_BOUNCE := 8.0

static func setting(k: String):
	return Game.settings.get(k, DEFAULTS.get(k))

static func level(k: String, top: int) -> int:
	return clampi(int(setting(k)), 0, top)

## The preset the current settings add up to, or "Custom".
static func preset() -> String:
	for p in PRESETS:
		if PRESETS[p].keys().all(func(k): return setting(k) == PRESETS[p][k]):
			return p
	return "Custom"

static func register(we: WorldEnvironment, sun: DirectionalLight3D) -> void:
	we.add_to_group(ENV_GROUP)
	sun.add_to_group(SUN_GROUP)
	apply_env(we.environment)
	apply_sun(sun)

static func apply(tree: SceneTree) -> void:
	for we in tree.get_nodes_in_group(ENV_GROUP):
		apply_env((we as WorldEnvironment).environment)
	for sun in tree.get_nodes_in_group(SUN_GROUP):
		apply_sun(sun)
	if DisplayServer.get_name() != "headless":
		_apply_renderer(tree.root)

static func apply_env(env: Environment) -> void:
	env.sdfgi_enabled = level("sdfgi", 2) > 0
	# 20 cm cells: walls are thick enough to block light, and four cascades reach about 100 m.
	env.sdfgi_cascades = 4
	env.sdfgi_min_cell_size = 0.2
	env.sdfgi_y_scale = Environment.SDFGI_Y_SCALE_75_PERCENT
	env.sdfgi_use_occlusion = true
	env.sdfgi_bounce_feedback = 0.4
	env.sdfgi_read_sky_light = true
	env.sdfgi_energy = SDFGI_ENERGY
	env.ssao_enabled = level("ssao", 3) > 0
	env.ssil_enabled = level("ssil", 2) > 0
	env.ssil_radius = 3.0
	env.ssil_intensity = 0.8
	env.ssr_enabled = level("ssr", 2) > 0
	env.ssr_max_steps = 32 if level("ssr", 2) < 2 else 64
	env.glow_enabled = bool(setting("bloom"))
	env.volumetric_fog_enabled = bool(Game.settings.get("haze", true))

static func apply_sun(sun: DirectionalLight3D) -> void:
	sun.directional_shadow_max_distance = SHADOWS[level("shadows", 3)][2]

static func _apply_renderer(root: Window) -> void:
	var vs := DisplayServer.VSYNC_ENABLED if bool(setting("vsync")) else DisplayServer.VSYNC_DISABLED
	if DisplayServer.window_get_vsync_mode() != vs:
		DisplayServer.window_set_vsync_mode(vs)
	Engine.max_fps = maxi(0, int(setting("fps_limit")))
	var aa := level("aa", 4)
	root.screen_space_aa = [Viewport.SCREEN_SPACE_AA_DISABLED, Viewport.SCREEN_SPACE_AA_FXAA, Viewport.SCREEN_SPACE_AA_SMAA,
		Viewport.SCREEN_SPACE_AA_DISABLED, Viewport.SCREEN_SPACE_AA_DISABLED][aa]
	root.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_DISABLED, Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][aa]
	var sh: Array = SHADOWS[level("shadows", 3)]
	RenderingServer.directional_shadow_atlas_set_size(sh[0], true)
	root.positional_shadow_atlas_size = sh[1]
	RenderingServer.directional_soft_shadow_filter_set_quality(sh[3])
	RenderingServer.positional_soft_shadow_filter_set_quality(sh[3])
	var high_gi := level("sdfgi", 2) >= 2
	RenderingServer.gi_set_use_half_resolution(not high_gi)
	RenderingServer.environment_set_sdfgi_ray_count(RenderingServer.ENV_SDFGI_RAY_COUNT_32 if high_gi else RenderingServer.ENV_SDFGI_RAY_COUNT_8)
	RenderingServer.environment_set_sdfgi_frames_to_converge(RenderingServer.ENV_SDFGI_CONVERGE_IN_15_FRAMES)
	var ao: int = [RenderingServer.ENV_SSAO_QUALITY_LOW, RenderingServer.ENV_SSAO_QUALITY_LOW, RenderingServer.ENV_SSAO_QUALITY_MEDIUM, RenderingServer.ENV_SSAO_QUALITY_HIGH][level("ssao", 3)]
	RenderingServer.environment_set_ssao_quality(ao, true, 0.5, 2, 50.0, 300.0)
	var il := RenderingServer.ENV_SSIL_QUALITY_MEDIUM if level("ssil", 2) >= 2 else RenderingServer.ENV_SSIL_QUALITY_LOW
	RenderingServer.environment_set_ssil_quality(il, true, 0.5, 4, 50.0, 300.0)

## SDFGI bakes GI_MODE_STATIC geometry (the default) into its voxels and does not notice
## when it moves, so anything that moves must be dynamic or it leaves ghosts behind.
## Connected to SceneTree.node_added.
static func on_node_added(n: Node) -> void:
	if n is OmniLight3D or n is SpotLight3D:
		(n as Light3D).light_indirect_energy = LAMP_BOUNCE
		return
	var g := n as GeometryInstance3D
	if g == null or g.gi_mode != GeometryInstance3D.GI_MODE_STATIC:
		return
	var p: Node = g
	while p:
		if p is CharacterBody3D or p is RigidBody3D or p is PhysicalBone3D or p is Camera3D or p is Skeleton3D \
				or p is Door or p is LooseItem or p is Ballistics or p is GPUParticles3D or p is CPUParticles3D:
			g.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
			return
		p = p.get_parent()
