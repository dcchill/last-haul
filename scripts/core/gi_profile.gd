extends RefCounted
## Saved IDs 0/1/2 predate Balanced and must keep their meaning.
enum Quality { OFF, PERFORMANCE, ULTRA, BALANCED, HIGH }
const CHOICES := [["Off",Quality.OFF],["Performance",Quality.PERFORMANCE],
	["Balanced",Quality.BALANCED],["High",Quality.HIGH],["Ultra",Quality.ULTRA]]
const RAYS := {8:RenderingServer.ENV_SDFGI_RAY_COUNT_8,
	16:RenderingServer.ENV_SDFGI_RAY_COUNT_16,32:RenderingServer.ENV_SDFGI_RAY_COUNT_32}
const UPDATE := {4:RenderingServer.ENV_SDFGI_UPDATE_LIGHT_IN_4_FRAMES,
	8:RenderingServer.ENV_SDFGI_UPDATE_LIGHT_IN_8_FRAMES,16:RenderingServer.ENV_SDFGI_UPDATE_LIGHT_IN_16_FRAMES}
const CONVERGE := {15:RenderingServer.ENV_SDFGI_CONVERGE_IN_15_FRAMES,
	20:RenderingServer.ENV_SDFGI_CONVERGE_IN_20_FRAMES,30:RenderingServer.ENV_SDFGI_CONVERGE_IN_30_FRAMES}
# Performance, Balanced and High cell sizes. Ultra retains the authored 20 cm.
const CELLS := {
	"woodlands":[.5,.3,.2], "everglades":[.5,.3,.2], "badlands":[.6,.4,.3],
	"whiteout":[.375,.3,.2], "perimeter":[.5,.3,.2], "terminal":[.4,.3,.2], "eidolon":[.35,.25,.2],
}
const TIERS := {
	Quality.PERFORMANCE:{"cascades":2,"cell_index":0,"rays":8,"update":16,"converge":20,"half":true},
	Quality.BALANCED:{"cascades":3,"cell_index":1,"rays":16,"update":8,"converge":20,"half":true},
	Quality.HIGH:{"cascades":3,"cell_index":2,"rays":32,"update":8,"converge":15,"half":true},
	Quality.ULTRA:{"cascades":4,"cell_index":-1,"rays":32,"update":4,"converge":15,"half":false},
}

static func supported() -> bool:
	return DisplayServer.get_name() != "headless" and RenderingServer.get_current_rendering_method()=="forward_plus" \
		and RenderingServer.get_rendering_device()!=null

static func resolve(zone: String, selection: int, available: bool, far := 600.) -> Dictionary:
	if not available or not TIERS.has(selection) or zone=="bunker":
		return {}
	var p: Dictionary = TIERS[selection].duplicate()
	var cells: Array = CELLS.get(zone,CELLS.woodlands)
	p.cell = .2 if p.cell_index<0 else cells[p.cell_index]
	# Whiteout shortens the gameplay camera underground. Size once to the
	# shortest far plane, so entering a tunnel never reallocates the field.
	if zone=="whiteout":
		far = minf(far,96.)
		# 18.75 cm preserves a third cascade and fills the 96 m range.
		if p.cell<=.2:
			p.cell = .1875
	while p.cascades>1 and p.cell * (64 << int(p.cascades)) > far:
		p.cascades -= 1
	if p.cell * (64 << int(p.cascades)) > far:
		return {}
	return p

## Shared World3D cameras need their own override so the secondary view
## never allocates another field or edits the raid Environment.
static func secondary_environment(source: Environment) -> Environment:
	var copy := source.duplicate() as Environment
	copy.sdfgi_enabled = false
	return copy

static func apply_environment(env: Environment, profile: Dictionary) -> void:
	if profile.is_empty():
		env.sdfgi_enabled = false
		return
	env.sdfgi_cascades = profile.cascades
	env.sdfgi_min_cell_size = profile.cell
	env.sdfgi_y_scale = Environment.SDFGI_Y_SCALE_75_PERCENT
	env.sdfgi_use_occlusion = true
	env.sdfgi_bounce_feedback = .4
	env.sdfgi_read_sky_light = true
	env.sdfgi_energy = 1.
	env.sdfgi_enabled = true

static func apply_global(p: Dictionary) -> void:
	RenderingServer.gi_set_use_half_resolution(p.half)
	RenderingServer.environment_set_sdfgi_ray_count(RAYS[p.rays])
	RenderingServer.environment_set_sdfgi_frames_to_converge(CONVERGE[p.converge])
	RenderingServer.environment_set_sdfgi_frames_to_update_light(UPDATE[p.update])

static func restore_global() -> void:
	const PREFIX := "rendering/global_illumination/"
	RenderingServer.gi_set_use_half_resolution(ProjectSettings.get_setting_with_override(PREFIX+"gi/use_half_resolution"))
	RenderingServer.environment_set_sdfgi_ray_count(ProjectSettings.get_setting_with_override(PREFIX+"sdfgi/probe_ray_count"))
	RenderingServer.environment_set_sdfgi_frames_to_converge(ProjectSettings.get_setting_with_override(PREFIX+"sdfgi/frames_to_converge"))
	RenderingServer.environment_set_sdfgi_frames_to_update_light(ProjectSettings.get_setting_with_override(PREFIX+"sdfgi/frames_to_update_lights"))
