extends Node
## Disposable profile. Invoke with -- before | after | audit | studio | raid.
const SET := ["med_kit", "food_canned", "ammo_9mm", "elec_radio", "bag_hiker", "wo_security"]
const Preview := preload("res://scripts/field_os/preview.gd")
const Surfaces := preload("res://tools/loot/surfaces.gd")
var folder: String
var report := {}
var stacks := []
var samples := []
var canvas: Control
var rid: RID

func _ready() -> void:
	Profile.save_path = "user://loot_review_%d.json" % OS.get_process_id()
	Profile.new_profile()
	var args := OS.get_cmdline_user_args()
	var mode := args[0] if args.size() else "audit"
	folder = ("res://.tmp/loot_audit/" if mode=="audit" else "res://Documentation/Loot/" + mode + "/")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	if mode in ["before", "after", "audit"]:
		audit()
	if mode == "audit":
		get_tree().quit()
		return
	rid = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	for id in SET:
		samples.append(ItemStack.create(id))
	if mode != "raid":
		await studio()
	if mode in ["before", "after", "raid", "benchmark"]:
		await live(mode == "raid")
	write("performance", report)
	print("DONE ", mode)
	get_tree().quit()

func write(file: String, data: Dictionary) -> void:
	var f := FileAccess.open(folder + file + ".json", FileAccess.WRITE)
	f.store_string(JSON.stringify(data, "\t", true, true) + "\n")

func audit() -> void:
	var rows := {}
	for id in ItemDB.items:
		var d := ItemDB.get_def(id)
		var obj := ItemModels.build(id)
		add_child(obj)
		var a := AABB()
		var tris := 0
		var surfaces := 0
		var mats := {}
		for mi: MeshInstance3D in obj.find_children("*", "MeshInstance3D", true, false):
			if not mi.mesh or not mi.visible:
				continue
			var b: AABB = mi.global_transform * mi.get_aabb()
			a = a.merge(b) if a.has_surface() else b
			for i in mi.mesh.get_surface_count():
				var mat := mi.get_active_material(i)
				mats[mat.resource_name if mat else "missing"] = true
				var arrays := mi.mesh.surface_get_arrays(i)
				var indices = arrays[Mesh.ARRAY_INDEX]
				tris += (indices.size() if indices != null else arrays[Mesh.ARRAY_VERTEX].size()) / 3
				surfaces += 1
		obj.free()
		var tables := []
		for table in ItemDB.loot_tables:
			for e in ItemDB.loot_tables[table].entries:
				if e[0] == id:
					tables.append(table)
		var vendors := []
		for shop in Trading.SHOPS:
			if id in Trading.stock(shop):
				vendors.append(shop)
		rows[id] = {"name": d.name, "category": d.category, "grid": [d.w,d.h], "tables":tables, "shops":vendors,
			"sewn":Surfaces.sewn(id,d.category),
			"size_m": [snappedf(a.size.x,.0001),snappedf(a.size.y,.0001),snappedf(a.size.z,.0001)],
			"floor_m":snappedf(a.position.y,.0001), "triangles":tris, "surfaces":surfaces, "materials":mats.keys(),
			"model":ItemModels.GLB_MODELS.get(id,""), "worn":ItemModels.has_worn_gear(id),
			"icon":ItemIcons.art_id(id), "icons_present":ItemIcons.large(id)!=null and ItemIcons.small(id)!=null}
		for key in ["book","bulky","field_module","boss_only","short"]:
			if d.has(key):
				rows[id][key] = d[key]
	for table in ItemDB.loot_tables:
		for e in ItemDB.loot_tables[table].entries:
			assert(rows.has(e[0]), "missing loot " + str(e[0]))
	for vendor in Trading.VENDORS:
		for id in Trading.VENDORS[vendor]:
			assert(rows.has(id), "missing stock " + str(id))
	print("AUDIT ",rows.size())
	write("inventory",rows)

func wait_frames(n: int) -> void:
	for i in n:
		await RenderingServer.frame_post_draw

func capture(label: String) -> void:
	await wait_frames(8)
	get_viewport().get_texture().get_image().save_jpg(folder + label + ".jpg", .95)

func bench(label: String, action := Callable()) -> void:
	await wait_frames(40)
	var intervals := []
	var cpu := 0.0
	var gpu := 0.0
	var last := Time.get_ticks_usec()
	for i in 100:
		if action.is_valid():
			action.call(i)
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		intervals.append((now-last)/1000.0)
		last = now
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(rid)
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(rid)
	intervals.sort()
	report[label] = {"mean_ms":intervals.reduce(func(a,b):return a+b)/100.0, "p95":intervals[94],
		"p99":intervals[98],"worst":intervals[-1],"cpu_render":cpu/100,"gpu_render":gpu/100,
		"draws":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		"primitives":Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		"video_MiB":Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.0,
		"static_MiB":Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.0}
	print(label, " ",report[label])

