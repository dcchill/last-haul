extends Node
## Render the real dispatch desk and inventory panels using a disposable save.

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.tmp"))
	Profile.save_path = "user://service_review_%d.json" % OS.get_process_id()
	Profile.new_profile()
	Profile.currency = 300000
	Profile.bunker.instances.desk = {"id":"desk", "def":"garage_bay", "phase":"completed", "container":""}
	var vehicle := Vehicle.create(VehicleSpawner.VEHICLE_ID)
	vehicle.state.damage("radiator", 0.74)
	vehicle.state.damage("engine", 0.16)
	vehicle.state.remove("battery")
	vehicle.state.fuel_l = 4.5
	vehicle.state.odometer_km = 27.3
	var heli := Aircraft.create("kestrel")
	heli.state.damage(heli.state.max_health() * 0.34)
	heli.state.fuel_l = 32
	Profile.begin_raid()
	Profile.apply_raid_result({"conditions":{"zone":"badlands"}, "outcome":"extracted",
		"vehicle":{"uid":"", "type":vehicle.type_id, "data":vehicle.to_dict()}})
	Profile.begin_raid()
	Profile.apply_raid_result({"conditions":{"zone":"badlands"}, "outcome":"extracted",
		"aircraft":{"flown_out":{"uid":"", "type":heli.type_id, "data":heli.to_dict()}}})
	vehicle.free()
	heli.free()
	var win := BuildUI.new()
	win.theme = UITheme.theme()
	add_child(win)
	win.open_text("Garage", VehicleGarage.panel_text())
	await capture("garage")
	for button in win.find_children("*", "Button", true, false):
		if button.text.begins_with("Overhaul"):
			button.pressed.emit()
			await capture("repaired")
			break
	for button in win.find_children("*", "Button", true, false):
		if button.text == "Parts":
			button.pressed.emit()
			await capture("parts")
			break
	for button in win.find_children("*", "Button", true, false):
		if button.text == "Workshop":
			button.pressed.emit()
			await capture("workshop")
			break
	var hangar := win.find_child("Hangar1", true, false)
	if hangar is Button:
		hangar.pressed.emit()
		await capture("hangar")
	win.queue_free()
	await get_tree().process_frame
	var panel := InventoryPanel.new()
	add_child(panel)
	panel.setup(Profile.loadout, "hub")
	panel.set_other(Profile.stash, "Stash")
	panel.set_hover(Profile.loadout.get_slot("primary"))
	await capture("item")
	Profile.delete_save()
	get_tree().quit()

func capture(id: String) -> void:
	for i in 12:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var prefix := OS.get_environment("LH_SERVICE_VIEW").validate_filename()
	var path := "res://.tmp/service_%s_%s.jpg" % [prefix, id]
	print(path, " ", image.get_size(), " ", image.save_jpg(path, 0.95))
