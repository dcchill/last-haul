extends RefCounted
const Outfit := preload("res://scripts/inventory/outfit.gd")
const Wardrobe := preload("res://scripts/ui/wardrobe.gd")
const Bench := preload("res://scripts/gunsmith/panel.gd")
var t

func _capture(id: String) -> void:
	var path := OS.get_environment("LH_KIT_CAPTURE")
	if path.is_empty() or DisplayServer.get_name() == "headless":
		return
	for i in 5:
		await RenderingServer.frame_post_draw
	var image := t.get_viewport().get_texture().get_image() as Image
	if OS.get_environment("LH_STUDIO_REVIEW") == "1":
		t.eq(image.save_png(path.path_join(id+".png")),OK,"studio capture")
		return
	image.resize(1280,roundi(1280.0*image.get_height()/image.get_width()),Image.INTERPOLATE_LANCZOS)
	t.eq(image.save_jpg(path.path_join(id+".jpg"),.94),OK,"saved "+id)

func test_fitting_transaction() -> void:
	Profile.new_profile()
	var old_save := Profile.to_dict()
	old_save.erase("wardrobe")
	Profile.from_dict(old_save)
	t.eq(Profile.wardrobe,{},"older profile")
	var bag := ItemStack.create("bag_hiker")
	var old: ItemStack = Profile.loadout.slots.backpack
	var hat := ItemStack.create("cloth_beanie")
	var helm := ItemStack.create("helmet_steel")
	for item in [bag,hat,helm]:
		t.check(Profile.stash.add_auto(item),"put into stash")
	var model := Outfit.new()
	var before := Profile.to_dict()
	t.eq(model.choose("backpack",bag),"","try another pack")
	t.eq(model.choose("head",hat),"","try on beanie")
	t.check(model.choose("helmet",helm) != "","head layers conflict")
	model.undo()
	t.eq(model.slots.head,null,"undo only head")
	t.eq(Profile.to_dict(),before,"read-only preview")
	t.check(Profile.stash.remove(bag),"withdraw before confirmation")
	t.check(model.apply() != "","stale source")
	t.eq(Profile.loadout.slots.backpack,old,"never displaced")
	Profile.stash.add_auto(bag)
	var path: String = Profile.save_path
	Profile.save_path = "user://no-such-directory/failed.json"
	t.check(model.apply() != "","save failure rejected")
	Profile.save_path = path
	t.check(Profile.stash.contains(bag) and Profile.loadout.slots.backpack == old,"rollback exact references")
	t.eq(model.apply(),"","confirm pack")
	t.check(Profile.loadout.slots.backpack == bag and Profile.stash.contains(old),"pack and contents stay together")
	t.check(model.apply() != "","no replay")
	Profile.stash = InvGrid.new(1,1)
	model.choose("backpack",null)
	t.check(model.apply() != "","no room to put pack")
	t.eq(Profile.loadout.slots.backpack,bag,"full stash keeps pack")
	model.reset()
	t.check(model.recall({"ids":{}}) != "","bad recipe")
	var partial := model.recipe("Partial")
	partial.ids.armor = "retired_carrier"
	partial.ids.secondary = ""
	partial.weapons.erase("secondary")
	t.eq(model.recall(partial),"","load incomplete kit")
	t.check(model.missing.has("armor") and model.apply() != "","explicit partial required")
	Profile.stash = InvGrid.new(10,10)
	model.partial = true
	t.eq(model.apply(),"","apply available slots")
	t.eq(Profile.loadout.slots.secondary,null,"sidearm moved to storage")
	t.eq(Profile.stash.count_of("pistol_p9"),1,"one sidearm")
	Profile.new_profile()

