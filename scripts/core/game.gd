extends Node
## Application flow, input map and settings. Screens are swapped under the
## persistent Main node: menu -> hub -> raid -> results -> hub.

signal settings_changed

const SETTINGS_PATH := "user://settings.cfg"

var settings := {
	"ui_reduce_motion": false,
	"ui_scanlines": true,
	"ui_distortion": true,
	"ui_quality": 2,
	"mouse_sensitivity": 0.12,
	"fov": 80.0,
	"master_volume": 0.8,
	"sfx_volume": 1.0,
	"ambience_volume": 0.8,
	"radio_volume": 0.85,
	"radio_subtitles": true,
	"head_bob": true,
	# Physical free-aim (data/handling.json): preset is traditional | hybrid | immersive; the rest scale it.
	"aim_preset": "hybrid",
	"aim_free_intensity": 1.0,
	"aim_camera": 1.0,
	"aim_roll": 1.0,
	"aim_inertia": 1.0,
	"aim_procedural": 1.0,
	"aim_ads_sens": 1.0,
	"aim_centered": false,
	# "hold": free aim only while the free_aim key (Alt) is held; "always": the weapon is free whenever raised.
	"aim_free_mode": "hold",
	"fullscreen": false,
	# Screen treatment (see ScreenFx). post_fx is the master switch, also on F8.
	# Defaults follow the art direction (decision D8, Documentation/ArtDirection/
	# LIGHTING_STANDARDS.md section 7): native resolution, light grain, no PSX effects.
	"post_fx": true,
	"render_scale": 1.0,
	"blocky_upscale": false,
	# Upscaler for a 3D view below native scale, and the anti-aliased FSR 2.2 choice (see ScreenFx.UPSCALERS).
	"upscaler": 0,
	"sharpen": 0.0,
	"grain": 0.15,
	"dither": 0.0,
	# PSX effects (addons/psx, shaders/psx.gdshaderinc); psx is their master switch.
	"psx": false,
	"psx_wobble": 0.5,
	"psx_affine": 0.6,
	"psx_texels": true,
	"scanlines": 0.0,
	"flicker": 1.0,
	"haze": true,
	# Experimental Hunyuan3D weapons (assets/weapons_hd); applies to weapons built after the change.
	"hd_weapons": false,
	# Bunker build mode: draw the construction grid (snapping is a separate toggle).
	"build_grid_visible": true,
}

## Version of the saved settings. Raise it with a step in migrate_settings when a
## default changes that saved files must not keep.
const SETTINGS_VERSION := 2
## Version 2 (art direction D8): saved files from before it hold the PSX-era screen
## treatment as values, not choices, so these return to their new defaults.
const D8_RESET := ["render_scale", "sharpen", "grain", "dither", "psx", "blocky_upscale", "scanlines"]

var main: Node = null
## Set while a raid scene is live.
var raid: Node = null
var paused := false

const ACTIONS := {
	"move_forward": [KEY_W], "move_back": [KEY_S], "move_left": [KEY_A], "move_right": [KEY_D],
	"sprint": [KEY_SHIFT], "crouch": [KEY_C, KEY_CTRL], "jump": [KEY_SPACE],
	"interact": [KEY_F], "reload": [KEY_R], "cycle_ammo": [KEY_T],
	"weapon_primary": [KEY_1], "weapon_secondary": [KEY_2], "holster": [KEY_3],
	"tablet": [KEY_F5], "tablet_close": [KEY_ESCAPE], "field_quick": [KEY_4],
	"field_medical": [KEY_F1], "field_operations": [KEY_F2],
	"drop_carry": [KEY_G], "inventory": [KEY_TAB, KEY_I], "map": [KEY_M],
	"debug_ai": [KEY_F3], "pause": [KEY_ESCAPE], "rotate_item": [KEY_R], "flashlight": [KEY_L],
	"helix_1": [KEY_Q], "helix_2": [KEY_E], "helix_3": [KEY_X], "melee": [KEY_V],
	"prone": [KEY_Z], "dive": [KEY_B], "dpm_debug": [KEY_F4], "view_toggle": [KEY_H],
	"post_fx": [KEY_F8], "low_ready": [KEY_COMMA], "aim_debug": [KEY_F6],
	"optic_mode": [KEY_N], "optic_power": [KEY_O], "inspect_weapon": [KEY_J], "weapon_device": [KEY_P],
	"hold_breath": [KEY_SHIFT], "free_aim": [KEY_ALT],
	"survey_glasses": [KEY_PERIOD],
	# Bunker build mode (BuildMode). B was taken by dive, so building uses U and keys that do nothing in the safe bunker.
	"build_toggle": [KEY_U], "build_catalog": [KEY_TAB], "build_grid": [KEY_Y], "build_surface_snap": [KEY_K],
	"build_relocate": [KEY_R], "build_manage": [KEY_E], "build_dismantle": [KEY_DELETE], "build_reset": [KEY_BACKSPACE],
	"build_grid_show": [KEY_G], "build_grid_size": [KEY_BRACKETRIGHT],
	# Driving. Read only while at the wheel, so they share keys with movement.
	"vehicle_throttle": [KEY_W], "vehicle_brake": [KEY_S], "vehicle_left": [KEY_A], "vehicle_right": [KEY_D],
	"vehicle_handbrake": [KEY_SPACE], "vehicle_ignition": [KEY_K],
	"vehicle_lights": [KEY_L], "vehicle_seat_next": [KEY_C], "vehicle_horn": [KEY_ENTER],
}
const MOUSE_ACTIONS := {"fire": MOUSE_BUTTON_LEFT, "aim": MOUSE_BUTTON_RIGHT,
	"scope_zoom_in": MOUSE_BUTTON_WHEEL_UP, "scope_zoom_out": MOUSE_BUTTON_WHEEL_DOWN}
