extends RefCounted
## Every weapon loads its asset with the parts and markers the viewmodel
## animation needs, in the right orientation and with the default sights.

var t

## model -> expected length in metres
const MODELS := {"rook": 1.05, "rifle": 1.1, "smg": 0.69, "shotgun": 1.0, "pistol": 0.19, "m1911": 0.21, "m4": 0.84,
		"ak47": 0.88, "rem700": 1.1, "coachgun": 0.72, "vektor_m45": 0.69}
## Loaded one round at a time: "Mag" is a hidden procedural round, not a cut magazine.
const SINGLE_ROUND := ["shotgun", "rem700", "coachgun"]

func test_equipment_surfaces() -> void:
	for id in ItemDB.items:
		var d: Dictionary = ItemDB.items[id]
		var model: Node3D
		if d.has("weapon"):
			model = WeaponModels.build_stack(ItemStack.create(id))
		elif d.has("part"):
			model = WeaponModels.build_part(d.part.get("set", d.part.platform), d.part.model)
		else:
			continue
		t.check(_has_finish(model), "%s has prepared equipment surfaces" % id)
		model.free()
	var previous := WeaponModels.hd
	WeaponModels.hd = true
	var hd := WeaponModels.build("ak47")
	WeaponModels.hd = previous
	t.check(hd.get_meta("hd", false), "experimental HD source remains accessible")
	hd.free()

func test_slr_source_material_response() -> void:
	var item := ItemStack.create("rifle_slr")
	for allow_hd in [false, true]:
		var model := WeaponModels.build_stack(item, allow_hd)
		var sheets := {}
		for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			for i in mesh.mesh.get_surface_count():
				var active := mesh.get_active_material(i) as ShaderMaterial
				if not active or active.shader != WeaponModels.EquipmentSurface.SURFACE:
					continue
				var paint := active.get_shader_parameter("paint") as Texture2D
				if not paint or paint.resource_path.get_base_dir() != "res://assets/weapons/slr":
					continue
				var sheet := paint.resource_path.get_file().trim_suffix("_paint.jpg")
				if sheet not in WeaponModels.EquipmentSurface.SLR_SPEC_GLOSS_SHEETS:
					continue
				sheets[sheet] = true
				var response := active.get_shader_parameter("orm") as Texture2D
				var normal := active.get_shader_parameter("relief") as Texture2D
				t.check(active.get_shader_parameter("source_spec_gloss"), sheet + " uses the recovered source response")
				t.check(not active.get_shader_parameter("has_occlusion"), sheet + " red is specular, not AO")
				t.check(response != null and response.resource_path.ends_with(sheet + "_orm.jpg"), sheet + " keeps its response map")
				t.check(normal != null and normal.resource_path.ends_with(sheet + "_normal.jpg"), sheet + " keeps its normal map")
		t.eq(sheets.size(), WeaponModels.EquipmentSurface.SLR_SPEC_GLOSS_SHEETS.size(), "all original SLR sheets are routed")
		model.free()
	var upgrade := WeaponModels.build_part("slr", "cqb")
	for mesh: MeshInstance3D in upgrade.find_children("*", "MeshInstance3D", true, false):
		for i in mesh.mesh.get_surface_count():
			var active := mesh.get_active_material(i) as StandardMaterial3D
			t.check(active != null and active.ao_enabled, "newer SLR upgrade retains authored native ORM")
	upgrade.free()

func _has_finish(model: Node3D) -> bool:
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var active := mi.get_active_material(i)
			# EquipmentSurface preserves native glTF finishes with baked occlusion.
			var native := active as StandardMaterial3D
			if _has_packed_finish(native, mi.mesh, i):
				return true
			var mat := active as ShaderMaterial
			if mat and mat.shader == WeaponModels.EquipmentSurface.SURFACE:
				var arrays := mi.mesh.surface_get_arrays(i)
				return arrays[Mesh.ARRAY_TEX_UV2] != null and arrays[Mesh.ARRAY_INDEX] != null
	return false

func _has_packed_finish(mat: StandardMaterial3D, mesh: Mesh, surface: int) -> bool:
	if not mat or not mat.ao_enabled or not mat.ao_texture:
		return false
	var attributes := mesh.surface_get_arrays(surface)
	return attributes[Mesh.ARRAY_TEX_UV] != null and attributes[Mesh.ARRAY_TANGENT] != null \
		and attributes[Mesh.ARRAY_INDEX] != null and mat.albedo_texture != null \
		and mat.normal_enabled and mat.normal_texture != null \
		and mat.roughness_texture == mat.ao_texture and mat.metallic_texture == mat.ao_texture

func test_armory_texture_resolutions() -> void:
	# Check imported dimensions so a size cap in either the converter or Godot fails here.
	var atlases := {
		4096: ["ak105/ak", "aks74u/aksu-74_final_material_001", "ghm9/ghm9",
			"as_val/t_asval_externals", "as_val/t_asval_internals", "l115a3/l115a3",
			"l115a3/scope_bar", "m200/material", "m200/td_checker", "m249/m249_diy",
			"m249_para/m249_diy", "qbz191/qbz_defaultmaterial", "qbz191/magazine_material_001",
			"qbz97/dg_56_gun_lp_gun"],
		2048: ["as_val/t_asval_magazine", "as_val/t_asval_stock", "qbz97/dg_56_gun_lp_magazine",
			"slr/barrel", "slr/bolt", "slr/buffer", "slr/buttstock", "slr/charging_handle",
			"slr/flashlight", "slr/hand_guard", "slr/iron_sight", "slr/lower_2", "slr/lower_receiver",
			"slr/magazine", "slr/magpul", "slr/mount", "slr/picatinny_rail", "slr/pistol_grip",
			"slr/silencer", "slr/upper_receiver", "fmg9/gun", "vss/vss_test_main", "vss/vss_test_etc"],
		1024: ["slr/dust_cover", "qbz97/dg_56_gun_lp_barrel", "qbz97/dg_56_gun_lp_grip",
			"qbz97/dg_56_gun_lp_muzzle", "qbz97/dg_56_gun_lp_stock"],
		512: ["slr/lens", "slr/metal"],
	}
	for size in atlases:
		for atlas in atlases[size]:
			for layer in ["paint", "normal", "orm"]:
				var path := "res://assets/weapons/%s_%s.jpg" % [atlas, layer]
				var texture := load(path) as Texture2D
				t.eq(texture.get_size() if texture else Vector2.ZERO, Vector2(size, size), path)

func test_native_art_sets_have_complete_materials() -> void:
	# The supplied P9 has 8,357 triangles including a parked second magazine
	# and cartridge. Neither belongs in a world or inventory assembly.
	var budgets := {"pistol_p9": Vector2i(7161, 7161), "shotgun_farmhand": Vector2i(12000, 25000),
		"rifle_rem700": Vector2i(18000, 35000), "rifle_galil": Vector2i(15000, 30000),
		"rifle_ak47": Vector2i(15000, 30000),
		"rifle_ak105": Vector2i(17825, 17825),
		"rifle_aks74u": Vector2i(54112, 54112),
		"rifle_m16_service": Vector2i(15000, 30000)}
	for id in ["rifle_parallax", "rifle_m16_service", "smg_hornet", "smg_vektor_m45",
			"pistol_p9", "shotgun_farmhand", "rifle_rem700", "rifle_galil", "rifle_ak47", "rifle_ak105", "rifle_aks74u"]:
		var model := WeaponModels.build_stack(ItemStack.create(id))
		var count := 0
		var triangles := 0
		for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			# These two assemblies use a separate procedural visual during the reload pose.
			if id in ["shotgun_farmhand", "rifle_rem700"]:
				var pose := model.get_node("Mag") as Node3D
				if pose.is_ancestor_of(mi):
					t.check(not pose.visible, "%s procedural pose starts hidden" % id)
					continue
			for i in mi.mesh.get_surface_count():
				var mat := mi.get_active_material(i) as StandardMaterial3D
				t.check(_has_packed_finish(mat, mi.mesh, i), "%s %s surface %d has packed PBR" % [id, mi.name, i])
				if id in ["rifle_ak105", "rifle_aks74u"] and mat:
					for texture: Texture2D in [mat.albedo_texture, mat.normal_texture, mat.ao_texture]:
						t.check(texture != null and texture.get_size() == Vector2(4096, 4096),
							"%s %s keeps its 4K texture maps" % [id, mi.name])
				triangles += mi.mesh.surface_get_array_index_len(i) / 3
				count += 1
		t.check(count > 0, "%s has textured surfaces" % id)
		if budgets.has(id):
			var limits: Vector2i = budgets[id]
			t.check(triangles >= limits.x and triangles <= limits.y, "%s art budget (%d)" % [id, triangles])
		model.free()