func test_specific_instances() -> void:
	Profile.new_profile()
	var bag := ItemStack.create("bag_hiker")
	var spare := ItemStack.create(bag.id)
	var drawer := InvGrid.new(10,10)
	Profile.bunker.containers["drawer"] = drawer
	t.check(drawer.add_auto(bag) and drawer.add_auto(spare),"both packs stored")
	bag.contents.add_auto(ItemStack.create("med_bandage"))
	var model := Outfit.new()
	model.choose("backpack",bag)
	var recipe := model.recipe("Patrol")
	model.reset()
	t.eq(model.recall(recipe),"","recall duplicate types")
	t.check(model.missing.has("backpack"),"avoid silently choosing between packs")
	model.choose("backpack",bag)
	t.eq(model.apply(),"","choose exact pack")
	t.check(drawer.contains(spare) and not drawer.contains(bag),"only selected pack moves")
	t.eq(Profile.loadout.slots.backpack.contents.count_of("med_bandage"),1,"contents preserved")
	Profile.new_profile()

func test_earned_cloth() -> void:
	Profile.new_profile()
	t.check(not Outfit.unlocked("Riverbed"),"new profile starts locked")
	t.eq(Trading.buy("ApparelArmor","cloth_gloves"),"","buy gloves at outfitter")
	var gloves: ItemStack = Profile.loadout.slots.gloves
	t.check(gloves != null,"trader grants one real pair")
	Profile.begin_raid()
	var model := Outfit.new()
	model.tint("Trousers","Moss")
	t.check(model.apply() != "","no fitting mid-raid")
	Profile.apply_raid_result({"outcome":"extracted","kills":{}})
	t.check(Outfit.unlocked("Riverbed"),"earned pattern")
	model.reset()
	var mass := Profile.loadout.total_weight()
	model.tint("Trousers","Riverbed")
	model.tint("Gloves","Clay")
	Profile.wardrobe.recipes = [model.recipe("Marsh")]
	t.eq(model.apply(),"","free finish")
	t.eq(Profile.loadout.total_weight(),mass,"cosmetic only")
	Profile.begin_raid()
	Profile.apply_raid_result({"outcome":"died","kills":{}})
	Profile.new_profile()
	t.check(Profile.load_save(),"restart")
	t.check(Outfit.unlocked("Riverbed"),"knowledge survives")
	t.eq(Outfit.colors().get("Trousers"),"Riverbed","appearance survives")
	t.check(Profile.loadout.is_empty(),"gear lost")
	model.reset()
	t.eq(model.recall(Profile.wardrobe.recipes.front()),"","recipe survives")
	t.check(model.missing.has("gloves") and not model.slots.gloves,"no phantom pair")
	Profile.wardrobe.dyes = {"Jacket":"future","Gloves":42}
	t.eq(Outfit.colors(),{},"unknown finishes ignored")
	Profile.new_profile()

func test_unarmed_fitting() -> void:
	if DisplayServer.get_name() == "headless":
		return
	Profile.new_profile()
	Profile.loadout.clear()
	Profile.loadout.equip("outer",ItemStack.create("cloth_rainshell"))
	var panel := Wardrobe.new()
	t.add_child(panel)
	await t.get_tree().process_frame
	var view := panel.preview
	view.face(0.0)
	await RenderingServer.frame_post_draw
	var pixels := view.size * view.get_viewport().get_final_transform().get_scale()
	var longest := maxi(view.vp.size.x,view.vp.size.y)
	t.check(longest >= floori(minf(1440.0,maxf(pixels.x,pixels.y))),"fit to display pixels")
	t.check(longest <= 1440,"limit operator preview allocation")
	await _capture("unarmed_front")
	view._move(Vector3(0.0,1.05,1.34))
	await _capture("unarmed_shell")
	panel.free()
	Profile.new_profile()

