extends RefCounted

var t
const Library := preload("res://tools/art_direction/eden_materials.gd")
const Look := preload("res://tools/art_direction/eden_profile.gd")
const Surfaces := preload("res://tools/loot/surfaces.gd")

func test_jcc_issue_finishes() -> void:
	var seen := {}
	for row: Array in preload("res://tools/loot/jcc_sheet.gd").ROWS.values():
		for id: String in row:
			t.check(ItemDB.has(id) and not seen.has(id), id + " listed once")
			seen[id] = true
			var stack := ItemStack.create(id)
			var icon := ItemIcons.for_stack(stack)
			t.check(icon != null and icon.resource_path.ends_with("/"+id+".png"), id + " icon")
			var model := ItemModels.build_stack(stack)
			Surfaces.check(model,id,t.check)
			var bounds := ItemModels.visual_bounds(model)
			t.check(bounds.has_volume() and absf(bounds.position.y) < .002, id + " sits on the ground")
			var half := ItemModels.place_issue_drop(model,id)
			var drop := ItemModels.visual_bounds(model)
			t.check(drop.get_center().is_equal_approx(Vector3.UP * half.y) and drop.size.is_equal_approx(2 * half),
				id + " world pickup bounds")
			if id.begins_with("armor_jcc_") or id.begins_with("rig_jcc_"):
				_check_cut_panels(model,id)
				var mount := ItemModels.worn_gear(id,true)
				_check_cut_panels(mount,id+"_bare")
				mount.free()
			model.free()
	t.eq(seen.size(),26,"complete JCC issue sheet")

func test_field_equipment_finishes() -> void:
	var seen := {}
	for row: Array in preload("res://tools/loot/jcc_sheet.gd").FIELD.values():
		for id: String in row:
			t.check(ItemDB.has(id) and not seen.has(id), id + " listed once")
			seen[id] = true
			var loose := ItemModels.build(id)
			var category := ItemDB.category(id)
			var worn := ItemModels.worn_helmet(id) if category=="helmet" else ItemModels.worn_gear(id)
			for model: Node3D in [loose,worn]:
				Surfaces.check(model,id,t.check)
				t.check(ItemModels.visual_bounds(model).has_volume(),id+" geometry")
				for part: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
					var mat := part.material_override as ShaderMaterial
					var sheet := mat.get_shader_parameter("artwork") as Texture2D
					if part.mesh.resource_name == "helmet_haha":
						t.check(sheet and sheet.resource_path.ends_with("helmet_haha.png"),id+" woodland cover")
					elif not part.mesh.resource_name.ends_with("_harness"):
						t.check(sheet and sheet.resource_path.ends_with("field_stamps.png"),id+" field artwork")
			if category in ["armor","rig"]:
				_check_cut_panels(loose,id)
				var mounted := ItemModels.worn_gear(id,true)
				_check_cut_panels(mounted,id+"_bare")
				mounted.free()
			var half := ItemModels.place_issue_drop(loose,id)
			t.check(ItemModels.visual_bounds(loose).get_center().is_equal_approx(Vector3.UP*half.y),id+" grounded")
			loose.free()
			worn.free()
	for id: String in ItemDB.items:
		if ItemDB.category(id) in ["helmet","armor","rig","backpack"] and not id.contains("jcc_"):
			t.check(seen.has(id),id+" included in review")

func _check_cut_panels(model: Node3D, key: String) -> void:
	var parts := model.find_children("*","MeshInstance3D",true,false)
	t.eq(parts.size(),1,key+" single mesh")
	for part: MeshInstance3D in parts:
		t.eq(part.mesh.get_surface_count(),1,key+" single surface")
		var mat := part.material_override as ShaderMaterial
		var chart := mat.get_shader_parameter("sewing") as Texture2D
		t.check(chart != null and chart.resource_path.ends_with("/"+key+".png") and chart.get_image().has_mipmaps(),key+" seam map")
		t.check(mat.get_shader_parameter("cut_panels") == true,key+" uses fabric UVs")
		var data := part.mesh.surface_get_arrays(0)
		var uv: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
		var colors: PackedColorArray = data[Mesh.ARRAY_COLOR]
		var cloth := 0
		var stray := 0
		for i in uv.size():
			var code := roundi(colors[i].a * 8.0)
			if code >= 4 or uv[i] == Vector2.ZERO:
				continue # print or unsewn surface
			if code == 1 and Rect2(0,0,1,1).has_point(uv[i]):
				cloth += 1
			else:
				stray += 1
		t.check(cloth > 0,key+" contains sewn fabric")
		t.eq(stray,0,key+" no stitching on hard surfaces or outside the chart")

func test_loot_finishes() -> void:
	for id: String in ItemDB.items:
		var model := ItemModels.build(id)
		Surfaces.check(model,id,t.check)
		model.free()

func test_sewing_follows_the_asset_family() -> void:
	for category in ["backpack","armor","clothing","rig"]:
		t.check(Surfaces.sewn("new_design",category),category+" can use a new ID")
	t.check(not Surfaces.sewn("new_design","electronics"),"hard goods do not receive fabric panels")
	t.check(Surfaces.sewn("armor_leather","armor"),"leather vest has fitted sewing patterns")