## Gamepad bindings. HELIX adaptations sit on the shoulders so they can be fired
## without letting go of the sticks. (Stick movement/look is not implemented yet.)
const JOY_ACTIONS := {
	"helix_1": JOY_BUTTON_LEFT_SHOULDER, "helix_2": JOY_BUTTON_RIGHT_SHOULDER, "helix_3": JOY_BUTTON_Y,
	"melee": JOY_BUTTON_RIGHT_STICK,
}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_input()
	get_tree().node_added.connect(Graphics.on_node_added)
	settings.merge(Graphics.DEFAULTS)
	load_settings()

func _setup_input() -> void:
	for a in ACTIONS:
		if not InputMap.has_action(a):
			InputMap.add_action(a)
		for k in ACTIONS[a]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(a, ev)
	for a in MOUSE_ACTIONS:
		if not InputMap.has_action(a):
			InputMap.add_action(a)
		var mb := InputEventMouseButton.new()
		mb.button_index = MOUSE_ACTIONS[a]
		InputMap.action_add_event(a, mb)
	for a in JOY_ACTIONS:
		if not InputMap.has_action(a):
			InputMap.add_action(a)
		var jb := InputEventJoypadButton.new()
		jb.button_index = JOY_ACTIONS[a]
		InputMap.action_add_event(a, jb)

func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		var migrated := migrate_settings(cfg)
		for k in settings:
			settings[k] = cfg.get_value("settings", k, settings[k])
		if migrated:
			save_settings()
	apply_settings()

## Brings a loaded settings file up to SETTINGS_VERSION in place; true if it changed.
func migrate_settings(cfg: ConfigFile) -> bool:
	var from := int(cfg.get_value("meta", "version", 1))
	if from >= SETTINGS_VERSION:
		return false
	if from < 2:
		for k: String in D8_RESET:
			if cfg.has_section_key("settings", k):
				cfg.erase_section_key("settings", k)
	cfg.set_value("meta", "version", SETTINGS_VERSION)
	return true

func save_settings() -> void:
	var cfg := ConfigFile.new()
	for k in settings:
		cfg.set_value("settings", k, settings[k])
	cfg.set_value("meta", "version", SETTINGS_VERSION)
	cfg.save(SETTINGS_PATH)

func apply_settings() -> void:
	WeaponModels.hd = bool(settings.hd_weapons)
	Sfx.set_volume("Master", settings.master_volume)
	Sfx.set_volume("SFX", settings.sfx_volume)
	Sfx.set_volume("Ambience", settings.ambience_volume)
	if DisplayServer.get_name() != "headless":
		var want := DisplayServer.WINDOW_MODE_FULLSCREEN if settings.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != want and not (want == DisplayServer.WINDOW_MODE_WINDOWED and DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_MAXIMIZED):
			DisplayServer.window_set_mode(want)
	Graphics.apply(get_tree())
	settings_changed.emit()

func set_setting(k: String, v) -> void:
	set_settings({k: v})

## Changes several settings at once.
func set_settings(values: Dictionary) -> void:
	settings.merge(values, true)
	apply_settings()
	save_settings()

# ------------------------------------------------------------------ flow

func goto_menu() -> void:
	if main:
		main.show_screen("menu")

func goto_hub(tab := "") -> void:
	if main:
		main.show_screen("hub", {"tab": tab})

## Deploys into the zone with the current Profile loadout.
func deploy(conditions: Dictionary) -> void:
	if not Raid.is_zone_active(String(conditions.get("zone", ""))):
		return
	if main:
		main.show_screen("raid", {"conditions": conditions})

func finish_raid(result: Dictionary) -> void:
	Profile.apply_raid_result(result)
	if main:
		main.show_screen("results", {"result": result})

func set_mouse_captured(on: bool) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if on else Input.MOUSE_MODE_VISIBLE
