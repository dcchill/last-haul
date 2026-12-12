extends SceneTree
## GUI acceptance fixture: uses the same drawing/inspector/toolbar handlers as a user.
const App := preload("res://app/main.tscn")
var failures: Array = []
var app: Control

func _initialize() -> void:
	run.call_deferred()

func gesture(mode: String, a: Vector2, b: Vector2) -> void:
	app.plan.mode = mode
	for pressed in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = app.plan.screen(a if pressed else b)
		app.plan._gui_input(event)

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=1: printerr("Expected absolute evidence directory"); quit(1); return
	var evidence: String = args[0]
	app = App.instantiate()
	root.add_child(app)
	await process_frame
	app._new_document()
	var next: Dictionary = app.document.duplicate(true)
	next.id = "florida_bungalow_phase03"
	next.name = "Florida bungalow - visual review candidate"
	app.model.commit(next)
	for rect in [[Vector2(0,0),Vector2(6,4)],[Vector2(6,0),Vector2(10,4)],
		[Vector2(0,4),Vector2(6,7)],[Vector2(6,4),Vector2(10,7)]]:
		gesture("Room",rect[0],rect[1])
	if app.document.rooms.size()!=4: failures.append("GUI room drawing: "+app.model.error)
	app.apply_profile()
	var purposes := ["living","kitchen","bedroom","bathroom_utility"]
	for i in app.document.rooms.size():
		var id: String = app.document.rooms[i].id
		if not app.model.update(id,{"purpose":purposes[i]}): failures.append(app.model.error)
		app.model.select([id])
		app._add_plate(false)
		app._add_plate(true)
	for p in [Vector2(3,0),Vector2(6,2),Vector2(2,4),Vector2(8,4),Vector2(10,2)]: gesture("Door",p,p)
	for p in [Vector2(0,2),Vector2(8,0),Vector2(3,7),Vector2(10,5.5)]: gesture("Window",p,p)
	if app.document.openings.size()!=9: failures.append("GUI opening placement: "+app.model.error)
	if not app.model.add_envelope("foundation"): failures.append(app.model.error)
	if not app.model.add_envelope("gable"): failures.append(app.model.error)
	app.plan.mode = "Select"
	app.model.select([])
	var source := evidence.path_join("phase03_house.json")
	if not app.save_document(source) or not app.load_document(source): failures.append("House save/reopen failed")
	var export_result: Dictionary = await app.export_prototype()
	if not export_result.ok: failures.append("Export failed: "+JSON.stringify(export_result))
	elif not export_result.materials_connected: failures.append("Actual game PBR preview failed to connect")
	app._fit_views()
	app.preview.distance = 11
	app.preview.show_roof = false
	app.preview.rebuild()
	app.preview._update_camera()
	await process_frame
	await RenderingServer.frame_post_draw
	if DisplayServer.get_name()!="headless":
		var code := root.get_texture().get_image().save_png(evidence.path_join("phase03_studio.png"))
		if code!=OK: failures.append("Capture failed: "+error_string(code))
	var report := {"ok":failures.is_empty(),"failures":failures,"blueprint":source,"export":export_result,
		"rooms":app.document.rooms.size(),"walls":app.document.walls.size(),"openings":app.document.openings.size(),
		"approval":"pending_developer_review"}
	var file := FileAccess.open(evidence.path_join("phase03_gui.json"),FileAccess.WRITE)
	file.store_string(JSON.stringify(report,"\t"))
	file.close()
	print("GUI_HOUSE_RESULT ",JSON.stringify(report))
	quit(0 if failures.is_empty() else 1)
