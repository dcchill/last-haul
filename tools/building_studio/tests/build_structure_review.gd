extends SceneTree
func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var app := preload("res://app/main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	app._new_document()
	var doc: Dictionary = app.document.duplicate(true)
	doc.id="phase04_structure_review"
	doc.name="Phase 04 raised porch, railing and truss review"
	doc.levels[0].elevation=2.4
	doc.foundations=[{"id":"pier_foundation","level_id":"ground","kind":"pier","polygon":[[0,0],[8,0],[8,6],[0,6]],"parameters":{"depth":0.3,"support_height":2,"spacing":2.5,"support_width":0.3}}]
	app.model.commit(doc)
	app.model.add_structure("deck",Vector3(0,2.4,3),Vector3(8,0.15,6),0)
	for p in [Vector3(0.2,2.4,0.2),Vector3(7.8,2.4,0.2),Vector3(0.2,2.4,5.8),Vector3(7.8,2.4,5.8)]:
		app.model.add_structure("column",p,Vector3(0.3,2.8,0.3),0)
	app.model.add_structure("railing",Vector3(0.2,2.4,0.2),Vector3(7.6,1.1,0.1),0)
	app.model.add_structure("railing",Vector3(0.2,2.4,5.8),Vector3(7.6,1.1,0.1),0)
	app.model.add_structure("truss",Vector3(4,5.2,6),Vector3(6,1.1,0.1),90)
	for z in [0.0,6.0]: app.model.add_structure("beam",Vector3(0,5.0,z),Vector3(8,0.2,0.4),0)
	var evidence := ProjectSettings.globalize_path("res://../../Documentation/development/Building Studio/evidence")
	app.save_document(evidence.path_join("phase04_structure_review.json"))
	var exported: Dictionary = await app.export_prototype()
	app.preview.pivot=Vector3(4,2.7,3)
	app.preview.distance=16
	app.preview.pitch=0.45
	app.preview.stretch=false
	app.preview.viewport.size=Vector2i(1600,1000)
	app.preview.drawing.visible=false
	app.preview._update_camera()
	await process_frame
	await RenderingServer.frame_post_draw
	var code: int = app.preview.viewport.get_texture().get_image().save_png(evidence.path_join("phase04_structures.png"))
	var report := {"ok":exported.ok and code==OK and app.preview.geometry_errors.is_empty(),"export":exported,"geometry_errors":app.preview.geometry_errors}
	var file := FileAccess.open(evidence.path_join("phase04_structure_export.json"),FileAccess.WRITE)
	file.store_string(JSON.stringify(report,"\t"))
	print("STRUCTURE_REVIEW_RESULT ",JSON.stringify(report))
	app.queue_free()
	await process_frame
	quit(0 if report.ok else 1)
