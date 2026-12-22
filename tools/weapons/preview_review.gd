extends Node
## godot --path . res://tools/weapons/preview_review.tscn -- ABSOLUTE_DIR [ITEM_ID ...]
## Capture the actual controls, including the backdrop behind the alpha buffer.
const Preview := preload("res://scripts/field_os/preview.gd")
const Bench := preload("res://scripts/gunsmith/view.gd")
var folder := ""
var failures := 0
var count := 0

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or not args[0].is_absolute_path() or DisplayServer.get_name() == "headless":
		push_error("Use a graphical session and supply an absolute output directory")
		get_tree().quit(1)
		return
	folder = args[0]
	DirAccess.make_dir_recursive_absolute(folder)
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = Vector2i(1280,720)
	get_window().position = Vector2i(-5000,-5000)
	Profile.save_path = "user://studio_review_%d.json" % OS.get_process_id()
	Game.settings.show_fps = false
	Game.settings.post_fx = false
	ScreenFx.apply()
	WeaponModels.hd = false
	await get_tree().process_frame
	var bg := ColorRect.new()
	bg.color = Color("131e19")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var field := Preview.new()
	bg.add_child(field)
	var ids := args.slice(1)
	if ids.is_empty():
		ids = PackedStringArray(["rifle_mcx","rifle_parallax","pistol_p9","rifle_ak47","part_supp_oilcan"])
	for id in ids:
		if not ItemDB.has(id):
			push_error("Unknown item " + id)
			failures += 1
			continue
		var stack := ItemStack.create(id)
		field.inspect(stack)
		await _shot(id+"_field", field.vp)
		var motion := InputEventMouseMotion.new()
		motion.button_mask = MOUSE_BUTTON_MASK_LEFT
		motion.relative = Vector2(-57,20)
		field._gui_input(motion)
		await _shot(id+"_turned", field.vp)
		if not WeaponParts.moddable(stack):
			continue
		field.hide()
		var bench := Bench.new()
		bg.add_child(bench)
		bench.rails.attach(bench)
		add_child(bench.rails)
		bench.present(stack, "", false, 1)
		bench.zoom = 2.8
		bench._frame()
		await _shot(id+"_detail", bench.vp, false)
		bench.zoom = 1.0
		bench.present(stack, "", true, 1)
		await _shot(id+"_table", bench.vp, false)
		bench.present(stack, "", false, 1)
		bench.range_mode(true)
		await _shot(id+"_range", bench.vp, false)
		bench.rails.free()
		bench.free()
		var panel := WeaponModPanel.new()
		panel.setup(stack, Loadout.new(), null, null)
		add_child(panel)
		await get_tree().process_frame
		await get_tree().process_frame
		await _shot(id+"_modify", panel._vp)
		motion.relative = Vector2(55,30)
		panel._turn(motion)
		await _shot(id+"_rotate", panel._vp)
		panel.free()
		field.show()
	print("Preview captures ", count, " failed ", failures)
	get_tree().quit(int(failures>0))

func _shot(key: String, vp: SubViewport, full := true) -> void:
	await RenderingServer.frame_post_draw
	var image := vp.get_texture().get_image()
	var used := image.get_used_rect()
	if not used.has_area() or (full and not Rect2i(Vector2i.ONE, image.get_size()-Vector2i.ONE*2).encloses(used)):
		push_error("Empty or clipped preview " + key)
		failures += 1
	var screen := get_viewport().get_texture().get_image()
	if screen.save_jpg(folder.path_join(key+".jpg"), .96) != OK:
		push_error("Could not save " + key)
		failures += 1
	print("Shot ", key, "  ", vp.size, "  ", used, "  ", vp.get_camera_3d().size)
	count += 1
