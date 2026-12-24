extends RefCounted
const Evidence := preload("res://scripts/wildlife/evidence.gd")
const FieldTag := preload("res://scripts/wildlife/field_tag.gd")
const Manifest := preload("res://scripts/coop/manifest.gd")
const Career := preload("res://scripts/campaign/career.gd")
const TISSUE := "bio_wildlife"
const ADVANCED := "bio_wildlife_advanced"
const APEX := "bio_wildlife_apex"
var t

# Skip map generation. Use the actual interaction ray, inventory, result builder,
# admission and save transaction against the runner's disposable profile.
class FieldRaid extends Raid:
	func _ready() -> void:
		headless_test = true
		admission = Profile.raid_counter
		player = Player.new()
		player.safe_mode = true
		player.start_in_first_person = true
		player.setup(Profile.loadout, Profile.character)
		add_child(player)
		player.set_physics_process(false)

func _deploy(zone: String) -> FieldRaid:
	var n := Profile.begin_raid(zone)
	t.check(n > 0,"admitted")
	var raid := FieldRaid.new()
	raid.setup(Raid.roll_conditions(n,[],zone))
	t.add_child(raid)
	return raid

func test_species_and_claims() -> void:
	Profile.new_profile()
	Profile.loadout.clear()
	var r := _deploy("badlands")
	var body := Node3D.new()
	body.position = Vector3.FORWARD * 1.2
	r.add_child(body)
	t.check(not Evidence.attach(body,r,"dog/0","dog",0,false),"no ordinary animal reward")
	t.check(not Evidence.attach(body,r,"dog/0","dog",3,true),"no misplaced apex reward")
	t.check(not Evidence.attach(body,r,"dog/0","dog",9,false),"reject unknown stage")
	var target := Evidence.attach(body,r,"dog/0","dog",2,false)
	t.check(target != null and not Evidence.attach(body,r,"dog/0","dog",2,false),"one trigger")
	var p := r.player
	await t.get_tree().physics_frame
	p.camera.look_at(body.global_position + Vector3.UP*.25)
	p._update_interaction(0.0,false)
	t.check(p.focus == target and p.focus_prompt.contains("Feral dog"),"aimed harvest at play distance")
	t.check(target.get_interact_time(p) > 0,"hold action")
	Input.action_press("interact")
	p._update_interaction(.05,true)
	Input.action_release("interact")
	p._update_interaction(.05,true)
	t.check(p.hold_target == null and r.stats.items_found == 0,"release cancels harvest")
	var barrier := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	collider.shape = BoxShape3D.new()
	collider.shape.size = Vector3(2,2,.1)
	barrier.position = Vector3(0,1,-.4)
	barrier.add_child(collider)
	r.add_child(barrier)
	await t.get_tree().physics_frame
	p._update_interaction(0.0,false)
	t.check(not p.focus,"blocked by world geometry")
	barrier.free()
	for i in 4:
		p.loadout.add_auto(ItemStack.create("ind_fuse"))
	target.interact(p)
	t.check(not target.get_prompt(p).is_empty() and r.stats.items_found == 0,"failed transfer leaves evidence")
	p.loadout.take_item("ind_fuse",1)
	p.down = true
	target.interact(p)
	p.down = false
	t.eq(r.stats.items_found,0,"downed survivor cannot harvest")
	target.interact(p)
	target.interact(p)
	t.eq(p.loadout.count_item(ADVANCED),1,"one advanced specimen")
	t.eq(r.stats.items_found,1,"pickup counted once")
	var s := p.loadout.find_stack(func(stack): return stack.id == ADVANCED)
	t.check(s and s.found_in_raid and s.custom_name.contains("Feral dog"),"source retained")
	t.check(not DeCay.eligible(r,s) and Trading.sell(s) == 0,"no sale before extraction")
	var insulated := ItemStack.create("case_med")
	t.check(p.loadout.equip("backpack",ItemStack.create("bag_sling")) and p.loadout.add_auto(insulated),"pack medical case")
	t.check(p.loadout.remove_stack(s) and insulated.contents.add_auto(s),"stow in case")
	body.free()
	var replacement := Node3D.new()
	r.add_child(replacement)
	t.check(not Evidence.attach(replacement,r,"dog/0","dog",2,false),"same encounter cannot pay twice")
	r._finish("died","")
	var result: Dictionary = r.get_meta("result")
	Profile.apply_raid_result(result)
	t.check(result.found.is_empty() and Profile.loadout.count_item(ADVANCED) == 0,"death forfeits sample")
	t.check(Profile.load_save() and not Profile.loadout.all_stacks_flat().any(func(v): return v.id == ADVANCED) and Profile.stash.count_of(ADVANCED)==0,"case gives no protection on death")
	r.free()

