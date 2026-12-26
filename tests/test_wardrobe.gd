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

func test_operator_storage() -> void:
	Profile.new_profile()
	Profile.stash = InvGrid.new(18,20)
	var draft := Outfit.new()
	var pack := ItemStack.create("bag_jcc_bp2")
	var belt := ItemStack.create("jcc_belt")
	var helmet := ItemStack.create("helmet_jcc_h7")
	var pouch := ItemStack.create("jcc_roll")
	var spare := ItemStack.create("jcc_zip")
	var radio := ItemStack.create("jcc_r7")
	var lens := ItemStack.create("jcc_visor")
	var phones := ItemStack.create("jcc_comms")
	var meds := ItemStack.create("med_bandage")
	var existing_meds := Profile.loadout.count_item("med_bandage")
	pouch.contents.add_auto(meds)
	for item in [pack,belt,helmet,pouch,spare,radio,lens,phones]:
		t.check(Profile.stash.add_auto(item),"real source "+item.id)
	var before := Profile.to_dict()
	for pair in [["backpack",pack],["helmet",helmet],["belt",belt]]:
		t.eq(draft.choose(pair[0],pair[1]),"","try parent")
	var base := draft.stats(draft.slots)
	t.check(draft.fit("armor","utility",pouch) != "","no carrier modules")
	t.check(draft.fit("helmet","ears",lens) != "","mount mismatch")
	t.check(draft.fit("backpack","utility",pack) != "","self cycle")
	t.eq(draft.fit("backpack","utility",pouch),"","real occupied pouch")
	t.check(draft.fit("belt","utility",pouch) != "","no double assignment")
	t.eq(draft.fit("belt","utility",spare),"","belt cells")
	t.eq(draft.fit("backpack","radio",radio),"","radio")
	t.eq(draft.fit("helmet","face",lens),"","visor")
	t.eq(draft.fit("helmet","ears",phones),"","headset")
	var expected := draft.stats(draft.slots)
	t.eq(expected[1],base[1]+6,"two module grids")
	t.check(is_equal_approx(expected[0],base[0]+pouch.total_weight()+spare.total_weight()+radio.total_weight()+lens.total_weight()+phones.total_weight()),"exact module mass")
	t.eq(Profile.to_dict(),before,"fitting side effects")
	draft.choose("backpack",null)
	t.check(not draft.edits.has("backpack"),"remove parent in one step")
	draft.undo()
	t.eq(draft.shown().backpack.parts.utility,pouch,"undo restores selection")
	draft.redo()
	t.eq(draft.shown().backpack,null,"redo")
	draft.undo()
	var path: String = Profile.save_path
	Profile.save_path = "user://no-directory/failed.json"
	t.check(draft.apply() != "","fail after validation")
	Profile.save_path = path
	t.eq(Profile.to_dict(),before,"rollback includes child identities and occupied grids")
	t.check(pack.parts.is_empty() and Profile.stash.contains(pouch),"physical source restored")
	Profile.wardrobe.recipes = [draft.recipe("Freight")]
	t.eq(draft.apply(),"","commit all")
	t.check(draft.apply() != "","no repeat")
	t.eq(Profile.loadout.count_item("med_bandage"),existing_meds+1,"accessible from carried storage")
	t.check(not pouch.contents.add_auto(pack),"reject parent inside its own pouch")
	t.eq(Profile.loadout.carried_grids().count(pouch.contents),1,"one carried grid")
	t.check(preload("res://scripts/coop/manifest.gd").item(pack.to_dict(),0),"valid physical tree")
	t.check(Profile.load_save(),"reload from disk")
	var loaded: ItemStack = Profile.loadout.slots.backpack
	t.eq(loaded.parts.utility.contents.count_of("med_bandage"),1,"retained pouch contents")
	draft.reset()
	t.eq(draft.recall(Profile.wardrobe.recipes[0]),"","round trip recipe")
	t.check(not draft.dirty() and draft.missing.is_empty(),"no changes for identical kit")
	var partial := draft.recipe("unavailable")
	partial.modules.helmet.face = "missing_visor"
	t.eq(draft.recall(partial),"","removed child")
	t.check(draft.missing.has("helmet.face") and draft.plan().error != "","review unavailable child")
	draft.reset()
	t.eq(draft.fit("backpack","utility",null),"","detach occupied")
	t.eq(draft.apply(),"","detached")
	t.eq(Profile.loadout.count_item("med_bandage"),existing_meds,"no ghost access")
	var old: ItemStack = Profile.stash.stacks().filter(func(s): return s.id == "jcc_roll").front()
	t.eq(old.contents.count_of("med_bandage"),1,"moves with grid")
	t.eq(draft.fit("backpack","utility",old),"","replace")
	t.eq(draft.apply(),"","reattach")
	t.eq(draft.choose("backpack",null),"","swap whole parent")
	t.eq(draft.apply(),"","return parent")
	t.check(Profile.stash.contains(loaded) and loaded.parts.utility == old,"same parent and module")
	t.eq(old.contents.count_of("med_bandage"),1,"stash preserves contents")
	var record := loaded.to_dict()
	record.modules.utility.id = "retired_storage"
	var inactive := ItemStack.from_dict(record)
	t.check(not inactive.parts.has("utility") and inactive.to_dict().modules.utility == record.modules.utility,"retired module inert and preserved")
	Profile.new_profile()

