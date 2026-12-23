extends "res://tools/maps/woodlands/review.gd"
## -- ABSOLUTE_OUTPUT m4|raw|ITEM_ID [studio] [rain] [route] [part_ID ...]
## The retired M4 and a pre-registration specimen are visual stand-ins on a
## live MCX player pose. ITEM_ID uses the real loadout and equipment builder.
const Field := preload("res://scripts/field_os/preview.gd")
const SIZE := Vector2i(1920,1080)
const FACTORY_SOCKETS := {"magazine":"magazine","reflex":"optic","cap":"muzzle"}
const STUDIO := {
	"right": [Vector3.ZERO, .535],
	"left": [Vector3(0,PI,0), .535],
	"quarter": [Vector3(.27,-.68,0), .46],
	"detail": [Vector3(.19,-.32,0), .215],
	"inventory": [Vector3(.13,-.09,0), .535],
}

var folder: String
var source: String
var stack: ItemStack
var failed := false

func _fail(message: String) -> void:
	failed = true
	push_error(message)

func _assembly() -> Node3D:
	var result := Node3D.new()
	if source == "m4":
		# Last factory appearance, a2c6c003. The saved M4 ID now migrates to
		# the SLR. The original grip and tip remain in these source meshes.
		var kit := "res://assets/weapons/ar15/"
		var at := WeaponModels._side_to_weapon(WeaponModels._module("ar15","receiver").origin)
		_append(result, "res://assets/weapons/m4/cransh.scn", at)
		_append(result, kit+"barrel_145.glb", at, ["FrontSight"])
		_append(result, kit+"carry_handle.glb", at)
		_append(result, kit+"flip_front.glb", Vector3(0,.0363,-.431))
	else:
		var kit := "res://assets/weapons/meridian/"
		var body := WeaponModels._module("meridian","receiver")
		_append(result,kit+"receiver.glb",WeaponModels._side_to_weapon(body.origin),["FrontSight","RearSight"])
		for part in FACTORY_SOCKETS:
			var meta := WeaponModels._module("meridian",part)
			var at := WeaponModels._seat(meta,body.mounts,FACTORY_SOCKETS[part]) + WeaponModels._side_to_weapon(meta.origin)
			_append(result,kit+part+".glb",at)
	return result

func _append(holder: Node3D, path: String, at: Vector3, omit := []) -> void:
	var scene: Node = load(path).instantiate()
	for mesh: MeshInstance3D in scene.find_children("*","MeshInstance3D",true,false):
		if mesh.name in omit:
			continue
		var xf := WeaponModels._relative_xf(mesh,scene)
		xf.origin += at
		mesh.owner = null
		mesh.get_parent().remove_child(mesh)
		mesh.transform = xf
		if mesh.name == &"Handguard":
			mesh.set_meta("slot","handguard")
		if path.ends_with("/carry_handle.glb"):
			# Preserve the handle's graphite override from the retired loader.
			for i in mesh.mesh.get_surface_count():
				var mat := mesh.mesh.surface_get_material(i).duplicate() as StandardMaterial3D
				mat.albedo_color = Color("d2dce6") if mesh.name == &"RearAperture" or mat.resource_name == "Polymer" else Color("717e93")
				mat.resource_name = "CheckpointHandle"
				mat.metallic = .55
				mat.normal_scale = .65
				mesh.set_surface_override_material(i,mat)
		WeaponModels.EquipmentSurface.apply(mesh)
		holder.add_child(mesh)
	scene.free()

func review() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()<2 or not args[0].is_absolute_path() or DisplayServer.get_name()=="headless":
		_fail("Supply an absolute output directory, source and graphical display")
		get_tree().quit(1)
		return
	folder = args[0]
	source = args[1]
	var fixture := source in ["m4","raw"]
	if source == "raw":
		for part in ["receiver"] + FACTORY_SOCKETS.keys():
			if WeaponModels._module("meridian",part).is_empty():
				_fail("Missing imported Meridian "+part)
	elif not fixture and (not ItemDB.has(source) or ItemDB.weapon(source).is_empty()):
		_fail("Missing live weapon "+source)
	if args.has("studio") and (args.has("route") or args.has("rain")):
		_fail("Studio-only mode cannot exercise a deployment")
	if failed or DirAccess.make_dir_recursive_absolute(folder) != OK:
		get_tree().quit(1)
		return
	get_window().mode = Window.MODE_WINDOWED
	get_window().borderless = true
	get_window().size = SIZE
	get_window().position = Vector2i(-5000,-5000)
	await get_tree().process_frame
	Profile.save_path = "user://meridian_review_%d.json" % OS.get_process_id()
	Profile.new_profile()
	Game.settings.merge(Graphics.PRESETS.High,true)
	Game.settings.merge({"psx":false,"blocky_upscale":false,"upscaler":0,"grain":0.0,"show_fps":false},true)
	Graphics.apply(get_tree())
	ScreenFx.apply()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	stack = ItemStack.create("rifle_mcx" if fixture else source)
	stack.rounds = 1
	for option in args.slice(2):
		if option in ["studio","rain","route"]:
			continue
		if fixture or not option.begins_with("part_") or not ItemDB.has(option):
			_fail("Unexpected option "+option)
			break
		var bag := InvGrid.new(20,20)
		var part := ItemStack.create(option)
		bag.add_auto(part)
		var error := WeaponParts.fit(stack,part,[bag])
		if not error.is_empty():
			_fail("Cannot fit "+option+" "+error)
			break
		print("FITTED ",option)
	if failed:
		get_tree().quit(1)
		return
	if not args.has("rain"):
		await _studio()
	if not failed and not args.has("studio"):
		await _raid(args,fixture)
	Profile.delete_save()
	get_tree().quit(int(failed))