const KITS := {
	"Recon":["helmet_jcc_h7","","rig_jcc_cr1","bag_jcc_bp1","cloth_rainshell","Moss","Riverbed"],
	"Heavy":["helmet_jcc_h9","armor_jcc_pc4","rig_jcc_cr3","bag_jcc_bp4","cloth_parka","Riverbed","Clay"],
	"Salvage":["cloth_beanie","armor_leather","","bag_hiker","cloth_fleece","Clay","Moss"],
	"Contract":["helmet_redline","armor_redline_field","rig_redline_recon","bag_redline","cloth_rainshell","Slate","Night pine"]
}
func test_kit_library() -> void:
	Profile.new_profile()
	Profile.stats.extracts = 5
	Profile.stash = InvGrid.new(28,32)
	for kit in KITS.values():
		for id in kit.slice(0,5):
			if id != "" and not Profile.stash.count_of(id):
				t.check(Profile.stash.add_auto(ItemStack.create(id)),"stock "+id)
	var start := Time.get_ticks_usec()
	var panel := Wardrobe.new()
	t.add_child(panel)
	print("WARDROBE open us ",Time.get_ticks_usec()-start)
	for label in KITS:
		var kit: Array = KITS[label]
		var model := panel.draft
		model.choose("helmet",null)
		model.choose("head",null)
		for i in 5:
			var k: String = ["head" if kit[0].begins_with("cloth") else "helmet","armor","rig","backpack","outer"][i]
			var item: ItemStack
			for pair in model.options(k):
				if pair[0].id == kit[i]:
					item = pair[0]
			t.check(kit[i] == "" or item != null,"owned "+kit[i])
			t.eq(model.choose(k,item),"","fit "+k)
		model.tint("Jacket",kit[5])
		model.tint("Trousers",kit[6])
		panel._select("recipes")
		panel.title.text = label
		panel._edit("new")
		t.eq(model.apply(),"","equip "+label)
		panel._select("armor")
		t.eq(panel.book.size(),KITS.keys().find(label)+1,"saved kit")
		print("WARDROBE ",label," ",model.stats(model.slots))
		panel.preview.face(-.27)
		await _capture(label+"_front")
		panel.preview.face(PI+.18)
		await _capture(label+"_back")
		if label == "Salvage" or OS.get_environment("LH_STUDIO_REVIEW") == "1":
			panel.preview.face(PI/2)
			await _capture(label+"_side")
	panel._select("helmet")
	panel.preview.inspect("helmet")
	if OS.get_environment("LH_KIT_CAPTURE") != "" and DisplayServer.get_name() != "headless":
		await t.get_tree().create_timer(.33).timeout
	await _capture("portrait")
	if OS.get_environment("LH_STUDIO_REVIEW") == "1" and DisplayServer.get_name() != "headless":
		panel._select("outer")
		panel.preview.inspect("outer")
		await t.get_tree().create_timer(.4).timeout
		await _capture("garment")
	panel._select("recipes")
	panel._recall(0)
	t.check(panel.draft.missing.is_empty(),"find exact kit")
	t.eq(panel.draft.slots.helmet.id,"helmet_jcc_h7","rehearse without committing")
	t.eq(Profile.loadout.slots.helmet.id,"helmet_redline","live remains untouched")
	panel._edit("copy")
	panel.title.text = "Spare"
	panel._edit("rename")
	t.eq(panel.book.back().title,"Spare","duplicate and rename")
	panel._edit("delete")
	t.eq(panel.book.size(),4,"delete copy")
	panel._recall(0)
	panel.preview.face(-.27)
	await _capture("recall")
	panel._select("dyes")
	await _capture("cloth")
	panel.free()
	t.check(Profile.load_save(),"reload kits")
	t.eq(Profile.wardrobe.recipes.size(),4,"four recipes on disk")
	Profile.new_profile()

