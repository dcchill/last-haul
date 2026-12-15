extends Node
## Fixed-size unscaled floor crops and two additional inspector angles per catalogue view.
const DIR := "res://.tmp/loot_stills/"
const Preview := preload("res://scripts/field_os/preview.gd")
const CROP := Rect2i(584, 230, 512, 384)
var preview := Preview.new()
var stand := Node3D.new()
var count := 0
var errors := 0

func _ready() -> void:
	Profile.save_path = "user://loot_lineup_%d.json" % OS.get_process_id()
	Profile.new_profile()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var bunker = load("res://scripts/world/bunker_hub.gd").new()
	add_child(bunker)
	await get_tree().create_timer(1.0).timeout
	bunker.player._pitch = -.93
	bunker.add_child(stand)
	stand.global_transform = bunker.player.global_transform
	# Changing objects at a fixed point leaves temporal history of the previous silhouette.
	# Use native resolution in this capture viewport, without changing saved settings.
	print("Source view ",get_viewport().scaling_3d_mode," scale ",get_viewport().scaling_3d_scale," taa ",get_viewport().use_taa)
	get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	get_viewport().scaling_3d_scale = 1.0
	get_viewport().use_taa = false
	var pane := Control.new()
	pane.size = Vector2(320,320)
	add_child(pane)
	pane.add_child(preview)
	WeaponModels.hd = false
	for i in 45:
		await RenderingServer.frame_post_draw
	if get_viewport().get_texture().get_image().get_size() != Vector2i(1600,900):
		printerr("Use --resolution 1600x900")
		get_tree().quit(1)
		return
	for id in ItemDB.items:
		for finish in [""] + ItemDB.get_def(id).get("part",{}).get("finishes",[]):
			var stack := ItemStack.create(id)
			stack.finish = finish
			await capture(stack,id+("__"+finish if finish else ""))
	WeaponModels.hd = true
	await capture(ItemStack.create("rifle_ak47"),"rifle_ak47__hd")
	print("LINEUP ",count," failures ",errors)
	get_tree().quit(int(errors>0))

func capture(stack: ItemStack, key: String) -> void:
	var drop := LooseItem.new()
	drop.setup(stack)
	drop.position = Vector3(.13,.015,-1.1)
	stand.add_child(drop)
	drop.reset_physics_interpolation()
	preview.inspect(stack)
	var front := preview.pivot.rotation
	for angle in [Vector3(.4,1.27,0),Vector3(-front.x,front.y+2.82,0)]:
		preview.pivot.rotation = angle
		preview._frame()
		await RenderingServer.frame_post_draw
		var pic := preview.vp.get_texture().get_image()
		var rect := pic.get_used_rect()
		var path := DIR+key+("_side.png" if angle.x>.0 else "_back.png")
		if not rect.has_area() or not Rect2i(Vector2i.ONE,pic.get_size()-Vector2i.ONE*2).encloses(rect) or pic.save_png(path)!=OK:
			printerr("Empty, clipped or unwritten ",path)
			errors += 1
	for i in 6:
		await RenderingServer.frame_post_draw
	var floor_view := get_viewport().get_texture().get_image().get_region(CROP)
	if floor_view.save_png(DIR+key+"_floor.png")!=OK:
		errors += 1
	drop.free()
	count += 1
	if count%100==0:
		print("Captured ",count)
