extends Node
## Application flow, input map and settings. Screens are swapped under the
## persistent Main node: menu -> hub -> raid -> results -> hub.

signal settings_changed

const SETTINGS_PATH := "user://settings.cfg"

var settings := {
	"ui_reduce_motion": false,
	"ui_scale": 1.0,
	"tablet_zoom": 1.0,
	"toggle_sprint": false,
	"ui_scanlines": true,
	"ui_distortion": true,
	"ui_quality": 2,
	"mouse_sensitivity": 0.12,
	"fov": 80.0,
	"start_third_person": true,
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
	# Exclusive fullscreen takes the display (lower latency, can be faster); off is borderless.
	"fullscreen_exclusive": false,
	# Brightness calibration: a gamma on the screen treatment (ScreenFx); 1 is as authored.
	"brightness": 1.0,
	# Frame rate and frame time in the top corner.
	"show_fps": false,
	# Screen treatment (see ScreenFx). post_fx is the master switch, also on F8.
	# Defaults follow the art direction (decision D8, Documentation/ArtDirection/
	# LIGHTING_STANDARDS.md section 7): native resolution, light grain, no PSX effects.
	"post_fx": true,
	"render_scale": 1.0,
	"blocky_upscale": false,
	# Upscaler for a 3D view below native scale, and the anti-aliased FSR 2.2 choice (see ScreenFx.UPSCALERS).
	"upscaler": 0,
	# DLSS mode while the upscaler is DLSS (ScreenFx.DLSS_MODES; 2 = Quality).
	"dlss_quality": 2,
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
	# Aircraft. "simple" flies by direction: WASD move, Space and Ctrl climb and descend, Q and E
	# turn and the mouse is the camera. "classic" flies the collective, cyclic and pedals; there
	# the mouse flies the cyclic unless free-look is held (aircraft_mouse_cyclic off: it only
	# looks). Stability is the classic scheme's default assist on boarding.
	"aircraft_controls": "simple",
	"aircraft_mouse_cyclic": true,
	"aircraft_mouse_sens": 1.0,
	"aircraft_invert_pitch": false,
	"aircraft_stability_default": true,
	"aircraft_hud_scale": 1.0,
	"aircraft_hud_contrast": false,
	# Remapped controls: action -> "key:<physical keycode>", "mouse:<button>" or "joy:<button>".
	# Only the action's events of that kind are replaced.
	"bindings": {},
}

## Version of the saved settings. Raise it with a step in migrate_settings when a
## default changes that saved files must not keep.
const SETTINGS_VERSION := 3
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
	"shoulder_swap": [KEY_CAPSLOCK], "magnify_in": [KEY_EQUAL], "magnify_out": [KEY_MINUS],
	"post_fx": [KEY_F8], "low_ready": [KEY_COMMA], "aim_debug": [KEY_F6],
	"optic_mode": [KEY_N], "optic_power": [KEY_O], "inspect_weapon": [KEY_J], "weapon_device": [KEY_P],
	"ar_reticle": [KEY_SEMICOLON], "ar_color": [KEY_APOSTROPHE], "ar_auto": [KEY_BRACKETLEFT], "ar_labels": [KEY_BRACKETRIGHT],
	"toggle_riser": [KEY_BACKSLASH],
	"hold_breath": [KEY_SHIFT], "free_aim": [KEY_ALT],
	"survey_glasses": [KEY_PERIOD], "helmet_thermal": [KEY_Y],
	# Bunker build mode (BuildMode). B was taken by dive, so building uses U and keys that do nothing in the safe bunker.
	"build_toggle": [KEY_U], "build_catalog": [KEY_TAB], "build_grid": [KEY_Y], "build_surface_snap": [KEY_K],
	"build_relocate": [KEY_R], "build_manage": [KEY_E], "build_dismantle": [KEY_DELETE], "build_reset": [KEY_BACKSPACE],
	"build_grid_show": [KEY_G], "build_grid_size": [KEY_BRACKETRIGHT],
	# Driving. Read only while at the wheel, so they share keys with movement.
	"vehicle_throttle": [KEY_W], "vehicle_brake": [KEY_S], "vehicle_left": [KEY_A], "vehicle_right": [KEY_D],
	"vehicle_handbrake": [KEY_SPACE], "vehicle_ignition": [KEY_K],
	"vehicle_lights": [KEY_L], "vehicle_seat_next": [KEY_C], "vehicle_horn": [KEY_ENTER],
	# Flying. Read only in an aircraft seat, so they share keys with walking. W, S, A and D move
	# the aircraft (the simple scheme) or tilt the cyclic (classic); Space and Ctrl climb and
	# descend; Q and E turn the nose. The arrow keys repeat W, S, A and D.
	"aircraft_climb": [KEY_SPACE], "aircraft_descend": [KEY_CTRL], "aircraft_yaw_left": [KEY_Q], "aircraft_yaw_right": [KEY_E],
	"aircraft_pitch_down": [KEY_W, KEY_UP], "aircraft_pitch_up": [KEY_S, KEY_DOWN],
	"aircraft_roll_left": [KEY_A, KEY_LEFT], "aircraft_roll_right": [KEY_D, KEY_RIGHT],
	"aircraft_engine": [KEY_K], "aircraft_stability": [KEY_Z], "aircraft_hover": [KEY_B],
	"aircraft_searchlight": [KEY_L], "aircraft_free_look": [KEY_ALT], "aircraft_seat_next": [KEY_C],
	"aircraft_select_gun": [KEY_1], "aircraft_select_rocket": [KEY_2],
	"aircraft_flare": [KEY_X],
}
const MOUSE_ACTIONS := {"fire": MOUSE_BUTTON_LEFT, "aim": MOUSE_BUTTON_RIGHT,
	"scope_zoom_in": MOUSE_BUTTON_WHEEL_UP, "scope_zoom_out": MOUSE_BUTTON_WHEEL_DOWN,
	"aircraft_fire_gun": MOUSE_BUTTON_LEFT, "aircraft_mouse_aim": MOUSE_BUTTON_RIGHT}