func test_assembly() -> void:
	Profile.new_profile()
	var gun := ItemStack.create("rifle_m16_service")
	gun.rounds = 11
	gun.ammo_type = "ammo_556_nato"
	gun.fouling = .31
	Profile.loadout.unequip("primary")
	Profile.loadout.equip("primary",gun)
	var part := ItemStack.create("part_red_dot_micro")
	Profile.stash.add_auto(part)
	var piece := BuildPiece.new()
	piece.iid = "bench"
	t.add_child(piece)
	Profile.bunker.instances.bench = {"def":"gunsmith_1","phase":"completed","container":"","upgrade":{}}
	var bench := Bench.new()
	bench.setup(piece,func(): pass)
	t.add_child(bench)
	var start := Time.get_ticks_usec()
	bench._fit(part)
	var preview_time := Time.get_ticks_usec()-start
	t.check(bench.quick and Profile.stash.contains(part),"one free owned fit")
	bench.request_leave()
	t.check(is_instance_valid(bench.prompt),"unsaved warning")
	bench.prompt.canceled.emit()
	bench._history(bench.undo,bench.redo)
	t.check(not bench.quick and not bench.trial.parts.has("optic"),"undo")
	bench._history(bench.redo,bench.undo)
	bench._favorite(part.id)
	bench._tab("Presets")
	bench.name_box.text = "Marsh light"
	bench._save()
	bench.free()
	t.check(Profile.load_save(),"restart before assembly")
	gun = Profile.loadout.slots.primary
	part = Profile.stash.stacks().filter(func(s): return s.id == "part_red_dot_micro").front()
	Profile.bunker.instances.bench = {"def":"gunsmith_1","phase":"completed","container":"","upgrade":{}}
	bench = Bench.new()
	bench.setup(piece,func(): pass)
	t.add_child(bench)
	t.check(part.id in bench.book.favorites,"favorite retained")
	bench._load(bench.book.presets[0].design)
	t.check(bench.quick and bench.trial.parts.optic.id == part.id,"saved design reopened")
	await _capture("owned")
	bench.report.pressed.emit()
	t.check(not bench.browser.visible and bench.summary.get_parent().visible,"report replaces browser")
	await _capture("report")
	bench.report.pressed.emit()
	t.check(bench.browser.visible,"return from report")
	var row := bench.rows.get_child(0)
	bench._stars()
	t.eq(bench.rows.get_child_count(),1,"favorites filter")
	t.check(bench.rows.get_child(0)==row,"keep matching controls")
	bench._stars()
	bench.search.text = "no such item"
	bench._browse()
	t.check(bench.rows.get_child(0) is Label,"no stale filtered options")
	bench.search.clear()
	bench._browse()
	t.eq(bench.rows.get_child(0).get_meta("part_id",""),part.id,"restore owned first")
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var view := bench.preview
		t.check(view.can_detail(),"selected optic has visible geometry")
		t.check(absf(view.pivot.rotation.y) > .2,"angled weapon showcase")
		bench.side_view.pressed.emit()
		await t.get_tree().create_timer(.22).timeout
		t.check(view.pivot.rotation.is_zero_approx(),"profile button")
		await _capture("profile")
		view.reset_view()
		await t.get_tree().create_timer(.22).timeout
		var full := view.camera.size
		view.detail()
		await t.get_tree().create_timer(.25).timeout
		t.check(view.camera.size < full,"close-up magnifies the mounted optic")
		await _capture("detail")
		view.reset_view()
		await t.get_tree().create_timer(.25).timeout
		bench.mounts.get_child(0).pressed.emit()
		await RenderingServer.frame_post_draw
		var click := InputEventMouseButton.new()
		click.position = view._component("optic").get_center()
		click.button_index = MOUSE_BUTTON_LEFT
		for down in [true,false]:
			click.pressed = down
			view._gui_input(click)
		t.eq(bench.slot,"optic","pick fitted part from its projection")
	var funds := Profile.currency
	start = Time.get_ticks_usec()
	bench.action.pressed.emit()
	print("OWNED preview us ",preview_time," apply us ",Time.get_ticks_usec()-start)
	t.check(gun.parts.get("optic")==part and not Profile.stash.contains(part),"same owned optic")
	t.eq(Profile.currency,funds,"no charge")
	t.eq(gun.rounds,11,"rounds retained")
	t.check(is_equal_approx(gun.fouling,.31),"condition retained")
	var loaded := Outfit.new()
	Profile.wardrobe.recipes = [loaded.recipe("Marsh")]
	bench._tab("Presets")
	var kit_button := bench.rows.get_child(0) as Button
	t.check(kit_button.text.contains("Preview kit"),"saved kit visible at bench")
	kit_button.pressed.emit()
	t.eq(bench.tab,"Parts","linked kit opens editor")
	t.eq(bench.d,Outfit.Order.design(gun),"exact installed design")
	Profile.currency = 50000
	bench._fit(ItemStack.create("part_scope_6x"))
	t.check(not bench.quick,"purchase requires review")
	bench.action.pressed.emit()
	t.check(bench.review,"counter quote")
	await _capture("quote")
	Profile.currency -= 1
	bench.action.pressed.emit()
	t.check(gun.parts.get("optic")==part,"changed quote rejected")
	var quote: Dictionary = bench.order.plan([gun],bench.d,0)
	funds = Profile.currency
	bench.action.pressed.emit()
	t.check(bench.review and quote.total > 0,"fresh paid review")
	bench.action.pressed.emit()
	t.eq(Profile.currency,funds-quote.total,"one charge at the reviewed price")
	t.check(gun.parts.optic.id=="part_scope_6x" and Profile.stash.contains(part),"paid scope fitted and owned optic recovered")
	await _capture("purchased")
	bench.free()
	piece.free()
	Profile.new_profile()

