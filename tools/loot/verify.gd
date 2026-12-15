extends Node
## Capture exact, unscaled GridView cells. Include finishes, HD and runtime custom icons.
const DIR := "res://.tmp/loot_cells/"
var errors := 0
var checks := 0
var tailored := 0
var vp := SubViewport.new()
var job := []
var grid := Control.new()

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		printerr("FAIL ",message)

func _ready() -> void:
	Profile.save_path = "user://loot_validation_%d.json" % OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	vp.size = Vector2i(1280,1200)
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(vp)
	vp.add_child(grid)
	grid.size = vp.size
	grid.draw.connect(draw_cells)
	WeaponModels.hd = false
	for id in ItemDB.items:
		var d := ItemDB.get_def(id)
		var stack := ItemStack.create(id)
		var snapshot := stack.to_dict()
		var obj := ItemModels.build_stack(stack)
		check_surface(obj,id)
		var bounds := ItemModels.visual_bounds(obj)
		check(bounds.has_volume() and absf(bounds.position.y) < .002,id+" base")
		check(stack.to_dict()==snapshot,id+" visual build mutated stack")
		obj.free()
		if ItemModels.has_worn_gear(id) or d.category=="helmet":
			var gear := ItemModels.worn_helmet(id) if d.category=="helmet" else ItemModels.worn_gear(id)
			check(ItemModels.visual_bounds(gear).has_volume(),id+" equipped")
			gear.free()
		if d.get("stack",1)>1:
			check(ItemIcons.for_stack(stack)==ItemIcons.for_stack(ItemStack.create(id,d.stack)),id+" quantity")
		for finish in [""] + d.get("part",{}).get("finishes",[]):
			var key: String = id+("__"+finish if finish!="" else "")
			var current := ItemStack.create(id)
			current.finish = finish
			var tex := ItemIcons.for_stack(current)
			check(tex!=null and tex.resource_path.ends_with("/"+key+".png"),key+" source")
			if tex:
				check(ItemIcons.used(tex).has_area(),key+" alpha")
				check(ItemIcons.for_stack(current,true).get_image().get_used_rect().size==Vector2i(ItemIcons.used(tex).size.y,ItemIcons.used(tex).size.x),key+" rotated")
			job.append([key,current])
			if job.size()==25:
				await flush()
	await flush()
	print("Sewn masks ",tailored)
	check(ItemModels._products.size()<=ItemModels.PRODUCT_CACHE_LIMIT,"bounded product cache")
	WeaponModels.hd = true
	job.append(["rifle_ak47__hd",ItemStack.create("rifle_ak47")])
	await flush()
	WeaponModels.hd = false
	var custom := ItemStack.create("rifle_ak47")
	custom.parts.clear()
	var first := ItemIcons.for_stack(custom)
	var second := ItemIcons.for_stack(custom,true)
	for i in 15:
		await RenderingServer.frame_post_draw
	check(first == ItemIcons.for_stack(custom),"assembly cache")
	check(first.get_image().get_data()!=ItemIcons.large(custom.id).get_image().get_data(),"customized stack updated")
	check(second.get_image().get_used_rect().has_area(),"rotated assembly")
	check(not ItemIcons._running and ItemIcons._requests.is_empty(),"drained viewport")
	print("ART CHECKS ",checks," FAILURES ",errors)
	get_tree().quit(int(errors!=0))

func check_surface(model: Node3D, id: String) -> void:
	var needs_sewing := id.begins_with("cloth_") or id in ["armor_soft","armor_plate","rig_chest","bag_frame","bag_hiker","bag_sling","med_kit"]
	var found := false
	var stitched := false
	for mi: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		if not mi.mesh:
			continue
		for i in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(i) as ShaderMaterial
			if not mat or not mat.shader or mat.shader.resource_path not in ["res://shaders/loot.gdshader","res://shaders/equipment.gdshader"]:
				continue
			found = found or mat.get_shader_parameter("patina") is Texture2D
			if needs_sewing and mat.shader==ItemModels.FINISH:
				var map := mat.get_shader_parameter("sewing") as Texture2D
				stitched = stitched or (map!=null and map.resource_path.ends_with("/"+id+".png") and map.get_height()==2*map.get_width())
	if needs_sewing:
		check(stitched,id+" missing front/back fabric map")
		tailored += int(stitched)
	if ItemDB.get_def(id).category not in ["weapon","part"]:
		check(found,id+" missing wear material")

func draw_cells() -> void:
	grid.draw_rect(Rect2(Vector2.ZERO,grid.size),Color("151e16"))
	for i in job.size():
		var s: ItemStack = job[i][1]
		var rect := Rect2(Vector2(i%5*256,i/5*240),Vector2(s.footprint(false))*GridView.CELL)
		ItemDraw.draw_item(grid,s,rect)
		job[i].append(Rect2i(rect))

func flush() -> void:
	if job.is_empty():
		return
	grid.queue_redraw()
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var image := vp.get_texture().get_image()
	for row in job:
		check(row.size()>=3 and image.get_region(row[2]).save_png(DIR+row[0]+".png")==OK,"grid "+row[0])
	job.clear()