func test_unfinished_item_is_rejected() -> void:
	var model := Node3D.new()
	var placeholder := MeshInstance3D.new()
	placeholder.mesh = BoxMesh.new()
	placeholder.material_override = StandardMaterial3D.new()
	model.add_child(placeholder)
	var issues := []
	Surfaces.check(model, "armor_plate", func(ok, message):
		if not ok:
			issues.append(message))
	t.eq(issues.size(), 2, "untextured carrier is missing both wear and sewing")
	model.free()

func test_materials_are_opt_in_and_cached() -> void:
	var library := Library.new()
	var source := PbrLib.get_mat("pbr_concrete@weathered") as ShaderMaterial
	var original_texture: Texture2D = source.get_shader_parameter("albedo_tex")
	var original_repeat: float = source.get_shader_parameter("repeats")
	var preview := library.material(source) as ShaderMaterial
	t.check(preview != source, "preview has its own material")
	t.check(preview.shader != source.shader, "preview has its own shader")
	t.eq(library.material(source), preview, "material reuse avoids new draw state per instance")
	t.eq(source.get_shader_parameter("albedo_tex"), original_texture, "source texture is untouched")
	t.eq(source.get_shader_parameter("repeats"), original_repeat, "source density is untouched")
	var texture := preview.get_shader_parameter("albedo_tex") as Texture2D
	t.eq(texture.get_width(), 256, "preview environmental texture is 256")
	t.check(texture.get_image().has_mipmaps(), "nearest sampling retains distance mipmaps")
	t.eq(preview.get_shader_parameter("repeats"), 0.5, "preview is 128 texels/m")
	t.check(preview.shader.code.contains("filter_nearest_mipmap"), "nearest mipmap sampler is explicit")
	for name: String in Library.FAMILIES:
		var result := library.family(name)
		t.check(result != null, name + " resolves")
		t.eq(result, library.family(name), name + " is shared within the opt-in library")
	var clean := library.family("concrete", 0) as ShaderMaterial
	var infected := library.family("concrete", 0, true) as ShaderMaterial
	t.check(clean != infected, "condition and contamination are independent")
	t.eq(infected.get_shader_parameter("contam"), 0.65, "contamination is explicit")

func test_batch_and_collisions_are_preserved() -> void:
	var root := Node3D.new()
	var mesh := BoxMesh.new()
	mesh.material = PbrLib.get_mat("pbr_wood@aged")
	var original := MultiMesh.new()
	original.transform_format = MultiMesh.TRANSFORM_3D
	original.mesh = mesh
	original.instance_count = 1
	var transform := Transform3D(Basis.IDENTITY, Vector3(1, 2, 3))
	original.set_instance_transform(0, transform)
	var stored_transform := original.get_instance_transform(0)
	if DisplayServer.get_name() != "headless":
		t.eq(stored_transform, transform, "renderer stores the requested batch transform")
	else:
		print("ART limitation: headless dummy renderer reads identity even before conversion; graphical transform check required")
	var batch := MultiMeshInstance3D.new()
	batch.multimesh = original
	root.add_child(batch)
	var collision := CollisionShape3D.new()
	collision.shape = BoxShape3D.new()
	root.add_child(collision)
	var shape := collision.shape
	Library.new().apply(root)
	t.eq(batch.multimesh, original, "existing batches retain their source resources")
	t.eq(batch.multimesh.get_instance_transform(0), stored_transform, "batch transform is unchanged")
	t.eq(original.mesh, mesh, "original batch mesh is unchanged")
	t.eq(collision.shape, shape, "collision is unchanged")
	root.free()

func test_profile_does_not_mutate_shared_environment() -> void:
	var root := Node3D.new()
	var world := WorldEnvironment.new()
	var original := Environment.new()
	original.ssao_enabled = false
	world.environment = original
	root.add_child(world)
	var haze := FogVolume.new()
	root.add_child(haze)
	Look.apply(root, "high")
	t.check(world.environment != original, "environment is duplicated")
	t.check(world.environment.ssao_enabled and not original.ssao_enabled, "AO cannot leak into another map")
	t.check(haze.visible, "high retains localized fog")
	Look.apply(root, "low")
	t.check(not world.environment.ssao_enabled and not world.environment.volumetric_fog_enabled, "low disables expensive effects")
	t.check(not haze.visible, "low hides local fog volumes")
	for quality: String in Look.TIERS:
		Look.apply(root, quality)
		var e := world.environment
		t.check(e.fog_enabled and e.fog_mode == Environment.FOG_MODE_DEPTH, quality + " retains distance fog")
		t.eq(e.fog_depth_begin, 6.0, "nearby interactions stay clear")
		t.eq(e.fog_depth_end, 90.0, "distant scenery disappears into mist")
		t.eq(e.fog_depth_curve, 2.0, "fog builds gently nearby and steepens in the distance")
		t.eq(e.fog_density, 1.0, "far fog is fully dense")
		t.eq(e.fog_sky_affect, 1.0, "sky and distant geometry blend into the mist")
	t.check(not original.fog_enabled, "fog cannot leak into the shared environment")
	root.free()