func studio() -> void:
	canvas = Control.new()
	add_child(canvas)
	canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	canvas.add_child(bg)
	bg.color = Color("222b2d")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var previews := []
	for i in SET.size():
		var panel := Control.new()
		canvas.add_child(panel)
		panel.position = Vector2((i%3)*425+16,(i/3)*355+15)
		panel.size = Vector2(395,325)
		var preview := Preview.new()
		panel.add_child(preview)
		preview.inspect(samples[i])
		previews.append(preview)
	await capture("inspection")
	for preview in previews:
		preview.pivot.rotation.y += 2.5
		preview._frame()
	await capture("reverse")
	canvas.free()
	if folder.ends_with("studio/") or folder.ends_with("benchmark/"):
		return
	canvas = Control.new()
	add_child(canvas)
	for id in ItemDB.items:
		stacks.append(ItemStack.create(id))
	canvas.draw.connect(draw_inventory)
	await capture("grid")
	await bench("redraw",func(_i):canvas.queue_redraw())
	canvas.free()
	var list := GridContainer.new()
	list.columns = 18
	add_child(list)
	var start := Time.get_ticks_usec()
	for shop in Trading.SHOPS:
		for id in Trading.stock(shop):
			list.add_child(ItemIcons.rect(id))
	report["vendor_create_ms"] = (Time.get_ticks_usec()-start)/1000.0
	await bench("stock")
	list.free()

func draw_inventory() -> void:
	canvas.draw_rect(Rect2(0,0,1600,900),Color("202629"))
	for i in stacks.size():
		ItemDraw.draw_item(canvas,stacks[i],Rect2((i%32)*40,(i/32)*64,40,60),i%3==1)

func live(raid: bool) -> void:
	var world
	var lo := Profile.loadout
	lo.slots["backpack"] = samples[4]
	for s in samples:
		if s != samples[4]:
			samples[4].contents.add_auto(s)
	if raid:
		world = Raid.new()
		world.setup(Raid.roll_conditions(Profile.begin_raid(), [], "everglades"))
		Game.raid = world
		add_child(world)
		while not world.started:
			await get_tree().process_frame
		world.player.condition.god_mode = true
	else:
		world = load("res://scripts/world/bunker_hub.gd").new()
		add_child(world)
	await get_tree().create_timer(1.0).timeout
	var p: Player = world.player
	p._pitch = -0.93
	var drops := Node3D.new()
	world.add_child(drops)
	drops.global_transform = p.global_transform
	for i in SET.size():
		var item := LooseItem.new()
		item.setup(ItemStack.create(SET[i]))
		drops.add_child(item)
		item.position = Vector3((i-2.5)*.28,.015,-1.1)
		if raid:
			var origin := item.global_position
			var query := PhysicsRayQueryParameters3D.create(origin+Vector3.UP,origin+Vector3.DOWN*3,1)
			var hit := p.get_world_3d().direct_space_state.intersect_ray(query)
			if not hit.is_empty():
				item.global_position = hit.position
	await wait_frames(45)
	await capture("world")
	if not raid and not folder.ends_with("benchmark/"):
		for i in 60:
			var item := LooseItem.new()
			item.setup(ItemStack.create(SET[i%6]))
			drops.add_child(item)
			item.position = Vector3((i%12-5.5)*.29,.015,-.35-(i/12)*.36)
		await bench("dense")
		await bench("respawn",func(i):
			var item := LooseItem.new()
			item.setup(ItemStack.create(SET[i%6]))
			item.position = drops.get_child(0).position
			drops.get_child(0).free()
			drops.add_child(item))
	p._pitch = -.13
	await wait_frames(20)
	var tablet = world.inventory_ui
	tablet.open("Inventory")
	await get_tree().create_timer(1.1).timeout
	tablet.panel.set_hover(samples[0])
	await capture("field")
	tablet.device.screen.get_texture().get_image().save_jpg(folder+"display.jpg",.96)
	if not raid and not folder.ends_with("benchmark/"):
		await bench("inspection_switch",func(i): tablet.panel.set_hover(samples[i%6]))
		tablet.panel.set_hover(samples[1])
		await capture("field_food")
	tablet._set_open(false)
	await get_tree().create_timer(.7).timeout
	p.view.set_third_person(true)
	await get_tree().create_timer(.7).timeout
	await capture("equipped")
	if raid:
		p.view.set_third_person(false)
		await get_tree().create_timer(.6).timeout
		for id in ItemDB.items:
			if ItemDB.is_bulky(id):
				assert(p.loadout.equip("hands",ItemStack.create(id)))
				await get_tree().create_timer(.55).timeout
				await capture("carry_"+id)
				p.loadout.unequip("hands")
				await wait_frames(12)
		p._pitch = -.93
		await wait_frames(20)
		p.flashlight.visible = true
		await capture("flashlight")
		p.flashlight.visible = false
		drops.position -= p.global_basis.z * 2.2
		for prop in drops.get_children():
			var origin: Vector3 = prop.global_position
			var query := PhysicsRayQueryParameters3D.create(origin+Vector3.UP*2,origin+Vector3.DOWN*4,1)
			var hit := p.get_world_3d().direct_space_state.intersect_ray(query)
			if not hit.is_empty():
				prop.global_position = hit.position
		p._pitch = -.41
		await capture("approach")