func test_operator_face_and_displacement() -> void:
	Profile.new_profile()
	var helmet := ItemStack.create("helmet_jcc_h7")
	var mask := ItemStack.create("jcc_r4")
	var visor := ItemStack.create("jcc_visor")
	var loadout := Profile.loadout
	t.check(loadout.equip("helmet",helmet),"open helmet")
	t.check(Profile.stash.add_auto(mask) and Profile.stash.add_auto(visor),"store face options")
	var draft := Outfit.new()
	var clo: float = draft.stats(draft.original)[2]
	t.eq(draft.fit("helmet","face",mask),"","mask fits")
	t.check(draft.stats(draft.slots)[2]>clo,"fitted mask insulation")
	mask.moisture = .4
	t.check(draft.apply() != "" and Profile.stash.contains(mask),"recheck changed module")
	draft.reset()
	draft.fit("helmet","face",mask)
	t.eq(draft.apply(),"","fit respirator")
	t.eq(loadout.worn_layer("head"),mask,"one effective layer")
	var wearer := Player.new()
	wearer.loadout = loadout
	var condition := PlayerCondition.new()
	condition.player = wearer
	t.eq(condition.contamination_protection(),mask.def().contamination_protection,"filter works on mount")
	var stash := Profile.stash
	Profile.stash = InvGrid.new(1,1)
	draft.fit("helmet","face",null)
	t.check(draft.apply() != "" and helmet.parts.face == mask,"full stash protects module")
	Profile.stash = stash
	t.eq(draft.fit("helmet","face",visor),"","replace mask")
	t.eq(draft.apply(),"","exchange")
	t.check(Profile.stash.contains(mask) and helmet.parts.face == visor,"retain original face item")
	t.eq(condition.contamination_protection(),0.0,"visor has no filter")
	condition.free()
	wearer.free()
	Profile.new_profile()

func test_operator_legacy_and_collection() -> void:
	Profile.new_profile()
	var draft := Outfit.new()
	var legacy := draft.recipe("Old kit")
	legacy.erase("version")
	legacy.erase("modules")
	for k in ["boots","legs","belt"]:
		legacy.ids.erase(k)
	var original := Profile.loadout.to_dict()
	t.eq(draft.recall(legacy),"","old kit format")
	t.eq(Profile.loadout.to_dict(),original,"no migration grants")
	t.check(not Outfit.unlocked("Night Watch","Pack patch"),"patch locked")
	t.check(Trading.buy("ApparelArmor","armor_jcc_pc4r") != "","recovery tier")
	t.eq(Trading.buy("ApparelArmor","jcc_belt"),"","buy belt")
	var price := Trading.price("jcc_zip")
	t.check(Trading.buy("ApparelArmor","jcc_zip",price-1) != "","stale quote")
	t.eq(Trading.buy("ApparelArmor","jcc_zip",price),"","buy module")
	var part := Profile.loadout.find_stack(func(s): return s.id == "jcc_zip")
	t.check(part != null and Profile.loadout.remove_stack(part) and Profile.stash.add_auto(part),"store purchase")
	draft.reset()
	t.eq(draft.fit("belt","utility",part),"","fit purchase")
	Profile.wardrobe.recipes = [draft.recipe("Courier")]
	t.eq(draft.apply(),"","apply purchase")
	Profile.begin_raid()
	Profile.apply_raid_result({"outcome":"extracted","kills":{}})
	t.check(Outfit.unlocked("Switchback","Pack patch"),"achievement patch")
	draft.reset()
	draft.tint("Pack patch","Switchback")
	t.eq(draft.apply(),"","keep earned design")
	Profile.begin_raid()
	Profile.apply_raid_result({"outcome":"died","kills":{}})
	t.check(Profile.load_save(),"reload loss")
	draft.reset()
	t.eq(draft.dyes.get("Pack patch"),"Switchback","kept earned patch")
	t.eq(draft.recall(Profile.wardrobe.recipes[0]),"","lost parent and child")
	t.check(draft.missing.has("belt.utility") and not draft.slots.belt,"no free replacement")
	Profile.new_profile()

const BUILDS := {
	"Recon":["cloth_vent_shirt","","cloth_field_trousers","cloth_trail_boots","cloth_sunhat","","bag_jcc_bp1","",""],
	"Contractor":["cloth_issue_shirt","cloth_fleece","cloth_lined_trousers","cloth_trail_boots","cloth_beanie","armor_leather","bag_hiker","jcc_belt","jcc_zip"],
	"Assault":["cloth_thermal","cloth_rainshell","cloth_field_trousers","cloth_trail_boots","helmet_jcc_h7","armor_jcc_pc3","bag_jcc_bp2","jcc_belt","jcc_zip"],
	"Juggernaut":["cloth_vent_shirt","cloth_parka","cloth_lined_trousers","cloth_insulated_boots","helmet_jcc_h7","armor_jcc_pc4r","bag_jcc_bp4","jcc_belt","jcc_roll"]
}

