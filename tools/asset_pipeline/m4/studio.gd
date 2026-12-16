extends "res://tools/asset_pipeline/studio.gd"

const Finish = preload("res://tools/asset_pipeline/m4/finish.gd")
const InventoryView = preload("res://scripts/field_os/preview.gd")

func load_model() -> Node3D:
	Profile.save_path = "user://m4_review_%d.json" % OS.get_process_id()
	Game.settings.merge({"psx":false,"post_fx":false,"render_scale":1.0,"upscaler":0,"show_fps":false},true)
	ScreenFx.apply()
	env.background_color = Color("#232528")
	return WeaponModels.build_stack(ItemStack.create(asset.id),false)

func load_texture(key: String) -> Texture2D:
	return Finish.texture(folder,key)

func bind() -> int:
	return Finish.apply(model,maps)

func shoot(prefix: String) -> void:
	var preview := InventoryView.new()
	get_tree().root.add_child.call_deferred(preview)
	await get_tree().process_frame
	preview.inspect(ItemStack.create(asset.id))
	if prefix=="after":
		report.inventory_bindings = Finish.apply(preview.pivot,maps)
	preview.vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	model.hide()
	await capture(prefix+"_inventory")
	preview.free()
	model.show()
	for view in ["approach","reverse","rake","detail","neutral"]:
		var eye := Vector3(-1,.25,.56)
		var center := box.get_center()
		camera.size = box.size.z*.605
		light.light_energy = 2.25
		light.light_color = Color.WHITE
		light.rotation_degrees = Vector3(-38,-62,0)
		env.ambient_light_energy = .78
		if view=="approach":
			camera.size *= 1.92
			light.light_color = Color("#ffe1ba")
		elif view=="reverse":
			eye = Vector3(1,.10,.17)
			light.rotation_degrees.y = 64
			camera.size *= 1.09
		elif view=="rake":
			eye = Vector3(-1,.18,-.23)
			light.rotation_degrees = Vector3(-14,-21,0)
			light.light_energy = 2.4
			env.ambient_light_energy = .36
		elif view=="detail":
			camera.size *= .47
			center.y += box.size.y*.19
		camera.position = center+eye.normalized()*3
		camera.look_at(center)
		await capture(prefix+"_"+view)