func test_apparel_swaps() -> void:
	if DisplayServer.get_name() == "headless":
		return
	Profile.new_profile()
	Profile.loadout.clear()
	var panel := Wardrobe.new()
	t.add_child(panel)
	await t.get_tree().process_frame
	var view := panel.preview
	var slots := Profile.loadout.slots.duplicate()
	var actor := view.actor
	var mesh := actor.body.skin.body_mesh
	var skin := mesh.skin
	var bare := mesh.mesh
	t.eq(bare.get_surface_count(),1,"bare skin without tactical gloves")
	var outfits := [
		["cloth_issue_shirt","cloth_redline_cap",""],
		["cloth_vent_shirt","cloth_sunhat","cloth_redline_gloves"],
		["cloth_thermal","cloth_beanie","cloth_gloves"],
		["cloth_issue_jacket","cloth_redline_wrap",""],
		["cloth_parka","cloth_beanie","cloth_gloves"],
		["cloth_fleece","cloth_redline_cap","cloth_redline_gloves"],
		["cloth_rainshell","cloth_sunhat",""],
		["cloth_hazmat","","cloth_gloves"]
	]
	for outfit in outfits:
		var garment := ItemStack.create(outfit[0])
		slots.base = ItemStack.create("cloth_issue_shirt")
		slots.outer = null
		slots[garment.def().clothing.slot] = garment
		slots.head = ItemStack.create(outfit[1]) if outfit[1] else null
		slots.gloves = ItemStack.create(outfit[2]) if outfit[2] else null
		view.present(slots,{"Trousers":"Clay"})
		t.eq(mesh.skin,skin,"preserve skin on swap")
		t.eq(mesh.mesh.get_surface_count(),2 if slots.gloves else 1,"hand coverage "+outfit[0])
		t.eq(mesh.get_surface_override_material(0).get_shader_parameter("gloved"),slots.gloves != null,"wrist "+outfit[0])
		view._move(Vector3(-.54,1.27,1.48))
		await _capture(outfit[0])
	slots.gloves = null
	view.present(slots,{})
	t.eq(mesh.mesh,bare,"restore cached bare mesh")
	panel.free()
	Profile.new_profile()

func test_apparel_mounts() -> void:
	if DisplayServer.get_name() == "headless":
		return
	for id: String in ItemDB.items:
		var category := ItemDB.category(id)
		var head: bool = category == "helmet" or (category == "clothing" and ItemDB.get_def(id).clothing.slot == "head")
		if not head and category not in ["rig","armor","backpack"]:
			continue
		for layered in ([false] if head else [false,true]):
			var worn := ItemModels.worn_helmet(id) if head else ItemModels.worn_gear(id,layered)
			var bounds := ItemModels.visual_bounds(worn)
			t.check(bounds.is_finite() and bounds.has_volume(),id+" worn bounds")
			if head:
				t.check(bounds.intersects(AABB(Vector3(-.081,-.06,-.136),Vector3(.162,.25,.21))),id+" meets head envelope")
			else:
				t.check(bounds.intersects(AABB(Vector3(-.22,-.26,-.20),Vector3(.44,.55,.40))),id+" meets torso envelope")
			worn.free()

