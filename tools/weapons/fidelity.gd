extends Node
## -- ABSOLUTE_OUTPUT [item_id ...] [--variants] [--condition] [--builds] [--mounted]
## Separate the live FIELD OS light from an invariant studio comparison.
const Preview := preload("res://scripts/field_os/preview.gd")
const VIEWS := {"side":Vector3.ZERO, "quarter":Vector3(0.26,-0.66,0),
	"reverse":Vector3(0.18,2.83,0), "detail":Vector3(0.22,-0.37,0)}
var folder: String
var preview: Preview
var studio := SubViewport.new()
var pivot := Node3D.new()
var camera := Camera3D.new()
var failures := 0
var counts := {}
const ZENIT := ["ak_zenit_liderhg","ak_zenit_pt1","ak_zenit_rk3a","ak_zenit_b13"]
const BUILDS := {
	"rifle_ak105": {"factory_grip": ["grip_vertical"], "short": ["ak105_railed", "ak_zenit_rk3a", "grip_angled"]},
	"rifle_ak47": {"scoped": ["ak_side_mount","red_dot_micro"], "zenit_ak47": ZENIT, "zenit_ak47_scoped": ZENIT + ["red_dot_micro"]},
	"shotgun_farmhand": {"scoped": ["red_dot_micro"]},
	"rifle_rem700": {"scoped": ["scope_1_4x"]},
	"smg_vektor_m45": {"scoped": ["red_dot_micro"]},
	"rifle_galil": {"ace": ["galil_handguard_modern","galil_stock_modern","scope_1_4x"]},
	"rifle_parallax": {"sensor": ["px_thermal","px_stabilizer","px_stock"]},
}

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or not args[0].is_absolute_path() or DisplayServer.get_name() == "headless":
		get_tree().quit(1)
		return
	folder = args[0]
	DirAccess.make_dir_recursive_absolute(folder)
	var frame := Control.new()
	frame.size = Vector2(960,512)
	add_child(frame)
	preview = Preview.new()
	frame.add_child(preview)
	studio.own_world_3d = true
	studio.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	studio.size = Vector2i(frame.size)
	studio.msaa_3d = Viewport.MSAA_4X
	studio.mesh_lod_threshold = 0.25
	studio.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(studio)
	studio.add_child(pivot)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.position.z = 3
	studio.add_child(camera)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("626971")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("dce2e8")
	env.ambient_light_energy = 0.44
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.sky = Sky.new()
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color("cad7df")
	sky.sky_horizon_color = Color("efede7")
	sky.ground_horizon_color = Color("70787e")
	sky.ground_bottom_color = Color("32353a")
	env.sky.sky_material = sky
	camera.environment = env
	for rig in [[Vector3(-34,-39,0),1.25,"fff1db"],[Vector3(5,51,0),.41,"d5e4ff"],[Vector3(-28,145,0),1.45,"e5edff"]]:
		var lamp := DirectionalLight3D.new()
		lamp.rotation_degrees = rig[0]
		lamp.light_energy = rig[1]
		lamp.light_color = Color(rig[2])
		studio.add_child(lamp)
	var ids := ItemDB.items.keys()
	ids.sort()
	var selected := args.slice(1)
	for option in ["--variants","--condition","--builds","--mounted"]:
		if selected.has(option):
			selected.remove_at(selected.find(option))
	var count := 0
	for id in ids:
		var d: Dictionary = ItemDB.items[id]
		if not (d.has("part") or d.has("weapon")) or (not selected.is_empty() and not selected.has(id)):
			continue
		if args.has("--mounted"):
			if d.has("part"):
				await _mounted(id,d.part)
				count += 1
			continue
		var item := ItemStack.create(id)
		await _capture(item,id)
		count += 1
		if args.has("--builds") and d.has("weapon"):
			for name in BUILDS.get(id,{}):
				var built := ItemStack.create(id)
				for part in BUILDS[id][name]:
					var grid := InvGrid.new(16,16)
					var loose := ItemStack.create("part_" + part)
					grid.add_auto(loose)
					var error := WeaponParts.fit(built, loose, [grid])
					if error != "":
						failures += 1
						push_error(id + " " + part + " " + error)
				await _capture(built, id+"__"+name)
			if d.weapon.has("separated_factory"):
				var stripped := ItemStack.create(id)
				for slot in d.weapon.separated_factory:
					stripped.parts.erase(slot)
				await _capture(stripped, id+"__detached")
		if args.has("--variants"):
			var finishes: Array = d.get("part",{}).get("finishes",[]) if d.has("part") else ["olive","tan","black","worn","woodland","redline"]
			for finish in finishes:
				var variant := ItemStack.create(id)
				variant.finish = finish
				await _capture(variant,id+"__"+finish,true)
			if id == "rifle_ak47":
				WeaponModels.hd = true
				await _capture(ItemStack.create(id),id+"__hd")
				WeaponModels.hd = false
		if args.has("--condition") and (d.has("weapon") or d.part.has("durability")):
			for stage in range(1,4):
				var used := ItemStack.create(id)
				if d.has("weapon"):
					used.fouling = stage / 3.0
					if ThermalOptic.fitted(used):
						used.optic = 1.0 - used.fouling
				else:
					used.durability *= 1.0 - stage / 3.0
				await _capture(used,id+"__use"+str(stage),true)
	var report := FileAccess.open(folder.path_join("triangles.json"), FileAccess.WRITE)
	report.store_string(JSON.stringify(counts,"\t"))
	print("CAPTURED ",count," defaults, failures ",failures)
	get_tree().quit(int(failures > 0 or count == 0 or (selected.size() > 0 and selected.size() != count)))

