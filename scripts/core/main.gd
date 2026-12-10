extends Node
## Persistent root. Swaps between menu, hub, raid and results screens.

var current: Node = null
var loading: CanvasLayer = null
var ui_layer: CanvasLayer

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Game.main = self
	get_window().title = "Last Haul"
	UITheme.apply_root(get_window())
	ui_layer = CanvasLayer.new()
	ui_layer.name = "UI"
	add_child(ui_layer)
	if OS.is_debug_build():
		add_child(DevConsole.new())
	show_screen("menu")

func show_screen(screen: String, args := {}) -> void:
	get_tree().paused = false
	if current:
		current.queue_free()
		current = null
	if loading:
		loading.queue_free()
		loading = null
	Game.set_mouse_captured(false)
	match screen:
		"menu":
			current = load("res://scripts/ui/main_menu.gd").new()
		"creator":
			current = load("res://scripts/ui/character_creator.gd").new()
		"hub":
			current = load("res://scripts/world/bunker_hub.gd").new()
			current.initial_tab = args.get("tab", "")
		"results":
			current = load("res://scripts/ui/results.gd").new()
			current.result = args.get("result", {})
		"raid":
			_show_loading(args.get("conditions", {}))
			var r := Raid.new()
			r.process_mode = Node.PROCESS_MODE_PAUSABLE
			r.setup(args.get("conditions", {}))
			r.staged = true
			var bar: ProgressBar = loading.find_child("Bar", true, false)
			var stage: Label = loading.find_child("Stage", true, false)
			r.load_progress.connect(func(fraction: float, text: String):
				bar.value = fraction
				stage.text = "%s... %d%%" % [text, int(fraction * 100.0)])
			r.ready_to_play.connect(func():
				if loading:
					loading.queue_free()
					loading = null)
			current = r
	if current is Control:
		ui_layer.add_child(current)
	else:
		add_child(current)

func _show_loading(cond: Dictionary) -> void:
	loading = CanvasLayer.new()
	loading.layer = 50
	var bg := UITheme.backdrop()
	loading.add_child(bg)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	v.position = Vector2(-460, -60)
	v.custom_minimum_size = Vector2(920, 0)
	loading.add_child(v)
	var zone_title: String = Raid.zone_title(String(cond.get("zone", "perimeter")))
	v.add_child(UITheme.label("DEPLOYING: " + zone_title.to_upper(), 26, UITheme.ACCENT, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UITheme.label("Raid %d · population %s · %s · %s" % [int(cond.get("raid_no", 0)), cond.get("population", "?"), cond.get("time", "day"), String(cond.get("climate", {}).get("name", cond.get("weather", "clear")))], 15, UITheme.DIM, HORIZONTAL_ALIGNMENT_CENTER))
	if cond.get("population") != "none":
		v.add_child(UITheme.label("Infected hunt by sound. Gunfire, doors, machinery and sprinting all carry.", 14, UITheme.TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	var bar := ProgressBar.new()
	bar.name = "Bar"
	bar.max_value = 1.0
	bar.step = 0.0
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 24)
	bar.add_theme_stylebox_override("fill", UITheme.fill_box(UITheme.ACCENT))
	v.add_child(bar)
	var stage := UITheme.label("", 15, UITheme.DIM, HORIZONTAL_ALIGNMENT_CENTER)
	stage.name = "Stage"
	v.add_child(stage)
	add_child(loading)