## Gamepad bindings. HELIX adaptations sit on the shoulders so they can be fired
## without letting go of the sticks. (Stick movement/look on foot is not implemented yet.)
const JOY_ACTIONS := {
	"helix_1": JOY_BUTTON_LEFT_SHOULDER, "helix_2": JOY_BUTTON_RIGHT_SHOULDER, "helix_3": JOY_BUTTON_Y,
	"melee": JOY_BUTTON_RIGHT_STICK,
	"interact": JOY_BUTTON_X, "view_toggle": JOY_BUTTON_DPAD_DOWN,
	"aircraft_engine": JOY_BUTTON_BACK, "aircraft_stability": JOY_BUTTON_LEFT_STICK,
	"aircraft_hover": JOY_BUTTON_A, "aircraft_searchlight": JOY_BUTTON_DPAD_UP,
	"aircraft_free_look": JOY_BUTTON_B, "aircraft_seat_next": JOY_BUTTON_DPAD_RIGHT,
	"aircraft_flare": JOY_BUTTON_DPAD_LEFT,
}
## Gamepad sticks and triggers: action -> [axis, direction]. Flying only: the left stick moves
## (or tilts the cyclic), the right stick climbs, descends and turns, the triggers fire.
const JOY_AXES := {
	"aircraft_pitch_down": [JOY_AXIS_LEFT_Y, -1.0], "aircraft_pitch_up": [JOY_AXIS_LEFT_Y, 1.0],
	"aircraft_roll_left": [JOY_AXIS_LEFT_X, -1.0], "aircraft_roll_right": [JOY_AXIS_LEFT_X, 1.0],
	"aircraft_climb": [JOY_AXIS_RIGHT_Y, -1.0], "aircraft_descend": [JOY_AXIS_RIGHT_Y, 1.0],
	"aircraft_yaw_left": [JOY_AXIS_RIGHT_X, -1.0], "aircraft_yaw_right": [JOY_AXIS_RIGHT_X, 1.0],
	"aircraft_fire_gun": [JOY_AXIS_TRIGGER_RIGHT, 1.0], "aircraft_fire_rocket": [JOY_AXIS_TRIGGER_LEFT, 1.0],
}
## Actions the controls page lists for remapping, grouped, with their names.
const REMAPPABLE := [
	["On foot", [["move_forward","Forward"],["move_back","Back"],["move_left","Left"],["move_right","Right"],
		["jump","Jump / climb"],["crouch","Crouch / dive underwater"],["sprint","Sprint"],["prone","Prone"],["dive","Dive"],
		["flashlight","Flashlight"],["drop_carry","Drop salvage"],["helmet_thermal","Thermal visor"],["survey_glasses","Survey glasses"]]],
	["Weapons", [["fire","Fire"],["aim","Aim (hold)"],["reload","Reload / clear stoppage"],["cycle_ammo","Cycle ammunition"],
		["weapon_primary","Primary"],["weapon_secondary","Sidearm"],["holster","Holster"],["melee","Strike"],
		["free_aim","Free aim"],["hold_breath","Hold breath"],["low_ready","Low ready"],["inspect_weapon","Inspect weapon"],
		["weapon_device","Weapon devices"],["optic_mode","Optic mode"],["optic_power","Optic power"],
		["ar_reticle","AR reticle"],["ar_color","AR color"],["ar_auto","AR auto brightness"],["ar_labels","AR labels"],
		["toggle_riser","Flip magnifier / toggle riser"],
		["scope_zoom_in","Scope zoom in"],["scope_zoom_out","Scope zoom out"],["shoulder_swap", "Swap shoulder"], ["magnify_in", "Increase magnification"],
		["magnify_out", "Decrease magnification"]]],
	["HELIX", [["helix_1","Ability 1"],["helix_2","Ability 2"],["helix_3","Ability 3"]]],
	["Construction", [["build_toggle","Build mode"],["build_catalog","Catalog"],["build_manage","Manage"],["build_relocate","Move piece"],
		["build_dismantle","Dismantle"],["build_grid","Snap to grid"],["build_grid_show","Show grid"],["build_grid_size","Grid spacing"],
		["build_surface_snap","Surface snap"],["build_reset","Reset placement"]]],
	["Flying", [["aircraft_pitch_down", "Forward (nose down)"], ["aircraft_pitch_up", "Back (nose up)"],
		["aircraft_roll_left", "Left (bank left)"], ["aircraft_roll_right", "Right (bank right)"],
		["aircraft_climb", "Climb (collective up)"], ["aircraft_descend", "Descend (collective down)"],
		["aircraft_yaw_left", "Turn left (pedal)"], ["aircraft_yaw_right", "Turn right (pedal)"],
		["aircraft_fire_gun", "Fire selected weapon"], ["aircraft_fire_rocket", "Fire rockets (gamepad)"],
		["aircraft_select_gun", "Select guns"], ["aircraft_select_rocket", "Select rockets"],
		["aircraft_flare", "Deploy flare"],
		["aircraft_mouse_aim", "Mouse aim (hold)"],
		["aircraft_engine", "Engine start and stop"], ["aircraft_stability", "Stability assist"],
		["aircraft_hover", "Hover hold"], ["aircraft_searchlight", "Searchlight"],
		["aircraft_free_look", "Free-look (hold)"], ["aircraft_seat_next", "Change seat"]]],
	["Driving", [["vehicle_throttle", "Throttle"], ["vehicle_brake", "Brake"], ["vehicle_left", "Steer left"],
		["vehicle_right", "Steer right"], ["vehicle_handbrake", "Handbrake"], ["vehicle_ignition", "Ignition"],
		["vehicle_lights", "Lights"], ["vehicle_horn", "Horn"], ["vehicle_seat_next", "Change seat"]]],
	["Shared", [["rotate_item","Rotate item"],["interact", "Interact, get in and out"], ["view_toggle", "Camera view"]]],
]
const JOY_DEADZONE := 0.18

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_input()
	get_tree().node_added.connect(Graphics.on_node_added)
	settings.merge(Graphics.DEFAULTS)
	load_settings()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		Graphics.apply_focus(what == NOTIFICATION_APPLICATION_FOCUS_IN)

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
	for a in JOY_AXES:
		if not InputMap.has_action(a):
			InputMap.add_action(a)
		InputMap.action_set_deadzone(a, JOY_DEADZONE)
		var jm := InputEventJoypadMotion.new()
		jm.axis = JOY_AXES[a][0]
		jm.axis_value = JOY_AXES[a][1]
		InputMap.action_add_event(a, jm)