func _studio() -> void:
	var mode := get_window().content_scale_mode
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var field := Field.new()
	add_child(field)
	field.inspect(stack)
	if source in ["raw","m4"]:
		field.pivot.get_child(0).free()
		var item := _assembly()
		item.rotation.y = -PI*.5
		field.pivot.add_child(item)
		item.position -= ItemModels.visual_bounds(item).get_center()
	var model := field.pivot.get_child(0) as Node3D
	var triangles := 0
	var lod_count := 0
	var mapped := 0
	var tangent_count := 0
	var surfaces := 0
	for mesh: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		if not mesh.is_visible_in_tree():
			continue
		for i in mesh.mesh.get_surface_count():
			var indices: int = mesh.mesh.surface_get_array_index_len(i)
			triangles += (indices if indices else mesh.mesh.surface_get_array_len(i)) / 3
			surfaces += 1
			if mesh.mesh.surface_get_format(i) & Mesh.ARRAY_FORMAT_TANGENT:
				tangent_count += 1
			if mesh.mesh is ArrayMesh and not mesh.mesh.get("_surfaces")[i].get("lods",[]).is_empty():
				lod_count += 1
			var mat := mesh.get_active_material(i)
			if not mat:
				_fail("Missing active material on "+mesh.name)
			elif mat is StandardMaterial3D and mat.normal_enabled and mat.normal_texture and mat.ao_enabled and mat.ao_texture \
					and mat.ao_texture == mat.metallic_texture and mat.ao_texture == mat.roughness_texture:
				mapped += 1
	print("ASSEMBLY ",source," ",ItemModels.visual_bounds(model)," triangles ",triangles," surfaces ",surfaces,
		" with LOD ",lod_count," with tangent ",tangent_count," with normal and packed ORM ",mapped)
	if triangles == 0 or (source=="m4" and (triangles!=26879 or surfaces!=17)):
		_fail("Missing or changed reference geometry")
	await settle(4)
	for label in STUDIO:
		var detail: bool = label=="detail"
		field._backdrop.modulate = Color.WHITE if label=="inventory" else Color("787e89")
		field.pivot.rotation = STUDIO[label][0]
		field.pivot.position = Vector3(.065,-.049,0) if detail else Vector3.ZERO
		field.camera.size = STUDIO[label][1]
		field._refresh()
		await settle(3)
		var bounds := field.vp.get_texture().get_image().get_used_rect()
		if field.vp.size!=SIZE or not bounds.has_area() or (not detail and not Rect2i(Vector2i.ONE,field.vp.size-Vector2i.ONE*2).encloses(bounds)):
			_fail("Empty or clipped "+label)
		print("VIEW ",label," bounds ",bounds," camera ",field.camera.size)
		_shot(label)
	field.free()
	get_window().content_scale_mode = mode

func _shot(label: String) -> void:
	var img := get_viewport().get_texture().get_image()
	if img.get_size()!=SIZE or img.save_webp(folder.path_join(label+".webp"),true,.96)!=OK:
		_fail("Invalid image size or write error for "+label)
	print("FRAME ",source," ",label," ",img.get_size())

func _stand_in(model: Node3D, first: bool) -> void:
	for mesh: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		mesh.visible = false
	var shell := _assembly()
	WeaponModels.align_held_meshes(shell,{})
	for mesh: MeshInstance3D in shell.find_children("*","MeshInstance3D",true,false):
		mesh.layers = 2 if first else PlayerBody.UPPER_LAYER
		if first:
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	model.add_child(shell)