func test_hd_world_and_camera_models() -> void:
	var previous := WeaponModels.hd
	WeaponModels.hd = true
	var item := ItemStack.create("rifle_ak47")
	var world := WeaponModels.build_stack(item)
	var camera := WeaponModels.build_stack(item, false)
	item.parts.erase("stock")
	var stripped := WeaponModels.build_stack(item)
	item.parts.stock = ItemStack.create("part_ak_stock_skeleton")
	var custom := WeaponModels.build_stack(item)
	WeaponModels.hd = previous
	t.check(world.get_meta("hd", false), "HD preview remains available in the world")
	t.check(not world.has_node("Part_stock") and not world.has_node("Part_handguard"), "no duplicate art over HD preview")
	t.check(not camera.get_meta("hd", false), "camera can use the reviewed mesh independently")
	t.check(camera.has_node("Part_stock") and camera.has_node("Part_handguard"), "camera uses both modular meshes")
	t.check(not stripped.get_meta("hd", false) and not stripped.has_node("Part_stock"), "HD setting respects empty slots")
	t.check(not custom.get_meta("hd", false) and custom.has_node("Part_stock"), "custom AK uses modular art in HD mode")
	world.free()
	camera.free()
	stripped.free()
	custom.free()

func test_packed_accessory_materials() -> void:
	var items: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/attachments.json")).items
	for id in items:
		if not items[id].has("part"):
			continue
		var model := ItemModels.build(id)
		var surfaces := 0
		for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			for i in mi.mesh.get_surface_count():
				var mat := mi.get_active_material(i) as StandardMaterial3D
				if mat and mat.resource_name in ["SightGlass", "Lens glass"]:
					var expected := BaseMaterial3D.TRANSPARENCY_ALPHA if mat.resource_name == "SightGlass" else BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
					t.check(mat.transparency == expected and mat.albedo_color.a < 1.0,
							"%s keeps transparent glass" % id)
					continue
				if mat and (mat.resource_name.contains("Optical coating") or mat.resource_name.contains("Eidolon indicator")):
					t.check(not mat.normal_enabled, "%s keeps its smooth display finish" % id)
					continue
				t.check(_has_packed_finish(mat, mi.mesh, i), "%s surface %d has packed PBR" % [id, i])
				surfaces += 1
		t.check(surfaces > 0, "%s has textured surfaces" % id)
		model.free()

func test_catalog_finish_maps() -> void:
	var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/attachments.json")).items
	for finish in ["black", "olive", "tan", "worn"]:
		var paint := load(WeaponModels.FINISH_PATH % finish) as StandardMaterial3D
		var painted := 0
		for id in catalog:
			if not catalog[id].has("part"):
				continue
			var part: Dictionary = catalog[id].part
			var model := WeaponModels.build_part(String(part.get("set", part.platform)), String(part.model), part.get("hides", []), finish)
			for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
				for i in mi.mesh.get_surface_count():
					var mat := mi.get_active_material(i) as StandardMaterial3D
					if mat and mat.resource_name == "Lens glass":
						t.check(mat.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS and mat.albedo_color.a < 1.0, "%s keeps its glass in %s" % [id, finish])
						continue
					if mat and (mat.resource_name == "SightGlass" or mat.resource_name.contains("Optical coating") or mat.resource_name.contains("Eidolon indicator")):
						continue
					t.check(_has_packed_finish(mat, mi.mesh, i), "%s keeps packed textures in %s" % [id, finish])
					if mat and mat.albedo_texture == paint.albedo_texture:
						painted += 1
			model.free()
		t.check(painted > 0, "%s is visible on customizable surfaces" % finish)
		t.check(not paint.normal_enabled and not paint.ao_enabled, "shared finish remains independent of the atlas")

func test_weapon_assets_load() -> void:
	for m in MODELS:
		var w := WeaponModels.build(m)
		t.check(String(w.get_meta("real", "")) != "", "%s uses its cmodel asset" % m)
		t.check(String(w.get_meta("sight_kind", "")) in ["iron", "bead"], "%s is bare: no optic" % m)
		for part in ["Body", "Mag", "Action"]:
			t.check(w.get_node_or_null(part) is Node3D, "%s has %s" % [m, part])
		var body_meshes := w.get_node("Body").find_children("*", "MeshInstance3D", true, false)
		t.check(not body_meshes.is_empty(), "%s body has a mesh" % m)
		for mk in ["Muzzle", "Sight", "GripR", "GripL"]:
			t.check(w.get_node_or_null(mk) is Marker3D, "%s has marker %s" % [m, mk])
		var muzzle := (w.get_node("Muzzle") as Marker3D).position
		var sight := (w.get_node("Sight") as Marker3D).position
		var grip := (w.get_node("GripR") as Marker3D).position
		t.check(muzzle.z < -0.05, "%s muzzle points along -Z (%.2f)" % [m, muzzle.z])
		t.check(sight.z > muzzle.z and grip.y < sight.y, "%s sight behind the muzzle, grip below the sight" % m)
		var aabb := _aabb(w)
		t.check(absf(aabb.size.z - MODELS[m]) < MODELS[m] * 0.35, "%s is real-world size (%.2f m long)" % [m, aabb.size.z])
		if m not in SINGLE_ROUND and m != "rook":
			var mag := w.get_node("Mag") as Node3D
			t.check(not mag.find_children("*", "MeshInstance3D", true, false).is_empty(), "%s magazine is a separate mesh" % m)
		w.free()
	var proc := WeaponModels.build("smg", true)
	t.eq(String(proc.get_meta("real", "")), "", "procedural fallback still builds")
	proc.free()

## The supplied AK exterior has a standalone and a modular export.
func test_ak47_parts() -> void:
	var w := WeaponModels.build("ak47")
	t.check(w.get_node_or_null("Trigger") is Node3D, "ak47 has a separate trigger")
	var tris := 0
	var mats := {}
	for mi in w.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = mi.mesh
		for s in mesh.get_surface_count():
			tris += mesh.surface_get_arrays(s)[Mesh.ARRAY_INDEX].size() / 3
			var material := mesh.surface_get_material(s) as StandardMaterial3D
			if material != null and material.albedo_texture != null:
				mats[material.resource_name.to_lower()] = material
	t.eq(tris, 19307, "complete supplied AK exterior")
	var assembled := WeaponModels.build_stack(ItemStack.create("rifle_ak47"), false)
	var assembled_tris := 0
	for mi: MeshInstance3D in assembled.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			assembled_tris += mi.mesh.surface_get_array_index_len(i) / 3
	# Only the standalone export retains the supplied wooden fore-end.
	var replacement := WeaponModels.build_part("attachments", "ak47/wooden_handguard")
	var replacement_tris := 0
	for mi: MeshInstance3D in replacement.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			replacement_tris += mi.mesh.surface_get_array_index_len(i) / 3
	replacement.free()
	t.check(assembled.has_node("Part_handguard") and replacement_tris > 0, "factory AK uses new wood")
	t.eq(assembled_tris, tris - 1729 + replacement_tris, "factory AK replaces exactly one original handguard")
	assembled.free()
	for name in ["bakelite", "hardwood", "blued steel"]:
		t.check(mats.keys().any(func(material_name: String) -> bool: return material_name.contains(name)),
			"ak47 keeps its textured %s material" % name)
	var muzzle: Vector3 = w.get_node("Muzzle").position
	var sight: Vector3 = w.get_node("Sight").position
	var box := _aabb(w)
	t.check(absf(muzzle.z - box.position.z) < 0.002, "ak47 muzzle marker is at the muzzle tip")
	t.check(absf(sight.x) < 0.0005 and absf(muzzle.x) < 0.0005, "ak47 sights and bore are centred")
	var action := w.get_node("Action") as Node3D
	var knob := action.transform * _aabb(action)
	# The imported Action group includes a central panel. Check the exposed
	# asymmetry instead of requiring the entire group to lie on one side.
	t.check(knob.end.x > 0.02 and knob.end.x > 2.0 * absf(knob.position.x), "AK animation projects to camera right")
	var magazine := w.get_node("Mag") as Node3D
	var mag := magazine.transform * _aabb(magazine)
	t.check(mag.end.y < 0.02 and mag.position.y < -0.15, "ak47 magazine hangs from its seat")
	var body := w.get_node("Body") as Node3D
	var eye := sight + Vector3.BACK * 0.22
	var above_post := Vector3(0, sight.y, -0.508)
	t.check(not _view_ray_hits(body, eye, above_post), "ak47 view clears the front post at screen centre")
	for side in [-1.0, 1.0]:
		var next_to_post := above_post + Vector3(side * 0.006, -0.0025, 0)
		t.check(not _view_ray_hits(body, eye, next_to_post), "ak47 view is open beside the front post")
	t.check(_view_ray_hits(body, eye, above_post + Vector3.DOWN * 0.0022),
		"ak47 front post is visible just under screen centre")
	w.free()