## Reuse the catalog contact fixtures to compare the same host with a slot
## empty and filled. Prefer factory and same-platform assemblies.
func _mounted(id: String, part: Dictionary) -> void:
	var fixtures := preload("res://tests/test_attachments.gd").new()
	for pass_index in 3:
		for gun in fixtures.GUNS:
			var w := ItemDB.weapon(gun)
			if not WeaponParts.matches_host(w, part):
				continue
			var priority := 0 if id in WeaponParts.factory(gun).values() else (1 if w.platform == part.platform else 2)
			if priority != pass_index:
				continue
			var fitted := fixtures._with(gun,id)
			if not fitted:
				continue
			# The AR flip set brings a companion only on a railed handguard.
			if id == "part_flip_sights" and fixtures._fit(fitted, "handguard_slim", InvGrid.new(24,24)) != "":
				continue
			var bare := ItemStack.from_dict(fitted.to_dict())
			var bench := InvGrid.new(24,24)
			if WeaponParts.remove(bare,part.slot,[bench]) != "":
				continue
			await _capture(bare,id+"__off")
			await _capture(fitted,id+"__on")
			counts[id+"__host"] = gun
			return
	failures += 1
	push_error("Could not exercise " + id)

func _capture(stack: ItemStack, key: String, brief := false) -> void:
	preview.inspect(stack)
	await RenderingServer.frame_post_draw
	var field: Image = preview.vp.get_texture().get_image()
	var used := field.get_used_rect()
	if not used.has_area() or not Rect2i(Vector2i.ONE,field.get_size()-Vector2i.ONE*2).encloses(used):
		push_error("Empty or clipped " + key)
		failures += 1
	_save(field,key+"_field")
	if brief:
		return
	var model := preview.pivot.get_child(0) as Node3D
	preview.pivot.remove_child(model)
	pivot.add_child(model)
	var triangles := {}
	var box := ItemModels.visual_bounds(model)
	var materials := {}
	for m: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		if not m.is_visible_in_tree():
			continue
		var slot := String(m.get_meta("slot",""))
		var parent := m.get_parent()
		while slot.is_empty() and parent != model and parent:
			if parent.name == &"Optic":
				slot = "optic"
			elif parent.name == &"Mag" and stack.parts.has("magazine"):
				slot = "magazine"
			elif String(parent.name).begins_with("Part_"):
				slot = String(parent.name).trim_prefix("Part_")
			parent = parent.get_parent()
		var label := "body" if slot.is_empty() else slot
		if stack.parts.has(slot):
			label = stack.parts[slot].id
		for i in m.mesh.get_surface_count():
			var indices: int = m.mesh.surface_get_array_index_len(i)
			var cost: int = (indices if indices else m.mesh.surface_get_array_len(i)) / 3
			if m.get_meta("group","") == "lodge_body" and stack.parts.has("stock"):
				var bare := WeaponModels._without_lodge_guard(m.mesh)
				var guard := cost - bare.surface_get_array_index_len(i) / 3
				triangles["stock_guard"] = triangles.get("stock_guard", 0) + guard
				cost -= guard
			triangles[label] = triangles.get(label,0) + cost
			var mat := m.get_active_material(i)
			if mat:
				materials[mat] = mat.resource_name
	counts[key] = triangles
	print("STUDIO ",key," ",box.size," ",materials.values())
	for view in VIEWS:
		if (key.ends_with("__on") or key.ends_with("__off")) and view != "quarter":
			continue
		pivot.rotation = VIEWS[view]
		var span: Vector3 = (Transform3D(pivot.basis,Vector3.ZERO) * box).size
		camera.size = maxf(span.y,span.x * studio.size.y / studio.size.x) * (0.46 if view == "detail" else 1.10)
		studio.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		_save(studio.get_texture().get_image(),key+"_"+view)
	model.free()

func _save(img: Image, key: String) -> void:
	if img.save_webp(folder.path_join(key+".webp"),true,0.95) != OK:
		failures += 1
		push_error("Write failed " + key)
