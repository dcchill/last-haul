extends Node
## Application flow, input map and settings. Screens are swapped under the
## persistent Main node: menu -> hub -> raid -> results -> hub.

signal settings_changed

const SETTINGS_PATH := "user://settings.cfg"

var settings := {
	"mouse_sensitivity": 0.12,
	"fov": 80.0,
	"master_volume": 0.8,
	"sfx_volume": 1.0,
	"ambience_volume": 0.8,
	"head_bob": true,
	"fullscreen": false,
}

var main: Node = null
## Set while a raid scene is live.
var raid: Node = null
var paused := false

const ACTIONS := {
	"move_forward": [KEY_W], "move_back": [KEY_S], "move_left": [KEY_A], "move_right": [KEY_D],
	"sprint": [KEY_SHIFT], "crouch": [KEY_C, KEY_CTRL], "jump": [KEY_SPACE],
	"interact": [KEY_F], "reload": [KEY_R], "cycle_ammo": [KEY_T],
	"weapon_primary": [KEY_1], "weapon_secondary": [KEY_2], "holster": [KEY_3],
	"use_bandage": [KEY_4], "use_medkit": [KEY_5], "use_treatment": [KEY_6],
	"drop_carry": [KEY_G], "inventory": [KEY_TAB, KEY_I], "map": [KEY_M],
	"debug_ai": [KEY_F3], "pause": [KEY_ESCAPE], "rotate_item": [KEY_R], "flashlight": [KEY_L],
}
const MOUSE_ACTIONS := {"fire": MOUSE_BUTTON_LEFT, "aim": MOUSE_BUTTON_RIGHT}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_input()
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

func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		for k in settings:
			settings[k] = cfg.get_value("settings", k, settings[k])
	apply_settings()

func save_settings() -> void:
	var cfg := ConfigFile.new()
	for k in settings:
		cfg.set_value("settings", k, settings[k])
	cfg.save(SETTINGS_PATH)

func apply_settings() -> void:
	Sfx.set_volume("Master", settings.master_volume)
	Sfx.set_volume("SFX", settings.sfx_volume)
	Sfx.set_volume("Ambience", settings.ambience_volume)
	if DisplayServer.get_name() != "headless":
		var want := DisplayServer.WINDOW_MODE_FULLSCREEN if settings.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != want and not (want == DisplayServer.WINDOW_MODE_WINDOWED and DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_MAXIMIZED):
			DisplayServer.window_set_mode(want)
	settings_changed.emit()

func set_setting(k: String, v) -> void:
	settings[k] = v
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
	if main:
		main.show_screen("raid", {"conditions": conditions})

func finish_raid(result: Dictionary) -> void:
	Profile.apply_raid_result(result)
	if main:
		main.show_screen("results", {"result": result})

func set_mouse_captured(on: bool) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if on else Input.MOUSE_MODE_VISIBLE
