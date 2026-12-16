extends "res://tools/asset_pipeline/studio.gd"
const Preview = preload("res://scripts/field_os/preview.gd")
const Condition = preload("res://tools/asset_pipeline/runtime/condition.gd")
var condition = Condition.new()
var stack: ItemStack

func load_model() -> Node3D:
	Profile.save_path = "user://lh_asset_review_%d.json" % OS.get_process_id()
	if asset.condition:
		stack = ItemStack.create(asset.id)
		return ItemModels.build_stack(stack)
	return load("res://"+asset.source).instantiate()

func load_texture(key: String) -> Texture2D:
	var image := Image.load_from_file(folder+"maps/"+key+".png")
	image.generate_mipmaps(key=="normal")
	return ImageTexture.create_from_image(image)

func bind() -> int:
	if asset.condition:
		stack.durability *= .25
		return condition.apply(model,stack,maps.wear,true)
	return super.bind()

func test_condition() -> void:
	var maximum := float(stack.def().armor.durability)
	var shell := model.find_child("Shell",true,false) as MeshInstance3D
	for n in [100,75,50,25,0,100]:
		stack.durability = maximum*float(n)*.01
		condition.apply(model,stack,maps.wear,true)
		assert(is_equal_approx(shell.get_instance_shader_parameter("item_condition"),float(n)*.01))
		await capture("condition_"+str(n))
	stack.durability = maximum*.25
	var restored := ItemStack.from_dict(JSON.parse_string(JSON.stringify(stack.to_dict())))
	assert(is_equal_approx(Condition.ratio(restored),.25))
	var loadout := Loadout.new()
	assert(loadout.equip("helmet",restored))
	var worn := ItemModels.worn_helmet(restored.id)
	assert(condition.apply(worn,restored,maps.wear,true)==1)
	worn.free()
	var grid := InvGrid.new(4,4)
	assert(grid.add_auto(loadout.unequip("helmet")))
	assert(grid.contains(restored))
	var inspect := Preview.new()
	get_tree().root.add_child(inspect)
	inspect.inspect(restored)
	assert(condition.apply(inspect.pivot,restored,maps.wear,true)==1)
	inspect.vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	await capture("inventory")
	inspect.free()
	report.round_trip = "ItemStack JSON, Loadout, InvGrid, inspection"
	var copies: Array[Node3D] = []
	model.visible = false
	for i in 48:
		var other := ItemModels.build_stack(stack)
		add_child(other)
		other.position = Vector3(i%8-3.5,0,floori(i/8.0)-2.5)*box.size.length()
		copies.append(other)
	camera.position = box.get_center()+Vector3(.2,6,3)
	camera.look_at(box.get_center())
	camera.size = box.size.length()*6.5
	report.static_48 = await measure()
	for i in copies.size():
		stack.durability = maximum*float(i%5)*.25
		assert(condition.apply(copies[i],stack,maps.wear,true)==1)
		var other := copies[i].find_child("Shell",true,false) as MeshInstance3D
		assert(other.material_override == shell.material_override)
	var first := copies[0].find_child("Shell",true,false) as MeshInstance3D
	assert(first.get_instance_shader_parameter("item_condition")==0.0)
	assert(shell.get_instance_shader_parameter("item_condition")==1.0)
	await capture("stress")
	report.dynamic_48 = await measure()
	report.gpu_budget = report.static_48.gpu_ms>0 and report.dynamic_48.gpu_ms>0 and report.dynamic_48.gpu_ms<=1.05*report.static_48.gpu_ms
	assert(condition.apply(model,stack,null,false)==0)
	assert(shell.material_override==condition.source)
	for copy in copies:
		copy.free()