func test_orders_and_extraction() -> void:
	for job in ["field_tissue","wolf_sample"]:
		Profile.new_profile()
		Profile.career.jobs = 1
		var order: Dictionary = Career.Orders.WORK[job]
		var zone: String = Career.Orders.SITES[order.site][0]
		var apex: bool = job == "wolf_sample"
		var id := APEX if apex else TISSUE
		t.eq(Career.perform(Profile,"accept",job),"","extra dispatch available")
		t.eq(Career.perform(Profile,"pin","order/"+job),"","field pin")
		var species := "wolf" if apex else "boar"
		var stage := 3 if apex else 1
		var old := ItemStack.create(id)
		old.found_in_raid = true
		old.tag = FieldTag.make(Coop.random_id(),species,stage)
		Profile.loadout.add_auto(old)
		var r := _deploy(zone)
		var cash := Profile.currency
		r.player.set_meta("visited_desks",[order.site])
		t.check(not Career.Orders.met(order,r.build_result("extracted",""),Profile),"brought-in sample rejected")
		t.check(not DeCay.eligible(r,old),"aircraft recovery cannot bypass bunker sale")
		old.found_in_raid = true
		t.check(not Career.Orders.met(order,r.build_result("extracted",""),Profile),"old sample recovered from scav")
		t.check(not FieldTag.current(id,FieldTag.make("",species,stage),""),"empty co-op ticket never matches")
		t.check(Career.Orders.terms(order,Profile).contains("Deploy solo"),"solo requirement on assignment")
		Profile.loadout.remove_stack(old)
		var body := Node3D.new()
		r.add_child(body)
		var site := Evidence.attach(body,r,"site/1",species,stage,apex)
		site.interact(r.player)
		t.check(Profile.career.order == job and Profile.currency == cash,"no early payment")
		if apex:
			var inner := ItemStack.create("bag_sling")
			var specimen := Profile.loadout.find_stack(func(s): return s.id == id)
			t.check(Profile.loadout.remove_stack(specimen) and inner.contents.add_auto(specimen) and Profile.loadout.add_auto(inner),"nest apex sample")
		t.check(not Career.Orders.met(order,r.build_result("died",""),Profile),"no receipt for a death")
		var beacon := ExtractionPoint.new()
		r.add_child(beacon)
		r.extract(beacon)
		var result: Dictionary = r.get_meta("result")
		t.check(result.found.size() == 1 and result.found[0].id == id,"extraction manifest")
		Profile.apply_raid_result(result)
		r.free()
		t.check(Profile.load_save(),"reload receipt")
		t.check(Profile.career.order == "" and "order/"+job not in Profile.career.pins,"dispatch resolved")
		t.eq(Profile.currency,cash + order.fee,"paid once")
		Profile.apply_raid_result(result.duplicate(true))
		t.eq(Profile.currency,cash + order.fee,"replayed admission ignored")
		var sample: ItemStack = Profile.loadout.all_stacks_flat().filter(func(s): return s.id == id).front()
		t.check(sample and not sample.found_in_raid and sample.custom_name.contains("wolf" if apex else "Boar"),"proof kept on return")
		t.check(Manifest.item(sample.to_dict(),0),"deploy later with specimen in co-op kit")
		t.check(Profile.loadout.remove_stack(sample) and Profile.stash.add_auto(sample),"move to stash")
		t.check(sample not in Trading.salvage() and DeCay.restricted(id),"protected specimen")
		t.eq(Trading.sell(sample),ItemDB.sell_price(id),"standard bunker sale")
		t.eq(Trading.sell(sample),0,"no resale of missing stack")

func test_analysis_and_listing() -> void:
	Profile.new_profile()
	var r := _deploy("whiteout")
	for i in 2:
		var body := Node3D.new()
		r.add_child(body)
		Evidence.attach(body,r,"deer/"+str(i),"deer",i+2,false).interact(r.player)
	var beacon := ExtractionPoint.new()
	r.add_child(beacon)
	r.extract(beacon)
	Profile.apply_raid_result(r.get_meta("result"))
	r.free()
	var samples := Profile.loadout.all_stacks_flat().filter(func(s): return s.id == ADVANCED)
	for sample in samples:
		t.check(Profile.loadout.remove_stack(sample) and Profile.stash.add_auto(sample),"transfer to bunker")
	var hub: Control = load("res://scripts/ui/hub.gd").new()
	t.add_child(hub)
	var before := SkillProgression.total(Profile.character.skills,"biology")
	var first_voice := Sfx.get_child_count()
	hub.analyze(samples[1])
	for voice in Sfx.get_children().slice(first_voice):
		voice.free()
	t.check(SkillProgression.total(Profile.character.skills,"biology") > before and Profile.stash.contains(samples[0]) and not Profile.stash.contains(samples[1]),"analysis consumes selected sample for Biology")
	hub.queue_free()
	await t.get_tree().process_frame
	Profile.decay = DeCay.eco.start(42)
	var listing := {"item":samples[0],"amount":600,"kind":"sale","hours":24,"r":0}
	t.check(DeCay.change("post",listing) != "" and Profile.stash.contains(samples[0]),"requires underground market")
	Profile.decay.level = 3
	Profile.decay.delivered = 3
	Profile.decay.rep = 5
	t.eq(DeCay.change("post",listing),"","underground accepts extracted sample")
	t.check(Profile.stash.count_of(ADVANCED) == 0 and DeCay.change("post",listing) != "","listing removes item once")

func test_abort_and_assets() -> void:
	Profile.new_profile()
	for id in [TISSUE,ADVANCED,APEX]:
		t.check(ItemIcons.small(id) and ItemIcons.large(id),"grid and examine "+id)
		t.check(ResourceLoader.exists(ItemModels.LOOT+id+".res"),"physical model "+id)
		t.check(ItemDB.has_tag(id,"specimen") and ItemStack.create(id).max_stack() == 1,"one label per specimen")
	var r := _deploy("woodlands")
	var body := Node3D.new()
	r.add_child(body)
	t.check(not Evidence.attach(body,r,"deer/0","deer",3,false),"exploration only")
	r.abandon()
	Profile.apply_raid_result(r.get_meta("result"))
	r.free()
	r = _deploy("whiteout")
	body = Node3D.new()
	r.add_child(body)
	Evidence.attach(body,r,"deer/0","deer",3,false).interact(r.player)
	t.eq(Profile.loadout.count_item(ADVANCED),1,"extreme without apex")
	t.check(Profile.checkpoint_character() and Profile.load_save() and Profile.recovered_mia,"interrupted trip settles as MIA")
	t.eq(Profile.loadout.count_item(ADVANCED),0,"no award on interrupted save")
	r.free()