# ------------------------------------------------------------------ remapping

## The event a binding string stands for ("key:87", "mouse:1", "joy:0"), or null.
static func binding_event(b: String) -> InputEvent:
	var parts := b.split(":")
	if parts.size() != 2 or not parts[1].is_valid_int():
		return null
	match parts[0]:
		"key":
			var k := InputEventKey.new()
			k.physical_keycode = int(parts[1]) as Key
			return k
		"mouse":
			var m := InputEventMouseButton.new()
			m.button_index = int(parts[1]) as MouseButton
			return m
		"joy":
			var j := InputEventJoypadButton.new()
			j.button_index = int(parts[1]) as JoyButton
			return j
	return null

## The binding string for an input event, or "" for one that cannot be bound.
static func binding_of(ev: InputEvent) -> String:
	if ev is InputEventKey:
		var k := (ev as InputEventKey).physical_keycode
		if k == KEY_NONE:
			k = (ev as InputEventKey).keycode
		return "key:%d" % k if k != KEY_NONE else ""
	if ev is InputEventMouseButton:
		return "mouse:%d" % (ev as InputEventMouseButton).button_index
	if ev is InputEventJoypadButton:
		return "joy:%d" % (ev as InputEventJoypadButton).button_index
	return ""

static func _same_kind(a: InputEvent, b: InputEvent) -> bool:
	return (a is InputEventKey and b is InputEventKey) or (a is InputEventMouseButton and b is InputEventMouseButton) \
		or (a is InputEventJoypadButton and b is InputEventJoypadButton)

