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
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left=70
	row.offset_right=-70
	row.offset_top=94
	row.offset_bottom=-94
	row.add_theme_constant_override("separation",44)
	loading.add_child(row)
	var id := String(cond.get("zone",Raid.PRIMARY_ZONE))
	var map := preload("res://scripts/ui/dossier.gd").new()
	map.setup(id,320)
	row.add_child(map)
	var v := VBoxContainer.new()
	v.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	v.alignment=BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation",16)
	row.add_child(v)
	UITheme.Design.brand(v,"FIELD","DEPLOYMENT   /   %02d" % int(cond.get("raid_no",0)),map.accent,32)
	var panorama:=preload("res://scripts/ui/press.gd").horizon(id,166)
	v.add_child(panorama)
	var nameplate:=UITheme.label(Raid.zone_title(id).to_upper(),40)
	nameplate.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	v.add_child(nameplate)
	v.add_child(UITheme.wrapped("%s    /    %s    /    %s population" % [String(cond.get("time","")).capitalize(),cond.get("climate",{}).get("name",cond.get("weather","")),cond.get("population","")],UITheme.DIM))
	var brief := UITheme.wrapped(Raid.zone_brief(id))
	v.add_child(brief)
	var intel := [brief.text]
	intel.append_array(Raid.zone_exit_lines(id,cond))
	if cond.get("population")!="none":
		intel.append("Infected hunt by sound. Gunfire, doors, machinery and sprinting all carry.")
	if not Game.settings.ui_reduce_motion and intel.size()>1:
		var timer := Timer.new()
		timer.wait_time=5.0
		timer.autostart=true
		timer.timeout.connect(func():
			brief.text=intel[(intel.find(brief.text)+1)%intel.size()]
			UITheme.Design.reveal(brief))
		v.add_child(timer)
	var bar := ProgressBar.new()
	bar.name = "Bar"
	bar.max_value = 1.0
	bar.step = 0.0
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 9)
	bar.add_theme_stylebox_override("fill", UITheme.fill_box(UITheme.ACCENT))
	v.add_child(bar)
	var stage := UITheme.label("Preparing region",16,map.accent)
	stage.name = "Stage"
	v.add_child(stage)
	add_child(loading)
