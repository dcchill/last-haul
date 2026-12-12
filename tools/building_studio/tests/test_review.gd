extends SceneTree

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var app = preload("res://app/main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	var failures := []
	var room: String = app.document.rooms[0].id
	app._locate(room)
	if app.model.selection != [room]: failures.append("Room focus failed.")
	if not app.model.add_prop(app.model.item(room),"crate",Vector2(1,2)): failures.append("Place prop.")
	var id: String = app.model.selection[0]
	if app.plan.pick(Vector2(1,2))!=id: failures.append("Pick prop.")
	if not app.model.update(id,{"locked":true}) or app.model.delete_selection(): failures.append("Lock prop.")
	if not app.model.update(id,{"locked":false}) or not app.model.duplicate_selection(): failures.append("Duplicate prop.")
	if not app.model.delete_selection() or app.document.furniture.size()!=1: failures.append("Remove copy.")
	if not app.model.undo() or app.document.furniture.size()!=2: failures.append("Undo prop deletion.")
	app.load_document(app.EXAMPLE)
	for title in app.PROFILES:
		app.apply_profile(title)
		if app.document.material_profiles.is_empty() or app.document.material_profiles[0].name != title+" - pending visual review": failures.append("Profile "+title+" "+app.status.text); printerr(app.status.text)
	app.load_document(app.EXAMPLE)
	var invalid: Dictionary = app.document.duplicate(true)
	invalid.slabs = []
	app.model.reset(invalid)
	if not app.diagnostics.any(func(d): return d is Dictionary and d.get("code")=="missing_floor"):
		failures.append("Missing floor not detected.")
	app.load_document(app.EXAMPLE)
	var job := preload("res://app/review_build.gd").new()
	root.add_child(job)
	job.progress.connect(func(_message): job.cancel.call_deferred(),CONNECT_ONE_SHOT)
	var cancelled := await job.run(app.document,app.game_root,OS.get_executable_path(),false)
	if cancelled.ok or not job.cancelled: failures.append("Cancellation failed.")
	job.queue_free()
	app.apply_profile("Swamp cabin")
	app.model.add_prop(app.document.rooms[0],"crate",Vector2(1,2))
	var layered: Dictionary = app.document.duplicate(true)
	layered.conditions = [{"id":"weather","element_id":"w0","state":"worn","parameters":{}}]
	if not app.model.commit(layered): failures.append("Condition edit failed.")
	var result: Dictionary = await app.export_prototype()
	if not result.ok: failures.append(app.build_status.text)
	else:
		var metadata = JSON.parse_string(FileAccess.get_file_as_string(result.output.path_join("metadata.json")))
		if not metadata.furnishings.any(func(row): return row.get("id")=="prop_1"): failures.append("Manual prop missing from package.")
		var report = JSON.parse_string(FileAccess.get_file_as_string(result.output.path_join("validation.json")))
		if report.gameplay!="isolated_checks_passed" or report.approval!="pending_developer_review":
			failures.append("Unexpected validation status.")
	print("REVIEW_RESULT ",JSON.stringify({"failures":failures,"build":result}))
	quit(0 if failures.is_empty() else 1)