func _raid(args: PackedStringArray, fixture: bool) -> void:
	Profile.loadout.unequip("primary")
	Profile.loadout.equip("primary",stack)
	Profile.loadout.add_auto(ItemStack.create(stack.ammo_type,20))
	var raid := Raid.new()
	var conditions := Raid.roll_conditions(1,[],"woodlands")
	var climate := Climate.roll(1,"day")
	climate.merge({"start_hour":9.5,"precip":""},true)
	var rain := args.has("rain")
	if rain:
		climate.merge({"precip":"rain","precip_rate":.8,"name":"Rain","front_start":-120.0,"front_len":1800.0},true)
	conditions.merge({"insertion":"woodlands_northwest","time":"day","population":"none",
		"weather":"fog" if rain else "clear","climate":climate},true)
	var began := Time.get_ticks_msec()
	raid.setup(conditions)
	add_child(raid)
	while not raid.started:
		await get_tree().process_frame
	print("RAID ms ",Time.get_ticks_msec()-began," ",conditions)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	raid.hud.visible = false
	raid.zone.get_node("DayCycle").set_process(false)
	raid.zone.light_for_hour(9.5)
	var player := raid.player
	player.intent_override = DPMIntent.new()
	player.view.set_third_person(false)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(),true)
	await get_tree().create_timer(1.65).timeout
	if player.weapons.stack != stack or not player.weapons.model.is_visible_in_tree():
		_fail("Expected equipped model is missing")
		return
	var outside := raid.zone as ZoneOutdoor
	print("WEATHER front ",outside.atmosphere.front," rain ",raid.thermal.state.rain," wet ",outside.atmosphere.wet)
	if outside.atmosphere.front!=rain or not is_equal_approx(raid.thermal.state.rain,climate.precip_rate):
		_fail("Weather differs from requested conditions")
	if fixture:
		_stand_in(player.weapons.model,true)
	await settle(100)
	print("CAMERA ",player.camera.global_transform," fov ",player.camera.fov," scale ",get_viewport().scaling_3d_scale)
	await measure(source)
	_shot("first")
	player.view.set_third_person(true)
	await settle(40)
	if fixture:
		_stand_in(player.body._weapon,false)
	await settle(20)
	if not player.view.chase.current or not player.body._weapon.is_visible_in_tree():
		_fail("Third person weapon missing")
	_shot("chase")
	var side := Camera3D.new()
	add_child(side)
	side.cull_mask = player.view.chase.cull_mask
	var center := player.global_position + Vector3.UP*1.3
	side.global_position = center + player.camera.global_basis * Vector3(-1.45,.26,-.9)
	side.look_at(center - player.camera.global_basis.z * .34)
	side.fov = 42
	side.make_current()
	await settle(10)
	if not side.current or player.weapons.viewmodel.is_visible_in_tree():
		_fail("Wrong third person camera")
	_shot("third")
	if args.has("route"):
		if not fixture and not AROptic.fitted(stack):
			await _handling(raid,true)
			if not side.current or player.weapons.viewmodel.is_visible_in_tree():
				_fail("Third-person pose camera changed")
		var original := player.global_position
		player.intent_override.move = Vector2(0,-1)
		for i in 24:
			await get_tree().physics_frame
		side.global_position += player.global_position - original
		await settle(2)
		_shot("third_walk")
		var travel := original.distance_to(player.global_position)
		print("THIRD travel ",travel)
		if travel < .1:
			_fail("Failed to walk")
		player.intent_override.move = Vector2.ZERO
	side.queue_free()
	player.view.set_third_person(false)
	await settle(4)
	if args.has("route"):
		await _route(raid,fixture)
	raid.queue_free()
	await settle(2)
	AmbienceManager.stop_ambience(0.0)
	await get_tree().create_timer(.25).timeout

