extends SceneTree
const App := preload("res://app/main.tscn")
var failures: Array = []
var checks := 0

func check(ok: bool, label: String) -> void:
	checks+=1
	if not ok: failures.append(label); printerr("FAIL ",label)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var app := App.instantiate()
	root.add_child(app)
	await process_frame
	app._new_document()
	var ladder := "--ladder" in OS.get_cmdline_user_args()
	var stem := "phase04_ladder" if ladder else "phase04"
	app.model.document.id="phase04_basement_stairs"
	app.model.document.name="Phase 04 basement circulation review"
	check(app.model.add_level("Basement",-2.8,2.65),"GUI model adds basement with slab allowance")
	var basement: String = app.document.levels[-1].id
	for level: String in ["ground",basement]:
		app.model.level_id=level
		check(app.model.add_room(Vector2(-2,-3),Vector2(10,7)),"Draw independent level room")
		var room: Dictionary = app.document.rooms[-1]
		app.model.select([room.id])
		app._add_plate(false)
		app._add_plate(true)
		check(app.document.slabs[-1].level_id==level,"GUI creates linked floor")
	app.model.level_id="ground"
	check(app.model.add_opening(app.document.walls[0].id,1,"door"),"Ground entrance")
	app.apply_profile()
	check(app.model.add_envelope("gable"),"Ground roof")
	app.model.level_id=basement
	check(app.model.add_stair("ladder" if ladder else "straight_stair","ground",Vector2.ZERO,0,[app.document.slabs[0].id]),"GUI model links basement access")
	var evidence := ProjectSettings.globalize_path("res://../../Documentation/development/Building Studio/evidence")
	app.save_document(evidence.path_join(stem+"_stairs_house.json"))
	var exported: Dictionary = await app.export_prototype()
	check(exported.ok,"Native export validates linked multilevel accessibility")
	app.model.select([app.document.circulation[0].id])
	app._fit_views()
	if DisplayServer.get_name()!="headless":
		Input.warp_mouse(Vector2(5,5))
		await process_frame
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png(evidence.path_join(stem+"_studio.png"))==OK,"Capture multilevel GUI")
	var file := FileAccess.open(evidence.path_join(stem+"_gui.json"),FileAccess.WRITE)
	file.store_string(JSON.stringify({"checks":checks,"failures":failures,"export":exported},"\t"))
	print("MULTISTORY_GUI_RESULT ",JSON.stringify({"checks":checks,"failures":failures,"export":exported}))
	app.queue_free()
	await process_frame
	quit(0 if failures.is_empty() else 1)