func _view_ray_hits(body: Node3D, eye: Vector3, point: Vector3) -> bool:
	for instance: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		var transform := (body.transform * instance.transform).affine_inverse()
		var start := transform * eye
		var direction := (transform * point - start).normalized()
		var faces := instance.mesh.get_faces()
		# Millimetres keep the small triangles of a sight post above the
		# intersection routine's parallel-ray tolerance.
		start *= 1000.0
		for index in range(0, faces.size(), 3):
			if Geometry3D.ray_intersects_triangle(start, direction, faces[index] * 1000.0,
					faces[index + 1] * 1000.0, faces[index + 2] * 1000.0) != null:
				return true
	return false

func test_aks74u_sight_picture() -> void:
	var model := WeaponModels.build_stack(ItemStack.create("rifle_aks74u"))
	var body := model.get_node("Body") as Node3D
	var sight: Vector3 = model.get_node("Sight").position
	var eye := sight + Vector3.BACK * 0.22
	var post := Vector3(0, sight.y - 0.002, -0.31)
	t.check(not _view_ray_hits(body, eye, Vector3(0, sight.y, post.z)), "74U centre clears the post")
	t.check(_view_ray_hits(body, eye, post), "74U post visible below centre")
	for side in [-1.0, 1.0]:
		t.check(not _view_ray_hits(body, eye, post + Vector3(side * 0.004, -0.003, 0)),
			"74U rear notch clears the view beside the post")
	model.free()

func test_ak105_single_magazine_and_motion() -> void:
	_check_545_motion("rifle_ak105", 1332, -0.43)
	_check_545_motion("rifle_aks74u", 5146, -0.31)

func _check_545_motion(id: String, triangles: int, front_z: float) -> void:
	Profile.new_profile()
	var arena := DPMArena.new()
	t.add_child(arena)
	var gun := ItemStack.create(id)
	arena.player.loadout.slots.primary = gun
	var w := arena.player.weapons
	w.equip_initial()
	t.check(w._ak != null and w._handling.ak, id + " selects both AK motion and AK handling")
	t.eq(w.wdef.mag, 30, "single 30-round magazine")
	t.eq(gun.ammo_type, "ammo_545x39", id + " default ammunition")
	var mag := w.model.get_node("Mag") as Node3D
	t.eq(mag.get_child_count(), 1, "one seated magazine")
	var mesh := mag.get_child(0) as MeshInstance3D
	t.eq(mesh.mesh.surface_get_array_index_len(0), triangles * 3, "only the original primary magazine")
	var width := 0.0243 if id == "rifle_ak105" else 0.0297
	t.check(absf(_aabb(mag).size.x - width) < 0.0005, id + " single magazine width")
	var sight: Vector3 = w.model.get_node("Sight").position
	var eye := sight + Vector3.BACK * 0.22
	var body := w.model.get_node("Body") as Node3D
	t.check(not _view_ray_hits(body, eye, sight), id + " sight line clears the receiver")
	t.check(_view_ray_hits(body, eye, Vector3(0, sight.y - 0.0018, front_z)),
		id + " front post is visible below screen centre")
	w.state = "idle"
	gun.rounds = 0
	t.check(arena.player.loadout.add_auto(ItemStack.create(gun.ammo_type, 60)), id + " reserve")
	w.start_reload()
	w.state_t = w.reload_total()
	w._process_reload()
	t.eq(gun.rounds, 30, id + " loads one magazine")
	w._fire()
	t.eq(gun.rounds, 29, id + " fires the loaded ammunition")
	t.check(w._ak.shot_time == 0.0, "shot starts the AK-47 clip")
	w.start_reload()
	t.check(w._ak.alternate, "tactical reload selects the alternate AK motion")
	arena.free()

func test_ak47_standalone_viewmodel() -> void:
	var cam := Camera3D.new()
	var vm: Node3D = load("res://scripts/player/ak47_viewmodel.gd").new()
	vm.read_input = false
	cam.add_child(vm)
	t.add_child(cam)
	t.check(vm.magazine != null and vm.charging_handle != null and vm.trigger != null, "viewmodel finds its moving parts")
	t.check(vm.fire() and not vm.fire(), "viewmodel fires at its rate of fire")
	vm._kick = 0.0
	vm._aim_t = 1.0
	vm._place()
	var p: Vector3 = cam.global_transform.affine_inverse() * vm.ads_point.global_position
	t.check(Vector2(p.x, p.y).length() < 0.0005, "aiming puts ADS_Point on the camera axis (%s)" % p)
	vm.reload()
	t.check(not vm.fire(), "no firing during a reload")
	cam.free()

## The UMP-45 is built by tools/weapons/ump45/build_ump45.py from separate, animatable components.
func test_ump45_parts() -> void:
	var w := WeaponModels.build("smg")
	t.check(w.get_node_or_null("Trigger") is Node3D, "ump45 has a separate trigger")
	var tris := 0
	var mats := {}
	for mi in w.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = mi.mesh
		for s in mesh.get_surface_count():
			tris += mesh.surface_get_arrays(s)[Mesh.ARRAY_INDEX].size() / 3
			var finish := mesh.surface_get_material(s) as StandardMaterial3D
			mats[finish] = true
			t.check(finish != null and finish.albedo_texture != null and finish.albedo_texture.get_width() == 2048,
				"Hornet surface uses the 2K atlas")
	t.check(tris >= 12000 and tris <= 20000, "Hornet SMG art budget (%d)" % tris)
	t.eq(mats.size(), 1, "Hornet surfaces share a single packed finish")
	var muzzle: Vector3 = w.get_node("Muzzle").position
	var sight: Vector3 = w.get_node("Sight").position
	var box := _aabb(w)
	t.check(absf(muzzle.z - box.position.z) < 0.002, "ump45 muzzle marker is at the muzzle tip")
	t.check(absf(sight.x) < 0.0005 and absf(muzzle.x) < 0.0005, "ump45 sights and bore are centred")
	var knob: AABB = w.get_node("Action").get_child(0).mesh.get_aabb()
	t.check(knob.position.x < -0.03 and knob.end.x < 0.0, "ump45 charging handle is on the left")
	var mag: AABB = w.get_node("Mag").get_child(0).mesh.get_aabb()
	t.check(mag.end.y < 0.02 and mag.position.y < -0.13, "ump45 magazine hangs from its seat")
	t.check(mag.size.z < 0.055, "ump45 magazine is straight")
	w.free()

func test_ump45_standalone_viewmodel() -> void:
	var cam := Camera3D.new()
	var vm: Node3D = load("res://scripts/player/ump45_viewmodel.gd").new()
	vm.read_input = false
	cam.add_child(vm)
	t.add_child(cam)
	t.check(vm.magazine != null and vm.charging_handle != null and vm.trigger != null, "viewmodel finds its moving parts")
	t.check(vm.fire() and not vm.fire(), "viewmodel fires at its rate of fire")
	vm._kick = 0.0
	vm._aim_t = 1.0
	vm._place()
	var p: Vector3 = cam.global_transform.affine_inverse() * vm.ads_point.global_position
	t.check(Vector2(p.x, p.y).length() < 0.0005, "aiming puts ADS_Point on the camera axis (%s)" % p)
	t.check(vm.muzzle_point.position.z < vm.ads_point.position.z, "barrel points down -Z")
	vm.reload()
	t.check(not vm.fire(), "no firing during a reload")
	cam.free()