func test_operator_examples() -> void:
	for label in BUILDS:
		Profile.new_profile()
		Profile.stats.extracts = 6
		Profile.stash = InvGrid.new(24,22)
		Profile.loadout.unequip("rig")
		var draft := Outfit.new()
		var ids: Array = BUILDS[label]
		for i in 8:
			var slot: String = ["base","outer","legs","boots","helmet" if ids[4].begins_with("helmet") else "head","armor","backpack","belt"][i]
			var item: ItemStack
			if ids[i]:
				item = ItemStack.create(ids[i])
				Profile.stash.add_auto(item)
			t.eq(draft.choose(slot,item),"","select "+slot)
		if ids[8]:
			var module := ItemStack.create(ids[8])
			Profile.stash.add_auto(module)
			t.eq(draft.fit("belt","utility",module),"","utility")
		if draft.slots.helmet:
			var face := ItemStack.create("jcc_g2" if label=="Assault" else "jcc_visor")
			Profile.stash.add_auto(face)
			t.eq(draft.fit("helmet","face",face),"","head setup")
		var numbers := draft.stats(draft.slots)
		draft.tint("Trousers",{"Recon":"Moss","Contractor":"Slate","Assault":"Riverbed","Juggernaut":"Ash block"}[label])
		if draft.slots.helmet:
			draft.tint("Carrier","Riverbed" if label=="Assault" else "Charcoal")
			draft.tint("Cover","Moss" if label=="Assault" else "Slate")
			draft.tint("Carrier patch","Rook 07" if label=="Assault" else "Night Watch")
		if Outfit.supports("Pack",draft.slots):
			draft.tint("Pack","Night pine")
		t.eq(draft.stats(draft.slots),numbers,"cosmetic only")
		t.eq(draft.apply(),"","equip "+label)
		t.eq(draft.stats(draft.original),numbers,"real stats")
		print("OPERATOR ",label," ",numbers)
		var panel := Wardrobe.new()
		t.add_child(panel)
		panel.preview.face(-.25)
		await _capture("build_"+label)
		if panel.preview.actor:
			var view := panel.preview
			view.face(0)
			t.eq(view.pick(view.size*Vector2(.5,.105)),"helmet" if draft.slots.helmet else "head","head pick")
			view.face(PI)
			t.eq(view.pick(view.size*Vector2(.5,.34)),"backpack","rear pick")
			if label == "Juggernaut":
				view.face(PI*.5)
				await _capture("build_profile")
		panel.free()
	Profile.new_profile()

func test_operator_products() -> void:
	const Surfaces := preload("res://tools/loot/surfaces.gd")
	var assembled := ItemStack.create("helmet_jcc_h7")
	assembled.parts.face = ItemStack.create("jcc_r4")
	t.check(ItemStack.from_dict(assembled.to_dict()).parts.has("face"),"preview preserves named mounts without JSON")
	for id in ItemDB.items:
		var definition := ItemDB.get_def(id)
		if not definition.has("mounts"):
			continue
		t.check(definition.category in ["helmet","backpack"] or definition.get("clothing",{}).get("slot")=="belt","restricted parent "+id)
		for mount in definition.mounts:
			for child in definition.mounts[mount]:
				t.check(ItemDB.has(child) and ItemStack.accepts_module(id,mount,child),"registered leaf "+child)
				t.check(child in Trading.stock("ApparelArmor"),"obtainable "+child)
	if DisplayServer.get_name()=="headless":
		return
	for id in ["cloth_field_trousers","cloth_lined_trousers","cloth_trail_boots","cloth_insulated_boots",
			"jcc_belt","jcc_zip","jcc_roll","jcc_visor","jcc_comms","armor_jcc_pc4r"]:
		var model := ItemModels.build_stack(ItemStack.create(id))
		Surfaces.check(model,id,t.check)
		t.check(ItemIcons.small(id)!=null and ItemIcons.large(id)!=null,"both icons "+id)
		var bounds := ItemModels.visual_bounds(model)
		t.check(bounds.is_finite() and bounds.has_volume() and absf(bounds.position.y)<.002,id+" grounded world item")
		model.free()
	Profile.new_profile()
	var panel := Wardrobe.new()
	t.add_child(panel)
	var view := panel.preview
	view.set_process(false)
	for pair in [["helmet_jcc_h7","jcc_r4"],["helmet_jcc_h7e","jcc_g2"]]:
		var helmet := ItemStack.create(pair[0])
		helmet.parts.face = ItemStack.create(pair[1])
		if helmet.def().mounts.has("ears"):
			helmet.parts.ears = ItemStack.create("jcc_comms")
		Profile.stash.add_auto(helmet)
		panel.preview.face(0.)
		panel._choose("helmet",helmet)
		panel._select("helmet")
		view._move(Vector3(-.48,1.58,3.4))
		await _capture(pair[0]+"_face")
		t.check(view.actor.body._helmet.get_child(0).has_node("face"),"fitted "+pair[1])
	panel.free()
	Profile.new_profile()
