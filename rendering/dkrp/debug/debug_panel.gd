extends CanvasLayer

const Settings := preload("res://rendering/dkrp/dkrp_settings.gd")
const PROFILE_PATH := "user://dkrp_custom.tres"
const MODES := ["Final composite", "Original", "Kuwahara only", "Dithering only",
	"Tensor orientation", "Depth protection", "Normal protection", "Luminance protection",
	"Distance protection", "Combined protection", "Filter radius", "Reconstruction weights"]
const CONTROLS := {
	"kuwahara_blend": [0.0, 1.0], "anisotropy_strength": [0.0, 1.0],
	"variance_weighting": [0.0, 1.0], "radius_scale": [0.5, 2.0],
	"minimum_feature_size": [0.0, 4.0], "reconstruction_strength": [0.0, 1.0],
	"edge_preservation": [0.0, 1.0], "depth_rejection": [0.0, 1.0],
	"normal_rejection": [0.0, 1.0], "low_light_protection": [0.0, 1.0],
	"distance_protection": [0.0, 1.0], "weapon_protection": [0.0, 1.0],
	"optic_protection": [0.0, 1.0], "dithering_intensity": [0.0, 1.0],
	"tonal_quantization": [0.0, 1.0], "shadow_falloff": [0.0, 0.35],
	"highlight_falloff": [0.55, 1.0], "pattern_scale": [1.0, 4.0],
}

var preview: Node
var _body: VBoxContainer
var _controls: Dictionary
var _enabled: CheckButton
var _quality: OptionButton
var _pattern: OptionButton
var _status: Label
var _gpu: Label
var _split: HSlider

func _ready() -> void:
	layer = 12
	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	panel.offset_left = -330
	panel.offset_right = -12
	panel.offset_top = 36
	panel.offset_bottom = -12
	add_child(panel)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_body)
	_status = Label.new()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.text = "F5 graphics · F6 panel / mouse · F7 effect"
	if not preview.effect.supported():
		_status.text = "Forward+ RenderingDevice unavailable"
	_body.add_child(_status)
	_enabled = CheckButton.new()
	_enabled.text = "Dithered Impressionism"
	_enabled.toggled.connect(func(on: bool):
		preview.profile.enabled = on
		preview.update_effect())
	_body.add_child(_enabled)
	_quality = _choice(Settings.PRESETS, func(index: int):
		preview.profile.quality = index
		preview.update_effect())
	_choice(MODES, func(index: int):
		preview.debug_mode = index
		preview.update_effect())
	_split = _slider("Before / after split", 0.0, 1.0, 0.01, func(value: float):
		preview.split = value
		preview.update_effect())
	_choice(preview.LIGHTING, preview.set_lighting)
	var views: Array = preview.LAB_VIEWS.keys() if preview.gallery else preview.VIEWS.keys()
	var camera := _choice(views, preview.go_to_view)
	camera.selected = -1
	_choice(preview.OPTICS, preview.equip_optic)
	var sizes := [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(2560, 1440), Vector2i(3840, 2160)]
	var resolution := _choice(["1280 × 720", "1920 × 1080", "2560 × 1440", "3840 × 2160"],
		func(index: int): get_window().size = sizes[index])
	resolution.selected = -1
	_pattern = _choice(["Bayer 4×4", "Bayer 8×8", "Blue noise", "Hybrid"], func(index: int):
		preview.profile.dithering_mode = index
		preview.update_effect())
	for key: String in CONTROLS:
		var bounds: Array = CONTROLS[key]
		var integer := key == "pattern_scale"
		_controls[key] = _slider(key.capitalize(), bounds[0], bounds[1], 1.0 if integer else 0.01,
			func(value: float):
				preview.profile.set(key, int(value) if integer else value)
				preview.update_effect())
	_button("Reset profile", func():
		preview.profile = preview.Defaults.duplicate()
		preview.debug_mode = 0
		preview.split = 0.0
		refresh()
		preview.update_effect())
	_button("Save custom profile", func():
		var error := ResourceSaver.save(preview.profile, PROFILE_PATH)
		_status.text = "Saved " + PROFILE_PATH if error == OK else error_string(error))
	_button("Load custom profile", func():
		if not ResourceLoader.exists(PROFILE_PATH):
			_status.text = "Save a custom profile first"
			return
		var saved := ResourceLoader.load(PROFILE_PATH, "", ResourceLoader.CACHE_MODE_IGNORE) as Settings
		if saved == null:
			_status.text = "Invalid DKRP profile"
			return
		preview.profile = saved
		refresh()
		preview.update_effect()
		_status.text = "Loaded custom profile")
	_button("Capture PNG", _capture)
	_gpu = Label.new()
	_body.add_child(_gpu)
	var timer := Timer.new()
	timer.wait_time = 0.4
	timer.autostart = true
	timer.timeout.connect(_update_timings)
	add_child(timer)
	refresh()
	hide()

func _choice(values: Array, callback: Callable) -> OptionButton:
	var control := OptionButton.new()
	for item in values:
		control.add_item(str(item).replace("_", " ").capitalize() if str(item).contains("_") else str(item))
	control.item_selected.connect(callback)
	_body.add_child(control)
	return control

func _slider(title: String, low: float, high: float, step: float, callback: Callable) -> HSlider:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.text = title
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = step
	slider.custom_minimum_size.x = 85
	row.add_child(slider)
	var value_label := Label.new()
	value_label.custom_minimum_size.x = 39
	row.add_child(value_label)
	slider.value_changed.connect(callback)
	slider.value_changed.connect(func(value: float): value_label.text = "%.2f" % value)
	slider.set_meta("value_label", value_label)
	_body.add_child(row)
	return slider

func _button(title: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = title
	button.pressed.connect(callback)
	_body.add_child(button)

func refresh() -> void:
	_enabled.set_pressed_no_signal(preview.profile.enabled)
	_quality.select(preview.profile.quality)
	_pattern.select(preview.profile.dithering_mode)
	_split.set_value_no_signal(preview.split)
	_split.get_meta("value_label").text = "%.2f" % _split.value
	for key: String in _controls:
		var slider: HSlider = _controls[key]
		slider.set_value_no_signal(preview.profile.get(key))
		slider.get_meta("value_label").text = "%.2f" % slider.value

func _update_timings() -> void:
	var sample: Dictionary = preview.effect.timings()
	if not preview.effect.enabled or sample.is_empty():
		_gpu.text = "DKRP bypasses MSAA" if get_viewport().msaa_3d != Viewport.MSAA_DISABLED else "GPU timings unavailable while bypassed"
		return
	_gpu.text = "Tensor %.2f ms · Kuwahara %.2f ms\nReconstruct %.2f ms · Total %.2f ms\nViewport %s · FPS %d" % [
		sample.tensor_ms, sample.kuwahara_ms, sample.reconstruction_ms, sample.total_ms,
		"%d × %d" % [sample.internal_width, sample.internal_height], Engine.get_frames_per_second()]

func _capture() -> void:
	hide()
	await RenderingServer.frame_post_draw
	var path := "user://dkrp_%d.png" % Time.get_ticks_msec()
	var error := get_viewport().get_texture().get_image().save_png(path)
	show()
	_status.text = ProjectSettings.globalize_path(path) if error == OK else error_string(error)