func test_apparel_bindings() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var pair := Loadout.new()
	for key in ["body","arms"]:
		var path := "hands/fists" if key == "arms" else "buzzcut"
		var rig := (load("res://assets/survivor/"+path+".glb") as PackedScene).instantiate()
		var node := rig.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
		for id in ["cloth_gloves","","cloth_redline_gloves",""]:
			pair.slots.gloves = ItemStack.create(id) if id else null
			preload("res://scripts/art/field_cloth.gd").dress(node,key,pair,{})
			t.eq(node.mesh.get_surface_count(),2 if id else 1,key+" coverage")
			for i in node.mesh.get_surface_count():
				var arrays := node.mesh.surface_get_arrays(i)
				var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
				var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
				var valid: bool = bones.size() == weights.size() and weights.size() == node.mesh.surface_get_array_len(i)*4
				var total := 0.
				for n in weights.size():
					valid = valid and bones[n] >= 0 and bones[n] < node.skin.get_bind_count() and weights[n] >= 0.
					total += weights[n]
					if n%4 == 3:
						valid = valid and absf(total-1.) < .001
						total = 0.
				t.check(valid,key+" skin indices and weights "+id)
		await RenderingServer.frame_post_draw
		rig.free()

func test_head_fit() -> void:
	if DisplayServer.get_name() == "headless":
		return
	Profile.new_profile()
	Profile.loadout.clear()
	var panel := Wardrobe.new()
	t.add_child(panel)
	await t.get_tree().process_frame
	var view := panel.preview
	view.set_process(false)
	var slots := Profile.loadout.slots.duplicate()
	var path := OS.get_environment("LH_HEAD_FIT")
	for id in ["","cloth_beanie","cloth_redline_cap","cloth_sunhat","cloth_redline_wrap","jcc_r4","jcc_g2"]:
		view.actor.dpm.state.camera_pitch = 0.
		slots.head = ItemStack.create(id) if id else null
		view.present(slots,{})
		var body := view.actor.body
		if id:
			t.check(body._helmet != null,id+" fitted")
			var bounds := ItemModels.visual_bounds(body._helmet)
			match id:
				"cloth_beanie","cloth_redline_cap","cloth_sunhat":
					t.check(bounds.end.y >= .182 and bounds.end.y < .21,id+" crown follows scalp")
					t.check(bounds.position.y < .08 and bounds.end.z > .068,id+" covers rear of head")
				"cloth_redline_wrap":
					t.check(bounds.position.z < -.14 and bounds.end.y < .059,"nose clearance and open eye line")
					t.check(bounds.end.z < .07,"wrap clears shoulder")
				"jcc_r4":
					t.check(bounds.position.y < -.04 and bounds.end.y < .20,"respirator seated around chin and crown")
				"jcc_g2":
					t.check(bounds.position.y > .03 and bounds.end.y > .10,"goggles centred on eyes")
					t.check(bounds.size.y < .074 and bounds.position.z > -.15,"compact G-2 height and projection %s" % bounds)
		if path.is_empty():
			continue
		for angle in [0,45,90,180,135,-90]:
			if angle in [135,-90]:
				view.actor.dpm.state.camera_yaw = .76 if angle == 135 else -.55
				view.actor.dpm.state.camera_pitch = -.48 if angle == 135 else .49
				body.update_pose(.25,Vector3.ZERO)
			view._move(Vector3(deg_to_rad(angle),1.64,4.6))
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var image := view.vp.get_texture().get_image()
			image.resize(420,roundi(420.*image.get_height()/image.get_width()),Image.INTERPOLATE_LANCZOS)
			t.eq(image.save_png(path.path_join(id+str(angle)+".png")),OK,id+" portrait")
	panel.free()
	Profile.new_profile()
