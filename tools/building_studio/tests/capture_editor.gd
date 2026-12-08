extends SceneTree
## Repeatable rendered evidence of the same GUI handlers covered by run_tests.gd.
const App := preload("res://app/main.tscn")

func _initialize() -> void:
	capture.call_deferred()

func capture() -> void:
	var app := App.instantiate()
	root.add_child(app)
	await process_frame
	app._new_document()
	app.plan.mode = "Room"
	for pair in [[Vector2.ZERO, Vector2(6,4)], [Vector2(6,0), Vector2(10,4)]]:
		for pressed in [true, false]:
			var event := InputEventMouseButton.new()
			event.button_index = MOUSE_BUTTON_LEFT
			event.pressed = pressed
			event.position = app.plan.screen(pair[0] if pressed else pair[1])
			app.plan._gui_input(event)
	if app.document.rooms.size() != 2 or app.document.walls.size() != 7:
		printerr("GUI capture setup failed: ", app.model.error)
		quit(1)
		return
	app.plan.mode = "Select"
	app.model.select([app.document.walls[1].id])
	app._fit_views()
	await process_frame
	await RenderingServer.frame_post_draw
	var path := OS.get_cmdline_user_args()[0]
	var result := root.get_texture().get_image().save_png(path)
	print("EDITED_UI_CAPTURE ", error_string(result), " ", path)
	quit(0 if result == OK else 1)