## Binds `action` to `binding` in place of its events of the same kind, and saves it.
func rebind(action: String, binding: String) -> bool:
	var ev := binding_event(binding)
	if ev == null or not InputMap.has_action(action):
		return false
	var over: Dictionary = (settings.bindings as Dictionary).duplicate()
	var list: Array = over.get(action, [])
	list = list.filter(func(s): return not _same_kind(binding_event(String(s)), ev))
	list.append(binding)
	over[action] = list
	set_setting("bindings", over)
	return true

## Back to the bindings in code, for one action or ("" ) all of them.
func reset_bindings(action := "") -> void:
	var over: Dictionary = (settings.bindings as Dictionary).duplicate()
	if action == "":
		over.clear()
	else:
		over.erase(action)
	set_setting("bindings", over)

## Rebuilds the input map's button events from the code defaults plus saved overrides.
func _apply_bindings() -> void:
	var over: Dictionary = settings.get("bindings", {})
	for a in _bound_actions():
		for ev in InputMap.action_get_events(a):
			if ev is InputEventKey or ev is InputEventMouseButton or ev is InputEventJoypadButton:
				InputMap.action_erase_event(a, ev)
		var events: Array = _default_events(a)
		for s in over.get(a, []):
			var ev := binding_event(String(s))
			if ev == null:
				continue
			events = events.filter(func(d): return not _same_kind(d, ev))
		for s in over.get(a, []):
			var ev := binding_event(String(s))
			if ev != null:
				events.append(ev)
		for ev in events:
			InputMap.action_add_event(a, ev)

func action_title(id: String) -> String:
	for group in REMAPPABLE:
		for row in group[1]:
			if row[0] == id:
				return row[1]
	return id.capitalize()

func _context(id: String) -> String:
	if id == "build_toggle":
		return "shared"
	for prefix in ["vehicle_", "aircraft_", "build_"]:
		if id.begins_with(prefix):
			return prefix
	if id in ["interact","view_toggle","pause","post_fx","debug_ai","dpm_debug","aim_debug","build_toggle"] or id in preload("res://scripts/field_os/store.gd").BINDINGS:
		return "shared"
	return "foot"

func binding_conflict(id: String, event: InputEvent) -> String:
	if event is InputEventKey and event.physical_keycode in [DevConsole.TOGGLE_KEY,KEY_F9,KEY_F10,KEY_5,KEY_6]:
		return "Reserved for console or squad controls"
	if event is InputEventKey and event.physical_keycode == KEY_U and not id.begins_with("build_"):
		return "Reserved for squad carry"
	var context := _context(id)
	for other in _bound_actions():
		if other == id or not InputMap.event_is_action(event,other):
			continue
		if [id,other] in [["hold_breath","sprint"],["sprint","hold_breath"],["reload","rotate_item"],["rotate_item","reload"],
				["build_catalog","inventory"],["inventory","build_catalog"],["tablet_close","pause"]]:
			continue
		if context == _context(other) or context == "shared" or _context(other) == "shared":
			return "Already assigned to " + action_title(other)
	return ""

func _bound_actions() -> Array:
	var all := {}
	for d in [ACTIONS, MOUSE_ACTIONS, JOY_ACTIONS, JOY_AXES]:
		for a in d:
			all[a] = true
	return all.keys()

func _default_events(a: String) -> Array[InputEvent]:
	var out: Array[InputEvent] = []
	for k in ACTIONS.get(a, []):
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		out.append(ev)
	if MOUSE_ACTIONS.has(a):
		var mb := InputEventMouseButton.new()
		mb.button_index = MOUSE_ACTIONS[a]
		out.append(mb)
	if JOY_ACTIONS.has(a):
		var jb := InputEventJoypadButton.new()
		jb.button_index = JOY_ACTIONS[a]
		out.append(jb)
	return out

