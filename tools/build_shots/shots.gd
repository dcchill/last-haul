extends Node

## Renders bunker build mode scenarios to PNG for visual review.

##   godot --path . --position -4000,-4000 res://tools/build_shots/shots.tscn -- <outdir> <w>x<h> <scenario>[,<scenario>...]

## Scenarios: idle, place_valid, place_invalid, place_support, place_wall, place_free, manage_progress,

## manage_ready, manage_done, finish, catalog, catalog_locked, catalog_finishes, catalog_search



var out_dir := "user://shots"

var hub: Node3D

var svc: BuildService
var _sheet: Node



func _ready() -> void:

	var args := OS.get_cmdline_user_args()

	if args.size() > 0:

		out_dir = args[0]

	var res := Vector2i(1600, 900)

	if args.size() > 1 and "x" in args[1]:

		res = Vector2i(int(args[1].split("x")[0]), int(args[1].split("x")[1]))

	get_window().size = res

	var names: PackedStringArray = (args[2] if args.size() > 2 else "idle").split(",")

	DirAccess.make_dir_recursive_absolute(out_dir)

	Profile.save_path = "user://shots_%d.json" % OS.get_process_id()

	for n in names:

		await _scenario(n, res)

	get_tree().quit()



func _frames(n := 10) -> void:

	for i in n:

		await get_tree().process_frame



func _give(id: String, n: int) -> void:

	while n > 0:

		var s := ItemStack.create(id, n)

		n -= s.count

		Profile.stash.add_auto(s)



func _fresh(stock := true) -> void:
	if _sheet != null:
		_sheet.queue_free()
		_sheet = null

	if hub != null:

		hub.queue_free()

		await _frames(2)

	Profile.new_profile()

	Profile.loadout.clear()

	Profile.stash.clear()

	if stock:

		for id in ["mat_lumber", "mat_scrap_metal", "mat_hardware", "mat_fabric", "mat_paint", "mat_cement", "mat_panel"]:

			_give(id, 30)

	hub = load("res://scripts/world/bunker_hub.gd").new()

	add_child(hub)

	await _frames(6)

	svc = hub.build_service



func _built(def_id: String, x: float, z: float, yaw := 0.0, variant := "", parent := "") -> String:

	var r := svc.place({"def": def_id, "variant": variant, "room": "quarters_1", "pos": Vector3(x, 4.0, z), "yaw": yaw, "parent": parent})

	if not r.ok:

		push_warning("place %s: %s" % [def_id, r.get("reason", "")])

		return ""

	svc.st().instances[r.id].done = svc.now() - 1.0

	svc.tick()

	svc.finalize(r.id)

	return r.id



func _look(from: Vector3, yaw: float, pitch: float) -> void:

	hub.player.position = from

	hub.player.velocity = Vector3.ZERO

	hub.player._yaw = yaw

	hub.player._pitch = pitch

	hub.player.rotation.y = yaw



func _furnish() -> void:
	_built("mattress_bed", 4.9, 26.0, 0.0)
	_built("wooden_table", 3.4, 25.25, 0.0)
	_built("wooden_crate", 5.65, 27.6, 0.0)
	_built("rug", 3.2, 27.3, 0.0)
	await _frames(2)
	var t := ""
	for iid in svc.st().instances:
		if svc.st().instances[iid].def == "wooden_table":
			t = iid
	if t != "":
		_built("desk_lamp", 3.0, 25.25, 0.0, "", t)
	await _frames(4)

## Looks at a world point from a standing position.
func _aim(from: Vector3, target: Vector3) -> void:
	hub.player.position = from
	var yaw := 0.0
	var pitch := 0.0
	# Converge on the target using the camera's real pose, so any rig offset is absorbed.
	for i in 6:
		_look(from, yaw, pitch)
		await get_tree().physics_frame
		var eye: Vector3 = hub.player.eye_pos()
		var want := (target - eye).normalized()
		var have: Vector3 = hub.player.look_dir()
		yaw += atan2(-want.x, -want.z) - atan2(-have.x, -have.z)
		pitch += asin(want.y) - asin(have.y)
	var fin: Vector3 = hub.player.look_dir()
	print("AIM eye ", hub.player.eye_pos(), " dir ", fin, " target ", target)

