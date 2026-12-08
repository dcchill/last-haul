extends SceneTree
func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var app := preload("res://app/main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	app._new_document()
	var doc: Dictionary = app.document.duplicate(true)
	var intersecting := "--intersections" in OS.get_cmdline_user_args()
	doc.name="Phase 04 roof families: gable, hip, flat / shed, gambrel, butterfly"
	for i in 6:
		var x: float = (i%3)*12
		var z: float = (i/3)*12
		doc.roofs.append({"id":"roof_"+str(i),"level_id":"ground","kind":["gable","hip","flat","shed","gambrel","butterfly"][i],
			"polygon":[[x,z],[x+8,z],[x+8,z+6],[x,z+6]],"parameters":{"pitch":25,"overhang":0.35}})
	if intersecting:
		doc.roofs=[{"id":"cross_a","level_id":"ground","kind":"gable","polygon":[[0,0],[8,0],[8,6],[0,6]],"parameters":{"pitch":25,"overhang":0}},
			{"id":"cross_b","level_id":"ground","kind":"gable","polygon":[[2,-1],[2,7],[6,7],[6,-1]],"parameters":{"pitch":35,"overhang":0}}]
	app.model.commit(doc)
	var evidence := ProjectSettings.globalize_path("res://../../Documentation/development/Building Studio/evidence")
	var old: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(evidence.path_join("phase04_gui.json")))
	app.preview.mount_materials(old.export.output.path_join("preview_materials.pck"))
	app.preview.show_roof=true
	app.preview.rebuild()
	app.preview.pivot=Vector3(16,2,9)
	app.preview.distance=34
	if intersecting:
		app.preview.pivot=Vector3(4,3,3)
		app.preview.distance=14
	app.preview.pitch=0.9
	app.preview._update_camera()
	app.preview.stretch=false
	app.preview.viewport.size=Vector2i(1600,1000)
	app.preview.drawing.visible=false
	var stem := "phase04_roof_intersection" if intersecting else "phase04_roofs"
	app.save_document(evidence.path_join(stem+".json"))
	app.preview.drawing.visible=false
	await process_frame
	await RenderingServer.frame_post_draw
	var code: int = app.preview.viewport.get_texture().get_image().save_png(evidence.path_join(stem+".png"))
	print("ROOF_CAPTURE_RESULT ",JSON.stringify({"ok":code==OK and app.preview.geometry_errors.is_empty(),"errors":app.preview.geometry_errors}))
	app.queue_free()
	await process_frame
	quit(0 if code==OK else 1)
