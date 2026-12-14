extends Node
## Copied to the private review project only. No changes to the game's start scene.

const ORDER := [
	"rifle_m4_carbine", "rifle_m16_service", "rifle_galil", "rifle_rem700",
	"pistol_p9", "shotgun_farmhand", "smg_hornet", "smg_vektor_m45",
	"rifle_ak47", "rifle_parallax"
]

var raid: Raid
var index := 0
var night := false
var caption: Label
var tint: ColorRect
var ready_for_input := false

func _ready() -> void:
	var options := OS.get_cmdline_user_args()
	var checking := options.has("check")
	var low := options.has("low")
	if not ProjectSettings.get_setting("application/config/name").begins_with("Last Haul Atelier"):
		push_error("The review launcher requires the private project")
		get_tree().quit(1)
		return
	Profile.save_path = "user://atelier_preview.json"
	Profile.new_profile()
	Game.settings.merge(Graphics.PRESETS.Low if low else Graphics.PRESETS.High, true)
	Game.settings.merge({"hd_weapons": false, "psx": false, "grain": 0.0, "blocky_upscale": false}, true)
	Graphics.apply(get_tree())
	ScreenFx.apply()
	_preview(0)
	raid = Raid.new()
	var conditions := Raid.roll_conditions(1, [], "woodlands")
	var climate := Climate.roll(1, "day")
	climate.start_hour = 9.5
	climate.precip = ""
	conditions.merge({"insertion": "woodlands_northwest", "time": "day", "weather": "clear", "climate": climate}, true)
	raid.setup(conditions)
	add_child(raid)
	while not raid.started:
		await get_tree().process_frame
	raid.zone.get_node("DayCycle").set_process(false)
	raid.zone.light_for_hour(9.5)
	_station()
	_bar()
	_refresh()
	if checking:
		await _check(options)
		return
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	ready_for_input = true


func _preview(which: int) -> void:
	index = wrapi(which, 0, ORDER.size())
	for slot in ["primary", "secondary"]:
		Profile.loadout.unequip(slot)
	var entry := ItemStack.create(ORDER[index])
	var restored := ItemStack.from_dict(JSON.parse_string(JSON.stringify(entry.to_dict())))
	Profile.loadout.equip(ItemDB.weapon(entry.id).slot, restored)
	if raid and raid.started:
		raid.player.weapons.equip_initial()
		_refresh()


func _station() -> void:
	var door := Vector3(-203.89, 374.42, -2243.3)
	raid.zone.terrain._ensure_solid(door, 1, 100)
	raid.player.global_position = door
	raid.player.velocity = Vector3.ZERO
	raid.player._yaw = PI
	raid.player._pitch = 0.0


func _bar() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 115
	add_child(layer)
	var screen := Control.new()
	layer.add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := MarginContainer.new()
	screen.add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	box.offset_left = -14
	box.offset_right = -14
	box.offset_top = 10
	box.offset_bottom = 10
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tint = ColorRect.new()
	tint.color = Color(0.036, 0.066, 0.065, .92)
	tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(tint)
	caption = Label.new()
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_color_override("font_color", Color("#f0e6ca"))
	caption.add_theme_font_size_override("font_size", 14)
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(caption)


func _refresh() -> void:
	var name_text: String = ItemDB.get_def(ORDER[index]).name
	caption.text = "   %02d / %02d     %s   \n   PgUp / PgDn  Browse     Home  Doorway     F6  Light   " % [index + 1, ORDER.size(), name_text]
	print("ATELIER ", ORDER[index])


func _input(event: InputEvent) -> void:
	if not ready_for_input or not event is InputEventKey or not event.pressed or event.echo:
		return
	if raid.player.tablet_active or get_tree().paused:
		return
	if _browse(event.keycode):
		get_viewport().set_input_as_handled()


func _browse(key: Key) -> bool:
	match key:
		KEY_PAGEDOWN: _preview(index + 1)
		KEY_PAGEUP: _preview(index - 1)
		KEY_HOME: _station()
		KEY_F6:
			night = not night
			raid.zone.light_for_hour(22.0 if night else 9.5)
		_:
			return false
	return true


func _check(options: PackedStringArray) -> void:
	var target := options.find("check")+1
	var folder := options[target] if target < options.size() else ""
	var images := DisplayServer.get_name() != "headless" and folder.is_absolute_path()
	if images:
		DirAccess.make_dir_recursive_absolute(folder)
	for i in ORDER.size():
		if i > 0:
			_browse(KEY_PAGEDOWN)
		await get_tree().create_timer(1.8 if i == 0 else 1.25).timeout
		var state := raid.player.weapons
		if not state.stack or state.stack.id != ORDER[i] or not state.model.is_visible_in_tree():
			push_error("Wrong model in review carousel")
			get_tree().quit(1)
			return
		if images:
			await RenderingServer.frame_post_draw
			if not get_viewport().get_visible_rect().encloses(caption.get_global_rect()):
				push_error("Review controls escaped the visible area")
				get_tree().quit(1)
				return
			if get_viewport().get_texture().get_image().save_jpg(folder.path_join(ORDER[i]+".jpg"), .96) != OK:
				get_tree().quit(1)
				return
	_browse(KEY_PAGEDOWN)
	_browse(KEY_PAGEUP)
	_browse(KEY_PAGEDOWN)
	_browse(KEY_HOME)
	_browse(KEY_F6)
	await get_tree().create_timer(1.0).timeout
	if images:
		await RenderingServer.frame_post_draw
		if get_viewport().get_texture().get_image().save_jpg(folder.path_join("evening.jpg"), .96) != OK:
			get_tree().quit(1)
			return
	_browse(KEY_F6)
	if raid.player.weapons.stack.id != ORDER[0] or not raid.player.is_on_floor():
		push_error("Carousel did not return to the first model on solid ground")
		get_tree().quit(1)
		return
	print("ATELIER verified ", ORDER.size())
	get_tree().quit()