func test_vektor_shared_atlas() -> void:
	var textures := []
	var counts := []
	for suffix in ["", "_split"]:
		var source := load("res://assets/weapons/vektor_m45/vektor_m45%s.glb" % suffix) as PackedScene
		var model := source.instantiate()
		var triangles := 0
		for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			for i in mi.mesh.get_surface_count():
				triangles += mi.mesh.surface_get_array_index_len(i) / 3
				var mat := mi.get_active_material(i) as StandardMaterial3D
				var complete := _has_packed_finish(mat, mi.mesh, i)
				t.check(complete, "Vektor %s has a complete atlas" % mi.name)
				if complete:
					var maps := [mat.albedo_texture, mat.normal_texture, mat.ao_texture]
					if textures.is_empty():
						textures = maps
					t.check(maps == textures, "Both Vektor layouts share the same texture resources")
		t.check(triangles >= 12000 and triangles <= 20000, "Vektor SMG art budget (%d)" % triangles)
		counts.append(triangles)
		model.free()
	t.eq(counts[0], counts[1], "Vektor split preserves the full triangle count")

func test_vektor_m45_loadout() -> void:
	var stack := ItemStack.create("smg_vektor_m45")
	var stats := WeaponParts.effective(stack)
	t.eq(int(stats.rpm), 680, "M45 fire rate")
	var damage := float(ItemDB.ammo(stack.ammo_type).damage) * WeaponParts.damage_scale(stats)
	t.check(is_equal_approx(damage, 42.0), "M45 hits for 42 base damage with standard .45")
	t.check(ItemIcons.small(stack.id) != null and ItemIcons.large(stack.id) != null, "M45 has inventory icons")
	var w := WeaponModels.build_stack(stack)
	for part in ["Body", "Mag", "Action", "Trigger"]:
		t.check(not w.get_node(part).find_children("*", "MeshInstance3D", true, false).is_empty(),
			"M45 imports %s mesh for its viewmodel" % part)
	var body := w.get_node("Body") as Node3D
	var sight: Vector3 = w.get_node("Sight").position
	var eye := sight + Vector3.BACK * 0.22
	var front := Vector3(0, sight.y, -0.285)
	t.check(not _view_ray_hits(body, eye, front), "M45 view clears the front post at screen centre")
	t.check(_view_ray_hits(body, eye, front + Vector3.DOWN * 0.002), "M45 front post is just below screen centre")
	w.free()

