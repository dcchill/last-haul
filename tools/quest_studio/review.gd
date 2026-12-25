extends Control
## Agent-operated UI smoke and screenshots. All writes go to isolated user files.
const Studio := preload("res://addons/quest_studio/studio.gd")
const Catalog := preload("res://scripts/campaign/quest_catalog.gd")
var studio
var failures := 0
var checks := 0
var capture_dir := "res://Documentation/QuestStudio"
var prefix := ""

func _ready() -> void:
	Game.settings["show_fps"] = false
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = Vector2i(1280,720)
	prefix = "user://studio_review_" + Crypto.new().generate_random_bytes(8).hex_encode()
	studio = Studio.new()
	studio.draft_path = prefix+"_draft.json"
	for type in Catalog.FAMILIES:
		var path := prefix+"_"+String(type)+".json"
		DirAccess.copy_absolute(ProjectSettings.globalize_path(Catalog.FAMILIES[type]),ProjectSettings.globalize_path(path))
		studio.paths[type] = path
	var start := Time.get_ticks_usec()
	add_child(studio)
	studio.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	studio.open_studio()
	await get_tree().process_frame
	print("STUDIO OPEN us ",Time.get_ticks_usec()-start)
	check(studio.validation().is_empty(),"existing catalog validates")
	await capture("library")
	var before: Dictionary = studio.data.duplicate(true)
	var unchanged_hash := FileAccess.get_sha256(studio.paths.Dispatch)
	studio.write_family("Dispatch")
	check(Catalog.read_json(studio.paths.Dispatch)==before.Dispatch and FileAccess.get_sha256(studio.paths.Dispatch)==unchanged_hash,"unchanged content round-trip")
	var create := Time.get_ticks_msec()
	studio.new_dispatch("Supply hand-in")
	var id: String = studio.selected
	await get_tree().process_frame
	check(studio.job().item=="","template requires actual target")
	await capture("draft")
	studio.objective_picker()
	await capture("objective_picker")
	for child in studio.get_children():
		if child is AcceptDialog:
			for control in child.find_children("*","Button",true,false):
				if control.text=="Add" and not control.disabled:
					control.pressed.emit()
					break
			break
	check(studio.job().site=="visitor","actual objective picker added a station")
	studio.patch("title","Review supply return")
	studio.patch("site","visitor",true)
	studio.open_picker("Supply","item",studio.item_names("supply"),"item")
	await get_tree().process_frame
	for child in studio.get_children():
		if child is ConfirmationDialog and not child.is_queued_for_deletion():
			var line := child.find_children("*","LineEdit",true,false)[0] as LineEdit
			line.text = "Pressure Bandage"
			line.text_changed.emit(line.text)
			child.confirmed.emit()
			break
	check(studio.job().item=="med_bandage","actual searchable picker selected existing item")
	studio.patch("count",2)
	studio.add_objective("xp_skill")
	studio.patch("xp_skill","survival",true)
	studio.patch("xp_amount",10)
	check(studio.validation().is_empty(),"new dispatch valid")
	print("STUDIO basic workflow controls (agent applied values) ms ",Time.get_ticks_msec()-create)
	await capture("contract")
	studio.open_picker("Supply","item",studio.item_names(),"item")
	await capture("item_picker")
	close_dialog()
	studio.open_picker("Field station","site",studio.sites_for("everglades"),"site")
	await capture("location_picker")
	close_dialog()
	studio.add_objective("kill")
	studio.open_picker("Enemy type","kill",Catalog.ENEMIES,"enemy")
	await capture("enemy_picker")
	close_dialog()
	studio.patch("kill","drifter",true)
	studio.tabs.current_tab = 1
	await get_tree().process_frame
	studio.connect_graph("Dispatch_count",0,"Dispatch_"+id,0)
	check(studio.job().requires_all==["count"],"graph changes real prerequisite")
	studio.undo()
	check(studio.job().requires_all.is_empty(),"undo link")
	studio.redo()
	check(studio.job().requires_all==["count"],"redo link")
	studio.fit_graph()
	await capture("tree")
	studio.graph_filter.select(2)
	studio.show_graph()
	await get_tree().process_frame
	studio.fit_graph()
	await capture("narrative_tree")
	studio.graph_filter.select(0)
	studio.show_graph()
	studio.patch("requires_all",[id],true)
	check(not studio.validation().is_empty(),"self prerequisite blocked")
	studio.tabs.current_tab = 3
	await capture("validation")
	studio.undo()
	studio.show_tests()
	await capture("simulator")
	check(studio.validation().is_empty(),"undo invalid prerequisite")
	studio.write_family("Dispatch")
	check(Catalog.read_json(studio.paths.Dispatch).has(id),"atomic publication to isolated canonical fixture")
	var hash_before := FileAccess.get_sha256(studio.paths.Dispatch)
	studio.patch("title","Unpublished edit",false)
	var file := FileAccess.open(studio.paths.Dispatch,FileAccess.READ_WRITE)
	file.seek_end()
	file.store_string("\n")
	file.close()
	studio.write_family("Dispatch")
	check(Catalog.read_json(studio.paths.Dispatch)[id].title=="Review supply return","external edit protected")
	check(FileAccess.get_sha256(studio.paths.Dispatch)!=hash_before,"external revision retained")
	studio.save_draft()
	check(Catalog.read_json(studio.draft_path).data.Dispatch[id].title=="Unpublished edit","draft preserved")
	var samples := PackedInt64Array()
	for i in 1000:
		var job := Catalog.fresh("Stress %d" % i)
		job.brief = "Brief"
		job.reply = "Filed"
		studio.data.Dispatch["stress_%d" % i] = job
	var started := Time.get_ticks_usec()
	check(studio.validation().is_empty(),"1000 additional definitions validate")
	print("STUDIO 1000-definition validation us ",Time.get_ticks_usec()-started)
	for i in 40:
		started = Time.get_ticks_usec()
		studio.search.text = "stress %d" % i
		studio.refresh_list()
		samples.append(Time.get_ticks_usec()-started)
	samples.sort()
	print("STUDIO search p50/p95/p99/max us ",[samples[20],samples[37],samples[39],samples[39]])
	var thumbnail_bytes := 0
	for texture in studio.cache.values():
		thumbnail_bytes += texture.get_width()*texture.get_height()*4
	print("STUDIO conservative texture bytes ",thumbnail_bytes," entries ",studio.cache.size())
	for i in range(500,1000):
		studio.data.Dispatch.erase("stress_%d" % i)
	started = Time.get_ticks_usec()
	studio.tabs.current_tab = 1
	await get_tree().process_frame
	print("STUDIO graph ",studio.graph_refs.size()," nodes build us ",Time.get_ticks_usec()-started)
	if DisplayServer.get_name()!="headless":
		var frames := PackedInt64Array()
		for i in 90:
			started = Time.get_ticks_usec()
			studio.graph.scroll_offset += Vector2(0,50)
			await RenderingServer.frame_post_draw
			frames.append(Time.get_ticks_usec()-started)
		frames.sort()
		print("STUDIO graph pan frame p50/p95/p99/max us ",[frames[45],frames[85],frames[89],frames[89]])
	for type in studio.paths:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(studio.paths[type]))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(studio.draft_path))
	studio.draft_timer.stop()
	print("QUEST STUDIO UI ",checks," checks, ",failures," failures")
	get_tree().quit(int(failures>0))

func check(ok: bool, note: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("STUDIO FAIL "+note)

func capture(name: String) -> void:
	if DisplayServer.get_name()=="headless":
		return
	for frame in 8:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	if image.get_width()>1600:
		image.resize(1600,roundi(float(image.get_height())*1600.0/image.get_width()),Image.INTERPOLATE_LANCZOS)
	image.save_jpg(capture_dir.path_join(name+".jpg"),0.90)

func close_dialog() -> void:
	for child in studio.get_children():
		if child is ConfirmationDialog:
			child.queue_free()