## What a player would press for `action`, for prompts and the controls page.
func key_hint(action: String) -> String:
	return binding_label(action).get_slice(" / ", 0)

func binding_label(action: String, include_pad := false) -> String:
	var names: Array[String] = []
	if not InputMap.has_action(action):
		return "?"
	for ev in InputMap.action_get_events(action):
		if ev is InputEventKey:
			var k := (ev as InputEventKey).physical_keycode
			names.append(OS.get_keycode_string(DisplayServer.keyboard_get_keycode_from_physical(k) if DisplayServer.get_name() != "headless" else k))
		elif ev is InputEventMouseButton:
			names.append({MOUSE_BUTTON_LEFT: "LMB", MOUSE_BUTTON_RIGHT: "RMB", MOUSE_BUTTON_MIDDLE: "MMB",
				MOUSE_BUTTON_WHEEL_UP: "Wheel up", MOUSE_BUTTON_WHEEL_DOWN: "Wheel down"}.get((ev as InputEventMouseButton).button_index, "Mouse %d" % (ev as InputEventMouseButton).button_index))
		elif include_pad and ev is InputEventJoypadButton:
			names.append("Pad " + str({JOY_BUTTON_A:"A",JOY_BUTTON_B:"B",JOY_BUTTON_X:"X",JOY_BUTTON_Y:"Y",
				JOY_BUTTON_LEFT_SHOULDER:"LB",JOY_BUTTON_RIGHT_SHOULDER:"RB",JOY_BUTTON_BACK:"Back",JOY_BUTTON_START:"Start",
				JOY_BUTTON_LEFT_STICK:"L stick",JOY_BUTTON_RIGHT_STICK:"R stick",JOY_BUTTON_DPAD_LEFT:"D-left",JOY_BUTTON_DPAD_RIGHT:"D-right",
				JOY_BUTTON_DPAD_UP:"D-up",JOY_BUTTON_DPAD_DOWN:"D-down"}.get(ev.button_index,ev.button_index)))
		elif include_pad and ev is InputEventJoypadMotion:
			var axes := {JOY_AXIS_LEFT_X:"L stick X",JOY_AXIS_LEFT_Y:"L stick Y",JOY_AXIS_RIGHT_X:"R stick X",JOY_AXIS_RIGHT_Y:"R stick Y",JOY_AXIS_TRIGGER_LEFT:"LT",JOY_AXIS_TRIGGER_RIGHT:"RT"}
			names.append("%s%s" % [axes.get(ev.axis,"Axis %d" % ev.axis), "+" if ev.axis_value > 0 else "−"])
	return " / ".join(names) if not names.is_empty() else "Unbound"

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
	if from < 3:
		# The flight keys changed meaning (W/S became forward and back, Space/Ctrl the collective),
		# so remaps saved for the old layout are dropped instead of fighting the new one.
		var binds: Variant = cfg.get_value("settings", "bindings", {})
		if binds is Dictionary:
			for a: String in (binds as Dictionary).keys():
				if a.begins_with("aircraft_") and a not in ["aircraft_fire_gun", "aircraft_fire_rocket"]:
					(binds as Dictionary).erase(a)
			cfg.set_value("settings", "bindings", binds)
	cfg.set_value("meta", "version", SETTINGS_VERSION)
	return true

func save_settings() -> void:
	var cfg := ConfigFile.new()
	for k in settings:
		cfg.set_value("settings", k, settings[k])
	cfg.set_value("meta", "version", SETTINGS_VERSION)
	cfg.save(SETTINGS_PATH)

func apply_settings() -> void:
	_apply_bindings()
	# Per-survivor FIELD OS shortcuts take precedence over device defaults.
	if Profile.tablet.has("prefs"):
		preload("res://scripts/field_os/store.gd").bind_keys(Profile.tablet.prefs)
	get_tree().root.content_scale_factor = clampf(float(settings.ui_scale), 0.85, 1.05)
	WeaponModels.hd = bool(settings.hd_weapons)
	Sfx.set_volume("Master", settings.master_volume)
	Sfx.set_volume("SFX", settings.sfx_volume)
	Sfx.set_volume("Ambience", settings.ambience_volume)
	if DisplayServer.get_name() != "headless":
		var full := DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN if bool(settings.fullscreen_exclusive) else DisplayServer.WINDOW_MODE_FULLSCREEN
		var want := full if settings.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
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
