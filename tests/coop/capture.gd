extends Node
## Disposable walkable bunker, real Squad panel, no profile read.
func _ready() -> void:
	Profile.save_path = "user://coop-review-%d.json" % OS.get_process_id()
	Profile.new_profile()
	var main := preload("res://scripts/core/main.gd").new()
	add_child(main)
	await get_tree().process_frame
	main.show_screen("hub")
	await get_tree().process_frame
	var hub = main.current
	hub.pause_menu.show()
	hub._set_ui(true)
	for button in hub.pause_menu.find_children("*","Button",true,false):
		if button.text == "Squad":
			button.pressed.emit()
			break
	await shot("squad")
	Coop.local(true,39212)
	await shot("hosting")
	for button in hub.pause_menu.find_children("*","Button",true,false):
		if button.text == "Voice and radio":
			button.pressed.emit()
			break
	await shot("voice")
	Coop.stop()
	get_tree().quit()

func shot(id: String) -> void:
	for i in 10:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var path := "res://.godot/coop-shot/"+id+".png"
	var err := get_viewport().get_texture().get_image().save_png(path)
	print(id," ",err," draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
