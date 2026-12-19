extends Control

const LABELS := {
	"wind": "Wind",
	"forest_wind": "Forest wind through trees",
	"rain": "Rain",
	"machinery": "Distant machinery",
	"forest": "Forest",
	"interior_hum": "Interior hum",
	"birds": "Birds chirping",
	"crickets": "Night crickets",
	"fire": "Fire crackling",
	"water_drips": "Water drips",
	"underwater_bubbles": "Underwater bubbles",
	"fridge_hum": "Refrigeration hum",
}

var _now_playing: Label

func _ready() -> void:
	UITheme.apply_root(get_window())
	var background := ColorRect.new()
	background.color = UITheme.BG
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

	var panel := PanelContainer.new()
	panel.position = Vector2(24, 24)
	panel.size = Vector2(720, 440)
	panel.add_theme_stylebox_override("panel", UITheme.surface(UITheme.PANEL, UITheme.LINE, 20, 16))
	add_child(panel)

	var layout := VBoxContainer.new()
	panel.add_child(layout)
	var title := Label.new()
	title.text = "AMBIENCE PREVIEW"
	title.add_theme_font_size_override("font_size", UITheme.HEADLINE)
	layout.add_child(title)

	_now_playing = Label.new()
	layout.add_child(_now_playing)
	var grid := GridContainer.new()
	grid.columns = 3
	layout.add_child(grid)
	for key in AmbienceManager.TRACKS.keys():
		var track_name := String(key)
		var button := Button.new()
		button.text = LABELS[track_name]
		button.custom_minimum_size = Vector2(210, 44)
		button.pressed.connect(_preview_track.bind(track_name))
		grid.add_child(button)

	_preview_track("birds")

func _preview_track(track_name: String) -> void:
	_now_playing.text = "Playing: %s" % LABELS[track_name]
	AmbienceManager.play_ambience(track_name)