func _handling(raid: Raid, third: bool) -> void:
	var prefix := "third_" if third else ""
	var player := raid.player
	var w := player.weapons
	if not third:
		raid.hud.visible = true
		await get_tree().create_timer(.6).timeout
		_shot("hud")
	Input.action_press("aim")
	await get_tree().create_timer(.85).timeout
	if w.ads_t<.99 or (not third and not player.camera.current) or (third and not player.view.shoulder_aiming()):
		_fail("ADS did not settle")
	var ar := AROptic.fitted(stack)
	if ar and (not w.ar_display or w.ar_display.part!=ar or not w.dot_sight()):
		_fail("AR display is inactive")
	print("AIM ",w.ads_t," ",w.model.get_node("Sight").position," dot ",w.dot_sight()," AR ",ar.id if ar else "none")
	_shot(prefix+"aim")
	Input.action_release("aim")
	await get_tree().create_timer(.55).timeout
	await get_tree().process_frame
	Input.action_press("inspect_weapon")
	await RenderingServer.frame_post_draw
	Input.action_release("inspect_weapon")
	await get_tree().create_timer(.95).timeout
	_pose(w,prefix+"inspect","inspecting")
	await get_tree().create_timer(1.55).timeout
	var old_rounds := stack.rounds
	w.start_reload()
	await get_tree().create_timer(w.reload_total()*.45).timeout
	_pose(w,prefix+"reload","reloading")
	if third:
		# Check hand contact from the other side of the carrier at the pouch.
		var camera := get_viewport().get_camera_3d()
		var original := camera.global_transform
		var center := player.global_position + Vector3.UP*1.16
		camera.global_position = center + player.camera.global_basis * Vector3(.55,.05,-1.65)
		camera.look_at(center)
		await settle(2)
		_pose(w,"third_pouch","reloading")
		camera.global_transform = original
	await get_tree().create_timer(w.reload_total()*.14).timeout
	_pose(w,prefix+"seat","reloading")
	await get_tree().create_timer(w.reload_total()*.51).timeout
	if stack.rounds<=old_rounds or w.state!="idle":
		_fail("Reload did not complete")
	print("RELOADED ",stack.rounds)
	var draw_sample := w.draw_time()*.72
	w.request_slot("secondary")
	await get_tree().create_timer(w.SWAP_TIME*.4).timeout
	_pose(w,prefix+"holster","holstering")
	await get_tree().create_timer(1.35).timeout
	if w.slot!="secondary" or not w.stack or w.stack==stack:
		_fail("Weapon did not switch")
	_shot(prefix+"secondary")
	w.request_slot("primary")
	await get_tree().create_timer(w.SWAP_TIME+draw_sample).timeout
	_pose(w,prefix+"draw","drawing")
	await get_tree().create_timer(.8).timeout
	if w.stack!=stack or w.state!="idle":
		_fail("Primary was not restored")
	raid.hud.visible = false
	if third:
		# Some calibres have no reserve in a new profile.
		player.loadout.add_auto(ItemStack.create(stack.ammo_type,20))
		var fired := w.shots_fired
		await get_tree().process_frame
		Input.action_press("fire")
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		Input.action_release("fire")
		await get_tree().create_timer(.6).timeout
		if w.shots_fired<=fired:
			_fail("No shot before the second reload")

func _route(raid: Raid, fixture: bool) -> void:
	var player := raid.player
	if not fixture:
		await _handling(raid,false)
	var original := player.global_position
	player.intent_override.move = Vector2(0,-1)
	for i in 21:
		await get_tree().physics_frame
	_shot("walk")
	var travel := original.distance_to(player.global_position)
	print("FIRST travel ",travel)
	if travel < .1 or not player.camera.current:
		_fail("First-person walk failed")
	player.intent_override.move = Vector2.ZERO
	await get_tree().create_timer(.45).timeout
	var terrain: DemTerrain = raid.zone.terrain
	var road := Vector3(-218,terrain.height_at(-218,-2247)+.14,-2247)
	terrain._ensure_solid(road,1,100)
	player.global_position = road
	player._yaw = -PI*.6
	await settle(160)
	if not player.is_on_floor():
		_fail("Road placement did not settle")
	print("ROAD ",player.global_position," on floor ",player.is_on_floor())
	_shot("road")
	await traverse(raid,folder)
	if player.global_position.z < -2240.1 or not player.is_on_floor():
		_fail("Player did not reach Station 07")
	for hour in [18.5,22.0]:
		raid.zone.light_for_hour(hour)
		await settle(45)
		_shot("dusk" if hour<20 else "night")
	player.flashlight.visible = true
	await settle(25)
	_shot("torch")
	if not fixture:
		raid.zone.light_for_hour(9.5)
		player.flashlight.visible = false
		var pickup := LooseItem.new()
		pickup.setup(ItemStack.create(source))
		raid.add_child(pickup)
		pickup.global_position = player.global_position + Vector3(0,0,-1.13)
		var inspection := Camera3D.new()
		add_child(inspection)
		inspection.cull_mask = player.view.chase.cull_mask
		inspection.global_position = pickup.global_position + Vector3(0,1.43,-.42)
		inspection.look_at(pickup.global_position)
		inspection.fov = 47
		inspection.make_current()
		await settle(45)
		print("PICKUP ",pickup.get_prompt(player))
		_shot("pickup")
		inspection.queue_free()

func save(_folder: String, label: String) -> void:
	_shot(label)

func _pose(w: PlayerWeapons, label: String, expected: String) -> void:
	print("POSE ",label," ",w.state," ",w.state_t)
	var visible := w.player.body._weapon.is_visible_in_tree() if w.player.view.third_person else w.model.is_visible_in_tree()
	if w.state!=expected or w.stack!=stack or not visible:
		_fail("Missed pose "+label)
	_shot(label)