func _aabb(root: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var xf := Transform3D.IDENTITY
		var n: Node = mi
		while n != null and n != root:
			xf = (n as Node3D).transform * xf
			n = n.get_parent()
		var b: AABB = xf * (mi as MeshInstance3D).mesh.get_aabb()
		if mi.get_parent().name == "Mag" and not (mi.get_parent() as Node3D).visible:
			continue
		out = b if first else out.merge(b)
		first = false
	return out

const ROSTER := ["launcher_rook", "lmg_m249_field", "lmg_m249_para", "pistol_p9", "rifle_ak105", "rifle_ak47", "rifle_aks74u", "rifle_as_val", "rifle_galil", "rifle_l115a3", "rifle_m16_service", "rifle_m200", "rifle_mcx", "rifle_meridian", "rifle_parallax", "rifle_qbz191", "rifle_qbz97", "rifle_rem700", "rifle_slr", "rifle_vss", "shotgun_farmhand", "smg_fmg9", "smg_ghm9", "smg_hornet", "smg_vektor_m45"]
## Built from swappable parts, so they have no fixed stats to record.
const MODULAR := ["lmg_m249_field", "lmg_m249_para", "rifle_ak105", "rifle_aks74u", "rifle_as_val", "rifle_galil", "rifle_l115a3", "rifle_m16_service", "rifle_m200", "rifle_mcx", "rifle_meridian", "rifle_parallax", "rifle_qbz191", "rifle_qbz97", "rifle_slr", "rifle_vss", "smg_fmg9", "smg_ghm9"]

func test_viewmodel_forearm_motion() -> void:
	# These motions used to flip the twist bones while both wrist targets
	# still passed their position checks.
	var arms := PlayerWeapons.ViewHands.new()
	t.add_child(arms)
	for id in ["pistol_p9", "rifle_ak47", "rifle_ak105", "rifle_aks74u"]:
		var w := PlayerWeapons.new()
		w.stack = ItemStack.create(id)
		w.wdef = w.stack.def().weapon
		w.model = WeaponModels.build_stack(w.stack, false)
		w._handling = PlayerWeapons.Handling.new(w.stack, w.model)
		w._clear_time = 1.5
		w._reload_empty = true
		for state in (["inspecting", "reloading", "clearing"] if id == "pistol_p9" else ["reloading", "clearing"]):
			var duration := w.INSPECT_TIME if state == "inspecting" else (w.reload_total() if state == "reloading" else w._clear_time)
			for hz in [30, 60, 120]:
				w.state = state
				w._handling.reset()
				w._pose_pos = w.HIP_POS
				w._pose_rot = Vector3.ZERO
				w._pose_pos_v = Vector3.ZERO
				w._pose_rot_v = Vector3.ZERO
				var peak := 0.0
				var previous := [Quaternion.IDENTITY, Quaternion.IDENTITY]
				var dt := 1.0 / float(hz)
				for i in ceili(duration / dt):
					w.state_t = i * dt
					if id == "pistol_p9" and state == "reloading":
						w.stack.rounds = 1 if w.state_t >= duration * 0.62 else 0
					var sp := w._state_pose()
					w._step_springs(w.HIP_POS + sp[0], sp[1], dt)
					w.model.transform = Transform3D(Basis.from_euler(w._pose_rot), w._pose_pos)
					w._animate_parts(dt)
					w._handling.hands.pose(arms, w.model.transform)
					for j in 2:
						var bone: int = arms._chains[0][2+j]
						var turn := arms.rig.get_bone_global_pose(bone).basis.get_rotation_quaternion()
						if i > 0:
							peak = maxf(peak, previous[j].angle_to(turn))
						previous[j] = turn
				t.check(rad_to_deg(peak) * hz / 60.0 < 45.0, "%s %s forearm turn at %d Hz" % [id, state, hz])
		w.model.free()
		w.free()
	arms.free()

func test_p9_first_person_clips() -> void:
	Profile.new_profile()
	var arena := DPMArena.new()
	t.add_child(arena)
	var w := arena.player.weapons
	w._set_weapon("secondary")
	var item := w.stack
	var m := w._handling
	var take := w._p9
	t.check(take != null and item.id == "pistol_p9", "P9 equip selects the supplied view rig")
	if take == null:
		arena.free()
		return
	t.check(take.view.find_children("*", "MeshInstance3D", true, false).is_empty(), "P9 motion rig cannot draw a second pair of hands")
	var preview := WeaponModels.build_stack(item)
	t.check(preview.find_children("*", "Skeleton3D", true, false).is_empty(), "no arms on a loose P9")
	preview.free()
	for clip in ["Equip", "Unequip", "Idle", "Idle_2", "Walk", "Run", "Inspect", "Fire", "Reload", "Reload_Empty"]:
		t.check(take.player.has_animation(clip), "P9 has " + clip)
	var dt := 1.0 / 120.0
	w.state = "drawing"
	w.state_t = w.draw_time() * 0.5
	w._animate(dt)
	t.eq(str(take.player.current_animation), "Equip", "P9 draws with the supplied motion")
	w.state = "idle"
	w.state_t = 0.0
	for i in 18:
		w._animate(dt)
	var palms := m.hands
	t.check(absf(palms.right.origin.x) < 0.015 and palms.left.origin.x < palms.right.origin.x,
			"P9 firing wrist behind grip and support wrist on the left")
	t.check(palms.left.origin.distance_to(palms.right.origin) < 0.06, "P9 palms meet behind the grip")
	item.rounds = 1
	w._fire()
	for i in 6:
		w._animate(dt)
	t.check(take.player.current_animation == "Fire" and m.action.position.z > m.closed.origin.z + 0.03, "P9 slide reaches the authored recoil peak")
	for i in 30:
		w._animate(dt)
	t.check(item.rounds == 0 and m.action.position.z > m.closed.origin.z + 0.025, "P9 locks open after the last shot")
	var locked := m.action.position
	w.state = "reloading"
	w.state_t = 0.0
	w._reload_empty = true
	w._animate(dt)
	t.check(m.action.position.is_equal_approx(locked), "P9 stays locked while blending into the empty reload")
	w.state = "idle"
	w._animate(dt)
	t.check(m.action.position.is_equal_approx(locked), "P9 stays locked on cancellation")
	for empty in [true, false]:
		item.rounds = 0 if empty else 2
		var rounds := item.rounds
		w._reload_empty = empty
		w.state = "reloading"
		for i in 101:
			w.state_t = w.reload_total() * i / 100.0
			w._animate(dt)
			if i == 40:
				t.eq(str(take.player.current_animation), "Reload_Empty" if empty else "Reload", "P9 reload clip")
				t.check(m.mag.position.y < m.rest.origin.y - 0.15, "P9 magazine clears the grip")
			if i == 62:
				t.check(m.mag.position.distance_to(m.rest.origin) < 0.001, "P9 seats at the inventory cue")
				t.check((m.action.position.z > m.closed.origin.z + 0.02) == empty, "P9 only locks on empty reload")
				t.check(palms.grasp > 0.99 and palms.left.is_equal_approx(m.mag.transform * palms.carry), "P9 palm drives the base")
			if i == 66:
				t.check(m.mag.position.distance_to(m.rest.origin) < 0.001 and palms.left.origin.y < (m.mag.transform * palms.carry).origin.y - 0.02,
					"P9 glove rebounds independently of seated magazine")
			if i == 86:
				t.check(m.action.position.distance_to(m.closed.origin) < 0.001, "P9 closes at the bolt cue")
		t.eq(item.rounds, rounds, "P9 cosmetic sampling cannot transfer ammo")
	w.state = "clearing"
	var strokes := 0
	var back := false
	for i in 121:
		w.state_t = w._clear_time * i / 120.0
		w._animate(dt)
		var pulled := m.action.position.z > m.closed.origin.z + 0.015
		if pulled and not back:
			strokes += 1
		back = pulled
	t.eq(strokes, 2, "P9 repeats only the slide check during a jam clear")
	w._start_inspect()
	for i in 80:
		w.state_t = i * dt
		w._animate(dt)
	t.check(m.mag.position.distance_to(m.rest.origin) > 0.1, "P9 inspection withdraws the magazine")
	t.check(palms.left.is_equal_approx(m.mag.transform * palms.carry), "P9 player hand follows inspected magazine")
	w.request_slot("")
	w._animate(dt)
	t.eq(str(take.player.current_animation), "Unequip", "P9 switches directly from inspect to holster")
	w._set_weapon("")
	t.check(w._p9 == null and w.model == null, "P9 view rig released with the model")
	arena.free()
	Profile.new_profile()

## The unskinned replica still uses the common procedural handling path.
func test_pistol_slide_release() -> void:
	var w := PlayerWeapons.new()
	w.stack = ItemStack.create("pistol_p9")
	w.wdef = w.stack.def().weapon
	w.model = WeaponModels.build_stack(w.stack, false)
	t.add_child(w.model)
	w._act_rest = w.model.get_node("Action").position
	w._handling = PlayerWeapons.Handling.new(w.stack, w.model)
	var m := w._handling
	var back := m.closed.origin.z + 0.035
	t.check(is_equal_approx(m.action.position.z, back), "P9 equipped empty starts locked back")
	for remaining in [1, 0]:
		w.stack.rounds = remaining
		m.action.transform = m.closed
		w._cycle_action(0.035, 0.03, 0.07)
		w._cycle_tween.custom_step(0.03)
		t.check(is_equal_approx(m.action.position.z, back), "P9 reaches rear stop on firing")
		w._cycle_tween.custom_step(0.1)
		t.check(is_equal_approx(m.action.position.z, back if remaining == 0 else w._act_rest.z), "P9 only locks on the last shot")
		w._cycle_tween.kill()
		w._animate_parts(1.0 / 60)
		t.check(is_equal_approx(m.action.position.z, back if remaining == 0 else w._act_rest.z), "P9 resting slide follows rounds")
	w.state = "reloading"
	for empty in [false, true]:
		w._reload_empty = empty
		for f in [0.0, 0.18, 0.62, 0.76, 0.80, 0.83, 0.85, 0.86, 0.97]:
			w.stack.rounds = 0 if empty and f < 0.62 else 1
			w.state_t = w.reload_total() * f
			w._animate_parts(1.0 / 60)
			var travel := m.action.position.z - m.closed.origin.z
			t.check(m.hands.hook == 0.0, "P9 reload never grasps slide")
			if not empty:
				t.check(is_zero_approx(travel) and m.hands.slide_press == 0.0, "P9 tactical reload leaves release alone")
			elif f <= 0.83:
				t.check(is_equal_approx(travel, 0.035), "P9 remains locked through magazine seating")
			elif f == 0.85:
				t.check(travel > 0.0 and travel < 0.035 and m.hands.slide_press == 1.0, "P9 closes under thumb press")
				t.check(m.hands.left.is_equal_approx(m.hands.support), "P9 support hand stays on grip during release")
			else:
				t.check(is_zero_approx(travel), "P9 closed on cue")
	for seated in [false, true]:
		w.state = "reloading"
		w.stack.rounds = 1 if seated else 0
		w.state_t = w.reload_total() * (0.72 if seated else 0.4)
		w._animate_parts(1.0 / 60)
		w._cancel_reload()
		t.check(is_equal_approx(m.action.position.z, w._act_rest.z if seated else back), "P9 cancel respects seated magazine")
	w.model.free()
	w.free()

func test_model_700_bolt() -> void:
	var w := PlayerWeapons.new()
	w.stack = ItemStack.create("rifle_rem700")
	w.wdef = w.stack.def().weapon
	w.model = WeaponModels.build_stack(w.stack, false)
	w._handling = PlayerWeapons.Handling.new(w.stack, w.model)
	var m := w._handling
	w.state = "reloading"
	w._reload_empty = true
	w._reload_events = [{"t":w.wdef.reload_start, "ev":"shell"}]
	w.state_t = w.wdef.reload_start * 0.43
	w._animate_parts(1.0 / 60)
	t.check(m.hands.right.is_equal_approx(m.action.transform * m.hands.handle), "700 hand opens bolt for loading")
	w._shells_in = 1
	w._reload_events = [{"t":w.wdef.reload_start + 0.3, "ev":"shells_done"}]
	w.state_t = w._reload_events[0].t - 0.01
	w._animate_parts(1.0 / 60)
	var open := m.action.transform
	var wrist := m.hands.right
	w.state = "pumping"
	w.state_t = 0.0
	w._animate_parts(1.0 / 60)
	t.check(m.action.transform.is_equal_approx(open) and m.hands.right.is_equal_approx(wrist), "700 stays open into final cycle")
	w.state_t = 0.2
	w._animate_parts(1.0 / 60)
	t.check(m.action.transform.is_equal_approx(open), "700 only opens once")
	var extent := open * _aabb(m.action)
	t.check(extent.position.z < 0.0 and extent.end.z > 0.12, "700 shaft still reaches inside bridge at full draw")
	var axis := open * (Vector3.DOWN * m.closed.origin.y)
	t.check(is_zero_approx(axis.x) and is_zero_approx(axis.y), "700 bolt stays on receiver axis")
	w.state_t = 0.5
	w._animate_parts(1.0 / 60)
	t.check(m.action.transform.is_equal_approx(m.closed), "700 closes and locks")
	# On a top-up the firing hand settles just before the support hand.
	# Switching to idle must not replay its last approach velocity.
	w._reload_empty = false
	for hz in [30, 60, 120]:
		m.reset()
		var dt := 1.0 / float(hz)
		w.state = "reloading"
		for i in range(4, 0, -1):
			w.state_t = w._reload_events[0].t - i * dt
			w._animate_parts(dt)
		t.check(m.hands.right.is_equal_approx(m.hands.firing) and m.action.transform.is_equal_approx(m.closed), "700 top-up locked at %d Hz" % hz)
		w.state = "idle"
		for i in ceili(m.RETURN_TIME / dt):
			w._animate_parts(dt)
			t.check(m.hands.right.is_equal_approx(m.hands.firing), "700 keeps firing grip through recovery at %d Hz" % hz)
	w.model.free()
	w.free()

func test_viewmodel_contacts_and_recovery() -> void:
	var profiles := PlayerWeapons.Handling.Carry.PROFILE
	for id in ROSTER:
		var ak: bool = id in ["rifle_ak47", "rifle_ak105", "rifle_aks74u"]
		t.check(profiles.has(ItemDB.weapon(id).get("pose", id)), id + " has a first-person profile")
		var w := PlayerWeapons.new()
		w.stack = ItemStack.create(id)
		w.wdef = w.stack.def().weapon
		w.model = WeaponModels.build_stack(w.stack, false)
		w.model.position = w.HIP_POS
		w._handling = PlayerWeapons.Handling.new(w.stack, w.model)
		var m := w._handling
		var h := m.hands
		if m.pistol:
			w.stack.rounds = 1
		var rounds := w.stack.rounds
		t.check(m.carry.stride(1.2, 1.0, 1.0, 0.0).is_equal_approx(Transform3D.IDENTITY), id + " ADS")
		t.check(m.carry.stride(1.2, 0.0, 0.0, 1.0).is_equal_approx(Transform3D.IDENTITY), id + " stationary")
		if m.pistol:
			w._start_inspect()
			w.state_t = 0.7
			w._animate_parts(1.0 / 120)
			var released := h.left.origin
			w.state = "reloading"
			w.state_t = 0.0
			w._animate_parts(1.0 / 120)
			t.check(h.left.origin.distance_to(released) < 0.01, "no hand snap when interrupting a P9 inspection")
			w._cancel_reload()
		for hz in [30, 60, 120]:
			var dt := 1.0 / float(hz)
			w._reload_empty = true
			w._reload_scale = 0.85
			w.state = "reloading"
			if m.shell:
				var event_time := float(w.wdef.reload_start) * w._reload_scale
				w._reload_events = [{"t":event_time, "ev":"shell"}]
				w.state_t = event_time * 0.65
				w._animate_parts(dt)
				t.check(m.mag.visible and h.left.is_equal_approx(m.mag.transform * h.carry), id + " carried round")
				w.state_t = event_time
				w._animate_parts(dt)
				var gate := h.left
				w._shells_in = 1
				w._reload_events = [{"t":event_time + w.wdef.reload * w._reload_scale, "ev":"shell"}]
				w._animate_parts(dt)
				t.check(not m.mag.visible and gate.is_equal_approx(h.left), id + " no jump across shell event")
				w._shells_in = 0
			else:
				for f in [0.18, 0.21, 0.23, 0.50, 0.56, 0.59, 0.62, 0.66, 0.78, 0.83, 0.86]:
					w.state_t = w.reload_total() * f
					w._animate_parts(dt)
					if ak:
						if f in [0.21, 0.23, 0.56, 0.59]:
							var lip := m.mag.transform * m.AK_LIP
							t.check(lip.distance_to(m.rest * m.AK_LIP) < 0.0001, "AK pivots about front lip")
							t.check(m.mag.rotation.x > 0.1 and h.left.is_equal_approx(m.mag.transform * h.carry), "AK hand turns with magazine")
						if f >= 0.78:
							t.check(h.left.is_equal_approx(h.support) and h.hold == 1.0, "AK supported before right hand leaves")
					if f == 0.50:
						t.check(m.mag.visible and h.left.is_equal_approx(m.mag.transform * h.carry), id + " fresh magazine")
						t.check(h.grasp > 0.99, id + " fingers closed before insertion")
					if id == "rifle_galil" and f in [0.21, 0.23, 0.56, 0.59]:
						var lip := m.mag.transform * m.GALIL_LIP
						t.check(lip.distance_to(m.rest * m.GALIL_LIP) < 0.0001 and m.mag.rotation.x > 0.1, "Galil rocks on its front edge")
					if m.palm_seat and f == 0.59:
						t.check(m.mag.position.y < m.rest.origin.y - 0.042 and h.left.is_equal_approx(m.mag.transform * h.carry),
							id + " holds the base just before the drive")
					if m.palm_seat and f == 0.66:
						t.check(m.mag.transform.is_equal_approx(m.rest) and h.left.origin.y < (m.rest * h.carry).origin.y - 0.02,
							id + " glove bounces off the seated base")
					if f == 0.62:
						if id == "launcher_rook":
							t.check(not m.mag.visible, "Rook sleeve gone at seating")
						else:
							t.check(h.left.is_equal_approx(m.mag.transform * h.carry), id + " held through seating")
					if f in [0.18, 0.62] and id != "launcher_rook":
						t.check(m.mag.transform.is_equal_approx(m.rest), id + " exchange cue " + str(f))
					if f == 0.83 and id != "launcher_rook" and not m.pistol:
						var wrist := h.right if m.bolt or ak else h.left
						var handle := h.reload_handle if ak else h.handle
						t.check(wrist.is_equal_approx(m.action.transform * handle), id + " hand follows action")
						if ak:
							t.check(h.lift == 1.0 and m.action.position.z > m.closed.origin.z + 0.065, "AK charging stroke")
					if f == 0.86:
						t.check(m.action.transform.is_equal_approx(m.closed), id + " closed on cue")
						if not m.bolt and not ak and id != "launcher_rook":
							t.check(h.hook < 0.5 and h.left.origin.distance_to((m.closed * h.handle).origin) > 0.03, id + " hand clears returning action")
						if ak:
							var closed_grip := m.closed * h.reload_handle
							t.check(h.lift < 0.6 and h.right.origin.distance_to(closed_grip.origin) > 0.05, "AK released before spring return")
			w._cancel_reload()
			t.check(m.mag.transform.is_equal_approx(m.rest) and m.action.transform.is_equal_approx(m.closed), id + " reset parts")
			t.eq(m.mag.visible, not m.shell and id != "launcher_rook", id + " reset visibility")
			for i in ceili(0.16 / dt):
				w._animate_parts(dt)
			t.check(h.left.is_equal_approx(h.support) and h.right.is_equal_approx(h.firing), id + " returned to grip")
			if not ak:
				w.state = "reloading"
				var duration: float = w.wdef.reload_start * w._reload_scale if m.shell else w.reload_total()
				w._reload_events = [{"t":duration, "ev":"shell" if m.shell else "mag_in"}]
				w.state_t = duration * 0.52
				w._animate_parts(dt)
				var held := m.mag.transform
				w._cancel_reload(true)
				w.state = "holstering"
				w.state_t = dt
				w._animate_parts(dt)
				t.check(w._reload_events.is_empty() and m.mag.visible and m.mag.transform.is_equal_approx(held), id + " interrupted swap keeps visible part")
				t.check(h.left.is_equal_approx(held * h.carry), id + " hand stays with part during swap")
				m.reset()
			w.state = "clearing"
			w._clear_time = 1.5
			w.state_t = 0.42
			w._animate_parts(dt)
			w._cancel_reload()
			t.check(m.action.transform.is_equal_approx(m.closed), id + " cancelled clear")
			if w.wdef.mode == "pump":
				w.state = "pumping"
				w.state_t = 0.2
				w._animate_parts(dt)
				t.check(m.action.position.z > m.closed.origin.z + 0.05, id + " full stroke")
				if m.bolt:
					t.check(h.right.is_equal_approx(m.action.transform * h.handle), id + " lifted bolt")
				else:
					t.check((h.left.origin - h.support.origin).is_equal_approx(m.action.position - m.closed.origin), id + " slide contact")
				w.state_t = 0.38
				w._animate_parts(dt)
				# A raised handle can still be turning about the shaft when
				# longitudinal movement stops. Check the axis at this cue.
				var center := Vector3.DOWN * m.closed.origin.y if id == "rifle_rem700" else Vector3.ZERO
				if id in ["rifle_l115a3", "rifle_m200"]:
					center = Vector3(-m.closed.origin.x, -m.closed.origin.y, 0)
				t.check((m.action.transform * center).is_equal_approx(m.closed * center), id + " forward on second impulse")
				w.state = "idle"
				w._animate_parts(dt)
		t.eq(w.stack.rounds, rounds, id + " cosmetic sampling leaves ammo alone")
		w.model.free()
		w.free()

func test_mcx_assembly() -> void:
	var stack := ItemStack.create("rifle_mcx")
	t.check(stack.parts.keys() == ["muzzle"] and stack.parts.muzzle.id == "part_mcx_flash_hider", "MCX starts with its original removable flash hider")
	var grid := InvGrid.new(8, 8)
	for id in ["part_red_dot_micro", "part_muzzle_brake"]:
		var accessory := ItemStack.create(id)
		grid.add_auto(accessory)
		t.eq(WeaponParts.fit(stack, accessory, [grid]), "", "MCX accepts " + id)
	var restored := ItemStack.from_dict(JSON.parse_string(JSON.stringify(stack.to_dict())))
	t.eq(restored.parts.optic.id, "part_red_dot_micro", "MCX saves an optional optic")
	t.eq(restored.parts.muzzle.id, "part_muzzle_brake", "MCX saves an optional brake")
	var fitted := WeaponModels.build_stack(restored)
	t.check(fitted.has_node("Optic/ScopeLens"), "MCX uses the catalog optic")
	var fitted_meshes := fitted.get_node("Body").get_children().map(func(node): return node.mesh)
	for slot in ["optic", "muzzle"]:
		t.eq(WeaponParts.remove(restored, slot, [grid]), "", "MCX can remove " + slot)
	var bare := WeaponModels.build_stack(restored)
	t.check(not bare.has_node("Optic"), "no baked-in optic")
	t.check(bare.get_node("Muzzle").position.z > fitted.get_node("Muzzle").position.z, "MCX restores the default marker")
	t.eq(bare.get_node("Body").get_child_count(), 1, "MCX stripped exterior has no baked hider")
	var shared := bare.get_node("Body").get_children().filter(func(node): return node.mesh in fitted_meshes)
	t.eq(shared.size(), 1, "the removable accessory replaces only the original trim")
	for group in ["Mag", "Action", "Trigger"]:
		t.eq(bare.get_node(group).get_child_count(), 1, "MCX animates " + group)
	for mi: MeshInstance3D in bare.find_children("*", "MeshInstance3D", true, false):
		t.check(_has_packed_finish(mi.get_active_material(0), mi.mesh, 0), "MCX retains its packed finish")
	bare.free()
	fitted.free()

func test_roster() -> void:
	var ids: Array = ItemDB.items.keys().filter(func(id): return ItemDB.items[id].has("weapon"))
	ids.sort()
	var expected := ROSTER.duplicate()
	if ItemDB.AR15.installed():
		expected.append("rifle_ar15")
		expected.sort()
	t.eq(ids, expected, "the weapons of the game")
	for id in ItemDB.items:
		if ItemDB.items[id].has("ammo"):
			var cal: String = ItemDB.items[id].ammo.caliber
			t.check(ids.any(func(w): return ItemDB.weapon(w).caliber == cal), "something fires %s" % id)
	for table in ItemDB.loot_tables:
		for e in ItemDB.loot_tables[table].entries:
			t.check(ItemDB.has(e[0]), "%s: %s exists" % [table, e[0]])
	var vendors: Dictionary = load("res://scripts/ui/hub.gd").VENDORS
	for v in vendors:
		for id in vendors[v]:
			t.check(ItemDB.has(id), "%s sells a real item (%s)" % [v, id])

func test_weapon_carry_dynamics() -> void:
	for id in ROSTER:
		var carry := PlayerWeapons.Handling.Carry.new(id)
		var start := carry.stride(0.0,1.0,0.0,1.0)
		t.check(start.is_equal_approx(carry.stride(TAU,1.0,0.0,1.0)), id + " stride loops")
		t.check(not start.is_equal_approx(carry.stride(PI,1.0,0.0,1.0)), id + " footfalls differ")
		t.check(carry.stride(2.0,1.0,1.0,0.0).is_equal_approx(Transform3D.IDENTITY), id + " ADS removes carry")
		for f in [0.0,1.0]:
			var pose := carry.inspect(f)
			t.check(pose[0].is_zero_approx() and pose[1].is_zero_approx(), id + " inspection starts and ends on grip")
	for rate in [30,60,120]:
		var dt := 1.0 / float(rate)
		var compact := PlayerWeapons.Handling.Carry.new("rifle_mcx")
		var heavy := PlayerWeapons.Handling.Carry.new("lmg_m249_field")
		for i in 2*rate:
			compact.advance(dt,true,0,1)
			heavy.advance(dt,true,0,1.9)
		t.check(compact.high_carry() == 1 and heavy.high_carry() == 0,"sustained sprint respects weight")
		for i in ceili(.18*rate):
			compact.advance(dt,false,0,1)
		t.check(compact.high_carry() == 0,"support hand returns in time for aim")
		compact.fire(1.0,-.5)
		var peak := 0.0
		var rebound := 0.0
		for i in rate:
			var pose := compact.shot(dt,0.0)
			peak = maxf(peak,pose.origin.z)
			rebound = minf(rebound,pose.origin.z)
		t.check(peak > .03 and rebound < -.002 and compact.shot(dt,0).is_equal_approx(Transform3D.IDENTITY),
			"kick, counterstroke and recovery at %d Hz" % rate)

func test_local_ar15_motion() -> void:
	var id := ItemDB.AR15.ID
	t.eq(Trading.stock("ArmsDealer").has(id), ItemDB.AR15.installed(), "local availability follows the installation")
	if not ItemDB.AR15.installed():
		return
	Profile.new_profile()
	Profile.currency = Trading.price(id)
	t.eq(Trading.buy("ArmsDealer", id), "", "local rifle can be purchased")
	var arena := DPMArena.new()
	t.add_child(arena)
	var w := arena.player.weapons
	var item := ItemStack.create(id)
	item.ammo_type = "ammo_556_nato"
	item.rounds = 3
	var restored := ItemStack.from_dict(JSON.parse_string(JSON.stringify(item.to_dict())))
	t.check(restored.id == id and restored.rounds == 3 and restored.parts.is_empty(), "fixed assembly survives a save")
	arena.player.loadout.slots.primary = restored
	w.equip_initial()
	var take := w._ar15
	var dt := 1.0/60.0
	w._animate(dt)
	t.check(take._clip == &"Draw" and w.draw_time() > 1.0, "loaded first draw")
	t.eq(take.library.get_animation_list().size(),12,"all twelve takes are available")
	for name in take.library.get_animation_list():
		var clip := take.library.get_animation(name)
		t.eq(clip.get_track_count(),78,"weapon, palm and finger tracks for " + name)
		var valid := true
		for track in clip.get_track_count():
			for key in clip.track_get_key_count(track):
				var sample = clip.track_get_key_value(track,key)
				if not sample.is_finite() or (sample is Quaternion and not sample.is_normalized()):
					valid = false
					break
		t.check(valid, "finite positions and unit rotations for " + name)
	w.state = "idle"
	for i in 20:
		take.pose(w,dt,1,0,1)
	t.eq(take._clip,&"Walk","walking loop")
	for i in 95:
		take.pose(w,dt,1,1,1)
		if i == 30:
			t.eq(take._clip,&"Sprint","first running steps")
	t.check(take._clip == &"Tactical Sprint" and w.grip_hands.body_on_support, "camera raises while chase keeps support")
	w.ads_t = 1.0
	for i in 50:
		w._animate(dt)
	t.check(not w.grip_hands.body_on_support and w.grip_hands.hold > .99,"running grip recovers")
	var aim := w.model.transform * (w.model.get_node("Sight") as Marker3D).position
	t.check(w.can_aim() and Vector2(aim.x,aim.y).length() < .004 and aim.z < -.1, "offset reflex on the aim axis")
	w.ads_t = 0.0
	var bolt := w.model.get_node("Bolt") as Node3D
	var closed := bolt.position.z
	for i in 3:
		w._fire()
		w._animate(dt)
		t.eq(take._clip,&"Fire Sequence" if i == 1 else &"Fire","one recoil stroke per trigger event")
		for j in (4 if i == 0 else 18):
			w._animate(dt)
		t.eq(restored.rounds,2-i,"sampling never fires another shot")
		if i == 1:
			t.check(absf(bolt.position.z-closed) < .001,"partial burst ends in battery")
	t.check(bolt.position.z-closed > .05,"last round locks back")
	var mag := w.model.get_node("Mag") as Node3D
	var seated := mag.position
	arena.player.loadout.add_auto(ItemStack.create(item.ammo_type,50))
	w.start_reload()
	for i in 50:
		w.state_t = w.reload_total()*i/100.0
		w._process_reload()
		w._animate(dt)
	w.interrupt_for_sprint()
	t.eq(w.state,"reloading","sprint preserves a magazine exchange")
	w.interrupt_for_swim()
	for i in 22:
		w._animate(dt)
	t.check(w.state == "idle" and w._reload_events.is_empty() and restored.rounds == 0,
		"interrupted reload cancels pending events")
	t.check(mag.position.distance_to(seated)<.002 and bolt.position.z-closed>.05, "empty magazine and lock recover")
	for empty in [true,false]:
		restored.rounds = 0 if empty else 5
		w.start_reload()
		for i in 101:
			w.state_t = w.reload_total()*i/100.0
			w._process_reload()
			w._animate(dt)
			if i == 40:
				t.check(mag.position.distance_to(seated) > .1,"magazine clears the well")
			if i == 61:
				t.eq(restored.rounds,0 if empty else 5,"no early transfer")
			if i == 62:
				t.check(restored.rounds > 5 and mag.position.distance_to(seated)<.002,"seat coincides with inventory transfer")
			if i == 86:
				t.check(absf(bolt.position.z-closed)<.002,"bolt closes at the cue")
	w._start_inspect()
	for i in 48:
		w.state_t = i*dt
		w._animate(dt)
	t.eq(take._clip,&"Inspect","authored inspection")
	w.request_slot("secondary")
	w._animate(dt)
	t.check(w.state=="holstering" and w.model.transform.is_finite(),"interrupted inspect lowers the occupied hands")
	w._set_weapon("secondary")
	t.check(w._ar15 == null and w.grip_hands.authored.is_empty(),"no rifle tracks on the next weapon")
	w._set_weapon("primary")
	w.state = "drawing"
	w.state_t = 0.0
	w._animate(dt)
	t.check(w._ar15._clip == &"Draw 2" and w.draw_time() < .6,"quick draw after a switch")
	arena.free()

## Stats as they were before attachments existed. A bare gun must keep them exactly.
func test_bare_weapons_match_the_recorded_stats() -> void:
	var rec: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/bare_weapons.json"))
	t.eq(rec.size(), ROSTER.size() - MODULAR.size(), "every weapon is recorded")
	for id in rec:
		t.eq(float(ItemDB.get_def(id).weight), float(rec[id].weight), "%s weight" % id)
		t.check(ItemDB.weapon(id) == rec[id].weapon, "%s weapon block" % id)

func test_fmg_handle_draw() -> void:
	Profile.new_profile()
	var arena := DPMArena.new()
	t.add_child(arena)
	var w := arena.player.weapons
	var item := ItemStack.create("smg_fmg9")
	arena.player.loadout.slots.primary = item
	w.equip_initial()
	var h := w.grip_hands
	var m := w._handling
	var arms := PlayerWeapons.ViewHands.new()
	w.viewmodel.add_child(arms)
	var dt := 1.0 / 120.0
	var initial := w._state_pose()
	var middle := arms.rig.find_bone("DEF-f_middle.03.R")
	t.check(is_equal_approx(w.draw_time(), 0.9 * arena.player.character.mod("draw_time_mult")), "FMG has time to unfold")
	for f in [0.0, 0.2, 0.36, 0.54]:
		w.state_t = f * w.draw_time()
		w._animate(dt)
		h.pose(arms, w.model.transform)
		var finger := arms.transform * arms.rig.get_bone_global_pose(middle)
		var joint := w.model.transform.affine_inverse() * finger.origin
		t.check(joint.distance_to(Vector3(0, 0.055, -0.028)) < 0.01, "FMG right middle finger inside handle at %s" % f)
		t.check(h.right.is_equal_approx(h.top_grip.wrist), "FMG stays on right hand through flip")
		if f == 0.2:
			t.check(h.hold == 0.0 and m._stock_joint.basis.z.z < -0.99, "FMG starts closed and one-handed")
		if f == 0.36:
			t.check(w._state_pose()[1].x > initial[1].x + 0.4 and absf(m._stock_joint.basis.z.z) < 0.1,
					"FMG wrist flick leads the stock")
	w.state_t = 0.72 * w.draw_time()
	w._animate(dt)
	t.check(h.left.is_equal_approx(h.support) and h.hold == 1.0 and h.right.origin.x > 0.10,
			"FMG support hand takes the weight during transfer")
	t.check(m.mag.transform.is_equal_approx(m.rest) and m._grip_joint.basis.is_equal_approx(Basis.IDENTITY),
			"FMG grip is open before the firing hand returns")
	w.state_t = w.draw_time()
	w._handle_states(dt)
	w._animate(dt)
	t.check(w.state == "idle" and h.right.is_equal_approx(h.firing) and h.lift == 0.0, "FMG ready on draw clock")
	item.parts.erase("optic")
	w.equip_initial()
	t.check(is_equal_approx(w.draw_time(), 0.375 * arena.player.character.mod("draw_time_mult")), "Open FMG keeps its normal draw time")
	w.state_t = 0.25 * w.draw_time()
	w._animate(dt)
	t.check(w.grip_hands.top_grip == null and w.grip_hands.right.is_equal_approx(w.grip_hands.firing)
			and w.model.get_node("FoldingStock").basis.is_equal_approx(Basis.IDENTITY), "FMG without handle draws open")
	arena.free()
	Profile.new_profile()

func test_slr_held_fire() -> void:
	Profile.new_profile()
	var gun := ItemStack.create("rifle_slr")
	gun.ammo_type = "ammo_556_nato"
	gun.rounds = 30
	Profile.loadout.unequip("primary")
	Profile.loadout.equip("primary", gun)
	var arena := DPMArena.new()
	t.add_child(arena)
	var w := arena.player.weapons
	var action := w.model.get_node("Action") as Node3D
	var closed := action.transform
	var dt := 1.0 / 60.0
	w.state_t = w.draw_time()
	w._process(dt)
	Input.action_press("fire")
	for frame in 48:
		w._process(dt)
	Input.action_release("fire")
	var fired := w.shots_fired
	for frame in 12:
		w._process(dt)
	t.check(fired > 3, "SLR keeps firing on a single trigger hold")
	t.eq(gun.rounds, 30 - fired, "SLR spends one round per shot and stops on release")
	t.check(w._cycle_tween == null and action.transform.is_equal_approx(closed), "SLR charging handle stays latched during fire")
	w._handling._reload_action(0.835)
	t.check(is_equal_approx(action.position.z - closed.origin.z, w.wdef.action_travel), "SLR charging handle retains its manual travel")
	arena.free()
	Profile.new_profile()

func test_armory_action_travel() -> void:
	for id in ["smg_ghm9", "smg_fmg9", "rifle_as_val", "rifle_vss", "rifle_qbz191", "rifle_qbz97"]:
		var w := PlayerWeapons.new()
		w.stack = ItemStack.create(id)
		w.wdef = w.stack.def().weapon
		w.model = WeaponModels.build_stack(w.stack, false)
		t.add_child(w.model)
		var m := PlayerWeapons.Handling.new(w.stack, w.model)
		w._act_rest = m.closed.origin
		t.check(w.wdef.get("cycle_action", false) and m.action.get_child_count() > 0, id + " cycles visible action")
		var period := 60.0 / float(w.wdef.rpm)
		w._cycle_action(w.wdef.action_travel, period * 0.3, period * 0.55)
		w._cycle_tween.custom_step(period * 0.3)
		var rear := m.action.position
		t.check(is_equal_approx(rear.z - m.closed.origin.z, w.wdef.action_travel), id + " rear stop")
		w._cycle_tween.custom_step(period * 0.7)
		t.check(m.action.transform.is_equal_approx(m.closed), id + " closes before next shot")
		m._reload_action(0.835)
		t.check(m.action.position.is_equal_approx(rear), id + " reload uses same stop")
		if id == "smg_fmg9":
			m._fmg_fold(1.0)
			t.check(m._stock_joint.basis.z.z < -0.99 and m.mag.basis.y.z > 0.9, "FMG folds stock and magazine")
			m._fmg_fold(0.4)
			w.state = "holstering"
			w.state_t = 0.0
			m.parts(w, 0.016, false)
			t.check(is_equal_approx(m._fold, 0.4), "FMG interrupted draw keeps its angle")
			w.state_t = 0.1 * w.SWAP_TIME
			m.parts(w, 0.016, false)
			t.check(m._fold > 0.4 and m._fold < 0.5, "FMG immediately reverses from the interrupted pose")
			w.state = "idle"
			m.parts(w, 0.016, false)
			t.check(m.mag.transform.is_equal_approx(m.rest) and m._stock_joint.basis.is_equal_approx(Basis.IDENTITY), "FMG returns to firing pose")
		w.model.free()
		w.free()
