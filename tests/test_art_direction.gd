extends RefCounted

var t
const Library := preload("res://tools/art_direction/eden_materials.gd")
const Look := preload("res://tools/art_direction/eden_profile.gd")
const Surfaces := preload("res://tools/loot/surfaces.gd")

func test_loot_finishes() -> void:
	for id: String in ItemDB.items:
		var model := ItemModels.build(id)
		Surfaces.check(model,id,t.check)
		model.free()

func test_sewing_follows_the_asset_family() -> void:
	for category in ["backpack","armor","clothing","rig"]:
		t.check(Surfaces.sewn("new_design",category),category+" can use a new ID")
	t.check(not Surfaces.sewn("new_design","electronics"),"hard goods do not receive fabric panels")
	t.check(not Surfaces.sewn("armor_leather","armor"),"imported leather keeps its own UVs")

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
