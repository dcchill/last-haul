extends "res://tests/campaign_route.gd"
## A disposable game-side playtest of the actual UI, station, combat, loot and return.
const Catalog := preload("res://scripts/campaign/quest_catalog.gd")
const Fixture := "studio_review_contract"
const Follow := "studio_review_follow"

func _ready() -> void:
	Profile.save_path = "user://quest_studio_route_"+Crypto.new().generate_random_bytes(8).hex_encode()+".json"
	Profile.new_profile()
	views = DisplayServer.get_name()!="headless"
	run.call_deferred()

func capture(id: String) -> void:
	if not views:
		return
	for frame in 10:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	if image.get_width()>1600:
		image.resize(1600,roundi(float(image.get_height())*1600.0/image.get_width()),Image.INTERPOLATE_LANCZOS)
	image.save_jpg("res://Documentation/QuestStudio/game_"+id+".jpg",0.90)

func run() -> void:
	var work := Catalog.fresh("Studio return review")
	work.merge({"site":"visitor","brief":"Check the visitor desk, bring a bandage, recover supplies, and return.","reply":"The visitor report has been filed.","fee":100,"item":"med_bandage","count":1,"proof":"med_bandage","proof_count":1,"kill":"drifter","kill_count":1,"xp_skill":"survival","xp_amount":10,"reward_item":"mat_hardware","reward_count":2},true)
	Career.Orders.WORK[Fixture] = work
	var follow := Catalog.fresh("Studio follow-up")
	follow.merge({"brief":"Return to the coast.","reply":"Filed.","requires_all":[Fixture]},true)
	Career.Orders.WORK[Follow] = follow
	check(Fixture in Career.Orders.offers(Profile),"authored order offered")
	check(Follow not in Career.Orders.offers(Profile),"prerequisite locked")
	await hub()
	await open_operations()
	await press("Dispatch")
	await press("Everglades   /   Studio return review")
	await capture("offer")
	await press("Accept order")
	check(Fixture in Career.Orders.active_ids(Profile.career),"real FIELD OS accepted authored definition")
	await capture("accepted")
	await release_scene()
	check(Profile.load_save() and Fixture in Career.Orders.active_ids(Profile.career),"accepted snapshot saved")
	var cash := Profile.currency
	var xp := SkillProgression.total(Profile.character.skills,"survival")
	var volume := Profile.stash.count_of("mat_hardware")
	var bandages := Profile.loadout.count_item("med_bandage")
	var admission := Profile.begin_raid("everglades")
	var r := Raid.new()
	var conditions := Raid.roll_conditions(admission,Profile.discoveries,"everglades")
	r.setup(conditions)
	owner_scene = r
	var start := Time.get_ticks_msec()
	add_child(r)
	while not r.started and Time.get_ticks_msec()-start<120000:
		await get_tree().process_frame
	check(r.started,"actual Everglades raid started")
	if not r.started:
		finish()
		return
	print("STUDIO RAID load ms ",Time.get_ticks_msec()-start)
	r.player.condition.god_mode = true
	await read_at("visitor")
	var victim: Infected = null
	for actor in r.infected:
		if is_instance_valid(actor) and actor is Infected and actor.kind=="drifter" and actor.state!=actor.S.DEAD:
			victim = actor
			break
	if victim == null and r.drifters:
		for i in r.drifters.pop.pos.size():
			if r.drifters.pop.hp[i]>0 and r.drifters.pop.group[i]!=0:
				victim = r.drifters.materialize(i)
				if victim:
					break
	check(victim!=null,"live drifter acquired")
	if victim:
		var hit := DamageInfo.melee(10000.0,victim.global_position+Vector3.UP,Vector3.FORWARD,r.player)
		victim.apply_melee(hit)
		check(int(r.player.get_meta("quest_kills",{}).get("drifter",0))>=1,"real death callback credits player")
	# Use a naturally generated loot container and the real inventory transfer.
	var storage := preload("res://scripts/coop/storage.gd")
	var recovered := false
	for c: LootContainer in r.zone.containers:
		if c.grid.count_of("med_bandage")==0 or c.locked or c.hidden:
			continue
		for side in [Vector3.BACK,Vector3.RIGHT,Vector3.FORWARD,Vector3.LEFT]:
			r.player.global_position = c.global_position + side * 1.15
			if storage.unobstructed(r.player,c):
				c.interact(r.player)
				if r.inventory_ui.is_open:
					break
		if not r.inventory_ui.is_open:
			continue
		r.inventory_ui.panel._take_all()
		r.inventory_ui._set_open(false)
		recovered = Profile.loadout.all_stacks_flat().any(func(s): return s.id=="med_bandage" and s.found_in_raid)
		if recovered:
			break
	check(recovered,"real container transfer acquired found-in-raid loot")
	await open_operations()
	await press("Dispatch")
	await capture("progress")
	tablet._set_open(false)
	for exit: ExtractionPoint in r.zone.extractions:
		if exit.state != "available":
			continue
		r.player.global_position = exit.zone_pos()
		exit.interact(r.player)
		check(exit.state=="calling","real extraction beacon")
		while not r.finished and exit.state=="calling":
			exit._process(.25)
		break
	check(r.finished and Profile.last_result.get("outcome")=="extracted","successful actual return")
	check(Profile.career.completed.has(Fixture),"real settlement completed authored quest")
	check(Profile.currency==cash+100,"scrip reward paid once")
	check(Profile.stash.count_of("mat_hardware")==volume+2,"actual stash reward")
	check(Profile.loadout.count_item("med_bandage")>=bandages,"recovered bandage covered the hand-in")
	check(SkillProgression.total(Profile.character.skills,"survival")>=xp+10,"skill XP reward granted")
	check(Follow in Career.Orders.offers(Profile),"dependent authored dispatch available")
	await release_scene()
	check(Profile.load_save() and Profile.career.completed.has(Fixture),"completion survives reload")
	await hub()
	await open_operations()
	await press("Journal")
	await capture("return")
	await release_scene()
	finish()

func finish() -> void:
	Career.Orders.WORK.erase(Fixture)
	Career.Orders.WORK.erase(Follow)
	Profile.delete_save()
	print("QUEST STUDIO RAID ",checks," checks, ",errors," failures")
	get_tree().quit(int(errors>0))