func _shoot(name: String) -> void:

	await _frames(14)

	await RenderingServer.frame_post_draw

	var img := get_viewport().get_texture().get_image()

	var path := "%s/%s.png" % [out_dir, name]

	img.save_png(path)

	print("saved ", path)



func _scenario(name: String, res: Vector2i) -> void:

	var suffix := "" if res == Vector2i(1600, 900) else "_%dx%d" % [res.x, res.y]

	var stock := name != "catalog_locked"

	await _fresh(stock)

	var bm: BuildMode = hub.build_mode

	var base := Vector3(4.2, 4.05, 28.3)

	match name:

		"probe":

			var room := BuildDefs.room("quarters_1")

			print("BOUNDS ", room.bounds, " shell ", room.shell)

			for def in ["wooden_crate", "wooden_table", "mattress_bed", "workbench", "rug"]:

				var okp: Array = []

				for xi in range(0, 32):

					for zi in range(0, 20):

						var x: float = room.bounds.position.x + 0.1 + xi * 0.25

						var z: float = room.bounds.position.y + 0.1 + zi * 0.25

						var ev := svc.evaluate({"def": def, "room": "quarters_1", "pos": Vector3(x, 4.0, z), "yaw": 0.0, "parent": ""})

						if ev.ok:

							okp.append(Vector2(x, z))

				print("OK ", def, " ", okp.size(), " ", okp.slice(0, 400, 12))

			return

		"thumbs":
			var th: BuildThumbs = hub.build_thumbs
			var wanted: Array = []
			for id in BuildDefs.buildable_ids():
				for vid in BuildDefs.variants(BuildDefs.buildable(id)):
					wanted.append([id, vid])
			for w in wanted:
				th.furniture(w[0], w[1])
			var waited := 0
			while th.pending() > 0 and waited < 900:
				await get_tree().process_frame
				waited += 1
			var missing := 0
			var sheet := GridContainer.new()
			sheet.columns = 8
			var layer := CanvasLayer.new()
			layer.layer = 50
			var bg := ColorRect.new()
			bg.color = Color(0.1, 0.1, 0.1)
			bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			layer.add_child(bg)
			layer.add_child(sheet)
			add_child(layer)
			_sheet = layer
			for w in wanted:
				var tex: Texture2D = BuildThumbs.cache.get(BuildThumbs.key_for(w[0], w[1]))
				if tex == null:
					missing += 1
				var tr := TextureRect.new()
				tr.texture = tex
				tr.custom_minimum_size = Vector2(150, 150)
				tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				sheet.add_child(tr)
			print("THUMBS wanted=", wanted.size(), " missing=", missing, " cache=", BuildThumbs.cache.size())
		"finish_done":
			await _furnish()
			var fr := svc.begin_finish("quarters_1/wall_north", "painted_concrete", "green")
			print("FIN ", fr)
			for jid in svc.st().surface_jobs.keys():
				svc.st().surface_jobs[jid].done = svc.now() - 1.0
				svc.tick()
				print("FIN2 ", svc.finalize_finish(jid))
			await _frames(6)
			await _aim(Vector3(4.2, 4.05, 27.4), Vector3(4.0, 5.2, 24.15))
			bm.enter()
			var q := PhysicsRayQueryParameters3D.create(hub.player.eye_pos(), hub.player.eye_pos() + hub.player.look_dir() * 12.0, 1)
			q.exclude = [hub.player.get_rid()]
			var hit: Dictionary = hub.player.get_world_3d().direct_space_state.intersect_ray(q)
			print("RAY ", hit.get("position"), " ", hit.get("normal"), " ", hit.get("collider"))
			var sk = hub.build_world._skins.values()[0]
			print("SKINNODE ", sk, " vis=", sk.is_visible_in_tree(), " mat=", sk.material_override, " aabb=", sk.mesh.get_aabb(), " layers=", sk.layers)
		"idle":

			await _furnish()

			_look(base, 0.0, -0.35)

			bm.enter()

		"place_valid":

			await _furnish()

			await _aim(Vector3(5.5, 4.05, 27.8), Vector3(3.15, 4.0, 26.75))

			bm.enter()

			bm.start_placing("workbench", "worn")

		"place_invalid":

			await _furnish()

			await _aim(Vector3(5.5, 4.05, 27.8), Vector3(4.4, 4.0, 26.0))

			bm.enter()

			bm.start_placing("wooden_table", "worn")

		"place_support":

			await _furnish()

			await _aim(Vector3(4.5, 4.05, 27.8), Vector3(3.5, 4.76, 25.25))

			bm.enter()

			bm.start_placing("personal_computer", "tan")

		"place_wall":

			await _furnish()

			await _aim(Vector3(3.0, 4.05, 27.5), Vector3(0.15, 5.4, 27.4))

			bm.enter()

			bm.start_placing("wall_shelf", "pine")

		"place_free":

			await _furnish()

			await _aim(Vector3(5.5, 4.05, 27.8), Vector3(3.15, 4.0, 26.75))

			bm.enter()

			bm.grid_snap = false

			bm.start_placing("rug", "olive")

		"manage_progress":

			await _furnish()

			var r := svc.place({"def": "wooden_crate", "room": "quarters_1", "pos": Vector3(2.9, 4.0, 27.0), "yaw": 0.0, "parent": ""})

			svc.st().instances[r.id].done = svc.now() + 9.0

			await _frames(4)

			await _aim(Vector3(4.4, 4.05, 27.8), Vector3(2.9, 4.5, 27.0))

			bm.enter()

		"manage_ready":

			await _furnish()

			var r2 := svc.place({"def": "wooden_crate", "room": "quarters_1", "pos": Vector3(2.9, 4.0, 27.0), "yaw": 0.0, "parent": ""})

			svc.st().instances[r2.id].done = svc.now() - 1.0

			svc.tick()

			await _frames(4)

			await _aim(Vector3(4.4, 4.05, 27.8), Vector3(2.9, 4.5, 27.0))

			bm.enter()

		"manage_done":

			await _furnish()

			await _aim(Vector3(5.8, 4.05, 27.8), Vector3(4.9, 4.2, 26.0))

			bm.enter()

		"finish":

			await _furnish()

			await _aim(Vector3(4.2, 4.05, 27.4), Vector3(4.0, 5.2, 24.15))

			bm.enter()

			bm.start_finishing("painted_concrete", "green")
			await _frames(4)
			print("SKIN ", bm._skin, " cur=", bm.cur)
			if bm._skin != null:
				print("SKIN2 vis=", bm._skin.is_visible_in_tree(), " aabb=", bm._skin.mesh.get_aabb(), " mat=", bm._skin.material_override, " pos=", bm._skin.global_position)

		"catalog", "catalog_locked", "catalog_finishes", "catalog_search":

			_give("bp_radio_set", 0)

			svc.grant_owned("steel_locker", 2)

			if name == "catalog_locked":

				pass

			_look(base, 0.0, -0.2)

			bm.enter()

			if name == "catalog_finishes":

				hub.build_ui.tab = BuildUI.FINISH_TAB

			if name == "catalog_search":

				hub.build_ui.search = "tab"

			hub.build_ui.open_catalog()

			if name == "catalog_locked":

				hub.build_ui.filter = "locked"

				hub.build_ui.refresh()

	if name == "catalog":
		await _frames(3)
		var cat := _find(hub.build_ui, "BuildCatalog")
		if cat != null:
			_dump(cat, 0)
	# let thumbnails render

	for i in 40:

		await get_tree().process_frame

	await _shoot(name + suffix)


func _find(n: Node, cls: String) -> Node:
	if n.get_script() != null and (n.get_script() as Script).get_global_name() == cls:
		return n
	for c in n.get_children():
		var r := _find(c, cls)
		if r != null:
			return r
	return null

func _dump(n: Node, depth: int) -> void:
	if n is Control and depth < 6:
		var c := n as Control
		print("  ".repeat(depth), n.get_class(), " size=", c.size, " min=", c.get_combined_minimum_size())
		for ch in n.get_children():
			_dump(ch, depth + 1)
