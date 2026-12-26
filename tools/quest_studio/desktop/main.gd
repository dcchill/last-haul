extends Control
## The standalone app embeds exactly the same workbench as the optional editor
## plugin. The source project path points to the real game data on disk.
const Studio := preload("res://addons/quest_studio/studio.gd")
const Catalog := preload("res://scripts/campaign/quest_catalog.gd")

var studio
var smoke := false

func _ready() -> void:
	get_window().title = "Last Haul · Quest Studio"
	if DisplayServer.get_name() != "headless":
		var icon := Image.load_from_file(Catalog.source_path("res://icon.svg"))
		if icon and not icon.is_empty():
			DisplayServer.set_icon(icon)
	var args := OS.get_cmdline_user_args()
	smoke = "--smoke" in args
	var background := ColorRect.new()
	background.color = Color("#171b1c")
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	for edge in ["left","right","top","bottom"]:
		margin.add_theme_constant_override("margin_"+edge,14)
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation",10)
	margin.add_child(body)
	var connection := HBoxContainer.new()
	body.add_child(connection)
	var project := Label.new()
	project.text = "Connected project  ·  "+Catalog.project_root.get_file()
	project.tooltip_text = Catalog.project_root
	project.add_theme_color_override("font_color",Color("#a3adab"))
	project.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	connection.add_child(project)
	var folder := Button.new()
	folder.text = "Open game folder"
	folder.pressed.connect(func(): OS.shell_open(Catalog.project_root))
	connection.add_child(folder)
	studio = Studio.new()
	studio.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	studio.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(studio)
	if smoke:
		studio.draft_path = "user://desktop_smoke_"+Crypto.new().generate_random_bytes(6).hex_encode()+".json"
	else:
		studio.draft_path = "user://quest_studio_"+Catalog.project_root.sha256_text().left(12)+"_draft.json"
		recover_editor_draft()
	studio.open_studio()
	if smoke:
		await run_smoke(args)

func recover_editor_draft() -> void:
	# The previously enabled editor plugin had its own user data. Import it
	# only once, leaving the original draft and game profile untouched.
	var old := OS.get_user_data_dir().get_base_dir().path_join("Last Haul/quest_studio_draft.json")
	if not FileAccess.file_exists(studio.draft_path) and FileAccess.file_exists(old):
		DirAccess.copy_absolute(old,ProjectSettings.globalize_path(studio.draft_path))

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_instance_valid(studio) and not smoke:
		studio.save_draft()

func run_smoke(args: PackedStringArray) -> void:
	var valid: bool = studio.validation().is_empty()
	valid = valid and studio.data.Dispatch.size() > 0 and studio.data.get("Ellis recovery",{}).size() == 4
	valid = valid and not Catalog.project_root.is_empty()
	valid = valid and studio.paths.Dispatch == Catalog.project_root.path_join("data/campaign/dispatches.json")
	var icons: Texture2D = studio.preview_for("item","med_bandage")
	var chart: Texture2D = studio.preview_for("map","everglades")
	valid = valid and icons != null and chart != null
	print("QUEST STUDIO DESKTOP ",studio.data.Dispatch.size()," dispatches; errors ",studio.validation().size(),
		"; item ",icons!=null,"; map ",chart!=null,"; no game Profile autoload ",get_node_or_null("/root/Profile")==null)
	valid = valid and get_node_or_null("/root/Profile")==null
	# Publish through the same form and confirmation into a disposable catalogue,
	# then confirm the real source remained byte-identical.
	var source: String = studio.paths.Dispatch
	var source_hash := FileAccess.get_sha256(source)
	var fixture := ProjectSettings.globalize_path(studio.draft_path+".fixture")
	var copied := DirAccess.copy_absolute(source,fixture)
	valid = valid and copied == OK
	studio.paths.Dispatch = fixture
	studio.source_hashes.Dispatch = FileAccess.get_sha256(fixture)
	studio.new_dispatch("Field survey")
	studio.patch("title","Field survey example",true)
	var authored_id: String = studio.selected
	var capture_index := args.find("--capture")
	if capture_index >= 0 and capture_index+1 < args.size() and DisplayServer.get_name()!="headless":
		for frame in 12:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var picture := get_viewport().get_texture().get_image()
		picture.save_jpg(args[capture_index+1],0.92)
	studio.publish()
	for child in studio.get_children():
		if child is ConfirmationDialog and child.title.begins_with("Publish"):
			child.confirmed.emit()
			break
	var published := Catalog.read_json(fixture)
	valid = valid and published.has(authored_id) and published[authored_id].title == "Field survey example"
	valid = valid and FileAccess.get_sha256(source) == source_hash
	print("QUEST STUDIO DESKTOP isolated publish ",published.has(authored_id),"; live catalogue unchanged ",FileAccess.get_sha256(source)==source_hash)
	var request: String = studio.prepare_playtest()
	if request != "":
		var command := PackedStringArray(["--headless"])
		command.append_array(studio.playtest_arguments(request))
		command.append("--check-only")
		var output := []
		var result := OS.execute(OS.get_executable_path(),command,output,true)
		valid = valid and result == 0 and str(output).contains("QUEST STUDIO PLAYTEST")
		print("QUEST STUDIO DESKTOP selected game playtest exit ",result)
		DirAccess.remove_absolute(request)
	else:
		valid = false
	DirAccess.remove_absolute(fixture)
	studio.draft_timer.stop()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(studio.draft_path))
	get_tree().quit(0 if valid else 1)
